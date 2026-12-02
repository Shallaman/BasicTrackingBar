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

local unlocked, editing, dragging, initialized = false, false, false, false
local buttons = {}
local function stopMoving()
    if not dragging then return end
    dragging = false
    bar:StopMovingOrSizing()
    local x, y = bar:GetCenter()
    local cx, cy = UIParent:GetCenter()
    if x and y and cx and cy then
        BasicTrackingBarDB.x, BasicTrackingBarDB.y = x - cx, y - cy
    end
end
local function updateHandle()
    local show = (unlocked or editing) and not InCombatLockdown()
    if not show then stopMoving() end
    handle:SetShown(show)
end
handle:SetScript("OnDragStart", function()
    if not InCombatLockdown() then bar:StartMoving(); dragging = true end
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
    button:SetScript("OnClick", function(self)
        for _, entry in ipairs(trackingEntries()) do
            if entry.spellID == self.spellID then
                C_Minimap.SetTracking(entry.index, not entry.active)
                return
            end
        end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.trackingName or "Tracking")
        GameTooltip:AddLine("Click to toggle tracking.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    buttons[index] = button
    return button
end

function addon.Refresh()
    if not BasicTrackingBarDB then return end
    local entries, size = trackingEntries(), BasicTrackingBarDB.size or 36
    for index, entry in ipairs(entries) do
        local button = buttons[index] or createButton(index)
        button.spellID, button.trackingName = entry.spellID, entry.name
        button:SetSize(size, size)
        button.border:SetSize(size * 1.65, size * 1.65)
        button:ClearAllPoints()
        button:SetPoint("LEFT", bar, "LEFT", (index - 1) * (size + 4), 0)
        button.icon:SetTexture(entry.texture)
        addon.StyleIcon(button.icon, button.border, entry.active)
        button:Show()
    end
    for index = #entries + 1, #buttons do buttons[index]:Hide() end
    bar:SetSize(math.max(size, #entries * (size + 4) - 4), size)
    bar:SetShown(#entries > 0 or unlocked or editing)
    updateHandle()
end
local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "MINIMAP_UPDATE_TRACKING", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED"}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
    if not initialized then
        BasicTrackingBarDB = type(BasicTrackingBarDB) == "table" and BasicTrackingBarDB or {}
        bar:SetPoint("CENTER", UIParent, "CENTER", BasicTrackingBarDB.x or 0, BasicTrackingBarDB.y or -160)
        addon.CreateSettings()
        EventRegistry:RegisterCallback("EditMode.Enter", function() editing = true; addon.Refresh() end, bar)
        EventRegistry:RegisterCallback("EditMode.Exit", function() editing = false; addon.Refresh() end, bar)
        initialized = true
    end
    if event == "PLAYER_LOGIN" then
        bar:ClearAllPoints()
        bar:SetPoint("CENTER", UIParent, "CENTER", BasicTrackingBarDB.x or 0, BasicTrackingBarDB.y or -160)
    end
    addon.Refresh()
end)
