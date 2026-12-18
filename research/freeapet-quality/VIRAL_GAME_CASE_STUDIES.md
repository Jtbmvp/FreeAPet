# Case studies: jogos virais recentes (ago–nov 2026)

Pesquisa feita a 2026-12-01. Os números de CCU vêm de CURRENT_MARKET_RESEARCH.md §1 (tracker horário, desde 2026-10-06; ver os limites lá).

**Método e limites.**
- Não jogámos estes jogos nem vimos gravações inteiras. Esta tarefa foi só de pesquisa e sem browser.
- O que segue vem de 5 tipos de fonte:
  1. a descrição oficial na Roblox (`games.csv`) [O];
  2. os passes públicos (`passes.csv`, API oficial) [M];
  3. a classificação visual de ícones e thumbnails do tracker, feita por IA [V];
  4. as medições de tempo em vídeo do JoCoding (2026-11-03) [V];
  5. guias de terceiros [C].
- Quando um campo pede observação direta ("first 30 s", GUI), dizemos de onde vem ou marcamos **"por observar"**.
- **Receita, retenção e conversão: desconhecidas** (privadas).

---

## 1. Steal An Egg: o arquétipo do ciclo

- Universe 10563114921 · place 107778070777162
- Criado a 2026-07-25.
- Recorde [V]: 14,2–14,3M a 2026-09-19 (RoWatcher; Aream & Co Q3). Outra fonte dá 9,9M a 09-08.
- Agora [M]: 0,6–0,9M de pico diário. 91% de gostos. 7 jogadores por servidor [V, JoCoding].
- **Conceito [O]:** roubar ovos a pets e a outros jogadores; chocar; os pets dão dinheiro; melhorar a passadeira e a base; treinar velocidade; tamanhos e mutações.
- **Core loop:**
  1. treinar velocidade na passadeira;
  2. correr a um bioma, cujo acesso depende da velocidade, e apanhar um ovo;
  3. fugir do guardião, que te apanha e atira o ovo fora se fores lento [C, allthings.how];
  4. chocar na base;
  5. Cash/s;
  6. melhorar a passadeira.
  - Camada social: roubar ovos a outros jogadores.
- **First 30 s [V]:** ovo em cerca de 2 s, pet em cerca de 9 s. É o primeiro prémio mais rápido medido.
- **Progressão:** velocidade abre biomas (gates por stat). Raridade, tamanho e mutação dão variância de valor. Incubadora com mutação (exemplo [C]: Bloom 97,5%, Spirit 2,5%).
- **Monetização [M]:** só 2 passes (x2 Growth 467, x2 Money 399). Os developer products não são visíveis sem login. Recompensa de grupo: 10.000 de velocidade grátis por aderir ao grupo [C].
- **Thumbnail/ícone [V]:** padrão "steal_raid": avatar a fugir com um prémio gigante, "!" vermelho, seta "YOU", nome do prémio e $/s em arco-íris.
- **Porque cresceu [J]:**
  - prémio em segundos;
  - tensão de risco e fuga, curta e repetível;
  - roubo social que gera emoção e clips;
  - servidores pequenos, onde vês os outros;
  - herdou o formato "Steal a Brainrot" (2025) com uma temática mais limpa (ovos e pets), apta para Minimal.
- **Porque declina [J]:**
  - a profundidade é limitada (correr e chocar);
  - dezenas de clones dividiram a audiência;
  - os picos são de evento, não de base.
  - Ainda assim, é o único do meta que se aguenta perto de 1M, porque é o original e continua a ter updates.
- **Para o FreeAPet:** o prémio imediato e a base com Cash/s são obrigatórios. O roubo não. O FreeAPet já o retirou, e o mercado está saturado.

## 2. Throw Food For Animals: o hit mais claro do trimestre para o FreeAPet

- Place 120219252362013 · Goofy Chupacabra · criado a 2026-09-18.
- Pico [M]: **1,14M a 2026-11-14**. Agora 116–214K. 94% de gostos.
- **Conceito [O]:** atirar comida o mais longe possível; atrair e colecionar animais de zonas diferentes; os animais dão dinheiro; comida melhor atrai animais mais raros; treinar Throw Power em barras de elevações.
- **Core loop:**
  1. toque com timing;
  2. a comida voa por zonas coloridas em linha;
  3. aterra numa zona;
  4. aparece um animal dessa zona;
  5. vai para a base;
  6. Cash;
  7. comida melhor ou mais força;
  8. mais longe.
- **Números [C, guias]:** 15 zonas; cada nível de treino dá +5 studs; um lançamento perfeito dá cerca de 19–20 studs a mais.
- **First 30 s [V, JoCoding]:** primeiro prémio em 16–27 s. Um toque por lançamento, 3,8 s fixos de câmara a seguir a comida, 9 s do toque ao cartão do animal.
- **Mapa [V]:** `zone_progression`, uma faixa de blocos de zona coloridos. Não há exploração. A distância é a viagem.
- **Social:** servidores pequenos que ficam cheios (5 de 5) [V].
- **Monetização [M]:** 2 passes (x2 Cash 99, x2 Training Power 149). Segundo o JoCoding, 33 developer products no lançamento.
- **Ícone [V]:** padrão "hit_swing": um avatar em close-up a lançar, de cara tensa, com céu azul e relva. No thumbnail, o arco até uma silhueta "?" preta e uma etiqueta pequena de odds ou $/s.
- **Porque cresceu [J]:**
  - um único gesto de skill fácil (timing) com variância (PERFECT);
  - o voo é um momento de antecipação: a câmara segue e revela a raridade;
  - o progresso é visível em metros;
  - a coleção vai para a base.
  - Subiu cerca de 5 semanas depois de criado, sinal de que o RFY e o YouTube o encontraram depois de os sinais estarem bons [J].
- **Porque declina [J]:**
  - quase não há meta-jogo além de mais distância e mais raridade;
  - houve clones imediatos (Throw An Egg!, Throw Food for Chiikawas, Throw Food For Baddies, Throw a Friend for Monsters);
  - o JoCoding nota que o Throw An Egg! copiou o medidor, o PERFECT e a câmara de perseguição.
- **Para o FreeAPet:** é a referência mecânica principal da direção A (CURRENT_MARKET_RESEARCH.md §3), mas precisa de profundidade que estes jogos não têm: criaturas com identidade, habitats, evolução e co-op.

## 3. Break and Steal an Egg: o fast-follow
- Place 114326934417838 · ILGames x Eggs · criado a 2026-09-05.
- Pico de 508K (2026-10-18). Agora 39K (−92%). 97% de gostos.
- A descrição admite "inspired by steal an egg". O JoCoding cita-o como exemplo de "AI-built fast follows reach the top 20" (Roblox, Q3 letter, sem nomear o jogo [V]).
- Loop: partir ovos com uma picareta, depois roubar e fugir dos guardas, base, Cash, melhorar velocidade e picareta, Index.
- Monetização: nenhum passe visível [M].
- **Lição:** um fast-follow consegue pico, mas não retenção. A curva de queda é a de um jogo sem razão própria para existir.

## 4. Throw a Seed: o mais saudável dos novos
- Place 129081220403721 · Fish Time Studios · criado a 2026-11-07.
- Pico de 86K (2026-11-28). Agora 32K. 94% de gostos. Ainda estável.
- **Conceito [O]:** atirar uma semente por um desfiladeiro. "Tap at the right moment"; quanto mais longe, mais sorte, e cada zona que passa aumenta a sorte. Quando aterra, nasce uma planta: "common bush or a 1 in a million Secret?". A planta vai para o jardim e dá dinheiro offline. Elevações para mais força.
- **Monetização [M]:** 6 passes:
  - Big Garden 79
  - VIP 99
  - Strong Arms 149
  - Double Money 199
  - Double Luck 249
  - Rainbow Seed 799
- **Lição:** o loop de "Throw Food" com um tema diferente (plantas e jardim) e a promessa "1 in a million" na descrição. A sorte depende da distância: **skill → sorte** é um ótimo acoplamento para o FreeAPet (lançamento perfeito = melhor raridade).

## 5. Shoot Arrows For Animals / Snipe For Animals: a variante de mira
- Shoot Arrows (128749725449995, 2026-11-05): pico de 84K, **98,6% de gostos**. 3 passes (2x Money 95, 2x Training XP 143, Auto Shoot).
- Snipe (134649509355224, 2026-11-14): 80K a 2026-11-30 e a subir. 2 passes (x2 Cash 99, x2 Scope 149).
- **Lição:** o gesto passa de "timing" para "apontar". Os gostos altíssimos sugerem que a mira dá mais agência [J]. **Para o FreeAPet: a cápsula com mira é a mesma família de gesto.**

## 6. Throw a Friend for Monsters: o co-op dentro do loop
- Place 135753683017288 · Yeet Lab · criado a 2026-11-03. Pico de 31K. 97% de gostos.
- **Conceito [O]:** "Throw your friend as far as you can" para atrair monstros; "train with your friend as a dumbbell"; "throw a real friend for extra luck!". Tem códigos (1MVISITS, CLANS, WORLD2).
- **Monetização [M]:** 12 passes até 999, incluindo x4 LUCK 699 e x4 MONSTERS 999. **Odds pagas:** sujeitas às regras de paid random items (MONETIZATION_STANDARDS.md).
- **Lição:** o co-play intencional é um sinal do RFY (DISCOVERY_ALGORITHM.md), e aqui o amigo é a própria mecânica. **Para o FreeAPet: "lançamento em dupla" ou "cápsula gigante de 2 jogadores".**

## 7. Fish for Secret Animals!: pesca + coleção + loja rica
- Place 107192230357786 · Chill Shark · criado a 2026-11-02. Pico de 34K (a subir). 93% de gostos.
- Mudou o nome de "Catch Rare Fish" para "Fish for Secret Animals!". **[J]** É uma aposta no padrão de título "___ for ___ Animals" e na palavra "Secret".
- Loop: lançar em biomas, apanhar, mutações, vender, melhorar o equipamento e a sorte.
- **Monetização [M]:** 18 passes (Auto Cast, Auto Throw, x2 Luck 199, +2 Pet Slots, Fast Reveal 99, bundles de evento e de update 299–349).
- **Lição:** "Secret" e "1 in X" são o gancho. Os bundles de update coincidem com os updates (W2, W3).

## 8. +1 Spider Arm: subida e colapso
- Place 117734411290994 · criado a 2026-10-19. Pico de 60K (2026-10-31). Agora 1,6K (−97%). 97,6% de gostos.
- **Conceito [O]:** montar uma aranha mecânica; segurar a barra de espaço para trepar; o grip drena; "+1 ARM" por treino; 13 etapas; Wins.
- **First 30 s [V]:** prémio em 13 s.
- **Monetização [M]:** 18 passes de 29 a 2.299 (PHANTOM 2299, Hacker Rig 1199, Keep Levels 799, Free Revives 999). Segundo o JoCoding, tinha 13 passes 3 horas depois de criado.
- **Porque colapsou [J]:**
  - conteúdo finito (13 etapas);
  - pico no fim de semana do Halloween;
  - escada de passes agressiva para um jogo curto.
  - **Gostos altos não salvam um jogo sem D8–28.**
- **Lição:** a novidade da locomoção atrai, mas é a profundidade que segura.

## 9. DONT SPLASH: terror liminal viral
- Place 119958473240233 · criado a 2026-10-17. Pico de 164K (2026-11-01). Agora 19K. 85% de gostos.
- "Poolrooms". 14 passes baratos (30–150): ferramentas, slots, "All Upgrades Maxed".
- First 30 s [V]: 33–55 s até ao primeiro prémio (é uma corrida de skill).
- **Lição:** o terror com amigos dá clips e pico. O primeiro prémio mais lento é aceitável no género, mas a queda foi forte depois do Halloween. Pouco relevante para o loop do FreeAPet. É relevante para eventos sazonais.

## 10. untitled monkey game: assimétrico com locomoção nova
- Place 78203199643918 · criado a 2026-11-17. Pico de 73K (2026-11-29). Agora 52K. 82% de gostos. **Moderate.**
- **Conceito [O]:** és um macaco sem pernas que se move com os braços; sobreviver ao monstro, salvar amigos, ou jogar como o monstro.
- **Lição:** locomoção física e engraçada mais papéis sociais. O rótulo Moderate perde o Roblox Kids (5–8).

## 11. Crash Engine: física realista
- Place 81268852194868 · criado a 2026-11-17. Pico de 59K. Agora 30K. 85% de gostos.
- Física soft-body, replays e servidores privados. Os passes vendem conteúdo de sandbox (mais objetos, replays mais longos, "Admin Panel" 149).
- **Lição:** o tema "Physics Sim" sobe 2,51x. Fora do âmbito do FreeAPet, salvo como "juice" (ragdoll e física nas capturas falhadas).

## 12. Bug Evolution: evolução de criatura
- Place 70650894743738 · criado a 2026-10-09. Pico de 44K (2026-11-01). Agora 2K (−95%). Mild, realista.
- **Conceito [O]:** começar como aranha minúscula, comer, crescer e evoluir numa "Bug Tree" com mais de 30 insetos, caçar em equipa, "King of the server".
- **Lição para o FreeAPet:** a árvore de evolução é um gancho forte (ver a criatura mudar), mas o jogo caiu depois do Halloween. Hipóteses [J]: o realismo de insetos afasta parte do público; e só há conteúdo de sessão, sem base nem coleção persistente.

## 13. Lift Rock For Eggs / clones "___ for Eggs" do mesmo estúdio
- Lift Rock For Eggs (76731343328034, Crazay Future, 2026-09-27): pico de 22K e agora 157.
- O mesmo grupo de estúdios ("Crazay") tem Drill for Eggs, Pull An Egg, Hide to Steal Eggs e +1 Wings For Eggs. Todos tiveram picos de 15–23K e estão mortos.
- **Lição:** um portefólio de clones rápidos consegue picos de dias. Não é um modelo para um jogo com identidade, e a Roblox diz que despromove jogos indistinguíveis.

## 14. Steal with Spider Arms
- Place 120413462077800 · Myth Records · criado a 2026-11-13. 53K, ainda a subir. 97% de gostos.
- A descrição junta "steal eggs from sleeping creatures", "climb walls with your spider arms" e "hatch, sizes and mutations". É a fusão de dois virais anteriores.
- **Lição:** o mercado está a recombinar mecânicas virais. A janela de cada ideia é de semanas.

## 15. The Great Build (Roblox Presents)
- Evento oficial de 25 a 30/11/2026. Pico de 47K. Torre de mensagens de gratidão, com um bloco por hora.
- **Não é benchmark** de jogo comercial. Mostra que a Roblox usa os seus próprios eventos para dar tráfego.

---

## Referências antigas (só para mecânicas)

| Jogo | Mecânica útil para o FreeAPet | Fonte |
|---|---|---|
| Pet Simulator 99 | HUD de números sem caixa; ícones que saem da janela; índice com "???" | RbxUiStudio `juegos/pet-simulator-99.md` [V] |
| Adopt Me! | Cuidar de um pet = apego; bundles com etiquetas de valor; janelas tipo "papel" | RbxUiStudio [V]; 549K a subir com evento [M] |
| Grow a Garden | Loja com timer de restock e stock visível ("loja viva"); cor por destino (Seeds azul, Sell vermelho) | RbxUiStudio [V] |
| Steal a Brainrot | Informação no mundo (BillboardGui por cima de cada pet com $/s), HUD mínimo | RbxUiStudio [V] |
| Fisch / Fish It! | Índice com silhuetas e "162/284"; mensagem de captura no mundo com raridade e peso | RbxUiStudio [V] |
| Doodle World / Loomian Legacy | Prova de que o nicho de turnos é pequeno (1–10K) mas leal e monetiza com passes caros | tracker [M] |
| Creatures of Sonaria | Jogar como a criatura; estável 20–37K há anos | tracker [M] |

## Padrões transversais [J, a partir dos 15 casos]
1. **Um gesto de input, resultado em menos de 10 s, com revelação de raridade.**
2. **A distância ou o stat decide a zona, e a zona decide a raridade.** O mapa é uma faixa, não um mundo aberto.
3. **A base dá Cash/s offline.** É uma razão para voltar e um sítio para exibir.
4. **Passes baratos (99–199)** focados em x2 Cash, x2 Luck, Auto e slots. Bundles junto com os updates.
5. **Updates semanais com tag no título** ("W2", "W3", "UPD").
6. **Thumbnail:** um herói grande (criatura ou prémio), uma ação a meio, céu azul, uma etiqueta de raridade ou $/s, ícone sem texto.
7. **A queda vem da falta de profundidade e do excesso de clones.** Nenhum dos novos tem uma meta de semanas.
8. **É aqui que o FreeAPet se pode diferenciar:** criaturas com identidade, evolução, habitats, co-op intencional, eventos de boss de bioma.

## O que falta observar (para uma próxima tarefa com browser ou com o dono a jogar)
- Throw Food For Animals, Throw a Seed, Shoot Arrows For Animals e Steal An Egg:
  - a GUI e o HUD no telemóvel;
  - o fluxo exato dos primeiros 3 minutos;
  - a loja de developer products (preços e odds visíveis);
  - os pop-ups de compra no arranque (há ou não?).
- Fica registado como lacuna. Não inventamos.
