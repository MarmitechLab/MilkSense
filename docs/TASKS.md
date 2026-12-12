# MilkSense — Plano de execução por tarefas

Cada tarefa é pequena, tem critério de aceite verificável e um entregável concreto.
Convenção: nenhuma tarefa é considerada pronta sem `flutter analyze` limpo e os testes
citados passando.

## Estrutura do repositório

```
milksense/
├── app/          # aplicativo Flutter (Android/iOS/Web/macOS)
├── firmware/     # código ESP32 para o Wokwi (fase posterior)
├── specs/        # protótipos HTML e design system (referência visual)
└── docs/         # este plano e decisões
```

---

## Fase 0 — Fundação

### T1. ✅ Scaffold do projeto Flutter + estrutura de pastas
- **Passos**: `flutter create` em `app/`, criar `lib/models`, `lib/services`,
  `lib/screens`, `lib/widgets`, `lib/theme`, `test/`.
- **Aceite**: `flutter analyze` sem issues; `flutter test` verde com um smoke test
  que monta o app; `flutter build web` (ou `flutter run -d chrome`) funciona.
- **Entregável**: app vazio que compila e testa.

### T2. ✅ Design tokens (tema)
- **Passos**: traduzir `specs/milksense_design_system.md` para `ThemeData`
  (cores, tipografia Poppins/Roboto, spacing, shapes, motion) em `lib/theme/`.
- **Aceite**: teste unitário validando as cores-chave (`primary`, `milk-blue`,
  `feed-orange`, `price-purple`, `error`); widget test mostrando um texto com a
  fonte/escala esperada.
- **Entregável**: `AppTheme` reutilizável e testado.

### T3. ✅ Componentes base reutilizáveis
- **Passos**: `AppCard`, `StatusBadge`, `MetricTile`, `PrimaryButton`,
  `AlertCard`, `FilterChip` seguindo as specs.
- **Aceite**: widget test para cada componente (texto, cor de estado, ação de
  clique). Golden tests ficam para a fase de polimento.
- **Entregável**: biblioteca de widgets em `lib/widgets/`.

### T4. ✅ Navegação com bottom navigation (4 abas)
- **Passos**: shell com `Home`, `Histórico`, `Vacas`, `Gráfico` e rotas.
- **Aceite**: widget test navegando entre as 4 abas e verificando o título.
- **Entregável**: navegação funcional com telas vazias.

---

## Fase 1 — Domínio e dados

### T5. ✅ Modelos de domínio + JSON
- **Passos**: `Vaca`, `LeituraOrdenha`, `SessaoOrdenha`; `fromJson`/`toJson`
  compatíveis com o payload MQTT do firmware.
- **Aceite**: testes de ida-e-volta JSON e tolerância a campos ausentes.
- **Entregável**: `lib/models/` testado.

### T6. ✅ Regras de negócio (lucro e alerta)
- **Passos**: `lucro = litros*2.80 - racao*2.50`; alerta quando
  `litros < anterior * 0.7`; formatação pt-BR (vírgula decimal).
- **Aceite**: testes de tabela cobrindo bordas da regra de 30% e do lucro.
- **Entregável**: `lib/domain/` (ou `services/`) com testes.

### T7. ✅ Repositório com fonte fake
- **Passos**: `OrdenhaRepository` expondo `Stream<LeituraOrdenha>` e histórico;
  implementação `FakeOrdenhaSource` com dados de Mimosa/Estrela.
- **Aceite**: testes de stream emitindo sequência e de histórico filtrado por vaca.
- **Entregável**: dados ao vivo simulados no app, sem MQTT.

### T8. ✅ Persistência local do histórico
- **Passos**: salvar/carregar sessões com `shared_preferences` (ou `hive`).
- **Aceite**: teste de repositório persistindo e recarregando; histórico sobrevive
  a recriação do app.
- **Entregável**: histórico persistente.

---

## Fase 2 — MQTT

### T9. ✅ Serviço MQTT isolado
- **Passos**: `MqttService` com `mqtt_client`: conectar em `broker.hivemq.com:1883`,
  assinar `milksense/vaca` e `milksense/alerta`, publicar `milksense/comando`,
  expor estado `connected/disconnected`, reconexão.
- **Aceite**: testes com um cliente fake injetado (mensagem → evento; comando →
  publish; queda → estado desconectado).
- **Entregável**: serviço testável sem rede (`MqttClientAdapter` + `MqttServerClientAdapter`).

### T10. ✅ Integração MQTT + fallback mock
- **Passos**: `MqttOrdenhaSource` implementando a mesma interface de T7;
  se desconectado, não emite leituras e sinaliza "Desconectado" na UI.
- **Aceite**: teste alternando status conectado/desconectado e verificação do badge.
- **Entregável**: app com dados reais quando conectado; sem conexão, badge
  "Desconectado" e tela em espera (sem dados fictícios).

---

## Fase 3 — Telas

### T11. ✅ Home — Ordenha ao Vivo
- **Aceite**: widget test com dados fake mostrando vaca, 4 métricas, botão
  "Finalizar Ordenha" e toast; alerta aparece só quando a regra dispara.
- **Entregável**: tela fiel a `specs/home_ordenha_ao_vivo/code.html`.

### T12. ✅ Histórico + filtros
- **Aceite**: widget test com 4 sessões filtrando por Todas/Mimosa/Estrela.
- **Entregável**: tela fiel a `specs/hist_rico_da_ordenha/code.html`.

### T13. ✅ Detalhe da vaca
- **Aceite**: widget test com perfil, UID, média e gráfico de 7 dias.
- **Entregável**: tela fiel a `specs/detalhe_da_vaca_mimosa/code.html`.

### T14. ✅ Gráfico Produção vs Lucro
- **Aceite**: widget test/`fl_chart` renderizando linha, donut e destaques.
- **Entregável**: tela fiel a `specs/gr_fico_produ_o_vs_lucro/code.html`.

### T15. ✅ Lista de vacas (item "Vacas" do nav)
- **Aceite**: widget test listando Mimosa e Estrela e abrindo o detalhe.
- **Entregável**: tela fiel a `specs/vacas_rebanho/code.html` ("Vacas do Rebanho").

---

## Fase 4 — Hardware e apresentação

### T16. ✅ Firmware ESP32 + MQTT (Wokwi)
- **Passos**: WiFi + PubSubClient, publicar JSON a cada 2 s em `milksense/vaca`,
  assinar `milksense/comando` (`FINALIZAR`), manter LCD.
- **Aceite**: Serial Monitor mostrando publish; comando zera contadores e mostra
  "Aproxime a vaca".
- **Entregável**: sketсh em `firmware/` + simulação no Wokwi.

### T17. ✅ Teste ponta a ponta
- **Aceite**: roteiro da Fase 5 do plano original executado (cartões, queda de
  produção, desconexão).
- **Entregável**: checklist preenchido e roteiro de apresentação
  (`docs/T17_TESTE_E2E.md` + roteiro automatizado em `test/e2e/roteiro_fase5_test.dart`).

---

## Backlog pós-entrega

Limitações conhecidas da persistência e evoluções planejadas:
[`docs/MELHORIAS_PENDENTES.md`](MELHORIAS_PENDENTES.md).
