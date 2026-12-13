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

function Sims2Calendar.EventSummary(choice, host, context)
    local text = Sims2Calendar.TypeName(choice.type) .. " at " .. Sims2Calendar.HourText(choice.hour, choice.minute) ..
        ", thrown by " .. host.name
    if Sims2Calendar.TypeKey(choice.type) == "birthday" then
        local names = {}
        local birthdays = Sims2Calendar.BirthdaySims(context)
        for index = 1, table.getn(birthdays) do
            names[index] = birthdays[index].name
        end
        local count = table.getn(names)
        local last = table.remove(names)
        if count > 1 then
            text = text .. " for " .. table.concat(names, ", ") .. " and " .. last
        elseif last then
            text = text .. " for " .. last
        end
    end
    return text
end

-- Build the Add event window
function Sims2Calendar.BuildAddEventView(day, sims, choice, context)
    local view = Sims2Calendar.NewView()
    local host = sims[choice.host]
    view:Text("title", "Add Event")
    view:Text("date", Sims2Calendar.DayName(day))
    if choice.type then
        view:Text("summary", Sims2Calendar.EventSummary(choice, host, context))
    else
        view:Text("summary", host.name .. " can't throw any of these events.")
    end
    local fixed = choice.type and Sims2Calendar.FixedHourFor(choice.type)
    view:Number("eventHour", choice.hour)
    view:Number("eventMinute", choice.minute)
    local controls = { "eventHour", "eventHourFrame", "eventHourUp", "eventHourDown", "eventMinute",
        "eventMinuteFrame", "eventMinuteUp", "eventMinuteDown", "timeColon" }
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
    view:Text("type", choice.type and Sims2Calendar.TypeName(choice.type) or "")
    view:Show("previousType", table.getn(allowed) > 1)
    view:Show("nextType", table.getn(allowed) > 1)
    view:Show("save", choice.type ~= nil)
    local honeymoon = choice.type ~= nil and Sims2Calendar.TypeKey(choice.type) == "wedding" and Sims2Calendar.HasVacationHood()
    view:Show("honeymoon", honeymoon)
    view:Show("honeymoonLabel", honeymoon)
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
function Sims2Calendar.AddEventFlow(today, day, firstHour)
    local sims = {}
    local simTemp = Sims2Calendar.HouseholdSims(today)

    --only teens and up can schedule parties lol
    for index = 1, table.getn(simTemp) do
        if Sims2Calendar.IsAtLeast(simTemp[index], Sims2Calendar.Ages.teen) then 
            table.insert(sims, simTemp[index])
        end
    end

    if table.getn(sims) == 0 then
        Sims2Calendar.Notify("No Sims were found in this household")
        return false
    end
    local context = Sims2Calendar.NewHostContext(today, day, sims, simTemp)
    context.firstHour = firstHour
    local freeHour = math.max(Sims2Calendar.DefaultEventHour, firstHour)
    local host = Sims2Calendar.FirstHost(context) or 1
    local choice = {
        host = host,
        type = Sims2Calendar.ChooseType(sims[host], 1, context),
        hour = freeHour,
        minute = 0,
    }
    local freeMinute = 0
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
            local earliest = math.max(firstHour, Sims2Calendar.EarliestHourFor(choice.type))
            local latest = Sims2Calendar.LatestHourFor(choice.type)
            choice.hour = math.min(math.max(choice.hour, earliest), latest)
            choice.minute = math.min(math.max(choice.minute, 0), 59)
            Sims2UI.SetNumberRange("eventHour", earliest, latest)
            Sims2UI.SetNumberRange("eventMinute", 0, 59)
        end
    end
    local function ReadTime(window)
        if choice.fixed then
            return
        end
        choice.hour = Sims2UI.GetNumber(window, "eventHour")
        choice.minute = Sims2UI.GetNumber(window, "eventMinute")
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
                Sims2Calendar.Notify("Could not show a Sim's thumbnail. " .. missing)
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
            elseif hostIndex then
                choice.host = tonumber(hostIndex)
                choice.type = Sims2Calendar.ChooseType(sims[choice.host], choice.type, context)
            elseif control == "save" and choice.type then
                ReadTime(window)
                ApplyFixedHour()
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
        Sims2Calendar.Notify("The Add Event window could not open: " .. tostring(problem))
    end
    return saved
end
