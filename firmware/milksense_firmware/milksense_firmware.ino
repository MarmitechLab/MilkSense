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

// Finaliza sozinho quando o cartao da vaca some do leitor (vaca saiu).
#define TEMPO_SEM_CARTAO_MS 5000
// Intervalo entre leituras do cartao (deteccao de presenca).
#define INTERVALO_LEITURA_CARTAO_MS 300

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
unsigned long ultimoCartaoVisto = 0;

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
  while (WiFi.status() != WL_CONNECTED) {
    Serial.print(".");
    delay(200);
  }
  Serial.printf("\nWiFi conectado, IP %s\n", WiFi.localIP().toString().c_str());
}

void reconectarMqtt() {
  while (!mqtt.connected()) {
    Serial.print("Conectando MQTT...");
    if (mqtt.connect("milksense_esp32_wokwi")) {
      Serial.println("ok");
      mqtt.subscribe(TOPICO_COMANDO);
      Serial.printf("Assinado: %s\n", TOPICO_COMANDO);
    } else {
      Serial.printf("falhou (%d), tentando de novo em 3 s\n", mqtt.state());
      delay(3000);
    }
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
  ultimoCartaoVisto = millis();
  Serial.println("Vaca identificada: " + vacaAtual);
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("Vaca: " + vacaAtual);
  lcd.setCursor(0, 1);
  lcd.print("Ordenhando...");
  delay(500);
}

// Retorna true se houver um cartao no campo.
// WUPA (PICC_WakeupA) acorda o cartao que ficou em HALT na leitura anterior;
// REQA (PICC_IsNewCardPresent) fica como fallback para cartao em IDLE.
bool cartaoNoCampo() {
  byte atqa[2];
  byte tamanho = sizeof(atqa);
  const MFRC522::StatusCode status = rfid.PICC_WakeupA(atqa, &tamanho);
  if (status == MFRC522::STATUS_OK || status == MFRC522::STATUS_COLLISION) {
    return true;
  }
  return rfid.PICC_IsNewCardPresent();
}

// Le o cartao e mantem o instante da ultima presenca (deteccao de saida).
void lerCartao() {
  // Sem cartao no campo: nao mexe em ultimoCartaoVisto.
  if (!cartaoNoCampo()) return;

  // Cartao presente: conta como presenca mesmo se a leitura do UID falhar.
  ultimoCartaoVisto = millis();

  if (!rfid.PICC_ReadCardSerial()) {
    // Melhor esforco: devolve o cartao ao HALT para poder ser acordado depois.
    rfid.PICC_HaltA();
    return;
  }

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

  // Coloca o cartao em HALT; a proxima leitura o acorda com WUPA.
  rfid.PICC_HaltA();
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
  ultimoCartaoVisto = millis();
  Serial.println("=== MilkSense iniciado ===");
  Serial.println("Blue = Mimosa / Green = Estrela");

  conectarWiFi();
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
  if (aguardandoRemover && millis() - ultimoCartaoVisto > 1000) {
    aguardandoRemover = false;
    Serial.println("Cartao removido, pode vir a proxima vaca");
  }

  // Sem cartao por alguns segundos: a vaca saiu e a ordenha finaliza sozinha.
  if (vacaDetectada && !aguardandoRemover &&
      millis() - ultimoCartaoVisto >= TEMPO_SEM_CARTAO_MS) {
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
