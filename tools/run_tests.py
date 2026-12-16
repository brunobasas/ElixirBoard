"""Pruebas de ElixirBoard fuera del juego. Uso: python tools/run_tests.py  (necesita: pip install lupa)"""
import pathlib, sys, time
from lupa import lua51

ROOT = pathlib.Path(__file__).resolve().parent.parent


def main():
    start = time.time()
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    lua.execute("GetLocale = function() return 'esES' end")
    # Cliente de Forever: API moderna (C_Item, C_Spell, C_UnitAuras), sin UnitBuff ni GetItemCount.
    lua.execute("""
        FAKE_BAGS, FAKE_BUFFS = {}, {}
        C_Item = {
            GetItemCount = function(id) return FAKE_BAGS[id] or 0 end,
            GetItemNameByID = function(id) return 'Item' .. id end,
            GetItemSpell = function(id) return 'buff' .. id, 900000 + id end,
            GetItemIconByID = function(id) return 134000 end,
        }
        C_Spell = { GetSpellName = function(id) return 'spell' .. id end }
        C_UnitAuras = { GetBuffDataByIndex = function(unit, i) return FAKE_BUFFS[i] end }
        UnitClass = function() return 'Mage', 'MAGE' end
    """)
    eb = lua.table()
    for name in ("Locale.lua", "Data.lua", "Core.lua", "Raid.lua", "WhatsNew.lua", "Dev.lua"):
        chunk = lua.eval("function(src, name) return assert(loadstring(src, '@' .. name)) end")(
            (ROOT / name).read_text(encoding="utf-8"), name)
        chunk("ElixirBoard", eb)
    # Options.lua, UI.lua y RaidUI.lua necesitan el juego: solo se comprueba que compilan.
    syntax_fail = []
    for name in ("Options.lua", "UI.lua", "RaidUI.lua", "RequirementsUI.lua"):
        ok, err = lua.eval("function(src, n) local f, e = loadstring(src, '@' .. n); return f ~= nil, e end")(
            (ROOT / name).read_text(encoding="utf-8"), name)
        if not ok:
            syntax_fail.append(f"{name} no compila: {err}")

    tests = lua.eval("function(src) return assert(loadstring(src, '@tests.lua')) end")(
        (ROOT / "tools" / "tests.lua").read_text(encoding="utf-8"))
    res = tests(eb)
    failures = list(res.failures.values()) + syntax_fail
    passed, failed = res["pass"] + (0 if syntax_fail else 1), res["fail"] + len(syntax_fail)
    for f in failures:
        print("FALLA", f)
    print(f"{passed} pasan, {failed} fallan ({time.time() - start:.2f} s)")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
