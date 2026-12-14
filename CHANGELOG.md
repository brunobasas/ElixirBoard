# ElixirBoard

## 1.0.5

- **Extras start off.** Alcohol and Gift of Arthas (Enemy Damage Taken) join Zanza, Dragonbreath Chili, Blasted Lands, Explosives and Max Health as rows you turn on in Options > Rows. Situational boss consumables stay off too.
- **Spec selector on the panel.** The panel header shows your spec with its classic talent-tree icon and name (Discipline, Holy, Shadow...). It is preselected from your talents; click it to pick any spec of your class (feral druids also get Bear). A spec picked by hand stays until you pick another. Collapsed, only the icon shows. Options > Role is now Options > Spec, with the same choices; a role picked by hand in earlier versions carries over. Options > General > Show spec selector hides it.
- **Shopping list follows your pins:** if you right-click-pin an item in a row (say Elixir of the Mongoose for crit), that's the one that goes on the list.
- **No mana items for classes without mana.** Warriors, rogues and feral druids (cat or bear) no longer see mana potions or Demonic/Dark Runes, in the panel or in the shopping list.
- **Zanza row hidden by default.** Zanza drinks come from Zul'Gurub, which isn't in WoW Forever yet; turn the row on in Options > Rows when it is.
- **Auctionator shopping list.** With the auction house open and Auctionator loaded, a small coin button shows next to the collapse button: it creates the "ElixirBoard" shopping list with the recommended item of each row (whether you carry it or not; nothing that isn't sold at the auction house; all your role's potions and runes, not just the first) and searches it. Also `/eb shop` (`/eb compra`) anytime. Outside the auction house the panel doesn't change.
- The first time the coin button shows, a help bubble points at it and explains it in one line (only once).
- **Brilliant Wizard Oil can't be crafted in WoW Forever yet:** it stays in the Weapon row, but last, never as the recommended item and never in the shopping list. Wizard Oil comes first for casters.
- **The school elixir row is named after your spec's elixir:** Shadow Power, Firepower, Frost Power or Nature Power (it used to say "School Power").
- **Auctionator:** a single "ElixirBoard" list (no extra temporary list); the chat line names the items in it.
- **The panel collapses towards its anchor.** Options > General > Collapse: Auto (default) puts the collapse button on the outer side, depending on which half of the screen the panel is in, and the inner edge stays put when you collapse it; Left or Right fix the button's side. The panel no longer jumps when it sits against the edge of the screen.

## 1.0.4

- **One row per hand.** With a weapon in your off hand (dual wield), a new "Off Hand" row tracks its stone or poison, and the weapon row becomes "Main Hand". Each hand gets its own ✓.
- **Click applies straight to that hand.** Stones and poisons go on the row's weapon without picking it with the cursor.
- **Rogues:** poisons and stones on both hands; Instant Poison first on the main hand and Deadly Poison first on the off hand (the faster off hand applies Deadly more often). Off-hand stones follow the off-hand weapon (sharpening for blades, weight for maces).
