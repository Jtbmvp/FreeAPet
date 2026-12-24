# Playtest, 2026-12-24

Full pass in Studio with a disposable profile. The scripts here are the live versions of files whose copies under `src/` are older than the place.

Fixed:
- Tutorial: the arrow follows the new Travel window (place, then TRAVEL); says to hold E / X / the button; calendar instead of gift.
- "Interact" box: after a conversation an unseen box stayed on screen and took clicks (`ProximityPromptRenderer`).
- 1v1 intro card: reads the current `OwnerBillboard` (`PvpIntroCard`).
- Cash amounts with commas (`Format.Commas`).
- `GlobalCodes`: warns once and waits longer between tries while the store cannot be read.
- `DesignHud`: a problem in the News window no longer stops the rest of the HUD.

Not covered: real phones, a gamepad, two real players, saving (Studio API access was off), Robux purchases, a full Krampus fight.
