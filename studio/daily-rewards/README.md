# Recompensa diária e roda da sorte (MIDAS, 2026-11-29)

## Ficheiros → Studio
- `RewardData.luau` → `ReplicatedStorage.DailyRewards.RewardData` (ModuleScript): prémios dos dias, segmentos e pesos da roda.
- `DailyRewardServer.server.luau` → `ServerScriptService.DailyRewardServer` (Script).
- `DailyRewardClient.client.luau` → `StarterPlayer.StarterPlayerScripts.DailyRewardClient` (LocalScript).
- Remotes (criar à mão, se faltarem): `ReplicatedStorage.DailyRewards.Remotes.{State, Request, Result}` (RemoteEvent).

Desde 2026-11-29 nenhum destes sistemas dá pets: só Cash, Pet Capsules e spins extra. O código do servidor já não tem caminho para dar um pet.

## Recompensa diária (sequência de 7 dias)
Pode reclamar-se de 24 em 24 h (os.time no servidor). Se passarem 48 h desde a última vez, volta ao dia 1. Depois do dia 7, o ciclo recomeça.

| Dia | Prémio |
|---|---|
| 1 | $1000 |
| 2 | 1 Capsule + 1 spin |
| 3 | $2500 |
| 4 | 2 Capsules + 1 spin |
| 5 | $5000 |
| 6 | 3 Capsules + 1 spin |
| 7 | $15000 + 5 Capsules |

## Roda da sorte
1 spin grátis a cada 24 h, mais os spins extra da sequência (o grátis gasta-se primeiro). O resultado é sorteado no servidor; o cliente só anima até ao segmento que recebe.

| Prémio | Probabilidade |
|---|---|
| $500 | 22% |
| 1 Capsule | 18% |
| $1500 | 18% |
| 2 Capsules | 12% |
| $4000 | 12% |
| 3 Capsules | 8% |
| $7500 | 7% |
| 5 Capsules (jackpot) | 3% |

## Detalhes
- Dados no perfil ProfileStore (`PlayerDataService`): `dailyReward = { day, lastClaim }` e `luckyWheel = { lastFree, extra, total }`. O dinheiro passa por `PlayerStateService.AddCash` e as cápsulas por `data.capsules`. Grava com `SaveNow`. Recusa pedidos se houver outra operação em curso no perfil ou se o jogador estiver em batalha. Cada ação tem limite de cadência.
- HUD: coluna de botões pequenos (64x64, só ícone) por baixo da engrenagem das Settings: Daily 🎁 (slot 1) e Spin 🎡 (slot 2) vêm deste cliente; o botão da Leaderboard 🏆 (slot 3) é do `DesignUI/Screens/HUD.luau` e abre o painel à esquerda da coluna. Ponto vermelho quando há algo disponível. O popup diário abre sozinho ao entrar, se houver recompensa. O som de clique vem do UIButtonSounds; a roda tem tique por segmento e som de prémio (som maior no jackpot e no dia 7).
- Studio: `ServerStorage.DailyRewardStudioTest` (só no Studio) avança o relógio desse jogador, para testar as regras das 24 h e das 48 h.
