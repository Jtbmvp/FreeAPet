# FreeAPet — Auditoria de jogo (2026-12-01)

**Âmbito:** auditoria só de leitura. Nada foi alterado no place, no Studio ou nos repositórios.

**Fonte de verdade:** o place aberto no Studio (109653985388163, PlaceVersion 397, com alterações por gravar).
- Lido através do dump do baseline: `C:\Users\duart\FreeAPet-Backups\baseline-20261201-1521\studio\script-sources.luau.txt`. As referências `dump:<linha>` apontam para esse ficheiro.
- Inspeção ao vivo com `execute_luau` (contagens de instâncias, SpawnAreas, Zones).

**Vídeo de gameplay: NÃO ENCONTRADO.**
- Procurei `.mp4/.mov/.mkv/.webm` em Videos, Downloads, Desktop, OneDrive, no workspace do bot (sem pasta `uploads`) e nas pastas de projeto.
- Os únicos vídeos são de 2026-08/09/10, anteriores ao FreeAPet (as primeiras notas do projeto são de 2026-11-07). Não são do jogo.
- O FFmpeg/FFprobe também não está instalado.
- **Nenhuma conclusão desta auditoria vem de vídeo.**

**Capturas de substituição:**
- Tentei capturas novas pela MCP (`screen_capture`): saíram vazias, porque o viewport não renderiza. É uma limitação conhecida das sessões MCP neste PC.
- Não iniciei nenhum playtest no place partilhado.
- Usei as capturas reais de playtests no Studio feitas pela equipa entre 20 e 30 de novembro, copiadas para `screenshots/studio/` (o nome traz a data).
- Atenção: a conta de teste tem um saldo artificial ($66k–117k) e relógios de teste adiantados. Os valores de dinheiro e timers nessas capturas não representam um jogador novo.

Referência de mercado cruzada: `CURRENT_MARKET_RESEARCH.md` (§2.4, §2.7, §3).

---

## 0. Resumo executivo

O FreeAPet tem **muita superfície e pouco núcleo**.
- Há cerca de 25 sistemas (viagem com portal animado, interiores com cutscene, 4 NPCs com missões, daily, roda, 1v1 entre servidores, tutorial, research, trade, índice, leaderboard, ciclo de dia).
- Mas a ação central (encontrar → apanhar → ver a criatura render) só tem **6 espécies selvagens em 2 biomas**.
- Essa ação está **dividida em dois jogos diferentes**:
  - no jogo publicado, as batalhas estão desligadas (`Battle.enabled = false`);
  - no Studio estão ligadas, porque `Debug.enabled = RunService:IsStudio()`.
- Metade dos biomas para onde o Travel leva (Ice e Forgotten Kingdom) não tem nenhum spawn selvagem.
- O HUD tem cerca de 15 elementos permanentes, com dois estilos visuais misturados.
- A monetização está desligada (`Commerce.enabled = false`; a Store só mostra "Coming soon").

Veredicto: não vale a pena polir o conjunto atual. Recomendo **REWORK do core loop** para uma ação de captura física e imediata, com a base como motor de retenção.
- A batalha por turnos fica como camada opcional (boss/PvP), alinhada com a direção A do `CURRENT_MARKET_RESEARCH.md` §3.
- **REMOVE** dos sistemas que só existem como fricção: interiores debaixo do mapa como requisito, viagem a pé até NPCs, ciclo de dia sem função clara, research e trade desligados.

---

## 1. Inventário de sistemas (estado real)

Legenda: ✅ funcional · 🟡 incompleto ou com bugs · 🔴 só planeado ou desligado · ❓ não verificado.

| Sistema | Estado | Evidência |
|---|---|---|
| Coleção de criaturas | 🟡 | `Shared.Config.Species`: 9 espécies (3 starters + 6 selvagens), mais 4 exclusivas de missão registadas em runtime (`NpcQuests.QuestData`). |
| Starters | ✅ | `StarterService`, `Progression.starters` = Glimmouse/Plazadillo/Spoutle, todos Common. 2.º e 3.º starters desbloqueiam aos níveis 10 e 20 (`Progression.unlocks`). |
| Biomas | 🟡 | `Config.Biomes` só tem Forest e Desert. As ilhas Ice e Kingdom existem no mapa e no Travel, mas `Map.SpawnAreas` só tem PetSpawn_* de Forest e Desert (verificado ao vivo). Volcanic e Toxic Wasteland: 🔴 (cartão "???" Coming Soon, `04_travel_panel`). |
| Bases pessoais | ✅ | `BaseService`/`HomeService`, `Map.Bases` Base_1..5 (5 plots por servidor). As criaturas na base geram Cash/s (`Economy`, `AnimalMath.IncomeFactor`). Rendimento offline de 25 % até 8 h (`Economy.offlineIncomePercent`). |
| Encontros selvagens | ✅ | `AnimalService` + `WildSpawnPlacement`: 10 por bioma (máximo 12), respawn 20 s, TTL 300 s, wander lento (`Config.Gameplay.spawning`). |
| Batalha por turnos | 🟡 **desligada ao vivo** | `Config.Battle.enabled = false` (dump:4113). `BattleMath.Enabled()` = `Battle.enabled or (IsStudio and Debug.enabled)` (dump:3985-3990). No Studio funciona: 4 golpes, tipos Forest/Desert/Neutral, `08_battle_wild`. |
| Captura com cápsula | 🟡 | Com batalha: a cápsula é usada dentro da batalha (`Battle.capsule`, preço $50, chance por raridade). Sem batalha (jogo publicado): "hold to catch" de 2 s a 12 studs (`Gameplay.capture`) → `CarryService` leva a criatura ao colo para a base. É um ramo diferente em `WorldInteractionService` (dump:42112). |
| Missões NPC | 🟡 | 4 NPCs nos interiores (Old Nuka, Sir Gareth, Bram, Dr. Amira), `NpcQuestServer`. Testado de ponta a ponta só o iglu; cabana com capturas reais NOT RUN (nota de 2026-11-29). |
| Lojas | 🔴 | `Commerce.enabled = false`. `StoreService` devolve itens "Coming soon" com `enabled=false` (dump:46555). A venda de pets (`HudCommerceService`) também está atrás do Commerce. |
| Inventário | ✅ | `InventoryService`, `UI.InventoryPanel`, capacidade 24 em 6 colunas (`Config.Inventory`). |
| Raridades | 🟡 | 9 tiers em `RarityStyle`, mas só 3 com multiplicador (Common/Uncommon/Rare, `Config.Rarities`). **Nenhuma espécie acima de Rare.** Epic → Forbidden são só cores. |
| Progressão | 🟡 | Nível do jogador e dos pets (máximo 30), estágios Baby/Juvenile/Adult (níveis 1/5/15), 2 missões fixas (CaptureOne, WinThree). Research (`Config.Research`, `ResearchTab`) existe, mas não aparece no HUD atual. |
| Multiplayer | 🟡 | Leaderboard, 1v1 entre servidores (`MatchmakingServer`, `PvpBattle`), trade desligado (`Gameplay.trade.enabled = false`, SEC-TRADE-01), Friend boost (`FriendBoostService`). Teleporte real do 1v1 NOT RUN, porque só funciona publicado. |
| Zonas seguras | ✅ | `ZoneService`, `PlayerMutationGuard`. O overlay de debug mostra "Safe: false / Zone: Base" (`01_hud_base`). |
| Travel / portal | ✅ | `BiomeTeleportServer` + `TravelPortalClient` (cerca de 5 s de animação por viagem, testado nos 6 destinos a 2026-11-22). Não há paraquedas no código. |
| Interiores | ✅ | 4 salas debaixo do mapa (y≈-400) com porta, cutscene e Leave (`InteriorDoorsServer`, `InteriorTransitionClient`). |
| Daily / roda | ✅ | `DailyRewardServer`: 7 dias + roda com 8 prémios. |
| Tutorial | 🟡 | `TutorialServer`/`TutorialClient`, 5 passos. O passo 3 é "Back to your base" (`02_tutorial_step3`): obriga a andar e a viajar antes de fechar o loop. |
| Música / som | 🟡 | `IslandMusic`, `IceAmbience`, `KingdomAmbience`, `UIButtonSounds`. `Sounds.musicDesert` = "PLACEHOLDER: same as the plaza" (dump:4648). SoundService vazio (sem SoundGroups). |
| Ciclo de dia | 🟡 | `DayCycleService`, "DAY ENDS IN 9:35" sempre no HUD. A duração de 10 min ainda está marcada "OPEN #3: for testing" (dump:4357). Não há explicação in-game do que acontece no fim do dia. |
| Persistência | ✅ | ProfileStore (`Vendor.ProfileStore`), `ProfileMigration`, dados dos MIDAS em `data.npcQuests`/`dailyReward`/`luckyWheel`. |
| Segurança de remotes | ✅/🟡 | 27 handlers de servidor. Os que li validam tipo, distância (`TALK_DISTANCE`/`ITEM_DISTANCE` = 14), `busy[]` e cadência (0,25–0,5 s em HudCommerce e NpcDialog). Não auditei os 27 linha a linha. |
| Performance | 🟡 | Workspace com 63 339 BaseParts, só 124 MeshParts, 214 luzes, 129 emissores e StreamingEnabled ligado. ServerStorage com **107 516 peças em 61 backups**. Mobile ❓ (não medido). |

---

## 2. Pontuações (0–10)

| Área | Nota | Justificação curta |
|---|---|---|
| GUI / HUD | **4** | Estilo "stud" com personalidade e boa legibilidade dos botões grandes. Mas são cerca de 15 elementos fixos com 2 linguagens visuais (botões de textura stud vs. painéis escuros planos da Leaderboard e da Quests), nametags sobrepostas, ícones sem rótulo, timers partidos e HUD por cima da batalha. |
| Mundo / mapa | **6** | Ilhas temáticas fortes e coesas (stud), interiores cuidados. Mas 2 das 4 ilhas jogáveis não têm criaturas, a escala é grande para um loop sem conteúdo e o acesso é feito por menus de viagem. |
| NPCs | **4** | Modelos R15 com traje próprio (`07_npc_bram`), mas estão escondidos em salas debaixo do mapa, com missões do tipo "vai buscar 5" e só um prémio único. Andar até lá é fricção. |
| Lojas / economia | **2** | A loja está desligada e não há onde gastar além das cápsulas. As escalas não batem: rendimento de $1–2,4/s contra cápsula de $50, missão de $750–1000 e daily de $100–1000. |
| Criaturas | **5** | Arte e animação próprias (clips por espécie em `OriginalPets.Clips`, 3 estágios). Só 6 selvagens, sem nada acima de Rare. |
| Batalha | **4** | Funciona, tem câmara, efeitos por golpe, storyboard (1 341 linhas) e PvP. Mas está desligada ao vivo, é lenta para o mercado (§2.7 do market research) e tem problemas de UI (`08_battle_wild`). |
| Captura | **3** | Ao vivo é "segurar 2 s e carregar ao colo". Não há skill, surpresa ou espetáculo; a raridade fica visível antes de se apanhar. |
| Progressão | **3** | Só 2 missões fixas. Nível máximo 30. Os desbloqueios (Lv 15 trade) levam a sistemas desligados. Research existe mas está invisível. |
| Onboarding | **3** | Tutorial de 5 passos com caminhada e viagem pelo meio. O primeiro prémio depende de andar até um selvagem e voltar à base. |
| Qualidade de produção | **5** | Ver a tabela abaixo. |

| Produção | Nota | Notas |
|---|---|---|
| Game feel | 5 | Cutscenes e portal bem feitos, mas longos: 5 s por viagem e cerca de 0,8 s de fade por porta. |
| SFX | 5 | Sons de UI e ambiências por ilha. Faltam sons de captura e de raridade (não verificado em áudio). |
| Música | 4 | Uma faixa por ilha, mas a do deserto é um placeholder igual à da praça. |
| VFX | 6 | PixelVFX e efeitos de golpe próprios (`Battle.Fx.Moves.*`). |
| Câmara | 6 | BattleCamera e cutscenes com letterbox. |
| Performance | 5 | Mapa muito pesado em peças. Os 107k de backups em ServerStorage aumentam o ficheiro e o tempo de gravação. |
| Mobile | 3 | Não testado. O HUD tem botões pequenos sem rótulo no canto inferior direito, a nametag tem 11–14 px e a leaderboard ocupa cerca de 20 % da largura. |
| Dados | 7 | ProfileStore + migração. Trade desligado por segurança (bom). |
| Segurança | 7 | Validação no servidor coerente nos handlers lidos. |

---

## 3. Fundamentos postos em causa

1. **A batalha por turnos deve existir?**
   - Como porta de entrada da captura, não.
   - Cada captura com batalha custa 30–90 s, contra 2–27 s até ao primeiro prémio nos hits atuais (market research §2.4).
   - O nicho de turnos na Roblox vale 1–10K de CCU (§2.7).
   - A própria equipa desligou a batalha no jogo publicado, por isso hoje há dois loops.
   - **Decisão recomendada:** a batalha passa a opcional (boss cooperativo de bioma + 1v1 ranqueado) e reaproveita o código existente (`BattleService`, `PvpBattle`, Fx).
2. **Capturar é divertido?** Hoje não: segurar 2 s numa criatura que anda devagar ("wanderSpeed = 4 — slow, so catching is easy") não tem tensão. Precisa de gesto (atirar/mira/timing) e de revelação de raridade.
3. **Percebe-se em segundos?** Não. O ecrã inicial mostra 15 elementos de HUD, um timer "DAY ENDS IN" sem explicação, "Lv 15" com cadeado e 3 painéis de texto (`01_hud_base`).
4. **Anda-se demasiado?** Sim, e o jogo reconhece-o: criou um menu Travel com 6 destinos e 5 s de animação para compensar um mapa que separa as ilhas.
5. **Os NPCs criam fricção?** Sim. São 4 NPCs em salas debaixo do mapa, com porta, cutscene, "fala", "vai buscar 5" e volta. Ficam como sabor, não como porta para progressão.
6. **As bases são úteis?** São a melhor ideia do jogo (Cash/s, exibição, offline). Mantêm-se e passam a centro do loop.
7. **Há menus e mecânicas a mais?** Sim. São 25 sistemas, dos quais 4 estão desligados (Battle ao vivo, Commerce, Trade, Research sem botão).
8. **Identidade distinta?** A arte stud/low-poly toy com criaturas de anatomia própria é diferenciadora (market research §2.6). O conceito (apanhar animais, base com $/s) não é.
9. **Um core loop diferente funcionaria melhor?** Sim, a direção A "Throw-to-Catch" do market research, com a diferenciação feita pelas criaturas, habitats na base, evolução visível e co-op intencional.
10. **Um jogador novo voltaria?** Hoje teria pouco a que voltar: o daily e a roda dão cápsulas e $, há 6 criaturas para completar e não há meta visível.

---

## 4. Recomendações

Formato de cada uma: **[Ação · Prioridade] Título**, seguido de 1 Problema · 2 Evidência · 3 Porque importa · 4 Solução · 5 Referências · 6 Benefício · 7 Complexidade · 8 Riscos · 9 Critério de sucesso.

### P0 — Críticas

**R1 [REWORK · P0] Um só core loop: captura física → base**
1. Há dois jogos: ao vivo apanha-se a segurar e a carregar; no Studio apanha-se em batalha. Nenhum dos dois tem tensão.
2. `Config.Battle.enabled=false` (dump:4113), `BattleMath.Enabled` (dump:3985), ramo `battle` em `WorldInteractionService` (dump:42112), `Gameplay.capture.holdSeconds=2`, `wanderSpeed=4`.
3. O RFY mede a qualidade da sessão, o bounce e a retenção até D28 (DISCOVERY_ALGORITHM.md). O primeiro minuto decide.
4. A cápsula passa a ser atirada:
   - arco de mira + medidor de timing (PERFECT = mais sorte);
   - a criatura é revelada no impacto com flash da cor da raridade;
   - 1 toque = 1 tentativa, com resultado em menos de 3 s;
   - a criatura apanhada vai direta para a base (sem carry) e gera Cash/s.
   - A batalha sai do caminho da captura.
5. Throw Food For Animals, Shoot Arrows For Animals, Snipe For Animals e Throw a Seed (market research §1, §3A).
6. Primeiro prémio em 10–15 s, loop compreensível sem texto.
7. Alta: novo `CaptureService` + cliente de mira. Reaproveita `AnimalService`, `BaseService` e `CapsuleSequence`.
8. Parecer um clone dos "___ For Animals". A mitigação está em R6, R7 e R10.
9. Num playtest com 5 pessoas novas, a 1.ª captura acontece em ≤ 20 s em todas, sem instruções escritas. Funil de analytics `first_capture` ≥ 80 % dos jogadores nos primeiros 60 s.

**R2 [ADD · P0] Conteúdo mínimo por bioma (resolver as ilhas vazias e as raridades vazias)**
1. Ice e Kingdom não têm nenhum spawn. Não existe nenhuma espécie acima de Rare, apesar de 9 raridades no UI.
2. `Map.SpawnAreas` (ao vivo: só PetSpawn_* de Forest e Desert), `Config.Biomes` (Forest e Desert), `Config.Species` (9), `Config.Rarities` (multiplicador só em 3).
3. O Travel promete 4 ilhas e 2 estão vazias. A coleção acaba em minutos. Raridades sem criaturas são promessas falsas.
4. Mínimo para o lançamento: **4 biomas × 6 espécies = 24**, distribuídas por Common, Uncommon, Rare, Epic, Legendary e Mythic (1 por tier e por bioma).
   - Exotic, Ancient e Forbidden ficam reservadas a eventos e boss (Forbidden fora dos biomas, como já está decidido).
   - Cortar Volcanic e Toxic do UI até existirem: retirar o cartão "???".
   - As 4 exclusivas das missões (FrostPup, Wispling, TimberCub, PharaohScarab) entram como espécies de Ice/Kingdom/Forest/Desert.
5. Fish for Secret Animals (raridades secretas como gancho), Pet Simulator 99 (só como referência de escada de raridades).
6. Coleção com 20–40 min de objetivos, razão para viajar.
7. Alta, sobretudo na arte: o modelo + 3 estágios + clips por espécie custa caro. Para começar, reutilizar rigs com variações de cor e acessórios por tier.
8. A qualidade da arte cair. Exigir silhueta distinta por espécie (ANTI_AI_SLOP_CHECKLIST).
9. Cada ilha do Travel tem ≥ 6 espécies a spawnar, verificado por script em playtest. 0 tiers no UI sem pelo menos uma criatura.

**R3 [REWORK · P0] Primeira sessão em 60 s: cortar o tutorial de 5 passos e o percurso a pé**
1. O tutorial manda andar, viajar e voltar ("STEP 3/5 Back to your base"). O jogador começa no Lobby, longe da ação.
2. `02_tutorial_step3_20261130.jpg`, `TutorialClient` (870 linhas), spawn em `Lobby.Spawn` (645, 0.5, 3662), Forest no TP (1240, 21, 3545): cerca de 600 studs de distância.
3. O bounce mede-se no primeiro minuto (DISCOVERY_ALGORITHM.md, ONBOARDING_STANDARDS.md).
4. Spawn **na própria base**, virada para o vale do 1.º bioma.
   - Uma seta + uma frase ("Toca para atirar") → 1.ª captura → a criatura aterra na base e o $/s sobe com um número flutuante.
   - A seguir, uma "pista" de 3 objetivos (apanhar 3, comprar a cápsula melhor, chegar ao bioma 2) no lugar do tutorial modal.
   - O botão "Skip tutorial" deixa de ser preciso.
5. Steal An Egg (prémio aos 2–9 s), +1 Spider Arm (13 s), market research §2.4.
6. Menos bounce, PTR → sessão.
7. Média.
8. Os jogadores veteranos não podem ver o tutorial outra vez (usar a flag de perfil).
9. Funil `spawn → first_capture → first_income → second_capture` instrumentado. Mediana até à 1.ª captura < 20 s e até ao 1.º $/s < 30 s.

**R4 [REWORK · P0] HUD: de cerca de 15 elementos para 6, com uma linguagem visual**
1. O HUD tem demasiada coisa e 2 estilos.
   - O ecrã base tem nível, Pets, Index, Inventory, cadeado Lv 15, Store, $ + $/s, DAY ENDS IN, contador de cápsulas, Travel, Daily, Spin, Settings, Leaderboard, Quests e 3 ícones sem rótulo em baixo à direita, mais o 1v1.
   - Há nametags sobrepostas ("Baby Hopping Mushroom" por cima de "Baby Acorn Squirrel").
   - Os timers mostram "170:06:38" (formato de horas sem dias/"Ready").
   - Na batalha, o botão "Biomes" fica por cima do "Bag" e o 1v1 continua visível. O nome do selvagem aparece cortado ("Wild Acorn Squi").
2. `01_hud_base_20261129.jpg`, `04_travel_panel`, `08_battle_wild_20261120.jpg`, `10_nametag`, `DailyRewardClient` (formato do timer).
3. Clareza nos primeiros segundos, mobile (GUI_DESIGN_STANDARDS.md). Parece um "protótipo com tudo".
4. Fixos no HUD:
   - esquerda: moeda + $/s;
   - baixo-centro: o botão de atirar e a cápsula ativa (1 botão grande);
   - direita: 3 botões (Pets/Index unificados, Shop, Travel/Map).
   - Daily, Spin e Quests ficam num só botão "Rewards" com badge.
   - Fora do HUD: Leaderboard (física no Lobby + aba), DAY ENDS IN, cadeado Lv 15 e 1v1 (vai para o Lobby/arena).
   - Nametags só da criatura mais próxima ou ao passar por cima. Os timers usam o formato `Xd Yh` ou "PRONTO".
   - Na batalha e na viagem esconde-se todo o HUD.
   - Uma única família visual: o estilo stud dos botões, com os painéis escuros alinhados.
5. GUI_DESIGN_STANDARDS.md; Throw Food For Animals e Snipe For Animals (HUD mínimo, ver SCREENSHOT_REFERENCE_PLAN §HUD).
6. Leitura em menos de 3 s, cumpre o tamanho de toque em mobile.
7. Média (o `DesignUI.Core.Kit`/`Theme` já existe).
8. Perder funções. Mitigar com um mapa função → novo sítio antes de remover.
9. ≤ 6 grupos de HUD visíveis no estado normal. 0 sobreposições a 1280×720 e no Device Simulator iPhone SE / iPad. Alvos de toque ≥ 44 px.

**R5 [IMPROVE · P0] Produção segura: uma só fonte de verdade antes de reconstruir**
1. O Studio está à frente dos repositórios há dias, sem gravação, com várias equipas e PRs abertos (#8 com cerca de 10 sistemas). ServerStorage tem 61 backups com 107 516 peças.
2. Notas do projeto ("place NÃO gravado" em 2026-11-20…30), contagem ao vivo de ServerStorage, BACKUP_MANIFEST.md.
3. Qualquer crash do Studio ou sync do outro time (o build-sync substitui Server/Client/Shared inteiros) apaga trabalho. A reconstrução precisa de uma base limpa.
4. Seguir a decisão do dono:
   - a reconstrução numa place nova, ramo próprio, a partir do baseline `.rbxm`;
   - na cópia nova, não importar os backups de ServerStorage;
   - código só em ficheiros (Rojo), nada editado à mão no Studio;
   - checkpoint (tag + exportação) antes de cada fase.
5. —
6. Zero perda de trabalho, place mais leve.
7. Baixa a média.
8. Divergir da equipa do JB. Por isso a cópia é separada e o Atlas é avisado.
9. Place nova com 0 backups em ServerStorage. `rojo build` reproduz 100 % dos scripts. Cada fase com tag `phase-N`.

### P1 — Alto impacto

**R6 [REWORK · P1] Base = habitat da coleção (motor de retenção)**
1. A base é um cercado com criaturas soltas e nametags de $/s (`02_tutorial_step3`). Não mostra progresso nem coleção.
2. `BaseService`, `HomeService`, `BaseOwnerBillboards`.
3. O offline income e a exibição são a razão de voltar (market research §3 "Bases pessoais").
4. Habitats por bioma na base (espaço desbloqueável), pedestais para as raras, contador "12/24 descobertas" na própria base, upgrades de base (mais slots, $/s).
   - Visitas: likes de outros jogadores com um pequeno bónus.
5. Steal An Egg (plots), Grow a Garden (só para o padrão de plot visível).
6. D1 / D7.
7. Média a alta.
8. Custo de performance com muitas criaturas animadas. Usar LOD e animação só perto.
9. O D1 de testers (amostra pequena) melhora face à baseline. Em analytics, `base_upgrade_purchased` em ≥ 40 % das sessões > 10 min.

**R7 [REWORK · P1] Batalha por turnos → boss cooperativo e 1v1 opcional**
1. A batalha é lenta e obrigatória no Studio, desligada ao vivo. O 1v1 existe, mas a lista de espera aparece vazia e sem estado vazio (`09_1v1_panel`).
2. `Config.Battle`, `PvpBattle`, `MatchmakingClient`, `08_battle_wild`, market research §2.7.
3. Reaproveita muito código bom (Fx, câmara, storyboard) sem bloquear a captura.
4. Boss de bioma a cada 15 min no centro da ilha: até 4 jogadores contra 1, turnos simultâneos de 10 s, as equipas de 3 de cada um.
   - Recompensa: uma cápsula especial que dá acesso a Legendary+.
   - O 1v1 passa para um pad no Lobby, com estado vazio "Ninguém na fila — entra e esperamos por ti".
5. Creatures of Sonaria e Doodle World (só para o sistema de golpes e tipos). Throw a Friend for Monsters (co-op no loop).
6. Co-play intencional (sinal do Discovery), conteúdo de fim de jogo.
7. Média (o código já existe).
8. Equilíbrio dos tipos: hoje só há Forest e Desert (`Battle.typeChart`). É preciso acrescentar Ice e Kingdom.
9. ≥ 25 % das sessões > 15 min entram num boss. Boss completo em ≤ 3 min.

**R8 [ADD · P1] Economia com destino: loja de cápsulas e upgrades (soft currency)**
1. Não há onde gastar. Prémios e rendimento estão fora de escala.
2. `Commerce.enabled=false`, `StoreService` "Coming soon" (dump:46555), `Battle.capsule.price=50`, missões de $750–1000 (`03_quests_panel`), daily de $100–1000 (`05_daily_panel`), rendimento de $1–2,4/s (`01_hud_base`).
3. Sem ciclo ganhar → gastar → ficar mais forte, não há progressão sentida.
4. Escada de cápsulas: Básica → Boa → Ótima → Bioma, com sorte crescente e preço exponencial.
   - Upgrades: força do lançamento, sorte, slots da base.
   - Recalibrar daily, missões e roda para frações do preço do próximo upgrade, em vez de valores fixos.
   - Simular a curva antes (roblox-game-pipeline: design/economy sim).
5. PROGRESSION_AND_ECONOMY.md; Throw Food For Animals (upgrades de força e sorte).
6. Progressão clara, base para a monetização ética.
7. Média.
8. Inflação. Validar com uma simulação de 2 h de jogo.
9. Tempo até o primeiro upgrade comprável < 2 min. Nenhum prémio diário > 3× o rendimento de 10 min do jogador.

**R9 [REMOVE · P1] Viagem e interiores como requisito**
1. Andar até ilhas e salas debaixo do mapa obriga a 5 s de portal e cerca de 1 s de porta por viagem. As missões só se aceitam lá dentro.
2. `TravelPortalClient` (1 092 linhas, cerca de 5 s), `InteriorDoorsServer`, `NpcQuestServer` (`TALK_DISTANCE=14`).
3. Fricção sem diversão (market research §3 "NPCs a pé").
4. O Travel passa a instantâneo: fade ≤ 0,6 s. A animação do portal fica só na 1.ª visita a cada bioma.
   - Biomas em linha a partir da base (o lançamento leva à zona).
   - Missões aceites e entregues no painel Rewards.
   - Interiores e NPCs ficam como conteúdo opcional ("visita o Old Nuka para uma missão bónus"), não obrigatório.
5. Throw Food For Animals (zonas em linha), Snipe For Animals.
6. Mais tempo em ação por minuto.
7. Baixa a média.
8. Perde-se um trabalho visual bonito. Fica preservado no baseline e como extra.
9. ≥ 70 % do tempo de sessão em biomas/base (analytics de zona). Viagem média < 1 s.

**R10 [ADD · P1] Revelação de raridade + momento "secret"**
1. A raridade já está escrita na nametag antes de apanhar. Não há surpresa.
2. `NametagRenderer`, `RarityLabel`, `01_hud_base`.
3. A surpresa é o motor viral dos jogos de coleção (market research §2.1/§2.2).
4. Criaturas selvagens só com silhueta ou "?" até ao impacto.
   - Revelação com flash, som por tier e banner no servidor para Legendary+ ("X apanhou um MYTHIC!").
   - Cada bioma tem uma "Secret" de spawn raro.
5. Fish for Secret Animals.
6. Momentos partilháveis, co-play.
7. Baixa a média.
8. Spam de banners. Limitar a Legendary+.
9. Testers descrevem a revelação como o momento favorito no questionário pós-playtest.

### P2 — Polimento importante

**R11 [IMPROVE · P2] Nametags e legibilidade.** Hoje as nametags sobrepõem-se e o texto de raridade é pequeno (`01_hud_base`, `10_nametag`). Solução: uma nametag de cada vez (a mais próxima), máximo de 2 linhas, ocultação por distância de 40 studs. Critério: 0 sobreposições com 10 criaturas no ecrã.

**R12 [IMPROVE · P2] Timers e estados.**
- "170:06:38" e "Next in 23:59:59" em vez de "Pronto". A lista do 1v1 aparece vazia sem texto.
- Solução: formatador único (`Format`) com dias, "PRONTO" e estados vazios em todos os painéis.
- Critério: revisão de todos os painéis sem campos vazios ou números ≥ 100 h.

**R13 [REMOVE · P2] Ciclo de dia visível.** O "DAY ENDS IN" sem explicação ocupa o HUD (dump:4357, "for testing"). Pode servir para eventos (boss ao anoitecer); se não servir, sai. Critério: 0 elementos de HUD sem função explicada em ≤ 1 frase.

**R14 [IMPROVE · P2] Música e áudio.**
- A faixa do deserto é um placeholder (dump:4648) e não há SoundGroups.
- Solução: SoundGroups Music/SFX/UI com volumes nas Settings e uma faixa por bioma (roblox-game-score).
- Sons de lançamento, impacto, revelação por tier e "+$".
- Critério: cada ação do core loop tem um som, verificado numa checklist.

**R15 [IMPROVE · P2] Performance.**
- 63k peças no Workspace, com só 124 meshes.
- Solução: na place nova, fundir os cenários repetidos (montanhas clonadas, cerca de 14k peças) em MeshParts, e usar `RenderFidelity` e LOD.
- Critério: MicroProfiler em mobile simulado ≥ 50 FPS no Lobby e < 600 MB de memória no cliente (PERFORMANCE_STANDARDS.md).

**R16 [IMPROVE · P2] Analytics.** Hoje não há funis de AnalyticsService visíveis no código. Instrumentar `spawn`, `first_capture`, `first_income`, `upgrade`, `biome_2`, `boss_join`, `session_end`, mais economia (sources e sinks). Critério: dashboard com o funil completo após 24 h de testes.

### P3 — Futuro

**R17 [ADD · P3] Trade** (hoje desligado, SEC-TRADE-01): só depois de haver recuperação durável entre os dois perfis.

**R18 [ADD · P3] Volcanic e Toxic Wasteland:** só depois dos 4 biomas terem 6 espécies cada.

**R19 [ADD · P3] Evolução visível** (Baby → Juvenile → Adult já existe em `Progression.pet.stages`): mostrá-la como momento com animação, não só como escala.

**R20 [KEEP · P3] Daily e roda:** manter a mecânica, recalibrar os valores (R8) e juntar tudo num botão Rewards (R4).

---

## 5. Matriz KEEP / IMPROVE / REMOVE / ADD / REWORK

| Sistema | Ação | Prioridade |
|---|---|---|
| Core loop / captura | REWORK | P0 |
| Espécies e raridades | ADD | P0 |
| Onboarding / tutorial | REWORK | P0 |
| HUD | REWORK | P0 |
| Fonte de verdade / produção | IMPROVE | P0 |
| Bases | REWORK (centro do loop) | P1 |
| Batalha por turnos | REWORK (opcional: boss + 1v1) | P1 |
| Loja / economia | ADD | P1 |
| Travel / interiores / NPCs obrigatórios | REMOVE (como requisito) | P1 |
| Revelação de raridade | ADD | P1 |
| Nametags | IMPROVE | P2 |
| Timers e estados | IMPROVE | P2 |
| Ciclo de dia no HUD | REMOVE | P2 |
| Áudio | IMPROVE | P2 |
| Performance do mapa | IMPROVE | P2 |
| Analytics | ADD | P2 |
| Trade | ADD (mais tarde) | P3 |
| Volcanic / Toxic | ADD (mais tarde) | P3 |
| Evolução | ADD | P3 |
| Daily / roda | KEEP | P3 |
| Arte das criaturas (low-poly toy, clips próprios) | KEEP | — |
| Persistência ProfileStore / validação de remotes | KEEP | — |
| Research tree | REMOVE (até haver loop que a justifique) | P2 |

---

## 6. Testes desta auditoria

| Teste | Resultado |
|---|---|
| Localizar o vídeo do dono | FAIL: não existe nenhum vídeo do FreeAPet no PC. |
| ffprobe/ffmpeg | NOT RUN: ferramentas não instaladas. |
| Capturas novas no Studio (screen_capture) | FAIL: o viewport sai vazio. |
| Playtest | NOT RUN: place partilhado; não se iniciou playtest. |
| Inventário por dump do código | PASS: 384 scripts listados. |
| Inspeção ao vivo de SpawnAreas, Zones, contagens | PASS |
| Mobile / Device Simulator | NOT RUN: precisa de verificação manual. |

**Para fechar a auditoria visual:** o dono grava 3–5 minutos de gameplay real (jogo publicado, conta nova) e põe o MP4 em `C:\Users\duart\Videos\FreeAPet\`. Também é preciso instalar o FFmpeg (`winget install Gyan.FFmpeg`) ou autorizar a instalação.
