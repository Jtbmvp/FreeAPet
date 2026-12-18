# Discovery na Roblox (estado a 2026-12-01)

Pesquisa feita a 2026-12-01. Legenda das fontes:
- **[O]** oficial da Roblox (docs, newsroom, posts de staff no DevForum).
- **[V]** fornecedor ou tracker de terceiros.
- **[C]** comunidade ou opinião.
- **[J]** juízo nosso.

Nenhuma página oficial mostra a data da última atualização. As citações são curtas e as restantes linhas são paráfrases. Antes de usar um número exato, confirmar na página.

---

## 1. Como funciona o Recommended for You (RFY) [O]

Fonte: https://create.roblox.com/docs/discovery e https://create.roblox.com/docs/discovery-faq (lidas a 2026-12-01).

1. **Retrieval.** Escolhe um subconjunto de jogos que cada utilizador pode gostar, a partir de sinais de engagement, retenção e monetização. Para entrar basta "a very low minimum number of plays from any source". O pre-ranking reduz a lista a cerca de 100 jogos por Home de utilizador.
2. **Ranking.** Personaliza e ordena esse subconjunto para cada utilizador.

Regra-chave, citada: *"Roblox doesn't count the engagement, monetization, or retention of users first acquired from ads, curation, friends, search, social media, or any other source in the ranking stage."*

- **Só os jogadores que chegam pelo RFY contam para o ranking.**
- Anúncios, amigos, YouTube e pesquisa servem para acelerar o retrieval. Não melhoram a nota.

### Sinais, por ordem de importância [O]

Todos são médias por utilizador, medidas só em quem entrou organicamente pelo RFY.

| Prioridade | Sinal | Definição oficial (paráfrase) |
|---|---|---|
| Mais importante | **Play-through rate (PTR)** | % de quem vê o jogo no RFY e entra |
| Mais importante | **First play bounce rate** (negativo) | % que sai depressa na 1.ª sessão; janelas **<60 s** e **61–180 s** |
| Mais importante | **Play days per user** | dias únicos jogados, em janelas **D1, D2–7, D8–28** |
| Mais importante | **Playtime per user** | tempo médio, **com limite de 60 min por utilizador, por jogo, por dia** |
| Importante | **Intentional co-play days** | dias em que volta para jogar com amigos (join, convite, servidor privado) |
| Importante | **Qualified play sessions per user** | sessões com significado; filtra cliques acidentais e saídas rápidas |
| Importante | **Spend days per user** | dias únicos com gasto de Robux |
| Importante | **Robux spent per user** | Robux por utilizador |

Outras regras oficiais:
- "There is no single signal that determines ranking."
- Os sinais chegam por fases: primeiro PTR e bounce, depois D1, depois D2–7 e por fim D8–28. Um jogo novo não espera 28 dias.
- Um mau arranque não é castigado. A janela é móvel e o algoritmo volta a testar o jogo todos os dias.
- O género não é um fator explícito de ranking. Mesmo assim, tags erradas trazem bounces.
- Jogos finitos ou de história não são penalizados por terem menos retenção longa.
- Os benchmarks do Creator Analytics não entram no algoritmo.
- A ordem oficial para quem melhora o jogo é: **com retenção fraca, corrigir primeiro o gameplay; com retenção boa, melhorar a monetização pode aumentar as impressões.**

### Explore e Expand [O]

- Depois de um update, o RFY pode trazer um pico de jogadores novos. A isto a Roblox chama **explore**.
- Se essa coorte tiver bom engagement e monetização, o jogo passa a ser recomendado a mais coortes parecidas. A isto chama **expand**.
- Staff (DevForum t/3545483, 2025-06-05, citado pelo JoCoding): depois do pico, as impressões "tend to stabilize somewhere between".
- Staff (t/4935276, 2026-11-04): em jogos novos, à medida que o jogo chega a mais gente, o PTR pode descer e o bounce subir.
- **[J]** Uma queda depois do primeiro pico é normal. Sozinha, não é razão para refazer o jogo.

### O que mexe nas impressões, segundo a docs [O]
1. Os teus updates.
2. Mudanças da Roblox.
3. O tráfego total da Home: o pico é ao sábado, e há sazonalidade (verão, regresso às aulas, feriados).
4. Outros jogos a ganharem terreno.

Dashboard: Creator Analytics > Acquisition > **Home Recommendations**.

---

## 2. Mudanças confirmadas em 2026 (cronologia) [O]

| Data | Mudança | Fonte |
|---|---|---|
| 2026-03-09 | "Today's Picks" passa a **Standout Games** (jogos novos: mecânica nova, visual distinto ou género pouco representado). Novo sinal "Deep play through rate". Anúncios misturados no RFY para todos. | DevForum t/4502571 |
| 2026-03-26 | Novo sinal "7-day qualified play sessions per user". O "Not interested" (dismiss) começa a entrar no discovery. | t/4502571 (update) |
| 2026-04-02 | Vídeo em Standout Games; sort "Avatar" na Home. | t/4502571 |
| 2026-05-14 | Vídeos de gameplay em Standout: **+47% quality plays** e +1,09% playtime em teste. Expandido para o RFY. | t/4502571 |
| **2026-06-15** | **Janela do RFY passa de 7 para 28 dias** (D1, D2–7, D8–28). **Sai o QPTR; entram o PTR e o first-play bounce.** Pesos relativos publicados (só num gráfico em imagem). Razão citada: jogos com "exciting thumbnails but don't deliver long-term value" tiravam lugar a jogos melhores. | Newsroom de John Ciancutti (Chief Growth Officer): https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox ; DevForum t/4684575 |
| 2026-07-29 | Vídeo de gameplay em autoplay no RFY (hover no desktop; scroll no telemóvel). Não muda o ranking. Até **+39% playtime vindo do RFY** em teste (maio a julho). | t/4502571 |
| 2026-08-06 / 08-20 | A Home passa a pesar retenção **e** monetização. "If your game has strong retention, improving monetization can help you earn more Home impressions." Ativo para todos a 2026-08-20 (segundo o próprio tópico). | DevForum t/4779042 |
| 2026-10-19 | Sem thumbnail personalizado, o jogo deixa de ter impressões na Home (data segundo o JoCoding; a regra está na docs). | docs/discovery; JoCoding [V] |
| 2026-11-03 | "Promotional Text" (beta): linha curta para updates, para não encher o título de tags. | JoCoding, nota de campo [V] |
| 2026-11-20 | Avaliação Kids & Select: o limiar desce de 250 para **100 plays de jogadores muito envolvidos em 60 dias**. Ver §6. | JoCoding a citar a docs e a recap semanal [V→O] |

Em teste, sem confirmação de lançamento: a thumbnail personalization passar a usar o PTR (t/4684575), sorts personalizados ("Because you played X") e um flyout móvel.

**Contexto de plataforma [O, citado pelo JoCoding a partir da Q3 2026 shareholder letter]:**
- Cerca de **40% do top 100 semanal do RFY** (por impressões) foram jogos criados nos últimos 3 meses.
- A Roblox diz que há jogos "created almost entirely with AI" no top 20.
- 138M de DAU no Q3 2026.
- O RFY "intentionally provides more impressions for highly retentive games at the expense of near term monetization" (Q2 2026 letter).

---

## 3. Thumbnails e ícone [O]

Fonte: https://create.roblox.com/docs/production/publishing/thumbnails.

- **Obrigatório para ter impressões na Home:** pelo menos 1 thumbnail personalizado.
- Até **10** imagens ou vídeos. Formato **16:9, 1920×1080**, menos de 3 MB. Vídeo: 3 uploads por mês, sem narração, sem música com letra, sem "Free UGC!" ou "50% off".
- **Thumbnail personalization:** com **2 a 5 thumbnails ativos**, a Home mostra a cada utilizador o mais relevante e otimiza o **qualified play-through rate**. Em média **+8,5%**; alguns jogos **+50%**.
- Guia oficial: testar thumbnails novos a cada update grande e depois **não mexer até ao update seguinte**.
- Não pôr texto essencial no fundo da imagem, porque a contagem de jogadores tapa-o. A imagem deve mostrar o que o jogador vai ter; o tom e a cor sinalizam o género.
- Teste de ícone, título e descrição: a docs de analytics manda "test different game icons, titles, and descriptions to see how they impact your play through rate".
- Benchmark de mercado [V, JoCoding, 76 jogos dos charts a 2026-11-01]: jogos jovens têm uma mediana de **3 thumbnails** no lançamento; os antigos, **8**.

---

## 4. Originalidade, clones e metadata [O]

- Metadata e place files "closely resembling existing games are no longer prioritized".
- Para jogos indistinguíveis, a Roblox destaca o que "first added the unique metadata and/or placefile", e não o mais antigo.
- Usa "multiple objective measures via models and human reviews".
- Regra prática da FAQ: se uma pesquisa devolve muitos jogos visualmente e no título indistinguíveis, esses jogos perdem discoverability.
- Exposição reduzida também por: liderar com giveaways (exemplo citado: "Robux! Play now!"), metadata que não corresponde ao jogo, ou recompensas monetárias promocionais.
- Estado visível num banner do Creator Dashboard, atualizado diariamente. Recurso: Support > Discovery Content Quality > Quality Reduced Exposure.
- "Do games need to be novel to get discovered on Home? **No.**" (t/4502571). Só o Standout Games é curado por novidade.

---

## 5. Analytics e benchmarks [O]

Fontes: https://create.roblox.com/docs/production/analytics e /analytics-dashboard.

- Ordem recomendada:
  1. D1 e session time.
  2. D7 e D30.
  3. Conversão de pagantes e ARPPU.
  4. Depois, aquisição (PTR).
- KPIs aparecem com **>10 DAU e 10 horas de jogo durante 7 dias seguidos**. O benchmark de jogos parecidos aparece com **100+ DAU**.
- O benchmark mostra a faixa entre os percentis **50 e 90**. Exemplo da própria docs: D1 entre 12,11% e 18,73%.
- **Funnel events** (`LogOnboardingFunnelStepEvent`): só no servidor, só em jogos publicados, até 10 funis. Exemplo da docs: **70% de abandono** entre "In Farm" e "Plant Seed".
- FTUE: chegar à diversão "ideally in 5 minutes or less". Updates pequenos a cada **2–4 semanas**; grandes a cada **2–3 meses**.

Benchmarks de retenção externos [V, GameAnalytics 2026, mais de 500 jogos grandes, citado pelo JoCoding]:

| | D1 | D7 | D30 |
|---|---|---|---|
| p25 | 8,4% | 1,0% | 0,3% |
| Mediana | 10,3% | 1,6% | 0,5% |
| Top 1% | 22,2% | 9,1% | 4,7% |

Sessão mediana por jogo: 9,8 min (p90 14,7). A GameAnalytics avisa que até a mediana descreve "large, established games".

**Não usar** tabelas de blogs que dizem "D1 de 25–35% é normal". Não indicam método.

---

## 6. Elegibilidade e alcance por idade (crítico para um jogo de criaturas) [O]

Fonte: https://create.roblox.com/docs/production/publishing/kids-and-select (lida a 2026-12-01).

- Escalões de conta:
  - **Roblox Kids**, 5–8 anos: conteúdo Minimal/Mild.
  - **Roblox Select**, 9–15 anos: conteúdo Minimal, Mild ou Moderate (9+).
  - **Roblox**, 16+ com idade verificada.
- Sem passar a avaliação, quem tem menos de 16 anos não chega ao jogo, salvo aprovação manual dos pais ("Approved Experience").
- O fluxo simples de publicação ("Content May Vary") chega só a contas 16+ com idade verificada.
- **Para chegar a todas as idades** é preciso:
  - dono com idade verificada (estimativa facial abaixo dos 18; documento de identificação a partir dos 18) e com 2FA;
  - o questionário de conteúdo com resultado Minimal, Mild ou Moderate;
  - Plus/Premium durante 2 meses seguidos, ou uma taxa única reembolsável por jogo (devolvida 90 dias depois). O valor está noutra página; o JoCoding indica 1.000 Robux [V];
  - avaliação: uma fase de teste só com 16+, depois análise horária e revisão de segurança, até **"100 unique plays by highly engaged age-checked users within a 60-day window"**. Segundo o JoCoding, o limiar era 250 antes de 2026-11-20 [V].
- Opcional: revisão acelerada por **50.000 Robux** (reembolsável).
- Um "highly engaged player" tem requisitos de antiguidade da conta, tempo no jogo e gasto em qualquer parte da Roblox nos últimos 60 dias. Não precisa de gastar no teu jogo.
- Progresso em: Creator Hub > jogo > Publish Settings > Manage Audience.
- Comunidade [C, DevForum t/4705340 e t/4685932, 2026-06, relatos dos próprios]: jogos presos por engano em 16+ perderam **54–82% de CCU**.
- **[J]** O público de jogos de criaturas é jovem. Sem Kids & Select, o FreeAPet fica fora da maior parte da sua audiência. É um gate de lançamento P0.

---

## 7. Mobile [O + V]

- As páginas de Discovery não têm regras específicas para mobile.
- A docs liga o bounce a sessões curtas. Comunidade [C, t/4684575]: telemóveis fracos que crasham inflacionam o bounce. Um crash ao carregar é um bounce de menos de 60 s.
- Dispositivos [V, GameAnalytics]: 44% dos jogadores usam telemóvel e PC, 40,8% só PC e 11,6% só telemóvel.
- **[J]** Testar sempre num telemóvel fraco antes de cada update.

---

## 8. O que isto implica para o FreeAPet [J]

1. **Os primeiros 60 s e os primeiros 3 min são o produto.** O bounce mede exatamente estas janelas. O primeiro prémio tem de chegar em segundos.
   - Mercado medido [V, JoCoding, 2026-11-03]: Steal An Egg dá um ovo em cerca de 2 s e um pet em cerca de 9 s; Throw Food For Animals em 16–27 s; +1 Spider Arm em 13 s.
   - Uma cutscene de entrada, a escolha de um inicial e uma batalha por turnos antes do primeiro prémio são risco direto de bounce.
2. **D8–28 pesa desde junho de 2026.** Um viral de 2 semanas sem razão para voltar perde o RFY. Coleção longa, eventos semanais e objetivos de vários dias contam mais do que antes.
3. **Os co-play days são um sinal oficial.** Jogar com amigos tem de ser intencional e recompensado (bónus de amigo, base partilhada, troca, boss cooperativo). Não chega ter um servidor partilhado.
4. **O playtime tem um limite de 60 min por dia.** Não compensa esticar sessões com esperas. Compensa trazer o jogador de volta em mais dias.
5. **A monetização só ajuda depois da retenção.** Primeiro o loop, depois a loja.
6. **Os thumbnails têm de mostrar o gameplay real** (há penalização por desajuste e o vídeo agora faz autoplay). Lançar com pelo menos 3, com 2–5 ativos na personalization, e um vídeo de gameplay.
7. **Originalidade:** nome, ícone e imagens próprios. Nada de "Steal a ___ Egg". O mercado de "___ for Eggs/Animals" está cheio de clones; ver CURRENT_MARKET_RESEARCH.md.
8. **Kids & Select antes do lançamento público.**

## Limitações
- Os pesos exatos dos sinais só existem num gráfico em imagem que não conseguimos ler (t/4684575).
- Tudo o que vem do JoCoding foi reportado por eles, salvo o que confirmámos diretamente na docs (os requisitos de §6, exceto o valor da taxa).
- O artigo pedido, "how-roblox-evaluates-build-game-creation" (newsroom, 2026-10-08), **não é sobre o Discovery**. É sobre como a Roblox avalia jogos gerados pela ferramenta Build, com 4 notas: spec, qualidade estática (engenharia + design), playtest por agente e qualidade visual num viewport de telemóvel. Exemplo do artigo: um obby com engenharia 98 e **design 31**. Útil como sinal de que a Roblox mede "core-loop depth, progression, replayability, innovation" e o acabamento visual no telemóvel. Não há prova de que isto entre no RFY.
