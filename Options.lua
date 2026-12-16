-- Opciones en su propia ventana, con el mismo aspecto que la de Crafter's Journal:
-- cabecera con banda marrón y título dorado, categorías a la izquierda y, a la derecha,
-- el nombre de la elegida y sus casillas. La abren el clic derecho en el botón del
-- minimapa y /eb options (o /eb opciones).
-- Todo se guarda por personaje en ElixirBoardCharDB:
--   specChoice = especialización elegida a mano (nil: Auto, por talentos); ver EB.SpecChoices
--   compact  = true: modo pequeño (botón junto a la ✕ del panel)
--   showBoss = true: salen las filas situacionales para jefes (protecciones, Spellblasting)
--   hidden   = { [grupo] = true }: filas escondidas
--   hideMissing = nil | "raid" | "always": esconder los iconos de lo que no llevas
--   hideInCombat = true: el panel solo se ve fuera de combate
--   minimap  = { hide, minimapPos }: el botón del minimapa (LibDBIcon)
--   showTimers = true: cuenta atrás de los buffs activos, a la derecha de su fila
--   locked   = true: el panel no se mueve · scale: tamaño del panel
--   collapseSide = nil (Auto) | "left" | "right": lado del botón de plegar (el panel se ancla por el otro)
local _, EB = ...
local L = EB.L

---------------------------------------------------------------------------
-- Engranaje (el mismo dibujo que en Crafter's Journal)
---------------------------------------------------------------------------
local GEAR = "Interface\\WorldMap\\Gear_64.png"
local function GearTexture(tex, r, g, b)
    if not tex then return end
    tex:SetTexture(GEAR)
    tex:SetTexCoord(0, 0.5, 0, 0.5)
    tex:SetDesaturated(true)
    tex:SetVertexColor(r, g, b)
end
function EB.StyleGear(b)
    b:SetNormalTexture(GEAR)
    GearTexture(b:GetNormalTexture(), 0.88, 0.72, 0.38)
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    GearTexture(hover, 1, 0.85, 0.45)
    hover:SetAlpha(0.5)
    b:SetHighlightTexture(hover, "ADD")
    b:SetPushedTexture(GEAR)
    local pushed = b:GetPushedTexture()
    if pushed then
        GearTexture(pushed, 0.66, 0.54, 0.3)
        pushed:ClearAllPoints()
        pushed:SetPoint("TOPLEFT", 1, -1)
        pushed:SetPoint("BOTTOMRIGHT", 1, -1)
    end
end

---------------------------------------------------------------------------
-- Cambios (también desde el panel)
---------------------------------------------------------------------------
local function DB() return ElixirBoardCharDB end

local function SetFlag(key, on)
    DB()[key] = on and true or nil
    if EB.Refresh then EB.Refresh() end
end

local function SetIn(tableKey, group, on)
    local db = DB()
    db[tableKey] = db[tableKey] or {}
    db[tableKey][group] = on and true or nil
    if EB.Refresh then EB.Refresh() end
end



---------------------------------------------------------------------------
-- Qué sale en cada categoría. Cada opción: { label, desc, get(), set(on) } o
-- { kind = "slider", steps, get(), set(v), text(v) }
---------------------------------------------------------------------------
local SCALE_STEPS = { 0.7, 0.8, 0.9, 1, 1.1, 1.2, 1.35, 1.5 }
local ALPHA_STEPS = { 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1 }

local function GroupLabel(key)
    -- (poder de escuela: con el nombre del elixir de tu especialización, como en el panel)
    if key == "SCHOOLPOWER" and EB.FilterSpec then
        local spec = EB.FilterSpec()
        for _, g in ipairs(EB.GROUPS) do
            if g.key == key then
                for _, item in ipairs(g.items) do
                    if item.rowLabel and EB.ItemFits(item, spec) then return L["G_" .. item.rowLabel] end
                end
            end
        end
    end
    return L["G_" .. key]
end

---------------------------------------------------------------------------
-- EN PRUEBAS (solo con Dev.lua): Requisitos. Por especialización, qué filas exige el panel de
-- banda y qué objetos valen. Solo cambia el check de banda en este PC (ElixirBoardDB.raidRules).
---------------------------------------------------------------------------
local BuildRequirements
local reqClass, reqChoice   -- (la clase y especialización que se están editando)

local CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local function ClassIcon(classFile)
    local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
    if coords then
        return string.format("|TInterface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES:18:18:0:0:256:256:%d:%d:%d:%d|t",
            coords[1] * 256, coords[2] * 256, coords[3] * 256, coords[4] * 256)
    end
    local icons = EB.SPEC_ICONS[classFile]
    return icons and ("|TInterface\\Icons\\" .. icons[1] .. ":18|t") or classFile:sub(1, 2)
end
local function ClassName(classFile)
    return (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[classFile]) or classFile
end

-- Filas de una especialización tal como las ve el panel de banda: las que cuentan y luego las
-- opcionales (cada objeto, en su primera fila). Las que el líder pone en «No» siguen saliendo
-- aquí, para poder volver a activarlas.
local function RequirementRows(classFile, choice)
    local spec = EB.SpecFromChoice(classFile, choice)
    if not spec then return {} end
    spec.offHand = spec.role == "MELEE" or spec.role == "TANK"
    local none = function() return nil end
    local state = { count = function() return 0 end, itemSpell = none, spellName = none,
        itemName = EB.API_ItemName or none, auras = { byId = {}, byName = {} }, weapon = {}, now = 0 }
    local rule = EB.RaidRule(classFile, choice)
    local shown = { rows = {} }
    for k, m in pairs(rule and rule.rows or {}) do if m ~= "off" then shown.rows[k] = m end end
    local rows, seen = {}, {}
    for _, r in ipairs(EB.BuildBoard(state, EB.EssentialGroups(spec.role, shown), spec)) do
        rows[#rows + 1] = r; seen[r.key] = true
    end
    local opt = {}
    for k in pairs(EB.ROLE_GROUPS[spec.role] or {}) do opt[k] = not seen[k] or nil end
    for _, r in ipairs(EB.BuildBoard(state, opt, spec)) do
        if not seen[r.key] then rows[#rows + 1] = r; seen[r.key] = true end
    end
    return rows, spec, rule
end

local function RefreshRaidRules()
    if EB.RefreshRaid then EB.RefreshRaid() end
    if EB.RefreshOptions then EB.RefreshOptions() end
end

function BuildRequirements(list)
    if not reqClass then
        local _, classFile = UnitClass("player")
        reqClass = EB.CLASS_TREES[classFile] and classFile or "WARRIOR"
        local cur = EB.CurrentChoice()
        reqChoice = cur and cur.key or "1"
    end
    -- Clase: una tira de iconos
    local classChoices = {}
    for _, c in ipairs(CLASS_ORDER) do classChoices[#classChoices + 1] = { c, ClassIcon(c), ClassName(c) } end
    list[#list + 1] = { kind = "segmented", label = L.OPT_REQ_CLASS, desc = L.OPT_REQ_DESC, choices = classChoices, segW = 30,
        get = function() return reqClass end,
        set = function(v)
            if v == reqClass then return end
            reqClass, reqChoice = v, "1"
            RefreshRaidRules()
        end }
    -- Especialización: sus iconos; debajo, el nombre y si tiene cambios
    local specChoices, current = {}, nil
    for _, c in ipairs(EB.SpecChoices(reqClass)) do
        local mark = EB.HasRaidRule(reqClass, c.key) and " *" or ""
        specChoices[#specChoices + 1] = { c.key, "|T" .. EB.ChoiceIcon(c) .. ":18|t" .. mark, EB.ChoiceName(c) }
        if c.key == reqChoice then current = c end
    end
    if not current then current = EB.SpecChoices(reqClass)[1]; reqChoice = current and current.key or "1" end
    list[#list + 1] = { kind = "segmented", label = L.OPT_REQ_SPEC, segW = 40, choices = specChoices,
        desc = current and (EB.ChoiceName(current) .. " (" .. L["ROLE_" .. current.role] .. ")"
            .. (EB.HasRaidRule(reqClass, reqChoice) and (" - " .. L.OPT_REQ_CHANGED) or "")) or nil,
        get = function() return reqChoice end,
        set = function(v)
            if v == reqChoice then return end
            reqChoice = v
            RefreshRaidRules()
        end }
    -- Una línea por fila: Exigida / Info / No y, debajo, qué objetos valen
    local rows, spec, rule = RequirementRows(reqClass, reqChoice)
    if not spec then return end
    local modes = { { "req", L.OPT_REQ_REQ, L.OPT_REQ_REQ_TIP }, { "info", L.OPT_REQ_INFO, L.OPT_REQ_INFO_TIP },
                    { "off", L.OPT_REQ_OFF, L.OPT_REQ_OFF_TIP } }
    local classFile, choice = reqClass, reqChoice
    for _, row in ipairs(rows) do
        local g = row.group
        local mode = EB.RaidRowMode(rule, g, spec.role)
        list[#list + 1] = { kind = "segmented", label = L["G_" .. (row.label or row.key)], choices = modes, segW = 62,
            desc = g.weapon and L.OPT_REQ_WEAPON or nil,
            get = function() return EB.RaidRowMode(EB.RaidRule(classFile, choice), g, spec.role) end,
            set = function(v)
                EB.SetRaidRowMode(classFile, choice, g, spec.role, v)
                RefreshRaidRules()
            end }
        -- (armas: no se puede saber qué aceite o piedra lleva otro; sin lista de objetos)
        if mode ~= "off" and not g.weapon then
            for _, cell in ipairs(row.cells) do
                local id = cell.item.id
                local icon = EB.API_ItemIcon(id)
                list[#list + 1] = { small = true,
                    label = "      " .. (icon and ("|T" .. icon .. ":16|t ") or "") .. (EB.API_ItemName(id) or ("item:" .. id)),
                    get = function() return EB.RaidRuleAccepts(EB.RaidRule(classFile, choice), row.key, id) end,
                    set = function(on)
                        EB.SetRaidRuleItem(classFile, choice, row.key, id, on)
                        RefreshRaidRules()
                    end }
            end
        end
    end
    list[#list + 1] = { kind = "segmented", label = L.OPT_REQ_RESET, segW = 90,
        choices = { { "reset", L.OPT_REQ_RESET_BTN } },
        get = function() return nil end,
        set = function()
            EB.ResetRaidRule(classFile, choice)
            RefreshRaidRules()
        end }
end

local function BuildOptions(cat)
    local list = {}
    if cat == "general" then
        -- Plegar: lado del botón (el panel encoge hacia el lado contrario, que no se mueve)
        -- (en horizontal, lo mismo arriba / abajo, guardado aparte en collapseSideY)
        local hz = DB().horizontal
        local sideKey = hz and "collapseSideY" or "collapseSide"
        list[#list + 1] = { kind = "segmented", label = L.OPT_COLLAPSE, desc = hz and L.OPT_COLLAPSE_DESC_Y or L.OPT_COLLAPSE_DESC,
            choices = hz and { { "auto", L.OPT_AUTO }, { "top", L.OPT_TOP }, { "bottom", L.OPT_BOTTOM } }
                or { { "auto", L.OPT_AUTO }, { "left", L.OPT_LEFT }, { "right", L.OPT_RIGHT } },
            get = function() return DB()[sideKey] or "auto" end,
            set = function(v)
                DB()[sideKey] = v ~= "auto" and v or nil
                if EB.Reanchor then EB.Reanchor(true) end
                if EB.Refresh then EB.Refresh() end
            end }
        -- Disposición: vertical (por defecto) u horizontal (una tira con un icono por fila)
        list[#list + 1] = { kind = "segmented", label = L.OPT_LAYOUT, desc = L.OPT_LAYOUT_DESC,
            choices = { { "v", L.OPT_VERTICAL }, { "h", L.OPT_HORIZONTAL } },
            get = function() return DB().horizontal and "h" or "v" end,
            set = function(v)
                DB().horizontal = (v == "h") or nil
                if EB.Refresh then EB.Refresh() end
                if EB.Reanchor then EB.Reanchor(true) end
                if EB.Refresh then EB.Refresh() end
            end }
        list[#list + 1] = { label = L.OPT_SPECBTN, desc = L.OPT_SPECBTN_DESC,
            get = function() return not DB().hideSpecButton end,
            set = function(on) DB().hideSpecButton = (not on) or nil if EB.Refresh then EB.Refresh() end end }
        list[#list + 1] = { label = L.OPT_WHATSNEW, desc = L.OPT_WHATSNEW_DESC,
            get = function() return not (ElixirBoardDB and ElixirBoardDB.noWhatsNew) end,
            set = function(on) ElixirBoardDB = ElixirBoardDB or {} ElixirBoardDB.noWhatsNew = (not on) or nil end }
        list[#list + 1] = { label = L.OPT_LOCK, desc = L.OPT_LOCK_DESC,
            get = function() return DB().locked end, set = function(on) SetFlag("locked", on) end }
        list[#list + 1] = { label = L.OPT_MINIMAP, desc = L.OPT_MINIMAP_DESC,
            get = function() return not (DB().minimap and DB().minimap.hide) end,
            set = function(on) EB.SetMinimapShown(on) end }
        list[#list + 1] = { label = L.OPT_TIMERS, desc = L.OPT_TIMERS_DESC,
            get = function() return DB().showTimers end,
            set = function(on) DB().showTimers = on and true or false if EB.Refresh then EB.Refresh() end end }
        list[#list + 1] = { label = L.OPT_COMBAT, desc = L.OPT_COMBAT_DESC,
            get = function() return DB().hideInCombat end,
            set = function(on) DB().hideInCombat = on and true or false if EB.ApplyCombat then EB.ApplyCombat() end end }
        for _, mode in ipairs({ { nil, "OPT_MISSING_NEVER" }, { "raid", "OPT_MISSING_RAID" }, { "always", "OPT_MISSING_ALWAYS" } }) do
            list[#list + 1] = { radio = true, label = L[mode[2]], desc = L[mode[2] .. "_DESC"],
                get = function() return DB().hideMissing == mode[1] end,
                set = function() DB().hideMissing = mode[1] if EB.Refresh then EB.Refresh() end end }
        end
        list[#list + 1] = { kind = "slider", label = L.OPT_SCALE, desc = L.OPT_SCALE_DESC, steps = SCALE_STEPS,
            get = function() return DB().scale or 1 end,
            set = function(v) DB().scale = (v ~= 1) and v or nil if EB.Refresh then EB.Refresh() end end,
            text = function(v) return math.floor(v * 100 + 0.5) .. "%" end }
        list[#list + 1] = { kind = "slider", label = L.OPT_BGALPHA, desc = L.OPT_BGALPHA_DESC, steps = ALPHA_STEPS,
            get = function() return DB().bgAlpha or 1 end,
            set = function(v)
                DB().bgAlpha = (v ~= 1) and v or nil
                if EB.Refresh then EB.Refresh() end
                if EB.RefreshRaid then EB.RefreshRaid() end
            end,
            text = function(v) return math.floor(v * 100 + 0.5) .. "%" end }
    elseif cat == "role" then
        local _, classFile = UnitClass("player")
        -- Lo mismo que el selector del panel: las especializaciones de tu clase, con la
        -- detectada por tus talentos marcada mientras no elijas otra
        local detected = EB.DetectSpec(classFile)
        for _, c in ipairs(EB.SpecChoices(classFile)) do
            local isDetected = c.tree == detected.tab and c.role == detected.role
            list[#list + 1] = { radio = true, label = "|T" .. EB.ChoiceIcon(c) .. ":16|t " .. EB.ChoiceName(c),
                desc = isDetected and L.SPEC_DETECTED or nil,
                get = function() local cur = EB.CurrentChoice() return cur and cur.key == c.key end,
                set = function() EB.SetSpecChoice(c.key) end }
        end
    elseif cat == "raid" then
        -- Panel de banda: apagado por defecto. (Compartir mi estado no es opcional: siempre, solo al grupo y nunca en combate)
        list[#list + 1] = { label = L.OPT_RAID, desc = L.OPT_RAID_DESC,
            get = function() return DB().raidPanel end,
            set = function(on) SetFlag("raidPanel", on) if EB.PaintRaidButton then EB.PaintRaidButton() end end }
        list[#list + 1] = { label = L.OPT_RAID_READY, desc = L.OPT_RAID_READY_DESC, small = true,
            get = function() return not DB().raidNoReadyCheck end,
            set = function(on) DB().raidNoReadyCheck = (not on) or nil end }
        list[#list + 1] = { label = L.OPT_RAID_CLASSBG, desc = L.OPT_RAID_CLASSBG_DESC, small = true,
            get = function() return not DB().raidNoClassBg end,
            set = function(on) DB().raidNoClassBg = (not on) or nil if EB.RefreshRaid then EB.RefreshRaid() end end }
        -- Qué exige el líder: cada columna obligatoria o solo informativa; en Pociones y
        -- Piedra, además, qué objetos cuentan
        local stockItems = {}
        for _, g in ipairs(EB.GROUPS) do
            if g.key == "POTION" or g.key == "STONES" then
                stockItems[g.key] = {}
                for _, item in ipairs(g.items) do
                    if not item.boss then table.insert(stockItems[g.key], item) end
                end
            end
        end
        -- Protección que se pide (columna Protección): automática según la banda, ninguna o una escuela
        local protChoices = { { nil, "OPT_PROT_AUTO" }, { "none", "OPT_PROT_NONE" } }
        -- (cada escuela: solo la Greater, o cualquiera, también la pequeña, si la hay)
        for _, school in ipairs(EB.PROT_SCHOOLS) do
            protChoices[#protChoices + 1] = { school, "G_PROT_" .. school, L.PROT_GREATER }
            if EB.PROT_LESSER[school] then protChoices[#protChoices + 1] = { school .. ":any", "G_PROT_" .. school, L.PROT_ANY } end
        end
        -- (sin Auto: Ninguna es lo de por defecto)
        table.remove(protChoices, 1)
        for i, ch in ipairs(protChoices) do
            list[#list + 1] = { radio = true, small = i > 1,
                label = (i == 1 and (L.OPT_PROT .. ": ") or "") .. L[ch[2]] .. (ch[3] and (" (" .. ch[3] .. ")") or ""),
                desc = i == 1 and L.OPT_PROT_DESC_DEV or nil,
                get = function()
                    local v = DB().raidProt
                    if v == nil then v = "none" end
                    return v == ch[1]
                end,
                set = function()
                    DB().raidProt = ch[1]
                    if EB.RefreshRaid then EB.RefreshRaid() end
                end }
        end
        for _, rc in ipairs(EB.RAID_CATEGORIES) do
            if rc.key ~= "EXTRAS" then
                list[#list + 1] = { label = string.format(L.OPT_RAID_REQ, L[rc.label]),
                    desc = rc.key == "FLASK" and L.OPT_RAID_REQ_DESC or nil, small = true,
                    get = function() return EB.RaidRequired(rc.key) end,
                    set = function(on)
                        DB().raidReq = DB().raidReq or {}
                        DB().raidReq[rc.key] = on and true or false
                        if EB.RefreshRaid then EB.RefreshRaid() end
                    end }
                for _, item in ipairs(stockItems[rc.key] or {}) do
                    local icon = EB.API_ItemIcon(item.id)
                    list[#list + 1] = { small = true,
                        label = "      " .. (icon and ("|T" .. icon .. ":16|t ") or "") .. (EB.API_ItemName(item.id) or ("item:" .. item.id)),
                        get = function() return EB.RaidItemAccepted(item.id) end,
                        set = function(on)
                            DB().raidItemsOff = DB().raidItemsOff or {}
                            DB().raidItemsOff[item.id] = (not on) or nil
                            if EB.RefreshRaid then EB.RefreshRaid() end
                        end }
                end
            end
        end
    elseif cat == "reqs" then
        BuildRequirements(list)
    elseif cat == "rows" then
        list[#list + 1] = { label = L.OPT_BOSS, desc = L.OPT_BOSS_DESC,
            get = function() return DB().showBoss end, set = function(on) SetFlag("showBoss", on) end }
        list[#list + 1] = { label = L.OPT_ZONEPROT, desc = L.OPT_ZONEPROT_DESC,
            get = function() return not DB().noZoneProt end,
            set = function(on) DB().noZoneProt = (not on) or nil if EB.Refresh then EB.Refresh() end end }
        local role = EB.CurrentRole()
        for _, g in ipairs(EB.GROUPS) do
            if EB.IsOptIn(g, role) then
                list[#list + 1] = { label = GroupLabel(g.key), small = true, desc = L.OPT_OPTIN,
                    get = function() return (DB().optIn or {})[g.key] end,
                    set = function(on) SetIn("optIn", g.key, on) end }
            else
            list[#list + 1] = { label = GroupLabel(g.key), small = true,
                get = function() return not (DB().hidden or {})[g.key] end,
                set = function(on) SetIn("hidden", g.key, not on) end }
            end
        end
    end
    return list
end

local CATEGORIES = {
    { key = "general",    label = "OPT_CAT_GENERAL" },
    { key = "role",       label = "OPT_CAT_ROLE" },
    { key = "rows",       label = "OPT_CAT_ROWS" },
    { key = "raid",       label = "OPT_CAT_RAID" },
}
-- (EN PRUEBAS: Requisitos solo en la copia de desarrollo; se añade al abrir la ventana,
-- cuando Dev.lua ya se ha cargado)
local function AddDevCategories()
    if not EB.devBuild then return end
    for _, c in ipairs(CATEGORIES) do if c.key == "reqs" then return end end
    CATEGORIES[#CATEGORIES + 1] = { key = "reqs", label = "OPT_CAT_REQS" }
end

---------------------------------------------------------------------------
-- Ventana (medidas y colores de la de Crafter's Journal)
---------------------------------------------------------------------------
local WIN_W, WIN_H = 600, 420
local PAD, TOP = 14, 52
local SIDE_W = 160
local GOLD = { 0.96, 0.79, 0.25 }
local CONTENT_W = WIN_W - PAD * 2 - SIDE_W - 8 - 24
local DESC_W = CONTENT_W - 44

local function Box(parent, r, g, b, a)
    local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    p:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    p:SetBackdropColor(r, g, b, a)
    p:SetBackdropBorderColor(0.52, 0.38, 0.17, 1)
    return p
end

-- Una casilla: marca, nombre y, debajo, qué hace
local function CreateCheck(page)
    local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    cb.label = page:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 6, 1)
    cb.label:SetWidth(DESC_W)
    cb.label:SetJustifyH("LEFT")
    cb.desc = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cb.desc:SetPoint("TOPLEFT", cb.label, "BOTTOMLEFT", 0, -5)
    cb.desc:SetWidth(DESC_W)
    cb.desc:SetJustifyH("LEFT")
    cb.desc:SetTextColor(0.78, 0.74, 0.66)
    cb:SetScript("OnClick", function(self)
        local o = self.option
        if o.radio then o.set(true) else o.set(self:GetChecked() and true or false) end
        if page.Refresh then page:Refresh() end
    end)
    return cb
end

-- Un deslizador por escalones: nombre, valor a la derecha, qué hace y la barra
local function CreateSlider(page)
    local row = CreateFrame("Frame", nil, page)
    row:SetSize(CONTENT_W, 60)
    row.isSlider = true
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("TOPLEFT", 32, -5)
    row.label:SetWidth(DESC_W)
    row.label:SetJustifyH("LEFT")
    row.desc = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.desc:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -5)
    row.desc:SetWidth(DESC_W)
    row.desc:SetJustifyH("LEFT")
    row.desc:SetTextColor(0.78, 0.74, 0.66)
    local slider = CreateFrame("Slider", nil, row, "BackdropTemplate")
    slider:SetSize(240, 16)
    slider:SetPoint("TOPLEFT", row.desc, "BOTTOMLEFT", 0, -8)
    slider:SetOrientation("HORIZONTAL")
    slider:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border", edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetValueStep(1)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    row.slider = slider
    row.value = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.value:SetPoint("LEFT", slider, "RIGHT", 12, 0)
    slider:EnableMouse(true)
    slider:EnableMouseWheel(true)
    slider:SetScript("OnValueChanged", function(_, value)
        if row.syncing then return end
        local o = row.option
        local v = o.steps[math.max(1, math.min(#o.steps, math.floor(value + 0.5)))]
        row.value:SetText(o.text(v))
        -- (sin rehacer la página mientras se arrastra: esconder la barra cortaba el arrastre)
        EB.optionsBusy = true
        o.set(v)
        EB.optionsBusy = false
    end)
    slider:SetScript("OnMouseWheel", function(self, delta)
        self:SetValue(self:GetValue() + (delta > 0 and 1 or -1))
    end)
    function row.Refresh()
        local o = row.option
        row.label:SetText(o.label)
        row.desc:SetText(o.desc or "")
        local cur, best = o.get(), 1
        for i, s in ipairs(o.steps) do if s <= cur + 1e-9 then best = i end end
        row.value:SetText(o.text(o.steps[best]))
        row.syncing = true
        slider:SetMinMaxValues(1, #o.steps)
        slider:SetValue(best)
        row.syncing = nil
        return 5 + 14 + 5 + (tonumber(row.desc:GetStringHeight()) or 0) + 8 + 16 + 4
    end
    return row
end

-- Un selector de dos o más botones (segmentado): nombre y botones en la misma línea, qué hace debajo
local SEG_W, SEG_H = 74, 22
local function CreateSegmented(page)
    local row = CreateFrame("Frame", nil, page)
    row:SetSize(CONTENT_W, 50)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.label:SetPoint("TOPLEFT", 32, -8)
    row.label:SetJustifyH("LEFT")
    row.desc = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.desc:SetPoint("TOPLEFT", 32, -8 - SEG_H - 4)
    row.desc:SetWidth(DESC_W)
    row.desc:SetJustifyH("LEFT")
    row.desc:SetTextColor(0.78, 0.74, 0.66)
    row.buttons = {}
    local function Button(i)
        local b = row.buttons[i]
        if b then return b end
        b = CreateFrame("Button", nil, row, "BackdropTemplate")
        b:SetSize(SEG_W, SEG_H)
        b:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 10,
            insets = { left = 2, right = 2, top = 2, bottom = 2 },
        })
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        b:SetScript("OnClick", function(self)
            row.option.set(self.value)
            row.Refresh()
        end)
        -- (tooltip del botón, si la opción lo trae: los iconos de clase y especialización)
        b:SetScript("OnEnter", function(self)
            if not self.tip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(self.tip)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.buttons[i] = b
        return b
    end
    function row.Refresh()
        local o = row.option
        row.label:SetText(o.label)
        row.desc:SetText(o.desc or "")
        local cur = o.get()
        for _, b in ipairs(row.buttons) do b:Hide() end
        for i, c in ipairs(o.choices) do
            local b = Button(i)
            b.value = c[1]
            b.text:SetText(c[2])
            b.tip = c[3]
            b:SetWidth(o.segW or SEG_W)
            b:ClearAllPoints()
            -- (pegados: un solo control con dos mitades)
            if i == 1 then b:SetPoint("LEFT", row.label, "RIGHT", 14, 0)
            else b:SetPoint("LEFT", row.buttons[i - 1], "RIGHT", -2, 0) end
            local on = c[1] == cur
            b:SetBackdropColor(on and 0.68 or 0.12, on and 0.52 or 0.10, on and 0.20 or 0.08, on and 0.9 or 0.8)
            b:SetBackdropBorderColor(0.52, 0.38, 0.17, 1)
            if on then b.text:SetTextColor(1, 1, 1) else b.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) end
            b:Show()
        end
        return 8 + SEG_H + 4 + (o.desc and (tonumber(row.desc:GetStringHeight()) or 0) or 0) + 4
    end
    return row
end

-- Las filas de una página, una debajo de otra (se rehacen al abrirla: la clase o el
-- idioma pueden haber cambiado)
local function RefreshPage(page)
    local options = BuildOptions(page.key)
    page.checks = page.checks or {}
    page.sliders = page.sliders or {}
    page.segs = page.segs or {}
    for _, w in ipairs(page.checks) do w:Hide() w.label:Hide() w.desc:Hide() end
    for _, w in ipairs(page.sliders) do w:Hide() end
    for _, w in ipairs(page.segs) do w:Hide() end
    local y, nc, ns, ng = -6, 0, 0, 0
    for _, o in ipairs(options) do
        if o.kind == "segmented" then
            ng = ng + 1
            local row = page.segs[ng] or CreateSegmented(page)
            page.segs[ng] = row
            row.option = o
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 6, y)
            local h = row.Refresh()
            row:SetHeight(h)
            row:Show()
            y = y - h - 14
        elseif o.kind == "slider" then
            ns = ns + 1
            local row = page.sliders[ns] or CreateSlider(page)
            page.sliders[ns] = row
            row.option = o
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 6, y)
            local h = row.Refresh()
            row:SetHeight(h)
            row:Show()
            y = y - h - 14
        else
            nc = nc + 1
            local cb = page.checks[nc] or CreateCheck(page)
            page.checks[nc] = cb
            cb.option = o
            cb:ClearAllPoints()
            cb:SetPoint("TOPLEFT", 6, y)
            cb.label:SetText(o.label)
            cb.desc:SetText(o.desc or "")
            cb:SetChecked(o.get() and true or false)
            cb:Show() cb.label:Show() cb.desc:SetShown(o.desc ~= nil)
            local descH = o.desc and (tonumber(cb.desc:GetStringHeight()) or 0) or 0
            y = y - math.max(26, 24 + descH) - (o.small and 4 or 14)
        end
    end
    page:SetHeight(math.max(1, -y))
end

local function CategoryButton(f, i, cat)
    local b = CreateFrame("Button", nil, f.side)
    b:SetHeight(24)
    b:SetPoint("TOPLEFT", 8, -10 - (i - 1) * 26)
    b:SetPoint("TOPRIGHT", -8, -10 - (i - 1) * 26)
    b.sel = b:CreateTexture(nil, "BACKGROUND")
    b.sel:SetAllPoints()
    b.sel:SetColorTexture(0.68, 0.52, 0.20, 0.28)
    b.bar = b:CreateTexture(nil, "ARTWORK")
    b.bar:SetPoint("TOPLEFT", 0, 0)
    b.bar:SetPoint("BOTTOMLEFT", 0, 0)
    b.bar:SetWidth(3)
    b.bar:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.text:SetPoint("LEFT", 12, 0)
    b.text:SetPoint("RIGHT", -6, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b.key = cat.key
    b:SetScript("OnClick", function() f:SelectCategory(cat.key) end)
    return b
end

local window
local function CreateWindow()
    AddDevCategories()
    local f = CreateFrame("Frame", "ElixirBoardOptionsFrame", UIParent, "BackdropTemplate")
    f:SetSize(WIN_W, WIN_H)
    f:SetBackdrop({
        bgFile = "Interface\\FrameGeneral\\UI-Background-Rock",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 16, edgeSize = 24,
        insets = { left = 6, right = 6, top = 6, bottom = 6 },
    })
    f:SetBackdropColor(0.045, 0.042, 0.037, 0.99)
    f:SetPoint("CENTER")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetFrameStrata("DIALOG")
    f:Hide()
    tinsert(UISpecialFrames, "ElixirBoardOptionsFrame")

    -- Cabecera: banda marrón con líneas doradas
    local band = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    band:SetPoint("TOPLEFT", 12, -10)
    band:SetPoint("TOPRIGHT", -12, -10)
    band:SetHeight(32)
    band:SetColorTexture(0.14, 0.10, 0.055, 0.96)
    for _, edge in ipairs({ { "TOPLEFT", "TOPRIGHT", 0.65 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0.45 } }) do
        local line = f:CreateTexture(nil, "ARTWORK")
        line:SetPoint(edge[1], band, edge[1], 0, 0)
        line:SetPoint(edge[2], band, edge[2], 0, 0)
        line:SetHeight(1)
        line:SetColorTexture(0.68, 0.52, 0.20, edge[3])
    end
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOP", 0, -18)
    f.title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    f.closeButton = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.closeButton:SetPoint("TOPRIGHT", -3, -3)

    -- Izquierda: categorías y, abajo, la versión
    f.side = Box(f, 0.13, 0.095, 0.06, 0.95)
    f.side:SetPoint("TOPLEFT", PAD, -TOP)
    f.side:SetPoint("BOTTOMLEFT", PAD, PAD)
    f.side:SetWidth(SIDE_W)
    f.categoryButtons = {}
    for i, cat in ipairs(CATEGORIES) do f.categoryButtons[i] = CategoryButton(f, i, cat) end
    f.version = f.side:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.version:SetPoint("BOTTOM", 0, 10)
    f.version:SetTextColor(0.78, 0.76, 0.72)
    f.version:SetAlpha(0.75)

    -- Derecha: nombre de la categoría, línea dorada y sus casillas (con rueda si no caben)
    f.body = Box(f, 0.18, 0.14, 0.10, 0.95)
    f.body:SetPoint("TOPLEFT", f.side, "TOPRIGHT", 8, 0)
    f.body:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    f.heading = f.body:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.heading:SetPoint("TOPLEFT", 18, -14)
    f.heading:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    local rule = f.body:CreateTexture(nil, "ARTWORK")
    rule:SetPoint("TOPLEFT", 14, -40)
    rule:SetPoint("TOPRIGHT", -14, -40)
    rule:SetHeight(1)
    rule:SetColorTexture(0.68, 0.52, 0.20, 0.55)
    f.scroll = CreateFrame("ScrollFrame", nil, f.body)
    f.scroll:SetPoint("TOPLEFT", 10, -48)
    f.scroll:SetPoint("BOTTOMRIGHT", -14, 10)
    f.scroll:EnableMouseWheel(true)
    f.scroll:SetScript("OnMouseWheel", function(self, delta)
        local child = self:GetScrollChild()
        local max = math.max(0, (child and child:GetHeight() or 0) - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 40)))
    end)

    f.pages = {}
    for _, cat in ipairs(CATEGORIES) do
        local page = CreateFrame("Frame", nil, f.scroll)
        page:SetSize(CONTENT_W, 1)
        page.key, page.label = cat.key, cat.label
        page.Refresh = RefreshPage
        page:Hide()
        f.pages[cat.key] = page
    end

    function f:SelectCategory(key)
        local page = self.pages[key] or self.pages.general
        self.selected = page.key
        for _, b in ipairs(self.categoryButtons) do
            local on = b.key == page.key
            b.sel:SetShown(on)
            b.bar:SetShown(on)
            if on then b.text:SetTextColor(1, 1, 1) else b.text:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) end
        end
        for _, p in pairs(self.pages) do p:SetShown(p == page) end
        self.heading:SetText(L[page.label])
        page:Refresh()
        self.scroll:SetScrollChild(page)
        self.scroll:SetVerticalScroll(0)
    end

    function f:Refresh()
        self.title:SetText("ElixirBoard - " .. L.OPTIONS)
        for i, b in ipairs(self.categoryButtons) do b.text:SetText(L[CATEGORIES[i].label]) end
        local version = C_AddOns.GetAddOnMetadata
        local ok, v = pcall(version, "ElixirBoard", "Version")
        if ok and v and v:find("@", 1, true) then v = "dev" end   -- copia sin empaquetar
        self.version:SetText(ok and v and L.VERSION:format(v) or "")
        self:SelectCategory(self.selected or "general")
    end
    f:SetScript("OnShow", function(self) self:Refresh() end)
    return f
end

function EB.OpenOptions(category)
    window = window or CreateWindow()
    if category then window.selected = category end
    if window:IsShown() then window:Refresh() else window:Show() end
end

function EB.ToggleOptions()
    if window and window:IsShown() then window:Hide() return end
    EB.OpenOptions()
end

-- El panel cambió algo (especialización, Todo, clic derecho en una fila): las marcas, al día
function EB.RefreshOptions()
    if EB.optionsBusy then return end
    if window and window:IsShown() and window.selected then
        local page = window.pages[window.selected]
        if page then page:Refresh() end
    end
end
