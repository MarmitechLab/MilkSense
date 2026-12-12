# Melhorias pendentes — persistência do histórico

Documento de trabalho para evoluir a persistência depois da entrega atual.
Nada aqui bloqueia a apresentação: são correções de robustez e evolução.

**Estado atual (referência):**
- Histórico salvo em `shared_preferences`, chave `milksense.sessoes.v1`,
  como `StringList` de JSON (`SessaoOrdenha`).
- Carga no startup via `OrdenhaController.iniciar()` →
  `OrdenhaRepository.carregarHistorico()`.
- Gravação em dois caminhos: botão **Finalizar** do app (aguardado) e
  leitura vazia publicada pelo firmware ao **finalizar sozinho** (saída do
  cartão da vaca) ou pelo botão de contingência (fire-and-forget).

**Arquivos-chave:**
- `app/lib/services/historico_storage.dart`
- `app/lib/services/ordenha_repository.dart`
- `app/lib/services/ordenha_controller.dart`
- `app/lib/main.dart`
- `app/test/services/ordenha_repository_test.dart`
- `app/test/services/historico_storage_test.dart`

---

## P1. Aguardar a gravação iniciada pelo firmware (Wokwi)

**Problema:** quando a finalização vem do ESP32 (leitura vazia), a sessão é
inserida no histórico e persistida com `_persistirHistorico()`, que usa
`unawaited(storage.salvar(...))`. O salvamento não é aguardado nem tem
tratamento de erro.

**Impacto:** se o app for encerrado/morto logo após a finalização automática,
a sessão pode não chegar ao disco. Falhas de escrita também passam silenciosas.

**Proposta:**
- Tornar `salvar` observável no caminho da leitura vazia (ex.: manter a
  chamada assíncrona, mas registrar falhas e/ou enfileirar gravações).
- Opcional: `Future<void> _persistirHistorico()` com `try/catch` +
  `debugPrint`, e um `Future` em voo para permitir aguardar em testes.
- Não bloquear o handler do stream: enfileirar em vez de `await` direto.

**Arquivos:** `ordenha_repository.dart`, `historico_storage.dart`.

**Critérios de aceite:**
- [ ] Falha de `salvar` não derruba o app e é logada.
- [ ] Teste com storage que falha confirma que o estado em memória continua
      consistente.
- [ ] Teste confirma que a sessão do caminho de leitura vazia é gravada.

---

## P2. Tolerar registros corrompidos no histórico

**Problema:** `SharedPreferencesHistoricoStorage.carregar()` faz
`jsonDecode(linha) as Map<String, dynamic>` sem `try/catch`. Um único item
inválido lança e interrompe o carregamento de todo o histórico.

**Impacto:** histórico "some" da UI por causa de um registro ruim (versão
antiga, escrita interrompida, edição manual etc.).

**Proposta:**
- Ignorar linhas inválidas e continuar carregando as demais.
- Logar (`debugPrint`) a quantidade/índice dos registros descartados.
- Opcional: reescrever a lista saneada depois da carga.

**Arquivos:** `historico_storage.dart`.

**Critérios de aceite:**
- [ ] Lista mista (válidos + inválidos) carrega apenas os válidos.
- [ ] JSON de outro formato (lista, número, `null`) é descartado sem exceção.
- [ ] Teste cobrindo `SharedPreferences.setMockInitialValues`.

---

## P3. Evitar corrida entre carga inicial e novas sessões

**Problema:** `carregarHistorico()` faz `_historico.clear()` e
`addAll(carregadas)`. Se uma sessão nova for registrada enquanto o load
assíncrono ainda está em andamento, ela pode ser sobrescrita.

**Impacto:** perda de uma ordenha recém-finalizada logo após abrir o app.

**Proposta (escolher uma):**
1. **Merge**: carregar e combinar por identidade da sessão, preservando as
   que já estão em memória; ou
2. **Bloquear até carregar**: iniciar a fonte só depois de
   `carregarHistorico()` concluir (ex.: `await controller.iniciar()` antes de
   `source.conectar()`); ou
3. Marcar `_carregando` e enfileirar inserções até o load terminar.

**Critérios de aceite:**
- [ ] Teste: finalizar durante um storage com carregamento atrasado mantém a
      sessão nova.
- [ ] Teste: carga normal continua substituindo o estado inicial corretamente.
- [ ] Sem duplicação de sessões após o merge.

---

## P4. Definir retenção/limite do histórico

**Problema:** o histórico cresce indefinidamente em `shared_preferences`.

**Impacto:** crescimento do XML, leitura inicial mais lenta e uso de memória
em dispositivos modestos. Para anos de dados, `SharedPreferences` não é o
armazenamento adequado.

**Proposta:**
- Curto prazo: limitar a N sessões (ex.: 500) removendo as mais antigas, ou
  manter apenas os últimos 12 meses.
- Médio prazo: avaliar migração para SQLite/Drift com a mesma interface
  `HistoricoStorage` (o contrato já permite trocar a implementação).
- Se houver limite, documentar no README e mostrar no Histórico que registros
  antigos foram arquivados/removidos.

**Critérios de aceite:**
- [ ] Regra de retenção testada (ex.: 501 sessões → 500 persistidas).
- [ ] Nenhuma sessão recente é perdida.
- [ ] Interface `HistoricoStorage` preservada.

---

## P5. Backup/sincronização do histórico

**Problema:** os dados existem apenas no aparelho.

**Impacto:** troca de celular, reinstalação ou limpeza de dados elimina o
histórico. Não há visão consolidada de vários dispositivos.

**Proposta:**
- Curto prazo: exportar/importar JSON (compartilhar arquivo) para backup
  manual.
- Médio prazo: sincronização opcional (ex.: backend próprio ou Firebase),
  com resolução simples de conflito (mais recente vence / união por id).

**Critérios de aceite:**
- [ ] Exportação gera um JSON válido e reimportável.
- [ ] Importação não duplica sessões já existentes.
- [ ] Fluxo funciona offline e não bloqueia a UI.

---

## P6. Sessões legadas com `inicio == fim`

**Problema:** sessões gravadas antes da correção de duração têm
`inicio == fim`.

**Impacto:** gráficos e detalhe mostram duração zero para esses registros.
Não é um bug de código atual, apenas dado histórico.

**Proposta:**
- Aceitar como estão (recomendado, são poucas) **ou** aplicar uma migração
  única que preencha `fim` com `inicio + duração média` apenas para exibição.
- Se migrar, versionar a chave (ex.: `milksense.sessoes.v2`) para não
  reescrever a cada abertura.

**Critérios de aceite:**
- [ ] Decisão registrada neste documento.
- [ ] Se houver migração, teste garante que dados válidos não são alterados.

---

## P7. Alerta de queda com referência persistente

**Problema:** o firmware guarda a produção da última sessão de cada vaca
(`litrosUltimaMimosa` / `litrosUltimaEstrela`) **na RAM**. Um reboot do ESP32
zera a referência e a primeira ordenha após o reboot nunca gera alerta. Além
disso, a referência é por vaca, não por período (dia/semana).

**Impacto:** alerta de queda deixa de funcionar após queda de energia e não
detecta tendência gradual.

**Proposta:**
- Persistir a última produção por vaca na NVS (`Preferences` do ESP32).
- Opcional: receber do app a média dos últimos 7 dias (via tópico de
  configuração) e comparar com ela, não só com a sessão anterior.

**Critérios de aceite:**
- [ ] Após reboot, a primeira ordenha usa a referência persistida.
- [ ] Sem referência, não gera falso alerta.
- [ ] Alerta continua com os dados finais no payload (litros/ração/lucro).

---

## P8. Calibração da balança em hardware real

**Problema:** o firmware usa `set_scale(420.0)`, que corresponde à simulação
do Wokwi (~420 unidades por kg). Uma célula de carga real tem outro fator,
que depende do modelo/instalação.

**Impacto:** em hardware real, o consumo de ração pode sair com escala errada.

**Proposta:**
- Documentar o procedimento de calibração (peso conhecido → ajustar `scale`).
- Opcional: modo de calibração via botão/serial, salvando o fator na NVS.

**Critérios de aceite:**
- [ ] Procedimento documentado no README do firmware.
- [ ] Fator salvo persiste após reboot (se implementado).

---

## Ordem sugerida

| Prioridade | Item | Esforço | Risco se não fizer |
|---|---|---|---|
| 1 | P2 — tolerar JSON corrompido | Baixo | Histórico inteiro pode sumir |
| 2 | P1 — gravação da finalização confiável | Baixo/Médio | Perder sessão se o app fechar |
| 3 | P3 — corrida no startup | Médio | Perder sessão logo após abrir |
| 4 | P4 — retenção/limite | Baixo/Médio | Crescimento e lentidão |
| 5 | P5 — backup/sync | Alto | Dependência do aparelho |
| 6 | P6 — sessões legadas | Baixo | Apenas dados antigos |
| 7 | P7 — referência do alerta | Baixo/Médio | Alerta falha após reboot |
| 8 | P8 — calibração real | Baixo | Consumo errado no hardware |

> Observação: P1–P3 são correções de robustez e devem entrar antes de uma
> próxima apresentação. P4–P8 são evolução de produto/hardware.
