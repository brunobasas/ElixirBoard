# ElixirBoard

## 1.2.4

- **New optional row: Mage scrolls.** For mages, the Comprehension scrolls you use on a staff: the imbue of your school (Greater Flame for Fire, Greater Frost for Frost), Imbue Precision (+1% crit) and Imbue Accuracy (+0.5% hit). Off by default: turn it on in My panel. It only shows with a staff in your hand. Cat Familiar (+12 Intellect) can be added to the Intellect row in My panel.
- **New option: Clean look.** Options > General: no border around the panel, and the big/small arrow only shows while the mouse is over it. With the background opacity at 0%, only the marks and the icons are left. Off by default.
- **My panel: adding Intellect or Spirit now works for every spec.** Rows of your role that your class doesn't usually use (for example Elixir of Greater Intellect for a warlock) didn't appear after adding an item; now they do.
- **My panel: Elixir of the Mongoose is offered in the 2% Critical row** (where it counts as the cheap way to get the crit), instead of under Agility.

## 1.2.3

- **New: My panel, your own panel per spec.** Options > Rows > Customize my panel (or `/eb mypanel`) opens My panel: your class and specs, each row with its items, like the raid requirements window. Click an item to hide it from your panel and from the Auctionator list; the mark on the left turns a whole row on or off. Items the addon knows but your spec doesn't use show greyed at the end of each row, and rows of other roles under "Other rows": click one to add it (only what you can actually use: no other class's items, wrong weapon type or mana items without mana). Every spec keeps its own setup, your old Options > Rows choices are the starting point, and an item still never shows in two rows. It only changes your panel, never the raid leader's check. A "What's new" window introduces it.
- **New option: Show only in raids.** Options > General: the panel only shows while you're in a raid group or inside a raid; elsewhere it stays out of the way, and you can still open it with the minimap button or `/eb`. Off by default.
- **Fixes from your CurseForge comments:**
  - School power elixirs now stack in their row: a Destruction warlock who adds Elixir of Fire Power next to Shadow Power needs both for the ✓, and drinking one no longer shows the other as active.
  - A warlock's Firestone (and the shaman weapon imbues) on the weapon now shows as such, with its own icon, instead of as Wizard Oil.
  - Elixir of Fortitude and Lesser Cleric's Elixir can be added in My panel (they never show on their own: the panel stays on raid-level consumables).
  - In My panel any class can add the other Blasted Lands buffs (Strength, Agility, Stamina), Phalanx, Superior Defense, Troll's Blood and the rest of what the addon knows. Only what is really locked to a class, like poisons, stays out.
  - Mageblood Elixir is marked as not available yet (its recipe comes from Zul'Gurub): it goes last in its row and never in the shopping list.
- Compact mode: with "Hide what you don't carry" on, a row with nothing left in your bags now shows its recommended item greyed out instead of an empty black slot.
- **Options window: visible scrollbar.** Pages that don't fit now show a thin scrollbar on the right (you can drag it) and an arrow at the bottom while there's more below, so it's clear you can scroll down to see every option.
- **Options > General reordered:** when it shows first (only in raids, hide in combat), then how it looks (layout, collapse, spec selector, lock, size, opacity), then what it shows (countdown, hide what you don't carry), then the rest.
- Raid panel: a player with everything now shows "Has everything" in their name tooltip (it wrongly said "Everyone has their buffs.").
- Raid panel: players with ElixirBoard on another realm are now recognised. `/eb debug` also shows the addon messages sent and who they came from, who you hold a status for and which group channel is used; if building your own status fails, it now says so instead of silently sending nothing.
- Raid panel, sharing between players: your status is now also sent when you join a group and when you log in or zone in while in one, not only on ready check or when someone opens the panel. Replies to the leader's refresh are no longer skipped if you had just sent it, a message the game holds back is retried once, the addon channel is registered again before sending if needed, and groups from the instance finder use the instance channel. Everyone in the raid needs 1.2.3 or later for this to help; versions before 1.1.0 don't share anything.

## 1.2.2

- **Raid panel: the player tooltip says what's missing.** Hovering a name now lists only the columns that fail and what each one needs (for example "Elixirs: Elixir of the Mongoose", or "Food: ... (In bags)"), instead of the potions they carry. Players with everything show "Has everything". The bag contents are still in each column's tooltip.

## 1.2.1

- **Holy damage row for Retribution paladins.** A new optional row with Elixir of Holy Power and the spell power foods (Lobster Stew, Baked Salmon). It's off by default, because the Retribution raid list we follow doesn't include them; turn it on in Options > Rows. Thanks for the suggestion!

## 1.2.0

- **Raid requirements per spec.** A new window, opened with the gear in the raid panel header (or `/eb requisitos`), lets the raid leader decide what each class and spec must bring to pass the check. Pick the class and spec at the top; each row shows its items like the addon panel. The mark on the left switches the row between Required, Info and No, and clicking an item decides whether it counts (green outline) or not. A player wearing an item you don't accept shows "Not accepted". It only changes the raid check on your computer; nothing is sent to the raid.
- **Protection potion from the raid panel.** The potion school the raid panel asks for is now picked in the raid panel header, right before each boss. Options > Raid only keeps the panel settings and a button to open the requirements.
- **Background opacity works on every window.** The panel, the raid panel and the requirements window now have a plain black background: 100% is solid black and 80% is the default. If you had moved the slider before, your value is kept.
- **Cleaner 2% Critical row.** Each elixir only shows for the stat it helps: rogues and hunters no longer see Elixir of the Grizzly (Strength) or the Whale (tanks), and casters only see the Owl and the Sages.
- **Closer to the RankedBoost raid lists.** Elemental shamans only see Elixir of Nature Power in their school row, every warlock spec only Elixir of Shadow Power, and feral cat druids no longer get Mighty Rage Potion among their potions.
- **Removed option:** "Protection for the current raid" in Options > Rows. The protection potion is now picked by hand in the raid panel header; boss potions on your own panel still follow "Situational consumables".
- **Raid requirements start from each spec's defaults.** The old "Required: column" choices and the potions switched off in Options > Raid are reset, so every class and spec starts with what its own panel shows.
- A "What's new" window introduces the raid requirements (`/eb novedades` to open it again).

## 1.1.2

- **Fairer raid panel for melee.** The Attack Power row (Juju Might, Winterfall Firewater, Distilled Firewater) still shows on melee players' own panel, but on the raid panel it's only informative, like the casters' Mageblood. Melee now need one elixir (Grizzly or Mongoose) to be ready, matching the raid consumable lists for WoW Forever.

## 1.1.1

- **Small protection potions count too.** For each school the raid leader can ask for the Greater potion only or for any (Fire, Frost, Nature and Shadow have a small one), in Options > Raid. With "any", the small one or the Greater passes. With "Greater", a player who only carries the small one is still marked as missing, but the tooltip says "Only the small one" so you can tell them apart from someone with nothing.
- **Raid panel tooltips:** "Also carries" only lists items of that column (a Dark Rune no longer shows under Protection).
- **Raid panel: no automatic protection potion.** The Protection column no longer picks a school by itself in Onyxia, Molten Core or AQ40. It's None by default, and the raid leader chooses the school in Options > Raid before each boss.
- **Protection paladins on the raid panel:** Greater Arcane Elixir and Elixir of Holy Power still show on their own panel, but on the raid panel they're only informative, like the casters' Mageblood: a Prot paladin without them is no longer marked as missing.

## 1.1.0

- **New: raid panel.** A crown button on the panel (or `/eb raid`) lists the whole raid, up to 40 players in two columns: a ✓ or ✗ next to each name for the essentials of their spec, a ready count at the top, and grouped columns (Flask, Elixirs, Weapon, Food, Potions, Protection, Stone, Extras) where each cell shows the worst state. Hover a cell for the detail of each row; hold Shift for the item tooltip. Rows are tinted with the class colour (Options > Raid), and dead or offline players go to the bottom.
  - Raid leaders and assistants get the crown automatically; anyone can turn it on in Options > Raid > "Raid panel for everyone". It opens on ready check (can be turned off) and one button announces in raid chat who is missing what.
  - Players running ElixirBoard share their exact spec, weapon enchants (both hands for dual wielders) and the potions and stones they carry. For everyone else the spec is guessed from class, buffs and assigned role (click their spec icon to fix it), and weapons and bags show "-".
  - The leader chooses which columns are required and which potions and stones count (Options > Raid). Healthstones are informative by default, and optional rows (like the casters' Mana Regen) never count as missing.
- **Protection potions for the raid.** In Onyxia and Molten Core the raid panel adds a Fire Protection column, and Nature in AQ40; pick another school or none in Options > Raid. Your own panel shows that raid's protection potion in the Potions row while you are inside (Options > Rows to turn it off).
- **Background opacity.** Options > General has a slider for the background of the panel and the raid panel (100% is the old look).
- **What's new window.** Big updates show a small window with the news once per account. Tick "Don't show what's new again" to stop it (back on in Options > General), or open it any time with `/eb whatsnew`.
- **The panel keeps its place.** A collapsed (compact) panel no longer moves every time you log in.
- **Mana regen row for all casters.** Shadow priests, mages, warlocks, elemental shamans and balance druids now see a Mana Regen row with Greater Mageblood first. It's on by default; turn it off in Options > Rows if you don't use it.
- **Agility row for tanks (optional).** Warriors, Protection paladins and bear druids can turn on an Agility row in Options > Rows, with Elixir of the Mongoose first (armor, dodge and crit), then Greater Agility and Cunning. It's off by default, so tanks who don't use it never see it as missing.
- **Hunters: optional mana rows.** Hunters can turn on a Mana Regen row (Greater Mageblood first) and a Weapon row with Brilliant Mana Oil in Options > Rows. Both are off by default and never count as missing on the raid panel. Major Mana Potion was already in the Potions row.
