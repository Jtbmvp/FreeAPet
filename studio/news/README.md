# News window

The HUD's News button opens it. Every update is a banner on the left; the chosen one shows on the right:
big banner, "Update Log:", text, second picture and "Limited Presents". Both sides scroll on their own.

| File | Place |
|---|---|
| `Updates.luau` | `ReplicatedStorage.Shared.Config.Updates` (the content) |
| `NewsPanel.luau` | `StarterPlayerScripts.Client.DesignUI.Screens.NewsPanel` |
| `DesignHud` | `H.News` opens `news` through UIManager (blur, HUD hidden, Esc / B close) |

To add an update, copy an entry to the top of `Updates.luau`.

**All the text is sample text.** Entries with `demo = true` show in Studio only. In a real server the button keeps
saying "No news right now." until at least one entry has no `demo`.
Pictures: the five map photos Travel uses, and icons from `HudImages`. Nothing new was uploaded.
