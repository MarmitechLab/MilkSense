# MilkSense 🐄📡

Monitoramento de ordenha em tempo real: do cocho ao celular.

- **Firmware ESP32 (Wokwi)**: RFID (Mimosa/Estrela) + balança + sensor de fluxo
  + LCD, publicando telemetria via MQTT.
- **Broker**: `broker.hivemq.com:1883` (público).
- **App Flutter**: ordenha ao vivo, histórico com filtros, detalhe por vaca,
  gráficos de produção/lucro; sem conexão, mostra "Desconectado" em espera
  (sem dados fictícios).

## Estrutura

```
milksense/
├── app/          # aplicativo Flutter (Android/iOS/Web/macOS)
├── firmware/     # sketch ESP32 + diagrama Wokwi
├── hardware/     # espelho do projeto Wokwi usado na prática
├── specs/        # protótipos HTML e design system (referência visual)
└── docs/         # plano de tarefas e roteiro de testes
```

## Como rodar o app

```bash
cd app
flutter pub get
flutter run            # emulador/dispositivo (Android/macOS; MQTT não funciona na web)
```

## Testes

```bash
cd app
flutter analyze
flutter test           # 77 testes
```

Validação do MQTT contra o broker real (do seu computador):

```bash
cd app
dart run tool/mqtt_smoke.dart
```

## Teste ponta a ponta

O roteiro completo (cartões, finalizar, alerta, desconexão) está em
[`docs/T17_TESTE_E2E.md`](docs/T17_TESTE_E2E.md).

## Evoluções pendentes

Limitações conhecidas da persistência (gravação confiável, JSON corrompido,
corrida no startup, retenção e backup) estão documentadas em
[`docs/MELHORIAS_PENDENTES.md`](docs/MELHORIAS_PENDENTES.md).
