# Mundo e NPCs: normas para o FreeAPet

Versão 1, 2026-12-01. Base:
- mercado (CURRENT_MARKET_RESEARCH.md §2.6: mapas `zone_progression` e `plot_base`);
- bloxlab `anti-ai-slop` (MIT);
- JoCoding `roblox-store-art-pack` §1–2;
- docs oficiais de onboarding.

O estado atual do mapa do FreeAPet (biomas fechados, teleporte, interiores debaixo do mapa, NPCs de missões) está nas notas do projeto. Esta tarefa **não auditou o mapa no Studio**: era só de pesquisa.

## 1. Estrutura do mapa [J, a partir dos hits]

Os hits deste trimestre não têm mundo aberto. Têm dois formatos:
- **plot_base:** bases em fila, com uma área comum (Steal An Egg);
- **zone_progression:** uma faixa de zonas coloridas em linha, em que a distância é a progressão (Throw Food, Throw a Seed, Fish for Secret Animals).

**Proposta para o FreeAPet (direção A):**
```
[Bases dos jogadores em arco] → [Plataforma de lançamento] → Floresta → Deserto → Gelo → Reino Esquecido → (Vulcão) → (Ermo Tóxico)
                                                            0 m        150 m     400 m   800 m            ...
```
- Os biomas atuais deixam de ser salas fechadas com teleporte e passam a ser **troços contínuos de um vale** que se vê da base.
- A zona seguinte está **sempre à vista** (curiosidade: "O que há ali?").
- As criaturas da zona andam visíveis no vale. São a vitrina do que podes apanhar.
- Opcional, mais tarde: "expedição" a pé a um bioma para eventos e bosses (direção B como evento).
- **O tempo de caminhar até à ação é 0.** A plataforma de lançamento fica ao lado da base.

## 2. Bases
- Máximo de jogadores por servidor = número de bases. Hoje são 5 (`docs/DESIGN-v2.md`).
- Mercado: mediana de 15 nos charts, e 7–12 têm cerca de metade dos jogadores [V, JoCoding]. **[J] Subir para 8.** Com 5, um servidor parece vazio e há menos co-play.
- Plots atribuídos por fila de espera, não só à entrada (JoCoding §1a).
- **A base tem função visível:**
  - habitats por bioma (a criatura rende mais no seu habitat);
  - BillboardGui de $/s em cada criatura;
  - um pedestal para a criatura favorita (exibição);
  - uma placa com o nome do dono e "likes".
- Rendimento offline com limite (ex.: 8 h). É uma razão para voltar.

## 3. Arte e atmosfera (low-poly brinquedo)

- **Manter a direção low-poly tipo brinquedo** como diferença em relação ao meta `simulator_bright` genérico [M]. Precisa de acabamento:
  - Paleta por bioma de 3–5 cores + neutros, com `Color3` e não `BrickColor` (bloxlab §3).
  - Lighting do dia: `Atmosphere` leve, `ColorCorrection` com tinta por bioma, sombras suaves. Os passos entre biomas mudam a tinta de forma gradual.
  - **Matar a uniformidade:** rotação Y aleatória, escala variada e clusters irregulares de props. Nada em grelha perfeita (bloxlab §1).
  - Escala humana: avatar de cerca de 5 studs. As criaturas comuns entre 1,5 e 4 studs; as Legendary maiores do que o avatar (padrão "giant/huge", momentum 2,09x [M]).
  - Primeiro plano, plano médio e fundo em todas as vistas de câmara. Nada a flutuar e nenhum chão cinzento por defeito (PieLord `de-ai-ui`).
  - Evitar z-fighting: já houve duas passagens no FreeAPet; manter a regra de não construir à mesma cota.
- **Criaturas:**
  - silhuetas distintas (testar a preto puro: reconhece-se a espécie?);
  - anatomia própria por bioma;
  - animação idle com personalidade (piscar, coçar-se);
  - reação à captura (surpresa, depois alegria).

## 4. Sinalética e navegação
- Arco de entrada em cada bioma, com o nome e a distância (ex.: "DESERTO · 150 m"), legível da base. O texto do mundo tem de ter cerca de distância/19 studs de altura para chegar aos 14 px num telemóvel (JoCoding typography §3).
- Seta ou trilho de luz para o primeiro objetivo **só na primeira sessão** (técnica "visual elements" das docs de onboarding [O]).
- Se houver troço explorável: chão com cor de caminho, referências visíveis e sem becos sem saída.

## 5. NPCs: decisão

| Hoje (notas do projeto) | Decisão [J] | Porquê |
|---|---|---|
| NPCs de missões em 4 interiores (iglu, castelo, cabana, pirâmide) com pets exclusivos | **REWORK.** As missões passam para um painel de missões na GUI. Os pets exclusivos tornam-se recompensas de missão ou de índice | Andar até um interior para falar é fricção sem diversão. O JoCoding §1b ("Errands") diz que uma missão acaba no objetivo e que a viagem de volta não é divertida |
| NPCs de loja | **REMOVE como porta de loja.** Loja por botão na coluna esquerda + pad de toque junto à base | Os hits não têm NPCs de loja; têm a loja a um toque |
| Interiores debaixo do mapa | **REMOVE do loop principal.** Podem ficar como "salas secretas" de evento | Custam teleporte e transição e não servem o loop |
| 1–2 personagens com personalidade | **KEEP / ADD** como guia de onboarding (aparece na plataforma e fala em balão de 1 linha) e como anfitrião dos eventos | Dá identidade sem fricção |

Regras para os NPCs que ficarem:
- Nametag curta.
- `ProximityPrompt` com `HoldDuration` 0.
- Diálogo com 1–2 linhas, sem exposição e sem palavras banidas (ANTI_AI_SLOP_CHECKLIST.md).
- Utilidade imediata: uma missão ou um prémio. Nunca um NPC que só diz "olá".

## 6. Teleporte e viagem
- Com o mapa em faixa, não há teleporte entre biomas. A distância é a progressão.
- Manter só "Voltar à base", sem cutscene (até 0,5 s de fade), e "Ir para a base do amigo" (visitas).
- A animação de portal em espiral (pedido do dono de 2026-11-22) fica para eventos ou salas secretas. Fora do caminho crítico.

## 7. Verificação
- Captura de cada bioma a partir da base e de dentro, no preset de telemóvel.
- Medir o tempo entre o spawn e a plataforma de lançamento: objetivo de 3 s ou menos.
- Revisão contra ANTI_AI_SLOP_CHECKLIST.md e a checklist de composição do JoCoding `roblox-store-art-pack` §2.
