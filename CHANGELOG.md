# ElixirBoard

## 1.0.4 (in progress)

- **One row per hand.** With a weapon in your off hand (dual wield), a new "Off Hand" row tracks its stone or poison, and the weapon row becomes "Main Hand". Each hand gets its own ✓.
- **Click applies straight to that hand.** Stones and poisons go on the row's weapon without picking it with the cursor.
- **Rogues:** poisons and stones on both hands; Instant Poison first on the main hand and Deadly Poison first on the off hand (the faster off hand applies Deadly more often). Off-hand stones follow the off-hand weapon (sharpening for blades, weight for maces).

## 1.0.3

- **Code audit with Ketho's WoW API extension (LuaLS).** Only the modern API is used (C_Item, C_Spell, C_UnitAuras, C_Container, C_AddOns, C_SpellBook): old fallbacks that WoW Forever doesn't have were removed. No stray globals.
- **Lighter on events.** Aura and equipment changes are listened to for the player only, so raid members' buffs no longer wake the addon.
- **AI disclosure.** ElixirBoard was developed with AI assistance (Claude by Anthropic); every change is reviewed and tested in game by the author.
