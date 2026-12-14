# ElixirBoard

## 1.0.8

- **Mana regen row for all casters.** Shadow priests, mages, warlocks, elemental shamans and balance druids now see a Mana Regen row with Greater Mageblood first. It's on by default; turn it off in Options > Rows if you don't use it.
- **Agility row for tanks (optional).** Warriors, Protection paladins and bear druids can turn on an Agility row in Options > Rows, with Elixir of the Mongoose first (armor, dodge and crit), then Greater Agility and Cunning. It's off by default, so tanks who don't use it never see it as missing.

## 1.0.7

- **Elixir of Holy Power is Holy, not Fire.** In WoW Forever item 21546 gives +40 Holy damage (it was Greater Firepower in Classic). It no longer shows for fire mages or destruction warlocks; Protection paladins get it in a "Holy Power" row.
- **Protection paladins:** a Spell Power row with Greater Arcane Elixir (Holy damage threat), Wizard Oil next to Shadow and Frost Oil, Flask of Supreme Power after Titans, and Lobster Stew / Baked Salmon after the stamina food (stamina stays first; right-click pin the spell power one if you prefer it). Rumsey Rum Black Label, Gift of Arthas and Dragonbreath Chili are in their own rows, off by default: turn them on in Options > Rows.

## 1.0.6

- **Horizontal layout.** Options > General > Layout: Horizontal turns the panel on its side: one column per row, with the status mark next to the anchored edge and the items from best to worst going away from it. It collapses to one icon per column with the up/down arrow, just like the vertical panel does sideways. Collapse: Auto (default) hangs the panel from its top edge in the top half of the screen, with the button and the timers at the bottom, and the other way round in the bottom half; Top or Bottom fix the button's side. Vertical is still the default.

## 1.0.5

- **Extras start off.** Alcohol and Gift of Arthas (Enemy Damage Taken) join Zanza, Dragonbreath Chili, Blasted Lands, Explosives and Max Health as rows you turn on in Options > Rows. Situational boss consumables stay off too. (Zanza drinks come from Zul'Gurub, which isn't in WoW Forever yet.)
- **Spec selector on the panel.** The panel header shows your spec with its classic talent-tree icon and name (Discipline, Holy, Shadow...). It is preselected from your talents; click it to pick any spec of your class (feral druids also get Bear). A spec picked by hand stays until you pick another. Collapsed, only the icon shows. Options > Role is now Options > Spec, with the same choices; a role picked by hand in earlier versions carries over. Options > General > Show spec selector hides it.
- **Shopping list follows your pins:** if you right-click-pin an item in a row (say Elixir of the Mongoose for crit), that's the one that goes on the list.
- **No mana items for classes without mana.** Warriors, rogues and feral druids (cat or bear) no longer see mana potions or Demonic/Dark Runes, in the panel or in the shopping list.
- **Auctionator shopping list.** With the auction house open and Auctionator loaded, a small coin button shows next to the collapse button: it creates the "ElixirBoard" shopping list with the recommended item of each row (whether you carry it or not; nothing that isn't sold at the auction house; all your role's potions and runes, not just the first) and searches it. Also `/eb shop` (`/eb compra`) anytime. Outside the auction house the panel doesn't change.
- The first time the coin button shows, a help bubble points at it and explains it in one line (only once).
- **Brilliant Wizard Oil can't be crafted in WoW Forever yet:** it stays in the Weapon row, but last, never as the recommended item and never in the shopping list. Wizard Oil comes first for casters.
- **The school elixir row is named after your spec's elixir:** Shadow Power, Firepower, Frost Power or Nature Power (it used to say "School Power").
- **Auctionator:** a single "ElixirBoard" list (no extra temporary list); the chat line names the items in it.
- **The panel collapses towards its anchor.** Options > General > Collapse: Auto (default) puts the collapse button on the outer side, depending on which half of the screen the panel is in, and the inner edge stays put when you collapse it; Left or Right fix the button's side. The panel no longer jumps when it sits against the edge of the screen.
