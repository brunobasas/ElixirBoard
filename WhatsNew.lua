local _, EB = ...
local L = EB.L

---------------------------------------------------------------------------
-- Novedades: al entrar con una versión con algo nuevo de verdad sale una ventanita con
-- una imagen y 2 o 3 puntos. Una vez por versión (de la cuenta: ElixirBoardDB).
--   * Instalación nueva: no sale; se apunta la versión actual.
--   * Versión sin entrada en EB.WHATS_NEW (un parche): no sale; se apunta igual.
--   * «No volver a mostrar»: ElixirBoardDB.noWhatsNew; se deshace en Opciones > General.
-- /eb whatsnew (o /eb novedades) la abre cuando quieras, sin tocar lo visto.
--
-- Cómo añadir una versión: una entrada ARRIBA en EB.WHATS_NEW con la versión del .toc
-- que la publicará. Los textos van en Locale.lua (EN y ES).
---------------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\ElixirBoard\\Media\\"

-- `image`: { file, w, h } la textura (lienzo de 1024x512) y el tamaño útil dentro de él
EB.WHATS_NEW = {
    {
        version = "1.2.3",
        title = "WN_123_TITLE",
        items = {
            { icon = "Interface\\WorldMap\\Gear_64.png", coords = { 0, 0.5, 0, 0.5 }, gold = true, text = "WN_123_1" },
            { icon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up", text = "WN_123_2" },
            { icon = "Interface\\Icons\\INV_Potion_61", text = "WN_123_3" },
        },
    },
    {
        version = "1.2.0",
        title = "WN_120_TITLE",
        image = { file = MEDIA .. "whatsnew_reqs", w = 648, h = 512 },
        items = {
            { icon = "Interface\\WorldMap\\Gear_64.png", coords = { 0, 0.5, 0, 0.5 }, gold = true, text = "WN_120_1" },
            { icon = "Interface\\RaidFrame\\ReadyCheck-Ready", text = "WN_120_2" },
            { icon = "Interface\\Icons\\INV_Potion_24", text = "WN_120_3" },
        },
    },
    {
        version = "1.1.0",
        title = "WN_110_TITLE",
        image = { file = MEDIA .. "whatsnew_raid", w = 800, h = 512 },
        items = {
            { icon = "Interface\\GroupFrame\\UI-Group-LeaderIcon", text = "WN_110_1" },
            { icon = "Interface\\RaidFrame\\ReadyCheck-Ready", text = "WN_110_2" },
            { icon = "Interface\\Icons\\INV_Potion_61", text = "WN_110_3" },
        },
    },
}

-- Compara "1.0.8" con "1.1.0" número a número: -1, 0 o 1
function EB.CompareVersions(a, b)
    local pa, pb = {}, {}
    for n in tostring(a or ""):gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
    for n in tostring(b or ""):gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x ~= y then return x < y and -1 or 1 end
    end
    return 0
end

-- La entrada más nueva posterior a `seen` y ya publicada (<= `current`), o nil
function EB.WhatsNewSince(seen, current)
    for _, v in ipairs(EB.WHATS_NEW) do
        if EB.CompareVersions(v.version, current) <= 0 then
            if not seen or EB.CompareVersions(v.version, seen) > 0 then return v end
            return nil
        end
    end
end

if not CreateFrame then return end   -- fuera del juego (pruebas) no hay ventana

---------------------------------------------------------------------------
-- Ventana: el mismo marco que el panel (fondo de diálogo, borde de tooltip)
---------------------------------------------------------------------------
local W, PAD = 560, 14
local IMG_W = W - 2 * PAD
local frame

local function CreateWindow()
    local f = CreateFrame("Frame", "ElixirBoardWhatsNew", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(W, 300)
    f:SetPoint("CENTER", 0, 60)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
    end
    tinsert(UISpecialFrames, "ElixirBoardWhatsNew")   -- (Escape la cierra)
    f:Hide()

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", 0, 0)

    -- Cabecera: icono del addon, «ElixirBoard 1.1: Novedades» y el titular de la versión
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetSize(32, 32)
    f.icon:SetPoint("TOPLEFT", PAD, -PAD)
    f.icon:SetTexture("Interface\\Icons\\INV_Potion_61")
    f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    f.head = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.head:SetPoint("TOPLEFT", f.icon, "TOPRIGHT", 8, 0)
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("BOTTOMLEFT", f.icon, "BOTTOMRIGHT", 8, 0)
    f.title:SetPoint("RIGHT", -30, 0)
    f.title:SetJustifyH("LEFT")

    -- La imagen, con un borde fino oscuro
    f.imgBorder = f:CreateTexture(nil, "BORDER")
    f.imgBorder:SetColorTexture(0, 0, 0, 0.9)
    f.img = f:CreateTexture(nil, "ARTWORK")

    f.lines = {}
    for i = 1, 3 do
        local l = {}
        l.icon = f:CreateTexture(nil, "ARTWORK")
        l.icon:SetSize(18, 18)
        l.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        l.text:SetJustifyH("LEFT")
        l.text:SetWidth(W - 2 * PAD - 26)
        if l.text.SetSpacing then l.text:SetSpacing(2) end
        f.lines[i] = l
    end

    f.ok = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    f.ok:SetSize(130, 24)
    f.ok:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    f.ok:SetScript("OnClick", function() f:Hide() end)
    f.never = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    f.never:SetSize(24, 24)
    f.never:SetPoint("BOTTOMLEFT", PAD - 2, PAD)
    f.neverLabel = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.neverLabel:SetPoint("LEFT", f.never, "RIGHT", 2, 1)
    f:SetScript("OnHide", function()
        local db = ElixirBoardDB
        if f.never:GetChecked() and db and not db.noWhatsNew then
            db.noWhatsNew = true
            print("|cff66ccffElixirBoard|r " .. L.WN_NEVER_DONE)
        end
    end)
    return f
end

-- Abre la ventana con la entrada `v` (por defecto, la más nueva)
function EB.ShowWhatsNew(v)
    v = v or EB.WHATS_NEW[1]
    if not v then return end
    frame = frame or CreateWindow()
    local f = frame
    f.head:SetText("ElixirBoard " .. v.version .. "  ·  " .. L.WN_TITLE)
    f.title:SetText(L[v.title])
    local y = PAD + 32 + 10
    if v.image then
        local h = math.floor(IMG_W * v.image.h / v.image.w + 0.5)
        f.img:SetTexture(v.image.file)
        f.img:SetTexCoord(0, v.image.w / 1024, 0, v.image.h / 512)
        f.img:ClearAllPoints()
        f.img:SetPoint("TOPLEFT", PAD, -y)
        f.img:SetSize(IMG_W, h)
        f.imgBorder:ClearAllPoints()
        f.imgBorder:SetPoint("TOPLEFT", f.img, -1, 1)
        f.imgBorder:SetPoint("BOTTOMRIGHT", f.img, 1, -1)
        f.img:Show()
        f.imgBorder:Show()
        y = y + h + 12
    else
        f.img:Hide()
        f.imgBorder:Hide()
    end
    for i, l in ipairs(f.lines) do
        local it = v.items[i]
        if it then
            l.icon:SetTexture(it.icon)
            -- (`coords`: un trozo de una hoja de iconos; `gold`: teñido como el engranaje del panel)
            l.icon:SetTexCoord(unpack(it.coords or { 0, 1, 0, 1 }))
            l.icon:SetDesaturated(it.gold and true or false)
            if it.gold then l.icon:SetVertexColor(0.88, 0.72, 0.38) else l.icon:SetVertexColor(1, 1, 1) end
            l.icon:ClearAllPoints()
            l.icon:SetPoint("TOPLEFT", PAD, -y)
            l.text:ClearAllPoints()
            l.text:SetPoint("TOPLEFT", l.icon, "TOPRIGHT", 8, -2)
            l.text:SetText(L[it.text])
            l.icon:Show()
            l.text:Show()
            y = y + math.max(18, l.text:GetStringHeight()) + 10
        else
            l.icon:Hide()
            l.text:Hide()
        end
    end
    f.ok:SetText(L.WN_OK)
    f.never:SetChecked(false)
    f.neverLabel:SetText(L.WN_NEVER)
    f:SetHeight(y + 6 + 24 + PAD)
    f:Show()
end

-- Al entrar: una vez por versión con novedades, salvo instalación nueva o «no mostrar»
function EB.CheckWhatsNew()
    ElixirBoardDB = ElixirBoardDB or {}
    local db = ElixirBoardDB
    local ok, current = pcall(C_AddOns.GetAddOnMetadata, "ElixirBoard", "Version")
    if not ok or not current or current:find("@", 1, true) then return end   -- (copia sin empaquetar)
    local seen = db.whatsNewSeen
    if seen and EB.CompareVersions(current, seen) <= 0 then return end
    db.whatsNewSeen = current
    if EB.freshInstall or db.noWhatsNew then return end
    local v = EB.WhatsNewSince(seen, current)
    if v then EB.ShowWhatsNew(v) end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function() C_Timer.After(3, EB.CheckWhatsNew) end)
