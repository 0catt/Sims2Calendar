Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.DefaultEventHour = 18
Sims2Calendar.EarliestEventHour = 7
Sims2Calendar.LatestEventHour = 23
Sims2Calendar.BirthdayType = 4
Sims2Calendar.PartyHours = { 8, 23 }
Sims2Calendar.EventHours = { [2] = { 7, 21 } }

function Sims2Calendar.EarliestHourFor(eventType)
    return (Sims2Calendar.EventHours[eventType] or Sims2Calendar.PartyHours)[1]
end

function Sims2Calendar.LatestHourFor(eventType)
    local latest = (Sims2Calendar.EventHours[eventType] or Sims2Calendar.PartyHours)[2]
    if eventType == Sims2Calendar.BirthdayType and Sims2Calendar.AgingHour and Sims2Calendar.AgingHour > 0 then
        latest = math.min(latest, Sims2Calendar.AgingHour - 1)
    end
    return latest
end

function Sims2Calendar.ChooseType(sim, current, context)
    if current and Sims2Calendar.CanHost(sim, current, context) then
        return current
    end
    return Sims2Calendar.HostTypes(sim, context)[1]
end

function Sims2Calendar.EventSummary(choice, host, context)
    local text = Sims2Calendar.EventTypes[choice.type] .. " at " .. Sims2Calendar.HourText(choice.hour) ..
        ", thrown by " .. host.name
    if choice.type == Sims2Calendar.BirthdayType then
        local names = {}
        local birthdays = Sims2Calendar.BirthdaySims(context)
        for index = 1, table.getn(birthdays) do
            names[index] = birthdays[index].name
        end
        text = text .. " for " .. table.concat(names, " and ")
    end
    return text
end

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
    view:Text("hour", Sims2Calendar.HourText(choice.hour))
    local fixed = choice.type and Sims2Calendar.FixedEventHours[choice.type]
    view:Show("earlier", not fixed)
    view:Show("later", not fixed)

    for index = 1, table.getn(sims) do
        view:Show("hostCard_" .. index, index ~= choice.host)
        view:Show("hostSelected_" .. index, index == choice.host)
    end

    local allowed = Sims2Calendar.HostTypes(host, context)
    view:Text("type", choice.type and Sims2Calendar.EventTypes[choice.type] or "")
    view:Show("previousType", table.getn(allowed) > 1)
    view:Show("nextType", table.getn(allowed) > 1)
    view:Show("save", choice.type ~= nil)
    return view
end

function Sims2Calendar.AddEventFlow(today, day, firstHour)
    local sims = Sims2Calendar.HouseholdSims(today)
    if table.getn(sims) == 0 then
        Sims2Calendar.Notify("no Sims were found in this household, so no event can be planned.")
        return false
    end
    local context = Sims2Calendar.NewHostContext(today, day, sims)
    context.firstHour = firstHour
    local freeHour = math.max(Sims2Calendar.DefaultEventHour, firstHour)
    local host = Sims2Calendar.FirstHost(context) or 1
    local choice = {
        host = host,
        type = Sims2Calendar.ChooseType(sims[host], 1, context),
        hour = freeHour,
    }
    local function ApplyFixedHour()
        local fixed = choice.type and Sims2Calendar.FixedEventHours[choice.type]
        if fixed then
            choice.hour = fixed
        elseif choice.fixed then
            choice.hour = freeHour
        end
        choice.fixed = fixed
        if not fixed then
            local earliest = math.max(firstHour, Sims2Calendar.EarliestHourFor(choice.type))
            choice.hour = math.min(math.max(choice.hour, earliest), Sims2Calendar.LatestHourFor(choice.type))
        end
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
    local ok, problem = Sims2UI.Open(Sims2Calendar.BuildAddEventLayout(hostNames), {
        OnOpen = function(window)
            local missing = ShowThumbnails(window)
            if missing then
                Sims2Calendar.Notify("could not show a Sim's thumbnail. " .. missing)
            end
            Sims2Calendar.BuildAddEventView(day, sims, choice, context):Apply(window)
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
            elseif control == "earlier" and not choice.fixed then
                choice.hour = math.max(firstHour, Sims2Calendar.EarliestHourFor(choice.type), choice.hour - 1)
                freeHour = choice.hour
            elseif control == "later" and not choice.fixed then
                choice.hour = math.min(Sims2Calendar.LatestHourFor(choice.type), choice.hour + 1)
                freeHour = choice.hour
            elseif control == "save" and choice.type then
                local sim = sims[choice.host]
                local celebrant = nil
                if choice.type == Sims2Calendar.BirthdayType then
                    celebrant = Sims2Calendar.BirthdaySims(context)[1]
                end
                local event = {
                    family = today.family,
                    dayNumber = day.dayNumber,
                    hour = choice.hour,
                    type = choice.type,
                    host = sim.nid,
                    hostName = sim.name,
                    celebrant = celebrant and celebrant.nid,
                    celebrantName = celebrant and celebrant.name,
                }
                saved = { event = event, sims = sims, day = day, hostName = sim.name }
                Sims2UI.Close(window)
                return
            else
                return
            end
            ApplyFixedHour()
            Refresh(window)
        end,
    })
    if not ok then
        Sims2Calendar.Notify("the Add Event window could not open: " .. tostring(problem))
    end
    return saved
end
