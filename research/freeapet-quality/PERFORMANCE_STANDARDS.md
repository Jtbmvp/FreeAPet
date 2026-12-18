# Performance: normas para o FreeAPet

Versão 1, 2026-12-01.

**Porque importa para o Discovery:**
- Um crash ou um carregamento longo no telemóvel conta como **first-play bounce de menos de 60 s** [O: o bounce é sinal principal].
- Comunidade [C, DevForum t/4684575]: telemóveis fracos que crasham inflacionam o bounce.
- Jogadores [V, GameAnalytics]: 44% usam telemóvel e PC, 11,6% só telemóvel.

Esta tarefa não fez medições no FreeAPet. Os valores-alvo abaixo são **[J]** para orientar a auditoria. As ferramentas são as oficiais da Roblox (MicroProfiler, Developer Console, Script Profiler, Scene Analysis).

## 1. Orçamentos (alvos a medir num telemóvel fraco, ex.: preset Galaxy A06 no Device Simulator e um aparelho real)

| Métrica | Alvo |
|---|---|
| Tempo de entrada até poder lançar | ≤ 8 s em 4G; ≤ 15 s no pior caso |
| FPS em jogo | ≥ 30 estável no telemóvel fraco; ≥ 60 no desktop médio |
| Memória do cliente | Abaixo de cerca de 1,2 GB no telemóvel fraco (verificar no Developer Console > Memory) |
| Criaturas animadas visíveis | Limite por cliente (ex.: 40); as mais longe passam a impostor ou ficam paradas |
| Partículas | Taxa baixa por defeito; um "reduzir efeitos" nas Settings corta-as para metade |
| Strokes de UI visíveis | Abaixo de cerca de 300 (staff, citado pelo JoCoding) |
| Remotes | Sem disparos por frame. Agrupar atualizações de Cash a 1 Hz ou menos |

## 2. Regras de construção
1. **StreamingEnabled ligado.** O código do cliente nunca assume que uma parte do mapa existe (`WaitForChild` com timeout, `StreamingIntegrity`/`ModelStreamingMode` conforme o modelo).
2. **ReplicatedFirst leve.** Loading screen só com o essencial. Pré-carregar (`ContentProvider:PreloadAsync`) só os assets do primeiro ecrã (tier 0). O resto em segundo plano.
3. **Meshes low-poly** (é a direção de arte, também é uma vantagem): reutilizar meshes e texturas por bioma; `CollisionFidelity` Box/Hull nas decorações; `CanQuery`/`CanTouch` desligados onde não são precisos; decorações `Anchored` e sem colisão.
4. **Criaturas:** um `Animator` local no cliente para as da base. O servidor não anima. Pooling dos modelos de criaturas selvagens no vale.
5. **BillboardGui:** `MaxDistance` em todos. Agrupar em pool.
6. **Fontes:** poucas combinações de fonte e tamanho; um atlas cheio pisca no telemóvel (staff, via JoCoding).
7. **Física do lançamento:** a trajetória é calculada no servidor (autoridade) e simulada no cliente para efeitos visuais. Não usar partes físicas não ancoradas por cada lançamento de cada jogador.
8. **Luz:** sombras e `Future` com moderação. Testar o aspeto e os FPS no telemóvel com a qualidade gráfica baixa.

## 3. Fiabilidade
- ProfileStore com session locking (já em uso). Gravação a cada mudança importante e no `PlayerRemoving`/`BindToClose`. Testar a reentrada logo a seguir.
- Validar no servidor todos os remotes (tipo, NaN, alcance, rate limit). O lançamento é só "pedido de lançamento com força X ∈ [0,1]"; o servidor decide o resultado.
- `ProcessReceipt` idempotente.
- As esperas no mapa terminam com um aviso em vez de bloquear (fix recente no repo, commit 1720f9e).

## 4. Processo de verificação (por update)
1. Device Simulator: preset de telemóvel fraco, tablet e desktop. Screenshots.
2. MicroProfiler durante 60 s de lançamentos seguidos num servidor com 8 jogadores (teste ao vivo com pessoas ou com bots).
3. Developer Console: memória por categoria antes e depois de 10 min (à procura de fugas).
4. Registar os números num `TESTING_REPORT` do update. Não dizer "passou" sem medição.
