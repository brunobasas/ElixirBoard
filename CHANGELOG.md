# ElixirBoard

## 1.0.2

- **Each class and spec follows its RankedBoost raid list.** The items on that list come first in their row, and a stat row with nothing from the list is hidden (no Agility for warriors, no Strength for rogues, no Intellect, Spirit or Mana Regen rows for casters, and so on). Feral cat uses Elixir of the Grizzly and Swiftstrike Steak; each caster's school elixir (Nature, Shadow, Fire, Frost) comes first.
- **Max Health row hidden by default.** Turn it on in Options > Rows if you want it.
- **Checked against the RankedBoost consumables guide.** Hunters now see Flask of the Titans, tanks get Elixir of Brute Force (Strength row), and rogues and feral druids get Elixir of Ferocity (Crit row: it replaces Mongoose or Grizzly). Magic Resistance Potion added to the situational potions for tanks.
- **Physical Damage row removed.** It only had low-level items (Elixir of Minor Force, Bogling Root); rows without a raid-level consumable are not shown.
- **Raid-level only.** Lower ranks removed: Arcane/Lesser/Minor Arcane Elixir, Elixir of Intellect and Lesser Intellect, Fortitude/Lesser/Minor Fortitude, Lesser/Minor Mageblood, Lesser Wizard Oil, Solid Sharpening and Weight Stones, Great Rage Potion, Greater Healthstone and the low Troll's Blood ranks.
- **Druids can pick Tank** in Options > Role (feral tanks).
- **Rogues, hunters and druids: one "Agility + 2% Crit" row.** Elixir of the Mongoose fills both, so they now share a row. Warriors and paladins keep them separate. Elixir of the Owl and of the Sages only show for casters and healers.
- **Gift of Arthas** for tanks, in its own row (Enemy Damage Taken).
- **First item of each row follows RankedBoost's per-spec raid lists.** Strength melee (Arms/Fury, Retribution, Enhancement, Feral Cat): Elixir of the Grizzly, Distilled Firewater, Smoked Desert Dumplings and Elemental Sharpening Stone first; Mighty Rage Potion now also for paladins and shamans. Tanks: Elixir of Brute Force and Savory Turtle Stew first. Casters: Demonic Rune first among runes. Healers: Major Mender's Potion and Dark Rune first.
- **No item in two rows.** Items that fill two stacking slots (Elixir of the Mongoose: Agility and Crit) show only in the first row; the other row still gets its ✓ when the buff is on.

## 1.0.1

- **Role no longer changes when you die.** If the game doesn't give talent points, the role now comes from the talents you know (Mind Flay, Shadowform, Mortal Strike...) and the last tree detected. Before, a Shadow priest who died (and lost Shadowform) was shown the Healer rows.
- **Compact mode: no green glow.** The ✓ already says the buff is active; the glow stays in the full panel, where it shows which item of the row is the active one.

## 1.0.0

First public release.

- **One panel for every raid buff.** Elixirs (by stacking group), flasks, food, alcohol, weapon oils and sharpening/weight stones, rogue poisons, school-power elixirs, a shared-cooldown Potion row, a Healthstone row (healthstones, runes, mana gems, Thistle Tea) and optional Explosives, Blasted Lands and Dragonbreath Chili rows.
- **Only what fits your role.** Tank, melee, ranged, caster or healer, detected from your talents (changeable in the options). Items are filtered by class, weapon type and damage school (a Shadow priest gets Shadow Power, never Frost Power) and sorted best to worst for you.
- **See it at a glance.** Green border: buff active. The tooltip tells you if it would replace a buff you already have. Grey: you don't carry it. Item counts include charges (2 oils × 5 = 10). Arcane Intellect, Divine Spirit and Fortitude count as covered.
- **One click to use.** Left-click drinks, eats or applies the item (oils and stones open the weapon cursor). Right-click pins the item shown in compact mode.
- **Buff countdown** and **hide in combat** (both on by default), compact one-column mode, hide what you don't carry (never / in raid / always).
- **Minimap button:** left-click shows or hides the panel, right-click opens the options. Also `/eb` and `/eb options`.
- English and Spanish.
