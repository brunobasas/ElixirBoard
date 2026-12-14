# ElixirBoard

## 1.0.3

- **Code audit with Ketho's WoW API extension (LuaLS).** Only the modern API is used (C_Item, C_Spell, C_UnitAuras, C_Container, C_AddOns, C_SpellBook): old fallbacks that WoW Forever doesn't have were removed. No stray globals.
- **Lighter on events.** Aura and equipment changes are listened to for the player only, so raid members' buffs no longer wake the addon.
- **AI disclosure.** ElixirBoard was developed with AI assistance (Claude by Anthropic); every change is reviewed and tested in game by the author.
