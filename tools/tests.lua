-- Pruebas de la lógica (rol, buffs, choques). Las lanza tools/run_tests.py.
local EB = ...
local results = { pass = 0, fail = 0, failures = {} }

local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then results.pass = results.pass + 1
    else results.fail = results.fail + 1; results.failures[#results.failures + 1] = name .. ": " .. tostring(err) end
end
local function eq(a, b, msg) if a ~= b then error((msg or "") .. " esperaba " .. tostring(b) .. ", llegó " .. tostring(a), 2) end end

local I = EB.ITEM

-- Estado falso: bolsas, buffs activos (por ID de objeto) y nombres.
local function State(bags, activeItems, extSpells)
    local auras = { byId = {}, byName = {} }
    for id in pairs(activeItems or {}) do
        local spellId = 900000 + id
        local a = { name = "buff" .. id, spellId = spellId, expires = 0 }
        auras.byId[spellId] = a; auras.byName[a.name] = a
    end
    for spellId, name in pairs(extSpells or {}) do
        local a = { name = name, spellId = spellId, expires = 0 }
        auras.byId[spellId] = a; auras.byName[name] = a
    end
    return {
        count = function(id) return (bags or {})[id] or 0 end,
        itemSpell = function(id) return "buff" .. id, 900000 + id end,
        spellName = function(id) return nil end,
        itemName = function(id) return "Item" .. id end,
        auras = auras,
        now = 0,
    }
end

local function Row(rows, key) for _, r in ipairs(rows) do if r.key == key then return r end end end
local function Cell(row, item) for _, c in ipairs(row.cells) do if c.item == item then return c end end end

test("cada grupo tiene objetos y los de dos grupos lo saben", function()
    for _, g in ipairs(EB.GROUPS) do assert(#g.items > 0, g.key) end
    eq(#I.PHALANX.groups, 2, "Phalanx"); eq(#I.MONGOOSE.groups, 2, "Mongoose")
    eq(#I.GRIZZLY.groups, 2, "Grizzly"); eq(#I.WICKED_REGEN.groups, 2, "Wicked")
    eq(#I.GREATER_ARCANE.groups, 1, "Greater Arcane")
end)

test("cada rol ve grupos que existen y cada fila tiene texto", function()
    local keys = {}
    for _, g in ipairs(EB.GROUPS) do keys[g.key] = true; assert(EB.L["G_" .. g.key] ~= "G_" .. g.key, g.key) end
    for role, set in pairs(EB.ROLE_GROUPS) do
        for k in pairs(set) do assert(keys[k], role .. " " .. k) end
        assert(EB.L["ROLE_" .. role] ~= "ROLE_" .. role, role)
    end
end)

test("sin nada: todas las filas faltan y los iconos van a 0", function()
    local rows = EB.BuildBoard(State())
    eq(#rows, #EB.GROUPS)
    for _, r in ipairs(rows) do eq(r.status, "missing", r.key) end
end)

test("tener un objeto deja la fila lista y suma las variantes", function()
    local rows = EB.BuildBoard(State({ [3826] = 2, [20004] = 3 }))
    local r = Row(rows, "HEALTHREGEN")
    eq(r.status, "ready"); eq(Cell(r, I.TROLLS_BLOOD).count, 5)
end)

test("Phalanx activo ocupa Salud y Armadura y choca con los demás", function()
    local rows = EB.BuildBoard(State({ [250335] = 1 }, { [250329] = true }))
    eq(Row(rows, "MAXHEALTH").status, "active"); eq(Row(rows, "ARMOR").status, "active")
    assert(Cell(Row(rows, "MAXHEALTH"), I.PHALANX).active, "Phalanx activo")
    local fort = Cell(Row(rows, "MAXHEALTH"), I.GREATER_FORT)
    eq(#fort.clashes, 1); eq(fort.clashes[1], "Item250329")
    eq(#Cell(Row(rows, "ARMOR"), I.GREATER_DEFENSE).clashes, 1)
end)

test("Greater Fortitude activo: Phalanx choca aunque Armadura esté libre", function()
    local rows = EB.BuildBoard(State({ [250329] = 1 }, { [250335] = true }))
    -- Phalanx sale solo en su primera fila (Vida máxima), y ahí avisa del choque
    eq(#Cell(Row(rows, "MAXHEALTH"), I.PHALANX).clashes, 1)
    assert(not Cell(Row(rows, "ARMOR"), I.PHALANX), "no se repite en Armadura")
    -- Con Vida máxima oculta, sale en Armadura
    local armor = Row(EB.BuildBoard(State({ [250329] = 1 }, { [250335] = true }), { ARMOR = true }), "ARMOR")
    eq(#Cell(armor, I.PHALANX).clashes, 1)
    eq(armor.status, "missing", "el único de armadura que tienes chocaría")
end)

test("Mongoose activo llena Agilidad y Crítico; Grizzly choca", function()
    local rows = EB.BuildBoard(State({}, { [13452] = true }))
    eq(Row(rows, "AGILITY").status, "active"); eq(Row(rows, "CRIT").status, "active")
    eq(Row(rows, "STRENGTH").status, "missing")
    eq(#Cell(Row(rows, "STRENGTH"), I.GRIZZLY).clashes, 1)
    eq(#Cell(Row(rows, "STRENGTH"), I.JUJU_POWER).clashes, 0)
end)

test("Intelecto Arcano ocupa la fila de Intelecto", function()
    local st = State({ [9179] = 4 }, nil, { [10157] = "Arcane Intellect" })
    st.spellName = function(id) if id == 10157 then return "Arcane Intellect" end end
    local r = Row(EB.BuildBoard(st), "INTELLECT")
    eq(r.status, "active"); eq(r.active, "Arcane Intellect")
    eq(Cell(r, I.GREATER_INTELLECT).clashes[1], "Arcane Intellect")
end)

test("el buff se reconoce por nombre si no hay spellId", function()
    local st = State({}, {})
    st.auras.byName["buff250336"] = { name = "buff250336" }
    local rows = EB.BuildBoard(st)
    eq(Row(rows, "MANAREGEN").status, "active"); eq(Row(rows, "HEALTHREGEN").status, "active")
    eq(#Cell(Row(rows, "HEALTHREGEN"), I.TROLLS_BLOOD).clashes, 1)
end)

test("solo salen las filas visibles", function()
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.HEALER)
    for _, r in ipairs(rows) do assert(EB.ROLE_GROUPS.HEALER[r.key], r.key) end
    assert(Row(rows, "HEALING")); assert(not Row(rows, "STRENGTH"))
end)

test("Forever: rol con C_SpecializationInfo (sin GetTalentTabInfo)", function()
    local oldC = C_SpecializationInfo
    local data = { {"Discipline", 5, "PriestDiscipline"}, {"Holy", 0, "PriestHoly"}, {"Shadow", 31, "PriestShadow"} }
    C_SpecializationInfo = { GetSpecializationInfo = function(i)
        local d = data[i]; return 200 + i, d[1], "", 0, "DAMAGER", 4, d[2], d[3]
    end }
    local ok, err = pcall(function()
        eq(EB.TabPoints(3), 31)
        eq(EB.DetectRole("PRIEST"), "CASTER")
        -- puntos a 0 en la API: se suman los rangos de los talentos
        data[3][2] = 0
        C_SpecializationInfo.GetTalentInfo = function(q)
            if q.talentIndex > 3 then return nil end
            return { rank = q.specializationIndex == 2 and 5 or 0 }
        end
        eq(EB.TabPoints(2), 15)
        eq(EB.DetectRole("PRIEST"), "HEALER")
    end)
    C_SpecializationInfo = oldC
    if not ok then error(err, 0) end
end)

test("/eb test (Dev.lua): otro rol y clase", function()
    local t, ok = EB.ParseTest("tank guerrero"); assert(ok)
    eq(t.role, "TANK"); eq(t.class, "WARRIOR")
    local t2, ok2 = EB.ParseTest("melee rogue"); assert(ok2); eq(t2.class, "ROGUE")
    assert(not select(2, EB.ParseTest("nada")))
    local spec = EB.TestSpec(t2, "PRIEST"); spec.offHand = true
    assert(Cell(Row(EB.BuildBoard(State(), nil, spec), "POISON"), I.INSTANT_POISON), "el pícaro de prueba ve venenos")
    local sh = EB.TestSpec({ role = "CASTER" }, "PRIEST")
    assert(sh.schools.SHADOW or next(sh.schools), "caster sacerdote: escuela de sombras")
end)

test("sin puntos: el árbol sale de los talentos con hechizo y se recuerda", function()
    local old = EB.KnowsSpell
    ElixirBoardCharDB = ElixirBoardCharDB or {}
    ElixirBoardCharDB.lastTree = nil
    EB.KnowsSpell = function(id) return id == 15407 or id == 15286 end   -- Mind Flay, VE
    local ok, err = pcall(function()
        eq(EB.DetectRole("PRIEST"), "CASTER")
        eq(ElixirBoardCharDB.lastTree, 3)
        EB.KnowsSpell = function() return false end   -- p. ej. sin datos: usa el último
        eq(EB.DetectRole("PRIEST"), "CASTER")
    end)
    EB.KnowsSpell = old
    ElixirBoardCharDB.lastTree = nil
    if not ok then error(err, 0) end
end)

test("/eb demo (Dev.lua): finge bolsas y buffs del mejor de cada fila", function()
    EB.fake = true
    local ok, err = pcall(function()
        local st = EB.DefaultState()
        assert(st.count(13454) > 0, "cuenta falsa")
        local rows = EB.BuildBoard(st, nil, EB.Spec("PRIEST", 3))
        eq(Row(rows, "POTION").status, "active")
        local any = false
        for _, r in ipairs(rows) do if r.aura then any = true end end
        assert(any, "algún buff falso activo")
    end)
    EB.fake = nil
    if not ok then error(err, 0) end
end)

test("ningún objeto sale en dos filas", function()
    for _, cls in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
        for tab = 1, 3 do
            local spec = EB.Spec(cls, tab); spec.showBoss = true; spec.engineer = true
            local seen = {}
            for _, r in ipairs(EB.BuildBoard(State(), nil, spec)) do
                for _, c in ipairs(r.group.weapon and {} or r.cells) do   -- (cada mano es un hueco aparte)
                    assert(not seen[c.item], cls .. tab .. ": " .. tostring(c.item.id) .. " en " .. tostring(seen[c.item]) .. " y " .. r.key)
                    seen[c.item] = r.key
                end
            end
        end
    end
end)

test("Mongoose puesto: sale en una sola fila con ✓", function()
    local rows = EB.BuildBoard(State({}, { [I.MONGOOSE.id] = true }), nil, EB.Spec("ROGUE", 1))
    local agi = Row(rows, "AGILITY")
    eq(agi.status, "active"); assert(Cell(agi, I.MONGOOSE).active); assert(not Row(rows, "CRIT"))
    -- lanzador: sin fila de Agilidad (no está en su lista); Crítico con ✓
    rows = EB.BuildBoard(State({}, { [I.MONGOOSE.id] = true }), nil, EB.Spec("MAGE", 1))
    assert(not Row(rows, "AGILITY")); eq(Row(rows, "CRIT").status, "active")
end)

test("caster: en Crítico solo los de lanzador (Owl, Sages) y no hay fila de Agilidad", function()
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.CASTER, EB.Spec("MAGE", 1))
    assert(not Row(rows, "AGILITY"), "sin Agilidad")
    local crit = Row(rows, "CRIT")
    assert(Cell(crit, I.OWL) and Cell(crit, I.SAGES))
    assert(not Cell(crit, I.MONGOOSE) and not Cell(crit, I.GRIZZLY) and not Cell(crit, I.WHALE))
end)

test("pícaro y cazador: Agilidad + 2% crítico sin Grizzly (Fuerza) ni Whale (tanque)", function()
    for _, s in ipairs({ { "ROGUE", 2, "MELEE" }, { "HUNTER", 2, "RANGED" } }) do
        local row = Row(EB.BuildBoard(State(), EB.ROLE_GROUPS[s[3]], EB.Spec(s[1], s[2])), "AGILITY")
        assert(Cell(row, I.MONGOOSE) and Cell(row, I.GREATER_AGILITY), s[1])
        assert(not Cell(row, I.GRIZZLY) and not Cell(row, I.WHALE), s[1])
    end
end)

test("RankedBoost: Titans para cazador, Brute Force para tanque, Ferocity para pícaro", function()
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.RANGED, EB.Spec("HUNTER", 2)), "FLASK"), I.FLASK_TITANS))
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.TANK, EB.Spec("WARRIOR", 3)), "STRENGTH"), I.BRUTE_FORCE))
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, EB.Spec("ROGUE", 1)), "AGILITY"), I.FEROCITY))
    assert(not Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, EB.Spec("WARRIOR", 1)), "CRIT"))
end)

test("healer: fila de Sanación con Greater Cleric", function()
    for _, cls in ipairs({ "PRIEST", "PALADIN", "DRUID", "SHAMAN" }) do
        local spec = EB.TestSpec({ role = "HEALER" }, cls)
        local r = Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.HEALER, spec), "HEALING")
        assert(r and Cell(r, I.GREATER_CLERIC), cls)
    end
end)

test("/eb demo: healer ve algún objeto en gris", function()
    EB.fake = true
    local oldT = EB.test
    EB.test = { role = "HEALER", class = "PRIEST" }
    local ok, err = pcall(function()
        local st = EB.DefaultState()
        local grey, lit = 0, 0
        for _, r in ipairs(EB.BuildBoard(st, EB.VisibleGroups(), EB.TestSpec(EB.test, "PRIEST"))) do
            for i, c in ipairs(r.cells) do
                if c.count > 0 then lit = lit + 1 else grey = grey + 1 end
                if i == 1 then assert(c.count > 0, r.key .. ": el primero lo llevas") end
            end
        end
        assert(grey >= 3, "grises: " .. grey .. " de " .. (grey + lit))
    end)
    EB.fake, EB.test = nil, oldT
    if not ok then error(err, 0) end
end)

test("/eb demo: con el Mongoose puesto no finge otro de crítico", function()
    EB.fake = true
    local oldT = EB.test
    EB.test = { role = "RANGED", class = "HUNTER" }
    local ok, err = pcall(function()
        local spec = EB.TestSpec(EB.test, "HUNTER")
        local rows = EB.BuildBoard(EB.DefaultState(), EB.VisibleGroups(), spec)
        assert(Cell(Row(rows, "AGILITY"), I.MONGOOSE).active, "Mongoose activo")
        local n = 0
        for _, c in ipairs(Row(rows, "AGILITY").cells) do if c.active then n = n + 1 end end
        eq(n, 1, "un solo buff activo en Agilidad + Crítico")
    end)
    EB.fake, EB.test = nil, oldT
    if not ok then error(err, 0) end
end)

test("pícaro, cazador y druida: Agilidad y Crítico en una sola fila", function()
    for _, c in ipairs({ { "ROGUE", 1, "MELEE" }, { "HUNTER", 2, "RANGED" } }) do
        local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS[c[3]], EB.Spec(c[1], c[2]))
        local r = Row(rows, "AGILITY")
        eq(r.label, "AGICRIT", c[1]); assert(not Row(rows, "CRIT"), c[1] .. ": sin fila Crítico")
        assert(Cell(r, I.MONGOOSE)); assert(not Cell(r, I.OWL), "Owl es de caster")
    end
    -- con el Mongoose puesto, la fila combinada tiene ✓
    eq(Row(EB.BuildBoard(State({}, { [I.MONGOOSE.id] = true }), EB.ROLE_GROUPS.MELEE, EB.Spec("ROGUE", 1)), "AGILITY").status, "active")
    -- guerrero y druida feral (RankedBoost: Grizzly): ni Agilidad ni Crítico, Grizzly en Fuerza
    for _, c in ipairs({ "WARRIOR", "DRUID" }) do
        local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, EB.Spec(c, c == "DRUID" and 2 or 1))
        assert(not Row(rows, "AGILITY") and not Row(rows, "CRIT"), c)
        eq(Row(rows, "STRENGTH").cells[1].item, I.GRIZZLY, c)
    end
end)

test("RankedBoost por especialización: lo primero de cada fila", function()
    local function first(cls, tab, role, key)
        local r = Row(EB.BuildBoard(State(), EB.ROLE_GROUPS[role], EB.Spec(cls, tab)), key)
        return r and r.cells[1] and r.cells[1].item
    end
    -- melee de fuerza (guerrero, retri, mejora)
    for _, c in ipairs({ { "WARRIOR", 1 }, { "PALADIN", 3 }, { "SHAMAN", 2 } }) do
        eq(first(c[1], c[2], "MELEE", "FLASK"), I.FLASK_TITANS, c[1])
        eq(first(c[1], c[2], "MELEE", "STRENGTH"), I.GRIZZLY, c[1])
        eq(first(c[1], c[2], "MELEE", "ATTACKPOWER"), I.DISTILLED_FW, c[1])
        eq(first(c[1], c[2], "MELEE", "FOOD"), I.DUMPLINGS, c[1])
        eq(first(c[1], c[2], "MELEE", "WEAPON"), I.ELEMENTAL_STONE, c[1])
        eq(first(c[1], c[2], "MELEE", "POTION"), I.MAJOR_FRENZY, c[1])
        assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, EB.Spec(c[1], c[2])), "POTION"), I.MIGHTY_RAGE), c[1])
    end
    -- pícaro
    eq(first("ROGUE", 1, "MELEE", "AGILITY"), I.MONGOOSE)
    eq(first("ROGUE", 1, "MELEE", "FOOD"), I.SWIFTSTRIKE_STEAK)
    eq(first("ROGUE", 1, "MELEE", "WEAPON"), I.INSTANT_POISON)
    -- cazador
    eq(first("HUNTER", 2, "RANGED", "FLASK"), I.FLASK_TITANS)
    eq(first("HUNTER", 2, "RANGED", "AGILITY"), I.MONGOOSE)
    eq(first("HUNTER", 2, "RANGED", "MANAREGEN"), I.GREATER_MAGEBLOOD)
    eq(first("HUNTER", 2, "RANGED", "WEAPON"), I.BRILLIANT_MANA)
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.RANGED, EB.Spec("HUNTER", 2)), "POTION"), I.MAJOR_MANA))
    -- tanque
    eq(first("WARRIOR", 3, "TANK", "STRENGTH"), I.BRUTE_FORCE)
    local tankVis = {}
    for k in pairs(EB.ROLE_GROUPS.TANK) do tankVis[k] = true end
    tankVis.MAXHEALTH = nil   -- (oculta por defecto)
    eq(Row(EB.BuildBoard(State(), tankVis, EB.Spec("WARRIOR", 3)), "ARMOR").cells[1].item, I.PHALANX)
    eq(first("WARRIOR", 3, "TANK", "HEALTHREGEN"), I.TROLLS_BLOOD)
    eq(first("WARRIOR", 3, "TANK", "FOOD"), I.TURTLE_STEW)
    eq(first("WARRIOR", 3, "TANK", "POTION"), I.STONESHIELD)
    -- todos los tanques: fila de Agilidad con Mongoose primero (y Mongoose en una sola fila)
    for _, c in ipairs({ { "WARRIOR", 3 }, { "PALADIN", 2 }, { "DRUID", "2:TANK" } }) do
        local spec = c[1] == "DRUID" and EB.SpecFromChoice("DRUID", "2:TANK") or EB.Spec(c[1], c[2])
        local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.TANK, spec)
        local n, agi = 0, nil
        for _, row in ipairs(rows) do
            for _, cell in ipairs(row.cells) do if cell.item == I.MONGOOSE then n = n + 1 agi = row end end
        end
        eq(n, 1, c[1]); eq(agi.cells[1].item, I.MONGOOSE, c[1])
    end
    -- paladín protección: además Greater Arcane y comida de poder con hechizos (detrás de la de aguante)
    eq(first("PALADIN", 2, "TANK", "SPELLPOWER"), I.GREATER_ARCANE)
    eq(first("PALADIN", 2, "TANK", "FOOD"), I.TURTLE_STEW)
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.TANK, EB.Spec("PALADIN", 2)), "FOOD"), I.LOBSTER_STEW))
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.TANK, EB.Spec("PALADIN", 2)), "WEAPON"), I.WIZARD_OIL))
    eq(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.TANK, EB.Spec("WARRIOR", 3)), "SPELLPOWER"), nil)
    -- lanzadores: fila de maná con Greater Mageblood primero; en el panel de banda, informativa
    for _, c in ipairs({ { "PRIEST", 3 }, { "MAGE", 2 }, { "WARLOCK", 3 }, { "SHAMAN", 1 }, { "DRUID", 1 } }) do
        eq(first(c[1], c[2], "CASTER", "MANAREGEN"), I.GREATER_MAGEBLOOD, c[1])
    end
    local mr; for _, g in ipairs(EB.GROUPS) do if g.key == "MANAREGEN" then mr = g end end
    assert(EB.IsRaidOptional(mr, "CASTER")); assert(not EB.IsRaidOptional(mr, "HEALER"))
    -- pala protección: Greater Arcane y Holy Power salen en su panel, pero en el de banda solo informan
    for _, r in ipairs(EB.Summarize(EB.DefaultState(), EB.Spec("PALADIN", 2), false)) do
        if r.key == "SPELLPOWER" or r.key == "SCHOOLPOWER" then assert(r.raidOptional, r.key) end
        if r.key == "ARMOR" then assert(not r.raidOptional) end
    end
    for _, r in ipairs(EB.Summarize(EB.DefaultState(), EB.Spec("MAGE", 3), false)) do
        if r.key == "SPELLPOWER" or r.key == "SCHOOLPOWER" then assert(not r.raidOptional, "mago: obligatorio") end
    end
    local hp = Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.TANK, EB.Spec("PALADIN", 2)), "SCHOOLPOWER")
    eq(hp.cells[1].item, I.HOLY_POWER); eq(hp.label, "HOLYPOWER")
    eq(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.TANK, EB.Spec("WARRIOR", 3)), "SCHOOLPOWER"), nil)
    eq(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.HEALER, EB.Spec("PALADIN", 1)), "SCHOOLPOWER"), nil)   -- (sanar no es daño)
    -- caster
    eq(first("MAGE", 1, "CASTER", "FLASK"), I.FLASK_SUPREME)
    eq(first("MAGE", 1, "CASTER", "CRIT"), I.OWL)
    eq(first("MAGE", 1, "CASTER", "FOOD"), I.LOBSTER_STEW)
    eq(first("MAGE", 1, "CASTER", "WEAPON"), I.WIZARD_OIL)   -- (Brilliant Wizard Oil aún no existe en Forever)
    eq(first("MAGE", 1, "CASTER", "POTION"), I.MAJOR_SPELLBLAST)
    eq(first("MAGE", 1, "CASTER", "STONES"), I.DEMONIC_RUNE)
    -- healer
    eq(first("PRIEST", 2, "HEALER", "FLASK"), I.FLASK_WISDOM)
    eq(first("PRIEST", 2, "HEALER", "MANAREGEN"), I.GREATER_MAGEBLOOD)
    eq(first("PRIEST", 2, "HEALER", "FOOD"), I.SAGES_TEA)
    eq(first("PRIEST", 2, "HEALER", "WEAPON"), I.BRILLIANT_MANA)
    eq(first("PRIEST", 2, "HEALER", "STONES"), I.DARK_RUNE)
end)

test("rol por talentos", function()
    local function pts(a, b, c) local t = { a, b, c }; return function(i) return t[i] end end
    eq(EB.DetectRole("WARRIOR", pts(5, 11, 31)), "TANK")
    eq(EB.DetectRole("WARRIOR", pts(31, 20, 0)), "MELEE")
    eq(EB.DetectRole("PRIEST", pts(10, 0, 41)), "CASTER")
    eq(EB.DetectRole("PALADIN", pts(31, 0, 20)), "HEALER")
    eq(EB.DetectRole("DRUID", pts(0, 31, 20)), "MELEE")
    eq(EB.DetectRole("SHAMAN", pts(0, 0, 0)), "CASTER", "sin puntos: primer árbol")
    eq(EB.DetectRole("HUNTER", pts(0, 0, 0)), "RANGED")
end)

test("rol por el fondo del árbol aunque el cliente los ordene distinto", function()
    local function pts(a, b, c) local t = { a, b, c }; return function(i) return t[i] end end
    local bg = function(i) return ({ "PriestShadow", "PriestHoly", "PriestDiscipline" })[i] end
    eq(EB.DetectRole("PRIEST", pts(31, 5, 0), bg), "CASTER")
    eq(EB.TreeOf("SHAMAN", 1, function() return "ShamanEnhancedCombat" end), 2)
end)

test("puntos por C_SpecializationInfo (orden de árboles por el fondo)", function()
    local old = C_SpecializationInfo
    local data = { { 0, "PriestDiscipline" }, { 5, "PriestHoly" }, { 41, "PriestShadow" } }
    C_SpecializationInfo = { GetSpecializationInfo = function(t)
        return 200 + t, "T", "d", "i", "DAMAGER", 4, data[t][1], data[t][2]
    end }
    local ok, err = pcall(function()
        eq(EB.TabPoints(3), 41)
        eq(EB.DetectRole("PRIEST"), "CASTER")
    end)
    C_SpecializationInfo = old
    if not ok then error(err, 0) end
end)

test("lista de la compra: el recomendado de cada fila (lo lleves o no), sin piedras de salud ni repetidos", function()
    local spec = EB.Spec("ROGUE", 1); spec.offHand = true
    local names = EB.ShoppingNames(State({ [I.MONGOOSE.id] = 2 }), nil, spec)
    local set = {}
    for _, n in ipairs(names) do assert(not set[n], "repetido " .. n); set[n] = true end
    assert(set["Item" .. I.MONGOOSE.id], "Mongoose aunque lo lleves")
    assert(set["Item" .. I.THISTLE_TEA.id], "fila de piedras: el primero que se vende")
    assert(set["Item" .. I.FLASK_TITANS.id], "Titans en la lista")
    assert(set["Item" .. I.INSTANT_POISON.id] and set["Item" .. I.DEADLY_POISON.id], "un veneno por mano")
    assert(not set["Item" .. I.MAJOR_HEALTHSTONE.id], "las piedras de salud no se venden")
end)

test("lista de la compra: pociones y runas, todas las de tu rol", function()
    local set = {}
    for _, n in ipairs(EB.ShoppingNames(State(), EB.ROLE_GROUPS.CASTER, EB.Spec("MAGE", 1))) do set[n] = true end
    for _, it in ipairs({ I.MAJOR_SPELLBLAST, I.MAJOR_MANA, I.MAJOR_HEALING, I.DEMONIC_RUNE }) do
        assert(set["Item" .. it.id], "falta " .. it.id)
    end
    assert(not set["Item" .. I.MANA_RUBY.id] and not set["Item" .. I.GREATER_FIRE_PROT.id])
end)

test("sin maná: guerrero, pícaro y druida oso/gato no ven pociones de maná ni runas", function()
    for _, c in ipairs({ { "WARRIOR", 1, "MELEE" }, { "ROGUE", 1, "MELEE" }, { "DRUID", 2, "MELEE" }, { "DRUID", 2, "TANK" } }) do
        local spec = EB.Spec(c[1], c[2]); spec.role = c[3]
        local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS[c[3]], spec)
        assert(not Cell(Row(rows, "POTION"), I.MAJOR_MANA), c[1] .. c[3])
        local st = Row(rows, "STONES")
        assert(not (st and (Cell(st, I.DEMONIC_RUNE) or Cell(st, I.DARK_RUNE))), c[1] .. c[3] .. " runas")
    end
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.RANGED, EB.Spec("HUNTER", 2)), "POTION"), I.MAJOR_MANA), "cazador sí")
    assert(Cell(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, EB.Spec("PALADIN", 3)), "POTION"), I.MAJOR_MANA), "retri sí")
end)

test("lo que aún no existe (Brilliant Wizard Oil): al final de su fila y fuera de la compra", function()
    local spec = EB.Spec("MAGE", 1)
    local w = Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.CASTER, spec), "WEAPON")
    eq(w.cells[#w.cells].item, I.BRILLIANT_WIZARD)
    for _, n in ipairs(EB.ShoppingNames(State(), EB.ROLE_GROUPS.CASTER, spec)) do
        assert(n ~= "Item" .. I.BRILLIANT_WIZARD.id)
    end
end)

test("lista de la compra: el fijado manda en su fila", function()
    local old = ElixirBoardCharDB
    ElixirBoardCharDB = { pins = { CRIT = I.SAGES.id } }
    local ok, err = pcall(function()
        local set = {}
        for _, n in ipairs(EB.ShoppingNames(State(), EB.ROLE_GROUPS.HEALER, EB.Spec("PALADIN", 1))) do set[n] = true end
        assert(set["Item" .. I.SAGES.id] and not set["Item" .. I.OWL.id])
    end)
    ElixirBoardCharDB = old
    if not ok then error(err, 0) end
end)

test("selector de especialización: opciones de la clase y la elegida manda", function()
    local ch = EB.SpecChoices("DRUID")
    eq(#ch, 4, "druida: tres árboles y oso")
    eq(ch[4].key, "2:TANK"); eq(ch[4].role, "TANK")
    local sp = EB.SpecFromChoice("DRUID", "2:TANK"); eq(sp.role, "TANK"); eq(sp.tab, 2)
    eq(EB.SpecFromChoice("PRIEST", "3").role, "CASTER")
    eq(EB.SpecFromChoice("PRIEST", "9"), nil)
    local old = ElixirBoardCharDB
    ElixirBoardCharDB = { specChoice = "1" }
    UnitClass = function() return "Paladin", "PALADIN" end
    local ok, err = pcall(function()
        local spec, auto = EB.CurrentSpec()
        eq(spec.role, "HEALER"); eq(auto, false)
        ElixirBoardCharDB.specChoice = nil
        local _, auto2 = EB.CurrentSpec(); eq(auto2, true)
    end)
    ElixirBoardCharDB = old
    UnitClass = function() return "Mage", "MAGE" end
    if not ok then error(err, 0) end
end)

test("formato de tiempo", function()
    eq(EB.FormatTime(3725), "1h 2m"); eq(EB.FormatTime(125), "2m"); eq(EB.FormatTime(9), "9s")
end)

test("API moderna de Forever: cuenta, lee buffs y no rompe sin UnitBuff", function()
    assert(UnitBuff == nil and GetItemCount == nil, "el runner simula el cliente sin API antigua")
    FAKE_BAGS[13454] = 3
    FAKE_BUFFS[1] = { name = "buff250351", spellId = 900000 + 250351, expirationTime = 100, duration = 3600 }
    local rows = EB.BuildBoard(EB.DefaultState(), EB.ROLE_GROUPS.CASTER)
    local sp = Row(rows, "SPELLPOWER")
    eq(sp.status, "ready"); eq(Cell(sp, I.GREATER_ARCANE).count, 3)
    eq(Row(rows, "CRIT").status, "active", "Grizzly por C_UnitAuras")
    eq(Row(rows, "CRIT").active, "Item250351")
    FAKE_BAGS[13454] = nil; FAKE_BUFFS[1] = nil
end)

test("cada fila nueva tiene texto y nota si la pide", function()
    for _, g in ipairs(EB.GROUPS) do
        if g.note then assert(EB.L["N_" .. g.key] ~= "N_" .. g.key, g.key) end
    end
end)

test("priest sombra: Shadow Power sí, Frost/Holy/Nature no; nada de piedras ni venenos", function()
    local spec = EB.Spec("PRIEST", 3)
    eq(spec.role, "CASTER")
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.CASTER, spec)
    local sp = Row(rows, "SCHOOLPOWER")
    assert(sp, "fila de poder de escuela"); eq(#sp.cells, 1); eq(sp.cells[1].item, I.SHADOW_POWER)
    local w = Row(rows, "WEAPON")
    for _, c in ipairs(w.cells) do assert(c.item.roles.CASTER, "solo aceites de lanzador") end
    assert(not Row(rows, "POISON"), "venenos solo para pícaro")
    assert(not Row(rows, "STRENGTH"), "sin fuerza para lanzador")
    assert(Cell(Row(rows, "FLASK"), I.FLASK_SUPREME)); assert(not Cell(Row(rows, "FLASK"), I.FLASK_N_PRECISION))
    assert(Cell(Row(rows, "FLASK"), I.FLASK_N_ACCURACY)); assert(not Cell(Row(rows, "FLASK"), I.FLASK_CHROMATIC), "situacional")
    local ret = Row(EB.BuildBoard(State(), nil, EB.Spec("PALADIN", 3)), "FLASK")
    assert(Cell(ret, I.FLASK_SUPREME), "Supreme para reprensión")
    assert(not Cell(Row(EB.BuildBoard(State(), nil, EB.Spec("WARRIOR", 1)), "FLASK"), I.FLASK_SUPREME))
end)

test("RankedBoost por especialización: qué filas de rol salen", function()
    local function keys(cls, tab, role)
        local set = {}
        for _, r in ipairs(EB.BuildBoard(State(), EB.ROLE_GROUPS[role], EB.Spec(cls, tab))) do
            if not EB.COMMON_GROUPS[r.key] then set[#set + 1] = r.key end
        end
        table.sort(set); return table.concat(set, " ")
    end
    eq(keys("WARRIOR", 1, "MELEE"), "ATTACKPOWER STRENGTH", "guerrero")
    eq(keys("PALADIN", 3, "MELEE"), "ATTACKPOWER HOLYRET STRENGTH", "retri (daño Sagrado: opcional en VisibleGroups)")
    eq(keys("SHAMAN", 2, "MELEE"), "ATTACKPOWER STRENGTH", "mejora")
    eq(keys("DRUID", 2, "MELEE"), "ATTACKPOWER STRENGTH", "feral gato")
    eq(keys("ROGUE", 1, "MELEE"), "AGILITY ATTACKPOWER", "pícaro")
    eq(keys("HUNTER", 2, "RANGED"), "AGILITY MANAREGEN", "cazador (maná: opcional en VisibleGroups)")
    eq(keys("WARRIOR", 3, "TANK"), "AGILITY ARTHAS HEALTHREGEN MAXHEALTH STRENGTH", "tanque (Phalanx en Salud)")
    eq(keys("MAGE", 1, "CASTER"), "CRIT MANAREGEN SPELLPOWER", "mago arcano")
    eq(keys("MAGE", 3, "CASTER"), "CRIT MANAREGEN SCHOOLPOWER SPELLPOWER", "mago escarcha")
    eq(keys("PRIEST", 3, "CASTER"), "CRIT MANAREGEN SCHOOLPOWER SPELLPOWER", "sombra")
    eq(keys("PRIEST", 2, "HEALER"), "CRIT HEALING MANAREGEN", "sacerdote sagrado")
    -- elixir de escuela de RankedBoost primero
    local function school(cls, tab)
        return Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.CASTER, EB.Spec(cls, tab)), "SCHOOLPOWER").cells[1].item
    end
    eq(school("SHAMAN", 1), I.NATURE_POWER); eq(school("DRUID", 1), I.NATURE_POWER)
    eq(school("WARLOCK", 3), I.SHADOW_POWER); eq(school("MAGE", 3), I.FROST_POWER)
    -- la fila se llama como su elixir
    local function label(cls, tab) return Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.CASTER, EB.Spec(cls, tab)), "SCHOOLPOWER").label end
    eq(label("PRIEST", 3), "SHADOWPOWER"); eq(label("MAGE", 2), "FIREPOWER"); eq(label("MAGE", 3), "FROSTPOWER"); eq(label("SHAMAN", 1), "NATUREPOWER")
    -- druida feral: Swiftstrike Steak primero
    eq(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, EB.Spec("DRUID", 2)), "FOOD").cells[1].item, I.SWIFTSTRIKE_STEAK)
end)

test("mago fuego: elixires de fuego, nada de otra escuela", function()
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.CASTER, EB.Spec("MAGE", 2))
    local sp = Row(rows, "SCHOOLPOWER"); eq(#sp.cells, 1); eq(sp.cells[1].item, I.FIRE_POWER)   -- (Holy Power es Sagrado en Forever)
    assert(Cell(Row(rows, "STONES"), I.MANA_RUBY), "gema de maná para el mago")
    eq(Row(rows, "POTION").cells[1].item, I.MAJOR_SPELLBLAST)
end)

test("una fila por mano: la izquierda solo con arma ahí; venenos primero en la izquierda", function()
    local war = EB.Spec("WARRIOR", 2)
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, war)
    assert(not Row(rows, "POISON"), "sin arma en la izquierda: sin fila")
    eq(Row(rows, "WEAPON").label, nil)
    war.offHand = true
    rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, war)
    local off, main = Row(rows, "POISON"), Row(rows, "WEAPON")
    eq(off.label, "OFFHAND"); eq(main.label, "MAINHAND")
    eq(off.cells[1].item, I.ELEMENTAL_STONE); eq(main.cells[1].item, I.ELEMENTAL_STONE)
    assert(not Cell(off, I.INSTANT_POISON), "venenos solo para pícaro")
    assert(not Cell(off, I.BRILLIANT_WIZARD) and not Cell(off, I.SHADOW_OIL), "aceites nunca en la izquierda")
    -- cada mano por su lado: la derecha encantada no marca la izquierda
    local st = State(); st.weapon = { main = 600 }
    rows = EB.BuildBoard(st, EB.ROLE_GROUPS.MELEE, war)
    eq(Row(rows, "WEAPON").status, "active"); assert(Row(rows, "POISON").status ~= "active")
    eq(#Cell(Row(rows, "POISON"), I.ELEMENTAL_STONE).clashes, 0, "la otra mano no choca")
    -- pícaro: Instant primero en la derecha, Deadly en la izquierda; piedras en las dos
    local rog = EB.Spec("ROGUE", 1); rog.offHand = true
    rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, rog)
    eq(Row(rows, "WEAPON").cells[1].item, I.INSTANT_POISON); assert(Cell(Row(rows, "WEAPON"), I.ELEMENTAL_STONE))
    eq(Row(rows, "POISON").cells[1].item, I.DEADLY_POISON); assert(Cell(Row(rows, "POISON"), I.ELEMENTAL_STONE))
    -- piedras de la izquierda según el arma de la izquierda
    rog.weaponKind, rog.offKind = "blade", "blunt"
    rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, rog)
    assert(Cell(Row(rows, "POISON"), I.DENSE_WEIGHT) and not Cell(Row(rows, "POISON"), I.DENSE_SHARPENING))
    assert(Cell(Row(rows, "WEAPON"), I.DENSE_SHARPENING) and not Cell(Row(rows, "WEAPON"), I.DENSE_WEIGHT))
end)

test("pícaro: venenos y piedras, sin pociones de maná", function()
    local spec = EB.Spec("ROGUE", 1); spec.offHand = true
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, spec)
    assert(Row(rows, "POISON")); assert(Cell(Row(rows, "WEAPON"), I.ELEMENTAL_STONE))
    local pot = Row(rows, "POTION")
    eq(pot.cells[1].item, I.MAJOR_FRENZY); assert(not Cell(pot, I.MAJOR_MANA)); assert(not Cell(pot, I.MIGHTY_RAGE))
    assert(not Cell(Row(rows, "STONES"), I.MANA_RUBY))
end)

test("arma encantada: la fila está activa y las piedras no chocan entre ellas", function()
    local st = State({ [12404] = 3 }); st.weapon = { main = 1200 }
    local r = Row(EB.BuildBoard(st, nil, EB.Spec("WARRIOR", 1)), "WEAPON")
    eq(r.status, "active"); eq(#Cell(r, I.DENSE_SHARPENING).clashes, 0)
end)

test("pociones en una fila: sanador Mender's primero, tanque Stoneshield, guerrero rabia", function()
    eq(Row(EB.BuildBoard(State(), nil, EB.Spec("PRIEST", 1)), "POTION").cells[1].item, I.MAJOR_MENDERS)
    local tank = Row(EB.BuildBoard(State(), nil, EB.Spec("WARRIOR", 3)), "POTION")
    eq(tank.cells[1].item, I.STONESHIELD); assert(Cell(tank, I.MIGHTY_RAGE))
end)

test("pociones: lista si llevas, sin choques entre protecciones activas", function()
    local rows = EB.BuildBoard(State({ [13446] = 5 }, { [13457] = true }))
    eq(Row(rows, "POTION").status, "active", "pociones: ✓ si llevas alguna")
    eq(#Cell(Row(rows, "POTION"), I.GREATER_FROST_PROT).clashes, 0)
end)

test("Intelecto Arcano puesto: la fila sale con ✓ y el icono del hechizo", function()
    local st = State({}, nil, { [10157] = "Arcane Intellect" })
    st.spellName = function(id) if id == 10157 then return "Arcane Intellect" end end
    local rows = EB.BuildBoard(st)
    local r = Row(rows, "INTELLECT"); eq(r.status, "active"); eq(r.buffSpell, 10157)
    eq(Row(rows, "SPIRIT").buffSpell, nil)
end)

test("rol en las opciones: Auto por talentos; a mano, sin «Todo»", function()
    ElixirBoardCharDB = { showAll = true, spec = 2 }
    local spec, auto = EB.CurrentSpec(); eq(auto, true); eq(spec.role, "CASTER")
    local v = EB.VisibleGroups(); assert(not v.STRENGTH, "mago: sin fuerza")
    assert(not Cell(Row(EB.BuildBoard(State(), v, EB.FilterSpec()), "POTION"), I.FREE_ACTION), "situacionales escondidas")
    EB.SetRole("HEALER")
    eq(ElixirBoardCharDB.showAll, nil); eq(ElixirBoardCharDB.spec, nil); eq(ElixirBoardCharDB.role, "HEALER")
    v = EB.VisibleGroups(); assert(v.HEALING)
    ElixirBoardCharDB.showBoss = true; ElixirBoardCharDB.hidden = { FOOD = true }
    v = EB.VisibleGroups(); assert(not v.FOOD)
    assert(Cell(Row(EB.BuildBoard(State(), v, EB.FilterSpec()), "POTION"), I.FREE_ACTION), "situacionales con la opción")
    ElixirBoardCharDB = nil
end)

test("agilidad de los tanques: opcional (apagada salvo que la actives); para el resto, normal", function()
    ElixirBoardCharDB = {}
    EB.SetRole("TANK")
    assert(not EB.VisibleGroups().AGILITY, "tanque: sin agilidad por defecto")
    ElixirBoardCharDB.optIn = { AGILITY = true }
    assert(EB.VisibleGroups().AGILITY, "tanque: con la opción")
    ElixirBoardCharDB = {}
    EB.SetRole("MELEE")
    assert(EB.VisibleGroups().AGILITY, "melee: agilidad normal")
    ElixirBoardCharDB = {}
    EB.SetRole("RANGED")
    local v = EB.VisibleGroups()
    assert(not v.MANAREGEN and not v.WEAPON, "cazador: maná y aceite opcionales")
    ElixirBoardCharDB = nil
end)

test("sacerdote en Lanzador a mano: escuelas de su árbol sombra", function()
    local none = function() return 0 end
    local spec = EB.SpecForRole("PRIEST", "CASTER", none)
    eq(spec.role, "CASTER"); assert(spec.schools.SHADOW); assert(not spec.schools.FROST)
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.CASTER, spec)
    eq(#Row(rows, "SCHOOLPOWER").cells, 1)
end)

test("orden de mejor a peor según el rol", function()
    local first = function(rows, key) return Row(rows, key).cells[1].item end
    eq(first(EB.BuildBoard(State(), nil, EB.Spec("PRIEST", 3)), "FLASK"), I.FLASK_SUPREME)
    eq(first(EB.BuildBoard(State(), nil, EB.Spec("PRIEST", 1)), "FLASK"), I.FLASK_WISDOM)
    eq(first(EB.BuildBoard(State(), nil, EB.Spec("WARRIOR", 3)), "FLASK"), I.FLASK_TITANS)
    eq(first(EB.BuildBoard(State(), nil, EB.Spec("ROGUE", 1)), "AGILITY"), I.MONGOOSE)
end)

test("comida: Lobster Stew primero para lanzador, se detecta por el nombre del plato", function()
    local rows = EB.BuildBoard(State(), nil, EB.Spec("PRIEST", 3))
    local food = Row(rows, "FOOD")
    eq(food.cells[1].item, I.LOBSTER_STEW); eq(food.cells[2].item, I.BAKED_SALMON)
    assert(not Cell(food, I.STAG_STEAK), "nada de fuerza para un sacerdote")
    local st = State(); st.auras.byName["Item13935"] = { name = "Item13935", expires = 0 }
    eq(Row(EB.BuildBoard(st, nil, EB.Spec("PRIEST", 3)), "FOOD").status, "active")
    local rogue = Row(EB.BuildBoard(State(), nil, EB.Spec("ROGUE", 1)), "FOOD")
    assert(Cell(rogue, I.SWIFTSTRIKE_STEAK)); assert(not Cell(rogue, I.STAG_STEAK))
end)

test("explosivos: sin Ingeniería solo EZ-Thro/SAF-T; con ella, todos", function()
    local spec = EB.Spec("ROGUE", 1)
    local r = Row(EB.BuildBoard(State(), nil, spec), "EXPLOSIVE")
    assert(not Cell(r, I.SAPPER_CHARGE)); eq(r.cells[1].item, I.EZ_DARK_BOMB)
    spec.engineer = true
    eq(Row(EB.BuildBoard(State(), nil, spec), "EXPLOSIVE").cells[1].item, I.SAPPER_CHARGE)
end)

test("Purga Elemental: shadow priest la ve en Pociones solo con situacionales", function()
    local spec = EB.Spec("PRIEST", 3)
    local st = State({ [I.ELEMENTAL_PURGING.id or I.ELEMENTAL_PURGING] = 1 })
    assert(not Cell(Row(EB.BuildBoard(st, nil, spec), "POTION"), I.ELEMENTAL_PURGING))
    spec.showBoss = true
    local c = Cell(Row(EB.BuildBoard(st, nil, spec), "POTION"), I.ELEMENTAL_PURGING)
    assert(c, "no sale"); assert((c.count or 0) >= 1, "no la cuenta")
end)

test("piedras: afilar para filos, peso para romas, Elemental para todo; feral también", function()
    local spec = EB.Spec("WARRIOR", 1); spec.weaponKind = "blunt"
    local w = Row(EB.BuildBoard(State(), nil, spec), "WEAPON")
    assert(Cell(w, I.ELEMENTAL_STONE)); assert(Cell(w, I.DENSE_WEIGHT)); assert(not Cell(w, I.DENSE_SHARPENING))
    local feral = Row(EB.BuildBoard(State(), nil, EB.Spec("DRUID", 2)), "WEAPON")
    assert(Cell(feral, I.DENSE_WEIGHT)); assert(not Cell(feral, I.SHADOW_OIL))
    local ret = Row(EB.BuildBoard(State(), nil, EB.Spec("PALADIN", 3)), "WEAPON")
    eq(ret.cells[1].item, I.ELEMENTAL_STONE); assert(Cell(ret, I.SHADOW_OIL))
end)

test("Tierras Devastadas: escondida hasta activarla", function()
    ElixirBoardCharDB = {}
    assert(not EB.VisibleGroups().BLASTED)
    ElixirBoardCharDB.optIn = { BLASTED = true }
    assert(EB.VisibleGroups().BLASTED)
    ElixirBoardCharDB = nil
end)

test("esconder lo que no llevas: quedan los que tienes y la fila sigue", function()
    local rows = EB.BuildBoard(State({ [13444] = 2 }), nil, EB.Spec("PRIEST", 3), true)
    local mp = Row(rows, "POTION"); eq(#mp.cells, 1); eq(mp.cells[1].item, I.MAJOR_MANA)
    local f = Row(rows, "FLASK"); assert(f, "la fila sale aunque no lleves nada"); eq(#f.cells, 0); eq(f.status, "missing")
    ElixirBoardCharDB = { hideMissing = "always" }; eq(EB.HideMissing(), true)
    ElixirBoardCharDB = { hideMissing = "raid" }; IsInInstance = function() return true, "raid" end; eq(EB.HideMissing(), true)
    IsInInstance = function() return false, "none" end; eq(EB.HideMissing(), false)
    ElixirBoardCharDB = nil; IsInInstance = nil; eq(EB.HideMissing(), false)
end)

-- Panel del líder de banda (Raid.lua)
test("banda: esenciales sin las opcionales", function()
    local set = EB.EssentialGroups("CASTER")
    assert(set.FLASK and set.FOOD and set.SPELLPOWER)
    assert(not set.ZANZA and not set.MAXHEALTH and not set.BLASTED and not set.STRENGTH)
end)

test("banda: desde fuera, armas y pociones no se saben y no cuentan", function()
    local rows = EB.Summarize(State(nil, { [13512] = true }), EB.Spec("MAGE", 3), true)
    local byKey = {}
    for _, r in ipairs(rows) do byKey[r.key] = r end
    eq(byKey.FLASK.status, "active")
    eq(byKey.POTION.status, "unknown")
    eq(byKey.WEAPON.status, "unknown")
    eq(byKey.FOOD.status, "missing")
    local ok, total = EB.CountOk(rows)
    eq(ok, 1)
    local unknown = 0
    for _, r in ipairs(rows) do if r.status == "unknown" or r.raidOptional then unknown = unknown + 1 end end
    eq(total, #rows - unknown)
    -- (el Mageblood de los lanzadores: en su panel sí, en el de banda solo informa)
    eq(byKey.MANAREGEN.raidOptional, true)
end)

test("banda: mensaje de estado ida y vuelta", function()
    local rows = { { key = "FLASK", status = "active" }, { key = "FOOD", status = "ready" },
        { key = "WEAPON", status = "missing" }, { key = "POTION", status = "unknown" } }
    local msg = EB.EncodeStatus("2:TANK", true, rows, { FLASK = true })
    assert(#msg < 255)
    local d = EB.DecodeStatus(msg)
    eq(d.choice, "2:TANK"); eq(d.offHand, true)
    eq(d.rows.FLASK, "A"); eq(d.rows.FOOD, "r"); eq(d.rows.WEAPON, "m"); eq(d.rows.POTION, nil)
    eq(EB.DecodeStatus("S9|1||FLASK=a"), nil)
    eq(EB.DecodeStatus("basura"), nil)
end)

test("banda: el mensaje con todas las filas esenciales de cualquier rol cabe en 255", function()
    for role in pairs(EB.ROLE_GROUPS) do
        local rows = {}
        for key in pairs(EB.EssentialGroups(role)) do rows[#rows + 1] = { key = key, status = "active", icon = 250351 } end
        local msg = EB.EncodeStatus("2:TANK", true, rows, {})
        assert(#msg < 255, role .. " " .. #msg)
    end
end)

test("banda: lo mandado completa armas y bolsas; lo de ahora manda en los buffs", function()
    local live = { { key = "FLASK", status = "missing" }, { key = "FOOD", status = "active" },
        { key = "WEAPON", status = "unknown" }, { key = "SPELLPOWER", status = "missing" } }
    local sent = { rows = { FLASK = "r", FOOD = "m", WEAPON = "a", SPELLPOWER = "a" } }
    EB.MergeStatus(live, sent, false)
    eq(live[1].status, "ready")     -- (no lo tiene puesto, pero lo lleva)
    eq(live[2].status, "active")    -- (se lo ha puesto después de mandarlo)
    eq(live[3].status, "active")    -- (arma: solo lo sabe su addon)
    eq(live[4].status, "missing")   -- (se le ha acabado)
    local far = { { key = "FLASK", status = "missing" }, { key = "FOOD", status = "missing" } }
    EB.MergeStatus(far, { rows = { FLASK = "a" } }, true)
    eq(far[1].status, "active"); eq(far[2].status, "unknown")
    local noAddon = { { key = "FLASK", status = "missing" } }
    EB.MergeStatus(noAddon, nil, true)
    eq(noAddon[1].status, "unknown")
end)

test("banda: especialización deducida por buffs y rol asignado", function()
    local function Auras(ids) local a = { byId = {}, byName = {} } for _, id in ipairs(ids) do a.byId[id] = {} end return a end
    eq(EB.GuessChoice("PRIEST", Auras({ 15473 })), "3")
    eq(EB.GuessChoice("PRIEST", Auras({})), "2")
    eq(EB.GuessChoice("DRUID", Auras({ 9634 })), "2:TANK")
    eq(EB.GuessChoice("DRUID", Auras({ 24858 })), "1")
    eq(EB.GuessChoice("WARRIOR", Auras({}), "TANK"), "3")
    eq(EB.GuessChoice("PALADIN", Auras({}), "DAMAGER"), "3")
    eq(EB.GuessChoice("SHAMAN", Auras({}), "DAMAGER"), "1")
    eq(EB.GuessChoice("PALADIN", Auras({}), "TANK"), "2")
    eq(EB.GuessChoice("MAGE", Auras({})), "3")
    for classFile in pairs(EB.CLASS_TREES) do
        assert(EB.SpecFromChoice(classFile, EB.GuessChoice(classFile, Auras({}))), classFile)
    end
end)

test("banda: anuncio, una línea por buff con quién falta", function()
    local players = {
        { name = "Ana", rows = { { label = "FLASK", status = "missing" }, { label = "FOOD", status = "active" } } },
        { name = "Leo", rows = { { label = "FLASK", status = "ready" }, { label = "FOOD", status = "missing" } } },
        { name = "Max", rows = { { label = "FLASK", status = "unknown" } } },
    }
    local lines = EB.AnnounceLines(players)
    eq(#lines, 2)
    assert(lines[1]:find("Ana, Leo", 1, true), lines[1])
    assert(lines[2]:find("Leo", 1, true) and not lines[2]:find("Ana", 1, true), lines[2])
    assert(not lines[1]:find("Max", 1, true))
end)

test("banda: demo con de todo (para probar sin banda)", function()
    local list = EB.DemoRaidRoster()
    eq(#list, #EB.DEMO_RAID)
    local seen = {}
    for _, p in ipairs(list) do
        assert(#p.rows > 0, p.name)
        for _, r in ipairs(p.rows) do seen[r.status] = true end
    end
    assert(seen.active and seen.missing and seen.ready and seen.unknown)
    assert(list[1].total - list[1].ok >= list[#list].total - list[#list].ok)
    assert(#EB.AnnounceLines(list) > 0)
end)

test("banda: la fila de piedras cuenta la Piedra de salud y enseña su icono", function()
    local rows = EB.Summarize(State({ [9421] = 1 }), EB.Spec("PRIEST", 2), false)
    local st
    for _, r in ipairs(rows) do if r.key == "STONES" then st = r end end
    assert(st, "fila STONES")
    eq(st.status, "active")
    eq(st.icon, 9421); assert(st.items[1] ~= 9421, "la fila empieza por otro (runa)")
    local d = EB.DecodeStatus(EB.EncodeStatus("3", false, rows, {}))
    eq(d.rows.STONES, "a"); eq(d.items.STONES, 9421)
    local live = { { key = "STONES", status = "unknown", icon = 20520 } }
    EB.MergeStatus(live, d, false)
    eq(live[1].status, "active"); eq(live[1].icon, 9421)
end)

test("banda: la demo es de 40", function() eq(#EB.DEMO_RAID, 40) end)

test("banda: muertos y desconectados al final", function()
    local list = EB.SortRaid({
        { name = "A", ok = 0, total = 8, dead = true },
        { name = "B", ok = 7, total = 8 },
        { name = "C", ok = 3, total = 8 },
        { name = "D", ok = 0, total = 0, offline = true },
    })
    eq(list[1].name, "C"); eq(list[2].name, "B")
end)

test("banda: lo que lleva viaja en el mensaje y sin addon no salen armas ni bolsas", function()
    local rows = { { key = "FLASK", status = "active" }, { key = "POTION", status = "active", stock = true } }
    local d = EB.DecodeStatus(EB.EncodeStatus("2", false, rows, {}, { { id = 13444, n = 12 }, { id = 9421, n = 1 } }))
    eq(#d.bag, 2); eq(d.bag[1].id, 13444); eq(d.bag[1].n, 12); eq(d.bag[2].id, 9421)
    eq(d.rows.FLASK, "a")
    -- (muchos objetos: se corta para no pasar de un mensaje)
    local many = {}
    for i = 1, 60 do many[i] = { id = 250000 + i, n = 20 } end
    assert(#EB.EncodeStatus("2", false, rows, {}, many) <= 255)
    local vis = EB.VisibleOnly({ { key = "FLASK" }, { key = "POTION", stock = true }, { key = "WEAPON", weapon = "main" } })
    eq(#vis, 1); eq(vis[1].key, "FLASK")
end)

test("banda: columnas por tipo y cada celda enseña la peor", function()
    local cols = EB.RaidColumns(EB.DemoRaidRoster())
    eq(cols[1].key, "FLASK"); eq(cols[2].key, "ELIXIRS")
    assert(#cols <= 7)
    local cells = EB.RaidCells({ rows = {
        { key = "SPELLPOWER", status = "active", icon = 1 }, { key = "INTELLECT", status = "missing", icon = 2 },
        { key = "SPIRIT", status = "ready", icon = 3 }, { key = "FLASK", status = "active", icon = 4 },
        { key = "POISON", status = "unknown", icon = 5 }, { key = "WEAPON", status = "active", icon = 6 } } })
    eq(cells.ELIXIRS.status, "missing"); eq(cells.ELIXIRS.icon, 2); eq(#cells.ELIXIRS.rows, 3)
    eq(cells.FLASK.status, "active")
    eq(cells.WEAPON.status, "unknown"); eq(#cells.WEAPON.rows, 2)
end)

test("banda: con dos armas la columna Arma cuenta las dos manos", function()
    local function remote(offHand, offCode)
        local spec = EB.Spec("ROGUE", 1); spec.offHand = offHand
        local msg = EB.EncodeStatus("1", offHand, { { key = "WEAPON", status = "active" },
            { key = "POISON", status = offCode } }, {})
        local state = { count = function() return 0 end, itemSpell = function() end, spellName = function() end,
            itemName = function() end, auras = { byId = {}, byName = {} }, weapon = {}, now = 0 }
        local rows = EB.MergeStatus(EB.Summarize(state, spec, true), EB.DecodeStatus(msg), false)
        return EB.RaidCells({ rows = rows }).WEAPON
    end
    local two = remote(true, "missing")
    eq(#two.rows, 2); eq(two.status, "missing")
    local labels = {}
    for _, r in ipairs(two.rows) do labels[#labels + 1] = r.label end
    eq(labels[1], "MAINHAND"); eq(labels[2], "OFFHAND")
    eq(remote(true, "active").status, "active")
    local one = remote(false, "missing")
    eq(#one.rows, 1); eq(one.status, "active")
end)

test("banda: marca junto al nombre (todo, falta, sin datos)", function()
    eq(EB.RaidVerdict({ total = 2, ok = 2, rows = { { status = "active" }, { status = "active" } } }), "ok")
    eq(EB.RaidVerdict({ total = 2, ok = 1, rows = { { status = "active" }, { status = "ready" } } }), "missing")
    eq(EB.RaidVerdict({ total = 1, ok = 1, rows = { { status = "active" }, { status = "unknown" } } }), "unknown")
    eq(EB.RaidVerdict({ total = 0, ok = 0, rows = {} }), "unknown")
    eq(EB.RaidVerdict({ total = 0, ok = 0, rows = {}, offline = true }), nil)
    for _, c in ipairs(EB.RAID_CATEGORIES) do assert(EB.L[c.label] ~= c.label, c.label) end
end)

test("banda: sin piedra de salud no es un fallo", function()
    local rows = EB.ApplyOptional({ { key = "FLASK", status = "active" }, { key = "STONES", status = "missing" },
        { key = "POTION", status = "missing" } })
    eq(rows[2].status, "optional"); eq(rows[3].status, "missing")
    local ok, total = EB.CountOk(rows)
    eq(ok, 1); eq(total, 2)
    local p = { rows = { { key = "FLASK", status = "active" }, { key = "STONES", status = "optional" } }, total = 1, ok = 1 }
    eq(EB.RaidVerdict(p), "ok")
    eq(#EB.AnnounceLines({ { name = "A", rows = { { label = "STONES", status = "optional" } } } }), 0)
    eq(EB.RaidCells(p).STONES.status, "optional")
    local ok2, total2 = EB.CountOk({ { key = "STONES", status = "active" }, { key = "FLASK", status = "active" } })
    eq(ok2, 1); eq(total2, 1)
end)

test("banda: el líder elige qué es obligatorio y qué pociones valen", function()
    ElixirBoardCharDB = {}
    eq(EB.RaidRequired("STONES"), false); eq(EB.RaidRequired("POTION"), true)
    ElixirBoardCharDB = { raidReq = { STONES = true, FOOD = false } }
    local rows = EB.ApplyOptional({ { key = "STONES", status = "missing" }, { key = "FOOD", status = "missing" } })
    eq(rows[1].status, "missing"); eq(rows[2].status, "optional")
    -- (solo vale la Healthstone: con Dark Rune en la bolsa, falta)
    ElixirBoardCharDB = { raidReq = { STONES = true }, raidItemsOff = { [20520] = true } }
    local st = { { key = "STONES", status = "active", stock = true, items = { 20520, 9421 } } }
    EB.ApplyBag(st, { { id = 20520, n = 3 } })
    eq(st[1].status, "missing")
    EB.ApplyBag(st, { { id = 20520, n = 3 }, { id = 9421, n = 1 } })
    eq(st[1].status, "active"); eq(st[1].icon, 9421)
    ElixirBoardCharDB = nil
end)

test("banda: lo opcional (Zanza) solo sale si lo lleva y nunca cuenta", function()
    local function Has(rows, key) for _, r in ipairs(rows) do if r.key == key then return r end end end
    local without = EB.Summarize(State(nil, {}), EB.Spec("WARRIOR", 2), false)
    assert(not Has(without, "ZANZA"))
    local with = EB.Summarize(State(nil, { [20079] = true }), EB.Spec("WARRIOR", 2), false)
    local z = Has(with, "ZANZA"); assert(z); eq(z.status, "active")
    eq(EB.RaidCategory("ZANZA"), "EXTRAS")
    local _, t1 = EB.CountOk(without); local _, t2 = EB.CountOk(with)
    eq(t1, t2)
    eq(#without + 1, #with)
end)

test("novedades: versiones y qué entrada sale", function()
    eq(EB.CompareVersions("1.0.8", "1.1.0"), -1)
    eq(EB.CompareVersions("1.1.0", "1.1"), 0)
    eq(EB.CompareVersions("1.10.0", "1.9.9"), 1)
    local v = EB.WHATS_NEW[1]
    eq(EB.WhatsNewSince("1.0.8", v.version), v)          -- (actualiza a la versión con novedades)
    eq(EB.WhatsNewSince("1.0.8", "1.0.9"), nil)          -- (aún sin publicar)
    eq(EB.WhatsNewSince(v.version, v.version .. ".1"), nil)   -- (un parche después: ya vista)
    for _, w in ipairs(EB.WHATS_NEW) do
        assert(EB.L[w.title] ~= w.title, w.title)
        assert(#w.items >= 2 and #w.items <= 3)
        for _, it in ipairs(w.items) do assert(EB.L[it.text] ~= it.text, it.text) end
    end
end)

test("banda: el «También lleva» solo con objetos de esa columna", function()
    local prot = EB.RaidCategoryItems("PROT", { { items = { EB.PROT_POTIONS.FIRE } } })
    assert(prot[EB.PROT_POTIONS.FIRE]); assert(not prot[EB.ITEM.DARK_RUNE.id], "runa no en Protección")
    local stones = EB.RaidCategoryItems("STONES")
    assert(stones[EB.ITEM.DARK_RUNE.id]); assert(not stones[EB.ITEM.MAJOR_MANA.id])
    assert(EB.RaidCategoryItems("POTION")[EB.ITEM.MAJOR_MANA.id])
end)

test("banda: protección pequeña: vale con «cualquiera»; con «Greater» falla pero se ve", function()
    ElixirBoardCharDB = ElixirBoardCharDB or {}
    local saved = ElixirBoardCharDB.raidProt
    ElixirBoardCharDB.raidProt = "FIRE:any"
    local s, any = EB.RaidProtSchool(); eq(s, "FIRE"); eq(any, true)
    ElixirBoardCharDB.raidProt = "FIRE"
    s, any = EB.RaidProtSchool(); eq(s, "FIRE"); eq(any, false)
    ElixirBoardCharDB.raidProt = "ARCANE:any"   -- (sin pequeña: solo la Greater)
    s, any = EB.RaidProtSchool(); eq(s, "ARCANE"); eq(any, false)
    ElixirBoardCharDB.raidProt = saved
    local small, big = EB.PROT_LESSER.FIRE, EB.PROT_POTIONS.FIRE
    local function row(bag, anyOk)
        local rows = EB.AddProtRow({}, "FIRE", nil, nil, bag, false, anyOk)
        return rows[1]
    end
    local r = row({ { id = small, n = 2 } }, true); eq(r.status, "active"); eq(r.icon, small)
    r = row({ { id = small, n = 2 } }, false); eq(r.status, "missing"); eq(r.lesserOnly, true); eq(r.icon, small)
    r = row({ { id = big, n = 1 } }, false); eq(r.status, "active"); eq(r.icon, big)
    r = row({ { id = big, n = 1 }, { id = small, n = 3 } }, true); eq(r.icon, big)
    r = row({}, true); eq(r.status, "missing")
    assert(EB.RaidCategoryItems("PROT", { r })[small])
end)

test("banda: protección elegida por el líder (sin Auto) y columna aparte", function()
    ElixirBoardCharDB = ElixirBoardCharDB or {}
    local saved = ElixirBoardCharDB.raidProt
    ElixirBoardCharDB.raidProt = nil
    eq(EB.RaidProtSchool(249), nil)         -- (sin elegir: ninguna, también en Onyxia)
    ElixirBoardCharDB.raidProt = "SHADOW"; eq(EB.RaidProtSchool(249), "SHADOW")
    ElixirBoardCharDB.raidProt = "none";   eq(EB.RaidProtSchool(249), nil)
    ElixirBoardCharDB.raidProt = saved
    local spell = function() return "Fire Protection", 17543 end
    local fire = EB.PROT_POTIONS.FIRE
    -- con addon: en bolsas cuenta, sin ella falta; con el buff, puesta
    local r = EB.AddProtRow({}, "FIRE", { byId = {}, byName = {} }, spell, { { id = fire, n = 2 } })[1]
    eq(r.status, "active"); eq(EB.RaidCategory(r.key), "PROT")
    eq(EB.AddProtRow({}, "FIRE", { byId = {}, byName = {} }, spell, {})[1].status, "missing")
    local worn = EB.AddProtRow({}, "FIRE", { byId = { [17543] = true }, byName = {} }, spell, nil)[1]
    eq(worn.status, "active"); eq(worn.worn, true)
    -- sin addon y sin el buff: no hay fila (sale «-»); sin escuela, nada
    eq(#EB.AddProtRow({}, "FIRE", { byId = {}, byName = {} }, spell, nil), 0)
    eq(#EB.AddProtRow({}, nil, nil, spell, {}), 0)
    -- en el panel de cada uno, las de jefe solo salen con la opción
    local item = { id = fire, boss = true }
    local spec = EB.Spec("WARRIOR", 3)
    eq(EB.ItemFits(item, spec), false)
    spec.showBoss = true
    eq(EB.ItemFits(item, spec), true)
end)

test("banda: una fila raidOptional nunca cuenta ni pone ✗", function()
    local rows = EB.ApplyOptional({ { key = "FLASK", status = "active" },
        { key = "MANAREGEN", status = "missing", raidOptional = true } })
    eq(rows[2].status, "optional")
    local ok, total = EB.CountOk(rows)
    eq(ok, 1); eq(total, 1)
    rows[2].status = "active"
    ok, total = EB.CountOk(rows)
    eq(ok, 1); eq(total, 1)
end)

test("banda: el Poder de ataque de los melee solo informa", function()
    local state = { count = function() return 0 end, itemSpell = function(id) return "b" .. id, 900000 + id end,
        spellName = function() end, itemName = function(id) return "I" .. id end,
        auras = { byId = {}, byName = {} }, weapon = {}, now = 0 }
    for _, s in ipairs({ { "WARRIOR", "2" }, { "ROGUE", "2" } }) do
        local byKey = {}
        for _, r in ipairs(EB.Summarize(state, EB.SpecFromChoice(s[1], s[2]), false)) do byKey[r.key] = r end
        assert(byKey.ATTACKPOWER, s[1])
        eq(EB.RaidRowRequired(byKey.ATTACKPOWER), false)
    end
end)

-- Requisitos por especialización (ventana de Requisitos, ElixirBoardDB.raidRules)
test("requisitos: filas exigidas, informativas y que no se miran", function()
    local rule = { rows = { AGILITY = "req", FLASK = "off", FOOD = "info" } }
    local set = EB.EssentialGroups("TANK", rule)
    assert(set.AGILITY, "la Agilidad del tanque, opcional, pasa a contar")
    assert(not set.FLASK, "el frasco no se mira")
    assert(set.FOOD)
    assert(not EB.OptInGroups("TANK", rule).AGILITY, "ya no sale en Extras")
    local state = State(nil, { [13452] = true })
    local byKey = {}
    for _, r in ipairs(EB.Summarize(state, EB.SpecFromChoice("WARRIOR", "3"), true, rule)) do byKey[r.key] = r end
    assert(byKey.AGILITY and not byKey.FLASK)
    eq(byKey.AGILITY.ruleReq, true); eq(EB.RaidRowRequired(byKey.AGILITY), true)
    eq(byKey.FOOD.raidOptional, true); eq(EB.RaidRowRequired(byKey.FOOD), false)
    -- (exigida gana aunque su columna sea informativa)
    ElixirBoardCharDB = { raidReq = { ELIXIRS = false } }
    eq(EB.RaidRowRequired(byKey.AGILITY), true)
    ElixirBoardCharDB = nil
end)

test("requisitos: si lleva un objeto que no vale, la fila falla y dice cuál", function()
    local spec = EB.SpecFromChoice("ROGUE", "2")
    local rule = { items = { AGILITY = { [9187] = true } } }
    local function Agi(active)
        local rows = EB.Summarize(State(nil, { [active] = true }), spec, true, rule)
        EB.ApplyItemRules(rows, rule)
        for _, r in ipairs(rows) do if r.key == "AGILITY" then return r end end
    end
    local r = Agi(9187)
    eq(r.status, "missing"); eq(r.wrongItem, 9187); eq(r.icon, 9187)
    r = Agi(13452)
    eq(r.status, "active"); eq(r.wrongItem, nil)
    -- (sin regla, como siempre)
    local rows = EB.Summarize(State(nil, { [9187] = true }), spec, true)
    EB.ApplyItemRules(rows, nil)
    for _, x in ipairs(rows) do if x.key == "AGILITY" then eq(x.status, "active") end end
end)

test("requisitos: pociones que no valen para esa especialización", function()
    local rule = { items = { POTION = { [13444] = true } } }
    local rows = { { key = "POTION", stock = true, status = "unknown", items = { 13444, 13446 } } }
    EB.ApplyBag(rows, { { id = 13444, n = 5 } }, rule)
    eq(rows[1].status, "missing"); eq(rows[1].wrongItem, 13444)
    rows = { { key = "POTION", stock = true, status = "unknown", items = { 13444, 13446 } } }
    EB.ApplyBag(rows, { { id = 13444, n = 5 }, { id = 13446, n = 2 } }, rule)
    eq(rows[1].status, "active"); eq(rows[1].icon, 13446)
end)

test("requisitos: se guarda solo lo que cambia", function()
    ElixirBoardDB = {}
    local g
    for _, x in ipairs(EB.GROUPS) do if x.key == "FLASK" then g = x end end
    EB.SetRaidRowMode("MAGE", "3", g, "CASTER", "req")   -- (ya era obligatoria)
    eq(EB.RaidRule("MAGE", "3"), nil)
    EB.SetRaidRowMode("MAGE", "3", g, "CASTER", "info")
    eq(EB.RaidRule("MAGE", "3").rows.FLASK, "info")
    EB.SetRaidRuleItem("MAGE", "3", "FLASK", 13512, false)
    eq(EB.RaidRuleAccepts(EB.RaidRule("MAGE", "3"), "FLASK", 13512), false)
    EB.SetRaidRuleItem("MAGE", "3", "FLASK", 13512, true)
    eq(EB.RaidRule("MAGE", "3").items, nil)
    EB.SetRaidRowMode("MAGE", "3", g, "CASTER", "req")
    eq(EB.RaidRule("MAGE", "3"), nil, "sin cambios no queda nada")
    EB.SetRaidRowMode("MAGE", "3", g, "CASTER", "off")
    EB.ResetRaidRule("MAGE", "3")
    eq(EB.RaidRule("MAGE", "3"), nil)
    ElixirBoardDB = nil
end)

test("RankedBoost: elemental solo Nature, brujos solo Shadow, gato sin Mighty Rage", function()
        local function Has(spec, key, item)
        local r = Row(EB.BuildBoard(State(), nil, spec), key)
        for _, c in ipairs(r and r.cells or {}) do if c.item == item then return true end end
        return false
    end
    local ele = EB.Spec("SHAMAN", 1)
    eq(Has(ele, "SCHOOLPOWER", I.NATURE_POWER), true)
    eq(Has(ele, "SCHOOLPOWER", I.FIRE_POWER), false); eq(Has(ele, "SCHOOLPOWER", I.FROST_POWER), false)
    local destro = EB.Spec("WARLOCK", 3)
    eq(Has(destro, "SCHOOLPOWER", I.SHADOW_POWER), true); eq(Has(destro, "SCHOOLPOWER", I.FIRE_POWER), false)
    eq(EB.ItemFits(I.MIGHTY_RAGE, EB.Spec("DRUID", 2)), false)
    eq(EB.ItemFits(I.MIGHTY_RAGE, EB.Spec("WARRIOR", 2)), true)
end)
test("Reprensión: fila opcional de daño Sagrado (Holy Power y comida de poder con hechizos)", function()
    local G; for _, g in ipairs(EB.GROUPS) do if g.key == "HOLYRET" then G = g end end
    eq(EB.IsOptIn(G, "MELEE"), true, "apagada por defecto")
    local ret = EB.Spec("PALADIN", 3)
    local row = Row(EB.BuildBoard(State(), { HOLYRET = true, FOOD = true }, ret), "HOLYRET")
    eq(row ~= nil, true); eq(row.cells[1].item, I.HOLY_POWER)
    eq(Cell(row, I.LOBSTER_STEW) ~= nil, true)
    -- la comida de poder con hechizos no sale en Comida del Reprensión
    eq(Cell(Row(EB.BuildBoard(State(), { FOOD = true }, ret), "FOOD"), I.LOBSTER_STEW), nil)
    -- sin activarla no sale; un guerrero no la tiene
    eq(Row(EB.BuildBoard(State(), { FOOD = true }, ret), "HOLYRET"), nil)
    eq(Row(EB.BuildBoard(State(), { HOLYRET = true }, EB.Spec("WARRIOR", 2)), "HOLYRET"), nil)
    -- publicada: sale también fuera de la copia de desarrollo
    EB.devBuild = nil
    eq(Row(EB.BuildBoard(State(), { HOLYRET = true }, ret), "HOLYRET") ~= nil, true)
    EB.devBuild = true
end)

test("banda: resumen de lo que falta, por columna y solo lo obligatorio", function()
    local p = { rows = {
        { key = "FLASK", status = "active" },
        { key = "AGILITY", status = "missing", icon = 13452 },
        { key = "MANAREGEN", status = "missing", raidOptional = true },
        { key = "FOOD", status = "ready", icon = 20452 },
        { key = "STONES", status = "missing" },
        { key = "STRENGTH", status = "unknown" } } }
    local m = EB.MissingSummary(p)
    eq(#m, 2); eq(m[1].cat, "ELIXIRS"); eq(#m[1].rows, 1); eq(m[1].rows[1].key, "AGILITY")
    eq(m[2].cat, "FOOD"); eq(m[2].rows[1].status, "ready")
    eq(#EB.MissingSummary({ rows = { { key = "FLASK", status = "active" } } }), 0)
end)


test("mi panel: un objeto quitado no sale en ninguna fila y la fila sigue con los demás", function()
    local rogue = EB.Spec("ROGUE", 1)
    local rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, rogue)
    local agi = Row(rows, "AGILITY")
    assert(Cell(agi, I.MONGOOSE), "Mongoose en Agilidad")
    local n = #agi.cells
    rows = EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, rogue, nil, { items = { AGILITY = { [I.MONGOOSE.id] = true } } })
    for _, r in ipairs(rows) do eq(Cell(r, I.MONGOOSE), nil, r.key) end
    eq(#Row(rows, "AGILITY").cells, n - 1)
    -- si lo llevas puesto, la fila sigue con ✓
    rows = EB.BuildBoard(State({}, { [I.MONGOOSE.id] = true }), EB.ROLE_GROUPS.MELEE, rogue, nil, { items = { AGILITY = { [I.MONGOOSE.id] = true } } })
    eq(Row(rows, "AGILITY").status, "active")
    -- todos quitados: la fila no sale
    local all = {}
    for _, c in ipairs(agi.cells) do all[c.item.id] = true end
    eq(Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, rogue, nil, { items = { AGILITY = all } }), "AGILITY"), nil)
end)

test("mi panel: filas por especialización, lo de Opciones > Filas es lo de por defecto", function()
    local old = ElixirBoardCharDB
    ElixirBoardCharDB = { specChoice = "1", hidden = { FOOD = true } }
    local food, zanza
    for _, g in ipairs(EB.GROUPS) do if g.key == "FOOD" then food = g end if g.key == "ZANZA" then zanza = g end end
    eq(EB.VisibleGroups().FOOD, nil)
    EB.SetMyRow("MAGE", "1", food, "CASTER", true)
    eq(EB.VisibleGroups().FOOD, true)
    -- otra especialización no cambia
    ElixirBoardCharDB.specChoice = "2"
    eq(EB.VisibleGroups().FOOD, nil)
    ElixirBoardCharDB.specChoice = "1"
    -- volver a lo de por defecto no guarda nada
    EB.SetMyRow("MAGE", "1", food, "CASTER", false)
    eq(ElixirBoardCharDB.myRules, nil)
    -- extras: apagados por defecto, se pueden encender
    if zanza and EB.ROLE_GROUPS.CASTER[zanza.key] then
        eq(EB.VisibleGroups().ZANZA, nil)
        EB.SetMyRow("MAGE", "1", zanza, "CASTER", true)
        eq(EB.VisibleGroups().ZANZA, true)
    end
    -- objetos: por especialización
    EB.SetMyItem("1", "FLASK", 13512, false)
    eq(EB.CurrentMyRule().items.FLASK[13512], true)
    EB.SetMyItem("1", "FLASK", 13512, true)
    eq(EB.CurrentMyRule().items, nil)
    EB.ResetMyRule("1")
    eq(ElixirBoardCharDB.myRules, nil)
    ElixirBoardCharDB = old
end)

test("mi panel: añadir lo que el addon conoce pero tu especialización no ve", function()
    local old = ElixirBoardCharDB
    ElixirBoardCharDB = { specChoice = "1" }
    local mage = EB.Spec("MAGE", 1)
    local str
    for _, g in ipairs(EB.GROUPS) do if g.key == "STRENGTH" then str = g end end
    local giant = I.BRUTE_FORCE
    eq(EB.VisibleGroups().STRENGTH, nil)
    eq(EB.ItemFits(giant, mage, "STRENGTH"), false)
    EB.SetMyAdded("1", "STRENGTH", giant.id, true)
    eq(EB.VisibleGroups().STRENGTH, true)
    local row = Row(EB.BuildBoard(State(), EB.VisibleGroups(), mage, nil, EB.CurrentMyRule()), "STRENGTH")
    eq(#row.cells, 1); eq(row.cells[1].item, giant)
    -- apagarla se guarda aunque por defecto ya esté apagada
    EB.SetMyRow("MAGE", "1", str, "CASTER", false)
    eq(EB.VisibleGroups().STRENGTH, nil)
    EB.SetMyRow("MAGE", "1", str, "CASTER", true)
    eq(EB.VisibleGroups().STRENGTH, true)
    -- lo que no puedes usar no se puede añadir: venenos (pícaro), aún no en el juego
    eq(EB.ItemCanAdd(I.INSTANT_POISON, mage), false)
    eq(EB.ItemCanAdd(I.BRILLIANT_WIZARD, EB.Spec("PALADIN", 2)), false)
    -- un objeto añadido no sale dos veces
    local seen = {}
    for _, r in ipairs(EB.BuildBoard(State(), EB.VisibleGroups(), mage, nil, EB.CurrentMyRule())) do
        for _, c in ipairs(r.cells) do assert(not seen[c.item], r.key) seen[c.item] = true end
    end
    EB.SetMyAdded("1", "STRENGTH", giant.id, false)
    EB.SetMyRow("MAGE", "1", str, "CASTER", false)
    eq(ElixirBoardCharDB.myRules, nil)
    eq(EB.VisibleGroups().STRENGTH, nil)
    ElixirBoardCharDB = old
end)

test("curseforge: poder de escuela se suma, piedra de fuego, extras y Tierras Devastadas", function()
    local lock = EB.Spec("WARLOCK", 3)
    local my = { added = { SCHOOLPOWER = { [I.FIRE_POWER.id] = true } } }
    local vis = { SCHOOLPOWER = true }
    -- solo Fire Power puesto: la fila no está completa (falta Shadow Power) y Shadow no sale activo
    local row = Row(EB.BuildBoard(State({}, { [I.FIRE_POWER.id] = true }), vis, lock, nil, my), "SCHOOLPOWER")
    eq(row.status, "missing"); eq(Cell(row, I.SHADOW_POWER).active, nil); assert(Cell(row, I.FIRE_POWER).active)
    eq(#Cell(row, I.SHADOW_POWER).clashes, 0)
    -- los dos: completa
    row = Row(EB.BuildBoard(State({}, { [I.FIRE_POWER.id] = true, [I.SHADOW_POWER.id] = true }), vis, lock, nil, my), "SCHOOLPOWER")
    eq(row.status, "active")
    -- sin añadir nada, como siempre: Shadow Power basta
    row = Row(EB.BuildBoard(State({}, { [I.SHADOW_POWER.id] = true }), vis, lock), "SCHOOLPOWER")
    eq(row.status, "active")
    -- Piedra de fuego en el arma: ✓ con su icono, no como un aceite
    local st = State(); st.weapon = { main = 600, mainId = 1825 }; st.spellName = function(id) return "spell" .. id end
    row = Row(EB.BuildBoard(st, { WEAPON = true }, lock), "WEAPON")
    eq(row.status, "active"); eq(row.buffSpell, 17953)
    st.weapon = { main = 600, mainId = 2627 }
    eq(Row(EB.BuildBoard(st, { WEAPON = true }, lock), "WEAPON").buffSpell, nil)
    -- extras de rango menor: nunca solos, sí en Mi panel
    eq(EB.ItemFits(I.FORTITUDE, lock, "MAXHEALTH"), false)
    eq(EB.ItemFits(I.LESSER_CLERIC, EB.Spec("PRIEST", 2), "HEALING"), false)
    eq(EB.ItemCanAdd(I.FORTITUDE, lock), true)
    row = Row(EB.BuildBoard(State(), { MAXHEALTH = true }, lock, nil, { added = { MAXHEALTH = { [I.FORTITUDE.id] = true } } }), "MAXHEALTH")
    eq(#row.cells, 1); eq(row.cells[1].item, I.FORTITUDE)
    -- Tierras Devastadas: un brujo puede añadir fuerza, agilidad y aguante; venenos, no
    eq(EB.ItemCanAdd(I.ROIDS, lock), true); eq(EB.ItemCanAdd(I.SCORPOK, lock), true); eq(EB.ItemCanAdd(I.LUNG_JUICE, lock), true)
    eq(EB.ItemCanAdd(I.INSTANT_POISON, lock), false); eq(EB.ItemCanAdd(I.MANA_RUBY, lock), false)
end)

test("modo pequeño: sin nada en la bolsa queda el recomendado para pintarlo en gris", function()
    local row = Row(EB.BuildBoard(State(), { FLASK = true }, EB.Spec("WARLOCK", 3), true), "FLASK")
    eq(#row.cells, 0); assert(row.firstCell); eq(row.firstCell.count, 0)
end)

test("mi panel: añadir una fila de tu rol que tu clase no usa (Intelecto del brujo) y la Mangosta en 2% crítico", function()
    local lock = EB.Spec("WARLOCK", 3)
    eq(Row(EB.BuildBoard(State(), { INTELLECT = true }, lock), "INTELLECT"), nil)
    local row = Row(EB.BuildBoard(State(), { INTELLECT = true }, lock, nil, { added = { INTELLECT = { [I.GREATER_INTELLECT.id] = true } } }), "INTELLECT")
    assert(row and Cell(row, I.GREATER_INTELLECT))
    local war = EB.Spec("WARRIOR", 2)
    row = Row(EB.BuildBoard(State(), EB.ROLE_GROUPS.MELEE, war, nil, { added = { CRIT = { [I.MONGOOSE.id] = true } } }), "CRIT")
    assert(row and Cell(row, I.MONGOOSE))
end)

test("pergaminos de mago: fila opcional solo de mago, imbuir de su escuela y solo con bastón", function()
    local fire, frost = EB.Spec("MAGE", 2), EB.Spec("MAGE", 3)
    local row = Row(EB.BuildBoard(State(), { MAGESCROLL = true }, fire), "MAGESCROLL")
    assert(Cell(row, I.IMBUE_GREATER_FLAME)); eq(Cell(row, I.IMBUE_GREATER_FROST), nil); assert(Cell(row, I.IMBUE_PRECISION))
    assert(Cell(Row(EB.BuildBoard(State(), { MAGESCROLL = true }, frost), "MAGESCROLL"), I.IMBUE_GREATER_FROST))
    eq(Row(EB.BuildBoard(State(), { MAGESCROLL = true }, EB.Spec("WARLOCK", 3)), "MAGESCROLL"), nil)
    local nostaff = EB.Spec("MAGE", 2); nostaff.staff = false
    eq(Row(EB.BuildBoard(State(), { MAGESCROLL = true }, nostaff), "MAGESCROLL"), nil)
    -- apagada por defecto
    local old = ElixirBoardCharDB
    ElixirBoardCharDB = { specChoice = "2" }
    eq(EB.VisibleGroups().MAGESCROLL, nil)
    ElixirBoardCharDB = old
end)

return results
