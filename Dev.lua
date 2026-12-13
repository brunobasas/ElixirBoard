-- Herramientas de desarrollo: solo en la copia local. No se publica (.pkgmeta lo ignora y
-- su línea del .toc va dentro de #@do-not-package@). El addon funciona igual sin este archivo.
--
-- /eb test <rol> [clase]: ver el panel de otro rol o clase (no se guarda; /eb test off vuelve).
--   Roles: tank, melee, ranged, caster, healer. Clase opcional: warrior, rogue, mage... o en español.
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
    if not t then return nil end
    local s = (L["ROLE_" .. t.role] or t.role)
    if t.class then s = s .. " · " .. ((LOCALIZED_CLASS_NAMES_MALE or {})[t.class] or t.class) end
    return "TEST: " .. s
end

if not SlashCmdList then return end   -- (pruebas fuera del juego)
local original = SlashCmdList.ELIXIRBOARD
SlashCmdList.ELIXIRBOARD = function(msg)
    local args = (msg or ""):lower():match("^%s*test%s*(.-)%s*$")
    if not args then return original(msg) end
    local p = function(text) print("|cff66ccffElixirBoard|r " .. text) end
    local test, ok = EB.ParseTest(args)
    if not ok then
        p("/eb test tank|melee|ranged|caster|healer [class] · /eb test off")
        return
    end
    EB.test = test
    p(test and (EB.TestLabel() .. " (/eb test off)") or "test off")
    if test and EB.Toggle then EB.Toggle(true) elseif EB.Refresh then EB.Refresh() end
end
