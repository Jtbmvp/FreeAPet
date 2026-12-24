# Codes in the Store (2026-12-23)

![Codes card](codes.jpg)

The last card of the Store takes a code and gives its reward. A yellow "Codes" button in the header scrolls to it.

| Studio | File |
|---|---|
| ServerScriptService.Server.Services.CodeService | CodeService.luau |
| ServerScriptService.Server.Services.GlobalCodes (codes made in the Admin panel) | GlobalCodes.luau |
| ServerScriptService.Server.Services.CodeList (names, rewards, dates) | CodeList.example.luau, without the real names: this repository is public |

`core.patch` = the edits to Main, Remotes (`RedeemCode`), DesignHud, ShopPanel, InventoryPanel, AdminService and AdminPanel (labels are Studio paths).

- **Turning a code on:** Admin panel > Codes. (`live = true` in CodeList does it too; while false, the code works only in Studio.)
- **Rewards:** Cash (exact amount, not doubled by potions), Basic Pet Capsules, Lucky Wheel spins, player XP, timed 2x potions.
- **Rules, all on the server:** once per account (`data.codes[NAME]`, saved together with the reward), an optional end
  date, half a second between tries, and a one-minute pause after 8 wrong codes in a row. Capitals and spaces do not matter.
- **Phones:** while typing, the card moves to the top of the list, away from the keyboard.

Also here, by the owner's request: the **Pet Capsule card left the Store**. The server's slot and price stay, because
the battle's own purchase uses them.

## Admin panel > Codes

Admins make a code (name, Cash, capsules, spins, player XP, 2x potions, days until it ends), and turn on, change or
delete any code. AdminService checks the admin on every call; GlobalCodes checks every value and its limit.

- One list for all servers: data store `GlobalCodes`, key `all`. A change is announced through MessagingService, and every
  server reads the list again each 5 minutes in case a message is lost. At most 100 codes.
- **Studio has its own list** (`GlobalCodes_Studio`). Codes for players must be made in the published game.
- Changing a code from CodeList stores a copy, which wins; deleting the copy brings the original back.
- A player who used a name cannot use it again, even if the code is deleted and made again.

## Card put back (2026-12-23, evening)

The Store's "less plastic" restyle dropped the card from ShopPanel by accident; the "Codes" button, the admin page and the
server were still there. `restore-card.patch` puts it back in the new style (apply it to the restyled ShopPanel).
By the owner's request the present now hops, squashes and shakes, with a warm light shining out of it. With reduced motion it stands still.
Checked in a Studio playtest with a disposable save: wrong code refused, right code paid once, used code refused. Not checked on a phone.

## Codes that give a pet, and any capsule (2026-12-24)

Admin panel > Codes: **Capsule type** and **Pet** open a list with pictures; **Pet level** is 1 to 30 (empty = 1). One pet per code.

- Saved as `capsuleType` (save key; left out = Basic), `pet` (species id) and `petLevel`. GlobalCodes checks all three.
- Capsules of biomes the game does not have yet (Celestial Kingdom, Underworld) cannot be chosen.
- No room for the pet: the Store says so and the code stays unused, nothing is given.
- `pets-and-capsules.patch` = the edits to AdminPanel and ShopPanel.
- Checked with the real CodeService and GlobalCodes on in-memory saves (120 checks). Not checked in a playtest.
