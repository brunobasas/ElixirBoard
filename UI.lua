-- Panel movible: una fila por grupo, iconos como en la bolsa (gris si no lo tienes).
local _, EB = ...
local L = EB.L

local ICON, GAP, LABEL_W, PAD, ROW_GAP = 30, 4, 112, 10, 6
local HEADER_W = 100      -- lo mínimo en grande (la cabecera solo lleva el botón de tamaño)
local COMPACT_W = 22 + ICON + PAD * 2   -- modo pequeño: estado + un icono por fila
local TIMER_W = 34        -- cuenta atrás a la derecha de los iconos ("1h 2m" cabe justo)
local MIN_CELLS = 1       -- el ancho se ajusta a la fila con más iconos a la vista
local STATUS_TEX = {
    active  = "Interface\\RaidFrame\\ReadyCheck-Ready",
    ready   = "Interface\\RaidFrame\\ReadyCheck-Waiting",
    missing = "Interface\\RaidFrame\\ReadyCheck-NotReady",
}
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local frame = CreateFrame("Frame", "ElixirBoardFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
local function FrameWidth(cells)
    return math.max(HEADER_W, LABEL_W + PAD * 2 + 22 + math.max(MIN_CELLS, cells) * (ICON + GAP))
end
frame:SetSize(FrameWidth(MIN_CELLS), 100)
frame:SetPoint("CENTER")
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
frame:SetScript("OnDragStart", function(self)
    if not ElixirBoardCharDB.locked and not (InCombatLockdown and InCombatLockdown()) then self:StartMoving() end
end)
-- Ancla: la esquina de arriba del lado contrario al botón de plegar. Con el botón a la
-- derecha (por defecto) el borde izquierdo no se mueve al plegar ni al cambiar de ancho;
-- con el botón a la izquierda, el derecho. ElixirBoardCharDB.collapseSide: nil (Auto: el
-- botón va al lado de fuera según la mitad de la pantalla donde sueltas el panel),
-- "left" o "right".
local autoLeft = false
local autoBottom = false   -- (el panel está en la mitad de abajo de la pantalla)
function EB.Horizontal() return ElixirBoardCharDB and ElixirBoardCharDB.horizontal and true or false end
function EB.ButtonLeft()
    local side = ElixirBoardCharDB and ElixirBoardCharDB.collapseSide
    if side then return side == "left" end
    return autoLeft
end
-- Horizontal: lo mismo en el eje Y. ElixirBoardCharDB.collapseSideY: nil (Auto: arriba de la
-- pantalla el panel se ancla por arriba y el botón va abajo; abajo, al revés), "top" o "bottom".
function EB.ButtonTop()
    local side = ElixirBoardCharDB and ElixirBoardCharDB.collapseSideY
    if side then return side == "top" end
    return autoBottom
end
-- `recompute`: en Auto, mira de nuevo en qué mitad está (al soltarlo, al cargar, al elegir
-- Auto); al plegar no, para que el botón no cambie de lado
function EB.Reanchor(recompute)
    local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    if not (left and right and top and bottom) then return end
    if recompute then
        local cx = (left + right) / 2 * frame:GetEffectiveScale()
        local screen = UIParent:GetWidth() * UIParent:GetEffectiveScale()
        autoLeft = cx > screen / 2
        local cy = (top + bottom) / 2 * frame:GetEffectiveScale()
        autoBottom = cy < UIParent:GetHeight() * UIParent:GetEffectiveScale() / 2
    end
    local point, x, y
    if EB.Horizontal() then
        -- (se ancla por el borde contrario al botón; de lado, por el de fuera de la pantalla)
        local fromBottom = EB.ButtonTop()
        point = (fromBottom and "BOTTOM" or "TOP") .. (autoLeft and "RIGHT" or "LEFT")
        x, y = autoLeft and right or left, fromBottom and bottom or top
    else
        local buttonLeft = EB.ButtonLeft()
        point = buttonLeft and "TOPRIGHT" or "TOPLEFT"
        x, y = buttonLeft and right or left, top
    end
    frame:ClearAllPoints()
    frame:SetPoint(point, UIParent, "BOTTOMLEFT", x, y)
    ElixirBoardCharDB.point = { point, "BOTTOMLEFT", x, y }
    return true
end
local anchored = false   -- (al entrar el panel puede no tener medidas aún: se ancla al primer refresco)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    EB.Reanchor(true)
    if EB.Refresh then EB.Refresh() end
end)
-- (sin ✕ ni Esc: se abre y se cierra con el botón del minimapa o /eb)

-- Cabecera: solo el botón de tamaño (grande / pequeño). Sin título, rol, engranaje ni ✕:
-- el panel se abre y se cierra con el botón del minimapa o /eb; las opciones se abren con clic derecho en el botón del minimapa o /eb options.

-- Grande / pequeño: el pequeño es una columna con el estado y un icono por fila
local sizeBtn = CreateFrame("Button", nil, frame)
sizeBtn:SetSize(18, 18)
sizeBtn:SetPoint("TOPRIGHT", -6, -6)
local function SizeArrows()
    local db = ElixirBoardCharDB or {}
    -- El botón va en la esquina contraria al ancla. Flecha hacia el ancla para hacerlo
    -- pequeño, hacia fuera para hacerlo grande (con el botón a la izquierda, al revés).
    -- En horizontal, igual pero arriba / abajo: el botón en la columna de botones de la izquierda.
    sizeBtn:ClearAllPoints()
    local base, rot
    if EB.Horizontal() then
        local buttonTop = EB.ButtonTop()
        if buttonTop then sizeBtn:SetPoint("TOPLEFT", 6, -6) else sizeBtn:SetPoint("BOTTOMLEFT", 6, 6) end
        -- (flecha a la izquierda girada = arriba; a la derecha girada = abajo)
        local up = (db.compact and true or false) == buttonTop
        base = up and "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-" or "Interface\\Buttons\\UI-SpellbookIcon-NextPage-"
        rot = -math.pi / 2
    else
        local buttonLeft = EB.ButtonLeft()
        if buttonLeft then sizeBtn:SetPoint("TOPLEFT", 6, -6) else sizeBtn:SetPoint("TOPRIGHT", -6, -6) end
        local outward = (db.compact and true or false) ~= buttonLeft
        base = outward and "Interface\\Buttons\\UI-SpellbookIcon-NextPage-" or "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-"
        rot = 0
    end
    sizeBtn:SetNormalTexture(base .. "Up")
    sizeBtn:SetPushedTexture(base .. "Down")
    sizeBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    sizeBtn:GetNormalTexture():SetRotation(rot)
    sizeBtn:GetPushedTexture():SetRotation(rot)
end
sizeBtn:SetScript("OnClick", function()
    GameTooltip:Hide()
    if InCombatLockdown and InCombatLockdown() then return end
    -- (el lado del ancla se queda quieto: el panel encoge hacia él)
    EB.Reanchor()
    ElixirBoardCharDB.compact = not ElixirBoardCharDB.compact or nil
    EB.Refresh()
end)
sizeBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(ElixirBoardCharDB.compact and L.SIZE_BIG or L.SIZE_SMALL)
    GameTooltip:AddLine(L.SIZE_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
sizeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Selector de especialización (en la cabecera, en el lado contrario al botón de plegar):
-- icono y nombre de la que se usa; en el modo pequeño, solo el icono. Al pulsarlo, menú con
-- Auto (por talentos) y las de tu clase. Así se ve enseguida si se detectó mal.
local specBtn = CreateFrame("Button", nil, frame)
specBtn:SetHeight(18)
specBtn.icon = specBtn:CreateTexture(nil, "ARTWORK")
specBtn.icon:SetSize(16, 16)
specBtn.icon:SetPoint("LEFT", 1, 0)
specBtn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
specBtn.text = specBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
specBtn.text:SetPoint("LEFT", specBtn.icon, "RIGHT", 4, 0)
specBtn.arrow = specBtn:CreateTexture(nil, "ARTWORK")
specBtn.arrow:SetSize(12, 12)
specBtn.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
specBtn.arrow:SetRotation(-math.pi / 2)
specBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
local function PaintSpecButton()
    -- (plegado no sale: su sitio es para la corona; sigue en el panel grande y en Opciones)
    specBtn:SetShown(not ElixirBoardCharDB.hideSpecButton and not ElixirBoardCharDB.compact)
    local c = EB.CurrentChoice()
    local compact = ElixirBoardCharDB.compact or EB.Horizontal()
    specBtn.icon:SetTexture(c and EB.ChoiceIcon(c) or QUESTION)
    specBtn.text:SetText(c and EB.ChoiceName(c) or "")
    specBtn.text:SetShown(not compact)
    specBtn.arrow:ClearAllPoints()
    specBtn.arrow:SetPoint("LEFT", compact and specBtn.icon or specBtn.text, "RIGHT", 2, 0)
    specBtn:SetWidth(compact and 30 or math.min(150, 16 + 4 + (specBtn.text:GetStringWidth() or 0) + 16))
    specBtn:ClearAllPoints()
    if EB.Horizontal() then
        -- (horizontal: columna de botones a un lado, el selector arriba)
        specBtn:SetWidth(18)
        specBtn.arrow:Hide()
        if EB.ButtonTop() then specBtn:SetPoint("BOTTOMLEFT", 6, 6) else specBtn:SetPoint("TOPLEFT", 6, -6) end
        return
    end
    specBtn.arrow:Show()
    if EB.ButtonLeft() then specBtn:SetPoint("TOPRIGHT", -6, -6) else specBtn:SetPoint("TOPLEFT", 6, -6) end
end
specBtn:SetScript("OnClick", function(self)
    GameTooltip:Hide()
    local _, classFile = UnitClass("player")
    local choices = EB.SpecChoices(classFile)
    local MU = rawget(_G, "MenuUtil")
    if not (MU and MU.CreateContextMenu) then EB.OpenOptions("role") return end
    local current = EB.CurrentChoice()
    MU.CreateContextMenu(self, function(_, root)
        for _, c in ipairs(choices) do
            root:CreateRadio("|T" .. EB.ChoiceIcon(c) .. ":16|t " .. EB.ChoiceName(c),
                function() return current and current.key == c.key end,
                function() EB.SetSpecChoice(c.key) end)
        end
    end)
end)
specBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(L.OPT_CAT_ROLE)
    GameTooltip:AddLine(L.SPEC_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
specBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Lista de la compra (Auctionator): solo con la subasta abierta y Auctionator cargado,
-- junto al botón de plegar. Fuera de la subasta el panel no cambia.
local shopBtn = CreateFrame("Button", nil, frame)
shopBtn:SetSize(18, 18)
shopBtn:SetNormalTexture("Interface\\Icons\\INV_Misc_Coin_01")
shopBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
shopBtn:Hide()
local ahOpen = false
-- Aviso de la primera vez (globo de ayuda de Blizzard con flecha al botón). Se guarda en
-- ElixirBoardCharDB.shopTipSeen al cerrarlo con la X o al pulsar el botón.
local function ShopTipSeen()
    ElixirBoardCharDB.shopTipSeen = true
end
local function ShowShopTip()
    local HT = rawget(_G, "HelpTip")
    if ElixirBoardCharDB.shopTipSeen or not HT or not HT.Show or not shopBtn:IsVisible() then return end
    if HT.IsShowing and HT:IsShowing(frame, L.SHOP_FIRST) then return end
    pcall(HT.Show, HT, frame, {
        text = L.SHOP_FIRST,
        buttonStyle = HT.ButtonStyle and HT.ButtonStyle.Close,
        targetPoint = HT.Point and HT.Point.TopEdgeCenter,
        alignment = HT.Alignment and HT.Alignment.Center,
        autoHorizontalSlide = true,
        onAcknowledgeCallback = ShopTipSeen,
        onHideCallback = function(acknowledged, _, reason)
            -- (X o clic: visto; si se esconde porque cierras la subasta, sale la próxima vez)
            if acknowledged or reason == (HT.HideReason and HT.HideReason.Closed) then ShopTipSeen() end
        end,
    }, shopBtn)
end
local function HideShopTip()
    local HT = rawget(_G, "HelpTip")
    if HT and HT.Hide then pcall(HT.Hide, HT, frame, L.SHOP_FIRST) end
end
local function PlaceShop()
    shopBtn:ClearAllPoints()
    if EB.Horizontal() then
        -- (junto al de plegar, hacia el centro de la columna de botones)
        if EB.ButtonTop() then shopBtn:SetPoint("TOP", sizeBtn, "BOTTOM", 0, -4)
        else shopBtn:SetPoint("BOTTOM", sizeBtn, "TOP", 0, 4) end
    else
        shopBtn:SetPoint("RIGHT", sizeBtn, EB.ButtonLeft() and "RIGHT" or "LEFT", EB.ButtonLeft() and 22 or -4, 0)
    end
    shopBtn:SetShown(ahOpen and EB.HasAuctionator())
    if shopBtn:IsShown() then ShowShopTip() else HideShopTip() end
end
-- Panel de banda (Opciones > Banda, apagado por defecto): botón de corona junto al de
-- plegar (o al de la compra), estando en grupo (sin hacer falta ser líder). Plegado, ocupa el
-- sitio del selector de especialización, que entonces no sale.
local raidBtn = CreateFrame("Button", nil, frame)
raidBtn:SetSize(16, 16)
raidBtn:SetNormalTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
raidBtn:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
raidBtn:Hide()
function EB.PaintRaidButton()
    local show = EB.RaidPanelAllowed and EB.RaidPanelAllowed()
    raidBtn:ClearAllPoints()
    local nextTo = shopBtn:IsShown() and shopBtn or sizeBtn
    if EB.Horizontal() then
        if EB.ButtonTop() then raidBtn:SetPoint("TOP", nextTo, "BOTTOM", 0, -4)
        else raidBtn:SetPoint("BOTTOM", nextTo, "TOP", 0, 4) end
    elseif EB.ButtonLeft() then
        raidBtn:SetPoint("LEFT", nextTo, "RIGHT", 4, 0)
    else
        raidBtn:SetPoint("RIGHT", nextTo, "LEFT", -4, 0)
    end
    raidBtn:SetShown(show and true or false)
end
raidBtn:SetScript("OnClick", function() if EB.ShowRaid then EB.ShowRaid() end end)
raidBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(L.RAID_TITLE)
    GameTooltip:AddLine(L.RAID_BUTTON_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
raidBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

shopBtn:SetScript("OnClick", function()
    ShopTipSeen()
    HideShopTip()
    EB.Shop()
end)
shopBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(L.SHOP)
    GameTooltip:AddLine(L.SHOP_TIP, 1, 1, 1, true)
    GameTooltip:Show()
end)
shopBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
local ahWatch = CreateFrame("Frame")
ahWatch:RegisterEvent("AUCTION_HOUSE_SHOW")
ahWatch:RegisterEvent("AUCTION_HOUSE_CLOSED")
ahWatch:SetScript("OnEvent", function(_, event)
    ahOpen = event == "AUCTION_HOUSE_SHOW"
    PlaceShop()
end)


---------------------------------------------------------------------------
-- Celdas y filas
---------------------------------------------------------------------------

local state   -- último estado leído, para los tooltips

local function CellOnEnter(self)
    if self.spellId then   -- el buff de clase que ocupa la fila
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if not (GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID, GameTooltip, self.spellId)) then
            GameTooltip:SetText(tostring(EB.API_SpellName(self.spellId)))
        end
        GameTooltip:Show()
        return
    end
    local cell = self.cell
    if not cell then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if not (GameTooltip.SetItemByID and pcall(GameTooltip.SetItemByID, GameTooltip, cell.item.id)) then
        pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. cell.item.id)
    end
    GameTooltip:AddLine(" ")
    if cell.count > 0 then
        GameTooltip:AddLine(L.IN_BAGS:format(cell.count), 1, 1, 1)
        local weapon = cell.item.groups[1] == "WEAPON" or cell.item.groups[1] == "POISON"
        GameTooltip:AddLine(weapon and L.CLICK_APPLY or L.CLICK_USE, 0.4, 0.8, 1)
    else
        GameTooltip:AddLine(L.NONE_IN_BAGS, 0.6, 0.6, 0.6)
    end
    if cell.active then
        local left = cell.active.expires and cell.active.expires > 0 and (cell.active.expires - GetTime())
        GameTooltip:AddLine(left and L.ACTIVE:format(EB.FormatTime(left)) or L.ACTIVE_NOTIME, 0.2, 1, 0.2)
    end
    for _, other in ipairs(cell.clashes) do
        GameTooltip:AddLine(L.CLASHES:format(other), 1, 0.3, 0.3, true)
    end
    if self.rowKey then
        local pinned = EB.PinOf(self.rowKey) == cell.item.id
        GameTooltip:AddLine(pinned and L.CLICK_UNPIN or L.CLICK_PIN, 0.4, 0.8, 1)
    end
    GameTooltip:Show()
end

-- Cada icono es un botón seguro: clic = usar el objeto, igual que en la bolsa (beber,
-- comer; aceites y piedras sacan el cursor para elegir el arma). Por eso el panel no se
-- recoloca en combate (lo prohíbe el juego): se queda como está y se pone al día al salir.
local function CreateCell(parent)
    local b = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetSize(ICON, ICON)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    -- Reutilización (las pociones comparten 2 min: se ve en toda la fila)
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints()
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    b.count:SetPoint("BOTTOMRIGHT", -1, 1)
    -- Borde verde: buff activo
    b.glow = b:CreateTexture(nil, "OVERLAY")
    b.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    b.glow:SetBlendMode("ADD")
    b.glow:SetVertexColor(0.2, 1, 0.2)
    b.glow:SetPoint("CENTER")
    b.glow:SetSize(ICON * 1.8, ICON * 1.8)
    -- Aspa roja: choca con un buff que ya tienes
    b.clash = b:CreateTexture(nil, "OVERLAY")
    b.clash:SetTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
    b.clash:SetSize(14, 14)
    b.clash:SetPoint("TOPRIGHT", 2, 2)
    -- Marco verde fino alrededor del icono: el objeto fijado para el modo pequeño
    -- (distinto del brillo de buff activo, que es difuso)
    b.pin = CreateFrame("Frame", nil, b)
    b.pin:SetAllPoints()
    b.pin:SetFrameLevel(b:GetFrameLevel() + 3)
    local T = 2
    for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, T }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, T },
                         { "TOPLEFT", "BOTTOMLEFT", T, nil }, { "TOPRIGHT", "BOTTOMRIGHT", T, nil } }) do
        local t = b.pin:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(0.25, 1, 0.25, 1)
        t:SetPoint(e[1]); t:SetPoint(e[2])
        if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
    end
    b.pin:Hide()
    b:SetScript("OnEnter", CellOnEnter)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Clic derecho (no seguro: el objeto solo se usa con el izquierdo, "type1"):
    -- fija este objeto como el que se ve en el modo pequeño; otra vez, lo quita.
    b:HookScript("OnClick", function(self, button, down)
        if button ~= "RightButton" or down or not self.cell or not self.rowKey then return end
        EB.TogglePin(self.rowKey, self.cell.item.id)
        if GameTooltip:IsOwned(self) then CellOnEnter(self) end
    end)
    return b
end

local function RowOnEnter(self)
    local row = self.row
    if not row then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(L["G_" .. (row.label or row.key)])
    if row.status == "active" then
        GameTooltip:AddLine(row.active and L.ROW_ACTIVE:format(row.active) or L.ROW_STOCKED, 0.2, 1, 0.2)
    elseif row.status == "ready" then
        GameTooltip:AddLine(L.ROW_READY, 1, 0.82, 0)
    else
        GameTooltip:AddLine(L.ROW_MISSING, 1, 0.3, 0.3)
    end
    GameTooltip:AddLine(L.ONE_PER_GROUP, 0.7, 0.7, 0.7, true)
    if row.group.note then
        GameTooltip:AddLine(L["N_" .. row.key], 0.7, 0.7, 0.7, true)
    end
    GameTooltip:Show()
end

local rowFrames = {}
local function GetRowFrame(i)
    local r = rowFrames[i]
    if r then return r end
    r = CreateFrame("Frame", nil, frame)
    r:SetSize(LABEL_W + 22 + MIN_CELLS * (ICON + GAP), ICON)
    r.status = r:CreateTexture(nil, "ARTWORK")
    r.status:SetSize(16, 16)
    r.status:SetPoint("LEFT", 0, 0)
    r.labelHit = CreateFrame("Frame", nil, r)
    r.labelHit:SetPoint("LEFT", 0, 0)
    r.labelHit:SetSize(LABEL_W + 20, ICON)
    r.labelHit:EnableMouse(true)
    r.labelHit:SetScript("OnEnter", RowOnEnter)
    r.labelHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.label:SetPoint("LEFT", r.status, "RIGHT", 4, 0)
    r.label:SetWidth(LABEL_W)
    r.label:SetJustifyH("LEFT")
    -- Cuenta atrás del buff activo, a la derecha del último icono
    r.timer = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.timer:SetJustifyH("LEFT")
    r.timer:SetWidth(TIMER_W)
    -- Horizontal: la marca de estado va en la esquina del icono, por encima de él
    r.over = CreateFrame("Frame", nil, r)
    r.over:SetSize(14, 14)
    r.over:SetFrameLevel(r:GetFrameLevel() + 10)
    r.hstatus = r.over:CreateTexture(nil, "OVERLAY")
    r.hstatus:SetAllPoints()
    r.over:Hide()
    r.cells = {}
    rowFrames[i] = r
    return r
end

-- Celda c de una fila (se crean según hagan falta)
local function GetCell(r, c)
    local cell = r.cells[c]
    if cell then return cell end
    cell = CreateCell(r)
    cell:SetPoint("LEFT", r, "LEFT", 22 + LABEL_W + (c - 1) * (ICON + GAP), 0)
    r.cells[c] = cell
    return cell
end

-- El icono del buff de clase (Intelecto Arcano, Espíritu Divino) en lugar de los elixires
local function PaintSpell(b, spellId)
    b.cell, b.spellId, b.rowKey = nil, spellId, nil
    b:SetAttribute("type", nil)
    b:SetAttribute("type1", nil)
    b:SetAttribute("macrotext1", nil)
    b.pin:Hide()
    b.icon:SetTexture(EB.API_SpellIcon(spellId) or QUESTION)
    b.icon:SetDesaturated(false)
    b.icon:SetAlpha(1)
    b.count:SetText("")
    b.glow:SetShown(not ElixirBoardCharDB.compact)
    b.clash:Hide()
    if b.cd then b.cd:SetCooldown(0, 0) end
    b:Show()
end

local GetItemCD = C_Container and C_Container.GetItemCooldown
local function SetCellCooldown(b)
    if not b.cd then return end
    local start, duration
    if b.cell and GetItemCD then
        local ok, s1, d1 = pcall(GetItemCD, b.cell.item.id)
        if ok then start, duration = s1, d1 end
    end
    if start and duration and duration > 1.5 then
        b.cd:SetCooldown(start, duration)
    else
        b.cd:SetCooldown(0, 0)
    end
end

-- El ID que llevas (el principal o una variante), para usarlo con clic
local function OwnedID(item)
    if EB.API_ItemCount(item.id) > 0 then return item.id end
    for _, a in ipairs(item.alt or {}) do
        if EB.API_ItemCount(a) > 0 then return a end
    end
end

local HAND_SLOT = { WEAPON = 16, POISON = 17 }
local function PaintCell(b, cell, rowKey)
    b.cell, b.spellId, b.rowKey = cell, nil, rowKey
    local useId = cell.count > 0 and OwnedID(cell.item)
    b:SetAttribute("type", nil)
    -- Piedras y venenos: se aplican directo a la mano de su fila (sin elegir el arma)
    local slot = useId and HAND_SLOT[rowKey]
    b:SetAttribute("type1", slot and "macro" or (useId and "item") or nil)
    b:SetAttribute("macrotext1", slot and ("/use item:" .. useId .. "\n/use " .. slot) or nil)
    b:SetAttribute("item", useId and not slot and ("item:" .. useId) or nil)
    local texture = EB.API_ItemIcon(cell.item.id) or QUESTION
    b.icon:SetTexture(texture)
    local have = cell.count > 0
    b.icon:SetDesaturated(not have)
    b.icon:SetAlpha(have and 1 or 0.45)
    b.count:SetText(have and cell.count > 1 and cell.count or "")
    -- Brillo verde: cuál de la fila está activo. En el modo pequeño sobra: ya lo dice el ✓
    b.glow:SetShown(cell.active ~= nil and not ElixirBoardCharDB.compact)
    b.clash:Hide()   -- el choque solo se explica en el tooltip: el ✓ verde ya dice qué está puesto
    -- La estrella solo en el panel grande: en el pequeño ya se ve el fijado
    b.pin:SetShown(rowKey ~= nil and not ElixirBoardCharDB.compact and EB.PinOf(rowKey) == cell.item.id)
    SetCellCooldown(b)
    b:Show()
end

-- Modo pequeño: la celda que representa la fila (la fijada con clic derecho; si no, la
-- activa, si no la mejor que llevas, si no la mejor de todas, en gris)
local function MainCell(row)
    local pin = EB.PinOf(row.key)
    if pin then
        for _, c in ipairs(row.cells) do if c.item.id == pin then return c end end
    end
    for _, c in ipairs(row.cells) do if c.active then return c end end
    for _, c in ipairs(row.cells) do if c.count > 0 then return c end end
    return row.cells[1] or row.firstCell   -- (sin nada en la bolsa: el recomendado, en gris)
end

local function Refresh()
    state = EB.DefaultState()
    local compact = ElixirBoardCharDB.compact
    local timers = ElixirBoardCharDB.showTimers
    frame:SetScale(ElixirBoardCharDB.scale or 1)
    if not anchored then anchored = EB.Reanchor(true) or false end
    SizeArrows()
    PlaceShop()
    EB.PaintRaidButton()
    PaintSpecButton()

    local rows = EB.BuildBoard(state, EB.VisibleGroups(), EB.FilterSpec(), EB.HideMissing(), EB.CurrentMyRule())
    -- Modo prueba (Dev.lua, solo en la copia de desarrollo): un aviso naranja encima del panel
    if not frame.testBanner then
        frame.testBanner = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        frame.testBanner:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 2, 2)
        frame.testBanner:SetTextColor(1, 0.5, 0.1)
    end
    frame.testBanner:SetText(EB.test and EB.TestLabel and EB.TestLabel() or "")
    frame.testBanner:SetShown(EB.test ~= nil and EB.TestLabel ~= nil and EB.TestLabel() ~= nil)
    if EB.Horizontal() then
        -- Horizontal: el modo vertical girado. Una columna por fila: la marca de estado junto
        -- al borde del ancla, los iconos de mejor a peor alejándose de él (uno solo en el modo
        -- pequeño) y la cuenta atrás al final. Arriba de la pantalla la columna crece hacia
        -- abajo y la cuenta atrás queda debajo; abajo, al revés. Sin nombres de fila (el
        -- nombre sale al pasar el ratón por la marca). Botones en una columna a la izquierda.
        local fromBottom = EB.ButtonTop()
        local edge = fromBottom and "BOTTOMLEFT" or "TOPLEFT"
        local sign = fromBottom and 1 or -1
        local strip = 26
        local deepest = 1
        local anyTimer = false
        for i, row in ipairs(rows) do
            local r = GetRowFrame(i)
            r.row = row
            r.labelHit.row = row
            local x = PAD + strip + (i - 1) * (ICON + GAP)
            local shown = {}
            if row.buffSpell then shown[1] = { spell = row.buffSpell }
            elseif compact then shown[1] = MainCell(row)
            else shown = row.cells end
            deepest = math.max(deepest, #shown)
            r:ClearAllPoints()
            r:SetPoint(edge, frame, edge, x, sign * PAD)
            r:SetSize(ICON, 18 + #shown * (ICON + GAP))
            r.over:Hide()
            r.label:Hide()
            r.status:Show()
            r.status:ClearAllPoints()
            r.status:SetPoint(fromBottom and "BOTTOM" or "TOP", r, fromBottom and "BOTTOM" or "TOP", 0, 0)
            r.status:SetTexture(STATUS_TEX[row.status])
            r.labelHit:Show()
            r.labelHit:ClearAllPoints()
            r.labelHit:SetPoint(fromBottom and "BOTTOM" or "TOP", r, fromBottom and "BOTTOM" or "TOP", 0, 0)
            r.labelHit:SetSize(ICON, 16)
            for c = 1, math.max(#shown, #r.cells) do
                local what = shown[c]
                if what then
                    local b = GetCell(r, c)
                    b:ClearAllPoints()
                    b:SetPoint(edge, r, edge, 0, sign * (18 + (c - 1) * (ICON + GAP)))
                    if what.spell then PaintSpell(b, what.spell) else PaintCell(b, what, row.key) end
                elseif r.cells[c] then
                    r.cells[c]:Hide()
                end
            end
            r.timer:ClearAllPoints()
            r.timer:SetWidth(ICON + GAP + 6)
            r.timer:SetJustifyH("CENTER")
            r.timer:SetPoint(fromBottom and "BOTTOM" or "TOP", r, edge == "BOTTOMLEFT" and "BOTTOM" or "TOP", 0,
                sign * (18 + #shown * (ICON + GAP)))
            r.expires = timers and row.aura and row.aura.expires and row.aura.expires > 0 and row.aura.expires or nil
            r.timer:SetShown(r.expires ~= nil)
            if r.expires then anyTimer = true end
            r:Show()
        end
        for i = #rows + 1, #rowFrames do rowFrames[i]:Hide() end
        local n = math.max(1, #rows)
        frame:SetWidth(PAD * 2 + strip + n * (ICON + GAP) - GAP)
        frame:SetHeight(math.max(PAD * 2 + 18 + deepest * (ICON + GAP) - GAP + (anyTimer and 16 or 0), 70))
        EB.UpdateTimers()
        if EB.RefreshOptions then EB.RefreshOptions() end
        return
    end
    local y = -28
    local widest = MIN_CELLS
    local anyTimer = false
    for i, row in ipairs(rows) do
        local r = GetRowFrame(i)
        r.row = row
        r.labelHit.row = row
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", PAD, y)
        r:SetHeight(ICON)
        r.over:Hide()
        r.status:Show()
        r.status:ClearAllPoints()
        r.status:SetPoint("LEFT", 0, 0)
        r.labelHit:Show()
        r.labelHit:ClearAllPoints()
        r.labelHit:SetPoint("LEFT", 0, 0)
        r.labelHit:SetHeight(ICON)
        r.timer:SetWidth(TIMER_W)
        r.timer:SetJustifyH("LEFT")
        r.status:SetTexture(STATUS_TEX[row.status])
        r.label:SetText(L["G_" .. (row.label or row.key)])
        r.label:SetShown(not compact)
        r.labelHit:SetWidth(compact and 20 or LABEL_W + 20)
        local x0 = compact and 22 or (22 + LABEL_W)
        -- Qué se pinta: el buff de clase, una sola celda (pequeño) o todas
        local shown = {}
        if row.buffSpell then
            shown[1] = { spell = row.buffSpell }
        elseif compact then
            shown[1] = MainCell(row)
        else
            shown = row.cells
            widest = math.max(widest, #row.cells)
        end
        for c = 1, math.max(#shown, #r.cells) do
            local what = shown[c]
            if what then
                local b = GetCell(r, c)
                b:ClearAllPoints()
                b:SetPoint("LEFT", r, "LEFT", x0 + (c - 1) * (ICON + GAP), 0)
                if what.spell then PaintSpell(b, what.spell) else PaintCell(b, what, row.key) end
            elseif r.cells[c] then
                r.cells[c]:Hide()
            end
        end
        r:SetWidth(x0 + math.max(compact and 1 or MIN_CELLS, #shown) * (ICON + GAP))
        r.timer:ClearAllPoints()
        r.timer:SetPoint("LEFT", r, "LEFT", x0 + math.max(1, #shown) * (ICON + GAP), 0)
        r.expires = timers and row.aura and row.aura.expires and row.aura.expires > 0 and row.aura.expires or nil
        r.timer:SetShown(r.expires ~= nil)
        if r.expires then anyTimer = true end
        r:Show()
        y = y - ICON - ROW_GAP
    end
    for i = #rows + 1, #rowFrames do rowFrames[i]:Hide() end
    if #rows == 0 then y = y - 20 end
    -- (el sitio de la cuenta atrás solo si alguna fila la lleva)
    frame:SetWidth((compact and COMPACT_W or FrameWidth(widest)) + (anyTimer and (TIMER_W - GAP) or 0))
    EB.UpdateTimers()
    frame:SetHeight(-y + PAD - ROW_GAP + 4)
    if EB.RefreshOptions then EB.RefreshOptions() end
end

-- Reutilizaciones al momento (también en combate: no toca nada protegido)
function EB.UpdateCooldowns()
    for _, r in ipairs(rowFrames) do
        if r:IsShown() then
            for _, b in ipairs(r.cells) do
                if b:IsShown() and b.cell then SetCellCooldown(b) end
            end
        end
    end
end

-- Textos de la cuenta atrás (cada segundo mientras se ve el panel). En rojo el último minuto,
-- en amarillo los últimos 5.
function EB.UpdateTimers()
    local now = GetTime()
    for _, r in ipairs(rowFrames) do
        if r:IsShown() and r.expires then
            local left = r.expires - now
            r.timer:SetText(EB.FormatTime(left))
            if left < 60 then r.timer:SetTextColor(1, 0.3, 0.3)
            elseif left < 300 then r.timer:SetTextColor(1, 0.82, 0)
            else r.timer:SetTextColor(0.9, 0.9, 0.9) end
        end
    end
end
local tick = 0
frame:HookScript("OnUpdate", function(_, elapsed)
    if ElixirBoardCharDB.minimal then sizeBtn:SetAlpha(frame:IsMouseOver() and 1 or 0) end
    tick = tick + elapsed
    if tick < 1 then return end
    tick = 0
    if ElixirBoardCharDB.showTimers then EB.UpdateTimers() end
end)

local dirty = false   -- (algo cambió en combate: se pone al día al salir)

-- Si algo falla, el error se guarda para /eb debug y se avisa una vez, sin dejar el panel roto.
local warned = false
function EB.Refresh()
    if not frame:IsShown() then return end
    EB.ApplyBgAlpha(frame)   -- (Opciones > General)
    -- Aspecto limpio (Opciones > General): sin borde; la flecha de tamaño solo con el ratón encima
    local minimal = ElixirBoardCharDB.minimal
    if frame.SetBackdropBorderColor then pcall(frame.SetBackdropBorderColor, frame, 1, 1, 1, minimal and 0 or 1) end
    sizeBtn:SetAlpha((not minimal or frame:IsMouseOver()) and 1 or 0)
    if InCombatLockdown and InCombatLockdown() then dirty = true return end
    local ok, err = pcall(Refresh)
    if not ok then
        EB.lastError = tostring(err)
        if not warned then
            warned = true
            print("|cff66ccffElixirBoard|r |cffff4444error:|r " .. EB.lastError)
        end
    end
end

function EB.ResetPosition()
    frame:ClearAllPoints()
    frame:SetPoint("CENTER")
end

-- «Esconder en combate» (ElixirBoardCharDB.hideInCombat): fuera de combate se ve si
-- estaba abierto; en combate, nunca. El panel no es seguro, así que esconderlo en
-- combate no choca con el bloqueo de combate.
local function InCombat() return InCombatLockdown and InCombatLockdown() or (UnitAffectingCombat and UnitAffectingCombat("player")) end
local function CombatHidden() return ElixirBoardCharDB.hideInCombat and InCombat() end

-- «Solo en banda» (ElixirBoardCharDB.onlyInRaid): fuera de un grupo de banda o de una banda
-- no sale solo. Si lo abres a mano (minimapa o /eb) sí sale, hasta que entres o salgas de una
-- banda.
local manualOpen = false
local function InRaidNow()
    if IsInRaid and IsInRaid() then return true end
    if not IsInInstance then return false end
    local _, instanceType = IsInInstance()
    return instanceType == "raid"
end
local function ContextHidden() return ElixirBoardCharDB.onlyInRaid and not InRaidNow() and not manualOpen end

-- `show` nil: lo pide el jugador (minimapa o /eb), que puede abrirlo también fuera de banda
function EB.Toggle(show)
    local byUser = show == nil
    if show == nil then show = not frame:IsShown() end
    if InCombatLockdown and InCombatLockdown() then   -- (lleva botones seguros: no se puede en combate)
        print("|cff66ccffElixirBoard|r " .. L.IN_COMBAT)
        return
    end
    if byUser then manualOpen = show and ElixirBoardCharDB.onlyInRaid and not InRaidNow() or false end
    ElixirBoardCharDB.shown = show
    frame:SetShown(show and not CombatHidden() and not ContextHidden())
    if frame:IsShown() then EB.Refresh() end
end

-- Al entrar o salir de combate o de una banda (o al cambiar la opción)
function EB.ApplyCombat()
    if InCombatLockdown and InCombatLockdown() then return end
    local want = ElixirBoardCharDB.shown ~= false and not CombatHidden() and not ContextHidden()
    if want ~= frame:IsShown() then
        frame:SetShown(want)
        if want then EB.Refresh() end
    end
end
local raidWatch = CreateFrame("Frame")
raidWatch:RegisterEvent("GROUP_ROSTER_UPDATE")
raidWatch:RegisterEvent("PLAYER_ENTERING_WORLD")
local wasInRaid
raidWatch:SetScript("OnEvent", function()
    if not ElixirBoardCharDB then return end
    local now = InRaidNow()
    if now ~= wasInRaid then
        wasInRaid = now
        manualOpen = false   -- (al entrar o salir de una banda manda la opción otra vez)
        if ElixirBoardCharDB.onlyInRaid then EB.ApplyCombat() end
    end
end)
local combat = CreateFrame("Frame")
combat:RegisterEvent("PLAYER_REGEN_DISABLED")
combat:RegisterEvent("PLAYER_REGEN_ENABLED")
combat:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        if ElixirBoardCharDB.hideInCombat then frame:Hide() end   -- (aún no cuenta como en combate)
    else
        EB.ApplyCombat()
        if dirty then dirty = false EB.Refresh() end
    end
end)

-- Botón del minimapa: con LibDBIcon (la librería estándar, como Crafter's Journal), así
-- lo reconocen los addons que agrupan botones del minimapa.
local MINIMAP_NAME = "ElixirBoard"
local minimapIcon
local function CreateMinimapButton()
    ElixirBoardCharDB.minimap = ElixirBoardCharDB.minimap or { minimapPos = 200 }
    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    local icon = LibStub and LibStub("LibDBIcon-1.0", true)
    if not (LDB and icon) then return end
    local object = LDB:NewDataObject(MINIMAP_NAME, {
        type = "launcher",
        text = "ElixirBoard",
        icon = "Interface\\Icons\\INV_Potion_61",
        OnClick = function(_, button)
            if button == "RightButton" then EB.ToggleOptions() else EB.Toggle() end
        end,
        OnTooltipShow = function(tt)
            tt:AddLine("ElixirBoard")
            -- (como BigWigs: la acción en naranja y lo que hace en verde)
            tt:AddLine(L.MINIMAP_TIP)
            tt:AddLine(L.MINIMAP_TIP2)
        end,
    })
    if not icon:IsRegistered(MINIMAP_NAME) then icon:Register(MINIMAP_NAME, object, ElixirBoardCharDB.minimap) end
    minimapIcon = icon
end

function EB.SetMinimapShown(show)
    ElixirBoardCharDB.minimap = ElixirBoardCharDB.minimap or {}
    ElixirBoardCharDB.minimap.hide = not show or nil
    if not minimapIcon then return end
    if show then minimapIcon:Show(MINIMAP_NAME) else minimapIcon:Hide(MINIMAP_NAME) end
end

-- Al entrar: posición guardada y visible si lo estaba.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    ElixirBoardCharDB = ElixirBoardCharDB or { shown = true }
    local p = ElixirBoardCharDB.point
    ElixirBoardCharDB.spec, ElixirBoardCharDB.showAll, ElixirBoardCharDB.covered = nil, nil, nil   -- (de versiones anteriores)
    -- (el rol que guardaba el botón de la 0.1 no es una elección de las opciones: vuelve a Auto una vez)
    if not ElixirBoardCharDB.roleFromOptions then ElixirBoardCharDB.role = nil ElixirBoardCharDB.roleFromOptions = true end
    -- (de la 1.0.5: el rol elegido a mano pasa a ser una especialización de ese rol)
    local oldRole = ElixirBoardCharDB.role
    if oldRole and not ElixirBoardCharDB.specChoice then
        local _, classFile = UnitClass("player")
        for _, c in ipairs(EB.SpecChoices(classFile)) do
            if c.role == oldRole then ElixirBoardCharDB.specChoice = c.key break end
        end
    end
    ElixirBoardCharDB.role = nil
    -- Por defecto: cuenta atrás y esconder en combate activados (false = apagado a mano)
    if ElixirBoardCharDB.showTimers == nil then ElixirBoardCharDB.showTimers = true end
    if ElixirBoardCharDB.hideInCombat == nil then ElixirBoardCharDB.hideInCombat = true end
    -- (de la 1.0.5 en pruebas: buttonLeft → collapseSide)
    if ElixirBoardCharDB.buttonLeft then ElixirBoardCharDB.collapseSide = "left" end
    ElixirBoardCharDB.buttonLeft = nil
    if p then
        frame:ClearAllPoints()
        frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
        -- El ancla guardada ya es la buena: el lado sale de ella. No se vuelve a calcular
        -- aquí, porque el panel aún tiene el tamaño de un panel grande y no el suyo (plegado,
        -- su centro caía en la otra mitad, cambiaba de esquina y se movía en cada login)
        local point = tostring(p[1])
        autoLeft = point:find("RIGHT", 1, true) ~= nil
        autoBottom = point:find("BOTTOM", 1, true) ~= nil
        anchored = true
    else
        anchored = EB.Reanchor(true) or false
    end
    SizeArrows()
    pcall(CreateMinimapButton)
    if ElixirBoardCharDB.shown ~= false then EB.Toggle(true) end
end)
