# Progressão e economia: normas para o FreeAPet

Versão 1, 2026-12-01. Base:
- JoCoding `roblox-design-and-launch` §1 ("Economy sim rules", notas de campo);
- PieLord `economy` (MIT);
- padrões dos hits (VIRAL_GAME_CASE_STUDIES.md).

**Não há números de receita ou retenção de outros jogos.** Os valores abaixo são pontos de partida a simular, não verdades.

## 1. Moedas: menos é mais

| Moeda | Fonte | Sumidouro | Decisão |
|---|---|---|---|
| **Cash** | Criaturas na base (por segundo, também offline com limite) | Cápsulas, treino de força, habitats, upgrades da base | KEEP (única moeda principal) |
| **Gemas / moeda premium** | – | – | **Não adicionar no lançamento.** Uma moeda paga intermédia esconde preços e complica as regras de odds |
| Pontos de evento | Bosses e eventos semanais | Loja do evento (cosméticos, criaturas de evento) | ADD quando houver o 1.º evento |

Regra do JoCoding §1: cada moeda ou stat visível tem resposta escrita a "o que a faz subir" e "para que serve". Sem resposta, corta-se.

## 2. Stats do jogador
- **Força (distância do lançamento)**: treino ativo (barras/minijogo) e upgrades com Cash.
- **Sorte**: tipo de cápsula, PERFECT, bónus de amigo e boosts.
- **Capacidade da base** (slots de habitat): upgrades com Cash.
- Nada mais no lançamento.

## 3. Raridades: de 9 para 6 (+ especiais)

Hoje há 9 (Common, Uncommon, Rare, Epic, Legendary, Mythic, Exotic, Ancient, Forbidden).
- Problema [J]: um jogador novo não distingue Exotic de Ancient nem de Mythic.
- A convenção do mercado tem cerca de 6 tiers mais "especiais" (RbxUiStudio, convenção 7).

Proposta:
- **6 normais:** Common, Uncommon, Rare, Epic, Legendary, Mythic.
- **2 especiais fora da escada:**
  - **Secret**: muito rara, por bioma; promessa "1 in X" (padrão Throw a Seed e Fish for Secret Animals);
  - **Forbidden**: só por evento ou boss. Nunca spawn natural, como o dono já queria.
- "Exotic" e "Ancient" passam a **mutações** (ex.: forma "Ancient" de qualquer espécie) em vez de tiers. Assim dão variância sem alongar a escada.

Odds de partida por lançamento num bioma (a simular e afinar):

| Tier | Base | Com PERFECT |
|---|---|---|
| Common | 60% | 52% |
| Uncommon | 25% | 27% |
| Rare | 10% | 13% |
| Epic | 4% | 6% |
| Legendary | 0,9% | 1,6% |
| Mythic | 0,1% | 0,4% |
| Secret | 1 em 10.000 (fora da tabela, roll separado) | |

Mostrar as odds no jogo (obrigatório só se forem pagas, mas recomendado sempre).

## 4. Curva de progressão
- **Zona = distância.** Bioma n começa a D(n). Proposta: 0, 150, 400, 800, 1.400 e 2.200 m.
- Custo do upgrade de força: cresce cerca de 1,6x por tier. Ganho por tier: cerca de 1,35x.
  - Afinar preço e ganho **juntos** no sim. Cortar só o preço faz o progresso disparar (JoCoding).
- Objetivos de tempo (sim com bot da rota pretendida, jogador grátis):

| Marco | Objetivo |
|---|---|
| 1.ª captura | ≤ 15 s |
| 1.º upgrade | ≤ 90 s |
| Bioma 2 (Deserto) | 8–12 min (dentro da 1.ª sessão) |
| Bioma 3 (Gelo) | sessão 2–3 (D1) |
| Bioma 4 (Reino Esquecido) | D3–D5 |
| Índice completo do bioma 1 | D2–D4 |
| Bioma 5–6 | D8–D28 (alimenta o sinal D8–28 do RFY) |

## 5. Regras do sim (JoCoding, notas de campo)
1. Correr um bot por cada forma de jogar: a rota pretendida e cada atalho (ficar parado com rendimento offline, repetir só uma ação). **Cada atalho rende menos do que a rota pretendida.**
2. Um ganho que cresce com o próprio stat que aumenta compõe juros. Num protótipo, um bot parado chegou ao topo em cerca de 5 min. `base * sqrt(1 + power * k)` esticou isso para cerca de 30 min. **Fixar um tempo-até-ao-topo para o bot parado.**
3. Correr o bot grátis e o bot com cada multiplicador pago (x2 Cash). Comparar os histogramas de onde cada um encrava. **Pagar acelera; não salta paredes de conteúdo.**
4. Correr o sim até ao fim antes de adicionar conteúdo. As paredes no fim só aparecem lá.
5. Rendimento offline: limite de horas e fração do rendimento online (ex.: 50%), para não ser melhor sair do que jogar.

## 6. Retenção D1 → D28 (o sinal que mais pesa desde junho de 2026 [O])
- **Diário:** missões diárias curtas (3 tarefas, cerca de 5 min); restock de cápsulas especiais no jogo a cada X horas (grátis, não é loja de Robux); recompensa de 7 dias (já existe no FreeAPet, a manter como Cash/cápsulas; ver MONETIZATION_STANDARDS.md sobre a roda).
- **Semanal:** boss de bioma em co-op e 1 criatura de evento.
- **Longo:** índice por bioma com recompensa; evoluções; mutações; biomas 5–6; "Secret" por bioma.
- **Atualizações:** pequenas a cada 1–2 semanas e grandes a cada 2–3 meses [O, docs de retenção: 2–4 semanas e 2–3 meses; os charts atualizam semanalmente [V]].

## 7. Feedback de transação
- Toda a compra tem som, animação do número a descer, o item a "voar" para o destino e a nova capacidade visível de imediato.
- Preço que não dá para pagar: vermelho (convenção oficial [O, ui-ux-design]) e "faltam X" em vez de só "sem dinheiro".
- Nunca pedir confirmação para compras baratas de moeda do jogo. Pedir sempre para Robux (prompt nativo).
