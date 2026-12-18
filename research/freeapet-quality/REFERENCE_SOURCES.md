# Fontes de referência

Todas acedidas a **2026-12-01**, salvo indicação em contrário.

Fiabilidade:
- **A:** oficial da Roblox.
- **B:** dados medidos de API pública, ou repositório com método e datas.
- **C:** fornecedor ou tracker com método parcial.
- **D:** guias, imprensa e comunidade.

## 1. Oficiais da Roblox (A)

| Fonte | Usado para | Nota |
|---|---|---|
| https://create.roblox.com/docs/discovery | Sinais do RFY, Explore/Expand, thumbnail obrigatório, exposição reduzida | Sem data de atualização na página |
| https://create.roblox.com/docs/discovery-faq | Prioridade dos sinais, fases, clones, anúncios | Idem |
| https://create.roblox.com/docs/production/analytics | Ordem de otimização, definições (D1, sessão) | |
| https://create.roblox.com/docs/production/analytics/analytics-dashboard | Benchmarks P50–P90, elegibilidade dos KPIs | |
| https://create.roblox.com/docs/production/analytics/retention | FTUE ≤ 5 min, cadência de updates | |
| https://create.roblox.com/docs/production/analytics/funnel-events | Funis de onboarding | |
| https://create.roblox.com/docs/production/publishing/thumbnails | Tamanhos, personalization (+8,5% de qualified PTR), vídeo | |
| https://create.roblox.com/docs/production/game-design/onboarding-techniques | Técnicas de onboarding | |
| https://create.roblox.com/docs/production/game-design/ui-ux-design | Convenções de UI | Sem números |
| https://create.roblox.com/docs/production/publishing/kids-and-select | Requisitos de alcance para todas as idades (100 plays em 60 dias) | O valor da taxa está noutra página (não lida) |
| https://create.roblox.com/docs/production/monetization/paid-random-items | Odds, PolicyService | |
| https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox | Mudança de 7 para 28 dias (2026-06-15, John Ciancutti) | |
| https://about.roblox.com/newsroom/2026/10/how-roblox-evaluates-build-game-creation | Avaliação da ferramenta Build (2026-10-08) | **Não é sobre o Discovery** |
| https://devforum.roblox.com/t/recommended-for-you-algorithm-improvements-that-better-value-long-term-retention/4684575 | Lista de sinais, saída do QPTR (2026-06-15) | Os pesos estão só numa imagem, não lida |
| https://devforum.roblox.com/t/boost-your-discovery-by-building-games-people-want-to-play/4779042 | Retenção + monetização (2026-08-06; ativo a 08-20) | |
| https://devforum.roblox.com/t/how-we-are-improving-home-this-year/4502571 | Standout Games, vídeo no RFY, dismiss (março a julho de 2026) | |
| https://devforum.roblox.com/t/tests-continuing-to-improve-the-%E2%80%98recommended-for-you%E2%80%99-algorithm/4067565 | Testes de variedade de géneros (2025-11-13) | |
| https://devforum.roblox.com/t/discovery-on-roblox-past-present-and-future-vision/2859111 | Visão de 2024 (7,5B de impressões por dia; a Home tem mais de 90% do tráfego) | **Antiga (2024-02-28)** |
| https://github.com/Roblox/creator-docs | Commits de out–dez 2026 | Os commits do bot não indicam ficheiros; nada de relevante encontrado na página 1 |

## 2. Repositórios de conhecimento (B/C)

| Repo | Licença | Último push (API) | Estrelas | Usado para | Fiabilidade e notas |
|---|---|---|---|---|---|
| https://github.com/MarkRuiz00/RbxUiStudio | **MIT** (o GitHub mostra NOASSERTION; o ficheiro LICENSE é MIT) | 2026-10-13 | 8 | Convenções de UI de 20 jogos, checklist responsiva | B. Diz verificar contra as docs e marca o que não verificou. As cores foram amostradas de JPEG (±10%). Também contém uma ferramenta (MCP e plugin): **não executada** |
| https://github.com/SmnHrr/roblox-ai-research | **Sem licença** (todos os direitos reservados por omissão) | 2026-10-30 | 0 | Biblioteca visual (11.968 imagens, das quais 6.602 ícones e thumbnails de jogos) | C. Útil para consultar e inspirar. **Não reutilizar imagens.** Muitas são propriedade intelectual de terceiros |
| https://github.com/Sirrseals03/roblox-trend-tracker | **Sem licença** | 2026-12-01 (hourly) | 0 | CCU horário de cerca de 6.000 jogos desde 2026-10-06, passes, estilos, tendências | B para o CCU (API oficial pública); C para as tags e os estilos (classificados por IA). O próprio README avisa que os termos da Roblox restringem a recolha automatizada e o uso para treino de IA. Usámos os dados só para análise; **nenhum script executado** |
| https://github.com/imhugiok/bloxlab | MIT | 2026-06-26 | 1 | Anti-AI-slop, skill de simulator | C. Em espanhol; as regras são opinião com algumas "lições testadas" |
| https://github.com/PieLord757/roblox-game-development | MIT | 2026-10-29 (commit único) | 0 | `de-ai` (BANNED), `de-ai-ui`, economia, game design por categoria | C. Opinião estruturada; sem dados de mercado |
| https://github.com/JoCoding-Inc/roblox-skills | MIT (+ NOTICE.md) | 2026-12-01 (muito ativo; PR #225) | 3 | Benchmarks de lançamento (76 jogos), market research com tabela de fontes, tempos até ao 1.º prémio, regras de economia, mobile, tipografia, Discovery | **B.** Indica fonte e data em cada número e classifica O/M/V/C. É a fonte secundária mais útil. Liga-se ao produto comercial "RoDesigner" dos mesmos autores, por isso ignorámos as recomendações desse produto. `kids-and-select.md` estava vazio no clone |

Outros repositórios encontrados, **não avaliados em profundidade** (por falta de tempo):

| Repo | Nota |
|---|---|
| https://github.com/brockmartin/roblox-game-skill | Cerca de 143 estrelas segundo a pesquisa |
| tabooharmony/roblox-brain (https://www.skills.sh/tabooharmony/roblox-brain/roblox-game-design) | O JoCoding diz que "pairs with roblox-brain" |
| greedychipmunk/agent-skills | |
| gamedev-skills/awesome-gamedev-agent-skills | |
| AshExplained: coleção de 34 skills Roblox | "Health score" baixo no diretório |

## 3. Trackers e imprensa (C/D)

| Fonte | Usado para | Fiabilidade |
|---|---|---|
| https://rowatcher.com/games/10563114921/steal-an-egg | Pico de 14,3M de Steal An Egg (2026-09-19) | C (o próprio método admite 30–50% de erro em estimativas de receita; não usámos receita) |
| https://otakukart.com/robloxs-steal-an-egg-reaches-6-billion-visits-and-14-2-million-peak-concurrent-players/ | 14,2M, 6B de visitas (relatório Aream & Co Q3) | D |
| https://www.industry.co.id/read/155709/roblox-event-viral-steal-an-egg-puncaki-tangga-game-terpopuler-hari-ini | 9,9M a 2026-09-08 | D |
| https://progameguides.com/roblox/complete-throw-food-for-animals-beginners-guide-roblox/ e https://axeetech.com/?p=120541 | Mecânicas do Throw Food For Animals (15 zonas, +5 studs por nível) | D |
| https://allthings.how/steal-an-egg-beginner-guide-biomes-speed-and-pets-explained/ e https://games.gg/roblox/guides/steal-an-egg-beginner-guide/ | Mecânicas do Steal An Egg (gates por velocidade, guardião, mutações) | D |
| https://www.rotrends.com/game/10766972131/Throw-Food-For-Animals | Existência e listagem | C (os termos proíbem bots; não fizemos scraping) |
| GameAnalytics 2026 Roblox report (via JoCoding: https://gameanalytics.com/reports/2026-roblox-report) | D1/D7/D30, sessão, dispositivos, payers | C (mais de 500 jogos grandes; não é dado da Roblox) |
| Roblox Q2/Q3 2026 shareholder letters (via JoCoding) | 40% do top 100 do RFY são jogos novos; jogos feitos com IA no top 20; 138M de DAU | A, em segunda mão (não lemos o PDF) |

## 4. Não usados (de propósito)
- **RoMonitor Stats:** os termos proíbem scraping, cópia de dados e uso por IA.
- **Rolimons:** não acedemos diretamente. O tracker usa a lista pública como verificação cruzada.
- **YouTube:** sem acesso de browser nesta tarefa. Não afirmamos nada observado em vídeo, salvo os tempos medidos pelo JoCoding (marcados [V]).
- Tabelas de "D1 bom = 25–35%" de blogs sem método.

## 5. Limitações gerais
- Não jogámos nenhum dos jogos analisados. Os campos de GUI e de "primeiros 3 min" observados ficam como lacuna em VIRAL_GAME_CASE_STUDIES.md.
- Picos do tracker = máximo horário visto desde 2026-10-06.
- As páginas oficiais foram lidas através de um extrator automático. Confirmar números exatos na página antes de citações públicas.
