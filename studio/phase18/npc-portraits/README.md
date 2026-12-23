# NPC portraits (2026-12-23)

Twelve PNGs in `assets/npc-portraits/`, 512 x 512, transparent: Fisherman, Thirsty Man, Ice Fisherman, Old Man, GnomBert, Zahir, Mori, Sebastian, Bram, Old Mummy, Mr. Frost, Sir Gareth.

Made from the models in the place, unchanged: same camera angle (26 degrees to the side), light and scale. Mr. Frost is shown 1.2 times smaller, because his tall hat would not fit otherwise. Each was photographed on black and on white; the difference gives the exact transparency.

## In the game
| Place | What it shows |
|---|---|
| Dialogue (`ReplicatedStorage.CinematicDialogue`, all twelve NPCs) | Portrait on a small dark plate left of the line; the line is then left-aligned |
| Quests panel (`DailyRewardClient`, the four quest NPCs) | Portrait in the coloured square, in place of the paw |
| `ReplicatedStorage.NpcPortraits` | The image id of each NPC, in one list |

**The ids are still empty: the PNGs are not uploaded to Roblox yet.** Studio refuses files from folders the owner has not shared with it. Until then the game looks as before. To finish: upload the twelve files as images for the group and put the ids in `NpcPortraits.Images`.

Checked in Studio with a stand-in picture: dialogue and Quests panel at 1334 x 764, dialogue with the reward card on a simulated Galaxy A06. Not yet seen in the game with the real portraits.

## Change in DailyRewardClient
This script belongs to someone else and is newer than the repository; only these lines were added (live before `5ec627d3`, after `ccb135ad`):
- `local Portraits = require(ReplicatedStorage:WaitForChild("NpcPortraits")) :: any` above `QUEST_UI`
- the badge picture uses `Portraits.of(npc.name)` at 94 px with rounded corners, else the old icon at 80 px
