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
-- Requisitos de banda. Por especialización, qué filas exige el panel de
-- banda y qué objetos valen. Solo cambia el check de banda en este PC (ElixirBoardDB.raidRules).
---------------------------------------------------------------------------
local BuildRequirements

-- La página solo explica y abre la ventana de Requisitos (RequirementsUI.lua), más grande y
-- con el aspecto del panel
function BuildRequirements(list)
    list[#list + 1] = { kind = "segmented", label = L.OPT_REQ_OPEN, desc = L.OPT_REQ_DESC, segW = 90,
        choices = { { "open", L.OPT_REQ_OPEN_BTN } },
        get = function() return nil end,
        set = function() if EB.OpenRequirements then EB.OpenRequirements() end end }
end

local function BuildOptions(cat)
    local list = {}
    if cat == "general" then
        -- Plegar: lado del botón (el panel encoge hacia el lado contrario, que no se mueve)
        -- Cuándo sale
        list[#list + 1] = { label = L.OPT_ONLYRAID, desc = L.OPT_ONLYRAID_DESC,
            get = function() return DB().onlyInRaid end,
            set = function(on) DB().onlyInRaid = on and true or nil if EB.ApplyCombat then EB.ApplyCombat() end end }
        list[#list + 1] = { label = L.OPT_COMBAT, desc = L.OPT_COMBAT_DESC,
            get = function() return DB().hideInCombat end,
            set = function(on) DB().hideInCombat = on and true or false if EB.ApplyCombat then EB.ApplyCombat() end end }
        -- Cómo se ve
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
        list[#list + 1] = { label = L.OPT_SPECBTN, desc = L.OPT_SPECBTN_DESC,
            get = function() return not DB().hideSpecButton end,
            set = function(on) DB().hideSpecButton = (not on) or nil if EB.Refresh then EB.Refresh() end end }
        list[#list + 1] = { label = L.OPT_LOCK, desc = L.OPT_LOCK_DESC,
            get = function() return DB().locked end, set = function(on) SetFlag("locked", on) end }
        list[#list + 1] = { kind = "slider", label = L.OPT_SCALE, desc = L.OPT_SCALE_DESC, steps = SCALE_STEPS,
            get = function() return DB().scale or 1 end,
            set = function(v) DB().scale = (v ~= 1) and v or nil if EB.Refresh then EB.Refresh() end end,
            text = function(v) return math.floor(v * 100 + 0.5) .. "%" end }
        list[#list + 1] = { kind = "slider", label = L.OPT_BGALPHA, desc = L.OPT_BGALPHA_DESC, steps = ALPHA_STEPS,
            get = function() return EB.BgAlpha() end,
            set = function(v)
                DB().bgAlpha = (math.abs(v - EB.BG_ALPHA_DEFAULT) > 0.001) and v or nil
                if EB.Refresh then EB.Refresh() end
                if EB.RefreshRaid then EB.RefreshRaid() end
                if EB.RefreshRequirements then EB.RefreshRequirements() end
            end,
            text = function(v) return math.floor(v * 100 + 0.5) .. "%" end }
        -- Qué enseña
        list[#list + 1] = { label = L.OPT_TIMERS, desc = L.OPT_TIMERS_DESC,
            get = function() return DB().showTimers end,
            set = function(on) DB().showTimers = on and true or false if EB.Refresh then EB.Refresh() end end }
        for _, mode in ipairs({ { nil, "OPT_MISSING_NEVER" }, { "raid", "OPT_MISSING_RAID" }, { "always", "OPT_MISSING_ALWAYS" } }) do
            list[#list + 1] = { radio = true, label = L[mode[2]], desc = L[mode[2] .. "_DESC"],
                get = function() return DB().hideMissing == mode[1] end,
                set = function() DB().hideMissing = mode[1] if EB.Refresh then EB.Refresh() end end }
        end
        -- Otros
        list[#list + 1] = { label = L.OPT_MINIMAP, desc = L.OPT_MINIMAP_DESC,
            get = function() return not (DB().minimap and DB().minimap.hide) end,
            set = function(on) EB.SetMinimapShown(on) end }
        list[#list + 1] = { label = L.OPT_WHATSNEW, desc = L.OPT_WHATSNEW_DESC,
            get = function() return not (ElixirBoardDB and ElixirBoardDB.noWhatsNew) end,
            set = function(on) ElixirBoardDB = ElixirBoardDB or {} ElixirBoardDB.noWhatsNew = (not on) or nil end }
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
        -- La protección se elige en la cabecera del panel de banda y qué se exige, en la
        -- ventana de Requisitos (aquí, el botón para abrirla)
        BuildRequirements(list)
    elseif cat == "rows" then
        list[#list + 1] = { label = L.OPT_BOSS, desc = L.OPT_BOSS_DESC,
            get = function() return DB().showBoss end, set = function(on) SetFlag("showBoss", on) end }
        -- (copia de desarrollo: las filas se eligen en la ventana Mi panel, por especialización)
        if EB.devBuild and EB.OpenMyPanel then
            list[#list + 1] = { kind = "segmented", label = L.OPT_MY_OPEN, desc = L.OPT_MY_DESC, segW = 90,
                choices = { { "open", L.OPT_MY_OPEN_BTN } },
                get = function() return nil end,
                set = function() EB.OpenMyPanel() end }
            return list
        end
        local role = EB.CurrentRole()
        local myClass = UnitClass and select(2, UnitClass("player"))
        for _, g in ipairs(EB.GROUPS) do
            if (g.classes and myClass and not g.classes[myClass]) or (g.dev and not EB.devBuild) then
                -- (fila de otra clase: el daño Sagrado del paladín Reprensión)
            elseif EB.IsOptIn(g, role) then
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

    -- Barra de scroll fina a la derecha + flecha "hay más abajo": sin ella la gente no
    -- veía que la página seguía. Solo sale si el contenido no cabe; se puede arrastrar.
    local bar = CreateFrame("Frame", nil, f.body)
    bar:SetPoint("TOPRIGHT", -5, -50)
    bar:SetPoint("BOTTOMRIGHT", -5, 12)
    bar:SetWidth(6)
    bar.track = bar:CreateTexture(nil, "BACKGROUND")
    bar.track:SetAllPoints()
    bar.track:SetColorTexture(0, 0, 0, 0.45)
    local thumb = CreateFrame("Button", nil, bar)
    thumb:SetWidth(6)
    thumb.tex = thumb:CreateTexture(nil, "ARTWORK")
    thumb.tex:SetAllPoints()
    thumb.tex:SetColorTexture(0.68, 0.52, 0.20, 0.9)
    thumb:SetScript("OnEnter", function(self) self.tex:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1) end)
    thumb:SetScript("OnLeave", function(self) self.tex:SetColorTexture(0.68, 0.52, 0.20, 0.9) end)
    f.scrollBar, bar.thumb = bar, thumb
    f.moreBelow = f.body:CreateTexture(nil, "OVERLAY")
    f.moreBelow:SetSize(16, 16)
    f.moreBelow:SetPoint("BOTTOM", f.body, "BOTTOM", 0, 2)
    f.moreBelow:SetTexture("Interface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up")
    f.moreBelow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])

    local function MaxScroll()
        local child = f.scroll:GetScrollChild()
        return math.max(0, (child and child:GetHeight() or 0) - f.scroll:GetHeight())
    end
    function f:UpdateScrollBar()
        local child = self.scroll:GetScrollChild()
        local max = MaxScroll()
        local visible = self.scroll:GetHeight()
        if not child or max < 1 or visible <= 0 then
            bar:Hide()
            self.moreBelow:Hide()
            return
        end
        bar:Show()
        local trackH = bar:GetHeight()
        local thumbH = math.max(24, trackH * visible / (visible + max))
        local pos = math.min(1, self.scroll:GetVerticalScroll() / max)
        thumb:SetHeight(thumbH)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOP", bar, "TOP", 0, -(trackH - thumbH) * pos)
        self.moreBelow:SetShown(self.scroll:GetVerticalScroll() < max - 2)
    end
    f.scroll:SetScript("OnVerticalScroll", function() f:UpdateScrollBar() end)
    f.scroll:SetScript("OnScrollRangeChanged", function() f:UpdateScrollBar() end)
    f.scroll:SetScript("OnSizeChanged", function() f:UpdateScrollBar() end)

    -- Arrastrar la barra: la posición del ratón en la pista manda
    thumb:RegisterForDrag("LeftButton")
    thumb:SetScript("OnDragStart", function(self)
        local _, cy = GetCursorPosition()
        self.dragY = cy / self:GetEffectiveScale()
        self.dragScroll = f.scroll:GetVerticalScroll()
        self:SetScript("OnUpdate", function(s)
            local _, y = GetCursorPosition()
            y = y / s:GetEffectiveScale()
            local free = bar:GetHeight() - s:GetHeight()
            local max = MaxScroll()
            if free <= 0 or max <= 0 then return end
            local v = s.dragScroll + (s.dragY - y) * max / free
            f.scroll:SetVerticalScroll(math.max(0, math.min(max, v)))
        end)
    end)
    thumb:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    thumb:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)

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
        self:UpdateScrollBar()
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
