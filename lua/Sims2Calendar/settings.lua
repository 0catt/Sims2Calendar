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
        L.Title({ x = 16, y = 10, width = width - 32, height = 30, text = "Events" }),
        L.Checkbox({ id = "calNewYear", x = 16, y = 54, width = 20, height = 14 }),
        L.Text({ x = 42, y = 48, width = width - 58, height = 26, text = "Allow planning New Year's Bash" }),
        L.Checkbox({ id = "calStandIn", x = 16, y = 84, width = 20, height = 14 }),
        L.Text({ x = 42, y = 78, width = width - 58, height = 26,
            text = "Another Sim on the lot hosts when the planned host is away" }),
        L.Text({ x = 42, y = 102, width = width - 58, height = 20, font = "DefaultFont11",
            text = "Weddings and Golden Anniversaries always wait for their host." }),
        L.Text({ x = 16, y = 136, width = 300, height = 24, text = "Hours to wait for the host" }),
        L.Number({ id = "calWaitHours", x = 330, y = 136, min = 1, max = 8,
            value = math.floor(Sims2Calendar.WaitMinutes() / 60) }),
        L.Text({ x = 16, y = 168, width = 300, height = 24, text = "Minutes between tries" }),
        L.Number({ id = "calRetryMinutes", x = 330, y = 168, min = 5, max = 60, step = 5,
            value = Sims2Calendar.RetryEvery() }),
        L.Separator({ x = 16, y = 206, width = width - 32 }),
        L.Title({ x = 16, y = 214, width = width - 32, height = 30, text = "Calendar window" }),
        L.Text({ x = 16, y = 252, width = half - 32, height = 26, text = "Window size" }),
        L.Radio({ id = "calSizeMedium", group = "calWindowSize", x = 16, y = 284, width = 20, height = 15 }),
        L.Text({ x = 42, y = 278, width = 200, height = 26, text = "Medium" }),
        L.Radio({ id = "calSizeBig", group = "calWindowSize", x = 16, y = 312, width = 20, height = 15 }),
        L.Text({ x = 42, y = 306, width = 200, height = 26, text = "Big" }),
        L.Radio({ id = "calSizeVeryBig", group = "calWindowSize", x = 16, y = 340, width = 20, height = 15 }),
        L.Text({ x = 42, y = 334, width = 200, height = 26, text = "Very Big" }),
        L.Text({ x = 42, y = 362, width = half - 58, height = 32, font = "DefaultFont11",
            text = "A size that doesn't fit the screen falls back to a smaller one." }),
        L.Checkbox({ id = "calBigSectionIcons", x = 16, y = 408, width = 20, height = 14 }),
        L.Text({ x = 42, y = 402, width = half - 58, height = 26, text = "Bigger section icons" }),
        L.Text({ x = 42, y = 426, width = half - 58, height = 32, font = "DefaultFont11",
            text = "Makes the day cards icons and strip bigger" }),
        L.Checkbox({ id = "calCompactBirthdays", x = 16, y = 470, width = 20, height = 14 }),
        L.Text({ x = 42, y = 464, width = half - 58, height = 26, text = "Compact Birthdays" }),
        L.Separator({ x = half, y = 252, width = 1, height = 242 }),
        L.Checkbox({ id = "calClock24", x = right, y = 258, width = 20, height = 14 }),
        L.Text({ x = right + 26, y = 252, width = width - right - 42, height = 26, text = "Use 24 hour clock" }),
        L.Separator({ x = 16, y = 500, width = width - 32 }),
        L.Title({ x = 16, y = 508, width = width - 32, height = 30, text = "Seasons" }),
        L.Button({ id = "calAlignSeasons", x = 16, y = 544, width = 240, height = 28,
            text = "Run Adjust Seasons Script" }),
        L.Text({ x = 266, y = 546, width = width - 282, height = 24, font = "DefaultFont11",
            text = "Adjust the season remaining days to match the calendar" }),
    }
    if Sims2Calendar.TroubleshootingShown() then
        table.insert(controls, L.Separator({ x = 16, y = 586, width = width - 32 }))
        table.insert(controls, L.Title({ x = 16, y = 594, width = width - 32, height = 30, text = "Troubleshooting" }))
        table.insert(controls, L.Button({ id = "calReport", x = 16, y = 630, width = 160, height = 28,
            text = "Save Report", tip = "Save the calendar's state to the log" }))
        table.insert(controls, L.Button({ id = "calReset", x = 186, y = 630, width = 160, height = 28,
            text = "Reset Calendar", tip = "Helps reset the calendar if it's stuck" }))
        table.insert(controls, L.Button({ id = "calClear", x = 356, y = 630, width = 160, height = 28,
            text = "Clear Calendar", tip = "Removes all planned events and vacations" }))
    end
    return controls
end

function Sims2Calendar.SaveSettings(window)
    Sims2Calendar.SetSetting("newyearsbash", Sims2UI.GetChecked(window, "calNewYear") and true or false)
    Sims2Calendar.SetSetting("standinhost", Sims2UI.GetChecked(window, "calStandIn") and true or false)
    Sims2Calendar.SetSetting("clock24", Sims2UI.GetChecked(window, "calClock24") and true or false)
    Sims2Calendar.SetSetting("bigsectionicons", Sims2UI.GetChecked(window, "calBigSectionIcons") and true or false)
    Sims2Calendar.SetSetting("compactbirthdays", Sims2UI.GetChecked(window, "calCompactBirthdays") and true or false)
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
    local radios = { medium = "calSizeMedium", big = "calSizeBig", verybig = "calSizeVeryBig" }
    Sims2UI.SelectRadio(window, radios[Sims2Calendar.WindowSize()] or "calSizeMedium")
end
