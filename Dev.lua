-- Herramientas de desarrollo: solo en la copia local. No se publica (.pkgmeta lo ignora y
-- su línea del .toc va dentro de #@do-not-package@). El addon funciona igual sin este archivo.
--
-- /eb test <rol> [clase]: ver el panel de otro rol o clase (no se guarda; /eb test off vuelve).
--   Roles: tank, melee, ranged, caster, healer. Clase opcional: warrior, rogue, mage... o en español.
-- /eb demo: para capturas. Finge que llevas de todo y que tienes puesto el mejor de cada fila
--   (✓, borde verde y cuenta atrás), sin aviso naranja. /eb demo off lo quita. Se puede juntar
--   con /eb test. Solo cambia lo que se pinta: no toca tus bolsas, buffs ni opciones.
local _, EB = ...
local L = EB.L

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

if not SlashCmdList then return end   -- (pruebas fuera del juego)
local original = SlashCmdList.ELIXIRBOARD
SlashCmdList.ELIXIRBOARD = function(msg)
    local lower = (msg or ""):lower()
    local p = function(text) print("|cff66ccffElixirBoard|r " .. text) end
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
