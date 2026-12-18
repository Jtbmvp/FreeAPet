# Normas de GUI do FreeAPet

Versão 1, 2026-12-01.

Base:
- RbxUiStudio (MIT; teardowns de 20 jogos de 2026-10-08);
- JoCoding `roblox-ui-mobile`, `roblox-ui-typography` e `roblox-ui-layout` (MIT; revistos em novembro de 2026);
- PieLord757 `de-ai-ui` (MIT);
- bloxlab `anti-ai-slop` (MIT);
- docs oficiais `ui-ux-design`.

Fontes completas em REFERENCE_SOURCES.md. Estas normas são **[J] aplicadas ao FreeAPet**. Onde um número vem de uma fonte, ela está indicada.

## 1. Identidade (decidir antes de desenhar)

Regra do PieLord (`de-ai-ui`): "Every screen's look comes from the game's own world."

Para cada ecrã, escrever uma linha: **"Isto parece ___ do mundo real, porque ___."**

Proposta FreeAPet [J], coerente com as criaturas low-poly tipo brinquedo:
- **"Caixa de brinquedos / cartas de coleção de criaturas."** Painéis como cartões de cartão grosso com cantos arredondados e uma borda escura espessa. Etiquetas como autocolantes. A rareza é o "foil" do cartão.
- **Não usar:** navy e ciano neon, glassmorphism, ou todos os painéis com o mesmo retângulo arredondado (BANNED do PieLord).
- **Pelo menos 2 formas de painel:**
  - cartão de criatura, retrato e com recorte do retrato;
  - placa de madeira ou de brinquedo para menus.
- Ícones de **um só estilo**, desenhados para o jogo. Nunca misturar packs (`de-ai-ui`).

## 2. Layout e posições (convenções dos hits; RbxUiStudio `juegos/README.md`)

| Zona | Uso no FreeAPet |
|---|---|
| Topo-centro | "Onde estou / quanto falta": bioma atual, distância do último lançamento, timer de evento |
| Topo (abaixo dos 58 px da barra da Roblox) | Nada interativo nos primeiros 58 px |
| **Coluna esquerda (a "home edge" dos menus)** | Índice, Criaturas, Loja, Base. Uma só borda para menus; nunca botões espalhados |
| Centro-baixo | Medidor de lançamento e botão de ação (é o hotbar do FreeAPet) |
| Direita-baixo | Ação principal no telemóvel, ao lado do botão de saltar (70 px, a 25 px da direita e 20 px do fundo) e não no canto (JoCoding `roblox-ui-mobile` §3) |
| Canto esquerdo-baixo | Zona do thumbstick (40% esquerdos e 2/3 inferiores do safe frame). **Só leituras passivas**; nenhum botão que gaste ou confirme |
| No mundo (BillboardGui) | $/s por cima de cada criatura na base, nome e raridade, preços nas montras (padrão Steal a Brainrot e Grow a Garden) |

- **HUD sem caixas:** a moeda é ícone + número grande com contorno, sem painel por trás (Pet Sim 99, Grow a Garden).
- **Fechar:** vermelho, canto superior direito, sempre igual.
- **Títulos de janela grandes,** com um ícone que sai da borda.
- **Cor = destino:** Loja amarelo, Índice azul, Base verde, Eventos roxo (exemplo). A cor mantém-se em botões, janelas e sinalética.
- **Badge vermelho de contagem** em menus com novidades (criatura nova no índice, missão pronta). Remover quando visto.

## 3. Raridade (legível antes do texto)

Escada convencional (RbxUiStudio, convenção 7): Common cinzento → Uncommon verde → Rare azul → Epic roxo → Legendary dourado → Mythic rosa/vermelho → especiais.

FreeAPet, com 6 tiers visuais (ver PROGRESSION_AND_ECONOMY.md):

| Tier | Cor base | Tratamento |
|---|---|---|
| Common | cinzento quente | Sem efeito |
| Uncommon | verde | Sem efeito |
| Rare | azul | Brilho leve no cartão |
| Epic | roxo | Contorno animado |
| Legendary | dourado | Partículas, som próprio, mensagem para o servidor |
| Mythic | gradiente rosa-vermelho | Partículas, câmara, anúncio ao servidor |
| Secret / Forbidden (evento) | preto com "foil" iridescente | Revelação lenta e única |

A mesma cor aparece no cartão, no BillboardGui do mundo, no índice, no feed de chat e na partícula da captura.

## 4. Tipografia (JoCoding `roblox-ui-typography`)

- **No máximo 2 fontes:** display (títulos, botões, números) e body.
- Não se podem carregar fontes próprias; só as built-in ou da Creator Store.
- FredokaOne e Poppins estão em muitos jogos e leem-se como "default" [C]. Para o FreeAPet, testar **Londrina Solid** (Creator Store 113086061264643) ou **DenkOne** como display, com **Nunito** no body (dígitos de largura igual, contadores sem tremer).
  - Escolher a partir de uma captura de amostra no tamanho do telemóvel, não de uma descrição.
- Tamanhos (desenho a 1080p): body 14 ou mais, botões e rótulos-chave 20 ou mais, nunca abaixo de `MinTextSize` 9.
- Texto sobre o mundo leva `UIStroke`. Contraste de 4,5:1 (texto pequeno) e 3:1 (texto grande).
- **Nunca fazer tween** de `TextSize` ou de `UIStroke.Thickness`. Animar um `UIScale` pai.
- Menos de cerca de 300 strokes visíveis em dispositivos fracos.
- **Um único formatador de números** (K, M, B; truncar, nunca arredondar para o sufixo seguinte), usado também nos números do mundo.
- Preferir `AutomaticSize` + `TextWrapped` a `TextScaled`. O `TextScaled` ignora a definição de tamanho de texto do jogador.
- 30–40% de largura de reserva para traduções.

## 5. Responsivo e toque (checklist do RbxUiStudio)

- Scale para layout, Offset para detalhe. `AnchorPoint` 0, 0,5 ou 1, de acordo com o lado a que o elemento está preso.
- `UIAspectRatioConstraint` em botões, slots e ícones. `UISizeConstraint` em janelas grandes (até cerca de 70% do lado curto).
- `ScreenInsets = CoreUISafeInsets` em UI interativa.
- **Alvos de toque de 44×44 px ou mais** no tamanho do telemóvel, com 8 px ou mais de espaço entre eles.
  - Com autoscale a partir de 1280×720: texto de 17 px ou mais e alvos de 82 px ou mais.
  - Num telemóvel de 844×390, tudo é multiplicado por 0,54.
- Espaçamento numa grelha de 8 px. Listas com `UIListLayout` / `UIGridLayout` + `UIPadding`; nunca 20 slots colocados à mão.
- Gradientes com `BackgroundColor3 = #FFFFFF` (porque multiplicam a cor).
- Testar sempre em 3 tamanhos: telemóvel 844×390, tablet e desktop 1920×1080.

## 6. Ecrãs do FreeAPet: regras específicas

| Ecrã | Regra |
|---|---|
| **HUD em jogo** | Mostra: Cash + $/s, botão de lançar/medidor e o próximo objetivo ("Próxima zona: Deserto, faltam 40 m"). **Mais nada permanente.** A coluna esquerda tem no máximo 4 botões |
| **Captura** | Cartão de revelação em menos de 1 s depois de aterrar. Raridade, nome, silhueta → modelo 3D a rodar, $/s e "NOVA!" se é nova no índice. Um toque para continuar; dispensa-se sozinho em 3 s se o jogador lançar outra vez |
| **Índice** | Grelha por bioma; silhueta "??" para as que faltam; "23/60" por bioma; recompensa por bioma completo (padrão Fisch/PS99) |
| **Cartão de criatura** | Retrato 3D, raridade, traço numa linha ("Corre mais rápido à noite"), $/s, tamanho, mutação, data e local de captura (pedido antigo do dono). Ação principal: "Pôr na base" ou "Evoluir" |
| **Loja** | Ver MONETIZATION_STANDARDS.md. Itens com moeda do jogo separados dos itens em Robux. O preço lido em runtime (`GetProductInfoAsync`), nunca fixo no código |
| **Notificações** | No mundo e curtas: "+1 Mossling (Rare)!" com a cor da raridade, durante 2–3 s. Só os Legendary ou superiores vão para todo o servidor |
| **Settings** | Música, SFX, sombras ou qualidade baixa, tamanho de texto, "reduzir efeitos" (acessibilidade) |
| **Loading** | Só se o `ReplicatedFirst` for leve. Fecha logo que o jogo carrega. Sem espera forçada; sem "LOADING ASSETS…" (BANNED) |
| **Batalha (se ficar como modo opcional)** | Máximo de 4 botões de ação grandes à direita; barras de vida com número; nada sobre o thumbstick |

## 7. Movimento

- Os botões têm feedback de hover/press (scale 1 → 0,94 → 1, cerca de 0,08 s).
- As janelas entram com uma escala de 0,9 → 1 e um bounce curto (0,18 s). Saem mais depressa (0,12 s).
- As recompensas grandes param 0,3–0,5 s antes da revelação (antecipação). As pequenas são imediatas.
- Respeitar o "reduzir efeitos": sem shake nem flashes.

## 8. Critérios de aceitação de qualquer ecrã novo
1. Captura nos 3 tamanhos, guardada em `research/freeapet-quality/screens/` (futuro).
2. Todos os pontos da checklist do RbxUiStudio (§5) verificados.
3. A linha "Isto parece ___" escrita.
4. Revisão contra ANTI_AI_SLOP_CHECKLIST.md.
5. O dono aprova a primeira versão antes de se construírem outras por cima (regra do PieLord).
