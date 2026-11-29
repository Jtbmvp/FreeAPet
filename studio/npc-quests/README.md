# NPCs com missões nos interiores (MIDAS, 2026-11-29)

Um NPC em cada interior debaixo do mapa. Cada um dá uma missão curta e, quando a entregas, um pet exclusivo do bioma (uma só vez por jogador).

| Interior | NPC | Missão | Pet exclusivo |
|---|---|---|---|
| Iglu (Ice) | Old Nuka, pescador do gelo | Apanhar 5 Frost Crystals na ilha do gelo | Frost Pup (Neutral) |
| Castelo (Forgotten Kingdom) | Sir Gareth, cavaleiro fantasma | Acender 4 Spirit Braziers no Kingdom | Wispling (Neutral) |
| Cabana (Forest) | Bram, lenhador | Apanhar 2 pets selvagens da Floresta | Timber Cub (Forest) |
| Pirâmide (Desert) | Dr. Amira, arqueóloga | Encontrar 5 Golden Scarabs no deserto | Pharaoh Scarab (Desert) |

## Ficheiros → Studio
- `QuestData.luau` → `ReplicatedStorage.NpcQuests.QuestData` (ModuleScript): NPCs, falas, missões, pets e `Register()`.
- `NpcQuestServer.server.luau` → `ServerScriptService.NpcQuestServer` (Script).
- `NpcQuestClient.client.luau` → `StarterPlayer.StarterPlayerScripts.NpcQuestClient` (LocalScript).
- `BuildNpcQuests.luau`: para correr uma vez no Edit. Cria os remotes (`ReplicatedStorage.NpcQuests.Remotes`), os 4 pets em `ReplicatedStorage.Assets.Animals`, os NPCs (`Map.Interiors.<X>Interior.QuestNpc`) e os itens (`Workspace.NpcQuestItems`).

## Como funciona
- O servidor manda em tudo. O ProximityPrompt "Talk" fica no servidor; Accept e Claim validam a sessão de diálogo, a distância ao NPC (14 studs), a fase da missão e um limite de cadência. Os itens têm prompts do servidor com verificação de distância, e cada item só conta uma vez.
- Dados: o campo `npcQuests` no perfil do ProfileStore (PlayerDataService). É aditivo; a ProfileMigration mantém campos desconhecidos. O pet entra com `AnimalService.Restore` + `HomeService.Receive` (base, ou inventário se a base estiver cheia; marca o Index) e é gravado com `PlayerData.SaveConfirmed`, protegido pelo `PlayerMutationGuard`.
- Capturas (cabana): `ProgressionService.Outcome` é envolvido sem mudar o comportamento (o BattleService e o CarryService chamam-no depois de a captura estar no save). Conta as espécies com `biome == "Forest"`.
- Pets exclusivos: `QuestData.Register()` junta-os ao `Config.Species` e ao `Config.Battle.species` em runtime, no servidor e no cliente, sem mexer em Shared/Server/Client (fonte da equipa do JB). `biome = nil`, por isso nunca aparecem selvagens. Rarity Uncommon: com Rare entravam no sorteio do raro diário (DayCycleService), e de Epic para cima não há taxa de rendimento (decisão de economia por tomar).
- Cliente: cartão de diálogo com efeito de máquina de escrever (Next / Accept / Claim reward / Close, Esc fecha), tracker "QUESTS" à direita, cartão de prémio com o pet a rodar, marcadores "!" / "..." / "?" por cima dos NPCs, e itens que só aparecem a quem tem a missão ativa (o braseiro acende só para quem o acendeu). O clique usa o UIButtonSounds do jogo.
- Studio: `ServerStorage.NpcQuestStudioTest` (BindableFunction, só no Studio) faz o papel do disparo do prompt no QA automatizado (os prompts não aparecem nas sessões controladas pela MCP).

## Pendente / notas
- Para a integração ficar definitiva, a equipa do JB pode mover as 4 espécies para `Config/Species` e `Config/Battle` e tirar o `Register()`. Também faltam retratos 2D (o `PetPortraits` devolve "" para estas espécies).
- A missão da cabana precisa de capturas a sério. Não foi testada de ponta a ponta no QA rápido.
