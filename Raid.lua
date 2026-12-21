-- Panel de banda: lógica (se prueba fuera del juego), mensajes entre addons y eventos.
-- Quien lleva ElixirBoard manda su especialización y el estado de sus filas (armas y bolsas
-- incluidas); a los demás se les leen los buffs visibles y se deduce la especialización.
local _, EB = ...
local L = EB.L

EB.COMM_PREFIX = "ElixirBoard"
local PROTO = "1"

---------------------------------------------------------------------------
-- Protección de la banda: en algunas bandas hace falta una poción de protección (Fuego en
-- Onyxia y Molten Core, Naturaleza en AQ40). Sale como columna aparte en el panel de banda
-- y como objeto de la fila Pociones en el panel de cada uno, solo dentro de esa banda.
-- ElixirBoardCharDB.raidProt: nil o "none" = ninguna, "FIRE" (Greater) o "FIRE:any" (también la pequeña).
---------------------------------------------------------------------------
EB.PROT_SCHOOLS = { "FIRE", "FROST", "NATURE", "SHADOW", "ARCANE" }
EB.PROT_POTIONS = { FIRE = 13457, FROST = 13456, NATURE = 13458, SHADOW = 13459, ARCANE = 13461 }
-- Las pequeñas (sin «Greater»; Arcano no tiene). Con «cualquiera» valen; con «Greater», no
-- cuentan, pero se ve que la lleva.
EB.PROT_LESSER = { FIRE = 6049, FROST = 6050, NATURE = 6052, SHADOW = 6048 }
-- La escuela que pide el líder: la elegida en el panel de banda u Opciones > Banda (sin Auto).
-- ElixirBoardCharDB.raidProt: "FIRE" (solo la Greater) o "FIRE:any" (también la pequeña).
-- Devuelve la escuela y si vale la pequeña.
function EB.RaidProtSchool()
    local choice = (ElixirBoardCharDB or {}).raidProt
    -- (sin Auto: sin elegir = ninguna; el líder elige la escuela antes de cada jefe)
    if choice == nil or choice == "none" then return nil end
    local school, any = choice:match("^(%u+)(:?a?n?y?)$")
    if not school or not EB.PROT_POTIONS[school] then return nil end
    return school, any == ":any" and EB.PROT_LESSER[school] ~= nil
end

-- Añade la fila PROT de un jugador: puesta (su buff), o en bolsas si lo manda su addon.
-- Sin addon y sin el buff: no se sabe (no cuenta). Va después de ApplyBag.
-- `any`: también vale la pequeña. Con solo la Greater pedida, quien lleva la pequeña falla,
-- pero su icono es el de la pequeña y `lesserOnly` lo dice en el tooltip.
function EB.AddProtRow(rows, school, auras, itemSpell, bag, offline, any)
    local id = school and EB.PROT_POTIONS[school]
    if not id then return rows end
    local lesser = EB.PROT_LESSER[school]
    local r = { key = "PROT", label = "PROT_" .. school, items = { id, lesser }, icon = id, stock = true }
    local function Worn(itemId)
        if not (auras and itemSpell and itemId) then return false end
        local name, spellId = itemSpell(itemId)
        return (spellId and auras.byId[spellId]) or (name and auras.byName[name]) or false
    end
    local function InBag(itemId)
        for _, b in ipairs(bag or {}) do if itemId and b.id == itemId and b.n > 0 then return true end end
        return false
    end
    -- (las dos pociones dan el mismo buff en algunos clientes: la Greater manda)
    if Worn(id) then
        r.status, r.worn = "active", true
    elseif bag and InBag(id) then
        r.status = "active"
    elseif lesser and (Worn(lesser) or InBag(lesser)) then
        r.icon = lesser
        r.worn = Worn(lesser) and true or nil
        if any then r.status = "active" else r.status, r.lesserOnly = "missing", true end
    elseif bag then
        r.status = "missing"
    else
        return rows   -- (sin addon y sin el buff: no se sabe; la celda sale con «-»)
    end
    if offline then r.status = "unknown" end
    rows[#rows + 1] = r
    return rows
end

---------------------------------------------------------------------------
-- Filas esenciales y resumen de un jugador
---------------------------------------------------------------------------

-- Filas esenciales de un rol: las del rol y las comunes, sin las opcionales (`optIn`).
-- Las mismas para todos, sin mirar las opciones de cada jugador.
-- `rule`: requisitos del líder para esa especialización (EB.RaidRule): una fila en "req" o
-- "info" entra aunque sea opcional; en "off", no se mira.
function EB.EssentialGroups(role, rule)
    local base = EB.ROLE_GROUPS[role] or {}
    local modes = rule and rule.rows or {}
    local set = {}
    for _, g in ipairs(EB.GROUPS) do
        local m = modes[g.key]
        if base[g.key] and (m == "req" or m == "info" or (m == nil and not EB.IsOptIn(g, role))) then set[g.key] = true end
    end
    return set
end

-- Icono de una fila: el que tiene puesto; si no, el primero que lleva encima (la Piedra de
-- salud aunque la fila empiece por la Dark Rune); si no, el recomendado para su especialización
local function RowIcon(row)
    local cells = row.cells or {}
    for _, c in ipairs(cells) do if c.active then return c.item.id end end
    for _, c in ipairs(cells) do if (c.count or 0) > 0 then return c.item.id end end
    local cell = cells[1]
    return cell and cell.item and cell.item.id or nil
end

-- Estado de las filas esenciales: { { key, label, status, icon }, ... }
-- status: "active" (puesto), "ready" (no puesto, pero lo lleva), "missing" o "unknown".
-- `remote`: otro jugador leído desde fuera; armas (no son auras) y pociones/piedras (las
-- bolsas no se ven) quedan "unknown".
-- Filas opcionales del rol (`optIn`: Zanza, alcohol, Tierras Devastadas...)
function EB.OptInGroups(role, rule)
    local base = EB.ROLE_GROUPS[role] or {}
    local modes = rule and rule.rows or {}
    local set = {}
    for _, g in ipairs(EB.GROUPS) do
        if base[g.key] and EB.IsOptIn(g, role) and modes[g.key] == nil then set[g.key] = true end
    end
    return set
end

function EB.Summarize(state, spec, remote, rule)
    local rows = EB.BuildBoard(state, EB.EssentialGroups(spec.role, rule), spec)
    -- Las opcionales solo si las lleva puestas: como información (columna Extras, nunca
    -- cuentan ni ponen ✗). Aparte, para no cambiar en qué fila sale cada objeto.
    for _, row in ipairs(EB.BuildBoard(state, EB.OptInGroups(spec.role, rule), spec)) do
        if row.status == "active" and not row.group.stock then rows[#rows + 1] = row end
    end
    local out = {}
    for _, row in ipairs(rows) do
        local status = row.status
        if remote and (row.group.weapon or row.group.stock) then status = "unknown" end
        local items, activeItem = {}, nil
        for _, c in ipairs(row.cells) do
            items[#items + 1] = c.item.id
            if c.active and not activeItem then activeItem = c.item.id end
        end
        -- (lo que pide el líder para esta especialización gana a lo de Data.lua y a la columna)
        local mode = rule and rule.rows and rule.rows[row.key]
        local optional = EB.IsRaidOptional(row.group, spec.role)
        if mode == "info" then optional = true elseif mode == "req" then optional = false end
        out[#out + 1] = { key = row.key, label = row.label or row.key, status = status, icon = RowIcon(row),
            buffSpell = row.buffSpell, items = items, stock = row.group.stock, weapon = row.group.weapon,
            raidOptional = optional or nil, ruleReq = (mode == "req") or nil,
            activeItem = (status == "active" and not row.buffSpell) and activeItem or nil }
    end
    return out
end

---------------------------------------------------------------------------
-- Requisitos por especialización (ventana de Requisitos, RequirementsUI.lua).
-- Solo cambian el check del panel de banda en el PC de quien los configura; no se mandan
-- a nadie. Por cuenta, en ElixirBoardDB.raidRules["<CLASE>:<spec>"] (spec como en el selector:
-- "2" o "2:TANK"), y solo lo que cambia respecto a lo de por defecto:
--   rows  = { [fila] = "req" | "info" | "off" }  (obligatoria, informativa, no se mira)
--   items = { [fila] = { [id] = true } }        (objetos que NO valen en esa fila)
---------------------------------------------------------------------------
function EB.RaidRuleKey(classFile, choice) return tostring(classFile) .. ":" .. tostring(choice) end
EB.raidRulesVersion = 0
function EB.RaidRule(classFile, choice)
    local rules = (ElixirBoardDB or {}).raidRules
    return rules and rules[EB.RaidRuleKey(classFile, choice)] or nil
end
-- Lo de por defecto de una fila: opcional → no se mira (sale en Extras si la lleva);
-- informativa (por Data.lua o porque su columna no es obligatoria) → info; si no, obligatoria
function EB.RaidRowDefault(g, role)
    if EB.IsOptIn(g, role) then return "off" end
    if EB.IsRaidOptional(g, role) or not EB.RaidRequired(EB.RaidCategory(g.key)) then return "info" end
    return "req"
end
function EB.RaidRowMode(rule, g, role)
    return (rule and rule.rows and rule.rows[g.key]) or EB.RaidRowDefault(g, role)
end
-- ¿Vale ese objeto en esa fila para esa especialización?
function EB.RaidRuleAccepts(rule, rowKey, id)
    local off = rule and rule.items and rule.items[rowKey]
    return not (off and id and off[id])
end
-- Cambiar una regla (desde Opciones > Requisitos). Lo que queda igual que por defecto no se guarda.
function EB.SetRaidRowMode(classFile, choice, g, role, mode)
    ElixirBoardDB = ElixirBoardDB or {}
    ElixirBoardDB.raidRules = ElixirBoardDB.raidRules or {}
    local key = EB.RaidRuleKey(classFile, choice)
    local rule = ElixirBoardDB.raidRules[key] or {}
    rule.rows = rule.rows or {}
    if mode == EB.RaidRowDefault(g, role) then mode = nil end
    rule.rows[g.key] = mode
    -- (fila combinada: «Agilidad + 2% crítico» manda también en la de 2% crítico, que va dentro)
    if g.merge and g.merge.classes[classFile] then rule.rows[g.merge.key] = mode end
    ElixirBoardDB.raidRules[key] = rule
    EB.CleanRaidRule(key)
end
function EB.SetRaidRuleItem(classFile, choice, rowKey, id, accepted)
    ElixirBoardDB = ElixirBoardDB or {}
    ElixirBoardDB.raidRules = ElixirBoardDB.raidRules or {}
    local key = EB.RaidRuleKey(classFile, choice)
    local rule = ElixirBoardDB.raidRules[key] or {}
    rule.items = rule.items or {}
    rule.items[rowKey] = rule.items[rowKey] or {}
    rule.items[rowKey][id] = (not accepted) or nil
    -- (si estaba quitada para toda la banda en Opciones > Banda, de antes, vuelve a valer)
    if accepted and ElixirBoardCharDB and ElixirBoardCharDB.raidItemsOff then ElixirBoardCharDB.raidItemsOff[id] = nil end
    ElixirBoardDB.raidRules[key] = rule
    EB.CleanRaidRule(key)
end
function EB.ResetRaidRule(classFile, choice)
    if ElixirBoardDB and ElixirBoardDB.raidRules then ElixirBoardDB.raidRules[EB.RaidRuleKey(classFile, choice)] = nil end
    EB.raidRulesVersion = EB.raidRulesVersion + 1
end
-- (sin tablas vacías: una especialización sin cambios no guarda nada)
function EB.CleanRaidRule(key)
    EB.raidRulesVersion = EB.raidRulesVersion + 1
    local rules = ElixirBoardDB and ElixirBoardDB.raidRules
    local rule = rules and rules[key]
    if not rule then return end
    for rowKey, set in pairs(rule.items or {}) do
        if next(set) == nil then rule.items[rowKey] = nil end
    end
    if rule.items and next(rule.items) == nil then rule.items = nil end
    if rule.rows and next(rule.rows) == nil then rule.rows = nil end
    if next(rule) == nil then rules[key] = nil end
end
-- ¿Tiene la especialización algún cambio? (para marcarla en Opciones)
function EB.HasRaidRule(classFile, choice) return EB.RaidRule(classFile, choice) ~= nil end

-- Lo que lleva puesto no vale para el líder: la fila falla y el tooltip dice cuál lleva.
-- Solo filas de buff con el objeto conocido (no armas: el encantamiento no dice cuál es;
-- pociones y piedras, en ApplyBag).
function EB.ApplyItemRules(rows, rule)
    if not (rule and rule.items) then return rows end
    for _, r in ipairs(rows) do
        if r.status == "active" and r.activeItem and not r.stock and not r.weapon
                and not EB.RaidRuleAccepts(rule, r.key, r.activeItem) then
            r.status, r.wrongItem, r.icon = "missing", r.activeItem, r.activeItem
        end
    end
    return rows
end

-- Qué exige el líder (Opciones > Banda). Cada columna puede ser obligatoria o informativa:
-- una informativa nunca pone ✗ ni cuenta; si no la lleva, "optional" (celda vacía).
-- Por defecto todo obligatorio menos Piedra (la piedra de salud depende de que haya brujo).
-- ElixirBoardCharDB.raidReq[columna] = true/false (nil = por defecto).
EB.RAID_REQUIRED_DEFAULT = { FLASK = true, ELIXIRS = true, WEAPON = true, FOOD = true, POTION = true, PROT = true, STONES = false, EXTRAS = false }
function EB.RaidRequired(cat)
    local v = ((ElixirBoardCharDB or {}).raidReq or {})[cat]
    if v == nil then v = EB.RAID_REQUIRED_DEFAULT[cat] end
    return v and true or false
end
-- `raidOptional` (en la fila de Data.lua): sale en el panel de cada uno, pero en el de banda
-- es informativa (Regeneración de maná...). Se acepta la fila o solo su clave
function EB.RaidRowRequired(r)
    if type(r) == "table" then
        if r.ruleReq then return true end
        if r.raidOptional then return false end
        r = r.key
    end
    return EB.RaidRequired(EB.RaidCategory(r))
end
-- Pociones y piedras que cuentan (ElixirBoardCharDB.raidItemsOff[id] = true: esa no vale)
function EB.RaidItemAccepted(id) return not ((ElixirBoardCharDB or {}).raidItemsOff or {})[id] end

function EB.ApplyOptional(rows)
    for _, r in ipairs(rows) do
        if not EB.RaidRowRequired(r) and (r.status == "missing" or r.status == "unknown") then r.status = "optional" end
    end
    return rows
end

-- Pociones y piedras con lo que manda su addon: cuenta solo si lleva alguna de las que el
-- líder acepta (y ese es el icono que se ve)
-- (`rule`: además, lo que acepta el líder para esa especialización)
function EB.ApplyBag(rows, bag, rule)
    if not bag then return rows end
    for _, r in ipairs(rows) do
        if r.stock then
            local inRow = {}
            for _, id in ipairs(r.items or {}) do inRow[id] = true end
            local found, wrong
            for _, b in ipairs(bag) do
                if inRow[b.id] and b.n > 0 then
                    if EB.RaidItemAccepted(b.id) and EB.RaidRuleAccepts(rule, r.key, b.id) then found = b.id break end
                    wrong = wrong or (not EB.RaidRuleAccepts(rule, r.key, b.id) and b.id) or nil
                end
            end
            if found then r.status, r.icon = "active", found
            elseif r.status ~= "unknown" or #bag > 0 then
                r.status = "missing"
                if wrong then r.wrongItem, r.icon = wrong, wrong end
            end
        end
    end
    return rows
end

-- Cuántas filas están bien y cuántas se conocen (ni las "unknown" ni las opcionales cuentan,
-- aunque las lleve)
function EB.CountOk(rows)
    local ok, total = 0, 0
    for _, r in ipairs(rows) do
        if r.status ~= "unknown" and r.status ~= "optional" and EB.RaidRowRequired(r) then
            total = total + 1
            if r.status == "active" then ok = ok + 1 end
        end
    end
    return ok, total
end

---------------------------------------------------------------------------
-- Especialización de quien no lleva el addon
---------------------------------------------------------------------------

-- Lo más habitual en banda por clase (árbol de EB.CLASS_TREES): el líder lo cambia con clic derecho
EB.RAID_DEFAULT_TREE = { WARRIOR = 2, PALADIN = 1, HUNTER = 2, ROGUE = 2, PRIEST = 2, SHAMAN = 3, MAGE = 3, WARLOCK = 3, DRUID = 3 }
-- Auras que delatan la especialización: Forma de las Sombras, Lechúcico, Oso, Oso temible, Gato
local AURA_HINTS = {
    { spell = 15473, class = "PRIEST", key = "3" },
    { spell = 24858, class = "DRUID",  key = "1" },
    { spell = 5487,  class = "DRUID",  key = "2:TANK" },
    { spell = 9634,  class = "DRUID",  key = "2:TANK" },
    { spell = 768,   class = "DRUID",  key = "2" },
}

local function ChoiceWithRole(classFile, wanted, avoid)
    for _, c in ipairs(EB.SpecChoices(classFile)) do
        if (wanted and c.role == wanted) or (avoid and not avoid[c.role]) then return c.key end
    end
end

-- Devuelve la clave de especialización ("<árbol>" o "<árbol>:<rol>") a partir de la clase,
-- los buffs que lleva y el rol de banda asignado (UnitGroupRolesAssigned: TANK/HEALER/DAMAGER)
function EB.GuessChoice(classFile, auras, assigned, spellName)
    for _, h in ipairs(AURA_HINTS) do
        if h.class == classFile and auras then
            local name = spellName and spellName(h.spell)
            if auras.byId[h.spell] or (name and auras.byName[name]) then return h.key end
        end
    end
    if assigned == "TANK" then
        local k = ChoiceWithRole(classFile, "TANK"); if k then return k end
    elseif assigned == "HEALER" then
        local k = ChoiceWithRole(classFile, "HEALER"); if k then return k end
    end
    local default = tostring(EB.RAID_DEFAULT_TREE[classFile] or 1)
    if assigned == "DAMAGER" then
        local spec = EB.SpecFromChoice(classFile, default)
        if spec and (spec.role == "HEALER" or spec.role == "TANK") then
            return ChoiceWithRole(classFile, nil, { HEALER = true, TANK = true }) or default
        end
    end
    return default
end

---------------------------------------------------------------------------
-- Mensajes entre addons
---------------------------------------------------------------------------
-- Estado: "S1|<especialización>|<o si lleva arma en la izquierda>|KEY=x<id>,KEY=x..."
-- x: a (puesto), A (puesto y lleva más), r (no puesto, lo lleva), m (no lo lleva)
-- <id>: el objeto que tiene puesto o lleva, solo si no es el primero de la fila (para que el
-- líder vea ese icono y no otro). Al final, "|id:n,id:n": pociones y piedras que lleva y cuántas.
local TO_CODE = { active = "a", ready = "r", missing = "m" }
local MAX_MSG = 250

function EB.EncodeStatus(choiceKey, offHand, rows, carries, bag)
    local parts = {}
    for _, r in ipairs(rows) do
        local c = TO_CODE[r.status]
        if c then
            if c == "a" and carries and carries[r.key] then c = "A" end
            local first = r.items and r.items[1]
            local id = (c ~= "m" and r.icon and r.icon ~= first) and tostring(r.icon) or ""
            parts[#parts + 1] = r.key .. "=" .. c .. id
        end
    end
    local head = "S" .. PROTO .. "|" .. tostring(choiceKey) .. "|" .. (offHand and "o" or "") .. "|" .. table.concat(parts, ",") .. "|"
    -- (lo que lleva, mientras quepa en un mensaje)
    local items = {}
    for _, b in ipairs(bag or {}) do
        local piece = b.id .. ":" .. math.min(b.n, 999)
        local len = #head + #table.concat(items, ",") + #piece + 1
        if len > MAX_MSG then break end
        items[#items + 1] = piece
    end
    return head .. table.concat(items, ",")
end

-- → { choice, offHand, rows = { [KEY] = "a"|"A"|"r"|"m" }, items = { [KEY] = id }, bag = { {id, n} } } o nil
function EB.DecodeStatus(msg)
    local proto, choice, flags, list, bagText = tostring(msg):match("^S(%d+)|([^|]*)|([^|]*)|([^|]*)|?(.*)$")
    if proto ~= PROTO or choice == "" then return nil end
    local data = { choice = choice, offHand = flags:find("o", 1, true) ~= nil, rows = {}, bag = {} }
    for id, n in (bagText or ""):gmatch("(%d+):(%d+)") do
        data.bag[#data.bag + 1] = { id = tonumber(id), n = tonumber(n) }
    end
    data.items = {}
    for key, code, id in list:gmatch("(%u+)=(%a)(%d*)") do
        data.rows[key] = code
        if id ~= "" then data.items[key] = tonumber(id) end
    end
    return data
end

-- Mi propio estado (lo que mando): mis filas esenciales con mi especialización real
function EB.MyStatus()
    local state = EB.DefaultState()
    local spec = EB.FilterSpec()
    spec.showBoss = nil
    local rows = EB.Summarize(state, spec, false)
    -- ¿Llevo más del que tengo puesto? (para que el líder sepa si puedo renovarlo)
    -- y qué pociones y piedras llevo (para que el líder lo vea al pasar el ratón)
    local carries, bag = {}, {}
    for _, row in ipairs(EB.BuildBoard(state, EB.EssentialGroups(spec.role), spec)) do
        for _, cell in ipairs(row.cells) do
            if cell.count and cell.count > 0 then
                carries[row.key] = true
                if row.group.stock then bag[#bag + 1] = { id = cell.item.id, n = cell.count } end
            end
        end
    end
    -- Y las pociones de protección que lleva (el líder decide cuál pide)
    local inBag = {}
    for _, b in ipairs(bag) do inBag[b.id] = true end
    for _, school in ipairs(EB.PROT_SCHOOLS) do
        for _, id in ipairs({ EB.PROT_POTIONS[school], EB.PROT_LESSER[school] }) do
            local n = not inBag[id] and state.count(id) or 0
            if n > 0 then bag[#bag + 1] = { id = id, n = n } end
        end
    end
    local c = EB.CurrentChoice()
    return EB.EncodeStatus(c and c.key or tostring(spec.tab or 1), spec.offHand, rows, carries, bag)
end

-- Junta lo leído desde fuera (`live`, buffs al momento) con lo que mandó su addon (`sent`):
-- las filas de buff mandan lo de ahora (puede haberse acabado); armas y pociones, lo mandado;
-- "lo lleva en las bolsas" solo lo sabe su addon. `far`: fuera de alcance (solo lo mandado).
local FROM_CODE = { a = "active", A = "active", r = "ready", m = "missing" }
function EB.MergeStatus(live, sent, far)
    if not sent then
        if far then for _, r in ipairs(live) do r.status = "unknown" end end
        return live
    end
    for _, r in ipairs(live) do
        local code = sent.rows[r.key]
        -- (el icono del que lleva, salvo que ahora se vea puesto otro)
        if sent.items and sent.items[r.key] and r.status ~= "active" then r.icon = sent.items[r.key] end
        if code then
            if far or r.status == "unknown" then
                r.status = FROM_CODE[code]
            elseif r.status == "missing" and (code == "r" or code == "A") then
                r.status = "ready"
            end
        elseif far then
            r.status = "unknown"
        end
    end
    return live
end

---------------------------------------------------------------------------
-- Anunciar en el chat de banda: una línea por fila con quién falta
---------------------------------------------------------------------------
-- `players`: { { name, rows }, ... } → líneas de texto (máx. 255 caracteres cada una)
function EB.AnnounceLines(players)
    local order, byKey = {}, {}
    for _, p in ipairs(players) do
        for _, r in ipairs(p.rows) do
            if r.status == "missing" or r.status == "ready" then
                local k = r.label
                if not byKey[k] then byKey[k] = {}; order[#order + 1] = k end
                table.insert(byKey[k], p.name)
            end
        end
    end
    local lines = {}
    for _, k in ipairs(order) do
        local label = L["G_" .. k]
        local line = "[ElixirBoard] " .. L.RAID_NO .. " " .. label .. ": " .. table.concat(byKey[k], ", ")
        if #line > 250 then line = line:sub(1, 247) .. "..." end
        lines[#lines + 1] = line
    end
    return lines
end

-- Sin el addon: solo las filas que se ven como buff (sin armas, pociones ni piedras)
function EB.VisibleOnly(rows)
    local out = {}
    for _, r in ipairs(rows) do
        if not (r.stock or r.weapon) then out[#out + 1] = r end
    end
    return out
end

-- Columnas del panel por tipo, iguales para todos: frasco, elixires (todos los de atributo),
-- arma (y mano izquierda), comida, pociones, piedra/runas y extras. Cada celda junta las
-- filas de ese tipo y enseña la peor (el detalle, al pasar el ratón).
EB.RAID_CATEGORIES = {
    { key = "FLASK",   label = "RAID_COL_FLASK",   iconGroup = "FLASK" },
    { key = "ELIXIRS", label = "RAID_COL_ELIXIRS", iconGroup = "SPELLPOWER" },
    { key = "WEAPON",  label = "RAID_COL_WEAPON",  iconGroup = "WEAPON" },
    { key = "FOOD",    label = "RAID_COL_FOOD",    iconGroup = "FOOD" },
    { key = "POTION",  label = "RAID_COL_POTION",  iconGroup = "POTION" },
    { key = "PROT",    label = "RAID_COL_PROT",    iconGroup = "POTION" },
    { key = "STONES",  label = "RAID_COL_STONES",  iconGroup = "STONES" },
    { key = "EXTRAS",  label = "RAID_COL_EXTRAS", iconGroup = "ZANZA" },
}
local CATEGORY_OF = { FLASK = "FLASK", WEAPON = "WEAPON", POISON = "WEAPON", FOOD = "FOOD", POTION = "POTION", STONES = "STONES", PROT = "PROT" }
for _, g in ipairs(EB.GROUPS) do
    if not CATEGORY_OF[g.key] then CATEGORY_OF[g.key] = g.optIn and "EXTRAS" or "ELIXIRS" end
end
function EB.RaidCategory(rowKey) return CATEGORY_OF[rowKey] or "ELIXIRS" end
-- Objetos que caben en una columna (para el «También lleva» del tooltip): los de sus filas en
-- Data.lua y los de las filas que ya tiene el jugador (la poción de protección)
function EB.RaidCategoryItems(cat, rows)
    local set = {}
    for _, g in ipairs(EB.GROUPS) do
        if EB.RaidCategory(g.key) == cat then
            for _, item in ipairs(g.items) do set[item.id] = true end
        end
    end
    for _, r in ipairs(rows or {}) do
        for _, id in ipairs(r.items or {}) do set[id] = true end
    end
    return set
end

-- Peor estado primero: falta, lo lleva sin usar, no se sabe, puesto
local WORST = { missing = 4, ready = 3, unknown = 2, active = 1, optional = 0 }

-- Celdas de un jugador: { [categoría] = { status, icon, buffSpell, rows = { filas } } }
function EB.RaidCells(p)
    local cells = {}
    for _, r in ipairs(p.rows) do
        local cat = EB.RaidCategory(r.key)
        local c = cells[cat]
        if not c then c = { rows = {}, cat = cat }; cells[cat] = c end
        c.rows[#c.rows + 1] = r
        if not c.status or WORST[r.status] > WORST[c.status] then
            c.status, c.icon, c.buffSpell = r.status, r.icon, r.buffSpell
        end
        if r.stock then c.stock = true end
    end
    return cells
end

-- Lo que le falta a un jugador, por columna y en su orden (para el tooltip de su nombre):
-- { { cat, rows = { fila, ... } }, ... } con solo las filas obligatorias que fallan
-- (falta, o la lleva en bolsas sin usar)
function EB.MissingSummary(p)
    local byCat = {}
    for _, r in ipairs(p.rows or {}) do
        if (r.status == "missing" or r.status == "ready") and EB.RaidRowRequired(r) then
            local cat = EB.RaidCategory(r.key)
            byCat[cat] = byCat[cat] or {}
            table.insert(byCat[cat], r)
        end
    end
    local out = {}
    for _, c in ipairs(EB.RAID_CATEGORIES) do
        if byCat[c.key] then out[#out + 1] = { cat = c.key, label = c.label, rows = byCat[c.key] } end
    end
    return out
end

-- Las categorías que tiene alguien de la banda, en su orden
function EB.RaidColumns(roster)
    local present = {}
    for _, p in ipairs(roster) do
        for _, r in ipairs(p.rows) do present[EB.RaidCategory(r.key)] = true end
    end
    local cols = {}
    for _, c in ipairs(EB.RAID_CATEGORIES) do
        if present[c.key] then cols[#cols + 1] = c end
    end
    return cols
end

-- Veredicto de un jugador, para la marca junto al nombre (como el ready check de MRT):
-- "ok" (lleva todo), "missing" (le falta algo), "unknown" (no hay datos de todo) o nil (desconectado)
function EB.RaidVerdict(p)
    if p.offline then return nil end
    local unknown = p.total == 0
    for _, r in ipairs(p.rows) do
        if r.status == "missing" or r.status == "ready" then return "missing" end
        if r.status == "unknown" then unknown = true end
    end
    return unknown and "unknown" or "ok"
end

-- Orden del panel: primero los que tienen más fallos; muertos y desconectados al final
-- (con 0/8 parecerían los peores); luego por nombre
function EB.SortRaid(list)
    table.sort(list, function(a, b)
        local oa, ob = (a.offline or a.dead) and 1 or 0, (b.offline or b.dead) and 1 or 0
        if oa ~= ob then return oa < ob end
        local ma, mb = a.total - a.ok, b.total - b.ok
        if ma ~= mb then return ma > mb end
        return a.name < b.name
    end)
    return list
end

---------------------------------------------------------------------------
-- En el juego
---------------------------------------------------------------------------
if not CreateFrame then return end

EB.raidData = {}   -- [nombre] = { choice, offHand, rows, time }

-- Nombre sin reino, igual para quien manda el mensaje ("Nombre-Reino") y para UnitName
-- (Ambiguate deja el reino a los de otro reino y entonces no casaban con la lista)
local function Short(name)
    if not name then return nil end
    return (name:gsub("%-.*$", ""))
end
EB.ShortName = Short

-- Canal del grupo: el de tu banda o grupo de siempre (RAID / PARTY) y, si solo estás en
-- un grupo de instancia (buscador), INSTANCE_CHAT: ahí RAID y PARTY no llegan
local function Channel()
    local home = rawget(_G, "LE_PARTY_CATEGORY_HOME") or 1
    local inst = rawget(_G, "LE_PARTY_CATEGORY_INSTANCE") or 2
    if IsInRaid and IsInRaid(home) then return "RAID" end
    if IsInGroup and IsInGroup(home) then return "PARTY" end
    if inst and IsInGroup and IsInGroup(inst) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
end
EB.RaidChannel = Channel

local function InCombat() return InCombatLockdown and InCombatLockdown() or false end

-- ¿Soy líder o asistente? (en grupo: el líder)
function EB.IsRaidLead()
    if not (IsInGroup and IsInGroup()) then return false end
    if UnitIsGroupLeader and UnitIsGroupLeader("player") then return true end
    return IsInRaid and IsInRaid() and UnitIsGroupAssistant and UnitIsGroupAssistant("player") or false
end
-- ¿Sale la corona del panel de banda? Opción activada (apagada por defecto) y estar en un
-- grupo o banda; no hace falta ser líder (/eb raid funciona siempre)
-- La corona sale sola al líder y a los asistentes de una banda; con la opción, a todos en grupo
function EB.RaidPanelAllowed()
    if not (IsInGroup and IsInGroup()) then return false end
    if (ElixirBoardCharDB or {}).raidPanel then return true end
    return (IsInRaid and IsInRaid() and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player"))) and true or false
end

-- Para /eb debug: qué se manda y de quién llega (¿hay más gente con el addon?)
EB.commStats = { sent = 0, got = {}, gotCount = 0 }
local function RegisterPrefix()
    if not (C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix) then return end
    if C_ChatInfo.IsAddonMessagePrefixRegistered and C_ChatInfo.IsAddonMessagePrefixRegistered(EB.COMM_PREFIX) then return end
    local ok, result = pcall(C_ChatInfo.RegisterAddonMessagePrefix, EB.COMM_PREFIX)
    EB.commStats.registered = ok and tostring(result) or ("error: " .. tostring(result))
end
EB.RegisterCommPrefix = RegisterPrefix

-- ¿Ha ido bien el envío? (según el cliente: true/nil, o 0 = Success en Enum.SendAddonMessageResult)
local function SendOk(ok, result)
    if not ok then return false end
    return result == nil or result == true or result == 0
end

local retryPending = false
local function Send(msg, channel)
    channel = channel or Channel()
    if not (channel and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    RegisterPrefix()   -- (por si otro addon o una recarga lo dejó sin registrar)
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, EB.COMM_PREFIX, msg, channel)
    EB.commStats.sent = EB.commStats.sent + 1
    EB.commStats.lastResult = (ok and tostring(result) or ("error: " .. tostring(result))) .. " " .. channel
    -- Si el cliente lo frena (demasiados mensajes seguidos), se reintenta una vez un poco después
    if not SendOk(ok, result) and not retryPending and C_Timer then
        retryPending = true
        C_Timer.After(3, function()
            retryPending = false
            pcall(C_ChatInfo.SendAddonMessage, EB.COMM_PREFIX, msg, Channel() or channel)
        end)
    end
end

-- Mandar mi estado: siempre que lleves el addon (sin opción: así el líder puede contar con
-- ello), solo a tu grupo y nunca en combate (se manda al salir)
local lastSent, sharePending = 0, false
function EB.ShareStatus(force)
    if InCombat() then sharePending = true return end
    local now = GetTime()
    if not force and now - lastSent < 5 then return end
    lastSent = now
    local ok, msg = pcall(EB.MyStatus)
    if ok and msg then Send(msg)
    else
        -- (si falla al montar mi estado no se manda nada: que /eb debug lo diga)
        EB.lastError = "MyStatus: " .. tostring(msg)
        EB.commStats.statusError = EB.lastError
    end
end

-- Pedir a la banda su estado (al abrir el panel o al pulsar Actualizar)
function EB.RequestRaidStatus()
    Send("Q" .. PROTO)
    EB.ShareStatus(true)
end

-- Unidades del grupo: raid1..40 o player + party1..4
function EB.GroupUnits()
    local units = {}
    if IsInRaid and IsInRaid() then
        for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do units[#units + 1] = "raid" .. i end
    else
        units[1] = "player"
        for i = 1, 4 do if UnitExists("party" .. i) then units[#units + 1] = "party" .. i end end
    end
    return units
end

-- Especialización elegida a mano por el líder para un jugador (ElixirBoardCharDB.raidSpecs)
function EB.SetRaidSpec(name, key)
    ElixirBoardCharDB.raidSpecs = ElixirBoardCharDB.raidSpecs or {}
    ElixirBoardCharDB.raidSpecs[name] = key
    if EB.RefreshRaid then EB.RefreshRaid() end
end

-- Lista de jugadores para el panel: { name, unit, class, choice, source, rows, ok, total, offline, dead, far }
-- source: "addon" (lo mandó su ElixirBoard), "manual" (elegida por el líder), "guess"
-- Rendimiento: cada jugador se recalcula solo si cambió algo (sus buffs, lo que mandó, su
-- spec, si murió...); si no, se reutiliza. Mi propio estado, como mucho cada 5 s.
local rosterCache = {}
local myCache, myCacheAt = nil, -100
local function MyStatusCached()
    local now = GetTime()
    if not myCache or now - myCacheAt > 5 then myCache, myCacheAt = EB.DecodeStatus(EB.MyStatus()), now end
    return myCache
end
local function AuraSig(auras)
    local n, sum = 0, 0
    for id in pairs(auras.byId) do n = n + 1; sum = sum + id end
    return n .. ":" .. sum
end

-- (lo que exige el líder también entra en la firma: cambiar una opción lo recalcula todo)
local function SettingsSig()
    local db = ElixirBoardCharDB or {}
    local parts = {}
    for k, v in pairs(db.raidReq or {}) do parts[#parts + 1] = k .. tostring(v) end
    for k, v in pairs(db.raidItemsOff or {}) do parts[#parts + 1] = k .. tostring(v) end
    table.sort(parts)
    parts[#parts + 1] = "prot" .. tostring((ElixirBoardCharDB or {}).raidProt)
    parts[#parts + 1] = "rules" .. tostring(EB.raidRulesVersion)
    return table.concat(parts, ",")
end

function EB.RaidRoster()
    local list = {}
    local settingsSig = SettingsSig()
    local protSchool, protAny = EB.RaidProtSchool()
    local overrides = (ElixirBoardCharDB or {}).raidSpecs or {}
    for _, unit in ipairs(EB.GroupUnits()) do
        local name = Short(UnitName(unit))
        local _, classFile = UnitClass(unit)
        if name and classFile and EB.CLASS_TREES[classFile] then
            local p = { name = name, unit = unit, class = classFile }
            p.offline = UnitIsConnected and not UnitIsConnected(unit)
            p.dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)
            p.far = not (UnitIsVisible and UnitIsVisible(unit))
            local sent = EB.raidData[name]
            if UnitIsUnit and UnitIsUnit(unit, "player") then sent = MyStatusCached() end
            local auras = EB.ReadAuras(unit)
            local assigned = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
            local sig = table.concat({ classFile, settingsSig, tostring(overrides[name]), tostring(sent), tostring(sent and sent.time),
                tostring(p.offline), tostring(p.dead), tostring(p.far), tostring(assigned), AuraSig(auras) }, "|")
            local cached = rosterCache[name]
            if cached and cached.sig == sig then
                cached.unit = unit
                list[#list + 1] = cached
            else
                -- (con el addon la spec llega exacta: no se puede cambiar a mano)
                if sent then p.choice, p.source = sent.choice, "addon"
                elseif overrides[name] then p.choice, p.source = overrides[name], "manual"
                else p.choice, p.source = EB.GuessChoice(classFile, auras, assigned, EB.API_SpellName), "guess" end
                local spec = EB.SpecFromChoice(classFile, p.choice) or EB.Spec(classFile, 1)
                spec.offHand = sent and sent.offHand or false
                p.spec = spec
                local state = { count = function() return 0 end, itemSpell = EB.API_ItemSpell, spellName = EB.API_SpellName,
                    itemName = EB.API_ItemName, auras = auras, weapon = {}, now = GetTime() }
                -- (requisitos del líder para esa especialización; solo en la copia de desarrollo)
                local rule = EB.RaidRule(classFile, p.choice)
                p.rows = EB.MergeStatus(EB.Summarize(state, spec, true, rule), sent, p.far or p.offline)
                if p.offline then for _, r in ipairs(p.rows) do r.status = "unknown" end end
                -- Sin el addon, armas y bolsas no se ven: esas filas no salen (no «?»)
                if not sent then p.rows = EB.VisibleOnly(p.rows) end
                EB.ApplyBag(p.rows, sent and sent.bag, rule)
                EB.ApplyItemRules(p.rows, rule)
                EB.AddProtRow(p.rows, protSchool, auras, EB.API_ItemSpell, sent and sent.bag, p.offline, protAny)
                EB.ApplyOptional(p.rows)
                p.bag = sent and sent.bag or nil
                p.ok, p.total = EB.CountOk(p.rows)
                p.hasAddon = sent ~= nil
                p.sig = sig
                rosterCache[name] = p
                list[#list + 1] = p
            end
        end
    end
    return EB.SortRaid(list)
end

function EB.AnnounceRaid()
    local channel = Channel()
    if not channel then return end
    local players = {}
    for _, p in ipairs(EB.RaidRoster()) do
        if not p.offline then players[#players + 1] = p end
    end
    local lines = EB.AnnounceLines(players)
    if #lines == 0 then lines[1] = "[ElixirBoard] " .. L.RAID_ALL_OK end
    for i, line in ipairs(lines) do
        -- (una por medio segundo, para no saturar el chat)
        C_Timer.After((i - 1) * 0.5, function() SendChatMessage(line, channel) end)
    end
end

-- Repintar el panel de banda una vez aunque lleguen 40 mensajes seguidos (y nunca con el
-- panel cerrado ni en combate: RefreshRaid lo mira)
local refreshPending = false
function EB.RequestRaidRefresh()
    if refreshPending or not EB.RefreshRaid then return end
    refreshPending = true
    C_Timer.After(0.5, function()
        refreshPending = false
        EB.RefreshRaid()
    end)
end

local comm = CreateFrame("Frame")
RegisterPrefix()
comm:RegisterEvent("CHAT_MSG_ADDON")
comm:RegisterEvent("READY_CHECK")
comm:RegisterEvent("PLAYER_REGEN_ENABLED")
comm:RegisterEvent("GROUP_ROSTER_UPDATE")
pcall(comm.RegisterEvent, comm, "PARTY_LEADER_CHANGED")
pcall(comm.RegisterEvent, comm, "GROUP_JOINED")
comm:RegisterEvent("PLAYER_ENTERING_WORLD")
comm:SetScript("OnEvent", function(_, event, prefix, msg, _, sender)
    if event == "CHAT_MSG_ADDON" then
        if prefix ~= EB.COMM_PREFIX then return end
        local name = Short(sender)
        if name then
            local st = EB.commStats
            if not st.got[name] then st.gotCount = st.gotCount + 1 end
            st.got[name] = msg:sub(1, 2)
        end
        if msg:sub(1, 1) == "Q" then
            -- (cada uno contesta con un pequeño retraso al azar: no todos a la vez)
            -- (forzado: si acabas de mandarlo por otra cosa, el que pregunta igual lo necesita)
            C_Timer.After(math.random() * 2, function() EB.ShareStatus(true) end)
        elseif msg:sub(1, 1) == "S" then
            local data = EB.DecodeStatus(msg)
            if data and name then
                data.time = GetTime()
                EB.raidData[name] = data
                EB.RequestRaidRefresh()
            end
        end
    elseif event == "READY_CHECK" then
        -- Todos mandan su estado; quien tenga el panel activado lo ve abrirse
        C_Timer.After(math.random() * 1.5, function() EB.ShareStatus(true) end)
        local db = ElixirBoardCharDB or {}
        -- (sin pedir estado: con el ready check ya lo manda todo el mundo)
        if EB.RaidPanelAllowed() and not db.raidNoReadyCheck and EB.ShowRaid then EB.ShowRaid(true, true) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if sharePending then sharePending = false EB.ShareStatus(true) end
        if EB.PaintRaidButton then EB.PaintRaidButton() end
        EB.RequestRaidRefresh()
    elseif event == "GROUP_JOINED" or event == "PLAYER_ENTERING_WORLD" then
        -- Al entrar en un grupo, o al entrar al juego / a una instancia ya en grupo: mando mi
        -- estado sin esperar a que alguien abra el panel (un poco después y al azar)
        RegisterPrefix()
        if IsInGroup and IsInGroup() and C_Timer then
            C_Timer.After(5 + math.random() * 5, function() EB.ShareStatus() end)
        end
    elseif event == "GROUP_ROSTER_UPDATE" or event == "PARTY_LEADER_CHANGED" then
        -- (en combate nada: se pone al día al salir)
        if InCombat() then return end
        EB.RequestRaidRefresh()
        if EB.PaintRaidButton then EB.PaintRaidButton() end
    end
end)
