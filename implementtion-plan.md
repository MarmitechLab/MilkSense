Aqui o plano de implementação completo do *MilkSense + App Flutter*. Já considera o que você já tem pronto no Wokwi.

### Visão Geral

*Objetivo:* Tirar as informações do LCD e mostrar em tempo real no app, com histórico e alerta.

*Arquitetura:*
Wokwi (ESP32 + RFID + Balança + Fluxo)
   ↓ MQTT - tópico: milksense/vaca
Broker HiveMQ (broker.hivemq.com - grátis)
   ↓ MQTT
App Flutter (Android)
Componente | Tecnologia | Status
Firmware | ESP32 + Arduino + PubSubClient | 80% pronto
Comunicação | WiFi Wokwi + MQTT | A fazer
App | Flutter + mqtt_client | A fazer
Dashboard | Flutter | A fazer
### Fase 1 - Firmware ESP32 (1 dia)

*O que fazer:*
- Manter o código atual: Blue `01020304` = Mimosa, Green `11223344` = Estrela
- Adicionar WiFi + MQTT
- Publicar a cada 2s no tópico `milksense/vaca`:
{"vaca":"Mimosa","litros":5.2,"racao":3.5,"lucro":8.50,"alerta":false}
- Adicionar tópico de comando `milksense/comando` pra receber `FINALIZAR` do app
- Manter LCD funcionando como backup

*Entrega:* ESP32 publicando no MQTT e aparecendo no Serial Monitor

### Fase 2 - Broker e Protocolo (meio dia)

*Decisões:*
- *Broker:* `broker.hivemq.com` porta 1883 (público, sem senha, ideal pra apresentar)
- *Tópicos:*
    - `milksense/vaca` - ESP32 -> App (dados)
    - `milksense/comando` - App -> ESP32 (finalizar ordenha)
    - `milksense/alerta` - ESP32 -> App (queda >30%)

*Teste:* Usar o site `HiveMQ WebSocket Client` pra ver se a mensagem chega antes de fazer o app.

### Fase 3 - App Flutter - MVP (2 dias)

*Estrutura de pastas:*
lib/
  main.dart
  models/vaca.dart
  services/mqtt_service.dart
  screens/home_screen.dart
  screens/historico_screen.dart
  widgets/card_info.dart
*Telas:*
- *1. Home - Ao Vivo:* Vaca atual, litros, ração, lucro, status (Ordenhando / Aguardando)
- *2. Alerta:* Card vermelho quando `litros < litrosAnterior * 0.7`
- *3. Histórico:* Lista de ordenhas (Mimosa 12L, Estrela 8L) + total do dia
- *4. Detalhe da Vaca:* Foto, UID, média de produção

*Dependências:*
mqtt_client: ^10.0.0
provider: ^6.0.0
fl_chart: ^0.68.0
*Entrega:* App conectando no MQTT e mostrando Mimosa/Estrela ao trocar o card no Wokwi

### Fase 4 - Funcionalidades Avançadas (2 dias)

- *Gráfico:* `fl_chart` com litros por dia / por vaca
- *Botão Finalizar Ordenha no App:* Publica em `milksense/comando`, ESP32 zera e mostra `Tire a vaca`
- *Histórico Local:* Salvar com `shared_preferences` ou `hive`, pra não perder quando fechar o app
- *Cálculo de Lucro:* `lucro = (litros _ 2.80) - (racao _ 2.50)`

### Fase 5 - Testes e Apresentação (1 dia)

*Roteiro de teste:*
1. Wokwi: Blue Card + Hold -> App tem que mostrar Mimosa
2. Botão verde no Wokwi OU botão no App -> Zera e mostra `Aproxime a vaca`
3. Green Card + Hold -> App mostra Estrela
4. Simular queda: Deixar litros baixo -> App mostra alerta vermelho
5. Desligar WiFi / MQTT -> App mostra `Desconectado`

*Material pra apresentar:*
- Wokwi aberto no notebook (hardware simulado)
- App rodando no celular / emulador
- Slides com arquitetura e custo/lucro

### Cronograma
Semana | Tarefa | Responsável
Dia 1 | ESP32 + MQTT | Você
Dia 2 | App Home + MQTT | Você
Dia 3 | Histórico + Gráfico | Você
Dia 4 | Botão Finalizar + Alertas | Você
Dia 5 | Testes + Ajustes + Slides | Você
### Riscos

- *MQTT público cai:* Ter fallback pra mostrar dados mockados no app pra não travar a apresentação
- *Wokwi sem internet:* Usar `Wokwi-GUEST` que já é simulado
- *UID diferente no dia:* Deixar o UID configurável no app, não fixo no código

Quer que eu já comece pela *Fase 1* e te entregue o código do ESP32 já com MQTT + comando de finalizar, ou você prefere que eu comece pela *Fase 3* e crie a estrutura completa do projeto Flutter?