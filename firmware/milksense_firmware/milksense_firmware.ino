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

MFRC522 rfid(RFID_SS, RFID_RST);
HX711 balanca;
LiquidCrystal_I2C lcd(0x27, 16, 2);

volatile int pulsos = 0;
float litros = 0;
float pesoRacao = 0;
float custoRacaoKg = 2.50;
float precoLitroLeite = 2.80;
String vacaAtual = "---";
float litrosAnterior = 10.0;
bool vacaDetectada = false;
bool aguardandoRemover = false;
bool alertaAtivo = false;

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
    char alertaJson[64];
    snprintf(alertaJson, sizeof(alertaJson),
             "{\"vaca\":\"%s\",\"alerta\":true}", nome);
    mqtt.publish(TOPICO_ALERTA, alertaJson);
    Serial.print("[alerta] "); Serial.println(alertaJson);
  }
}

// ------------------------- reset / comando FINALIZAR ---------------------
void resetarParaProximaVaca(const char* mensagem) {
  pulsos = 0;
  litros = 0;
  vacaAtual = "---";
  vacaDetectada = false;
  aguardandoRemover = true;
  alertaAtivo = false;
  rfid.PCD_Init();
  Serial.printf("--- FINALIZAR (%s) ---\n", mensagem);
  lcd.clear();
  lcd.setCursor(0, 0);
  lcd.print("MilkSense ON");
  lcd.setCursor(0, 1);
  lcd.print(mensagem);
  delay(800);
}

void aoReceberComando(char* topico, byte* payload, unsigned int tamanho) {
  if (tamanho == 0) return;
  char mensagem[16];
  unsigned int n = tamanho < sizeof(mensagem) - 1 ? tamanho : sizeof(mensagem) - 1;
  memcpy(mensagem, payload, n);
  mensagem[n] = '\0';

  Serial.printf("[comando] %s\n", mensagem);
  if (strncmp(mensagem, "FINALIZAR", 9) == 0) {
    resetarParaProximaVaca("Aproxime a vaca");
    publicarLeitura(); // leitura vazia para o app limpar a tela
  }
}

// --------------------------------- setup ---------------------------------
void setup() {
  Serial.begin(115200);
  SPI.begin(18, 19, 23, 5);
  rfid.PCD_Init();
  balanca.begin(HX_DT, HX_SCK);
  balanca.set_scale(228.0);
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

  if (aguardandoRemover) {
    if (!rfid.PICC_IsNewCardPresent()) {
      aguardandoRemover = false;
      Serial.println("Cartao removido, pode vir a proxima vaca");
    }
  }

  if (!aguardandoRemover && rfid.PICC_IsNewCardPresent() && rfid.PICC_ReadCardSerial()) {
    String uid = "";
    for (byte i = 0; i < rfid.uid.size; i++) {
      if (rfid.uid.uidByte[i] < 0x10) uid += "0";
      uid += String(rfid.uid.uidByte[i], HEX);
    }
    uid.toUpperCase();
    Serial.println("UID lido: " + uid);

    if (!vacaDetectada) {
      // MAPEAMENTO FIXO POR UID
      if (uid == UID_MIMOSA) {
        vacaAtual = "Mimosa";
        litrosAnterior = 12.0;
      } else if (uid == UID_ESTRELA) {
        vacaAtual = "Estrela";
        litrosAnterior = 8.0;
      } else {
        vacaAtual = "Mimosa"; // qualquer outro cartao cai pra Mimosa
        litrosAnterior = 12.0;
      }

      vacaDetectada = true;
      pulsos = 0;
      litros = 0;
      Serial.println("Vaca identificada: " + vacaAtual);
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("Vaca: " + vacaAtual);
      lcd.setCursor(0, 1);
      lcd.print("Ordenhando...");
      delay(500);
    }
  }

  if (!vacaDetectada) {
    pulsos = 0;
    litros = 0;
  } else {
    litros = pulsos / 450.0;
  }

  if (balanca.is_ready()) {
    pesoRacao = balanca.get_units(5);
    if (pesoRacao < 0) pesoRacao = 0;
    if (pesoRacao > 5) pesoRacao = 3.5;
  }

  if (digitalRead(BTN_PIN) == LOW) {
    if (vacaDetectada && litros > 1 && litros < litrosAnterior * 0.7) {
      alertaAtivo = true;
      Serial.println("ALERTA: " + vacaAtual + " caiu mais de 30%!");
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("ALERTA: " + vacaAtual);
      lcd.setCursor(0, 1);
      lcd.print("Queda 30% Verificar");
      delay(3000);
    }
    resetarParaProximaVaca("Tire a vaca");
  }

  static unsigned long ultimo = 0;
  if (millis() - ultimo > 1000) {
    ultimo = millis();
    if (!vacaDetectada) {
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print("MilkSense ON");
      if (aguardandoRemover) lcd.print("Tire a vaca");
      else {
        lcd.setCursor(0, 1);
        lcd.print("Aproxime a vaca");
      }
      // Corrige o cursor da linha 2 quando for Tire a vaca
      if (aguardandoRemover) {
        lcd.setCursor(0, 1);
        lcd.print("Tire a vaca");
      }
    } else {
      lcd.clear();
      lcd.setCursor(0, 0);
      lcd.print(vacaAtual + " " + String(litros, 1) + "L");
      lcd.setCursor(0, 1);
      lcd.print("Lucro R$" + String(lucroAtual(), 2));
      Serial.print("Vaca: " + vacaAtual);
      Serial.print(" | Leite: " + String(litros, 2) + "L");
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