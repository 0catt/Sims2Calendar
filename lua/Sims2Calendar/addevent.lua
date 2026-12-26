Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.DefaultEventHour = 9
Sims2Calendar.EarliestEventHour = 7
Sims2Calendar.LatestEventHour = 23

function Sims2Calendar.ChooseType(sim, current, context)
    if current and Sims2Calendar.CanHost(sim, current, context) then
        return current
    end
    return Sims2Calendar.HostTypes(sim, context)[1]
end

-- Build the Add event window
function Sims2Calendar.BuildAddEventView(day, sims, choice, context)
    local view = Sims2Calendar.NewView()
    local host = sims[choice.host]
    view:Text("title", Sims2Calendar.T("addEvent.titleFor", { day = Sims2Calendar.DayName(day) }))
    local fixed = choice.type and Sims2Calendar.FixedHourFor(choice.type)
    local clock12 = not Sims2Calendar.Clock24()
    if clock12 then
        view:Number("eventHour", math.mod(choice.hour + 11, 12) + 1)
        view:Text("eventAmPm", choice.hour >= 12 and Sims2Calendar.T("clock.pm") or Sims2Calendar.T("clock.am"))
    else
        view:Number("eventHour", choice.hour)
    end
    view:Number("eventMinute", choice.minute)
    local controls = { "eventHour", "eventHourFrame", "eventHourUp", "eventHourDown", "eventMinute",
        "eventMinuteFrame", "eventMinuteUp", "eventMinuteDown", "timeColon" }
    if clock12 then
        table.insert(controls, "eventAmPm")
        table.insert(controls, "eventAmPmFrame")
        table.insert(controls, "eventAmPmUp")
        table.insert(controls, "eventAmPmDown")
    end
    for index = 1, table.getn(controls) do
        view:Show(controls[index], not fixed)
    end
    view:Show("fixedTime", fixed and true or false)
    if fixed then
        view:Text("fixedTime", Sims2Calendar.HourText(choice.hour, choice.minute))
    end

    for index = 1, table.getn(sims) do
        view:Show("hostCard_" .. index, index ~= choice.host)
        view:Show("hostSelected_" .. index, index == choice.host)
    end

    local allowed = Sims2Calendar.HostTypes(host, context)
    view:Text("type", choice.type and Sims2Calendar.TypeName(choice.type) or Sims2Calendar.T("addEvent.noneAvailable"))
    view:Show("previousType", table.getn(allowed) > 1)
    view:Show("nextType", table.getn(allowed) > 1)
    view:Show("save", choice.type ~= nil and not choice.noTime)
    local honeymoon = choice.type ~= nil and Sims2Calendar.TypeKey(choice.type) == "wedding" and Sims2Calendar.HasVacationHood()
    view:Show("honeymoonRow", honeymoon)
    return view
end

function Sims2Calendar.PauseGame()
    local read, value = pcall(GetSimulatorGlobal, SimulatorGlobal.Paused) -- GetSimulatorGlobal and SimulatorGlobal are existing ts2 lua functions
    if not read or value ~= 0 then
        return false
    end
    local set, done = pcall(Sims2UI.SetPaused, true)
    return set and done
end

function Sims2Calendar.ResumeGame(paused)
    if paused then
        pcall(Sims2UI.SetPaused, false)
    end
end


--add event window flow
function Sims2Calendar.AddEventFlow(today, day, firstHour, slots)
    local sims = {}
    local simTemp = Sims2Calendar.HouseholdSims(today)

    --only teens and up can schedule parties lol
    for index = 1, table.getn(simTemp) do
        if Sims2Calendar.IsAtLeast(simTemp[index], Sims2Calendar.Ages.teen) then 
            table.insert(sims, simTemp[index])
        end
    end

    if table.getn(sims) == 0 then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.noSims"))
        return false
    end
    local context = Sims2Calendar.NewHostContext(today, day, sims, simTemp)
    context.firstHour = firstHour
    context.slots = slots or {}
    context.planned = Sims2Calendar.LoadEvents(today)
    local freeHour = math.max(Sims2Calendar.DefaultEventHour, firstHour)
    local host = Sims2Calendar.FirstHost(context) or 1
    local choice = {
        host = host,
        type = Sims2Calendar.ChooseType(sims[host], 1, context),
        hour = freeHour,
        minute = 0,
        direction = 1,
    }
    local freeMinute = 0
    local function HourLimits()
        return math.max(firstHour, Sims2Calendar.EarliestHourFor(choice.type)), Sims2Calendar.LatestHourFor(choice.type)
    end
    local function HostSlots()
        local slots = {}
        for index = 1, table.getn(context.slots) do
            table.insert(slots, context.slots[index])
        end
        local busy = Sims2Calendar.Mode().BusySlots(day, sims[choice.host].nid)
        for index = 1, table.getn(busy) do
            table.insert(slots, busy[index])
        end
        return slots
    end
    local function FitTime(target, direction)
        local times = Sims2Calendar.FreeTimes(HostSlots(), choice.type, firstHour)
        local count = table.getn(times)
        if count == 0 then
            return nil
        end
        local best = nil
        for index = 1, count do
            local time = times[index]
            if time == target then
                return target
            end
            if direction > 0 then
                if time > target and not best then
                    best = time
                end
            elseif direction < 0 then
                if time < target then
                    best = time
                end
            elseif not best or math.abs(time - target) < math.abs(best - target) then
                best = time
            end
        end
        if not best then
            best = direction > 0 and times[1] or times[count]
        end
        return best
    end
    local function ApplyFixedHour() -- handles parties with a fixed hour, stuff like New Years Bash
        local fixed = choice.type and Sims2Calendar.FixedHourFor(choice.type)
        if fixed then
            choice.hour = fixed
            choice.minute = 0
            Sims2UI.SetNumberRange("eventHour", fixed, fixed)
            Sims2UI.SetNumberRange("eventMinute", 0, 0)
        elseif choice.fixed then
            choice.hour = freeHour
            choice.minute = freeMinute
        end
        choice.fixed = fixed
        if not fixed then
            local earliest, latest = HourLimits()
            choice.hour = math.min(math.max(choice.hour, earliest), latest)
            choice.minute = math.min(math.max(choice.minute, 0), 59)
            if Sims2Calendar.Clock24() then
                Sims2UI.SetNumberRange("eventHour", earliest - 1, latest + 1)
            else
                Sims2UI.SetNumberRange("eventHour", 0, 13)
            end
            Sims2UI.SetNumberRange("eventMinute", 0, 59)
            local fitted = FitTime(choice.hour * 60 + choice.minute, choice.direction or 0)
            choice.noTime = fitted == nil
            if fitted then
                choice.hour = math.floor(fitted / 60)
                choice.minute = math.mod(fitted, 60)
            end
        else
            choice.noTime = false
        end
        choice.direction = nil
    end
    local function ReadTime(window)
        if choice.fixed then
            return
        end
        local hour = Sims2UI.GetNumber(window, "eventHour")
        local before = choice.hour * 60 + choice.minute
        local wrapped = 0
        if not Sims2Calendar.Clock24() then
            local before = math.mod(choice.hour + 11, 12) + 1
            local pm = choice.hour >= 12
            if hour == 13 then
                hour = 1
            elseif hour == 0 then
                hour = 12
            end
            if before == 11 and hour == 12 and pm then
                hour = 24
            else
                if (before == 11 and hour == 12) or (before == 12 and hour == 11) then
                    pm = not pm
                end
                hour = math.mod(hour, 12) + (pm and 12 or 0)
            end
        end
        local earliest, latest = HourLimits()
        if choice.hour == latest and hour > latest then
            hour = earliest
            wrapped = 1
        elseif choice.hour == earliest and hour < earliest then
            hour = latest
            wrapped = -1
        end
        choice.hour = hour
        choice.minute = Sims2UI.GetNumber(window, "eventMinute")
        local after = choice.hour * 60 + choice.minute
        if wrapped ~= 0 then
            choice.direction = wrapped
        elseif after > before then
            choice.direction = 1
        elseif after < before then
            choice.direction = -1
        else
            choice.direction = 0
        end
        freeHour = choice.hour
        freeMinute = choice.minute
    end
    ApplyFixedHour() 
    local saved = false
    local thumbnails = {}
    local function ShowThumbnails(window)
        local missing = nil
        for index = 1, table.getn(sims) do
                if not thumbnails[index] then
                    local shown, problem = false, "no GUID for this Sim"
                    if sims[index].guid then
                        shown, problem = Sims2UI.SetSimThumbnail(window, "hostThumbnail_" .. index, sims[index].guid)
                    end
                    thumbnails[index] = shown
                    if not shown and not missing then
                        missing = sims[index].name .. ": " .. tostring(problem or "no thumbnail")
                    end
                end
        end
        return missing
    end
    local function Refresh(window)
        ShowThumbnails(window)
        Sims2Calendar.BuildAddEventView(day, sims, choice, context):Apply(window)
    end

    local hostNames = {}
    for index = 1, table.getn(sims) do
        hostNames[index] = sims[index].name
    end
    local paused = Sims2Calendar.PauseGame()
    local ok, problem = Sims2UI.Open(Sims2Calendar.BuildAddEventLayout(hostNames), {
        OnOpen = function(window)
            local missing = ShowThumbnails(window)
            if missing then
                Sims2Calendar.Notify(Sims2Calendar.T("notify.thumbnailFailed", { problem = missing }))
            end
            ApplyFixedHour()
            Sims2Calendar.BuildAddEventView(day, sims, choice, context):Apply(window)
        end,
        OnChange = function(window, control)
            if control == "eventHour" or control == "eventMinute" then
                ReadTime(window)
                ApplyFixedHour()
                Refresh(window)
            end
        end,
        OnClick = function(window, control)
            local _, _, hostIndex = string.find(tostring(control), "^host_(%d+)$")
            if (control == "previousType" or control == "nextType") and choice.type then
                local allowed = Sims2Calendar.HostTypes(sims[choice.host], context)
                local count = table.getn(allowed)
                local position = 1
                for index = 1, count do
                    if allowed[index] == choice.type then
                        position = index
                    end
                end
                local step = control == "nextType" and 1 or -1
                choice.type = allowed[math.mod(position - 1 + step + count, count) + 1]
            elseif (control == "eventAmPmUp" or control == "eventAmPmDown") and not choice.fixed then
                ReadTime(window)
                choice.hour = math.mod(choice.hour + 12, 24)
                freeHour = choice.hour
            elseif hostIndex then
                choice.host = tonumber(hostIndex)
                choice.type = Sims2Calendar.ChooseType(sims[choice.host], choice.type, context)
            elseif control == "save" and choice.type then
                ReadTime(window)
                ApplyFixedHour()
                if choice.noTime then
                    return
                end
                local sim = sims[choice.host] -- party host
                local celebrant = nil -- to whoom, adults throwing parties for adults for example.
                local celebrants = {}
                if Sims2Calendar.TypeKey(choice.type) == "birthday" then
                    local birthdays = Sims2Calendar.BirthdaySims(context)
                    celebrant = birthdays[1]
                    for index = 1, table.getn(birthdays) do
                        celebrants[index] = birthdays[index].nid
                    end
                end
                local event = {
                    family = today.family,
                    dayNumber = day.dayNumber,
                    hour = choice.hour,
                    minute = choice.minute,
                    type = choice.type,
                    host = sim.nid,
                    hostName = sim.name,
                    celebrant = celebrant and celebrant.nid,
                    celebrantName = celebrant and celebrant.name,
                    celebrants = celebrants,
                }
                local honeymoon = Sims2Calendar.TypeKey(choice.type) == "wedding" and Sims2Calendar.HasVacationHood() and Sims2UI.GetChecked(window, "honeymoon")
                saved = { event = event, sims = sims, day = day, hostName = sim.name, honeymoon = honeymoon }
                Sims2UI.Close(window)
                return
            else
                return
            end
            ApplyFixedHour()
            Refresh(window)
        end,
    })
    Sims2Calendar.ResumeGame(paused)
    if not ok then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.addEventFailed", { problem = tostring(problem) }))
    end
    return saved
end
