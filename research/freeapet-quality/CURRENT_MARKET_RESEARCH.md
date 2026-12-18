# Mercado atual da Roblox (2026-10-06 → 2026-12-01)

Pesquisa feita a 2026-12-01. Legenda:
- **[M]** medido por nós a partir de dados públicos.
- **[V]** tracker ou fornecedor.
- **[O]** oficial.
- **[C]** comunidade.
- **[J]** juízo nosso.

## Fonte principal e limites

Dados de CCU [M/V]: repositório público **Sirrseals03/roblox-trend-tracker** (https://github.com/Sirrseals03/roblox-trend-tracker), clonado a 2026-12-01 13:03 UTC.
- Faz leituras horárias da API pública `games.roblox.com` de cerca de 6.000 jogos com 300 ou mais CCU, desde 2026-10-06.
- Usámos `data/games.csv`, `data/game_status.csv`, `data/rollups/` (pico, média e mínimo por dia), `data/insights.csv` (passes) e `data/styles.csv` (estilo, classificado por visão de IA).
- Não executámos nenhum script do repositório. Só lemos os CSV com um script nosso.

Limites:
1. **"Pico" é o maior valor horário visto pelo tracker desde 2026-10-06.** Não é o recorde histórico: um jogo lançado antes dessa data pode ter tido um pico maior antes.
2. Amostras horárias falham picos de minutos.
3. **"Criado" é a data de criação do universo.** O lançamento público pode ter sido mais tarde.
4. Há picos simultâneos em vários jogos de "steal" a **2026-10-10 e 2026-11-07** (ambos sábados). Steal An Egg chegou a 11,96M e 7,25M; Steal a Brainrot a 1,18M e 0,84M. Isto é compatível com eventos ao vivo agendados ("admin abuse"), mas **não confirmámos a causa.**
5. Receita, retenção e conversão de cada jogo são privadas. **Não as estimamos.**
6. Os outros trackers (RoMonitor, Rotrends, RoWatcher) não têm API e os termos do RoMonitor proíbem copiar dados. Os números de imprensa e trackers aparecem como [V], com intervalos.

---

## 1. Jogos candidatos: verificação (dados de 2026-12-01)

Ligações: `https://www.roblox.com/games/<place id>`.

| Jogo (place id) | Estúdio | Criado | Pico visto (data) | Atual (dia 30/11, pico) | Gostos | Trajetória [M] |
|---|---|---|---|---|---|---|
| **Steal An Egg** (107778070777162) | "and Collect Rare Pets" | 2026-07-25 | 11,96M (10/10, pico de evento); pico típico de dia normal 0,6–1,9M | 772K | 91% | Gigante em declínio lento: cerca de 1,3M em meados de outubro e 0,6–0,9M no fim de novembro. Recorde [V]: **14,2–14,3M a 2026-09-19** (RoWatcher; relatório Q3 da Aream & Co). Outra fonte dá 9,9M a 09-08. |
| **Throw Food For Animals** (120219252362013) | Goofy Chupacabra | 2026-09-18 | **1,14M (14/11)** | 116K (30/11; 214K a 29/11) | 94% | Subida de 13K (24/10) para 1,1M (14/11), cerca de 5 semanas depois de criado. Agora cai para cerca de 10–20% do pico. |
| **Break and Steal an Egg** (114326934417838) | ILGames x Eggs | 2026-09-05 | 508K (18/10) | 39K | 97% | Pico em cerca de 6 semanas, depois declínio contínuo (−92% face ao pico). A descrição diz "inspired by steal an egg". |
| **DONT SPLASH** (119958473240233) | Bacon Theory | 2026-10-17 | 164K (01/11) | 19K | 85% | Pico no fim de semana do Halloween e depois −88%. Terror "poolrooms". |
| **Throw a Seed** (129081220403721) | Fish Time Studios | 2026-11-07 | 86K (28/11) | 32K | 94% | Ainda a subir ou estável, com 3 semanas. É o maior jogo jovem de grow/farm. |
| **untitled monkey game** (78203199643918) | The Real Verity | 2026-11-17 | 73K (29/11) | 52K | 82% | A subir. Terror/fuga assimétrico; locomoção só com os braços. |
| **+1 Spider Arm** (117734411290994) | This Time For Sure | 2026-10-19 | 60K (31/10) | 1,6K | 98% | Subida rápida e colapso de −97% em 4 semanas. Tem 18 passes. |
| **Crash Engine** (81268852194868) | Softbody Games | 2026-11-17 | 59K (29/11) | 30K | 85% | Novo. Física soft-body realista. |
| **Steal with Spider Arms** (120413462077800) | Myth Records | 2026-11-13 | 53K | 25K (dia 30) | 97% | Novo. Mistura "Steal an Egg" com "spider arms". |
| **The Great Build** (98487757108234) | **Roblox Presents** | 2026-11-24 | 47K (26/11) | 1,7K | 84% | Evento oficial da Roblox de 25 a 30/11 (torre de gratidão). Não é comparável. |
| **Bug Evolution** (70650894743738) | Corgi Crew | 2026-10-09 | 44K (01/11) | 2K | 85% | Pico no Halloween e depois −95%. Estilo realista. |
| **Fish for Secret Animals!** (107192230357786) | Chill Shark | 2026-11-02 | 34K (29/11) | 22K | 93% | A subir. Mudou de nome (era "Catch Rare Fish"). |
| **Lift Rock For Eggs** (76731343328034) | Crazay Future | 2026-09-27 | 22K (13/10) | 157 | 90% | Morto (−99%). O mesmo estúdio tem 4 ou mais clones "___ for Eggs". |
| "Steal An Egg" (o nome genérico) | – | – | – | – | – | Há dezenas de jogos com nomes quase iguais (ver §2). A RoWatcher tem outro "Steal An Egg" (universe 9987897510) com pico de 111. Usar o universe **10563114921**. |

Outros jogos jovens relevantes (descobertos no tracker; watchlist de 2026-11-30):

| Jogo (place id) | Criado | Pico visto | Atual | Nota |
|---|---|---|---|---|
| **Snipe For Animals** (134649509355224) | 2026-11-14 | 80K (30/11, a subir) | 35K pico/dia → 80K | "___ For Animals" com mira de sniper |
| **[🏹] Shoot Arrows For Animals!** (128749725449995) | 2026-11-05 | 84K (28/11) | 24K | 98,6% de gostos; 3 passes de 95–143 R$ |
| **[👹W2] Throw a Friend for Monsters** (135753683017288) | 2026-11-03 | 31K | 19K | Atiras um amigo para atrair monstros. Co-op intencional no próprio loop. |
| **[🎯 SNIPE] Wake Up An Animal** (122281262593872) | 2026-11-11 | 18K | 11K | Coleção + índice |
| **Cast For Fish!** (131424283721618) | 2026-11-10 | 30K | 13K | +412% numa semana |
| **[W3💧] Fish For Sea Animals** (90296841634441) | 2026-10-31 | 42K | 0,3K (último) | Subida e queda rápidas |
| **Hyper Realistic Ragdoll** (101277003916102) | cerca de 2026-10-29 | média de 7 dias 105K | – | O maior "young breakout" |
| **100 Miles Down the River** (95105291546154) | cerca de 2026-10-12 | média de 7 dias 46K | – | +21% numa semana |

Referências antigas, só para mecânicas (pico visto desde 06/10 → atual):

| Jogo | Pico visto | Atual | Nota [M] |
|---|---|---|---|
| Adopt Me! | 1,07M | 549K | A subir com um evento de inverno |
| Pet Simulator 99 | 166K | 119K | Estável; 14 passes, mediana 625 R$ |
| Creatures of Sonaria | 37K | 24K | Estável há anos (sobrevivência como criatura) |
| Steal a Brainrot | 1,24M (evento) | 50K | Em fim de vida; já passou dos 25M+ em set. 2025 [V] |
| Grow a Garden | 54K | 18K | Em fim de vida; já esteve nos 22,3M em ago. 2025 [V] |
| **Loomian Legacy** (RPG por turnos) | 9,5K (picos de evento) | 4,9K | Pequeno |
| **Doodle World** (RPG por turnos) | **3,5K** | **1K** | Pequeno |
| Pokémon Brick Bronze (fã) | 5,6K | 5K | Pequeno; problemas de IP |

---

## 2. Padrões do mercado (out–nov 2026)

### 2.1 O meta "Steal / ___ for Eggs / ___ for Animals" [M]
- Pesquisámos títulos com "egg", "seed", "throw", "animals" e afins: **mais de 80 jogos criados entre agosto e novembro de 2026** com o mesmo esqueleto:
  1. uma ação física simples (atirar, levantar, partir, pescar, escalar, disparar);
  2. a distância ou a força decide a zona;
  3. a zona decide a raridade;
  4. ganhas um ovo, um animal ou uma planta;
  5. pões na tua base;
  6. a base dá Cash/s, mesmo offline;
  7. treinas um stat ("+1", pull-ups, passadeira) para ir mais longe.
- **Quase todos colapsaram.** Exemplos: Lift Rock For Eggs (22K → 157), Steal Animal Egg (52K → 72), Steal an Clown Egg (64K → 197), +1 Wings For Eggs (23K → 86).
- O nicho `pet_collecting` do tracker tem **406 jogos e 1,25M de CCU somado**, com **−17% em 14 dias** e o maior jogo com 53,5% do nicho. É um nicho saturado e concentrado.
- A Roblox diz que jogos indistinguíveis no título e na imagem perdem discoverability (DISCOVERY_ALGORITHM.md §4).

### 2.2 O que sobe agora [M; tracker `reports/trends.md`, 2026-12-01]
"Momentum" = quota do CCU dos jogos jovens dividida pela quota do CCU total.

- Mecânicas:
  - **Hit / swing / launch: 2,11x**
  - Paint/create: 1,66x
  - **Grow/farm: 1,6x**
  - Shooter: 1,43x
  - Break/mine/dig: 1,46x
  - Fishing: 1,15x
- Temas:
  - **Giant/huge: 2,09x**
  - Disaster: 2,21x
  - Horror: 1,48x
  - Money: 1,57x
- Subgéneros:
  - **Physics Sim: 2,51x**
  - Story: 1,64x
  - Vehicle Sim: 1,42x
  - Incremental: 1,21x
- Título "___ for ___": 2,1x, mas com confiança baixa (só 4 jogos novos).
- 879 jogos com 60 dias ou menos têm **26% do CCU** da plataforma.

### 2.3 Benchmarks de loja (charts) [V, JoCoding `roblox-launch-benchmarks`, 76 jogos, 2026-11-01]
- Thumbnails: mediana de 3 nos jogos jovens.
- Descrição: 250–900 caracteres.
- Máximo de jogadores: mediana 15 (banda comum 7–30).
- Passes: mediana de 6 ativos. Preços mais comuns nos jovens: **99, 149, 199**.
- Gostos: mediana 0,906. Abaixo de 0,76 está no decil inferior.
- Todos os jogos dos charts são Minimal ou Mild (alguns Moderate).
- Atualização: mediana no próprio dia; 35 dos 37 jogos com 20K+ atualizaram em 7 dias.

### 2.4 Tempo até ao primeiro prémio [V, JoCoding, medido em vídeos, 2026-11-03]
| Jogo | Primeiro prémio depois do spawn |
|---|---|
| Steal An Egg | cerca de 2 s (ovo), cerca de 9 s (pet) |
| Ragdoll Playground | 6 s |
| +1 Spider Arm | 13 s |
| Throw Food For Animals | 16–27 s |
| DONT SPLASH (corrida de skill) | 33–55 s |

Throw Food For Animals: um toque por lançamento, depois 3,8 s fixos de câmara a seguir a comida, e 9 s do toque até ao cartão do animal.

### 2.5 Ignição e queda [V/M]
- Os hits arrancaram **1–5 semanas depois de criados**: Steal An Egg em cerca de 19 dias; Throw Food For Animals em cerca de 5 semanas.
- A loja já estava pronta antes da subida. Segundo o JoCoding: Throw Food For Animals tinha 33 developer products; +1 Spider Arm tinha 13 passes 3 horas depois de criado.
- Quedas típicas [M] entre o pico e 4 semanas depois:
  - −88% (DONT SPLASH)
  - −92% (Break and Steal an Egg)
  - −95% (Bug Evolution)
  - −97% (+1 Spider Arm)
  - −99% (Lift Rock For Eggs)
- Exceções que aguentam: Steal An Egg (o original, que continua a ter updates) e jogos com live ops e coleção profunda (Adopt Me, PS99, Creatures of Sonaria).
- Desde 2026-06-15 o RFY mede até D28 (DISCOVERY_ALGORITHM.md §2). **[J]** Isto favorece quem retém, não quem tem só um pico.

### 2.6 Arte [M, `styles.csv`]
- Os hits de "for Eggs/Animals" são `simulator_bright` com mapa `plot_base` ou `zone_progression`: blocos de zona coloridos em linha e contadores de $/s no mundo.
- Os hits que não são simuladores (Crash Engine, Bug Evolution, Hyper Realistic Ragdoll) são `realistic`.
- Não há nenhum hit "low-poly toy" de criaturas nesta janela. Para o FreeAPet isto é **uma oportunidade de diferenciação e um risco ao mesmo tempo**.

### 2.7 Criaturas por turnos [M]
- Os RPGs por turnos de criaturas são pequenos na Roblox de hoje: Doodle World 1–3,5K, Loomian Legacy 2–9,5K, fã-jogos de Pokémon cerca de 5K.
- Comparação: os "___ for Animals" com 3 semanas fazem 20–80K.
- O nicho de turnos existe e é leal: Doodle World e Loomian têm anos e entre 14 e 10 passes de preço alto (mediana 725 e 200 R$).
- **Mas é pequeno e não é viral.**

---

## 3. Implications for FreeAPet (1 página)

### Veredicto honesto [J, baseado nos dados acima]

**Batalhas por turnos como loop principal: não encaixam no mercado atual.**
- Evidência: os jogos de turnos de criaturas valem 1–10K de CCU, contra 20K–1M dos loops de coleção com ação física.
- Uma batalha por turnos antes do primeiro prémio põe o primeiro momento recompensador muito depois dos 60 s em que se mede o bounce. Os hits dão-no em 2–27 s.
- Aposta mais forte: manter a batalha como **camada opcional** (boss de bioma, PvP, arena) e nunca como porta de entrada da captura.

**Captura com cápsulas: encaixa, se for um gesto físico de skill** (atirar, apontar, timing), com resultado imediato e raridade visível.
- O mercado inteiro está a premiar "atirar X para apanhar Y" (Throw Food, Shoot Arrows, Snipe, Throw a Friend, Fish for…).
- Uma cápsula atirada com arco e medidor PERFECT é nativamente o FreeAPet: a ação é a captura.

**Bases pessoais: encaixam, e são o motor de retenção** (Cash/s offline, exibição da coleção). O documento original do FreeAPet já tinha isto (protótipo de 2026-10-27, `docs/PROTOTYPE-STATUS.md`).
- O roubo entre jogadores foi retirado no FreeAPet. Steal An Egg mostra que o roubo gera tensão e co-play, mas o mercado está saturado de "Steal a ___".
- Melhor: uma base cooperativa ou de exibição, com visitas e likes, e sem perda de pets.

**NPCs a pé, interiores e viagens longas: não encaixam.**
- Os hits têm mapas lineares de zonas ou plots, e a viagem é a própria mecânica (a distância do lançamento).
- Andar até um NPC para abrir uma loja é fricção sem diversão.
- Manter 1 ou 2 NPCs com personalidade como cenário. Lojas e missões passam para GUI direta ou pads de toque junto à base.

**Low-poly toy-like: manter**, como diferenciação.
- Nesta janela, nenhum hit de criaturas tem essa direção de arte. O meta é "simulator_bright" genérico.
- Silhuetas fortes ajudam o PTR nos thumbnails. É só uma hipótese: testar com 2–5 thumbnails na personalization.

### 2–3 direções de core loop (candidatas)

**A. "Throw-to-Catch" (recomendada).**
- O loop:
  1. Na beira da tua base, atiras uma cápsula ou isco por um vale de biomas em linha: Forest, Desert, Ice, Forgotten Kingdom e seguintes.
  2. Medidor de timing: PERFECT dá mais distância e mais sorte.
  3. Onde aterra, aparece uma criatura do bioma, com a raridade revelada no ar.
  4. A cápsula prende-a. Opcional: um mini-QTE de 2 s para raras ou acima.
  5. A criatura vai para a base e gera Cash/s. Fica exposta com a sua silhueta.
  6. O Cash compra cápsulas melhores (sorte) e treino de força (distância).
  7. As zonas novas estão mais longe.
- Evidência:
  - Throw Food For Animals: 13K → 1,14M em 3 semanas, 94% de gostos.
  - Shoot Arrows For Animals: 84K e 98,6% de gostos.
  - Snipe For Animals: 80K e a subir.
  - Throw a Seed: 86K e estável.
  - Throw a Friend for Monsters: co-op no próprio loop.
- O primeiro prémio pode chegar em 10–15 s.
- **Risco: o clone.** A diferenciação tem de ser real:
  - criaturas com anatomia e animação próprias (não modelos de animal de stock);
  - um índice por bioma com "habitats" na base;
  - evolução visível;
  - co-op intencional: "atirar em dupla" dá bónus de sorte; uma cápsula gigante pede 2 jogadores.
- Batalha só como boss de bioma semanal e cooperativo.

**B. "Expedition co-op" (alternativa mais original e mais arriscada).**
- Rondas curtas de 3–5 min, de 1 a 4 jogadores, num bioma: encontrar e capturar criaturas com skill (aproximar sem as assustar, cápsula com mira), com um evento final (boss ou tempestade).
- Voltam à base com o saque.
- Evidência:
  - jogos de sessão e co-op com tensão sobem (untitled monkey game, 99 Nights, Survival 1,18x);
  - o sinal oficial de co-play;
  - Animal Hospital (Best New Game 2026, co-op de 4 jogadores) [V/O via JoCoding].
- Mais difícil de produzir e de equilibrar. O primeiro prémio é mais lento (30–60 s).

**C. "Creature Garden / Habitat idle" (variante segura).**
- Ovos de bioma, chocar, habitats na base com rendimento offline, mutações e tamanhos, visitas.
- Evidência: Grow a Garden, Steal An Egg e Adopt Me. O tema "Grow/farm" está a subir (1,6x).
- Sem uma ação de skill, arrisca ser só "mais um" no nicho saturado `pet_collecting` (−17% em 14 dias). **Usar como meta-camada de A**, não sozinha.

**Recomendação [J]:** A como loop principal, com a base de C como meta e o co-op de B como evento semanal (boss de bioma).

Cortar ou adiar:
- batalhas por turnos como porta da captura;
- NPCs a pé para lojas;
- interiores;
- teleporte com cutscene longa;
- 9 raridades.

Usar 6 raridades e manter Forbidden como evento ou secreta (ver PROGRESSION_AND_ECONOMY.md).

**Como validar** (antes de reconstruir tudo):
1. Um greybox de A com 2 biomas.
2. 10 playtesters num telemóvel.
3. Medir:
   - o tempo até à 1.ª captura (objetivo: 15 s ou menos);
   - a saída antes dos 3 min (objetivo: menos de 40% no playtest);
   - "Queres voltar amanhã?";
   - o funil `LogOnboardingFunnelStepEvent` desde o primeiro dia público;
   - depois, D1 contra o benchmark de jogos parecidos no Creator Analytics.
4. Se o D1 ficar abaixo de 8% (p25 GameAnalytics), mudar o loop antes de investir em conteúdo.
