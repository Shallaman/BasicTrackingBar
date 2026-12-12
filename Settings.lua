local _, addon = ...

function addon.CreateSettings()
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Basic Tracking Bar")
    local unlock = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    unlock:SetPoint("TOPRIGHT", -110, -12)
    local unlockLabel = unlock:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    unlockLabel:SetPoint("LEFT", unlock, "RIGHT", 2, 0)
    unlockLabel:SetText("Unlock bar")
    unlock:SetScript("OnClick", function(self) addon.SetUnlocked(self:GetChecked()); addon.Refresh() end)
    local unlockReminder = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    unlockReminder:SetPoint("TOPRIGHT", -110, -42)
    local unlockReminderLabel = unlockReminder:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    unlockReminderLabel:SetPoint("LEFT", unlockReminder, "RIGHT", 2, 0)
    unlockReminderLabel:SetText("Unlock reminder")
    unlockReminder:SetScript("OnClick", function(self) addon.SetReminderUnlocked(self:GetChecked()) end)

    local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -56)
    heading:SetText("Display")
    local sizeLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    sizeLabel:SetPoint("TOPLEFT", 16, -86)
    sizeLabel:SetText("Icon size")
    local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    dropdown:SetPoint("TOPLEFT", 16, -106)
    dropdown:SetWidth(160)
    local dim = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    dim:SetPoint("TOPLEFT", 12, -153)
    local dimLabel = dim:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    dimLabel:SetPoint("LEFT", dim, "RIGHT", 2, 0)
    dimLabel:SetText("Dim inactive tracking")
    local previewLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    previewLabel:SetPoint("TOPLEFT", 220, -86)
    previewLabel:SetText("Preview")
    local directionLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    directionLabel:SetPoint("TOPLEFT", 400, -86)
    directionLabel:SetText("Bar direction")
    local direction = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    direction:SetPoint("TOPLEFT", 400, -106)
    direction:SetWidth(160)
    local growthLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    growthLabel:SetPoint("TOPLEFT", 400, -151)
    growthLabel:SetText("Growth direction")
    local growth = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    growth:SetPoint("TOPLEFT", 400, -171)
    growth:SetWidth(160)
    local preview, icon, border = {}, {}, {}
    local previewCount = addon.visuals and 3 or 2
    for i = 1, previewCount do
        preview[i] = CreateFrame("Frame", nil, panel)
        icon[i] = preview[i]:CreateTexture(nil, "ARTWORK")
        icon[i]:SetAllPoints()
        local art = addon.visuals and (i == 3 and "Spell_Nature_Earthquake" or "INV_Misc_Flower_02")
            or "Ability_Tracking"
        icon[i]:SetTexture("Interface\\Icons\\" .. art)
        border[i] = preview[i]:CreateTexture(nil, "OVERLAY")
        border[i]:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        border[i]:SetBlendMode("ADD")
        border[i]:SetVertexColor(1, .82, .15)
        border[i]:SetPoint("CENTER")
        if addon.visuals then
            preview[i].tile = addon.visuals.IconTile(preview[i], icon[i], i == 1 and "toggle" or nil)
            border[i]:Hide()
        end
    end
    local function refreshPreview()
        local size = BasicTrackingBarDB.size or 36
        local step = size + (addon.visuals and 4 or 8)
        for i = 1, previewCount do
            preview[i]:SetSize(size, size)
            preview[i]:ClearAllPoints()
            local vertical = BasicTrackingBarDB.direction == "vertical"
            local left = not vertical and BasicTrackingBarDB.horizontalGrowth == "left"
            local up = vertical and BasicTrackingBarDB.verticalGrowth == "up"
            local startX, startY = left and 290 or 220, up and -175 or -112
            if addon.visuals then startX, startY = left and 332 or 220, up and -224 or -112 end
            preview[i]:SetPoint("TOPLEFT", startX + (vertical and 0 or (left and -1 or 1) * (i - 1) * step),
                startY + (vertical and (up and 1 or -1) * (i - 1) * step or 0))
            border[i]:SetSize(size * 1.65, size * 1.65)
            if addon.visuals then
                addon.visuals.IconTileState(preview[i].tile, i == 1 and "toggle" or (i == 2 and "active" or "inactive"), i == 3 and BasicTrackingBarDB.dimInactive, addon.GrowthDirection(), true)
            else addon.StyleIcon(icon[i], border[i], i == 1) end
        end
    end
    dropdown:SetupMenu(function(_, menu)
        for _, size in ipairs({28, 36, 44, 52}) do
            menu:CreateRadio(size .. " px", function() return (BasicTrackingBarDB.size or 36) == size end, function()
                BasicTrackingBarDB.size = size
                addon.Refresh()
                refreshPreview()
            end)
        end
    end)
    local function setupGrowth()
        growth:SetupMenu(function(_, menu)
            local vertical = BasicTrackingBarDB.direction == "vertical"
            local field = vertical and "verticalGrowth" or "horizontalGrowth"
            local default = vertical and "down" or "right"
            local options = vertical and { { "up", "Up" }, { "down", "Down" } }
                or { { "left", "Left" }, { "right", "Right" } }
            for _, option in ipairs(options) do
                local key, text = option[1], option[2]
                menu:CreateRadio(text, function() return (BasicTrackingBarDB[field] or default) == key end, function()
                    BasicTrackingBarDB[field] = key
                    addon.Refresh()
                    refreshPreview()
                end)
            end
        end)
    end
    direction:SetupMenu(function(_, menu)
        for _, option in ipairs({ { "horizontal", "Horizontal" }, { "vertical", "Vertical" } }) do
            local key, text = option[1], option[2]
            menu:CreateRadio(text, function() return (BasicTrackingBarDB.direction or "horizontal") == key end, function()
                BasicTrackingBarDB.direction = key
                addon.Refresh()
                setupGrowth()
                refreshPreview()
            end)
        end
    end)
    setupGrowth()
    dim:SetScript("OnClick", function(self)
        BasicTrackingBarDB.dimInactive = self:GetChecked() and true or nil
        addon.Refresh()
        refreshPreview()
    end)
    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(130, 24)
    reset:SetPoint("TOPLEFT", 16, addon.visuals and -290 or -210)
    reset:SetText("Reset position")
    reset:SetScript("OnClick", addon.ResetPosition)
    local help = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    help:SetPoint("TOPLEFT", 16, addon.visuals and -331 or -251)
    help:SetText(addon.visuals and "Use the chevron to expand or collapse the bar. Click an icon to toggle tracking." or "Use + / - to expand or collapse the bar. Click an icon to toggle tracking.")
    local reminderHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    reminderHeader:SetPoint("TOPLEFT", 16, addon.visuals and -370 or -290)
    reminderHeader:SetText("Remind me when missing")
    local reminderHint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    reminderHint:SetPoint("TOPLEFT", 16, addon.visuals and -393 or -313)
    reminderHint:SetText("Choose tracking to show when missing. Click its reminder to enable it.")
    local resetReminder = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    resetReminder:SetSize(150, 24)
    resetReminder:SetPoint("TOPLEFT", 300, addon.visuals and -290 or -210)
    resetReminder:SetText("Reset reminder")
    resetReminder:SetScript("OnClick", addon.ResetReminderPosition)
    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, addon.visuals and -420 or -340)
    scroll:SetPoint("BOTTOMRIGHT", -35, 18)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(500, 1)
    scroll:SetScrollChild(content)
    local rows = {}
    function addon.RefreshSettings(entries)
        entries = entries or addon.GetTrackingEntries()
        for i, entry in ipairs(entries) do
            local row = rows[i]
            if not row then
                row = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
                row:SetPoint("TOPLEFT", 0, -(i - 1) * 32)
                row.icon = row:CreateTexture(nil, "ARTWORK")
                row.icon:SetSize(24, 24)
                row.icon:SetPoint("LEFT", row, "RIGHT", 4, 0)
                row.label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
                row.label:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
                row:SetScript("OnClick", function(self)
                    BasicTrackingBarDB.reminders[self.spellID] = self:GetChecked() and true or nil
                    addon.Refresh()
                end)
                rows[i] = row
            end
            row.spellID = entry.spellID
            row.icon:SetTexture(entry.texture)
            row.label:SetText(entry.name)
            row:SetChecked(BasicTrackingBarDB.reminders[entry.spellID])
            row:Show()
        end
        for i = #entries + 1, #rows do rows[i]:Hide() end
        content:SetHeight(math.max(1, #entries * 32))
    end
    panel:SetScript("OnShow", function()
        dim:SetChecked(BasicTrackingBarDB.dimInactive)
        refreshPreview()
        addon.RefreshSettings()
    end)
    local hub = BasicSeriesSettings
    if not (type(hub) == "table" and hub.version == 1 and type(hub.RegisterPanel) == "function"
        and hub.RegisterPanel("BasicTrackingBar", panel, "Basic Tracking Bar")) then
        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "Basic Tracking Bar"))
    end
end
