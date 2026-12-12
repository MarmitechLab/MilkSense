#include <SPI.h>
#include <MFRC522.h>
#include <HX711.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>
#include <WiFi.h>
#include <PubSubClient.h>
#include <string.h>

#define RFID_SS 5
#define RFID_RST 27
#define HX_DT 15
#define HX_SCK 2
#define FLOW_PIN 34
#define BTN_PIN 4

// Intervalo entre leituras do cartao (deteccao de presenca).
#define INTERVALO_LEITURA_CARTAO_MS 300
// Leituras seguidas sem cartao para finalizar (~5 s com 300 ms) e para
// liberar a proxima vaca (~1 s). Contar leituras (e nao tempo) evita
// finalizar por engano se o loop ficar preso em WiFi/MQTT.
#define AUSENCIAS_PARA_FINALIZAR 16
#define AUSENCIAS_PARA_REMOCAO 4

MFRC522 rfid(RFID_SS, RFID_RST);
HX711 balanca;
LiquidCrystal_I2C lcd(0x27, 16, 2);

volatile int pulsos = 0;
float litros = 0;
// Consumo acumulado de racao (kg): peso inicial do cocho menos o atual.
float pesoRacao = 0;
float pesoInicialRacao = 0;
bool pesoInicialCapturado = false;
float custoRacaoKg = 2.50;
float precoLitroLeite = 2.80;
String vacaAtual = "---";
float litrosAnterior = 10.0;
// Producao da ultima sessao de cada vaca (0 = ainda sem referencia).
float litrosUltimaMimosa = 0;
float litrosUltimaEstrela = 0;
bool vacaDetectada = false;
bool aguardandoRemover = false;
bool alertaAtivo = false;
// Leituras seguidas em que o cartao nao foi encontrado.
int ausenciasConsecutivas = 0;
// UID da vaca atual, guardado para re-selecionar o cartao ja ativo.
MFRC522::Uid uidConhecido;

// UID FIXO POR COR
String UID_MIMOSA = "01020304"; // Blue Card
String UID_ESTRELA = "11223344"; // Green Card

// ------------------------------ MQTT / WiFi ------------------------------
const char* WIFI_SSID = "Wokwi-GUEST";
const char* WIFI_PASS = "";

const char* BROKER        = "broker.hivemq.com";
const uint16_t BROKER_PORT = 1883;

const char* TOPICO_VACA   = "milksense/vaca";
const char* TOPICO_ALERTA = "milksense/alerta";
const char* TOPICO_COMANDO = "milksense/comando";

const unsigned long INTERVALO_PUBLISH = 2000;

WiFiClient wifiClient;
PubSubClient mqtt(wifiClient);
unsigned long ultimoPublish = 0;

void IRAM_ATTR contaPulso() {
  if (vacaDetectada) {
    pulsos++;
  }
}

float lucroAtual() {
  return (litros * precoLitroLeite) - (pesoRacao * custoRacaoKg);
}

// Peso atual do cocho (unidades da balanca, relativas ao tare do boot).
float lerPesoAtual() {
  if (!balanca.is_ready()) return 0;
  return balanca.get_units(5);
}

// --------------------------- conexão WiFi/MQTT ---------------------------
void conectarWiFi() {
  Serial.printf("Conectando WiFi (%s)", WIFI_SSID);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  const unsigned long inicio = millis();
  while (WiFi.status() != WL_CONNECTED) {
    Serial.print(".");
    delay(200);
    if (millis() - inicio > 15000) {
      Serial.println("\nWiFi indisponivel; seguindo sem MQTT");
      return;
    }
  }
  Serial.printf("\nWiFi conectado, IP %s\n", WiFi.localIP().toString().c_str());
}

// Uma tentativa de conexao por chamada (sem prender o loop). O loop chama de
// novo a cada 3 s; travar aqui faria a deteccao do cartao parar e a ordenha
// finalizar por engano.
void reconectarMqtt() {
  static unsigned long ultimaTentativa = 0;
  static bool jaTentou = false;
  if (jaTentou && millis() - ultimaTentativa < 3000) return;
  jaTentou = true;
  ultimaTentativa = millis();

  Serial.print("Conectando MQTT...");
  if (mqtt.connect("milksense_esp32_wokwi")) {
    Serial.println("ok");
    mqtt.subscribe(TOPICO_COMANDO);
    Serial.printf("Assinado: %s\n", TOPICO_COMANDO);
  } else {
    Serial.printf("falhou (%d), nova tentativa em 3 s\n", mqtt.state());
  }
}

// ------------------------------ publicação -------------------------------
void publicarLeitura() {
  if (!mqtt.connected()) return;

  const char* nome = vacaDetectada ? vacaAtual.c_str() : "";

  char json[192];
  snprintf(json, sizeof(json),
           "{\"vaca\":\"%s\",\"litros\":%.2f,\"racao\":%.2f,\"lucro\":%.2f,\"alerta\":%s}",
           nome, litros, pesoRacao, lucroAtual(),
           alertaAtivo ? "true" : "false");
  mqtt.publish(TOPICO_VACA, json);
  Serial.print("[publish] "); Serial.println(json);

  if (alertaAtivo && vacaDetectada) {
    char alertaJson[192];
    snprintf(alertaJson, sizeof(alertaJson),
             "{\"vaca\":\"%s\",\"litros\":%.2f,\"racao\":%.2f,\"lucro\":%.2f,\"alerta\":true}",
             nome, litros, pesoRacao, lucroAtual());
    mqtt.publish(TOPICO_ALERTA, alertaJson);
    Serial.print("[alerta] "); Serial.println(alertaJson);
  }
}

// ------------------------- reset / comando FINALIZAR ---------------------
void resetarParaProximaVaca(const char* mensagem, bool aguardarRemocao) {
  pulsos = 0;
  litros = 0;
  pesoRacao = 0;
  pesoInicialRacao = 0;
  pesoInicialCapturado = false;
  vacaAtual = "---";
  vacaDetectada = false;
  aguardandoRemover = aguardarRemocao;
  alertaAtivo = false;
  ausenciasConsecutivas = 0;
  Serial.printf("--- FINALIZAR (%s) ---\n", mensagem);
  // Leitura vazia imediata: o app encerra e registra a sessao.
  publicarLeitura();
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("MilkSense ON");
  lcd.setCursor(0, 1);
  lcd.print(mensagem);
  delay(800);
}

// Finaliza a ordenha: compara com a ultima sessao da mesma vaca e, se a
// producao caiu mais de 30%, publica o alerta antes de limpar a tela.
void finalizarOrdenha(const char* mensagem, bool aguardarRemocao) {
  if (vacaDetectada) {
    const bool caiu =
        litros > 1 && litrosAnterior > 0 && litros < litrosAnterior * 0.7;

    if (vacaAtual == "Estrela") {
      litrosUltimaEstrela = litros;
    } else {
      litrosUltimaMimosa = litros;
    }

    if (caiu) {
      alertaAtivo = true;
      Serial.println("ALERTA: " + vacaAtual + " caiu mais de 30%!");
      // Envia os dados finais com alerta=true antes de zerar os contadores.
      publicarLeitura();
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("ALERTA: " + vacaAtual);
      lcd.setCursor(0, 1);
      lcd.print("Queda 30% Verificar");
      delay(5000);
    }
  }
  resetarParaProximaVaca(mensagem, aguardarRemocao);
}

void aoReceberComando(char* topico, byte* payload, unsigned int tamanho) {
  if (tamanho == 0) return;
  char mensagem[16];
  unsigned int n = tamanho < sizeof(mensagem) - 1 ? tamanho : sizeof(mensagem) - 1;
  memcpy(mensagem, payload, n);
  mensagem[n] = '\0';

  Serial.printf("[comando] %s\n", mensagem);
  if (strncmp(mensagem, "FINALIZAR", 9) == 0) {
    // O app ja registrou a sessao; apenas zera o firmware (sem novo alerta).
    resetarParaProximaVaca("Aproxime a vaca", true);
  }
}

// ------------------------------ RFID ------------------------------------
void identificarVaca(const String& uid) {
  if (uid == UID_ESTRELA) {
    vacaAtual = "Estrela";
    litrosAnterior = litrosUltimaEstrela;
  } else {
    vacaAtual = "Mimosa"; // Blue Card ou qualquer outro cartao
    litrosAnterior = litrosUltimaMimosa;
  }

  vacaDetectada = true;
  pulsos = 0;
  litros = 0;
  pesoRacao = 0;
  pesoInicialCapturado = false;
  ausenciasConsecutivas = 0;
  uidConhecido = rfid.uid; // guarda o UID para reconhecer a presenca depois
  Serial.println("Vaca identificada: " + vacaAtual);
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Vaca: " + vacaAtual);
  lcd.setCursor(0, 1);
  lcd.print("Ordenhando...");
  delay(500);
}

// Retorna true se houver um cartao no campo.
// O emulador do Wokwi nao responde a REQA depois de PICC_HaltA() e nao
// implementa WUPA, entao NAO usamos HALT. Cada verificacao tenta, em ordem:
// (1) REQA (cartao em IDLE), (2) SELECT com o UID conhecido (cartao ACTIVE),
// (3) ciclo de campo, que corta a energia e devolve o cartao a IDLE, e
// (4) WUPA, para leitores que implementam o comando.
bool cartaoNoCampo() {
  // 1) Cartao em IDLE (primeira leitura ou apos o ciclo de campo).
  if (rfid.PICC_IsNewCardPresent()) return true;

  // 2) Cartao ja selecionado (ACTIVE): SELECT direto com o UID conhecido.
  if (uidConhecido.size > 0) {
    MFRC522::Uid copia = uidConhecido;
    if (rfid.PICC_Select(&copia, copia.size * 8) == MFRC522::STATUS_OK) {
      uidConhecido = copia;
      return true;
    }
  }

  // So insiste nas tentativas caras durante uma ordenha/remocao.
  if (!vacaDetectada && !aguardandoRemover) return false;

  // 3) Ciclo de campo: derruba a energia do cartao, que volta a IDLE.
  rfid.PCD_AntennaOff();
  delay(20);
  rfid.PCD_AntennaOn();
  delay(20);
  if (rfid.PICC_IsNewCardPresent()) return true;

  // 4) WUPA: acorda cartao em HALT em leitores que suportam o comando.
  byte atqa[2];
  byte tamanho = sizeof(atqa);
  const MFRC522::StatusCode status = rfid.PICC_WakeupA(atqa, &tamanho);
  return status == MFRC522::STATUS_OK || status == MFRC522::STATUS_COLLISION;
}

// Le o cartao e mantem a contagem de ausencias (deteccao de saida).
void lerCartao() {
  const bool presente = cartaoNoCampo();

  static bool estavaPresente = true;
  if (presente != estavaPresente) {
    estavaPresente = presente;
    Serial.println(presente ? "[rfid] cartao detectado" : "[rfid] cartao ausente");
  }

  if (!presente) {
    if (ausenciasConsecutivas < 1000) ausenciasConsecutivas++;
    return;
  }

  // Cartao presente: zera a contagem mesmo se a leitura do UID falhar.
  ausenciasConsecutivas = 0;

  // Sem HALT: a proxima verificacao religa o campo ou re-seleciona o cartao.
  if (!rfid.PICC_ReadCardSerial()) return;

  if (!vacaDetectada && !aguardandoRemover) {
    String uid = "";
    for (byte i = 0; i < rfid.uid.size; i++) {
      if (rfid.uid.uidByte[i] < 0x10) uid += "0";
      uid += String(rfid.uid.uidByte[i], HEX);
    }
    uid.toUpperCase();
    Serial.println("UID lido: " + uid);
    identificarVaca(uid);
  }
}

// --------------------------------- setup ---------------------------------
void setup() {
  Serial.begin(115200);
  SPI.begin(18, 19, 23, 5);
  rfid.PCD_Init();
  balanca.begin(HX_DT, HX_SCK);
  // No Wokwi o HX711 entrega ~420 unidades por kg; ajuste na celula real.
  balanca.set_scale(420.0);
  // O tare define a referencia; o consumo usa a diferenca inicial - atual.
  balanca.tare();
  lcd.init();
  lcd.backlight();
  lcd.setCursor(0, 0);
  lcd.print("MilkSense ON");
  lcd.setCursor(0, 1);
  lcd.print("Aproxime a vaca");
  pinMode(FLOW_PIN, INPUT);
  attachInterrupt(digitalPinToInterrupt(FLOW_PIN), contaPulso, RISING);
  pinMode(BTN_PIN, INPUT_PULLUP);
  delay(2000);
  rfid.PCD_Init();
  vacaDetectada = false;
  pulsos = 0;
  litros = 0;
  pesoRacao = 0;
  pesoInicialCapturado = false;
  ausenciasConsecutivas = 0;
  Serial.println("=== MilkSense iniciado ===");
  Serial.println("Blue = Mimosa / Green = Estrela");

  conectarWiFi();
  // Nao deixa o connect do broker prender o loop por muito tempo.
  wifiClient.setTimeout(5);
  mqtt.setServer(BROKER, BROKER_PORT);
  mqtt.setCallback(aoReceberComando);
  reconectarMqtt();
  ultimoPublish = millis();
}

// ---------------------------------- loop ---------------------------------
void loop() {
  if (!mqtt.connected()) reconectarMqtt();
  mqtt.loop();

  // Le a presenca do cartao a cada 300 ms.
  static unsigned long ultimaLeituraCartao = 0;
  if (millis() - ultimaLeituraCartao >= INTERVALO_LEITURA_CARTAO_MS) {
    ultimaLeituraCartao = millis();
    lerCartao();
  }

  // Terminou pelo app/botao: espera o cartao sair para aceitar a proxima vaca.
  if (aguardandoRemover && ausenciasConsecutivas >= AUSENCIAS_PARA_REMOCAO) {
    aguardandoRemover = false;
    Serial.println("Cartao removido, pode vir a proxima vaca");
  }

  // Leituras seguidas sem cartao: a vaca saiu e a ordenha finaliza sozinha.
  if (vacaDetectada && !aguardandoRemover &&
      ausenciasConsecutivas >= AUSENCIAS_PARA_FINALIZAR) {
    Serial.println("Cartao ausente: finalizando automaticamente");
    finalizarOrdenha("Aproxime a vaca", false);
  }

  if (!vacaDetectada) {
    pulsos = 0;
    litros = 0;
    pesoRacao = 0;
    pesoInicialCapturado = false;
  } else {
    litros = pulsos / 450.0;

    // Consumo = peso que havia no cocho na chegada - peso atual.
    if (!pesoInicialCapturado) {
      if (balanca.is_ready()) {
        pesoInicialRacao = lerPesoAtual();
        pesoInicialCapturado = true;
      }
    } else if (balanca.is_ready()) {
      const float consumo = pesoInicialRacao - lerPesoAtual();
      pesoRacao = consumo > 0 ? consumo : 0;
    }
  }

  // Botao verde: finalizacao manual de contingencia.
  const bool botao = digitalRead(BTN_PIN) == LOW;
  static bool botaoAnterior = false;
  if (botao && !botaoAnterior) {
    finalizarOrdenha("Tire a vaca", true);
  }
  botaoAnterior = botao;

  static unsigned long ultimo = 0;
  if (millis() - ultimo > 1000) {
    ultimo = millis();
    if (!vacaDetectada) {
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("MilkSense ON");
      lcd.setCursor(0, 1);
      lcd.print(aguardandoRemover ? "Tire a vaca" : "Aproxime a vaca");
    } else {
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print(vacaAtual + " " + String(litros, 1) + "L");
      lcd.setCursor(0, 1);
      lcd.print("Lucro R$" + String(lucroAtual(), 2));
      Serial.print("Vaca: " + vacaAtual);
      Serial.print(" | Leite: " + String(litros, 2) + "L");
      Serial.print(" | Racao: " + String(pesoRacao, 2) + "kg");
      Serial.print(" | Lucro: R$" + String(lucroAtual(), 2));
      Serial.println("");
    }
  }

  // Publica a telemetria a cada 2 s (MQTT).
  unsigned long agora = millis();
  if (agora - ultimoPublish >= INTERVALO_PUBLISH) {
    ultimoPublish = agora;
    publicarLeitura();
  }

  delay(10);
}
