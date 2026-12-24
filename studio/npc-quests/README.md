# NPCs com missões nos interiores (MIDAS, 2026-11-29)

Um NPC em cada interior debaixo do mapa. Cada um dá uma missão curta e, quando a entregas, um prémio em Cash e Pet Capsules (uma só vez por jogador). Os 4 pets exclusivos (Frost Pup, Wispling, Timber Cub, Pharaoh Scarab) foram retirados a 2026-11-29: as missões já não dão pets.

| Interior | NPC | Missão | Prémio |
|---|---|---|---|
| Iglu (Ice) | Mr. Frost, boneco de neve VILÃO do bioma (desde 2026-12-18) | Sem missão (Frost Crystals removidos) | Nenhum |
| Castelo (Forgotten Kingdom) | Sir Gareth, cavaleiro fantasma | Acender 4 Spirit Braziers no Kingdom | $750 + 2 Capsules |
| Cabana (Forest) | Bram, lenhador | Apanhar 2 pets selvagens da Floresta | $1000 + 3 Capsules |
| Pirâmide (Desert) | Dr. Amira, arqueóloga | Encontrar 5 Golden Scarabs no deserto | $1000 + 3 Capsules |

## Ficheiros → Studio
- `QuestData.luau` → `ReplicatedStorage.NpcQuests.QuestData` (ModuleScript): NPCs, falas, missões, prémios (`reward = { cash, capsules }`) e `DescribeReward()`.
- `NpcQuestServer.server.luau` → `ServerScriptService.NpcQuestServer` (Script).
- `NpcQuestClient.client.luau` → `StarterPlayer.StarterPlayerScripts.NpcQuestClient` (LocalScript).
- `BuildNpcQuests.luau`: para correr uma vez no Edit. Cria os remotes (`ReplicatedStorage.NpcQuests.Remotes`), os NPCs (`Map.Interiors.<X>Interior.QuestNpc`) e os itens (`Workspace.NpcQuestItems`).

## Como funciona
- O servidor manda em tudo. O ProximityPrompt "Talk" fica no servidor; Accept e Claim validam a sessão de diálogo, a distância ao NPC (14 studs), a fase da missão e um limite de cadência. Os itens têm prompts do servidor com verificação de distância, e cada item só conta uma vez.
- Dados: o campo `npcQuests` no perfil do ProfileStore (PlayerDataService). É aditivo; a ProfileMigration mantém campos desconhecidos. O prémio entra com `PlayerStateService.AddCash` + `data.capsules`, no mesmo snapshot que marca a missão como "done", e grava logo com `SaveNow`. Recusa se houver outra operação no perfil (`PlayerMutationGuard.IsBusy`).
- Capturas (cabana): `ProgressionService.Outcome` é envolvido sem mudar o comportamento (o BattleService e o CarryService chamam-no depois de a captura estar no save). Conta as espécies com `biome == "Forest"`.
- Cliente: cartão de diálogo com efeito de máquina de escrever (Next / Accept / Claim reward / Close, Esc fecha), tracker "QUESTS" à direita, cartão "QUEST REWARD!" com os ícones de Cash e Capsule (HudImages), marcadores "!" / "..." / "?" por cima dos NPCs, e itens que só aparecem a quem tem a missão ativa. O clique usa o UIButtonSounds do jogo.
- Studio: `ServerStorage.NpcQuestStudioTest` (BindableFunction, só no Studio) faz o papel do disparo do prompt no QA automatizado (os prompts não aparecem nas sessões controladas pela MCP).

## Pendente / notas
- A missão da cabana precisa de capturas a sério. Não foi testada de ponta a ponta no QA rápido.

## Mr. Frost, vilão do bioma da neve (2026-12-18)
- Decisão do dono: o Mr. Frost é quem congela os pets (substitui a Isolde Hailstrom). Sem missão, sem prémio, sem boss fight.
- `BuildMrFrost.luau` (correr no Edit): o boneco vilão (`IglooInterior.QuestNpc`, escala 0.655, pivot = chão por raycast),
  as estátuas `IglooInterior.FrozenStatues` (Tusklet, SnowHorn, FrostClaw de `ServerStorage.PetsV3.Models` em blocos de gelo),
  a lareira e as luzes azuis (cores originais em atributos `Warm*`) e apaga `NpcQuestItems.FrostCrystal`.
- `MrFrostServer.server.luau` → ServerScriptService: prompt "Talk" + idle (balanço lento a partir do chão, respiração que só
  desce, inclinação da cabeça de vez em quando via `HeadRoot`).
- `MrFrostClient.client.luau` → StarterPlayerScripts: cena ameaçadora de 6 falas no CinematicDialogue (só cliente, nada gravado).
- A luz fria/escura do covil está em `../interiors/InteriorMood.client.luau` (perfil `LAIR` para `Igloo`).
- Perfis antigos: `data.npcQuests.Igloo` fica no save mas já não é lido nem mostrado (`QuestData.Order` sem "Igloo").
- Backups: `ServerStorage.NpcBackup_20261205.MrFrost_Friendly_20261218` e `.FrostCrystal_20261218`.
