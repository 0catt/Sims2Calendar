Sims2Calendar = Sims2Calendar or {}

function Sims2Calendar.Setting(key, default)
    if Sims2UI and Sims2UI.GetModSetting then
        return Sims2UI.GetModSetting(Sims2Calendar.SettingsId, key, default)
    end
    return default
end

function Sims2Calendar.SetSetting(key, value)
    Sims2UI.SetModSetting(Sims2Calendar.SettingsId, key, value)
end

function Sims2Calendar.NewYearAllowed()
    return Sims2Calendar.Setting("newyearsbash", true)
end

function Sims2Calendar.StandInAllowed()
    return Sims2Calendar.Setting("standinhost", Sims2Calendar.UseStandInHost)
end

function Sims2Calendar.WaitMinutes()
    return Sims2Calendar.Setting("waitminutes", Sims2Calendar.MaxWaitMinutes)
end

function Sims2Calendar.RetryEvery()
    return Sims2Calendar.Setting("retryminutes", Sims2Calendar.RetryMinutes)
end

function Sims2Calendar.Clock24()
    return Sims2Calendar.Setting("clock24", true)
end

function Sims2Calendar.TroubleshootingShown()
    return Sims2Calendar.Setting("troubleshooting", false)
end

function Sims2Calendar.BigSectionIcons()
    return Sims2Calendar.Setting("bigsectionicons", false)
end

function Sims2Calendar.CompactBirthdays()
    return Sims2Calendar.Setting("compactbirthdays", true)
end

function Sims2Calendar.CompactSchedule()
    return Sims2Calendar.Setting("compactschedule", false)
end

function Sims2Calendar.WindowSize()
    local size = Sims2Calendar.Setting("windowsize", "medium")
    if Sims2Calendar.WindowSizes and Sims2Calendar.WindowSizes[size] then
        return size
    end
    return "medium"
end

function Sims2Calendar.SettingsControls(L, width)
    local half = math.floor(width / 2)
    local right = half + 16
    local controls = {
        L.Title({ x = 16, y = 10, width = width - 32, height = 30, text = Sims2Calendar.T("settings.events") }),
        L.Checkbox({ id = "calNewYear", x = 16, y = 54, width = 20, height = 14 }),
        L.Text({ x = 42, y = 48, width = width - 58, height = 26, text = Sims2Calendar.T("settings.newYear") }),
        L.Checkbox({ id = "calStandIn", x = 16, y = 84, width = 20, height = 14 }),
        L.Text({ x = 42, y = 78, width = width - 58, height = 26,
            text = Sims2Calendar.T("settings.standIn") }),
        L.Text({ x = 42, y = 102, width = width - 58, height = 20, font = "DefaultFont11",
            text = Sims2Calendar.T("settings.standInNote") }),
        L.Text({ x = 16, y = 136, width = 300, height = 24, text = Sims2Calendar.T("settings.waitHours") }),
        L.Number({ id = "calWaitHours", x = 330, y = 136, min = 1, max = 8,
            value = math.floor(Sims2Calendar.WaitMinutes() / 60) }),
        L.Text({ x = 16, y = 168, width = 300, height = 24, text = Sims2Calendar.T("settings.retryMinutes") }),
        L.Number({ id = "calRetryMinutes", x = 330, y = 168, min = 5, max = 60, step = 5,
            value = Sims2Calendar.RetryEvery() }),
        L.Separator({ x = 16, y = 206, width = width - 32 }),
        L.Title({ x = 16, y = 214, width = width - 32, height = 30, text = Sims2Calendar.T("settings.window") }),
        L.Text({ x = 16, y = 252, width = half - 32, height = 26, text = Sims2Calendar.T("settings.windowSize") }),
        L.Radio({ id = "calSizeMedium", group = "calWindowSize", x = 16, y = 284, width = 20, height = 15 }),
        L.Text({ x = 42, y = 278, width = 200, height = 26, text = Sims2Calendar.T("settings.sizeMedium") }),
        L.Radio({ id = "calSizeBig", group = "calWindowSize", x = 16, y = 312, width = 20, height = 15 }),
        L.Text({ x = 42, y = 306, width = 200, height = 26, text = Sims2Calendar.T("settings.sizeBig") }),
        L.Radio({ id = "calSizeVeryBig", group = "calWindowSize", x = 16, y = 340, width = 20, height = 15 }),
        L.Text({ x = 42, y = 334, width = 200, height = 26, text = Sims2Calendar.T("settings.sizeVeryBig") }),
        L.Text({ x = 42, y = 362, width = half - 58, height = 32, font = "DefaultFont11",
            text = Sims2Calendar.T("settings.sizeNote") }),
        L.Checkbox({ id = "calBigSectionIcons", x = 16, y = 408, width = 20, height = 14 }),
        L.Text({ x = 42, y = 402, width = half - 58, height = 26, text = Sims2Calendar.T("settings.bigIcons") }),
        L.Text({ x = 42, y = 426, width = half - 58, height = 32, font = "DefaultFont11",
            text = Sims2Calendar.T("settings.bigIconsNote") }),
        L.Checkbox({ id = "calCompactBirthdays", x = 16, y = 470, width = 20, height = 14 }),
        L.Text({ x = 42, y = 464, width = half - 58, height = 26, text = Sims2Calendar.T("settings.compactBirthdays") }),
        L.Separator({ x = half, y = 252, width = 1, height = 242 }),
        L.Checkbox({ id = "calClock24", x = right, y = 258, width = 20, height = 14 }),
        L.Text({ x = right + 26, y = 252, width = width - right - 42, height = 26, text = Sims2Calendar.T("settings.clock24") }),
        L.Separator({ x = 16, y = 500, width = width - 32 }),
        L.Title({ x = 16, y = 508, width = width - 32, height = 30, text = Sims2Calendar.T("settings.university") }),
        L.Checkbox({ id = "calCompactSchedule", x = 16, y = 550, width = 20, height = 14 }),
        L.Text({ x = 42, y = 544, width = width - 58, height = 26, text = Sims2Calendar.T("settings.compactSchedule") }),
        L.Separator({ x = 16, y = 578, width = width - 32 }),
        L.Title({ x = 16, y = 586, width = width - 32, height = 30, text = Sims2Calendar.T("settings.seasons") }),
        L.Button({ id = "calAlignSeasons", x = 16, y = 622, width = 240, height = 28,
            text = Sims2Calendar.T("settings.alignSeasons") }),
        L.Text({ x = 266, y = 624, width = width - 282, height = 24, font = "DefaultFont11",
            text = Sims2Calendar.T("settings.alignSeasonsNote") }),
    }
    if Sims2Calendar.TroubleshootingShown() then
        table.insert(controls, L.Separator({ x = 16, y = 664, width = width - 32 }))
        table.insert(controls, L.Title({ x = 16, y = 672, width = width - 32, height = 30, text = Sims2Calendar.T("settings.troubleshooting") }))
        table.insert(controls, L.Button({ id = "calReport", x = 16, y = 708, width = 160, height = 28,
            text = Sims2Calendar.T("settings.report"), tip = Sims2Calendar.T("settings.reportTip") }))
        table.insert(controls, L.Button({ id = "calReset", x = 186, y = 708, width = 160, height = 28,
            text = Sims2Calendar.T("settings.reset"), tip = Sims2Calendar.T("settings.resetTip") }))
        table.insert(controls, L.Button({ id = "calClear", x = 356, y = 708, width = 160, height = 28,
            text = Sims2Calendar.T("settings.clear"), tip = Sims2Calendar.T("settings.clearTip") }))
    end
    return controls
end

function Sims2Calendar.SaveSettings(window)
    Sims2Calendar.SetSetting("newyearsbash", Sims2UI.GetChecked(window, "calNewYear") and true or false)
    Sims2Calendar.SetSetting("standinhost", Sims2UI.GetChecked(window, "calStandIn") and true or false)
    Sims2Calendar.SetSetting("clock24", Sims2UI.GetChecked(window, "calClock24") and true or false)
    Sims2Calendar.SetSetting("bigsectionicons", Sims2UI.GetChecked(window, "calBigSectionIcons") and true or false)
    Sims2Calendar.SetSetting("compactbirthdays", Sims2UI.GetChecked(window, "calCompactBirthdays") and true or false)
    Sims2Calendar.SetSetting("compactschedule", Sims2UI.GetChecked(window, "calCompactSchedule") and true or false)
    Sims2Calendar.SetSetting("troubleshooting", Sims2Calendar.TroubleshootingShown())
    local hours = Sims2UI.GetNumber(window, "calWaitHours")
    if hours then
        Sims2Calendar.SetSetting("waitminutes", hours * 60)
    end
    local retry = Sims2UI.GetNumber(window, "calRetryMinutes")
    if retry then
        Sims2Calendar.SetSetting("retryminutes", retry)
    end
    local size = Sims2UI.GetRadio(window, "calWindowSize")
    local sizes = { calSizeMedium = "medium", calSizeBig = "big", calSizeVeryBig = "verybig" }
    if sizes[size] then
        Sims2Calendar.SetSetting("windowsize", sizes[size])
    end
end

function Sims2Calendar.ShowSettings(window)
    Sims2UI.SetChecked(window, "calNewYear", Sims2Calendar.NewYearAllowed())
    Sims2UI.SetChecked(window, "calStandIn", Sims2Calendar.StandInAllowed())
    Sims2UI.SetChecked(window, "calClock24", Sims2Calendar.Clock24())
    Sims2UI.SetChecked(window, "calBigSectionIcons", Sims2Calendar.BigSectionIcons())
    Sims2UI.SetChecked(window, "calCompactBirthdays", Sims2Calendar.CompactBirthdays())
    Sims2UI.SetChecked(window, "calCompactSchedule", Sims2Calendar.CompactSchedule())
    local radios = { medium = "calSizeMedium", big = "calSizeBig", verybig = "calSizeVeryBig" }
    Sims2UI.SelectRadio(window, radios[Sims2Calendar.WindowSize()] or "calSizeMedium")
end
