# Recompensa diária e roda da sorte (MIDAS, 2026-11-29)

## Ficheiros → Studio
- `RewardData.luau` → `ReplicatedStorage.DailyRewards.RewardData` (ModuleScript): prémios dos dias, segmentos e pesos da roda.
- `DailyRewardServer.server.luau` → `ServerScriptService.DailyRewardServer` (Script).
- `DailyRewardClient.client.luau` → `StarterPlayer.StarterPlayerScripts.DailyRewardClient` (LocalScript).
- Remotes (criar à mão, se faltarem): `ReplicatedStorage.DailyRewards.Remotes.{State, Request, Result}` (RemoteEvent).

## Recompensa diária (sequência de 7 dias)
Pode reclamar-se de 24 em 24 h (os.time no servidor). Se passarem 48 h desde a última vez, volta ao dia 1. Depois do dia 7, o ciclo recomeça.

| Dia | Prémio |
|---|---|
| 1 | $100 |
| 2 | 1 Capsule + 1 spin |
| 3 | $250 |
| 4 | 2 Capsules + 1 spin |
| 5 | $500 |
| 6 | 3 Capsules + 1 spin |
| 7 | Pet Rare (Branch Deer ou Sun Camel) + $1000 |

## Roda da sorte
1 spin grátis a cada 24 h, mais os spins extra da sequência (o grátis gasta-se primeiro). O resultado é sorteado no servidor; o cliente só anima até ao segmento que recebe.

| Prémio | Probabilidade |
|---|---|
| $50 | 25% |
| $150 | 20% |
| 1 Capsule | 18% |
| Pet Common | 10% |
| $400 | 10% |
| 3 Capsules | 8% |
| Pet Uncommon | 6% |
| Pet Rare | 3% |

Os pets saem das espécies selvagens dessa raridade (os iniciais e os exclusivos dos NPCs ficam de fora). Entram pelo sistema normal (`AnimalService.Restore` + `HomeService.Receive`: base, ou inventário; marca o Index).

## Detalhes
- Dados no perfil ProfileStore (`PlayerDataService`): `dailyReward = { day, lastClaim }` e `luckyWheel = { lastFree, extra, total }`. O dinheiro passa por `PlayerStateService.AddCash` e as cápsulas por `data.capsules`. Grava com `SaveNow` (ou `SaveConfirmed` + `PlayerMutationGuard` quando sai um pet). Recusa pedidos se houver outra operação em curso no perfil ou se o jogador estiver em batalha. Cada ação tem limite de cadência.
- HUD: dois quadrados novos, "Daily" 🎁 e "Spin" 🎡, por baixo do Store. São cópias do quadrado Index do próprio HUD, com ponto vermelho quando há algo disponível. O popup diário abre sozinho ao entrar, se houver recompensa. O som de clique vem do UIButtonSounds; a roda tem tique por segmento e som de prémio (ids do `Config.Sounds`).
- Studio: `ServerStorage.DailyRewardStudioTest` (só no Studio) avança o relógio desse jogador, para testar as regras das 24 h e das 48 h.
