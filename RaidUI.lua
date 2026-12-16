-- Panel de banda: una fila por jugador con su especialización, N/M filas bien
-- y un icono por fila esencial (✓ puesto, amarillo lo lleva sin poner, ✗ falta, ? no se sabe).
local _, EB = ...
local L = EB.L

local ROW_H, ICON, PAD = 20, 18, 10
local NAME_W, SPEC_W, COUNT_W = 150, 20, 36   -- (nombres de dos palabras: si no caben, «...» y entero al pasar el ratón)
local CELL_W = 26   -- (ancho de cada columna: el icono; el nombre va encima en diagonal)
local HEAD_TILT = math.rad(55)   -- (cabeceras inclinadas, como MRT; con menos se pisan)
local MARK_W = 18   -- (✓ / ✗ / ? delante del nombre)
local VERDICT_TEX = {
    ok      = "Interface\\RaidFrame\\ReadyCheck-Ready",
    missing = "Interface\\RaidFrame\\ReadyCheck-NotReady",
    unknown = "Interface\\RaidFrame\\ReadyCheck-Waiting",
}
local HEAD_H = 54     -- (tira de cabeceras en diagonal)
local PER_COL = 20    -- (más de 20: dos columnas de 20; caben los 40 sin rueda)
local COL_GAP = 16
local STATUS_TEX = {
    active  = "Interface\\RaidFrame\\ReadyCheck-Ready",
    ready   = "Interface\\RaidFrame\\ReadyCheck-Waiting",
    missing = "Interface\\RaidFrame\\ReadyCheck-NotReady",
}
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local frame = CreateFrame("Frame", "ElixirBoardRaidFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
frame:SetSize(360, 120)
frame:SetPoint("CENTER", 0, 120)
frame:SetFrameStrata("MEDIUM")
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
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    ElixirBoardCharDB.raidPoint = { p, rp, x, y }
end)
tinsert(UISpecialFrames, "ElixirBoardRaidFrame")   -- (Escape lo cierra)

frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
frame.title:SetPoint("TOPLEFT", PAD, -9)
frame.title:SetText(L.RAID_TITLE)

local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
close:SetSize(24, 24)
close:SetPoint("TOPRIGHT", 0, 0)

local function HeaderButton(icon, tipTitle, tip, onClick)
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(18, 18)
    b:SetNormalTexture(icon)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b:SetScript("OnClick", onClick)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(tipTitle)
        GameTooltip:AddLine(tip, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end
local refreshBtn = HeaderButton("Interface\\Buttons\\UI-RefreshButton", L.RAID_REFRESH, L.RAID_REFRESH_TIP,
    function() EB.RequestRaidStatus() EB.RefreshRaid() end)
refreshBtn:SetPoint("RIGHT", close, "LEFT", -2, 0)
local announceBtn = HeaderButton("Interface\\Icons\\Ability_Warrior_RallyingCry", L.RAID_ANNOUNCE, L.RAID_ANNOUNCE_TIP,
    function() EB.AnnounceRaid() end)
announceBtn:SetPoint("RIGHT", refreshBtn, "LEFT", -4, 0)

-- Protección que se pide (columna Protección), a mano antes de cada jefe: icono de la poción y
-- nombre corto; al pulsar, menú Ninguna / escuelas. Es el mismo ajuste que
-- Opciones > Banda (ElixirBoardCharDB.raidProt).
local protBtn = CreateFrame("Button", nil, frame)
protBtn:SetHeight(18)
protBtn.icon = protBtn:CreateTexture(nil, "ARTWORK")
protBtn.icon:SetSize(16, 16)
protBtn.icon:SetPoint("LEFT", 1, 0)
protBtn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
protBtn.text = protBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
protBtn.text:SetPoint("LEFT", protBtn.icon, "RIGHT", 4, 0)
protBtn.arrow = protBtn:CreateTexture(nil, "ARTWORK")
protBtn.arrow:SetSize(12, 12)
protBtn.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
protBtn.arrow:SetRotation(-math.pi / 2)
protBtn.arrow:SetPoint("LEFT", protBtn.text, "RIGHT", 2, 0)
protBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
protBtn:SetPoint("RIGHT", announceBtn, "LEFT", -8, 0)
EB.RaidHeaderAnchor = protBtn   -- (el botón de Requisitos va a su izquierda)
local function SetRaidProt(v)
    ElixirBoardCharDB.raidProt = v
    EB.RefreshRaid()
    if EB.RefreshOptions then EB.RefreshOptions() end
end
local function PaintProtButton()
    local school, any = EB.RaidProtSchool()
    local id = school and EB.PROT_POTIONS[school]
    protBtn.icon:SetTexture(id and EB.API_ItemIcon(id) or "Interface\\Icons\\INV_Potion_25")
    protBtn.icon:SetDesaturated(id == nil)
    local name = school and (L["RAID_PROT_" .. school] .. " (" .. (any and L.PROT_ANY or L.PROT_GREATER) .. ")") or L.RAID_PROT_NONE
    protBtn.text:SetText(name)
    protBtn:SetWidth(16 + 4 + (protBtn.text:GetStringWidth() or 0) + 14)
end
protBtn:SetScript("OnClick", function(self)
    GameTooltip:Hide()
    local MU = rawget(_G, "MenuUtil")
    if not (MU and MU.CreateContextMenu) then EB.OpenOptions("raid") return end
    local current = ElixirBoardCharDB.raidProt
    MU.CreateContextMenu(self, function(_, root)
        -- (sin Auto: sin elegir = ninguna)
        root:CreateRadio(L.OPT_PROT_NONE, function() return current == nil or current == "none" end, function() SetRaidProt("none") end)
        for _, school in ipairs(EB.PROT_SCHOOLS) do
            local id, lesser = EB.PROT_POTIONS[school], EB.PROT_LESSER[school]
            root:CreateRadio("|T" .. tostring(EB.API_ItemIcon(id) or 134400) .. ":16|t " .. L["G_PROT_" .. school] .. " (" .. L.PROT_GREATER .. ")",
                function() return current == school end, function() SetRaidProt(school) end)
            if lesser then
                local key = school .. ":any"
                root:CreateRadio("|T" .. tostring(EB.API_ItemIcon(lesser) or 134400) .. ":16|t " .. L["G_PROT_" .. school] .. " (" .. L.PROT_ANY .. ")",
                    function() return current == key end, function() SetRaidProt(key) end)
            end
        end
    end)
end)
protBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(L.OPT_PROT)
    GameTooltip:AddLine(L.RAID_PROT_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
protBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

frame.footer = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
frame.footer:SetPoint("BOTTOMLEFT", PAD, 7)
frame.footer:SetJustifyH("LEFT")
-- (al pasar el ratón por el pie: qué se pierde sin el addon)
local footerHit = CreateFrame("Frame", nil, frame)
footerHit:SetPoint("TOPLEFT", frame.footer, "TOPLEFT", -2, 2)
footerHit:SetPoint("BOTTOMRIGHT", frame.footer, "BOTTOMRIGHT", 2, -2)
footerHit:EnableMouse(true)
footerHit:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("ElixirBoard")
    GameTooltip:AddLine(L.RAID_FOOTER_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
footerHit:SetScript("OnLeave", function() GameTooltip:Hide() end)

---------------------------------------------------------------------------
-- Filas
---------------------------------------------------------------------------
local rowFrames = {}
local roster = {}

local function StatusText(r)
    if r.status == "active" then return "|cff33ff33" .. L.RAID_ST_ACTIVE .. "|r" end
    if r.status == "ready" then return "|cffffd100" .. L.RAID_ST_READY .. "|r" end
    if r.lesserOnly then return "|cffff4444" .. L.RAID_ST_LESSER .. "|r" end
    if r.wrongItem then return "|cffff4444" .. L.RAID_ST_WRONG .. "|r" end
    if r.status == "missing" then return "|cffff4444" .. L.RAID_ST_MISSING .. "|r" end
    if r.status == "optional" then return "|cff999999" .. L.RAID_ST_OPTIONAL .. "|r" end
    return "|cff999999" .. L.RAID_ST_UNKNOWN .. "|r"
end

-- Lo que lleva en las bolsas (pociones, piedras, runas), que manda su ElixirBoard
-- (`shown`: objetos que ya salen arriba en el tooltip, para no repetirlos)
-- (`only`: solo los objetos de esa columna; una runa no sale en Protección ni una poción en Piedra)
local function AddBag(p, shown, only)
    if not p.bag then
        GameTooltip:AddLine(L.RAID_BAG_NONE, 0.6, 0.6, 0.6, true)
        return
    end
    if #p.bag == 0 then
        if not shown then GameTooltip:AddLine(L.RAID_BAG_EMPTY, 1, 0.3, 0.3) end
        return
    end
    local header = false
    for _, b in ipairs(p.bag) do
      if not (shown and shown[b.id]) and (not only or only[b.id]) then
        if not header then GameTooltip:AddLine(shown and L.RAID_BAG_MORE or L.RAID_BAG) header = true end
        local icon = EB.API_ItemIcon(b.id)
        local name = EB.API_ItemName(b.id) or ("item:" .. b.id)
        GameTooltip:AddDoubleLine((icon and ("|T" .. icon .. ":14|t ") or "") .. name, "x" .. b.n, 1, 1, 1, 1, 1, 1)
      end
    end
end

-- Cuántos lleva de un objeto (según su ElixirBoard)
local function BagCount(p, id)
    for _, b in ipairs(p and p.bag or {}) do if b.id == id then return b.n end end
end

-- Detalle de una celda: cada fila de ese tipo con su estado
local function IconOnEnter(self)
    local c = self.cellData
    if self.noAddon then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.player and self.player.name or "")
        GameTooltip:AddLine(L.RAID_BAG_NONE, 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
        return
    end
    if not c then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    -- Con Mayús: el tooltip del juego del objeto (el que lleva o el recomendado)
    if IsShiftKeyDown and IsShiftKeyDown() and c.icon and GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(c.icon)
        GameTooltip:Show()
        return
    end
    -- Cabecera: jugador, y la columna con cuántas lleva («Elixires 2/3»)
    GameTooltip:AddLine(self.player and self.player.name or "")
    local catLabel
    for _, cat in ipairs(EB.RAID_CATEGORIES) do if cat.key == c.cat then catLabel = L[cat.label] end end
    local ok, total = EB.CountOk(c.rows)
    GameTooltip:AddDoubleLine(catLabel or "", total > 0 and (ok .. "/" .. total) or "", 1, 0.82, 0, 1, 0.82, 0)
    -- Una línea por fila: «icono Fila: Objeto» y a la derecha su estado
    local shown = {}
    for _, r in ipairs(c.rows) do
        local icon, name
        if r.buffSpell then
            icon, name = EB.API_SpellIcon(r.buffSpell), EB.API_SpellName(r.buffSpell)
        elseif r.icon then
            icon, name = EB.API_ItemIcon(r.icon), EB.API_ItemName(r.icon) or ("item:" .. r.icon)
        end
        local rowLabel = L["G_" .. (r.label or r.key)]
        local left = "|T" .. (icon or QUESTION) .. ":14|t " .. rowLabel .. (name and (": |cffffffff" .. name .. "|r") or "")
        -- Pociones y piedras no se «ponen»: si las lleva, «En bolsas ×N»
        local status = StatusText(r)
        local n = r.stock and not r.worn and r.status == "active" and r.icon and BagCount(self.player, r.icon)
        if n then status = "|cff33ff33" .. L.RAID_ST_READY .. " x" .. n .. "|r" shown[r.icon] = true end
        GameTooltip:AddDoubleLine(left, status, 0.75, 0.75, 0.75)
    end
    if c.stock and self.player then AddBag(self.player, shown, EB.RaidCategoryItems(c.cat, c.rows)) end
    if c.icon then GameTooltip:AddLine(L.RAID_SHIFT_TIP, 0.5, 0.5, 0.5) end
    GameTooltip:Show()
end

-- Mayús cambia el tooltip al momento, sin tener que sacar y volver a meter el ratón
local shiftWatch = CreateFrame("Frame")
local hoveredCell
shiftWatch:SetScript("OnEvent", function(_, _, key)
    if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
    if hoveredCell and GameTooltip:IsOwned(hoveredCell) then
        GameTooltip:ClearLines()
        IconOnEnter(hoveredCell)
    end
end)
local function CellEnter(self)
    hoveredCell = self
    shiftWatch:RegisterEvent("MODIFIER_STATE_CHANGED")
    IconOnEnter(self)
end
local function CellLeave()
    hoveredCell = nil
    shiftWatch:UnregisterEvent("MODIFIER_STATE_CHANGED")
    GameTooltip:Hide()
end

local function NameOnEnter(self)
    local p = self.player
    if not p then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(p.name)
    if p.offline then GameTooltip:AddLine(L.RAID_OFFLINE, 0.6, 0.6, 0.6)
    elseif p.dead then GameTooltip:AddLine(L.RAID_DEAD, 1, 0.3, 0.3) end
    GameTooltip:AddLine(p.ok .. "/" .. p.total, 1, 1, 1)
    -- Qué le falta: solo las columnas que fallan y, en cada una, lo que haría falta
    -- (el objeto recomendado, o el que lleva si no vale; «en bolsas» si lo tiene sin usar)
    local missing = EB.MissingSummary(p)
    if #missing == 0 then
        if p.total > 0 and not p.offline then GameTooltip:AddLine(L.RAID_PLAYER_ALL_OK, 0.2, 1, 0.2) end
    else
        GameTooltip:AddLine(L.RAID_MISSING_HEAD, 1, 0.3, 0.3)
        for _, c in ipairs(missing) do
            local parts = {}
            for _, r in ipairs(c.rows) do
                local icon, name
                if r.icon then icon, name = EB.API_ItemIcon(r.icon), EB.API_ItemName(r.icon) end
                local txt = (icon and ("|T" .. icon .. ":14|t ") or "") .. (name or L["G_" .. (r.label or r.key)])
                if r.wrongItem then txt = txt .. " |cffff4444(" .. L.RAID_ST_WRONG .. ")|r"
                elseif r.status == "ready" then txt = txt .. " |cffffd100(" .. L.RAID_ST_READY .. ")|r" end
                parts[#parts + 1] = txt
            end
            GameTooltip:AddLine("|cffffd100" .. L[c.label] .. ":|r " .. table.concat(parts, ", "), 1, 1, 1, true)
        end
    end
    GameTooltip:Show()
end

local function SpecOnClick(self)
    local p = self.player
    if not p or p.source == "addon" then return end   -- (la manda su ElixirBoard: es exacta)
    local MU = rawget(_G, "MenuUtil")
    if not (MU and MU.CreateContextMenu) then return end
    MU.CreateContextMenu(self, function(_, root)
        root:CreateTitle(p.name)
        for _, c in ipairs(EB.SpecChoices(p.class)) do
            root:CreateRadio("|T" .. EB.ChoiceIcon(c) .. ":16|t " .. EB.ChoiceName(c),
                function() return p.choice == c.key end,
                function() EB.SetRaidSpec(p.name, c.key) end)
        end
        if p.source == "manual" then
            root:CreateButton(L.RAID_SPEC_RESET, function() EB.SetRaidSpec(p.name, nil) end)
        end
    end)
end

local function SpecOnEnter(self)
    local p = self.player
    if not p then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local c = { class = p.class, tree = p.spec.tab or 1, role = p.spec.role }
    c.extra = p.choice and p.choice:find(":", 1, true) ~= nil
    GameTooltip:AddLine(EB.ChoiceName(c))
    GameTooltip:AddLine(L["RAID_SRC_" .. p.source:upper()], 1, 1, 1, true)
    if p.source ~= "addon" then GameTooltip:AddLine(L.RAID_SPEC_TIP, 0.6, 0.6, 0.6, true) end
    GameTooltip:Show()
end

local function GetRow(i)
    local r = rowFrames[i]
    if r then return r end
    r = CreateFrame("Frame", nil, frame)
    r:SetHeight(ROW_H)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.04 or 0)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.verdict = r:CreateTexture(nil, "OVERLAY")
    r.verdict:SetSize(16, 16)
    r.verdict:SetPoint("LEFT", 0, 0)
    r.name:SetPoint("LEFT", MARK_W, 0)
    r.name:SetWidth(NAME_W - MARK_W)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.hit = CreateFrame("Frame", nil, r)   -- (ratón sobre el nombre: lo que lleva)
    r.hit:SetPoint("TOPLEFT")
    r.hit:SetSize(NAME_W, ROW_H)
    r.hit:EnableMouse(true)
    r.hit:SetScript("OnEnter", NameOnEnter)
    r.hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.spec = CreateFrame("Button", nil, r)
    r.spec:SetSize(16, 16)
    r.spec:SetPoint("LEFT", NAME_W, 0)
    r.spec.icon = r.spec:CreateTexture(nil, "ARTWORK")
    r.spec.icon:SetAllPoints()
    r.spec.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    r.spec:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.spec:SetScript("OnClick", SpecOnClick)
    r.spec:SetScript("OnEnter", SpecOnEnter)
    r.spec:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.count = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.count:SetPoint("LEFT", NAME_W + SPEC_W, 0)
    r.count:SetWidth(COUNT_W)
    r.count:SetJustifyH("CENTER")
    r.icons = {}
    -- (sin iconos: «fuera de alcance», «sin datos»...)
    r.note = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.note:SetPoint("LEFT", NAME_W + SPEC_W + COUNT_W, 0)
    r.note:SetJustifyH("LEFT")
    rowFrames[i] = r
    return r
end

local function GetIcon(r, j)
    local b = r.icons[j]
    if b then return b end
    b = CreateFrame("Frame", nil, r)
    b:SetSize(ICON, ICON)
    b:SetPoint("LEFT", NAME_W + SPEC_W + COUNT_W + (j - 1) * CELL_W + (CELL_W - ICON) / 2, 0)   -- (columna j)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.mark = b:CreateTexture(nil, "OVERLAY")
    b.mark:SetSize(12, 12)
    b.mark:SetPoint("BOTTOMRIGHT", 3, -3)
    b:EnableMouse(true)
    b:SetScript("OnEnter", CellEnter)
    b:SetScript("OnLeave", CellLeave)
    r.icons[j] = b
    return b
end

-- Sin el addon, armas y bolsas no se ven: un «–» gris (no es un fallo)
local function PaintNoAddon(b)
    b.cellData, b.noAddon = nil, true
    b.icon:Hide()
    b.mark:Hide()
    if not b.dash then
        b.dash = b:CreateFontString(nil, "OVERLAY", "GameFontDisable")
        b.dash:SetPoint("CENTER")
        b.dash:SetText("-")
    end
    b.dash:Show()
end

local function PaintIcon(b, r, dim)
    b.cellData, b.noAddon = r, nil
    b.icon:Show()
    if b.dash then b.dash:Hide() end
    local tex = r.buffSpell and EB.API_SpellIcon(r.buffSpell) or (r.icon and EB.API_ItemIcon(r.icon)) or QUESTION
    b.icon:SetTexture(tex)
    -- Lo puesto, apagado con su ✓; lo que falta (✗ o amarillo), a todo color para que destaque;
    -- lo que no se sabe, gris
    -- (lo puesto, apagado y sin marca: ya se entiende que está bien)
    b.icon:SetDesaturated(dim or r.status == "active" or r.status == "unknown")
    b.icon:SetAlpha(r.status == "active" and 0.3 or r.status == "unknown" and 0.25 or 1)
    b.mark:SetTexture(STATUS_TEX[r.status])
    b.mark:SetShown(r.status ~= "active" and STATUS_TEX[r.status] ~= nil)
    b.mark:SetDesaturated(dim and true or false)
end

-- Cabecera de cada columna: icono del grupo (el primer objeto) y su nombre al pasar el ratón
local headers = {}
local function GetHeader(i)
    local h = headers[i]
    if h then return h end
    -- (texto, como MRT: «Frasco», «Elixires»...)
    h = CreateFrame("Frame", nil, frame)
    -- (la cabecera es un texto girado que sale de la esquina de abajo a la izquierda de su
    -- columna hacia arriba a la derecha; sin giro en el cliente, recto)
    h:SetSize(CELL_W, 14)
    h.text = h:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local font = h.text:GetFont()
    if font then h.text:SetFont(font, 12, "OUTLINE") end   -- (blanco con contorno: se lee sobre cualquier fondo)
    h.text:SetJustifyH("LEFT")
    h.text:SetWordWrap(false)
    if h.text.SetRotation then pcall(h.text.SetRotation, h.text, HEAD_TILT) end
    headers[i] = h
    return h
end

local function Paint()
    frame:SetScale(ElixirBoardCharDB.scale or 1)
    local columns = EB.RaidColumns(roster)
    local colOf = {}
    for j, c in ipairs(columns) do colOf[c.key] = j end
    local maxIcons = math.max(1, #columns)
    local colW = NAME_W + SPEC_W + COUNT_W + maxIcons * CELL_W
    local cols = #roster > PER_COL and 2 or 1
    local perCol = cols == 2 and math.ceil(#roster / 2) or #roster
    local shown = #roster
    local withAddon, ready, counted = 0, 0, 0
    for _, p in ipairs(roster) do if p.hasAddon then withAddon = withAddon + 1 end end
    for i = 1, shown do
        local p = roster[i]
        local r = GetRow(i)
        local col, line = math.floor((i - 1) / math.max(1, perCol)), (i - 1) % math.max(1, perCol)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", PAD + col * (colW + COL_GAP), -30 - HEAD_H - line * ROW_H)
        r:SetWidth(colW)
        -- Fondo con el color de su clase, suave (como MRT); alternando un poco para seguir la fila
        local color = (RAID_CLASS_COLORS or {})[p.class]
        if color and not ElixirBoardCharDB.raidNoClassBg then r.bg:SetColorTexture(color.r, color.g, color.b, line % 2 == 1 and 0.16 or 0.11)
        else r.bg:SetColorTexture(1, 1, 1, line % 2 == 1 and 0.04 or 0) end
        local name = p.name
        if p.offline then name = name .. " |cff999999(" .. L.RAID_OFFLINE .. ")|r"
        elseif p.dead then name = name .. " |cffff4444(" .. L.RAID_DEAD .. ")|r" end
        r.name:SetText(name)
        if color then r.name:SetTextColor(color.r, color.g, color.b) else r.name:SetTextColor(1, 1, 1) end
        r.name:SetAlpha((p.offline or p.far) and 0.5 or 1)
        r.spec.player = p
        r.hit.player = p
        local verdict = EB.RaidVerdict(p)
        if verdict == "ok" then ready = ready + 1 end
        if verdict then counted = counted + 1 end
        r.verdict:SetTexture(verdict and VERDICT_TEX[verdict] or nil)
        r.verdict:SetShown(verdict ~= nil)
        local c = { class = p.class, tree = p.spec.tab or 1, role = p.spec.role }
        c.extra = p.choice and p.choice:find(":", 1, true) ~= nil
        r.spec.icon:SetTexture(EB.ChoiceIcon(c))
        r.spec.icon:SetDesaturated(p.source == "guess")   -- (deducida: en gris)
        local missing = p.total - p.ok
        local hex = p.total == 0 and "999999" or missing == 0 and "33ff33" or missing <= 2 and "ffd100" or "ff4444"
        r.count:SetText("|cff" .. hex .. p.ok .. "/" .. p.total .. "|r")
        for _, b in ipairs(r.icons) do b:Hide() end
        -- Sin nada que enseñar (fuera de alcance sin addon, desconectado): un texto
        -- (desconectado: ya lo dice el nombre)
        local note = p.offline and "" or (p.total == 0 and (p.far and L.RAID_FAR or L.RAID_NODATA)) or nil
        r.note:SetText(note or "")
        r.note:SetShown(note ~= nil)
        if not note then
            local cells = EB.RaidCells(p)
            for cat, cell in pairs(cells) do
                local j = colOf[cat]
                if j then
                    local b = GetIcon(r, j)
                    b.player = p
                    PaintIcon(b, cell, p.dead)
                    b:SetShown(cell.status ~= "optional")   -- (piedra que no lleva: vacía)
                end
            end
            if not p.hasAddon then
                for _, cat in ipairs({ "WEAPON", "POTION", "STONES", "PROT" }) do
                    local j = colOf[cat]
                    if j and not cells[cat] then   -- (protección: sí se ve si ya se la ha tomado)
                        local b = GetIcon(r, j)
                        b.player = p
                        PaintNoAddon(b)
                        b:Show()
                    end
                end
            end
        end
        r:SetAlpha((p.offline or p.dead) and 0.4 or 1)   -- (al final y apagados, iconos en gris)
        r:Show()
    end
    for i = shown + 1, #rowFrames do rowFrames[i]:Hide() end
    -- Cabeceras (una tira por columna de jugadores)
    local nh = 0
    for col = 0, cols - 1 do
        for j, cat in ipairs(columns) do
            nh = nh + 1
            local h = GetHeader(nh)
            h.cat = cat
            h.text:SetText(L[cat.label])
            -- (en Forever el giro es sobre el inicio del texto: se ancla su lado izquierdo justo
            -- encima del centro del icono y sube hacia la derecha)
            h.text:ClearAllPoints()
            h.text:SetPoint("LEFT", h, "BOTTOMLEFT", CELL_W / 2 - 2, 4)
            h:ClearAllPoints()
            h:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", PAD + col * (colW + COL_GAP) + NAME_W + SPEC_W + COUNT_W + (j - 1) * CELL_W, -30 - HEAD_H)
            h:Show()
        end
    end
    for i = nh + 1, #headers do headers[i]:Hide() end
    -- (+ sitio a la derecha para la última cabecera inclinada)
    frame:SetWidth(math.max(360, PAD * 2 + cols * colW + (cols - 1) * COL_GAP + 30))
    local footer = string.format(withAddon < #roster and L.RAID_FOOTER_SOME or L.RAID_FOOTER, withAddon, #roster)
    if #roster == 0 then footer = L.RAID_EMPTY end
    frame.footer:SetText(footer)
    -- Arriba, cuántos llevan todo (sin contar desconectados), como el «7/20» de MRT
    local hex = (counted > 0 and ready == counted) and "33ff33" or "ffd100"
    frame.title:SetText(L.RAID_TITLE .. "   |cff" .. hex .. ready .. "/" .. counted .. "|r")
    PaintProtButton()
    frame:SetHeight(30 + HEAD_H + math.max(1, perCol) * ROW_H + 26)
end

function EB.RefreshRaid()
    if not frame:IsShown() then return end
    EB.ApplyBgAlpha(frame)
    if InCombatLockdown and InCombatLockdown() then return end   -- (congelado: se pone al día al salir)
    local ok, list = pcall(EB.RaidRoster)
    if ok then roster = list else EB.lastError = tostring(list) end
    pcall(Paint)
end

-- Abrir / cerrar (nil: cambiar). El ready check lo abre con true.
function EB.ShowRaid(show, noRequest)
    if show == nil then show = not frame:IsShown() end
    -- (sin grupo también se abre, solo contigo: para verlo y probarlo)
    frame:SetShown(show)
    if show then
        if not noRequest then EB.RequestRaidStatus() end
        EB.RefreshRaid()
        -- (las respuestas llegan en 1-2 s: se repinta al llegar cada una y otra vez al final)
        C_Timer.After(3, EB.RefreshRaid)
    end
end

-- Mientras se ve (y fuera de combate), se pone al día cada 3 s: buffs que se ponen o se
-- acaban. Solo se recalcula quien ha cambiado. Cerrado, no corre nada.
local tick = 0
frame:SetScript("OnUpdate", function(_, elapsed)
    tick = tick + elapsed
    if tick < 3 then return end
    tick = 0
    EB.RefreshRaid()
end)

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    local p = ElixirBoardCharDB and ElixirBoardCharDB.raidPoint
    if p then
        frame:ClearAllPoints()
        frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    end
end)
