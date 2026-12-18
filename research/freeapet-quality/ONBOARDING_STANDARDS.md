# Onboarding: normas para o FreeAPet

Versão 1, 2026-12-01. Base:
- docs oficiais `onboarding-techniques`, `retention` e `funnel-events` [O];
- sinais do RFY: bounce <60 s e 61–180 s [O];
- tempos dos hits [V, JoCoding].

## 1. O que a Roblox diz [O]
- Três técnicas: **elementos visuais**, **tutoriais contextuais** (disparam na primeira vez que se usa uma função) e **dicas temporizadas** (só para quem empanca).
- "Presenting instructions visually with as few clicks or taps as possible."
- As dicas aparecem só depois de a maioria já ter feito o passo. No exemplo da docs: quase todos carregam no botão em 10 s, por isso o destaque aparece aos 11 s, só uma vez.
- Testar os atrasos com Experiments (ex.: 5 s contra 10 s) e aplicar o vencedor com Configs, sem reiniciar servidores.
- FTUE: chegar à diversão "ideally in 5 minutes or less".
- A docs mostra um funil com **70% de abandono** entre o 1.º e o 2.º passo. O funil diz onde está o problema.

## 2. Guião dos primeiros 3 minutos (direção A)

| Tempo | O que acontece | Técnica |
|---|---|---|
| 0–3 s | Spawn **na plataforma de lançamento, ao lado da tua base já atribuída**. Câmara a mostrar o vale e as criaturas | Visual |
| 3–5 s | O botão de lançar pulsa. Texto de 3 palavras no mundo: "Toca para atirar!" | Visual |
| 5–12 s | 1.º lançamento: sempre PERFECT assistido, cai na Floresta perto e apanha um Common garantido | – |
| 12–15 s | Cartão de revelação: "Apanhaste um Mossling!" Toca, e a criatura salta para a base | Feedback |
| 15–40 s | 2.º–4.º lançamentos livres. A partir do 3.º, uma Uncommon garantida (primeira variedade de raridade) | – |
| 40–60 s | O Cash/s da base aparece no HUD com animação. "Próximo: Treina para atirar mais longe" | Contextual |
| 60–90 s | 1.º upgrade de força (preço dimensionado para estar pago aqui). O lançamento seguinte vai visivelmente mais longe | Contextual |
| 90–180 s | Novo tipo de criatura; o índice abre com um badge ("3/20 Floresta") | Contextual |
| ~3–5 min | Primeira Rare garantida (1 vez). Convite opcional: "Lança com um amigo para mais sorte" | Contextual |
| >5 min | Dica temporizada **só para quem não abriu o índice ou a loja** | Timed hint |

**Proibido nos primeiros 3 min:**
- escolher um inicial antes de jogar;
- cutscenes de mais de 1 s;
- diálogos de NPC;
- teleportes;
- batalhas por turnos;
- pop-ups de compra em Robux;
- recompensa diária a tapar o ecrã no primeiro login (adiar para a 2.ª sessão).

Sobre o inicial: se ficar, pode surgir como "o teu primeiro companheiro", oferecido na 1.ª captura ou depois dos 3 min. Nunca é uma porta de entrada.

## 3. Funil de onboarding (instrumentação obrigatória antes de publicar)

`AnalyticsService:LogOnboardingFunnelStepEvent`, só no servidor:

| Passo | Nome |
|---|---|
| 1 | Joined (spawn) |
| 2 | FirstThrow |
| 3 | FirstCatch |
| 4 | CreatureInBase |
| 5 | FirstUpgrade |
| 6 | OpenedIndex |
| 7 | ReachedBiome2 |
| 8 | Session2Start (D1 return) |

- Custom events: `ThrowPerfect`, `CaptureFailed`, `BossJoined`, `FriendThrow`.
- Funis recorrentes (`LogFunnelStepEvent` com `funnelSessionId`) para o boss e as missões.
- Validar os números de passo no servidor [O].

## 4. Critérios de sucesso
- **Playtest interno (10 pessoas, preset de telemóvel):**
  - 1.ª captura em 15 s ou menos em 9 de 10;
  - ninguém pergunta "o que faço?" nos 3 primeiros minutos;
  - 7 de 10 dizem que voltariam.
- **Publicado:**
  - passo 2 → 3 acima de 90%;
  - passo 3 → 5 acima de 70%;
  - bounce do RFY <60 s abaixo do benchmark de jogos parecidos.
- **D1:** acima da mediana de jogos parecidos no Creator Analytics (benchmark P50–P90 [O]). Referência externa: mediana de 10,3% [V, GameAnalytics].

## 5. Jogador que volta
- Ecrã de regresso de 1 cartão: "Enquanto estiveste fora: +12.400 Cash", depois a recompensa diária e a missão do dia. Fecha com um toque.
- Mostrar o que mudou desde a última sessão (criatura de evento nova, boss esta semana).
- A dica de "lança com um amigo" volta na 2.ª e 3.ª sessão se o jogador nunca jogou com outra pessoa.
