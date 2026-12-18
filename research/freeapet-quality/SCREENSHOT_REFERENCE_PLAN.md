# FreeAPet — Plano de capturas de referência (2026-12-01)

**Para quem:** o dono do projeto, que entra nos jogos e tira as capturas.
**Objetivo:** estudar padrões (hierarquia, tamanhos, ritmo, feedback) e criar uma identidade **original** para o FreeAPet. As capturas servem para medir, nunca para copiar.

**Regras para todas as capturas**
- Guardar em `C:\Users\duart\Projects\FreeAPet\research\freeapet-quality\screenshots\refs\<área>\<jogo>_<nº>.png`.
- **Desktop:** janela de 1920×1080 com a UI da Roblox na escala por omissão.
- **Mobile:** telemóvel real em landscape. O Device Simulator do Studio não serve aqui, porque são jogos de outras pessoas.
- Capturar também o "estado antes e depois" de cada clique (por exemplo, o botão → o painel aberto).
- Para ritmo e animação, gravar 10–20 s em MP4 (Win+Alt+R) em vez de uma captura.
- **Nunca copiar:** arte, logótipos, ícones, nomes, personagens, fontes proprietárias ou layouts inteiros pixel a pixel.

**Links:** `https://www.roblox.com/games/<place id>`. Os IDs foram verificados no `CURRENT_MARKET_RESEARCH.md` a 2026-12-01. Os marcados com (verificar) devem ser confirmados pela pesquisa da Roblox antes de entrar.

**Prioridade:** ★★★ é preciso antes de redesenhar · ★★ ajuda bastante · ★ opcional. Sem capturas ★★★ continuo a trabalhar noutras áreas, mas o redesenho do HUD e da captura fica melhor com elas.

---

## 1. HUD ★★★ (informa R4: HUD de 6 elementos)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Throw Food For Animals | https://www.roblox.com/games/120219252362013 | Ecrã normal logo após o spawn | (1) desktop, ecrã limpo sem painéis; (2) mobile, o mesmo; (3) com um prémio a aparecer | Número de elementos fixos; onde fica o botão de ação principal; tamanho da moeda e do $/s face ao ecrã; o que desaparece durante o lançamento | Ícones, paleta, a mascote |
| Snipe For Animals | https://www.roblox.com/games/134649509355224 | Ao fazer mira | (1) desktop, sem mirar; (2) desktop, a mirar; (3) mobile, a mirar | O HUD que se esconde durante a ação; a posição do botão de disparo em mobile (zona do polegar) | A mira e a arte |
| Steal An Egg | https://www.roblox.com/games/107778070777162 | Primeiros 10 s | (1) desktop, spawn; (2) mobile, spawn | Como mostra "o que fazer" sem texto longo | A marca e os ovos |

## 2. Inventário ★★★ (informa R4/R6: Pets + Index unificados)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Pet Simulator 99 | https://www.roblox.com/games/8737899170 | Botão Pets (inventário) | (1) desktop, grelha cheia; (2) um pet selecionado (detalhe); (3) mobile, grelha | Densidade da grelha; o cartão com a raridade (borda, brilho); ações rápidas (equipar/apagar em massa); filtros | Ícones dos pets, nomes, a moldura |
| Fish for Secret Animals! | https://www.roblox.com/games/107192230357786 | Index / coleção | (1) desktop, índice com secretos por descobrir; (2) detalhe de um secreto | Como mostra o que falta ("?" ou silhueta), o progresso por zona e a recompensa de completar | A arte dos peixes |

## 3. NPCs ★★ (informa R9: NPCs opcionais e com personalidade)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Adopt Me! | https://www.roblox.com/games/920587237 | Qualquer NPC de loja | (1) desktop, NPC com nametag e prompt; (2) a caixa de diálogo aberta | Escala do NPC face ao jogador; prompt curto; diálogo com 1–2 opções | Os personagens |
| Creatures of Sonaria | https://www.roblox.com/games/5233782396 (verificar) | Menu inicial / lobby | (1) desktop | Como um jogo de criaturas evita NPCs e põe tudo em GUI | — |

## 4. Lojas ★★★ (informa R8: escada de cápsulas e upgrades)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Throw Food For Animals | https://www.roblox.com/games/120219252362013 | Loja de comida/upgrades (botão no HUD ou pad junto à base) | (1) desktop, a loja aberta; (2) um item que ainda não dá para comprar; (3) a compra feita (feedback); (4) mobile | Cartão do item (preço, ganho em número, "next level"); cor do botão quando não chega o dinheiro; animação de compra | A arte dos itens |
| Shoot Arrows For Animals! | https://www.roblox.com/games/128749725449995 | Loja de arcos | (1) desktop, a loja; (2) a pré-visualização do arco equipado | Pré-visualização do equipamento; comparação entre o atual e o seguinte | Os modelos dos arcos |
| Pet Simulator 99 | https://www.roblox.com/games/8737899170 | Loja de Robux (só observar) | (1) desktop | Separação clara entre a moeda do jogo e os Robux (transparência) | Preços e passes |

## 5. Teleporte ★★ (informa R9: viagem instantânea)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Pet Simulator 99 | https://www.roblox.com/games/8737899170 | Botão de teleporte para zonas | (1) desktop, o menu; (2) a transição (vídeo de 5 s) | Duração da transição; zonas bloqueadas e o custo para desbloquear | — |
| Snipe For Animals | https://www.roblox.com/games/134649509355224 | Mudar de zona/mundo | (1) desktop; (2) vídeo da transição | Se há transição ou corte direto | — |

## 6. Menus de viagem ★★ (informa R9 e o painel Travel atual, `screenshots/studio/04_travel_panel`)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Throw a Seed | https://www.roblox.com/games/129081220403721 | Mapa / zonas | (1) desktop, o painel de zonas; (2) mobile | Mapa com o progresso por zona (%, criaturas descobertas); estados bloqueado/desbloqueado | A arte |
| Fish for Secret Animals! | https://www.roblox.com/games/107192230357786 | Seleção de ilha ou zona | (1) desktop | Como mostra o que há em cada zona antes de ir | — |

## 7. Notificações ★★ (informa R10 e R12: revelação e banners)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Fish for Secret Animals! | https://www.roblox.com/games/107192230357786 | Quando alguém apanha um secreto | (1) vídeo de 10 s do banner global; (2) o toast pessoal | Hierarquia (global vs. pessoal); duração; som | O estilo do banner |
| Pet Simulator 99 | https://www.roblox.com/games/8737899170 | "Hatch" de um pet raro | (1) vídeo de 10 s | Ritmo da revelação (suspense → flash → cartão) | A animação concreta |

## 8. Progressão ★★★ (informa R3/R8: pista de objetivos)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Throw Food For Animals | https://www.roblox.com/games/120219252362013 | Objetivos / rebirth | (1) desktop, o painel de objetivos; (2) o rebirth | Como mostra "o próximo passo"; o número de objetivos em simultâneo (1–3) | — |
| +1 Spider Arm | https://www.roblox.com/games/117734411290994 | O contador principal | (1) desktop | Progressão num só número muito visível | — |

## 9. Bases ★★★ (informa R6: base como habitat)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Steal An Egg | https://www.roblox.com/games/107778070777162 | A tua base (plot) | (1) desktop, vista aérea do plot cheio; (2) o $/s no mundo; (3) o upgrade da base | Organização do plot; leitura do rendimento no mundo; slots | A mecânica de roubo e a arte |
| Grow a Garden | (verificar na pesquisa) | O teu jardim | (1) desktop, vista aérea | Como o plot mostra o progresso sem menus | — |

## 10. Portais ★ (informa R9: portal só na 1.ª visita)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Pet Simulator 99 | https://www.roblox.com/games/8737899170 | Portal de mundo | (1) desktop, o portal; (2) vídeo de 5 s a atravessar | Leitura do portal à distância (cor, partículas); duração | O modelo |

## 11. Nametags ★★ (informa R11)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Snipe For Animals | https://www.roblox.com/games/134649509355224 | Animais selvagens perto e longe | (1) desktop, 1 animal perto; (2) vários animais (vê-se a sobreposição?); (3) mobile | Distância a que a nametag aparece; número de linhas; como mostra a raridade | — |
| Fish for Secret Animals! | https://www.roblox.com/games/107192230357786 | Animal secreto no mundo | (1) desktop | Como esconde a raridade até à revelação | — |

## 12. Mundo ★★ (informa o mapa da place nova: biomas em linha a partir da base)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Throw Food For Animals | https://www.roblox.com/games/120219252362013 | Vista do vale a partir da base | (1) desktop, câmara alta a olhar para as zonas; (2) a fronteira entre 2 zonas | Zonas em linha; leitura da distância; marcos visuais por zona | Os assets |
| Throw a Seed | https://www.roblox.com/games/129081220403721 | Zonas | (1) desktop | Densidade de decoração; caminhos | — |

## 13. Mecânica de captura ★★★ (informa R1: lançamento com mira e timing)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Throw Food For Animals | https://www.roblox.com/games/120219252362013 | O lançamento | (1) **vídeo de 20 s** desktop: do toque ao cartão do animal; (2) o mesmo em mobile; (3) captura do medidor de força | O medidor (forma, zona PERFECT); o tempo da câmara a seguir o objeto (o market research mediu 3,8 s); o cartão de resultado | A comida e os animais |
| Shoot Arrows For Animals! | https://www.roblox.com/games/128749725449995 | Disparo de flecha | (1) vídeo de 15 s | Mira, feedback de acerto e de falha | — |
| Throw a Friend for Monsters | https://www.roblox.com/games/135753683017288 | Lançamento com 2 jogadores | (1) vídeo de 20 s com um amigo | Co-op dentro do loop (ideia para a cápsula gigante a 2) | — |

## 14. Combate ★ (informa R7: boss cooperativo e 1v1)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Loomian Legacy | (verificar na pesquisa: "Loomian Legacy") | Uma batalha selvagem | (1) desktop, o ecrã de batalha; (2) a escolha de golpe; (3) mobile | Densidade da UI de batalha; onde ficam os golpes em mobile; duração de um turno | Criaturas e marca |
| Doodle World | (verificar na pesquisa: "Doodle World") | Batalha | (1) desktop | Como mostra tipos e eficácia | — |

## 15. Onboarding ★★★ (informa R3: primeiro prémio em menos de 20 s)

| Jogo | Link | Onde | Capturas | Estudar | Não copiar |
|---|---|---|---|---|---|
| Steal An Egg | https://www.roblox.com/games/107778070777162 | Com uma **conta nova** (ou alt), do loading até ao 1.º pet | (1) **vídeo dos primeiros 60 s** em mobile; (2) o mesmo em desktop | Segundos até ao 1.º prémio (o market research cita 2–9 s); quantas palavras aparecem; setas e destaques | — |
| Throw Food For Animals | https://www.roblox.com/games/120219252362013 | Conta nova, primeiros 60 s | (1) vídeo de 60 s | Tutorial implícito vs. explícito | — |
| Fish for Secret Animals! | https://www.roblox.com/games/107192230357786 | Conta nova, primeiros 60 s | (1) vídeo de 60 s | O mesmo | — |

---

## Lista curta: se só houver 20 minutos

1. Throw Food For Animals: vídeo do lançamento (desktop + mobile) e captura da loja.
2. Steal An Egg: vídeo dos primeiros 60 s com conta nova (mobile) e vista aérea do plot.
3. Snipe For Animals: HUD a mirar, em mobile.
4. Pet Simulator 99: inventário (grelha + detalhe).
5. Fish for Secret Animals!: índice com secretos e o banner de captura.
