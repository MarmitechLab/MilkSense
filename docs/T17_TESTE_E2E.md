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
| 3 | Mimosa | Wokwi: painel do leitor RC522 → **Blue Card** + **Hold** ligado; ajuste o peso do HX711 (~3,5 kg) | Home mostra **Mimosa**, métricas (`litros`, ração, lucro) | ✅ roteiro automatizado `test/e2e/roteiro_fase5_test.dart` ⏳ executar no Wokwi |
| 3b | Consumo de ração | Com a vaca no Hold, **diminuir o peso do HX711** (ex.: 3,5 → 0,5 kg) | Ração no app sobe para ~3,0 kg (peso inicial − atual) e o lucro cai | ✅ app (widget) ⏳ executar no Wokwi |
| 4 | Finalizar (app) | App: toque em **Finalizar Ordenha** | Toast "Ordenha registrada no histórico!", sessão no histórico, Home volta a "Aproxime a vaca"; Wokwi zera contadores | ✅ app (widget) ⏳ comando no Wokwi |
| 4b | Finalizar (auto) | Wokwi: **desligar o Hold** (cartão sai do leitor) | Após **~5 s** o firmware finaliza sozinho, publica leitura vazia; app registra a sessão e a Home volta a "Aproxime a vaca" | ✅ `ordenha_repository_test` / `mqtt_ordenha_source_test` ⏳ executar no Wokwi |
| 4c | Finalizar (contingência) | Wokwi: apertar o **botão verde** | Mesmo efeito do item 4b (caminho manual opcional) | ✅ testes acima ⏳ executar no Wokwi |
| 5 | Estrela | Wokwi: **Green Card** + Hold | Home mostra **Estrela** | ✅ roteiro automatizado ⏳ executar no Wokwi |
| 6 | Queda > 30% | Duas ordenhas da Mimosa; a segunda com < 70% dos litros da primeira | Ao finalizar, card de **alerta vermelho** (30%) na Home | ✅ roteiro automatizado (emitido `alerta`) ⏳ executar no Wokwi |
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
- [x] Telemetria atrasada após o `FINALIZAR` é ignorada (sem sessão duplicada).
- [x] JSON inválido do broker é ignorado (não derruba o app).

### Para executar na apresentação (Wokwi + broker + internet)

- [ ] Wokwi: Blue Card + Hold → app mostra Mimosa (Serial Monitor publicando JSON a cada 2 s).
- [ ] HX711: baixar o peso durante a ordenha → ração no app sobe (peso inicial − atual).
- [ ] Soltar o Hold (cartão removido) → em ~5 s a sessão aparece no Histórico e a Home volta a "Aproxime a vaca".
- [ ] Persistência: `adb shell run-as br.com.milksense.milksense cat shared_prefs/FlutterSharedPreferences.xml` mostra `milksense.sessoes.v1`.
- [ ] Wokwi: Green Card + Hold → app mostra Estrela.
- [ ] Alerta: segunda ordenha da Mimosa com < 70% da primeira → card de alerta no app ao finalizar.
- [ ] Desligar WiFi → badge "Desconectado" + tela em espera.

> Notas do Wokwi:
> - O cartão fica no switch **Hold** do painel do RC522. **Soltar o Hold = vaca saiu** → finalização automática.
> - O HX711 tem peso ajustável na interface; a ração é calculada pela diferença.
> - O sensor de fluxo é um clock de 10 Hz (~1,3 L/min). Para uma demonstração
>   mais rápida, aumente a frequência (ex.: 100 Hz ≈ 13 L/min).

---

## Roteiro de apresentação (script)

1. **Abertura (30 s):** "MilkSense monitora a ordenha em tempo real, do
   cocho ao celular." Mostrar a arquitetura: ESP32 (Wokwi) → MQTT (HiveMQ) →
   app Flutter.
2. **Ao vivo (1 min):** com o Wokwi rodando, selecionar o **Blue Card** e ligar o
   **Hold**. Mostrar o Serial Monitor publicando o JSON, o app atualizando as
   4 métricas e a **ração subindo** ao diminuir o peso do HX711.
3. **Finalizar (30 s):** **soltar o Hold** (a vaca saiu). Em ~5 s o firmware
   finaliza sozinho: mostrar o LCD voltando a "Aproxime a vaca" e a sessão
   entrando no Histórico. Comentar que o botão verde existe apenas como
   contingência manual.
4. **Alerta (30 s):** fazer uma segunda ordenha da Mimosa com menos de 70% da
   produção da primeira — "Se a produção cai mais de 30%, o app avisa o
   produtor na hora."
5. **Desconexão/espera (30 s):** desligar o WiFi — "Sem internet o app avisa
   que está Desconectado e aguarda a conexão voltar, sem inventar dados."
6. **Histórico e gráficos (30 s):** mostrar o Histórico com filtros e a tela
   de gráficos com o comparativo e o lucro por vaca.
7. **Fechamento (30 s):** "R$ 2,80/litro vs R$ 2,50/kg de ração: o lucro de
   cada ordenha aparece na hora." Pergunta: abrir para dúvidas.

> Dica: deixe o app conectado ao Wokwi na tela inicial antes de começar e
> teste o acesso ao broker público uma vez antes (a rede da feira pode
> bloquear a porta 1883 — nesse caso, o app fica "Desconectado" em espera).
