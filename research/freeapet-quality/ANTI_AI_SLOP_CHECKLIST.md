# Checklist anti-"AI slop" do FreeAPet

Versão 1, 2026-12-01. Fontes:
- bloxlab `knowledge/anti-ai-slop.md` (MIT, 2026-06);
- PieLord757 `de-ai/BANNED.md` e `de-ai-ui` (MIT, 2026-10);
- RbxUiStudio checklist (MIT, 2026-10);
- docs oficiais: "non-unique games" e metadata.

Correr esta checklist antes de dar por feito qualquer ecrã, zona do mapa, criatura, texto ou imagem de loja.

**Pergunta-mãe (PieLord):** "Would a 17-year-old believe a person designed this?" Se hesitares, encontra o que é genérico e substitui.

## Mundo
- [ ] Nada em grelha perfeita. Props com rotação Y, escala e espaçamento variados, em clusters irregulares (bloxlab §1).
- [ ] Atmosfera própria por bioma (Atmosphere, ColorCorrection, tinta). Nenhuma luz plana por defeito (bloxlab §2).
- [ ] Paleta de 3–5 cores por bioma com `Color3`. Nenhum `BrickColor` por defeito; nenhum cinzento por defeito (bloxlab §3).
- [ ] Um ponto focal por vista (bloxlab §4).
- [ ] Escala humana coerente: avatar de cerca de 5 studs (bloxlab §5).
- [ ] Imperfeição intencional: desgaste, assimetria, materiais misturados (bloxlab §6).
- [ ] Som ambiente por bioma, com loop sem costura (bloxlab §7).
- [ ] Nenhum skybox por defeito, baseplate cinzenta ou parte sem textura visível (BANNED).
- [ ] Nenhuma parte a flutuar sem razão; sem z-fighting.

## Criaturas
- [ ] O teste da silhueta preta: reconhece-se a espécie?
- [ ] Anatomia própria. Nada de "animal de stock com outra cor".
- [ ] Idle com personalidade e reação à captura.
- [ ] Nenhuma espécie que pareça retirada de outro jogo (Pokémon, Doodle World, Loomian). Nome, forma e cores próprios.

## UI
- [ ] A linha "Isto parece ___ do mundo real, porque ___" está escrita (PieLord).
- [ ] Nada de: navy com ciano neon, glassmorphism, todos os painéis com o mesmo retângulo arredondado, botões com gradiente e sombra genéricos, hex-grid ou circuitos, colchetes de HUD nos cantos (BANNED).
- [ ] Nada de: barras de progresso finas com "rótulo / número / barra" empilhados; texto tipo "SYSTEM ONLINE / LOADING ASSETS…" (BANNED).
- [ ] Fontes: no máximo 2. Nenhuma fonte "futurista" (Michroma, Orbitron, Audiowide, Exo, Rajdhani, Oxanium, Russo One). Sem monoespaçada como "look tech". Nenhuma Gotham/Builder Sans em títulos sem decisão (BANNED).
- [ ] Nenhum `TextButton` cinzento por defeito (bloxlab §13).
- [ ] Ícones todos do mesmo pack ou estilo, desenhados para o jogo.
- [ ] Emoji na UI: o BANNED do PieLord proíbe-os. Os hits usam-nos no título (61 de 76 [V, JoCoding]). **Decisão [J]:** nada de emoji na UI do jogo; no título, no máximo 1 ou nenhum. Testar.

## Texto (diálogos, missões, descrição da loja e do jogo)
- [ ] Nenhum travessão longo (—) em texto que os jogadores leem (BANNED).
- [ ] Palavras banidas: testament, tapestry, delve, embark, unravel, realm, beacon, symphony, "whispers of", "echoes of", "in the heart of". Em português, evitar os equivalentes floreados ("mergulha no coração de…").
- [ ] Nomes banidos para personagens: Elara, Kael, Lyra, Nova, Seraphina, Orion, "Dr. ___ Voss", Kai.
- [ ] Nada de "Não é X, é Y" nem listas de 3 itens em todo o lado.
- [ ] Tutorial que não soa a documentação. Em vez de "Press E to interact with the interactive object": "Toca para atirar!".
- [ ] NPCs sem exposição e com vozes diferentes entre si.

## Loja / metadata (Discovery)
- [ ] Título, ícone e thumbnails **únicos**. Uma pesquisa pelo tema não devolve 10 jogos indistinguíveis do nosso [O, discovery-faq].
- [ ] Nada de "Steal a ___ Egg", "___ for Eggs" ou outra fórmula copiada sem um twist real.
- [ ] Thumbnails com gameplay real ou arte no estilo real do jogo. Nada de imagem IA brilhante e lisa (BANNED). Nenhum texto que o jogo não usa.
- [ ] Nada de giveaways ou Robux no título ou na imagem [O].
- [ ] A descrição corresponde ao jogo atual [O, metadata].

## Processo
- [ ] Captura feita e vista com olho crítico; **corrigida pelo menos 1 coisa** antes de dar por feito (bloxlab §9).
- [ ] Qualquer coisa que o dono diga parecer "feita por IA" entra nesta lista de imediato, com o motivo genérico (regra do BANNED).
