# Lobby boards: like + join the group (2026-12-24)

`BuildGroupSign.luau` builds two equal `Workspace.GroupSign` models (run it in Studio Edit; it replaces older ones).

The title is the existing Member tag: `PlayerTagService` reads the group rank when a player enters, so it shows from the next visit
after joining. A game can't check likes, so the board only asks for one and ties the title to the group.
