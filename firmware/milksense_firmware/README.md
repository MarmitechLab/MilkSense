# Firmware MilkSense — ESP32 (Wokwi)

Versão integrada do projeto original: **MFRC522 (RFID) + HX711 (balança) +
sensor de fluxo + LCD I2C**, agora com **WiFi + MQTT** para falar com o app.

## Arquivos (espelham o projeto Wokwi em `hardware/`)

| Arquivo | Descrição |
|---|---|
| `milksense_firmware.ino` | Sketch Arduino completo (mesmo conteúdo de `hardware/sketch.ino`) |
| `diagram.json` | Diagrama Wokwi (mesmo de `hardware/diagram.json`) |
| `libraries.txt` | `MFRC522`, `HX711`, `LiquidCrystal I2C`, `PubSubClient` |
| `wokwi.toml` | Configuração para a extensão Wokwi do VS Code |

## Como usar no Wokwi (editor web)

1. Abra o projeto em <https://wokwi.com> (ou crie um novo ESP32).
2. **`sketch.ino`** → substitua pelo conteúdo de `hardware/sketch.ino`
   (o código **já está com MQTT**; não reutilize as versões antigas).
3. **`diagram.json`** → substitua pelo de `hardware/diagram.json`
   (SPI do RFID D5/D18/D23/D19/D27, HX711 D15/D2, fluxo D34, LCD D21/D22,
   botão D4).
4. **`libraries.txt`** → confira as 4 bibliotecas (adicione `PubSubClient`
   se não estiver lá).
5. **▶ Start Simulation** e acompanhe o **Serial Monitor** (115200):
   WiFi/MQTT conectando e `[publish]` a cada 2 s.

## O que o firmware faz

- **UID fixo por cor**: `01020304` = Mimosa (Blue) · `11223344` = Estrela (Green).
- Publica a cada 2 s em `milksense/vaca`:
  ```json
  {"vaca":"Mimosa","litros":12.00,"racao":3.00,"lucro":26.10,"alerta":false}
  ```
  `racao` é o **consumo** em kg: peso do cocho na chegada **menos** o peso
  atual (o HX711 tem peso ajustável no Wokwi).
- **Finalização automática**: quando o cartão da vaca some do leitor por ~5 s,
  o firmware zera os contadores, publica leitura vazia e o app registra a
  sessão. O botão verde continua disponível como contingência manual.
  A presença é lida a cada 300 ms sem `PICC_HaltA()` (o emulador do Wokwi não
  responde a `REQA` depois do HALT nem implementa `WUPA`): o firmware usa
  `REQA`, re-seleção pelo UID conhecido e, por fim, um ciclo de campo
  (`PCD_AntennaOff/On`) que devolve o cartão ao estado IDLE.
- Ao finalizar, compara a produção com a última sessão da mesma vaca; se caiu
  mais de 30%, publica em `milksense/alerta` (com os dados finais) para o app
  mostrar o card vermelho antes de limpar a tela.
- Assina `milksense/comando`; ao receber `FINALIZAR` (do app), zera os
  contadores, mostra **"Aproxime a vaca"** no LCD e publica leitura vazia.
- LCD continua como backup (vaca, litros, lucro / alerta).

## Tópicos MQTT

| Tópico | Direção | Payload |
|---|---|---|
| `milksense/vaca` | ESP32 → App | `{"vaca","litros","racao","lucro","alerta"}` |
| `milksense/alerta` | ESP32 → App | `{"vaca","alerta":true}` |
| `milksense/comando` | App → ESP32 | `FINALIZAR` |

O roteiro de teste ponta a ponta está em `docs/T17_TESTE_E2E.md`.