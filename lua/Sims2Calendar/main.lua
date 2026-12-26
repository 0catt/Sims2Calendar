Sims2Calendar = Sims2Calendar or {}

function Sims2Calendar.OpenFromGame(showProblem)
    Sims2Calendar.Run(function()
        local problem = Sims2Calendar.LotProblem()
        if problem then
            if showProblem then
                Sims2Calendar.Notify(problem)
            end
            return
        end
        Sims2Calendar.uniStudentChoice = nil
        Sims2Calendar.OpenCalendar()
    end)
end

RegisterCheat("calendar", "calendar: Opens the Sims2Calendar window.", function()
    Sims2Calendar.OpenFromGame(true)
end)

Sims2Calendar.barChecked = true

function Sims2Calendar.UpdateBarButton()
    if Sims2Calendar.barChecked then
        return
    end
    local ok, problem = pcall(Sims2Calendar.LotProblem)
    if not ok then
        return
    end
    if Sims2UI.SetBarButton("calendar", { enabled = problem == nil, tip = Sims2Calendar.T("bar.calendar") }) then
        Sims2Calendar.barChecked = true
    end
end

Sims2Calendar.CalendarKey = 77
Sims2Calendar.ControlKey = 17

function Sims2Calendar.KeyHeld(code)
    local held = KBM_GetKey(code)
    return held == true or (type(held) == "number" and held ~= 0), held
end

function Sims2Calendar.CheckHotkey()
    if not KBM_GetKey or not Sims2Calendar.SimulatorReady() then
        return
    end
    local ok, keyDown, held = pcall(Sims2Calendar.KeyHeld, Sims2Calendar.CalendarKey)
    local controlOk, controlDown = pcall(Sims2Calendar.KeyHeld, Sims2Calendar.ControlKey)
    if not ok or not controlOk then
        if not Sims2Calendar.hotkeyFailed then
            Sims2Calendar.hotkeyFailed = true
            Sims2Calendar.Log("hotkey: KBM_GetKey failed: " .. tostring(ok and controlDown or keyDown))
        end
        return
    end
    local down = keyDown and controlDown
    local pressed = down and not Sims2Calendar.hotkeyHeld
    Sims2Calendar.hotkeyHeld = down
    if not pressed then
        return
    end
    if not Sims2Calendar.hotkeySeen then
        Sims2Calendar.hotkeySeen = true
        Sims2Calendar.Log("hotkey: KBM_GetKey(" .. Sims2Calendar.CalendarKey .. ") returned " .. tostring(held))
    end
    local live = Sims2Calendar.liveCalendar
    if live then
        Sims2Calendar.liveCalendar = nil
        pcall(Sims2UI.Close, live.window)
        return
    end
    Sims2Calendar.OpenFromGame()
end

if not Sims2Calendar.hotkeyCallback then
    Sims2Calendar.hotkeyCallback = true
    AddGameCallback(Delegates.OnFrameUpdate, function()
        pcall(Sims2Calendar.CheckHotkey)
    end, 0)
end

function Sims2Calendar.FinishLotLoad()
    if not Sims2Calendar.lotLoading then
        return
    end
    local family = Sims2Calendar.Global("Current Family")
    if type(family) ~= "number" or family <= 0 then
        return
    end
    Sims2Calendar.lotLoading = nil
    Sims2Calendar.loadedLot = Sims2Calendar.Global("Current House")
    Sims2Calendar.Log("lot loaded: lot " .. tostring(Sims2Calendar.loadedLot) .. ", family " .. family ..
        ", zoning " .. tostring(Sims2Calendar.Global("Lot Zoning")))
    Sims2Calendar.SafeSync()
    if Sims2Calendar.QueueSeasonCheck then
        pcall(Sims2Calendar.QueueSeasonCheck)
    end
    pcall(Sims2Calendar.RemoveIdleController)
end

if not Sims2Calendar.scheduleCallbacks then
    Sims2Calendar.scheduleCallbacks = true
    AddGameCallback(Delegates.OnLotLoaded, function()
        Sims2Calendar.leftLot = false
        Sims2Calendar.barChecked = false
        Sims2Calendar.ForgetLot()
        Sims2Calendar.lotLoading = nil
        if not Sims2Calendar.FrameworkReady() then
            Sims2Calendar.WarnNoFramework()
            return
        end
        local ok, problem = pcall(Sims2Calendar.LotProblem)
        if not ok or problem then
            return
        end
        Sims2Calendar.lotLoading = true
    end, 0)
    if Delegates.OnNeighborhoodLoaded then
        AddGameCallback(Delegates.OnNeighborhoodLoaded, function()
            Sims2Calendar.leftLot = true
            Sims2Calendar.lotLoading = nil
            Sims2Calendar.seasonCheck = nil
            Sims2Calendar.ForgetLot()
            Sims2Calendar.guestPick = nil
            Sims2Calendar.vacationBook = nil
        end, 0)
    end
    AddGameCallback(Delegates.OnFrameUpdate, function()
        if not Sims2Calendar.SimulatorReady() or not Sims2Calendar.FrameworkReady() then
            return
        end

        pcall(Sims2Calendar.UpdateBarButton)
        local ok, problem = pcall(Sims2Calendar.FinishLotLoad)
        if not ok then
            Sims2Calendar.lotLoading = nil
            Sims2Calendar.LogProblem("lot load", problem)
        end
        ok, problem = pcall(Sims2Calendar.CheckStarted)
        if not ok then
            Sims2Calendar.LogProblem("schedule check", problem)
        end
        ok, problem = pcall(Sims2Calendar.HourlySync)
        if not ok then
            Sims2Calendar.LogProblem("hourly check", problem)
        end
        if Sims2Calendar.seasonCheck then
            ok, problem = pcall(Sims2Calendar.TickSeasonCheck)
            if not ok then
                Sims2Calendar.seasonCheck = nil
                Sims2Calendar.Log("season check failed: " .. tostring(problem))
            end
        end
        if Sims2Calendar.TickVacations then
            ok, problem = pcall(Sims2Calendar.TickVacations)
            if not ok then
                Sims2Calendar.LogProblem("vacation check", problem)
            end
        end
        ok, problem = pcall(Sims2Calendar.TickCalendar)
        if not ok then
            Sims2Calendar.liveCalendar = nil
            Sims2Calendar.LogProblem("calendar update", problem)
        end
        ok, problem = pcall(Sims2Calendar.WatchPartyTiming)
        if not ok then
            Sims2Calendar.partyTiming = nil
            Sims2Calendar.LogProblem("party timing", problem)
        end
        if Sims2Calendar.WatchWeatherSegment then
            ok, problem = pcall(Sims2Calendar.WatchWeatherSegment)
            if not ok then
                Sims2Calendar.segmentWatch = nil
                Sims2Calendar.LogProblem("weather segment watch", problem)
            end
        end
    end, 0)
end

Sims2Calendar.Icon = "Sims2Calendar/assets/calendar.png"
Sims2Calendar.SettingsId = "sims2calendar"
Sims2UIBarQueue = Sims2UIBarQueue or {}

table.insert(Sims2UIBarQueue, {
    id = "calendar",
    image = Sims2Calendar.Icon,
    tip = "Calendar (Ctrl+M)",
    order = 10,
    onClick = function()
        Sims2Calendar.OpenFromGame()
    end,
})

Sims2UISettingsQueue = Sims2UISettingsQueue or {}

table.insert(Sims2UISettingsQueue, {
    id = Sims2Calendar.SettingsId,
    title = "Sims2Calendar",
    icon = Sims2Calendar.Icon,
    iconWidth = 30,
    iconHeight = 30,
    controls = function(L, width)
        return Sims2Calendar.SettingsControls(L, width)
    end,
    save = function(window)
        Sims2Calendar.SaveSettings(window)
    end,
    handlers = {
        OnOpen = function(window)
            Sims2Calendar.ShowSettings(window)
        end,
        OnClick = function(window, control)
            if control == "calAlignSeasons" then
                Sims2Calendar.Run(Sims2Calendar.AlignSeasonsNow)
            elseif control == "calReport" then
                Sims2Calendar.Run(Sims2Calendar.Report)
            elseif control == "calReset" then
                Sims2Calendar.RunOnLot(Sims2Calendar.Reset)
            elseif control == "calClear" then
                Sims2Calendar.RunOnLot(Sims2Calendar.Clear)
            end
        end,
    },
})
