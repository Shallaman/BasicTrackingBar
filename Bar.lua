local _, addon = ...
local bar = CreateFrame("Frame", nil, UIParent)
bar:SetSize(36, 36)
bar:SetMovable(true)
bar:SetClampedToScreen(true)
bar:SetDontSavePosition(true)

local handle = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
handle:SetSize(155, 22)
handle:SetPoint("BOTTOM", bar, "TOP", 0, 3)
handle:SetText("Drag Basic Tracking Bar")
handle:RegisterForDrag("LeftButton")
handle:Hide()

local unlocked, editing, dragging, altDragging, initialized = false, false, false, false, false
local buttons = {}
local toggle = CreateFrame("Button", nil, bar)
toggle:SetPoint("TOPLEFT")
local toggleIcon = toggle:CreateTexture(nil, "ARTWORK")
toggleIcon:SetAllPoints()
toggleIcon:SetTexture("Interface\\Icons\\Ability_Tracking")
toggleIcon:SetTexCoord(.07, .93, .07, .93)
toggle:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
local toggleMarker = toggle:CreateTexture(nil, "OVERLAY")
toggleMarker:SetSize(15, 15)
toggleMarker:SetPoint("BOTTOMRIGHT")
toggleMarker:SetColorTexture(0, 0, 0, .85)
toggle.indicator = toggle:CreateFontString(nil, "OVERLAY", "GameFontNormal")
toggle.indicator:SetPoint("CENTER", toggleMarker)
function addon.GrowthDirection()
    if BasicTrackingBarDB.direction == "vertical" then return BasicTrackingBarDB.verticalGrowth == "up" and "up" or "down" end
    return BasicTrackingBarDB.horizontalGrowth == "left" and "left" or "right"
end
function addon.ResolveVisuals()
    local v, hub = BasicSeriesVisuals, BasicSeriesSettings
    if type(v) == "table" and v.version == 1 and type(v.IconTile) == "function" and type(v.IconTileState) == "function"
        and not (type(hub) == "table" and hub.version == 1 and type(hub.IsBasiclyEnabled) == "function" and hub.IsBasiclyEnabled() == false) then
        addon.visuals = v
        toggleMarker:Hide(); toggle.indicator:Hide()
        toggle.tile = v.IconTile(toggle, toggleIcon, "toggle")
        if type(v.ActionButton) == "function" then v.ActionButton(handle); handle:SetText("Drag Basic Tracking Bar") end
    end
end
toggle:SetScript("OnClick", function()
    if IsAltKeyDown() then return end
    BasicTrackingBarDB.collapsed = not BasicTrackingBarDB.collapsed or nil
    addon.Refresh()
end)
toggle:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(BasicTrackingBarDB.collapsed and "Expand tracking" or "Collapse tracking")
    GameTooltip:Show()
end)
toggle:SetScript("OnLeave", GameTooltip_Hide)
local function stopMoving()
    if not dragging then return end
    dragging = false
    altDragging = false
    bar:StopMovingOrSizing()
    local x, y = bar:GetCenter()
    local cx, cy = UIParent:GetCenter()
    if x and y and cx and cy then
        BasicTrackingBarDB.x, BasicTrackingBarDB.y = x - cx, y - cy
    end
end
local function beginAltDrag()
    if IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown() and not InCombatLockdown() then
        bar:StartMoving()
        dragging, altDragging = true, true
    end
end
toggle:RegisterForDrag("LeftButton")
toggle:SetScript("OnDragStart", beginAltDrag)
toggle:SetScript("OnDragStop", stopMoving)
local function updateHandle()
    local show = (unlocked or editing) and not InCombatLockdown()
    if not show and (not altDragging or InCombatLockdown()) then stopMoving() end
    handle:SetShown(show)
end
handle:SetScript("OnDragStart", function()
    if not InCombatLockdown() then bar:StartMoving(); dragging, altDragging = true, false end
end)
handle:SetScript("OnDragStop", stopMoving)

function addon.SetUnlocked(value)
    unlocked = not not value
    updateHandle()
end
function addon.ResetPosition()
    if InCombatLockdown() then return end
    stopMoving()
    BasicTrackingBarDB.x, BasicTrackingBarDB.y = nil, nil
    bar:ClearAllPoints()
    bar:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
end

-- Only spell-based tracking belongs on the bar: town services and quest filters
-- remain in Blizzard's minimap menu. Indexes are re-resolved on each click.
local function trackingEntries()
    local list = {}
    for index = 1, C_Minimap.GetNumTrackingTypes() do
        local info = C_Minimap.GetTrackingInfo(index)
        local filter = C_Minimap.GetTrackingFilter(index)
        local spellID = info and (info.spellID or (filter and filter.spellID))
        if info and info.type == "spell" and spellID and info.name and info.texture then
            list[#list + 1] = { index = index, spellID = spellID, name = info.name,
                texture = info.texture, active = info.active }
        end
    end
    return list
end
addon.GetTrackingEntries = trackingEntries

function addon.EnableTracking(spellID, onlyEnable)
    for _, entry in ipairs(trackingEntries()) do
        if entry.spellID == spellID then
            if not onlyEnable or not entry.active then
                C_Minimap.SetTracking(entry.index, onlyEnable or not entry.active)
            end
            return
        end
    end
end

function addon.StyleIcon(icon, border, active)
    icon:SetDesaturated(BasicTrackingBarDB.dimInactive and not active or false)
    border:SetShown(not not active)
end
local function createButton(index)
    local button = CreateFrame("Button", nil, bar)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(.07, .93, .07, .93)
    button.border = button:CreateTexture(nil, "OVERLAY")
    button.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    button.border:SetBlendMode("ADD")
    button.border:SetVertexColor(1, .82, .15)
    button.border:SetPoint("CENTER")
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", beginAltDrag)
    button:SetScript("OnDragStop", stopMoving)
    button:SetScript("OnClick", function(self)
        if IsAltKeyDown() then return end
        addon.EnableTracking(self.spellID, false)
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.trackingName or "Tracking")
        GameTooltip:AddLine("Click to toggle tracking.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    if addon.visuals then button.tile = addon.visuals.IconTile(button, button.icon) end
    buttons[index] = button
    return button
end

function addon.Refresh()
    if not BasicTrackingBarDB then return end
    local entries, size = trackingEntries(), BasicTrackingBarDB.size or 36
    local activeIcon
    for _, entry in ipairs(entries) do
        if entry.active then activeIcon = entry.texture; break end
    end
    toggleIcon:SetTexture(activeIcon or "Interface\\Icons\\Ability_Tracking")
    toggleIcon:SetDesaturated(not activeIcon)
    toggle:SetSize(size, size)
    toggle.indicator:SetText(BasicTrackingBarDB.collapsed and "+" or "-")
    if addon.visuals then addon.visuals.IconTileState(toggle.tile, "toggle", not activeIcon, addon.GrowthDirection(), not BasicTrackingBarDB.collapsed) end
    for index, entry in ipairs(entries) do
        local button = buttons[index] or createButton(index)
        button.spellID, button.trackingName = entry.spellID, entry.name
        button:SetSize(size, size)
        button.border:SetSize(size * 1.65, size * 1.65)
        button:ClearAllPoints()
        if BasicTrackingBarDB.direction == "vertical" then
            local sign = BasicTrackingBarDB.verticalGrowth == "up" and 1 or -1
            button:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, sign * index * (size + 4))
        else
            local sign = BasicTrackingBarDB.horizontalGrowth == "left" and -1 or 1
            button:SetPoint("TOPLEFT", bar, "TOPLEFT", sign * index * (size + 4), 0)
        end
        button.icon:SetTexture(entry.texture)
        if addon.visuals then
            button.border:Hide()
            addon.visuals.IconTileState(button.tile, entry.active and "active" or "inactive", BasicTrackingBarDB.dimInactive and not entry.active)
        else addon.StyleIcon(button.icon, button.border, entry.active) end
        button:SetShown(not BasicTrackingBarDB.collapsed)
    end
    for index = #entries + 1, #buttons do buttons[index]:Hide() end
    -- Keep the toggle anchored in place when the list opens or changes direction.
    bar:SetSize(size, size)
    bar:SetShown(#entries > 0 or unlocked or editing)
    updateHandle()
    if addon.RefreshReminder then addon.RefreshReminder(entries) end
    if addon.RefreshSettings then addon.RefreshSettings(entries) end
end
local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "MINIMAP_UPDATE_TRACKING", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
    if not initialized then
        BasicTrackingBarDB = type(BasicTrackingBarDB) == "table" and BasicTrackingBarDB or {}
        BasicTrackingBarDB.reminders = type(BasicTrackingBarDB.reminders) == "table" and BasicTrackingBarDB.reminders or {}
        bar:SetPoint("CENTER", UIParent, "CENTER", BasicTrackingBarDB.x or 0, BasicTrackingBarDB.y or -160)
        addon.ResolveVisuals()
        addon.InitializeReminder()
        addon.CreateSettings()
        EventRegistry:RegisterCallback("EditMode.Enter", function() editing = true; addon.SetReminderEditing(true); addon.Refresh() end, bar)
        EventRegistry:RegisterCallback("EditMode.Exit", function() editing = false; addon.SetReminderEditing(false); addon.Refresh() end, bar)
        initialized = true
    end
    if event == "PLAYER_LOGIN" then
        bar:ClearAllPoints()
        bar:SetPoint("CENTER", UIParent, "CENTER", BasicTrackingBarDB.x or 0, BasicTrackingBarDB.y or -160)
    end
    addon.Refresh()
end)
