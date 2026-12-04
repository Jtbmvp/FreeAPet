# Música por ilha (MIDAS, 2026-11-30)

`IslandMusic.client.luau` → `StarterPlayer.StarterPlayerScripts.IslandMusic` (LocalScript).

A área vem dos atributos que o servidor põe no jogador: `Zone` (Map.Zones), `InInterior` (InteriorDoorsServer) e `InBattle`. A troca de faixa faz crossfade de 1,5 s (TweenService). A música toca no grupo `SoundService.Music` (Shared.Sfx), por isso o toggle "Music" das Settings já a corta (não fica gravado). Nos diálogos com NPC (`InDialog`) o volume desce para 60%.

| Área | Faixa (biblioteca licenciada da Roblox) |
|---|---|
| Lobby/Base | Optimistic Side (APM) 1839821481 |
| Forest | Awakening Forest 122359618860415 |
| Desert | Mystic Sunset in the Arabian Desert 138183693923881 |
| Ice | Charming Music Box (APM) 1838892274 |
| Forgotten Kingdom | Whispers of Avalon 122110178752633 |
| Castelo (interior) | Castle Library 114382294617189 |
| Cabana / iglu / pirâmide | faixa da ilha a 55% e abafada (EQ) |
| Batalhas (selvagens e 1v1) | Kickback 108206225232861 |

Não havia outra música de fundo ativa: o `Sfx` está com ENABLED=false e o Soundscape não arranca. O KingdomAmbience e o IceAmbience são só sons de ambiente.
