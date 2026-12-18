# Normas de gameplay do FreeAPet

Versão 1, 2026-12-01. Base:
- sinais oficiais do RFY (DISCOVERY_ALGORITHM.md);
- mercado de out–nov 2026 (CURRENT_MARKET_RESEARCH.md);
- JoCoding `roblox-design-and-launch` §1–1c (regras de design, sobretudo juízo, com indicação das fontes).

## 1. Core loop: as 3 camadas escritas antes de construir (JoCoding §1)

| Camada | FreeAPet, direção A "Throw-to-Catch" (recomendada) |
|---|---|
| Interação de minuto a minuto | Apontar ou fazer timing de uma cápsula; ver o voo; revelação |
| Ação mais repetida | Lançar e capturar |
| Motor de progressão | Força (distância) + cápsulas (sorte) + base (Cash/s offline) + índice por bioma + evolução |

Teste de clareza [J]: alguém que nunca jogou explica o jogo numa frase depois de 30 s. **"Atiras cápsulas para apanhar criaturas cada vez mais longe e raras, e elas fazem-te dinheiro na base."**

## 2. Regras com números

| Regra | Valor-alvo | Porquê |
|---|---|---|
| Tempo do spawn ao 1.º input com sentido | 5 s ou menos | O bounce mede <60 s [O]. Os hits respondem em 2–13 s [V] |
| Tempo até à 1.ª captura | **15 s ou menos** | Throw Food 16–27 s; Steal An Egg cerca de 9 s [V] |
| Duração de um ciclo (lançar → revelação) | 4–9 s | Throw Food: 3,8 s de voo e 9 s até ao cartão [V] |
| Mini-loop completo (ação → prémio → upgrade) | 5–10 min | Sessão mediana por jogo: 9,8 min [V, GameAnalytics] |
| Primeira compra de upgrade | antes de 90 s | Mostra o motor de progressão dentro da janela de bounce de 61–180 s [O] |
| Próxima meta visível | sempre no HUD | "Keep the next goal on screen" (JoCoding §1b) |
| Tempo do falhanço ao controlo outra vez | menos de 2 s | "Retry fast" (§1b) |
| Sessão que vale a pena | completa em 10 min; não esticar | O playtime tem limite de 60 min por dia no RFY [O] |

## 3. Risco e recompensa em cada ação (§1b)

- **Lançar:** o PERFECT dá distância e sorte; falhar dá um lançamento curto (nunca zero).
- **Capturar raras ou acima:** QTE de 1–2 s. Falhar não perde a cápsula comum, mas a criatura foge. A tensão é curta.
- **Boss de bioma (co-op):** risco de tempo limite; recompensa partilhada.
- Uma ação sem risco vira tarefa. Uma ação com risco sem saída vira abandono ("No dead ends").

## 4. Criaturas: utilidade e identidade

- **Cada criatura tem um traço numa frase** e números que o levam ao extremo, com uma fraqueza (§1b "Units with a one-line trait"). Exemplos:
  - "Duna-toupeira: rende 3x em habitats de deserto, 0,5x fora";
  - "Coruja-musgo: +sorte nos lançamentos à noite".
- A aparência segue o traço: silhueta distinta, anatomia própria, low-poly brinquedo. Ver WORLD_AND_NPC_DESIGN.md.
- **Evolução visível** (bebé → adulto, ou forma 2) com mudança de silhueta. O gancho da "Bug Tree" mostrou atração [M].
- Mutações e tamanhos dão variância de valor sem novas espécies (padrão Steal An Egg [O, descrição]).

## 5. Social: co-op intencional (é sinal oficial do RFY)

**Solo-viable, better with friends** (checklist do JoCoding §1a):
1. O loop completo funciona com 1 jogador num servidor vazio.
2. Bónus de amigo: lançar ao mesmo tempo que um amigo dá +sorte para os dois. A cápsula gigante (para Legendary ou acima) precisa de 2 jogadores.
3. Boss de bioma semanal, cooperativo, com até 4 jogadores.
4. Visitar bases e dar "like" na base, que vale um bónus pequeno a quem recebe.
5. `SocialService:PromptGameInvite` depois do 1.º Legendary ("Mostra aos amigos").
6. Spawn With Friends (módulo oficial). Funciona com 0 amigos: desde 2026-09-30, as APIs de amigos devolvem vazio para menores de 16 na Austrália [O, via JoCoding].
- Trocas: só depois do lançamento e só se `IsPaidItemTradingAllowed` permitir (MONETIZATION_STANDARDS.md).
- **Sem roubo de criaturas.** O dono já o retirou, e o nicho "Steal a ___" está saturado [M].

## 6. Combate por turnos: decisão

- **Não é a porta da captura.** Fica, se ficar, como modo opcional:
  - (a) boss de bioma em co-op;
  - (b) arena PvP 1v1, que já tem matchmaking feito.
- Evidência: RPGs de turnos de criaturas valem 1–10K de CCU, contra 20K–1M dos loops de ação física [M]. Uma batalha antes do primeiro prémio rebenta a janela de bounce.
- Se ficar: 3 ou menos ações por turno, decisão em 5 s ou menos, animação de cada turno em 1,5 s ou menos, uma batalha completa em 60 s ou menos, botão "auto".

## 7. Dificuldade e frustração
- Ajustar abaixo do que parece certo. O criador conhece todas as respostas (§1b).
- Picos e planícies: boss de bioma → zona fácil onde o novo poder se vê → zona para ganhar.
- Registar falhanços por etapa (custom event). Se o mesmo ponto falha N vezes, dar ajuda grátis (dica, rota alternativa).

## 8. Sentimentos-alvo (JoCoding §1c)
Principais: **"O que há ali?"** (curiosidade: silhuetas no índice, zona seguinte à vista) e **"Meu para cuidar"** (apego: criaturas na base, nome, evolução).
Secundários: "Consegui!" (PERFECT, Legendary) e "Melhor contigo" (lançamento em dupla, boss).

**Regra:** nenhum sentimento dirigido a uma compra. Sem FOMO pago, sem culpa, sem escassez falsa.

## 9. Validação de qualquer mecânica nova
1. Escrever: o que o jogador arrisca, o que ganha, e o que muda no motor de progressão.
2. Greybox e playtest no preset de telemóvel.
3. Funil (`LogFunnelStepEvent`) antes de publicar.
4. Comparar o D1 e o bounce do RFY antes e depois (Creator Analytics > Acquisition > Home Recommendations), descontando 2–7 dias de atraso nos sinais [O, staff].
