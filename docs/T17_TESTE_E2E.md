# T17 — Teste ponta a ponta (Fase 5)

Roteiro executado no app contra o firmware Wokwi + broker HiveMQ.
**Legenda:** ✅ verificado por teste automatizado · ⏳ passo manual para executar
na apresentação (precisa de Wokwi + internet).

---

## Roteiro de teste

| # | Passo | Fazer | Resultado esperado | Status |
|---|---|---|---|---|
| 1 | Início | Abrir o app | Badge **Desconectado** (broker ainda não aceitou) | ✅ widget test `conexao_badge_test` |
| 2 | Conexão | Broker conectado / `source.conectar()` | Badge **Conectado** | ✅ widget test `conexao_badge_test` |
| 3 | Mimosa | Wokwi: tecla `C` (Card) + `H` (Hold), pot em ~12 L | Home mostra **Mimosa**, métricas (`12.0 L`, ração, lucro), botão Finalizar | ✅ roteiro automatizado `test/e2e/roteiro_fase5_test.dart` ⏳ executar no Wokwi |
| 4 | Finalizar (app) | App: toque em **Finalizar Ordenha** | Toast "Ordenha registrada no histórico!", sessão no histórico, Home volta a "Aproxime a vaca"; Wokwi zera contadores | ✅ app (widget) ⏳ comando no Wokwi |
| 4b | Finalizar (Wokwi) | Wokwi: apertar o **botão verde** (finalizar) | Firmware publica leitura vazia; app registra a sessão no histórico e a Home volta a "Aproxime a vaca" | ✅ `ordenha_repository_test` / `mqtt_ordenha_source_test` ⏳ executar no Wokwi |
| 5 | Estrela | Wokwi: `C` (Estrela) + `H` | Home mostra **Estrela** | ✅ roteiro automatizado ⏳ executar no Wokwi |
| 6 | Queda > 30% | Com Mimosa no Hold, abaixar pot para < 70% | Card de **alerta vermelho** (30%) na Home | ✅ roteiro automatizado (emitido `alerta`) ⏳ executar no Wokwi |
| 7 | Desconexão | Desligar WiFi no Wokwi / queda do broker | Badge **Desconectado** e tela em espera, sem dados fictícios | ✅ roteiro automatizado ⏳ executar no Wokwi |
| 8 | Reconexão | WiFi volta | Badge volta a **Conectado** e dados reais retomam | ✅ widget test `conexao_badge_test` ⏳ executar no Wokwi |

---

## Checklist preenchido

### Verificado automaticamente (sem hardware)

- [x] Badge Desconectado → Conectado → Desconectado (transições MQTT).
- [x] Telemetria `milksense/vaca` vira leitura ao vivo na Home (Mimosa e Estrela).
- [x] Comando `FINALIZAR` publicado em `milksense/comando` e sessão registrada.
- [x] Queda > 30% dispara o card de alerta.
- [x] Sem broker: status "Desconectado" e tela em espera, sem dados fictícios.
- [x] Leitura vazia do firmware finaliza e registra a sessão no histórico.
- [x] JSON inválido do broker é ignorado (não derruba o app).

### Para executar na apresentação (Wokwi + broker + internet)

- [ ] Wokwi: Blue Card + Hold → app mostra Mimosa (Serial Monitor publicando JSON a cada 2 s).
- [ ] App: Finalizar → LCD do Wokwi mostra "Aproxime a vaca".
- [ ] Wokwi: botão verde → sessão aparece no Histórico e Home volta a "Aproxime a vaca".
- [ ] Persistência: `adb shell run-as br.com.milksense.milksense cat shared_prefs/FlutterSharedPreferences.xml` mostra `milksense.sessoes.v1`.
- [ ] Wokwi: Green Card + Hold → app mostra Estrela.
- [ ] Queda: diminuir potenciômetro → card de alerta no app.
- [ ] Desligar WiFi → badge "Desconectado" + tela em espera.

---

## Roteiro de apresentação (script)

1. **Abertura (30 s):** "MilkSense monitora a ordenha em tempo real, do
   cocho ao celular." Mostrar a arquitetura: ESP32 (Wokwi) → MQTT (HiveMQ) →
   app Flutter.
2. **Ao vivo (1 min):** com o Wokwi rodando, aproximar o Blue Card (`C` + `H`).
   Mostrar o Serial Monitor publicando o JSON e o app atualizando as 4 métricas
   ao vivo.
3. **Finalizar (30 s):** tocar **Finalizar Ordenha** no app — ou apertar o
   botão verde no Wokwi. Mostrar o toast, o LCD voltando a "Aproxime a vaca" e
   a sessão entrando no Histórico nos dois caminhos.
4. **Alerta (30 s):** trocar para a Mimosa e abaixar o potenciômetro —
   "Se a produção cai mais de 30%, o app avisa o produtor na hora."
5. **Desconexão/espera (30 s):** desligar o WiFi — "Sem internet o app avisa
   que está Desconectado e aguarda a conexão voltar, sem inventar dados."
6. **Histórico e gráficos (30 s):** mostrar o Histórico com filtros e a tela
   de gráficos com o comparativo e o lucro por vaca.
7. **Fechamento (30 s):** "R$ 2,80/litro vs R$ 2,50/kg de ração: o lucro de
   cada ordenha aparece na hora." Pergunta: abrir para dúvidas.

> Dica: deixe o app conectado ao Wokwi na tela inicial antes de começar e
> teste o acesso ao broker público uma vez antes (a rede da feira pode
> bloquear a porta 1883 — nesse caso, o app fica "Desconectado" em espera).
