-- Herramientas de desarrollo: solo en la copia local. No se publica (.pkgmeta lo ignora y
-- su línea del .toc va dentro de #@do-not-package@). El addon funciona igual sin este archivo.
--
-- /eb test <rol> [clase]: ver el panel de otro rol o clase (no se guarda; /eb test off vuelve).
--   Roles: tank, melee, ranged, caster, healer. Clase opcional: warrior, rogue, mage... o en español.
-- /eb demo: para capturas. Finge que llevas de todo y que tienes puesto el mejor de cada fila
--   (✓, borde verde y cuenta atrás), sin aviso naranja. /eb demo off lo quita. Se puede juntar
--   con /eb test. Solo cambia lo que se pinta: no toca tus bolsas, buffs ni opciones.
-- /eb raid demo: el panel del líder con una banda falsa (varias clases y specs, con y sin
--   addon, con todo, a medias, en bolsas, desconocido, muerto, desconectado), con la corona y
--   el anuncio sin ser líder (el anuncio sale solo en tu chat). /eb raid demo off lo quita.
local _, EB = ...
local L = EB.L

-- Copia de desarrollo: lo que aún se está probando sale solo aquí (p. ej. el desplegable de
-- protección del panel de banda). En la versión publicada este archivo no está.
EB.devBuild = true

local ROLES = { tank = "TANK", tanque = "TANK", melee = "MELEE", ranged = "RANGED", distancia = "RANGED",
    caster = "CASTER", lanzador = "CASTER", healer = "HEALER", heal = "HEALER", sanador = "HEALER" }
local CLASSES = { guerrero = "WARRIOR", paladin = "PALADIN", ["paladín"] = "PALADIN", cazador = "HUNTER",
    ["pícaro"] = "ROGUE", picaro = "ROGUE", sacerdote = "PRIEST", ["chamán"] = "SHAMAN", chaman = "SHAMAN",
    mago = "MAGE", brujo = "WARLOCK", druida = "DRUID" }

-- El modo pedido (nil = quitarlo) y si se entendió
function EB.ParseTest(args)
    local a, b = (args or ""):lower():match("^(%S*)%s*(%S*)")
    if a == "" or a == "off" then return nil, true end
    local role = ROLES[a]
    local class = b ~= "" and (CLASSES[b] or (EB.CLASS_TREES[b:upper()] and b:upper())) or nil
    if not role or (b ~= "" and not class) then return nil, false end
    return { role = role, class = class }, true
end

-- La especialización de prueba: escuelas de los árboles de ese rol en esa clase
function EB.TestSpec(test, playerClass)
    local classFile = test.class or playerClass
    local spec = { class = classFile, role = test.role, schools = {} }
    for t, r in ipairs(EB.CLASS_TREES[classFile] or {}) do
        if r == test.role then
            spec.tab = spec.tab or t
            for school in pairs((EB.CLASS_SCHOOLS[classFile] or {})[t] or {}) do spec.schools[school] = true end
        end
    end
    return spec
end

function EB.TestLabel()
    local t = EB.test
    if not t or EB.fake then return nil end   -- (en modo capturas, sin aviso)
    local s = (L["ROLE_" .. t.role] or t.role)
    if t.class then s = s .. " · " .. ((LOCALIZED_CLASS_NAMES_MALE or {})[t.class] or t.class) end
    return "TEST: " .. s
end

-- Modo capturas: estado falso encima del real
local FAKE_MIN = { 58, 47, 39, 31, 26, 52, 44, 35, 22, 55, 41, 29 }
local function FakeCount(id) return 3 + (id * 7) % 17 end
local realState = EB.DefaultState
function EB.DefaultState()
    local state = realState()
    if not EB.fake then return state end
    state.weapon = { main = 52 * 60, off = 47 * 60 }
    -- El mejor de cada fila que deja buff, como si estuviera puesto
    local now = GetTime and GetTime() or 0
    local auras = { byId = {}, byName = {} }
    local plain = { count = FakeCount, itemSpell = state.itemSpell, spellName = state.spellName,
        itemName = state.itemName, auras = { byId = {}, byName = {} }, weapon = {}, now = now }
    local rows = EB.BuildBoard(plain, EB.VisibleGroups(), EB.FilterSpec(), nil)
    -- Para que parezca real: el primero de cada fila lo llevas; de los demás, algunos no (en gris)
    local first = {}
    for _, row in ipairs(rows) do
        local c = row.cells[1]
        if c then
            first[c.item.id] = true
            for _, a in ipairs(c.item.alt or {}) do first[a] = true end
        end
    end
    state.count = function(id)
        if first[id] or id % 3 == 0 then return FakeCount(id) end
        return 0
    end
    local covered = {}
    for i, row in ipairs(rows) do
        local g = row.group
        local cell = row.cells[1]
        -- (una fila ya cubierta por un objeto de otra, p. ej. Crítico por el Mongoose, no se finge)
        if cell and not g.stock and not g.weapon and not covered[g.key] then
            for _, k in ipairs(cell.item.groups or {}) do covered[k] = true end
            local id = cell.item.id
            local name, spellId = state.itemSpell(id)
            if g.food then name = state.itemName(id) or name end
            if name or spellId then
                local a = { name = name, spellId = spellId, expires = now + FAKE_MIN[(i - 1) % #FAKE_MIN + 1] * 60 }
                if spellId then auras.byId[spellId] = a end
                if name then auras.byName[name] = a end
            end
        end
    end
    state.auras = auras
    return state
end

-- Banda falsa para /eb raid demo: nombre, clase, especialización, de dónde sale la spec
-- ("addon", "guess") y cómo va ("all", "most", "bags", "half", "none", "dead", "offline", "far")
-- (40, como una banda llena: se reparten clases, specs y casos)
-- (en Forever los nombres son de dos palabras, algunos largos: para ver que caben)
local FIRST = { "Ashen", "Brightwater", "Cinder", "Dawnwhisper", "Emberfall", "Frostvale", "Gloomhollow", "Hollowbrook",
    "Ironleaf", "Jadewind" }
local LAST = { "Stormcaller", "Oakshield", "Duskmantle", "Grimvale", "Silverthorn", "Ravenmoor", "Thistledown",
    "Blackwater", "Sunforge", "Mistral", "Wolfsbane", "Embercrest", "Stonehelm" }
local DEMO_NAMES = {}
for i = 1, 40 do DEMO_NAMES[i] = FIRST[(i - 1) % #FIRST + 1] .. " " .. LAST[(i * 3 - 1) % #LAST + 1] end
local DEMO_SPECS = {
    { "WARRIOR", "3" }, { "WARRIOR", "2" }, { "WARRIOR", "2" }, { "ROGUE", "2" }, { "ROGUE", "1" },
    { "MAGE", "3" }, { "MAGE", "2" }, { "WARLOCK", "3" }, { "WARLOCK", "1" }, { "PRIEST", "2" },
    { "PRIEST", "3" }, { "PRIEST", "1" }, { "DRUID", "2:TANK" }, { "DRUID", "3" }, { "DRUID", "1" },
    { "HUNTER", "2" }, { "HUNTER", "1" }, { "PALADIN", "1" }, { "PALADIN", "3" }, { "SHAMAN", "3" },
}
local DEMO_HOW = { "all", "bags", "most", "half", "all", "none", "all", "most", "bags", "all",
    "dead", "half", "all", "far", "most", "all", "offline", "bags", "all", "half" }
local DEMO_RAID = {}
for i, name in ipairs(DEMO_NAMES) do
    local s = DEMO_SPECS[(i - 1) % #DEMO_SPECS + 1]
    DEMO_RAID[i] = { name, s[1], s[2], (i % 3 == 0) and "guess" or "addon", DEMO_HOW[(i * 7 - 1) % #DEMO_HOW + 1] }
end
-- Los dos Sombras caían siempre en «offline»: uno con todo y otro al que le falta algo
DEMO_RAID[11][5], DEMO_RAID[31][5] = "all", "half"
DEMO_RAID[17][5] = "offline"   -- (y que siga habiendo alguien desconectado)
EB.DEMO_RAID = DEMO_RAID

-- En la demo, la elegida (sin Auto: sin elegir, ninguna)
function EB.DemoProtSchool() return EB.RaidProtSchool() end

function EB.DemoRaidRoster()
    local overrides = (ElixirBoardCharDB or {}).raidSpecs or {}
    local none = function() return nil end
    local list = {}
    for _, d in ipairs(DEMO_RAID) do
        local name, classFile, choice, source, how = d[1], d[2], d[3], d[4], d[5]
        if overrides[name] and source ~= "addon" then choice, source = overrides[name], "manual" end
        local spec = EB.SpecFromChoice(classFile, choice) or EB.Spec(classFile, 1)
        -- Dos armas: pícaros y guerreros Furia (la columna Arma cuenta las dos manos)
        spec.offHand = classFile == "ROGUE" or (classFile == "WARRIOR" and choice == "2")
        local state = { count = function() return 0 end, itemSpell = none, spellName = none, itemName = none,
            auras = { byId = {}, byName = {} }, weapon = {}, now = 0 }
        local hasAddon = d[4] == "addon"
        -- (requisitos por especialización de Opciones > Requisitos: la demo los aplica igual)
        local rule = EB.RaidRule(classFile, choice)
        local rows = EB.Summarize(state, spec, not hasAddon, rule)
        local known = 0
        for _, r in ipairs(rows) do
            if r.status ~= "unknown" then
                known = known + 1
                local st = "active"
                if how == "none" or how == "dead" then st = "missing"
                elseif how == "half" then st = (known % 2 == 0) and "missing" or "active"
                elseif how == "bags" then st = (known % 3 == 0) and "ready" or "active"
                elseif how == "offline" or how == "far" then st = "unknown" end
                r.status = st
                -- (lleva puesto el primero de la fila: si el líder no lo acepta, sale «no vale»)
                if st == "active" and not r.stock and not r.weapon then r.activeItem = r.icon end
            end
        end
        -- Pociones y piedras: unos llevan la segunda opción (Piedra de salud en vez de Dark
        -- Rune...), para ver que sale el icono de lo que lleva y cuenta igual
        for _, r in ipairs(rows) do
            if r.stock and r.status == "active" and r.items and #r.items > 1 and #list % 2 == 0 then
                r.icon = r.items[#r.items]
            end
        end
        -- (algunos sin piedra de salud: la columna es informativa, no les hace fallar)
        for _, r in ipairs(rows) do
            if r.key == "STONES" and #list % 4 == 1 and r.status == "active" then r.status = "missing" end
        end
        -- (a algunos de dos armas les falta solo la mano izquierda: la celda sale en ✗)
        if spec.offHand and #list % 3 == 0 then
            for _, r in ipairs(rows) do
                if r.key == "POISON" and r.status == "active" then r.status = "missing" end
            end
        end
        if how == "most" then
            for j = #rows, 1, -1 do
                if rows[j].status == "active" then rows[j].status = "missing" break end
            end
        end
        if not hasAddon then rows = EB.VisibleOnly(rows) end
        -- Lo que lleva (solo con el addon): unas cuantas de cada fila de pociones y piedras
        local bag
        if hasAddon and how ~= "none" then
            bag = {}
            for _, r in ipairs(rows) do
                if r.stock and r.status == "active" then
                    bag[#bag + 1] = { id = r.icon or r.items[1], n = 1 + (#list * 5 + #bag * 3) % 15 }
                end
            end
        end
        EB.ApplyBag(rows, bag, rule)
        EB.ApplyItemRules(rows, rule)
        -- Protección (la demo hace como si estuvierais en Onyxia): unos la llevan en bolsas,
        -- a otros les falta, y algunos sin addon ya se la han tomado (se ve su buff)
        local school, any = EB.DemoProtSchool()
        local fireId = school and EB.PROT_POTIONS[school]
        -- (y alguno solo con la pequeña, para ver «solo la pequeña»)
        local lesserId = school and EB.PROT_LESSER[school]
        if fireId and bag and how ~= "half" then
            bag[#bag + 1] = { id = (lesserId and #list % 5 == 0) and lesserId or fireId, n = 1 + #list % 4 }
        end
        local auras
        if fireId and not hasAddon and #list % 2 == 0 then
            auras = { byId = {}, byName = { DEMO_PROT_BUFF = true } }
        end
        EB.AddProtRow(rows, school, auras, function() return "DEMO_PROT_BUFF" end, bag, how == "offline", any)
        if how == "far" then for _, r in ipairs(rows) do if r.key == "PROT" then r.status = "unknown" end end end
        EB.ApplyOptional(rows)
        local p = { name = name, class = classFile, choice = choice, source = source, spec = spec, rows = rows, bag = bag,
            hasAddon = hasAddon, dead = how == "dead", offline = how == "offline", far = how == "far" }
        p.ok, p.total = EB.CountOk(rows)
        list[#list + 1] = p
    end
    return EB.SortRaid(list)
end

local original = EB.Slash
if not original then return end   -- (pruebas fuera del juego)
function EB.Slash(msg)
    local lower = (msg or ""):lower()
    local p = function(text) print("|cff66ccffElixirBoard|r " .. text) end
    local raidDemo = lower:match("^%s*raid%s+demo%s*(.-)%s*$") or lower:match("^%s*banda%s+demo%s*(.-)%s*$")
    if raidDemo then
        EB.raidDemo = (raidDemo ~= "off") or nil
        if not EB.raidDemo and ElixirBoardCharDB.raidSpecs then
            for _, d in ipairs(DEMO_RAID) do ElixirBoardCharDB.raidSpecs[d[1]] = nil end
        end
        p(EB.raidDemo and "raid demo on: fake raid in the leader panel. /eb raid demo off to go back" or "raid demo off")
        if EB.PaintRaidButton then EB.PaintRaidButton() end
        if EB.ShowRaid then EB.ShowRaid(EB.raidDemo and true or false) end
        return
    end
    local demo = lower:match("^%s*demo%s*(.-)%s*$")
    if demo then
        EB.fake = (demo ~= "off") or nil
        p(EB.fake and "demo on: everything carried and active (screenshots). /eb demo off to go back" or "demo off")
        if EB.fake and EB.Toggle then EB.Toggle(true) elseif EB.Refresh then EB.Refresh() end
        return
    end
    local args = lower:match("^%s*test%s*(.-)%s*$")
    if not args then return original(msg) end
    local test, ok = EB.ParseTest(args)
    if not ok then
        p("/eb test tank|melee|ranged|caster|healer [class] · /eb test off")
        return
    end
    EB.test = test
    p(test and ("TEST: " .. (L["ROLE_" .. test.role] or test.role) .. " (/eb test off)") or "test off")
    if test and EB.Toggle then EB.Toggle(true) elseif EB.Refresh then EB.Refresh() end
end

-- En /eb raid demo: la banda falsa, la corona sin ser líder y el anuncio solo en tu chat
local realRoster, realAllowed, realAnnounce = EB.RaidRoster, EB.RaidPanelAllowed, EB.AnnounceRaid
function EB.RaidRoster() if EB.raidDemo then return EB.DemoRaidRoster() end return realRoster() end
function EB.RaidPanelAllowed() if EB.raidDemo then return true end return realAllowed() end
function EB.AnnounceRaid()
    if not EB.raidDemo then return realAnnounce() end
    local lines = EB.AnnounceLines(EB.DemoRaidRoster())
    for _, line in ipairs(lines) do print("|cffff7f00[RAID demo]|r " .. line) end
end
