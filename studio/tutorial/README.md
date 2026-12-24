# Tutorial opcional (MIDAS, 2026-11-30)

## Ficheiros → Studio
- `TutorialServer.server.luau` → `ServerScriptService.TutorialServer` (Script).
- `TutorialClient.client.luau` → `StarterPlayer.StarterPlayerScripts.TutorialClient` (LocalScript).
- `ReplicatedStorage.Tutorial.Remotes.{State, Request}` (RemoteEvent) e `ReplicatedStorage.Tutorial.Replay` (BindableEvent). O servidor cria os remotes se faltarem.
- Replay: botão TUTORIAL no cabeçalho das Settings (`DesignUI/Screens/SettingsPanel.luau` → `Changed("tutorial")` → `Controllers/DesignHud.luau` dispara `Tutorial.Replay`).

## Fluxo
1. Na primeira entrada, depois do starter e quando o ecrã está livre (sem popup do jogo, Daily, batalha, menu ou Travel), aparece o popup "Welcome!" com START TUTORIAL / SKIP. O SKIP marca o tutorial como feito.
2. Cinco passos (~1-2 min), cada um com cartão, anel pulsante + seta de blocos no botão do HUD e/ou seta 3D aos blocos (dourada, contorno escuro, a saltar) + rasto de chevrons no chão, e avanço automático:
   1. Travel to the Forest: anel no Travel e depois no cartão Forest; avança com `Zone` ≠ Base.
   2. Catch a wild pet: beam, seta e Highlight no selvagem mais próximo; avança com o resultado `captured` do remote `Battle`.
   3. Back to your base: anel no Travel e no cartão Lobby (até `Zone` = Base), depois seta 3D + rasto de chevrons até `Map.Bases.Base_<PlotIndex>`; avança com `InOwnBase`.
   4. Pets earn Cash: anel no CashBlock; avança quando `Cash` sobe.
   5. Daily Reward: anel no botão MIDAS_Daily; avança quando o painel abre.
3. "You're ready!": o servidor paga $2500 uma única vez.

O cartão esconde-se em batalha e com o painel de Travel ou o Daily aberto. O "SKIP TUTORIAL" está sempre visível.

## Servidor
- Perfil: `data.tutorial = { done, rewarded }` (PlayerDataService, `SaveNow`).
- `complete` só paga se houve `start` nesta sessão há pelo menos 20 s, se `rewarded` é false e se não há outra operação no perfil.
- Studio: `ServerStorage.TutorialStudioTest:Invoke(player, "reset")` repõe a flag.
