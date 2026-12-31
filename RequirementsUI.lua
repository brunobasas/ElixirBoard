-- Ventana «Requisitos de banda»: por clase y
-- especialización, qué filas exige el panel de banda y qué objetos valen.
-- Se parece al panel del addon: una fila por grupo con sus iconos. Arriba, las clases y las
-- especializaciones. Icono con marco verde = vale; clic = deja de valer (gris) y al revés.
-- La marca a la izquierda de cada fila cambia Exigida → Info → No.
-- Pestaña «Mi panel»: lo mismo para tu propio panel, solo tu
-- clase; la marca enciende o apaga la fila y el clic en un icono lo quita de tu panel
-- (ElixirBoardCharDB.myRules, ver Core.lua). No cambia el check de banda de nadie.
-- Solo cambia el check de banda en este PC (ElixirBoardDB.raidRules, ver Raid.lua).
local _, EB = ...
local L = EB.L
if not CreateFrame then return end

local ICON, GAP, LABEL_W, PAD, ROW_GAP = 30, 4, 112, 12, 6
local MARK_W = 22
local CLASS_SIZE, SPEC_SIZE = 30, 30
local CLASS_ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local MODE_NEXT = { req = "info", info = "off", off = "req" }
local MODE_TEX = {
    req  = "Interface\\RaidFrame\\ReadyCheck-Ready",
    info = "Interface\\FriendsFrame\\InformationIcon",
    off  = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
}

local selClass, selChoice
-- Pestaña: "raid" (requisitos de banda) o "mine" (Mi panel). Cada una recuerda lo elegido.
local tab = "raid"
local saved = {}
local function MyClass() local _, c = UnitClass("player") return EB.CLASS_TREES[c] and c or "WARRIOR" end
local function MyTabAllowed() return true end   -- (publicada en 1.2.3)
-- Tamaño fijo (no cambia al cambiar de clase): el ancho de la especialización con más
-- iconos en una fila, calculado al abrir la primera vez; el alto, fijo, con barra de scroll
local WIN_H, LIST_TOP, FOOT_H = 600, 182, 40
local fixedW

local frame = CreateFrame("Frame", "ElixirBoardReqFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(520, 400)
frame:SetPoint("CENTER")
frame:SetFrameStrata("HIGH")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:Hide()
if frame.SetBackdrop then
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",   -- (negro con la opacidad de Opciones > General)
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
end
frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
tinsert(UISpecialFrames, "ElixirBoardReqFrame")   -- (Escape la cierra)

frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
frame.title:SetPoint("TOPLEFT", PAD, -10)
frame.title:SetText(L.REQ_TITLE)
local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetSize(24, 24)
close:SetPoint("TOPRIGHT", 0, 0)

local function Tip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_TOP")
    GameTooltip:AddLine(title)
    if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
    GameTooltip:Show()
end

-- Marco fino de color alrededor de un botón (como el del objeto fijado en el panel)
local function Outline(b, r, g, bl, a, t)
    local f = CreateFrame("Frame", nil, b)
    f:SetAllPoints()
    f:SetFrameLevel(b:GetFrameLevel() + 3)
    f.parts = {}
    for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, t }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, t },
                         { "TOPLEFT", "BOTTOMLEFT", t, nil }, { "TOPRIGHT", "BOTTOMRIGHT", t, nil } }) do
        local tex = f:CreateTexture(nil, "OVERLAY")
        tex:SetColorTexture(r, g, bl, a)
        tex:SetPoint(e[1]); tex:SetPoint(e[2])
        if e[3] then tex:SetWidth(e[3]) else tex:SetHeight(e[4]) end
        f.parts[#f.parts + 1] = tex
    end
    function f.SetColor(_, r2, g2, b2, a2) for _, tex in ipairs(f.parts) do tex:SetColorTexture(r2, g2, b2, a2) end end
    return f
end

-- Botón con icono (clases, especializaciones): elegido = marco dorado; los demás, apagados
local function IconButton(size)
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(size, size)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b.sel = Outline(b, 1, 0.82, 0.2, 1, 2)
    b.mark = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.mark:SetPoint("TOPRIGHT", 2, 2)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end
local function PaintSelected(b, on)
    b.sel:SetShown(on)
    b.icon:SetDesaturated(not on)
    b.icon:SetAlpha(on and 1 or 0.7)
end

-- Clases
frame.classLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
frame.classLabel:SetPoint("TOPLEFT", PAD, -34)
frame.classLabel:SetText(L.OPT_REQ_CLASS)
local classButtons = {}
for i, classFile in ipairs(CLASS_ORDER) do
    local b = IconButton(CLASS_SIZE)
    b:SetPoint("TOPLEFT", PAD + (i - 1) * (CLASS_SIZE + GAP), -48)
    local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
    if coords then
        b.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        b.icon:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else
        b.icon:SetTexture("Interface\\Icons\\" .. EB.SPEC_ICONS[classFile][1])
    end
    b.classFile = classFile
    b:SetScript("OnClick", function(self)
        if selClass == self.classFile then return end
        selClass, selChoice = self.classFile, "1"
        EB.RefreshRequirements()
        EB.ReqScrollTop()
    end)
    b:SetScript("OnEnter", function(self)
        Tip(self, (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[self.classFile]) or self.classFile)
    end)
    classButtons[i] = b
end

-- Especializaciones de la clase elegida (icono y nombre)
frame.specLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
frame.specLabel:SetPoint("TOPLEFT", PAD, -86)
frame.specLabel:SetText(L.OPT_REQ_SPEC)
local specButtons = {}
local function SpecButton(i)
    local b = specButtons[i]
    if b then return b end
    b = IconButton(SPEC_SIZE)
    b.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b, "RIGHT", 4, 0)
    b:SetScript("OnClick", function(self)
        if selChoice == self.key then return end
        selChoice = self.key
        EB.RefreshRequirements()
        EB.ReqScrollTop()
    end)
    b:SetScript("OnEnter", function(self)
        Tip(self, self.name, self.changed and L.OPT_REQ_CHANGED or nil)
    end)
    specButtons[i] = b
    return b
end

frame.hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
frame.hint:SetJustifyH("LEFT")
frame.hint:SetTextColor(0.78, 0.74, 0.66)
frame.hint:SetPoint("TOPLEFT", PAD, -136)

-- Lista de filas con scroll (la ventana no cambia de tamaño)
local scroll = CreateFrame("ScrollFrame", "ElixirBoardReqScroll", frame, "UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", PAD, -LIST_TOP)
scroll:SetPoint("BOTTOMRIGHT", -30, FOOT_H)
local content = CreateFrame("Frame", nil, scroll)
content:SetSize(1, 1)
scroll:SetScrollChild(content)

-- Filas: marca (Exigida / Info / No), nombre e iconos
local rowFrames = {}
local function CellOnEnter(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.itemId) else GameTooltip:AddLine("item:" .. self.itemId) end
    if tab == "mine" then
        if self.candidate then
            GameTooltip:AddLine(L.MY_ITEM_ADD, 0.6, 0.8, 1, true)
        elseif self.added then
            GameTooltip:AddLine(L.MY_ITEM_ADDED, 0.4, 1, 0.4, true)
        elseif self.mode ~= "off" then
            GameTooltip:AddLine(self.accepted and L.MY_ITEM_ON or L.MY_ITEM_OFF, self.accepted and 0.4 or 1, self.accepted and 1 or 0.4, 0.4, true)
        end
    elseif self.weapon then
        GameTooltip:AddLine(L.OPT_REQ_WEAPON, 0.6, 0.6, 0.6, true)
    elseif self.mode ~= "off" then
        GameTooltip:AddLine(self.accepted and L.REQ_ITEM_ON or L.REQ_ITEM_OFF, self.accepted and 0.4 or 1, self.accepted and 1 or 0.4, 0.4, true)
    end
    GameTooltip:Show()
end
local function GetCell(r, c)
    local cell = r.cells[c]
    if cell then return cell end
    cell = CreateFrame("Button", nil, r)
    cell:SetSize(ICON, ICON)
    cell:SetPoint("LEFT", r, "LEFT", MARK_W + LABEL_W + (c - 1) * (ICON + GAP), 0)
    cell.icon = cell:CreateTexture(nil, "ARTWORK")
    cell.icon:SetAllPoints()
    cell:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    -- Verde atenuado: vale para el check
    cell.ok = Outline(cell, 0.25, 0.8, 0.25, 0.75, 2)
    cell:SetScript("OnClick", function(self)
        if tab == "mine" then
            if self.mode == "off" then return end
            if self.candidate then EB.SetMyAdded(selChoice, self.rowKey, self.itemId, true)
            elseif self.added then EB.SetMyAdded(selChoice, self.rowKey, self.itemId, false)
            else EB.SetMyItem(selChoice, self.rowKey, self.itemId, not self.accepted) end
            EB.RefreshRequirements()
            if GameTooltip:IsOwned(self) then CellOnEnter(self) end
            return
        end
        if self.weapon or self.mode == "off" then return end
        EB.SetRaidRuleItem(selClass, selChoice, self.rowKey, self.itemId, not self.accepted)
        EB.RefreshRequirements()
        if EB.RefreshRaid then EB.RefreshRaid() end
        if GameTooltip:IsOwned(self) then CellOnEnter(self) end
    end)
    cell:SetScript("OnEnter", CellOnEnter)
    cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.cells[c] = cell
    return cell
end
local function GetRow(i)
    local r = rowFrames[i]
    if r then return r end
    r = CreateFrame("Frame", nil, content)
    r:SetHeight(ICON)
    r.mark = CreateFrame("Button", nil, r)
    r.mark:SetSize(18, 18)
    r.mark:SetPoint("LEFT", 0, 0)
    r.mark.tex = r.mark:CreateTexture(nil, "ARTWORK")
    r.mark.tex:SetAllPoints()
    r.mark:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    r.mark:SetScript("OnClick", function(self)
        local row = self:GetParent()
        if tab == "mine" then
            EB.SetMyRow(selClass, selChoice, row.group, row.role, row.mode == "off")
            EB.RefreshRequirements()
            if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
            return
        end
        EB.SetRaidRowMode(selClass, selChoice, row.group, row.role, MODE_NEXT[row.mode])
        EB.RefreshRequirements()
        if EB.RefreshRaid then EB.RefreshRaid() end
        if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
    end)
    r.mark:SetScript("OnEnter", function(self)
        local mode = self:GetParent().mode
        if tab == "mine" then
            local on = mode ~= "off"
            Tip(self, on and L.MY_ROW_ON or L.MY_ROW_OFF, (self:GetParent().optIn and (L.MY_ROW_EXTRA .. "\n") or "") .. L.REQ_MODE_CLICK)
            return
        end
        Tip(self, L["OPT_REQ_" .. mode:upper()], L["OPT_REQ_" .. mode:upper() .. "_TIP"] .. "\n" .. L.REQ_MODE_CLICK)
    end)
    r.mark:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.label:SetPoint("LEFT", MARK_W, 0)
    r.label:SetWidth(LABEL_W - 4)
    r.label:SetJustifyH("LEFT")
    r.cells = {}
    rowFrames[i] = r
    return r
end

local resetBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
resetBtn:SetSize(130, 22)
resetBtn:SetText(L.OPT_REQ_RESET_BTN)
resetBtn:SetScript("OnClick", function()
    if tab == "mine" then EB.ResetMyRule(selChoice) EB.RefreshRequirements() return end
    EB.ResetRaidRule(selClass, selChoice)
    EB.RefreshRequirements()
    if EB.RefreshRaid then EB.RefreshRaid() end
end)
resetBtn:SetScript("OnEnter", function(self) Tip(self, L.OPT_REQ_RESET) end)
resetBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
resetBtn:SetPoint("BOTTOMLEFT", PAD, 10)
frame.foot = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
frame.foot:SetJustifyH("LEFT")
frame.foot:SetTextColor(0.6, 0.6, 0.6)
frame.foot:SetPoint("LEFT", resetBtn, "RIGHT", 10, 0)

-- Filas de una especialización tal como las ve el panel de banda: las que cuentan y luego
-- las opcionales (cada objeto, en su primera fila). Las que están en «No» siguen saliendo
-- aquí, para poder volver a activarlas.
function EB.RequirementRows(classFile, choice)
    local spec = EB.SpecFromChoice(classFile, choice)
    if not spec then return {} end
    -- (fila de mano izquierda solo para quien puede llevar dos armas: guerrero y pícaro)
    spec.offHand = (classFile == "WARRIOR" or classFile == "ROGUE") and (spec.role == "MELEE" or spec.role == "TANK")
    local none = function() return nil end
    local state = { count = function() return 0 end, itemSpell = none, spellName = none,
        itemName = EB.API_ItemName or none, auras = { byId = {}, byName = {} }, weapon = {}, now = 0 }
    local rule = EB.RaidRule(classFile, choice)
    local shown = { rows = {} }
    for k, m in pairs(rule and rule.rows or {}) do if m ~= "off" then shown.rows[k] = m end end
    local rows, seen = {}, {}
    for _, r in ipairs(EB.BuildBoard(state, EB.EssentialGroups(spec.role, shown), spec)) do
        rows[#rows + 1] = r; seen[r.key] = true
        -- (fila combinada, «Agilidad + 2% crítico»: la de 2% crítico va dentro, no aparte)
        local m = r.group.merge
        if m and m.classes[classFile] then seen[m.key] = true end
    end
    local opt = {}
    for k in pairs(EB.ROLE_GROUPS[spec.role] or {}) do opt[k] = not seen[k] or nil end
    for _, r in ipairs(EB.BuildBoard(state, opt, spec)) do
        if not seen[r.key] then rows[#rows + 1] = r; seen[r.key] = true end
    end
    return rows, spec, rule
end

-- Filas de tu clase en esa especialización para la pestaña Mi panel: todas las de su rol,
-- también las apagadas y las opcionales, con todos sus objetos (los quitados, en gris).
-- Cada objeto, en su primera fila, como en el panel.
function EB.MyPanelRows(classFile, choice)
    local spec = EB.SpecFromChoice(classFile, choice)
    if not spec then return {} end
    -- (si es la especialización que llevas, con tus armas de verdad: mano izquierda, tipo)
    local cur = EB.CurrentChoice and EB.CurrentChoice()
    local real = cur and cur.key == choice and EB.FilterSpec and EB.FilterSpec()
    if real then spec = real
    else spec.offHand = (classFile == "WARRIOR" or classFile == "ROGUE") and (spec.role == "MELEE" or spec.role == "TANK") end
    local none = function() return nil end
    local state = { count = function() return 0 end, itemSpell = none, spellName = none,
        itemName = EB.API_ItemName or none, auras = { byId = {}, byName = {} }, weapon = {}, now = 0 }
    local rule = EB.MyRule(choice)
    local base = EB.ROLE_GROUPS[spec.role] or {}
    -- Lo que sale: las filas de tu rol y las que tienen algo añadido (lo quitado, en gris)
    local vis = {}
    for k in pairs(base) do vis[k] = true end
    for k, set in pairs(rule and rule.added or {}) do if next(set) then vis[k] = true end end
    local rows = EB.BuildBoard(state, vis, spec, nil, rule and { rows = rule.rows, added = rule.added } or nil)
    local shown, present, merged = {}, {}, {}
    for _, row in ipairs(rows) do
        present[row.key] = row
        local add = rule and rule.added and rule.added[row.key]
        for _, c in ipairs(row.cells) do
            shown[c.item] = true
            if add and add[c.item.id] then c.added = true end
        end
        local m = row.group.merge
        if m and m.classes[classFile] then merged[m.key] = true end
    end
    -- Lo que el addon tiene y tu especialización no ve: al final de su fila, en gris (clic =
    -- añadirlo). Cada objeto en una sola fila, la primera; las filas que no salen, debajo.
    local others, byKey = {}, {}
    for _, g in ipairs(EB.GROUPS) do byKey[g.key] = g end
    for _, g in ipairs(EB.GROUPS) do
        if EB.GroupFits(g, spec) and not merged[g.key] then
            local fitSpec = spec
            if g.weapon == "off" then fitSpec = setmetatable({ weaponKind = spec.offKind }, { __index = spec }) end
            local row = present[g.key]
            local inRow = {}
            for _, c in ipairs(row and row.cells or {}) do inRow[c.item] = true end
            local cands = {}
            for _, item in ipairs(g.items) do
                -- (las armas: la misma piedra puede ir en las dos manos)
                local taken = g.weapon and inRow[item] or (not g.weapon and shown[item])
                -- (`addTo`: se ofrece en esa otra fila si tu clase la tiene, la Mangosta en 2% crítico)
                local target = item.addTo and byKey[item.addTo]
                if target and target ~= g and EB.GroupFits(target, spec) and not merged[item.addTo] then taken = true end
                if not taken and EB.ItemCanAdd(item, fitSpec) then
                    if not g.weapon then shown[item] = true end
                    inRow[item] = true
                    cands[#cands + 1] = { item = item, count = 0, clashes = {}, candidate = true }
                end
            end
            if #cands > 0 then
                if row then
                    for _, c in ipairs(cands) do row.cells[#row.cells + 1] = c end
                else
                    others[#others + 1] = { key = g.key, group = g, label = g.label, cells = cands, other = true }
                end
            end
        end
    end
    if #others > 0 then
        rows[#rows + 1] = { header = true, cells = {} }
        for _, row in ipairs(others) do rows[#rows + 1] = row end
    end
    return rows, spec, rule
end

-- Cambiar de pestaña (cada una recuerda su clase y especialización)
local tabButtons = {}
function EB.ReqSetTab(t)
    if t == "mine" and not MyTabAllowed() then t = "raid" end
    if t ~= tab then
        saved[tab] = { selClass, selChoice }
        tab = t
        local s2 = saved[t]
        selClass, selChoice = s2 and s2[1], s2 and s2[2]
    end
    if tab == "mine" then
        selClass = MyClass()
        if not selChoice then local cur = EB.CurrentChoice() selChoice = cur and cur.key or "1" end
    end
end
for i, t in ipairs({ "mine", "raid" }) do
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(110, 20)
    b:SetText(t == "mine" and L.MY_TAB or L.REQ_TAB)
    b:SetPoint("TOPRIGHT", -30 - (2 - i) * 114, -6)
    b.tab = t
    b:SetScript("OnClick", function(self)
        EB.ReqSetTab(self.tab)
        EB.RefreshRequirements()
        EB.ReqScrollTop()
    end)
    tabButtons[i] = b
end

function EB.ReqScrollTop() scroll:SetVerticalScroll(0) end

-- El ancho que cabe todo: la fila con más iconos de cualquier especialización
local function FixedWidth()
    local cells = 1
    for _, classFile in ipairs(CLASS_ORDER) do
        for _, c in ipairs(EB.SpecChoices(classFile)) do
            for _, row in ipairs((EB.RequirementRows(classFile, c.key))) do
                cells = math.max(cells, #row.cells)
            end
        end
    end
    -- (Mi panel enseña también las filas apagadas y los extras de tu clase)
    if MyTabAllowed() then
        for _, c in ipairs(EB.SpecChoices(MyClass())) do
            for _, row in ipairs((EB.MyPanelRows(MyClass(), c.key))) do
                cells = math.max(cells, #row.cells)
            end
        end
    end
    return math.max(440, PAD * 2 + MARK_W + LABEL_W + cells * (ICON + GAP) + 42)
end

function EB.RefreshRequirements()
    if not frame:IsShown() then return end
    fixedW = fixedW or FixedWidth()
    frame:SetSize(fixedW, WIN_H)
    EB.ApplyBgAlpha(frame)   -- (la misma opacidad que el panel: Opciones > General)
    if tab == "mine" and not MyTabAllowed() then EB.ReqSetTab("raid") end
    local mine = tab == "mine"
    for _, b in ipairs(tabButtons) do
        b:SetShown(MyTabAllowed())
        if b.tab == tab then b:Disable() b:LockHighlight() else b:Enable() b:UnlockHighlight() end
    end
    frame.title:SetText(mine and L.MY_TITLE or L.REQ_TITLE)
    -- (Mi panel: solo tu clase, así que sin la fila de clases y todo más arriba)
    local top = mine and -52 or 0
    frame.classLabel:SetShown(not mine)
    for _, b in ipairs(classButtons) do PaintSelected(b, b.classFile == selClass) b:SetShown(not mine) end
    frame.specLabel:SetPoint("TOPLEFT", PAD, -86 - top)
    frame.hint:SetPoint("TOPLEFT", PAD, -136 - top)
    scroll:SetPoint("TOPLEFT", PAD, -LIST_TOP - top)
    -- Especializaciones
    local choices = EB.SpecChoices(selClass)
    local found = false
    for _, c in ipairs(choices) do if c.key == selChoice then found = true end end
    if not found then selChoice = choices[1] and choices[1].key or "1" end
    for _, b in ipairs(specButtons) do b:Hide() b.text:Hide() end
    local x = PAD
    for i, c in ipairs(choices) do
        local b = SpecButton(i)
        b.key, b.name = c.key, EB.ChoiceName(c)
        if mine then b.changed = EB.HasMyRule(c.key) else b.changed = EB.HasRaidRule(selClass, c.key) end
        b.icon:SetTexture(EB.ChoiceIcon(c))
        b.mark:SetText(b.changed and "|cffffd100*|r" or "")
        b.text:SetText(b.name)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", x, -100 - top)
        PaintSelected(b, c.key == selChoice)
        b:Show() b.text:Show()
        x = x + SPEC_SIZE + 4 + (tonumber(b.text:GetStringWidth()) or 60) + 14
    end
    frame.hint:SetWidth(fixedW - PAD * 2)
    frame.hint:SetText(mine and L.MY_HINT or L.REQ_HINT)
    -- Filas
    local rows, spec, rule
    if mine then rows, spec, rule = EB.MyPanelRows(selClass, selChoice)
    else rows, spec, rule = EB.RequirementRows(selClass, selChoice) end
    for _, r in ipairs(rowFrames) do r:Hide() end
    local y = 0
    local role = spec and spec.role   -- (sin especialización no hay filas)
    for i, row in ipairs(rows) do
        local r = GetRow(i)
        r.group, r.role = row.group, role
        r.mark:SetShown(not row.header and not row.other)
        if row.header then
            r.mode = "off"
            r.label:SetText(L.MY_OTHERS)
            r.label:SetTextColor(1, 0.82, 0)
            r.label:SetWidth(fixedW - PAD * 2 - 40)
        elseif mine then
            if row.other then r.mode = "other"
            else r.mode = EB.MyRowOn(rule, row.group, role) and "req" or "off" end
            r.optIn = EB.IsOptIn(row.group, role)
        else
            r.mode = EB.RaidRowMode(rule, row.group, role)
        end
        r.mark.tex:SetTexture(MODE_TEX[r.mode])
        if not row.header then
        r.label:SetWidth(LABEL_W - 4)
        r.label:SetText(L["G_" .. (row.label or row.key)])
        end
        if row.header then -- (ya pintada)
        elseif row.other then r.label:SetTextColor(0.7, 0.7, 0.7)
        elseif r.mode == "req" then r.label:SetTextColor(1, 1, 1)
        elseif r.mode == "info" then r.label:SetTextColor(0.7, 0.7, 0.7)
        else r.label:SetTextColor(0.45, 0.45, 0.45) end
        for _, cell in ipairs(r.cells) do cell:Hide() end
        for c, rc in ipairs(row.cells) do
            local cell = GetCell(r, c)
            local id = rc.item.id
            cell.itemId, cell.rowKey, cell.mode = id, row.key, r.mode
            cell.weapon = (not mine) and row.group.weapon and true or nil
            cell.candidate, cell.added = rc.candidate, rc.added
            -- (Mi panel: lo que tu especialización no ve va detrás, separado)
            local x = MARK_W + LABEL_W + (c - 1) * (ICON + GAP)
            if mine then
                local firstCand = 0
                for k, rc2 in ipairs(row.cells) do if rc2.candidate then firstCand = k break end end
                if firstCand > 1 and c >= firstCand then x = x + 12 end
            end
            cell:ClearAllPoints()
            cell:SetPoint("LEFT", r, "LEFT", x, 0)
            if mine then cell.accepted = (not rc.candidate) and EB.MyItemShown(rule, row.key, id)
            else cell.accepted = EB.RaidRuleAccepts(rule, row.key, id) and EB.RaidItemAccepted(id) end
            cell.icon:SetTexture(EB.API_ItemIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark")
            local on = r.mode ~= "off" and (cell.accepted or cell.weapon)
            cell.icon:SetDesaturated(not on)
            cell.icon:SetAlpha(on and 1 or (r.mode == "off" and 0.3 or 0.45))
            -- (verde atenuado si vale y la fila es exigida; gris si solo informa)
            cell.ok:SetShown(on and true or false)
            if r.mode == "info" then cell.ok:SetColor(0.6, 0.6, 0.6, 0.6) else cell.ok:SetColor(0.25, 0.8, 0.25, 0.75) end
            cell:Show()
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, y)
        r:SetWidth(MARK_W + LABEL_W + math.max(1, #row.cells) * (ICON + GAP))
        r:Show()
        y = y - ICON - ROW_GAP
    end
    content:SetSize(fixedW - PAD - 30, math.max(1, -y))
    frame.foot:SetText(mine and L.MY_FOOT or L.REQ_FOOT)
    frame.foot:SetWidth(fixedW - PAD * 2 - 140)
end

-- Abrir la ventana (desde Opciones > Requisitos, el panel de banda o /eb requisitos)
function EB.OpenRequirements(classFile, choice)
    EB.ReqSetTab("raid")
    if classFile then selClass, selChoice = classFile, choice end
    if not selClass then
        local _, mine = UnitClass("player")
        selClass = EB.CLASS_TREES[mine] and mine or "WARRIOR"
        local cur = EB.CurrentChoice()
        selChoice = cur and cur.key or "1"
    end
    frame:Show()
    EB.RefreshRequirements()
end
-- Mi panel (Opciones > Filas, /eb mipanel): tu clase, en la especialización que llevas
function EB.OpenMyPanel()
    if not MyTabAllowed() then return EB.OpenRequirements() end
    EB.ReqSetTab("mine")
    local cur = EB.CurrentChoice()
    if cur then selChoice = cur.key end
    frame:Show()
    EB.RefreshRequirements()
    EB.ReqScrollTop()
end
function EB.ToggleRequirements()
    if frame:IsShown() then frame:Hide() else EB.OpenRequirements() end
end

-- Botón en la cabecera del panel de banda (engranaje, a la izquierda del de protección)
if EB.RaidHeaderAnchor then
    local b = CreateFrame("Button", nil, EB.RaidHeaderAnchor:GetParent())
    b:SetSize(18, 18)
    -- (el engranaje de Crafter's Journal, el mismo dibujo que en Opciones)
    if EB.StyleGear then EB.StyleGear(b)
    else b:SetNormalTexture("Interface\\Icons\\INV_Misc_Note_01") end
    b:SetPoint("RIGHT", EB.RaidHeaderAnchor, "LEFT", -8, 0)
    b:SetScript("OnClick", function() EB.ToggleRequirements() end)
    b:SetScript("OnEnter", function(self) Tip(self, L.REQ_TITLE, L.REQ_BTN_TIP) end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
