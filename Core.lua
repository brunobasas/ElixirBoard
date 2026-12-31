-- Lógica: rol por talentos, buffs activos, qué tienes y qué choca. Sin marcos: se prueba fuera del juego.
local _, EB = ...
local L = EB.L

---------------------------------------------------------------------------
-- Rol
---------------------------------------------------------------------------

-- Info de un árbol de talentos: puntos, fondo (p. ej. "PriestShadow") y nombre.
-- Forever (1.60+) quitó GetTalentTabInfo: se usa C_SpecializationInfo.GetSpecializationInfo
-- (specId, name, description, icon, role, primaryStat, pointsSpent, background, ...).
local function TabInfo(tab)
    local CSI = C_SpecializationInfo
    if CSI and CSI.GetSpecializationInfo then
        local ok, _, name, _, _, _, _, points, bg = pcall(CSI.GetSpecializationInfo, tab)
        if ok and (points ~= nil or bg ~= nil or name ~= nil) then
            return tonumber(points), type(bg) == "string" and bg or nil, type(name) == "string" and name or nil
        end
    end
end
EB.TabInfo = TabInfo

-- Rango de un talento (nil = no existe)
local function TalentRank(tab, i)
    local CSI = C_SpecializationInfo
    if CSI and CSI.GetTalentInfo then
        local ok, r = pcall(CSI.GetTalentInfo, { specializationIndex = tab, talentIndex = i })
        if ok then
            if type(r) ~= "table" then return nil end
            return tonumber(r.rank) or 0
        end
    end
    return nil
end

-- Puntos gastados en un árbol. Si la API no los da, se suman los rangos de cada talento.
function EB.TabPoints(tab)
    local points = TabInfo(tab)
    if points and points > 0 then return points end
    local total = 0
    for i = 1, 40 do
        local rank = TalentRank(tab, i)
        if rank == nil then break end
        total = total + rank
    end
    return math.max(total, points or 0)
end

-- Árbol del juego (posición tab) → árbol de EB.CLASS_TREES, por el nombre de su fondo.
-- Si el cliente los ordena distinto, el rol sigue siendo el bueno.
local TREE_BG = {
    WARRIOR = { "Arms", "Fury", "Protection" },
    PALADIN = { "Holy", "Protection", "Combat" },
    HUNTER  = { "BeastMastery", "Marksmanship", "Survival" },
    ROGUE   = { "Assassination", "Combat", "Subtlety" },
    PRIEST  = { "Discipline", "Holy", "Shadow" },
    SHAMAN  = { "ElementalCombat", "EnhancedCombat", "Restoration" },
    MAGE    = { "Arcane", "Fire", "Frost" },
    WARLOCK = { "Curses", "Summoning", "Destruction" },
    DRUID   = { "Balance", "FeralCombat", "Restoration" },
}
function EB.TreeOf(classFile, tab, bgOf)
    local bg = bgOf and bgOf(tab) or select(2, TabInfo(tab))
    local names = TREE_BG[classFile]
    if type(bg) == "string" and names then
        for i, n in ipairs(names) do
            if bg:lower():sub(-#n) == n:lower() then return i end
        end
    end
    return tab
end

-- Talentos con hechizo propio de cada árbol (rango 1). Si la API de talentos no da puntos,
-- el árbol se deduce de cuáles conoces: Mind Flay/Shadowform = sombras, aunque estés muerto.
EB.TREE_SPELLS = {
    PRIEST  = { { 14751, 10060 }, { 15237, 724, 20711 }, { 15407, 15487, 15286, 15473 } },
    DRUID   = { { 5570, 24858 }, { 16979, 17007 }, { 17116, 18562 } },
    SHAMAN  = { { 16166 }, { 17364 }, { 16188, 16190 } },
    PALADIN = { { 20216, 20473 }, { 20911, 20925 }, { 20375, 20066 } },
    WARRIOR = { { 12292, 12294 }, { 12328, 23881 }, { 12975, 12809, 23922 } },
    MAGE    = { { 12043, 12042 }, { 11366, 11113, 11129 }, { 11958, 11426 } },
    WARLOCK = { { 18288, 18265, 18220 }, { 18708, 19028 }, { 17877, 17962 } },
}
function EB.KnowsSpell(id)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, r = pcall(C_SpellBook.IsSpellKnown, id)
        return ok and r or false
    end
    -- (respaldo si el cliente no trae C_SpellBook: IsPlayerSpell, obsoleta en la API moderna)
    if IsPlayerSpell then local ok, r = pcall(IsPlayerSpell, id) if ok and r then return true end end
    return false
end
function EB.TreeBySpells(classFile)
    local best, bestN = nil, 0
    for t, ids in ipairs(EB.TREE_SPELLS[classFile] or {}) do
        local n = 0
        for _, id in ipairs(ids) do if EB.KnowsSpell(id) then n = n + 1 end end
        if n > bestN then best, bestN = t, n end
    end
    return best
end

-- Devuelve el rol del árbol con más puntos y ese árbol. Sin puntos legibles: por los talentos
-- con hechizo, la Forma de las Sombras, el último árbol detectado o, si no, el primero.
function EB.DetectRole(classFile, pointsOf, bgOf)
    local trees = EB.CLASS_TREES[classFile]
    if not trees then return "MELEE", nil end
    local real = not pointsOf
    pointsOf = pointsOf or EB.TabPoints
    local best, bestPoints = 1, -1
    for tab = 1, 3 do
        local p = pointsOf(tab) or 0
        if p > bestPoints then best, bestPoints = tab, p end
    end
    local db = real and ElixirBoardCharDB
    if bestPoints <= 0 then
        if not real then return trees[1], nil end
        local tree = EB.TreeBySpells(classFile)
        if not tree and classFile == "PRIEST" and EB.HasShadowform and EB.HasShadowform() then tree = 3 end
        if tree then
            if db then db.lastTree = tree end
            return trees[tree], tree
        end
        local last = db and tonumber(db.lastTree)
        if last and trees[last] then return trees[last], last end
        return trees[1], nil
    end
    local tree = (real or bgOf) and EB.TreeOf(classFile, best, bgOf) or best
    if db then db.lastTree = tree end
    return trees[tree], tree
end

-- Especialización: { class, tab, role, schools }. `tab` nil = sin talentos (primer árbol).
function EB.Spec(classFile, tab)
    local trees = EB.CLASS_TREES[classFile]
    if not trees then return { class = classFile, role = "MELEE", schools = {} } end
    local t = tab or 1
    local schools = EB.CLASS_SCHOOLS[classFile] and EB.CLASS_SCHOOLS[classFile][t] or {}
    return { class = classFile, tab = t, role = trees[t], schools = schools }
end

-- La del jugador por talentos (la del árbol con más puntos)
function EB.DetectSpec(classFile, pointsOf)
    local _, tab = EB.DetectRole(classFile, pointsOf)
    return EB.Spec(classFile, tab)
end

-- Nombre de un árbol: el del juego (ya traducido) o el del rol si no se puede leer.
function EB.SpecName(spec)
    if spec.tab then
        local _, _, name = TabInfo(spec.tab)
        if name and name ~= "" then return name end
    end
    return L["ROLE_" .. spec.role]
end

---------------------------------------------------------------------------
-- Estado del juego (se puede sustituir en las pruebas)
---------------------------------------------------------------------------

-- Forever usa el cliente moderno: muchas funciones viven en C_Item, C_Spell y C_UnitAuras
-- y las antiguas pueden no existir. Cada llamada prueba la nueva y luego la antigua, sin romper.
local function Safe(fn, ...)
    if not fn then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end

local CItem = C_Item or {}
local CSpell = C_Spell or {}
local CAuras = C_UnitAuras or {}

-- Con cargas: 2 aceites de 5 cargas cuentan 10 (lo que no tiene cargas cuenta igual)
function EB.API_ItemCount(id)
    return Safe(CItem.GetItemCount, id, false, true) or 0
end
function EB.API_ItemName(id)
    return Safe(CItem.GetItemNameByID, id) or (Safe(CItem.GetItemInfo, id))
end
function EB.API_ItemIcon(id)
    return Safe(CItem.GetItemIconByID, id)
end
function EB.API_ItemSpell(id)
    return Safe(CItem.GetItemSpell, id)
end
function EB.API_SpellIcon(id)
    return Safe(CSpell.GetSpellTexture, id)
end
function EB.API_SpellName(id)
    return Safe(CSpell.GetSpellName, id)
end

local spellCache = {}
local function DefaultItemSpell(itemID)
    local c = spellCache[itemID]
    if c then return c[1], c[2] end
    local name, id = EB.API_ItemSpell(itemID)
    if name or id then spellCache[itemID] = { name, id } end   -- solo cachear si el objeto ya cargó
    return name, id
end

-- Buff número i del jugador (u otra unidad: panel de banda) como { name, spellId, expires, duration }
-- (C_UnitAuras: Forever no tiene UnitBuff)
local function BuffAt(i, unit)
    if CAuras.GetBuffDataByIndex then
        local ok, d = pcall(CAuras.GetBuffDataByIndex, unit or "player", i)
        if not ok or not d then return nil end
        return { name = d.name, spellId = d.spellId, expires = d.expirationTime, duration = d.duration }
    end
    return nil
end

function EB.HasShadowform()
    local name = EB.API_SpellName(15473)
    for i = 1, 40 do
        local aura = BuffAt(i)
        if not aura then return false end
        if aura.spellId == 15473 or (name and aura.name == name) then return true end
    end
    return false
end

-- Lee los buffs del jugador (o de `unit`): { byId = {[spellId] = aura}, byName = {[name] = aura} }.
function EB.ReadAuras(unit)
    local auras = { byId = {}, byName = {} }
    for i = 1, 40 do
        local aura = BuffAt(i, unit)
        if not aura then break end
        if aura.spellId then auras.byId[aura.spellId] = aura end
        if aura.name then auras.byName[aura.name] = aura end
    end
    return auras
end

-- Encantamientos temporales del arma (aceites, piedras, venenos): no son auras.
-- { main = segundos que quedan o nil, off = ... }
function EB.ReadWeapon()
    if not GetWeaponEnchantInfo then return {} end
    local ok, hasMain, mainMs, _, mainId, hasOff, offMs, _, offId = pcall(GetWeaponEnchantInfo)
    if not ok then return {} end
    -- (`mainId`/`offId`: el encantamiento; la Piedra de fuego o Viento furioso no son un aceite)
    return { main = hasMain and (mainMs or 0) / 1000 or nil, off = hasOff and (offMs or 0) / 1000 or nil,
             mainId = hasMain and mainId or nil, offId = hasOff and offId or nil }
end

function EB.DefaultState()
    return {
        weapon = EB.ReadWeapon(),
        count = EB.API_ItemCount,
        itemSpell = DefaultItemSpell,
        spellName = EB.API_SpellName,
        itemName = EB.API_ItemName,
        auras = EB.ReadAuras(),
        now = GetTime and GetTime() or 0,
    }
end

---------------------------------------------------------------------------
-- Tablero
---------------------------------------------------------------------------

local function ItemIDs(item)
    local ids = { item.id }
    if item.alt then for _, a in ipairs(item.alt) do ids[#ids + 1] = a end end
    return ids
end

local function FindAura(auras, name, id)
    if id and auras.byId[id] then return auras.byId[id] end
    if name and auras.byName[name] then return auras.byName[name] end
end

-- Aura activa de un objeto (cualquiera de sus IDs), o nil.
local function ItemAura(item, state)
    for _, id in ipairs(ItemIDs(item)) do
        local name, spellId = state.itemSpell(id)
        local aura = FindAura(state.auras, name, spellId)
        -- (comida: el buff no es el hechizo de comer, se llama como el plato)
        if not aura and item.food then aura = FindAura(state.auras, state.itemName(id)) end
        if aura then return aura end
    end
end

local function ItemCount(item, state)
    local n = 0
    for _, id in ipairs(ItemIDs(item)) do n = n + (state.count(id) or 0) end
    return n
end

function EB.ItemLabel(item, state)
    for _, id in ipairs(ItemIDs(item)) do
        local name = state.itemName(id)
        if name then return name end
    end
    return "item:" .. item.id
end

-- Qué ocupa cada grupo: { [groupKey] = { item = entry, aura = aura } o { ext = nombre, aura = aura } }.
function EB.Occupants(state)
    local occ = {}
    for _, g in ipairs(EB.GROUPS) do
        if g.weapon then
            local left = (state.weapon or {})[g.weapon]
            if left then
                occ[g.key] = { ext = L["WEAPON_" .. g.weapon:upper()], aura = { expires = (state.now or 0) + left } }
                local imbue = EB.CLASS_IMBUES and EB.CLASS_IMBUES[(state.weapon or {})[g.weapon .. "Id"] or false]
                if imbue then
                    occ[g.key].imbue = imbue
                    occ[g.key].ext = state.spellName(imbue) or occ[g.key].ext
                end
            end
        end
        for _, item in ipairs(g.items) do
            local aura = not occ[g.key] and ItemAura(item, state)
            if aura then occ[g.key] = { item = item, aura = aura } end
        end
        if not occ[g.key] and g.ext then
            for _, spellId in ipairs(g.ext) do
                local aura = FindAura(state.auras, state.spellName(spellId), spellId)
                if aura then occ[g.key] = { ext = aura.name, aura = aura } break end
            end
        end
    end
    return occ
end

local function OccupantLabel(o, state)
    return o.ext or EB.ItemLabel(o.item, state)
end

-- Lista de RankedBoost de la clase y el rol (Data.lua EB.KITS), con `set` para buscar
local kitCache = {}
function EB.KitOf(spec)
    local list = spec.class and EB.KITS[spec.class] and EB.KITS[spec.class][spec.role]
    if not list then return nil end
    if not kitCache[list] then
        local kit = { set = {} }
        for i, item in ipairs(list) do kit[i] = item; kit.set[item] = true end
        kitCache[list] = kit
    end
    return kitCache[list]
end

-- ¿Usa maná? Guerrero y pícaro nunca; el druida tampoco en oso o gato (rol tanque o melee)
function EB.UsesMana(spec)
    if spec.class == "WARRIOR" or spec.class == "ROGUE" then return false end
    if spec.class == "DRUID" and (spec.role == "MELEE" or spec.role == "TANK") then return false end
    return true
end

-- ¿Sale este objeto para esta especialización? (sin `spec`: todos)
function EB.ItemFits(item, spec, groupKey)
    if item.extra then return false end   -- (de rango menor: solo si lo añades en Mi panel)
    if not spec then return true end
    if item.boss and not spec.showBoss then return false end
    if item.engineer and not spec.engineer then return false end
    if item.edge and spec.weaponKind and item.edge ~= spec.weaponKind then return false end
    if item.staff and spec.staff == false then return false end   -- (imbuir de mago: solo en bastón)
    if item.roles and not item.roles[spec.role] then
        local extra = false
        for _, a in ipairs(item.alsoFor or {}) do
            if a.class == spec.class and a.role == spec.role and (not a.group or a.group == groupKey) then extra = true end
        end
        if not extra then return false end
    end
    if item.classes and not item.classes[spec.class] then return false end
    for _, n in ipairs(item.notFor or {}) do
        if n.class == spec.class and n.role == spec.role then return false end
    end
    if item.noClasses and item.noClasses[spec.class] then return false end
    if item.mana and not EB.UsesMana(spec) then return false end
    if item.schools then
        for school in pairs(item.schools) do
            if spec.schools and spec.schools[school] then return true end
        end
        return false
    end
    return true
end

-- ¿Se puede añadir a mano en Mi panel aunque no sea de tu especialización? Solo lo que de
-- verdad no puedes usar queda fuera: otra clase (venenos), otro tipo de arma, sin maná,
-- sin Ingeniería, situacional sin activar o lo que aún no existe en el juego.
function EB.ItemCanAdd(item, spec)
    if not spec then return true end
    if item.notYet then return false end
    if item.boss and not spec.showBoss then return false end
    if item.engineer and not spec.engineer then return false end
    if item.edge and spec.weaponKind and item.edge ~= spec.weaponKind then return false end
    if item.staff and spec.staff == false then return false end
    -- (`classLock`: solo esa clase puede usarlo, como los venenos; el resto de `classes` es
    -- qué le conviene a cada clase, y en Mi panel se puede saltar)
    if item.classLock and item.classes and not item.classes[spec.class] then return false end
    if item.mana and not EB.UsesMana(spec) then return false end
    return true
end

function EB.GroupFits(g, spec)
    if not spec then return true end
    if g.needsOffHand and not spec.offHand then return false end
    if g.dev and not EB.devBuild then return false end
    if g.classes and not g.classes[spec.class] then return false end
    if g.noClasses and g.noClasses[spec.class] then return false end
    return true
end

-- Filas del tablero. `visible`: conjunto de claves de grupo a mostrar (nil = todas).
-- `spec`: especialización (solo salen sus objetos; una fila sin ninguno no sale).
-- Cada fila: { key, status = "active"|"ready"|"missing", active = texto, buffSpell = id del buff de clase, cells = {...} }
-- Cada celda: { item, count, active = aura|nil, clashes = { textos } }
-- `hideMissing`: sin los objetos que no llevas (salvo el activo); la fila sigue saliendo.
-- Las celdas van de mejor a peor: las `best` de tu rol delante y luego el orden de Data.lua.
local WEAPON_GROUPS = {}
for _, g in ipairs(EB.GROUPS) do if g.weapon then WEAPON_GROUPS[g.key] = true end end

-- `my`: lo que cambiaste en Mi panel para esta especialización (EB.MyRule):
-- `items`: lo quitado, por fila; un objeto quitado no sale en ninguna fila (tampoco salta a
-- la siguiente en la que encaja). `added`: objetos de la fila que tu especialización no ve
-- pero tú pusiste (solo los que el addon ya tiene en esa fila; con eso sale también una fila
-- de otro rol, la de Fuerza para un lanzador). `rows`: filas encendidas o apagadas a mano.
function EB.BuildBoard(state, visible, spec, hideMissing, my)
    local itemsOff = my and my.items
    local added = my and my.added
    local base = my and spec and EB.ROLE_GROUPS[spec.role]
    local occ = EB.Occupants(state)
    local rows = {}
    -- Un objeto solo sale en una fila: la primera en la que encaja (el Mongoose, que ocupa
    -- Agilidad y Crítico, sale en Agilidad; Crítico queda con ✓ si está puesto)
    local shownIn = {}
    local byKey, mergedAway = {}, {}
    for _, g in ipairs(EB.GROUPS) do byKey[g.key] = g end
    for _, g in ipairs(EB.GROUPS) do
        if (not visible or visible[g.key]) and EB.GroupFits(g, spec) and not mergedAway[g.key] then
            local row = { key = g.key, group = g, cells = {}, status = "missing", label = g.label }
            -- Con arma en la izquierda, la fila Arma pasa a llamarse «Mano derecha»
            if g.weapon == "main" and spec and spec.offHand and (not visible or visible.POISON) then row.label = "MAINHAND" end
            -- Mano izquierda: las piedras según el arma de esa mano
            local fitSpec = spec
            if spec and g.weapon == "off" then
                fitSpec = setmetatable({ weaponKind = spec.offKind }, { __index = spec })
            end
            -- Fila combinada (`merge`): suma los objetos de otra fila que sale a la vez
            local mg = g.merge and spec and g.merge.classes[spec.class] and byKey[g.merge.key]
            if mg and visible and not visible[mg.key] then mg = nil end
            if mg then mergedAway[mg.key] = true; row.label = g.merge.label end
            local o = occ[g.key] or (mg and occ[mg.key])
            if o then
                row.status = "active"
                row.active = OccupantLabel(o, state)
                row.aura = o.aura
            end
            local ordered, inRow = {}, {}
            for _, list in ipairs({ g.items, mg and mg.items or {} }) do
                for _, item in ipairs(list) do
                    if not inRow[item] then inRow[item] = true; ordered[#ordered + 1] = item end
                end
            end
            -- Orden: lo de la lista de RankedBoost de tu clase y rol (en su orden), luego
            -- las `best` de tu rol y luego el orden de Data.lua
            local kit = spec and g.weapon ~= "off" and EB.KitOf(spec)
            if spec then
                local inKit, front, back = {}, {}, {}
                local last = {}   -- (`notYet`: aún no existe en el juego, al final)
                if kit then
                    for _, item in ipairs(kit) do
                        if inRow[item] and not item.notYet then inKit[#inKit + 1] = item end
                    end
                end
                for _, item in ipairs(ordered) do
                    if item.notYet then last[#last + 1] = item
                    elseif not (kit and kit.set[item]) then
                        local list = (item.best and item.best[spec.role]) and front or back
                        list[#list + 1] = item
                    end
                end
                for _, item in ipairs(front) do inKit[#inKit + 1] = item end
                for _, item in ipairs(back) do inKit[#inKit + 1] = item end
                for _, item in ipairs(last) do inKit[#inKit + 1] = item end
                ordered = inKit
                -- Filas de mano: lo que va en esa mano (`hand`) primero
                if g.weapon then
                    local mine2, rest = {}, {}
                    for _, item in ipairs(ordered) do
                        local list = (item.hand == g.weapon) and mine2 or rest
                        list[#list + 1] = item
                    end
                    for _, item in ipairs(rest) do mine2[#mine2 + 1] = item end
                    ordered = mine2
                end
            end
            local anyFits = false
            local mine, shown, dupFits = {}, {}, false
            -- (fila encendida a mano en Mi panel: no hace falta que esté en la lista de tu clase)
            local mineOn = my and my.rows and my.rows[g.key] == true
            local outside = base and not base[g.key]
            local addedAny = false
            for _, item in ipairs(ordered) do
                local fits = EB.ItemFits(item, fitSpec, g.key)
                -- (fila de otro rol: solo lo que añadiste, no todo lo que «encaja»)
                if outside then fits = false end
                local isAdded = spec and added and added[g.key] and added[g.key][item.id]
                if not fits and isAdded then fits = EB.ItemCanAdd(item, fitSpec) end
                -- (añadido a mano: la fila sale aunque no esté en la lista de tu clase, también
                -- si el objeto ya «encajaba», como el Greater Intellect de un brujo)
                if fits and isAdded and not (shownIn[item] and not g.weapon) then addedAny = true end
                local dup = shownIn[item] and not g.weapon   -- (cada mano es un hueco aparte)
                if fits and dup then dupFits = true end
                local off = fits and not dup and itemsOff and itemsOff[g.key] and itemsOff[g.key][item.id]
                if fits and not dup then mine[#mine + 1] = item end
                if fits and not dup and not off then
                    anyFits = true
                    shown[#shown + 1] = item
                    local cell = { item = item, count = ItemCount(item, state), clashes = {} }
                    local seen = {}
                    for _, key in ipairs(item.groups) do
                        local other = occ[key]
                        if other and other.item == item then
                            cell.active = other.aura
                        elseif other and not g.stock and not (g.weapon and WEAPON_GROUPS[key]) then
                            local label = OccupantLabel(other, state)
                            if not seen[label] then
                                seen[label] = true
                                cell.clashes[#cell.clashes + 1] = label
                            end
                        end
                    end
                    if g.stock and not cell.active then
                        local aura = ItemAura(item, state)
                        if aura then cell.active = aura end
                    end
                    if row.status == "missing" and cell.count > 0 and #cell.clashes == 0 then
                        row.status = "ready"
                    end
                    -- (`firstCell`: el recomendado aunque no lo lleves; el modo pequeño lo pinta
                    -- en gris cuando «esconder lo que no llevas» deja la fila sin celdas)
                    row.firstCell = row.firstCell or cell
                    if not hideMissing or cell.count > 0 or cell.active then
                        row.cells[#row.cells + 1] = cell
                    end
                end
            end
            -- Poder de escuela: la fila se llama como su elixir («Shadow Power», «Firepower»...)
            local named = shown[1] or mine[1]
            if named and named.rowLabel then row.label = named.rowLabel end
            -- Pociones y piedras (`stock`): no hay buff que mirar, basta con llevar alguna: ✓
            if g.stock and row.status == "ready" then row.status = "active" end
            -- Lo ocupa un buff de clase (Intelecto Arcano, Espíritu Divino): ✓ con su icono
            if o and o.ext and o.aura and o.aura.spellId and g.classBuff then row.buffSpell = o.aura.spellId end
            -- Encantamiento de clase en el arma (Piedra de fuego, Viento furioso): ✓ con su icono
            if o and o.imbue then row.buffSpell = o.imbue end
            -- Fila que se suma (`stacks`, poder de escuela): completa solo si están todos los
            -- que salen; cada uno con su propio buff, sin choques entre ellos
            if g.stacks and #row.cells > 0 then
                local all, ready, first = true, true, nil
                for _, cell in ipairs(row.cells) do
                    cell.clashes = {}
                    cell.active = ItemAura(cell.item, state)
                    if cell.active then
                        if not first or (cell.active.expires or 0) < (first.expires or 0) then first = cell.active end
                    else
                        all = false
                        if cell.count == 0 then ready = false end
                    end
                end
                row.status = all and "active" or (ready and "ready" or "missing")
                row.aura = all and first or nil
                row.active = nil
                if all then
                    local names = {}
                    for _, cell in ipairs(row.cells) do names[#names + 1] = EB.ItemLabel(cell.item, state) end
                    row.active = table.concat(names, ", ")
                end
            end
            -- Fila de rol sin nada de la lista de RankedBoost: no sale (la Agilidad del
            -- guerrero, la Fuerza del pícaro, el Intelecto del lanzador...)
            local kitOk = true
            if kit and not EB.COMMON_GROUPS[g.key] and not g.noKit and not mineOn and not addedAny then
                kitOk = false
                for _, item in ipairs(mine) do
                    if kit.set[item] then kitOk = true end
                end
            end
            if kitOk and (anyFits or (dupFits and row.status == "active")) then
                rows[#rows + 1] = row
                for _, item in ipairs(mine) do shownIn[item] = g.key end
            end
        end
    end
    return rows
end

function EB.FormatTime(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    if seconds >= 3600 then return string.format("%dh %dm", seconds / 3600, (seconds % 3600) / 60) end
    if seconds >= 60 then return string.format("%dm", seconds / 60) end
    return string.format("%ds", seconds)
end

---------------------------------------------------------------------------
-- Ajustes, eventos y /eb
---------------------------------------------------------------------------

-- Especialización elegida a mano (selector del panel u Opciones > Rol):
-- ElixirBoardCharDB.specChoice = nil (Auto, por talentos) o "<árbol>" / "<árbol>:<rol>"
-- (árbol en el orden de EB.CLASS_TREES; el rol solo si no es el del árbol: druida oso).
-- Opciones: { key, tree, role, class } por cada árbol, más los roles extra (druida oso).
-- No hay opción «Auto»: los talentos solo preseleccionan; una elección a mano se queda hasta
-- que eliges otra.
function EB.SpecChoices(classFile)
    local trees = EB.CLASS_TREES[classFile] or {}
    local list = {}
    for tree, role in ipairs(trees) do
        list[#list + 1] = { key = tostring(tree), tree = tree, role = role, class = classFile }
    end
    for _, role in ipairs((EB.CLASS_EXTRA_ROLES or {})[classFile] or {}) do
        -- (el druida oso: el árbol feral con rol de tanque)
        for tree, r in ipairs(trees) do
            if r == "MELEE" then
                list[#list + 1] = { key = tree .. ":" .. role, tree = tree, role = role, class = classFile, extra = true }
                break
            end
        end
    end
    return list
end
function EB.SpecFromChoice(classFile, key)
    if not key then return nil end
    local tree, role = tostring(key):match("^(%d+):?(%u*)$")
    tree = tonumber(tree)
    local trees = EB.CLASS_TREES[classFile]
    if not (tree and trees and trees[tree]) then return nil end
    local spec = EB.Spec(classFile, tree)
    if role and role ~= "" and EB.ROLE_GROUPS[role] then spec.role = role end
    return spec
end
-- Nombre e icono de una opción: los de la especialización (Disciplina, Sombra...), no el rol
function EB.ChoiceName(c)
    local key = "SPEC_" .. c.class .. c.tree .. (c.extra and ("_" .. c.role) or "")
    local v = L[key]
    if v ~= key then return v end
    local base = "SPEC_" .. c.class .. c.tree
    v = L[base]
    if v ~= base then return v end
    return L["ROLE_" .. c.role]
end
function EB.ChoiceIcon(c)
    local extra = c.extra and (EB.EXTRA_ICONS[c.class] or {})[c.role]
    local icon = extra or (EB.SPEC_ICONS[c.class] or {})[c.tree]
    return icon and ("Interface\\Icons\\" .. icon) or "Interface\\Icons\\INV_Misc_QuestionMark"
end
-- La opción que se está usando (la elegida o la detectada) y si es Auto
function EB.CurrentChoice()
    local _, classFile = UnitClass("player")
    local spec, auto = EB.CurrentSpec()
    for _, c in ipairs(EB.SpecChoices(classFile)) do
        if c.tree == spec.tab and c.role == spec.role then return c, auto end
    end
    return nil, auto
end
function EB.SetSpecChoice(key)
    ElixirBoardCharDB.specChoice = key
    ElixirBoardCharDB.role = nil
    if EB.Refresh then EB.Refresh() end
    if EB.RefreshOptions then EB.RefreshOptions() end
end

-- Rol elegido en las opciones (ElixirBoardCharDB.role) o, en Auto (nil), el de tus
-- talentos. Devuelve spec, auto. Las escuelas (qué elixires de escuela salen) son las
-- del árbol de tus talentos si es de ese rol; si no, las de todos tus árboles de ese rol.
function EB.SpecForRole(classFile, role, pointsOf)
    local detected = EB.DetectSpec(classFile, pointsOf)
    if not role or detected.role == role then return detected end
    local spec = { class = classFile, role = role, schools = {} }
    for t, r in ipairs(EB.CLASS_TREES[classFile] or {}) do
        if r == role then
            spec.tab = spec.tab or t
            for school in pairs((EB.CLASS_SCHOOLS[classFile] or {})[t] or {}) do spec.schools[school] = true end
        end
    end
    return spec
end

function EB.CurrentSpec()
    local db = ElixirBoardCharDB or {}
    local _, classFile = UnitClass("player")
    if EB.test and EB.TestSpec then return EB.TestSpec(EB.test, classFile), false end   -- (Dev.lua)
    local chosen = EB.SpecFromChoice(classFile, db.specChoice)
    if chosen then return chosen, false end
    local role = db.role and EB.ROLE_GROUPS[db.role] and db.role or nil   -- (de versiones anteriores)
    return EB.SpecForRole(classFile, role), role == nil
end

function EB.CurrentRole()
    local spec, auto = EB.CurrentSpec()
    return spec.role, auto
end

-- Filas a la vista: las del rol (o todas con «Todo»), sin las escondidas en las opciones
-- y sin las situacionales (`boss`) si no están activadas.
-- ¿La fila es opcional (desactivada salvo que la actives) para este rol? `optInFor`: solo
-- para esos roles (la Agilidad de los tanques: quien no la usa no la ve en ✗)
function EB.IsOptIn(g, role)
    return g.optIn or (g.optInFor ~= nil and g.optInFor[role] == true)
end

-- ¿En el panel de banda la fila es solo informativa (nunca cuenta como fallo) para este rol?
-- Las opcionales siempre; además las de `raidOptionalFor` (el Mageblood de los lanzadores).
function EB.IsRaidOptional(g, role)
    return EB.IsOptIn(g, role) or (g.raidOptionalFor ~= nil and g.raidOptionalFor[role] == true)
end

---------------------------------------------------------------------------
-- Mi panel: lo que cada jugador quita o pone en su propio panel, por especialización
-- (ventana de Requisitos, pestaña «Mi panel»). Solo se puede quitar o encender lo que ya
-- existe: nada nuevo entra en una fila, y un objeto sigue en una sola fila.
-- ElixirBoardCharDB.myRules["<spec>"] = { rows = { KEY = true|false }, items = { KEY = { [id] = true } } }
-- (spec como en el selector: "<árbol>" o "<árbol>:<rol>"). Sin cambios no se guarda nada.
-- Lo de por defecto de una fila es lo de antes (Opciones > Filas, para todo el personaje):
-- ElixirBoardCharDB.hidden y, en las opcionales, ElixirBoardCharDB.optIn.
---------------------------------------------------------------------------
function EB.MyRule(choice)
    local rules = ElixirBoardCharDB and ElixirBoardCharDB.myRules
    return rules and choice and rules[choice] or nil
end
function EB.MyRowDefault(g, role)
    local db = ElixirBoardCharDB or {}
    local base = EB.ROLE_GROUPS[role]
    if base and not base[g.key] then return false end   -- (fila de otro rol: solo si la enciendes)
    if EB.IsOptIn(g, role) then return (db.optIn or {})[g.key] and true or false end
    return not (db.hidden or {})[g.key]
end
function EB.MyRowShown(rule, g, role)
    local v = rule and rule.rows and rule.rows[g.key]
    if v == nil then return EB.MyRowDefault(g, role) end
    return v
end
-- ¿Sale la fila en tu panel? Con algo añadido a mano sale, salvo que la hayas apagado
function EB.MyRowOn(rule, g, role)
    if EB.MyRowShown(rule, g, role) then return true end
    local add = rule and rule.added and rule.added[g.key]
    return add ~= nil and next(add) ~= nil and not (rule.rows and rule.rows[g.key] == false)
end
function EB.MyItemShown(rule, rowKey, id)
    local off = rule and rule.items and rule.items[rowKey]
    return not (off and off[id])
end
local function CleanMyRule(choice)
    local rules = ElixirBoardCharDB and ElixirBoardCharDB.myRules
    local rule = rules and rules[choice]
    if rule then
        for _, f in ipairs({ "items", "added" }) do
            for k, set in pairs(rule[f] or {}) do if next(set) == nil then rule[f][k] = nil end end
            if rule[f] and next(rule[f]) == nil then rule[f] = nil end
        end
        if rule.rows and next(rule.rows) == nil then rule.rows = nil end
        if next(rule) == nil then rules[choice] = nil end
    end
    if rules and next(rules) == nil then ElixirBoardCharDB.myRules = nil end
    if EB.RequestRefresh then EB.RequestRefresh() end
end
local function MyRuleFor(choice)
    ElixirBoardCharDB = ElixirBoardCharDB or {}
    ElixirBoardCharDB.myRules = ElixirBoardCharDB.myRules or {}
    local rule = ElixirBoardCharDB.myRules[choice] or {}
    ElixirBoardCharDB.myRules[choice] = rule
    return rule
end
function EB.SetMyRow(classFile, choice, g, role, on)
    local rule = MyRuleFor(choice)
    rule.rows = rule.rows or {}
    -- (apagar una fila con objetos añadidos se guarda, aunque por defecto ya esté apagada)
    local keep = on == false and rule.added and rule.added[g.key] ~= nil
    if on == EB.MyRowDefault(g, role) and not keep then on = nil end
    rule.rows[g.key] = on
    -- (fila combinada, «Agilidad + 2% crítico»: manda también en la que va dentro)
    if g.merge and g.merge.classes[classFile] then rule.rows[g.merge.key] = on end
    CleanMyRule(choice)
end
function EB.SetMyItem(choice, rowKey, id, shown)
    local rule = MyRuleFor(choice)
    rule.items = rule.items or {}
    rule.items[rowKey] = rule.items[rowKey] or {}
    rule.items[rowKey][id] = (not shown) or nil
    CleanMyRule(choice)
end
-- Añadir (o quitar lo añadido) un objeto que tu especialización no ve en esa fila
function EB.SetMyAdded(choice, rowKey, id, on)
    local rule = MyRuleFor(choice)
    rule.added = rule.added or {}
    rule.added[rowKey] = rule.added[rowKey] or {}
    rule.added[rowKey][id] = on or nil
    if on and rule.items and rule.items[rowKey] then rule.items[rowKey][id] = nil end
    CleanMyRule(choice)
end
function EB.ResetMyRule(choice)
    if ElixirBoardCharDB and ElixirBoardCharDB.myRules then ElixirBoardCharDB.myRules[choice] = nil end
    CleanMyRule(choice)
end
function EB.HasMyRule(choice) return EB.MyRule(choice) ~= nil end
-- Lo de la especialización que tienes ahora (la del selector del panel)
function EB.CurrentMyRule()
    local c = EB.CurrentChoice and EB.CurrentChoice()
    return c and EB.MyRule(c.key) or nil
end

function EB.VisibleGroups()
    local role = EB.CurrentRole()
    local rule = EB.CurrentMyRule()
    local set = {}
    for _, g in ipairs(EB.GROUPS) do
        -- (`optIn`: escondida salvo que la actives, ElixirBoardCharDB.optIn o Mi panel)
        if EB.MyRowOn(rule, g, role) then
            set[g.key] = true
        end
    end
    return set
end

-- ¿Tiene Ingeniería? (los explosivos sin EZ-Thro/SAF-T la piden)
local ENGINEERING = { Engineering = true, ["Ingeniería"] = true, Ingenieurskunst = true, ["Ingénierie"] = true }
function EB.IsEngineer()
    if GetProfessions and GetProfessionInfo then
        local ok, a, b, c, d, e, f = pcall(GetProfessions)
        if ok then
            for _, idx in ipairs({ a, b, c, d, e, f }) do
                local ok2, name, _, _, _, _, _, skillLine = pcall(GetProfessionInfo, idx)
                if ok2 and (skillLine == 202 or ENGINEERING[name or ""]) then return true end
            end
        end
    end
    return false
end

-- Arma de una mano (16 derecha, 17 izquierda): "blade" (afilar), "blunt" (peso) o
-- "other"; nil si no hay arma (en la izquierda: escudo, sostenido o nada)
local BLADE = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [13] = true, [15] = true }
local BLUNT = { [4] = true, [5] = true, [10] = true }
function EB.HandKind(slot)
    local id = GetInventoryItemID and GetInventoryItemID("player", slot)
    if not id then return nil end
    local info = CItem.GetItemInfoInstant
    if not info then return nil end
    local ok, _, _, _, _, _, classID, subID = pcall(info, id)
    if not ok or classID ~= 2 then return nil end
    return BLADE[subID] and "blade" or BLUNT[subID] and "blunt" or "other"
end
function EB.MainHandKind()
    local k = EB.HandKind(16)
    return k ~= "other" and k or nil
end

function EB.FilterSpec()
    local spec = EB.CurrentSpec()
    spec.showBoss = (ElixirBoardCharDB or {}).showBoss
    spec.engineer = EB.IsEngineer()
    spec.weaponKind = not EB.test and EB.MainHandKind() or nil   -- (en prueba: piedras de los dos tipos)
    -- ¿Bastón en la mano? (nil = no se sabe: sin arma o fuera del juego)
    local mainId = not EB.test and GetInventoryItemID and GetInventoryItemID("player", 16)
    if mainId and CItem.GetItemInfoInstant then
        local ok, _, _, _, _, _, classID, subID = pcall(CItem.GetItemInfoInstant, mainId)
        if ok and classID == 2 then spec.staff = subID == 10 end
    end
    -- Mano izquierda: solo con un arma ahí (en prueba: los melee la ven, para las capturas)
    local off = EB.HandKind(17)
    spec.offHand = EB.test and spec.role == "MELEE" or (not EB.test and off ~= nil)
    spec.offKind = not EB.test and off ~= "other" and off or nil
    return spec
end

-- ¿Esconder lo que no llevas? ElixirBoardCharDB.hideMissing: nil (nunca, por defecto),
-- "raid" (solo dentro de una banda) o "always".
function EB.HideMissing()
    local mode = (ElixirBoardCharDB or {}).hideMissing
    if mode == "always" then return true end
    if mode == "raid" and IsInInstance then
        local _, kind = IsInInstance()
        return kind == "raid"
    end
    return false
end

-- Elegir rol (nil = Auto, por talentos)
function EB.SetRole(role)
    ElixirBoardCharDB.role = role
    ElixirBoardCharDB.spec, ElixirBoardCharDB.showAll = nil, nil   -- (de la versión anterior)
    if EB.Refresh then EB.Refresh() end
end

-- /eb scan: consumibles de tus bolsas que el panel no conoce, con su ID, para añadirlos.
function EB.ScanUnknown()
    local known = {}
    for _, item in pairs(EB.ITEM) do
        known[item.id] = true
        for _, a in ipairs(item.alt or {}) do known[a] = true end
    end
    local C = C_Container or {}
    local numSlots, itemID, info = C.GetContainerNumSlots, C.GetContainerItemID, CItem.GetItemInfoInstant
    if not info then return end
    local seen, n = {}, 0
    for bag = 0, 4 do
        for slot = 1, (numSlots and numSlots(bag) or 0) do
            local id = itemID and itemID(bag, slot)
            if id and not known[id] and not seen[id] then
                local _, _, _, _, _, classID = info(id)
                if classID == 0 then   -- consumible
                    seen[id] = true
                    n = n + 1
                    print("|cff66ccffElixirBoard|r", id, tostring(EB.API_ItemName(id)))
                end
            end
        end
    end
    if n == 0 then print("|cff66ccffElixirBoard|r " .. L.SCAN_NONE) end
end

---------------------------------------------------------------------------
-- Lista de la compra en Auctionator (opcional: solo si Auctionator está cargado)
---------------------------------------------------------------------------
local SHOP_CALLER, SHOP_LIST = "ElixirBoard", "ElixirBoard"

-- El recomendado de cada fila a la vista, lo lleves o no (Bruno: la lista entera): el
-- primero que se vende en la subasta (sin piedras de salud ni gemas de maná, sin lo que
-- aún no existe ni situacionales) y sin repetir (la misma piedra en las dos manos).
-- En las filas de llevar (pociones, runas: `stock`) entran todos los de tu rol, no solo
-- el primero: en banda se lleva de vida, de maná y de daño a la vez.
function EB.ShoppingNames(state, visible, spec, my)
    local names, seen = {}, {}
    for _, row in ipairs(EB.BuildBoard(state, visible, spec, nil, my)) do
        -- (el fijado con clic derecho manda: quien fija la Mongoose compra Mongoose)
        local cells, pin = row.cells, EB.PinOf and EB.PinOf(row.key)
        if pin and not row.group.stock then
            for _, cell in ipairs(row.cells) do
                if cell.item.id == pin then cells = { cell } end
            end
        end
        for _, cell in ipairs(cells) do
            local item = cell.item
            if not item.noAH and not item.notYet and not item.boss then
                if not seen[item] then
                    seen[item] = true
                    local name = state.itemName(item.id)
                    if name then names[#names + 1] = name end
                end
                if not row.group.stock then break end
            end
        end
    end
    return names
end

local function Auctionator()
    local A = rawget(_G, "Auctionator")   -- (dependencia opcional)
    return A and A.API and A.API.v1
end
function EB.HasAuctionator() return Auctionator() ~= nil end
function EB.AuctionHouseOpen()
    local ah, old = rawget(_G, "AuctionHouseFrame"), rawget(_G, "AuctionFrame")
    return (ah and ah:IsShown()) or (old and old:IsShown()) or false
end

-- Crea (o rehace) la lista «ElixirBoard» en Auctionator y, con la subasta abierta, la busca
function EB.Shop()
    local p = function(text) print("|cff66ccffElixirBoard|r " .. text) end
    local api = Auctionator()
    if not api then p(L.SHOP_NO_AUCTIONATOR) return end
    local names = EB.ShoppingNames(EB.DefaultState(), EB.VisibleGroups(), EB.FilterSpec(), EB.CurrentMyRule())
    if #names == 0 then p(L.SHOP_NOTHING) return end
    local strings = {}
    for i, name in ipairs(names) do
        local ok, s = pcall(api.ConvertToSearchString, SHOP_CALLER, { searchString = name, isExact = true })
        strings[i] = ok and s or name
    end
    -- Una sola lista, la «ElixirBoard» (sin la temporal de MultiSearch). Auctionator la
    -- busca al crearla si la subasta está abierta; se abre su pestaña de compras para verla.
    local ok, err = pcall(api.CreateShoppingList, SHOP_CALLER, SHOP_LIST, strings)
    if not ok then p("Auctionator: " .. tostring(err)) return end
    if EB.AuctionHouseOpen() then
        local tab = rawget(_G, "AuctionatorTabs_Shopping")
        if tab and tab.Click then pcall(tab.Click, tab) end
        p(L.SHOP_SEARCHING:format(#names, table.concat(names, ", ")))
    else
        p(L.SHOP_CREATED:format(#names, table.concat(names, ", ")))
    end
end

-- /eb debug: lo mínimo para saber por qué no sale algo.
function EB.Debug()
    local p = function(...) print("|cff66ccffElixirBoard|r", ...) end
    local _, classFile = UnitClass("player")
    p("class", tostring(classFile), "tabs", EB.TabPoints(1), EB.TabPoints(2), EB.TabPoints(3),
      "role", tostring((EB.DetectRole(classFile))), "saved", tostring((ElixirBoardCharDB or {}).role))
    for tab = 1, 3 do
        local pts, bg, name = TabInfo(tab)
        p("tab" .. tab, tostring(name), tostring(bg), "pts", tostring(pts), "sum", tostring(EB.TabPoints(tab)),
          "tree", tostring(EB.TreeOf(classFile, tab)))
    end
    p("api", "C_Item", tostring(C_Item ~= nil), "C_UnitAuras", tostring(C_UnitAuras ~= nil),
      "C_SpellBook", tostring(C_SpellBook ~= nil), "C_SpecializationInfo", tostring(C_SpecializationInfo ~= nil and C_SpecializationInfo.GetSpecializationInfo ~= nil))
    p("tree by spells", tostring(EB.TreeBySpells(classFile)), "last", tostring((ElixirBoardCharDB or {}).lastTree))
    p("Greater Arcane:", EB.API_ItemCount(13454), tostring(EB.API_ItemName(13454)), tostring((EB.API_ItemSpell(13454))))
    if GetWeaponEnchantInfo then p("weapon", tostring(select(1, GetWeaponEnchantInfo())), GetWeaponEnchantInfo()) end
    local st = EB.commStats
    if st then
        local names = {}
        for name, kind in pairs(st.got) do names[#names + 1] = name .. "(" .. kind .. ")" end
        table.sort(names)
        p("addon msgs: prefix", tostring(st.registered), "sent", st.sent, "last", tostring(st.lastResult),
          "from", st.gotCount .. ":", table.concat(names, " "))
        -- (de quién tengo estado guardado, que es lo que usa el panel de banda)
        local data = {}
        for name in pairs(EB.raidData or {}) do data[#data + 1] = name end
        table.sort(data)
        p("raid data", #data .. ":", table.concat(data, " "), "channel", tostring(EB.RaidChannel and EB.RaidChannel()))
    end
    if EB.lastError then p("|cffff4444error|r", EB.lastError) end
end

-- Opacidad del fondo de los paneles (Opciones > General; 1 = como siempre)
-- Opacidad del fondo: 100% = negro opaco. Por defecto, 80% (lo más parecido al fondo de
-- antes, la textura UI-DialogBox-Background, que ya era algo transparente).
EB.BG_ALPHA_DEFAULT = 0.8
function EB.BgAlpha()
    local a = ElixirBoardCharDB and ElixirBoardCharDB.bgAlpha
    return a or EB.BG_ALPHA_DEFAULT
end
-- Fondo negro con esa opacidad (panel, panel de banda, Requisitos). El borde se queda igual.
function EB.ApplyBgAlpha(f)
    if not f then return end
    if f.SetBackdropColor then pcall(f.SetBackdropColor, f, 0, 0, 0, EB.BgAlpha()) end
end

-- Objeto fijado (clic derecho) para el modo pequeño, por fila y por personaje
function EB.PinOf(rowKey)
    local pins = ElixirBoardCharDB and ElixirBoardCharDB.pins
    return pins and pins[rowKey]
end
function EB.TogglePin(rowKey, itemId)
    ElixirBoardCharDB = ElixirBoardCharDB or {}
    local pins = ElixirBoardCharDB.pins or {}
    ElixirBoardCharDB.pins = pins
    pins[rowKey] = pins[rowKey] ~= itemId and itemId or nil
    EB.RequestRefresh()   -- en combate se aplica al salir
end

if not CreateFrame then return end   -- fuera del juego (pruebas) no hay eventos

local events = CreateFrame("Frame")
local pending = false
function EB.RequestRefresh()
    -- En combate el panel no se repinta (se pone al día al salir): ni siquiera se programa
    if InCombatLockdown and InCombatLockdown() then
        if EB.Refresh then EB.Refresh() end   -- (solo lo marca como pendiente)
        return
    end
    if pending then return end
    pending = true
    C_Timer.After(0.2, function()
        pending = false
        if EB.Refresh then EB.Refresh() end
    end)
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("BAG_UPDATE")
events:RegisterUnitEvent("UNIT_AURA", "player")   -- solo el jugador: no despierta con la banda
events:RegisterEvent("CHARACTER_POINTS_CHANGED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
pcall(events.RegisterUnitEvent, events, "UNIT_INVENTORY_CHANGED", "player")   -- aceites y piedras
events:RegisterEvent("BAG_UPDATE_COOLDOWN")
pcall(events.RegisterEvent, events, "PLAYER_TALENT_UPDATE")
pcall(events.RegisterEvent, events, "ACTIVE_TALENT_GROUP_CHANGED")
pcall(events.RegisterEvent, events, "TRAIT_CONFIG_UPDATED")
pcall(events.RegisterEvent, events, "SPELLS_CHANGED")
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == "ElixirBoard" then
            EB.freshInstall = ElixirBoardCharDB == nil and ElixirBoardDB == nil   -- (para las novedades)
            ElixirBoardCharDB = ElixirBoardCharDB or { shown = true }
            -- (1.2.0) Lo de banda se decide en la ventana de Requisitos: se olvidan los
            -- «Obligatorio: columna» y pociones apagadas de antes, sin opción para deshacerlos
            ElixirBoardCharDB.raidReq, ElixirBoardCharDB.raidItemsOff = nil, nil
            ElixirBoardCharDB.noZoneProt = nil
        end
        return
    end
    if event == "BAG_UPDATE_COOLDOWN" then
        if EB.UpdateCooldowns then EB.UpdateCooldowns() end
        return
    end
    if (event == "UNIT_AURA" or event == "UNIT_INVENTORY_CHANGED") and arg1 ~= "player" then return end
    EB.RequestRefresh()
end)

SLASH_ELIXIRBOARD1 = "/eb"
SLASH_ELIXIRBOARD2 = "/elixirboard"
function EB.Slash(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "reset" then
        ElixirBoardCharDB.point = nil
        if EB.ResetPosition then EB.ResetPosition() end
        return
    elseif msg == "shop" or msg == "compra" then
        EB.Shop()
        return
    elseif msg == "scan" then
        EB.ScanUnknown()
        return
    elseif msg == "options" or msg == "opciones" then
        if EB.ToggleOptions then EB.ToggleOptions() end
        return
    elseif msg == "test" or msg:match("^test%s") or msg == "demo" or msg:match("^demo%s") then
        -- (si Dev.lua está cargado, él atiende /eb test antes de llegar aquí)
        print("|cff66ccffElixirBoard|r /eb test, /eb demo: Dev.lua no está cargado. Si acabas de añadirlo, reinicia el juego (un /reload no lee archivos nuevos del .toc).")
        return
    elseif (msg == "req" or msg == "requisitos") and EB.OpenRequirements then
        EB.OpenRequirements()
    elseif (msg == "mypanel" or msg == "mipanel") and EB.OpenMyPanel then
        EB.OpenMyPanel()
    elseif msg == "raid" or msg == "banda" then
        if EB.ShowRaid then EB.ShowRaid() end
        return
    elseif msg == "whatsnew" or msg == "novedades" then
        if EB.ShowWhatsNew then EB.ShowWhatsNew() end
        return
    elseif msg == "debug" then
        EB.Debug()
        return
    elseif msg == "help" or msg == "?" then
        print("|cff66ccffElixirBoard|r " .. L.HELP)
        return
    end
    if EB.Toggle then EB.Toggle() end
end

SlashCmdList.ELIXIRBOARD = function(msg) EB.Slash(msg) end   -- (Dev.lua envuelve EB.Slash)
