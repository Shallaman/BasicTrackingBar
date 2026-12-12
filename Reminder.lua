local _, addon = ...
local holder = CreateFrame("Frame", nil, UIParent)
holder:SetSize(48, 48)
holder:SetMovable(true)
holder:SetClampedToScreen(true)
holder:SetDontSavePosition(true)
local handle = CreateFrame("Button", nil, holder, "UIPanelButtonTemplate")
handle:SetSize(170, 22)
handle:SetPoint("BOTTOM", holder, "TOP", 0, 4)
handle:SetText("Drag tracking reminder")
handle:RegisterForDrag("LeftButton")
local buttons = {}
local unlocked, editing, dragging, altDragging = false, false, false, false

local function stopMoving()
    if not dragging then return end
    dragging = false
    altDragging = false
    holder:StopMovingOrSizing()
    local x, y = holder:GetCenter()
    local cx, cy = UIParent:GetCenter()
    if x and y and cx and cy then
        BasicTrackingBarDB.reminderX, BasicTrackingBarDB.reminderY = x - cx, y - cy
    end
end
local function beginAltDrag()
    if IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown() and not InCombatLockdown() then
        holder:StartMoving()
        dragging, altDragging = true, true
    end
end
handle:SetScript("OnDragStart", function()
    if not InCombatLockdown() then holder:StartMoving(); dragging, altDragging = true, false end
end)
handle:SetScript("OnDragStop", stopMoving)

function addon.InitializeReminder()
    holder:SetPoint("CENTER", UIParent, "CENTER", BasicTrackingBarDB.reminderX or 0, BasicTrackingBarDB.reminderY or 0)
    if addon.visuals and type(addon.visuals.ActionButton) == "function" then addon.visuals.ActionButton(handle); handle:SetText("Drag tracking reminder") end
end
function addon.SetReminderUnlocked(value)
    unlocked = not not value
    addon.Refresh()
end
function addon.SetReminderEditing(value)
    editing = not not value
end
function addon.ResetReminderPosition()
    if InCombatLockdown() then return end
    stopMoving()
    BasicTrackingBarDB.reminderX, BasicTrackingBarDB.reminderY = nil, nil
    holder:ClearAllPoints()
    holder:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
end

local function createButton(index)
    local button = CreateFrame("Button", nil, holder)
    button:SetSize(48, 48)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(.07, .93, .07, .93)
    button.border = button:CreateTexture(nil, "OVERLAY")
    button.border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
    button.border:SetBlendMode("ADD")
    button.border:SetVertexColor(1, .2, .1)
    button.border:SetPoint("CENTER")
    button.border:SetSize(80, 80)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", beginAltDrag)
    button:SetScript("OnDragStop", stopMoving)
    button:SetScript("OnClick", function(self)
        if not IsAltKeyDown() then addon.EnableTracking(self.spellID, true) end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.trackingName)
        GameTooltip:AddLine("Tracking is missing. Click to enable it.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    if addon.visuals then
        button.tile = addon.visuals.IconTile(button, button.icon, "missing")
        button.border:Hide()
        addon.visuals.IconTileState(button.tile, "missing", false)
    end
    buttons[index] = button
    return button
end

function addon.RefreshReminder(entries)
    local db = BasicTrackingBarDB
    local count = 0
    if not UnitIsDeadOrGhost("player") then
        for _, entry in ipairs(entries or addon.GetTrackingEntries()) do
            if db.reminders[entry.spellID] and not entry.active then
                count = count + 1
                local button = buttons[count] or createButton(count)
                button.spellID, button.trackingName = entry.spellID, entry.name
                button.icon:SetTexture(entry.texture)
                button:ClearAllPoints()
                button:SetPoint("LEFT", holder, "LEFT", (count - 1) * 52, 0)
                button:Show()
            end
        end
    end
    for i = count + 1, #buttons do buttons[i]:Hide() end
    local canMove = (unlocked or editing) and not InCombatLockdown()
    if not canMove and (not altDragging or InCombatLockdown()) then stopMoving() end
    handle:SetShown(canMove)
    holder:SetSize(math.max(48, count * 52 - 4), 48)
    holder:SetShown(count > 0 or canMove)
end
