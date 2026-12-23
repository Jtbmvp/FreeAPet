# Codes in the Store (2026-12-23)

![Codes card](codes.jpg)

The last card of the Store takes a code and gives its reward. A yellow "Codes" button in the header scrolls to it.

| Studio | File |
|---|---|
| ServerScriptService.Server.Services.CodeService | CodeService.luau |
| ServerScriptService.Server.Services.CodeList (names, rewards, dates) | CodeList.example.luau, without the real names: this repository is public |

`core.patch` = the edits to Main, Remotes (`RedeemCode`), DesignHud, ShopPanel and InventoryPanel (labels are Studio paths).

- **Turning a code on:** `live = true` in CodeList. While it is false, the code works only in Studio.
- **Rewards:** Cash (exact amount, not doubled by potions), Basic Pet Capsules, Lucky Wheel spins, timed 2x potions.
- **Rules, all on the server:** once per account (`data.codes[NAME]`, saved together with the reward), an optional end
  date, half a second between tries, and a one-minute pause after 8 wrong codes in a row. Capitals and spaces do not matter.
- **Phones:** while typing, the card moves to the top of the list, away from the keyboard.

Also here, by the owner's request: the **Pet Capsule card left the Store**. The server's slot and price stay, because
the battle's own purchase uses them.
