# Monetização ética: normas para o FreeAPet

Versão 1, 2026-12-01. Base:
- docs oficiais `paid-random-items` e `kids-and-select` (lidas a 2026-12-01) [O];
- `discovery-faq` [O];
- benchmarks de passes [V, JoCoding, 76 jogos dos charts, 2026-11-01];
- passes públicos dos hits [M].

## 1. Princípios
1. **A retenção primeiro.** A Roblox diz que, com retenção fraca, a monetização não ajuda. Com retenção boa, ajuda nas impressões (`discovery-faq`, DevForum t/4779042) [O].
2. **O jogo grátis é completo.** Cerca de 3,8% dos jogadores gastam alguma coisa num ano [V, GameAnalytics]. Pagar acelera e embeleza; não desbloqueia conteúdo essencial nem salta paredes (sim do bot pago em PROGRESSION_AND_ECONOMY.md §5).
3. **O público é jovem** (Kids 5–8 e Select 9–15). Nada de pressão, culpa ou urgência falsa em ofertas pagas.
4. **Os spend days são um sinal do RFY** [O]. Isto favorece compras pequenas e úteis ao longo de vários dias, não uma compra grande e única.

## 2. Catálogo de lançamento (proposta)

Benchmark [V]: jogos jovens nos charts têm uma mediana de 6 passes. Os preços mais comuns são 99, 149 e 199. **Nenhum preço acima de 800 antes de haver procura.**

| Item | Tipo | Preço de partida (R$) | Nota |
|---|---|---|---|
| x2 Cash | Pass | 99–149 | É o passe padrão de todos os hits [M] |
| Lançamento automático (Auto Throw) | Pass | 149–199 | Conveniência. Deve render menos do que o lançamento manual PERFECT (para não esvaziar o skill) |
| +Slots de habitat | Pass | 99–199 | Capacidade |
| VIP (sala/emote/cor da nametag + pequeno bónus) | Pass | 199–299 | Cosmético e estatuto |
| Pack de cápsulas de sorte | Developer product | 25–99 | **É paid random item**: ver §3 |
| Skins de cápsula / trilhos de lançamento | Product/pass | 49–199 | Cosmético puro; o mais seguro de todos |
| Bundle de update (cosmético + boost temporário) | Product | 199–349 | Lançado junto com cada update (padrão Fish for Secret Animals [M]) |
| Servidor privado | Nativo | 0–100 | Ajuda o co-play intencional |

**Não usar:** x4 ou x8 empilháveis, "PHANTOM 2.299" e afins, nem passes que mexem na raridade sem mostrar as odds.

## 3. Paid random items (regras oficiais, obrigatórias) [O]

Fonte: https://create.roblox.com/docs/production/monetization/paid-random-items

Aplica-se a tudo o que é aleatório e comprado com Robux ou com moeda comprada com Robux:
- cápsulas pagas;
- a **roda da sorte** do FreeAPet, se der spins por Robux;
- boosts de sorte ("x2 Luck" conta como modificador de probabilidade).

- Mostrar **todos os resultados e as odds numéricas antes da compra**, a somar exatamente 100%. Uma lista longa pode ficar atrás de um botão com a palavra "Info" ou "Details": um (i) sozinho não chega.
- Os boosts de sorte têm de explicar numericamente as odds alteradas antes da compra, e as odds mostradas têm de se atualizar enquanto o boost está ativo.
- Odds de resultados únicos atualizam-se depois de obtidos.
- `PolicyService:GetPolicyInfoForPlayerAsync()`:
  - `ArePaidRandomItemsRestricted = true` obriga a uma alternativa. Opções: caminho grátis (ex.: cápsulas por marcos), ordem fixa divulgada, compra direta ao valor esperado, esconder o item ou bloquear com uma mensagem.
  - `IsPaidItemTradingAllowed = false` impede trocar resultados pagos.
- Responder ao questionário de maturidade conforme o que o código faz de facto.
- **[J]** Construir a UI de odds **a partir da mesma tabela que faz o roll** (o JoCoding recomenda isto), para nunca divergirem.
- As recompensas aleatórias ganhas sem Robux (lançamentos normais) não precisam de divulgação. Mostrar mesmo assim dá confiança.

## 4. Implementação técnica [O, via JoCoding]
- Conceder tudo no servidor, em `ProcessReceipt` idempotente (registo de compras na ProfileStore).
- **Nunca fixar preços no código da UI:** os subscritores da Roblox Plus veem 10–20% de desconto. Ler `GetProductInfoAsync` (`PriceInRobux`).
- Free trials de passes estão disponíveis a partir de 2026-12-02 (opt-in por passe) [V, JoCoding]. Confirmar na docs antes de usar.

## 5. Proibido no FreeAPet (padrões predatórios)
- Pop-up de compra nos primeiros 3 minutos ou no fim de um falhanço ("Compra para tentar outra vez!").
- Timers de urgência em ofertas **pagas** ("Só mais 04:59!"). Timers de restock grátis no jogo são aceitáveis (padrão Grow a Garden).
- Preços âncora falsos (riscados sem nunca terem existido).
- Moeda premium que esconde o preço real.
- Escassez falsa de itens pagos.
- Mensagens de culpa ("Os teus pets estão tristes, compra…").
- Vantagem paga em PvP (se houver arena: só cosméticos).
- Recompensas em Robux, "Free UGC" ou giveaways como gancho de título ou thumbnail. A Roblox reduz a exposição por "leading with giveaways" [O].

## 6. Onde e quando aparece a loja
- Botão na coluna esquerda e pad junto à base. Nunca no caminho do loop.
- Primeira menção a uma oferta paga: depois do 1.º bioma novo ou na 2.ª sessão, num cartão discreto e que se fecha.
- Depois de um Legendary: "Mostra aos amigos" (convite), não "Compra mais sorte".
- Ofertas personalizadas ou A/B de preço: só com Experiments, e mudando uma coisa de cada vez.

## 7. Métricas
- Creator Analytics: conversão de pagantes, ARPPU e ARPDAU contra o benchmark de jogos parecidos (P50–P90) [O].
- Taxa de gostos acima de 0,85 depois dos primeiros 1.000 votos. Abaixo de 0,76, rever a pressão de monetização e o onboarding [V, JoCoding].
- Pedidos de reembolso e queixas no grupo: ler semanalmente.
