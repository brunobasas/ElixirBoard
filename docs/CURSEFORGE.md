# Página de CurseForge: textos para copiar

## Datos del proyecto

- **Name:** ElixirBoard
- **Summary** (inglés, máx. 256 caracteres):
  `Raid buff checklist for WoW Forever: elixirs, flasks, food, oils, poisons and potions for your role and talents. See what's active, what you carry and what won't stack, and use it with one click.`
- **Main category:** Buffs & Debuffs
- **Additional categories:** Bags & Inventory, Combat
- **Game flavor / version:** Forever · 1.60.1
- **License:** la misma que Crafter's Journal (por defecto All Rights Reserved)
- **Source:** https://github.com/brunobasas/ElixirBoard
- **Logo:** cuadrado 400×400, sin letras ni logos de Blizzard (p. ej. una poción en el estilo del logo de Crafter's Journal)
- **Donaciones:** igual que en Crafter's Journal (Settings → Donation, o el enlace al final). Nunca dentro del addon.

## Descripción (pegar en "Description", formato Markdown)

```markdown
![ElixirBoard](https://raw.githubusercontent.com/brunobasas/ElixirBoard/main/docs/images/01_hero.png)

### Never pull a boss without your buffs again.

ElixirBoard is a small raid buff checklist for **WoW Forever**. It shows the elixirs, flasks, food, oils, poisons and potions that **fit your role and talents**, which ones are **active**, which ones you **carry**, and which ones **won't stack** with what you already have. Click an icon to use it.

![From missing to ready](https://raw.githubusercontent.com/brunobasas/ElixirBoard/main/docs/images/04_before_after.png)

---

## ✨ What it does

![Every buff at a glance](https://raw.githubusercontent.com/brunobasas/ElixirBoard/main/docs/images/02_full_panel.png)

**🧪 One row per stacking group.** Elixirs are grouped the way the game stacks them, so you never drink two that overwrite each other. The tooltip warns you when an item would replace a buff you already have.

**🎯 Only what's useful to you.** Your spec is detected from your talents and preselected in the panel; pick another one there whenever you want. Items are filtered by class, weapon and damage school: a Shadow priest gets Shadow Power, never Frost Power. Each row is sorted best to worst for you.

![Built for your role](https://raw.githubusercontent.com/brunobasas/ElixirBoard/main/docs/images/05_roles.png)

**🖱️ One click to buff.** Left-click drinks, eats or uses the item, just like from your bags. Oils and stones open the weapon cursor.

**✅ Class buffs count.** Tanks with Power Word: Fortitude on them get a ✓ and the spell icon in the Max Health row.

---

## 📋 Rows

Built for **high-end raiding**: only raid-level consumables, and only the rows your spec actually uses (based on the per-spec raid lists for WoW Forever).

- **Elixirs:** Strength, Agility + 2% Crit (rogue, hunter), 2% Crit, Attack Power, Spell Power, Shadow / Fire / Frost / Nature Power (your spec's school), Healing Power, Mana Regen (healers and casters), Armor, Health Regen, Enemy Damage Taken (Gift of Arthas, tanks)
- **Flasks · Food · Weapon oils and stones · Rogue poisons**
- **Potions** (one row: they share a cooldown) · **Healthstones** (healthstones, runes, mana gems, Thistle Tea)
- Alcohol (Rumsey Rum, Kreeg's Stout)
- Optional: Max Health (tanks), explosives, Blasted Lands buffs, Dragonbreath Chili, situational potions (protections, Free Action...)

An item never shows in two rows: if one elixir covers two stats, it sits in the row that matters for your role.

## 📏 Compact mode

![Compact mode](https://raw.githubusercontent.com/brunobasas/ElixirBoard/main/docs/images/03_compact_mode.png)

One icon per row, small enough to sit next to your raid frames. **Right-click** an icon to pin the one you want to see there.

## 🛡️ Raid panel

![Raid buffs panel](https://raw.githubusercontent.com/brunobasas/ElixirBoard/main/docs/images/06_raid_panel.png)

Check the whole raid before the pull. Raid leaders and assistants get the **crown button** on the panel automatically (anyone else can turn it on in Options > Raid), or type **/eb raid**.

- A ✓ or ✗ for each player, based on the essentials of their spec, with a ready count at the top.
- Flask, elixirs, weapon (both hands for dual wielders), food, potions and healthstone in columns. The leader picks which columns and potions are required.
- **Protection potions:** Fire in Onyxia and Molten Core, Nature in AQ40, in their own column (or pick a school in Options > Raid).
- Players running ElixirBoard share their exact spec, weapon enchants and what they carry.
- Opens on ready check, and one button announces who is missing in chat.

## ⚙️ Options

- Buff countdown next to each row (yellow under 5 min, red under 1 min).
- Hide what you don't carry: never, only in raids, or always.
- Hide in combat, lock, scale, background opacity, and which rows you want.

## 🚀 Start

Click the **potion on the minimap** (or type **/eb**). Right-click it, or type **/eb options**, for the options.

**English & Español.**

---

## 💬 Feedback

Missing a consumable, or something shows for the wrong spec? Tell me on **[Discord](https://discord.gg/jVAK7DvtMu)** or in the comments. `/eb scan` lists the consumables in your bags that ElixirBoard doesn't know yet.

I'm a solo developer building and maintaining ElixirBoard in my free time. If it saved you a wipe, you can **[☕ buy me a coffee](https://buymeacoffee.com/brunobasas)**. It's always free, and it always will be.

---

*ElixirBoard was developed with AI assistance (Claude by Anthropic); every change is reviewed and tested in game by the author.*
```

## Capturas sugeridas (1920×1080, mismo estilo que Crafter's Journal)

1. Panel grande en una banda o delante de la entrada de una raid, con buffs activos (bordes verdes).
2. Modo pequeño junto a los marcos de grupo.
3. Opciones (pestaña Especialización o Filas).
4. Tooltip de un objeto con "Click: use it." y el aviso de que choca.
