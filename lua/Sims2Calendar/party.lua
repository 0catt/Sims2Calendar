Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.ResultCheckFrames = 30
Sims2Calendar.RetryMinutes = 10
Sims2Calendar.GiveUpMinutes = 120
Sims2Calendar.PushGraceMinutes = 15
Sims2Calendar.MaxWaitMinutes = 240

function Sims2Calendar.DateFromDayNumber(dayNumber)
    local era = math.floor(dayNumber / 146097)
    local dayOfEra = dayNumber - era * 146097
    local yearOfEra = math.floor((dayOfEra - math.floor(dayOfEra / 1460) + math.floor(dayOfEra / 36524) -
        math.floor(dayOfEra / 146096)) / 365)
    local dayOfYear = dayOfEra - (365 * yearOfEra + math.floor(yearOfEra / 4) - math.floor(yearOfEra / 100))
    local shiftedMonth = math.floor((5 * dayOfYear + 2) / 153)
    local day = dayOfYear - math.floor((153 * shiftedMonth + 2) / 5) + 1
    local month = shiftedMonth + 3
    if shiftedMonth >= 10 then
        month = shiftedMonth - 9
    end
    local year = yearOfEra + era * 400
    if month <= 2 then
        year = year + 1
    end
    return year, month, day
end

function Sims2Calendar.Minutes(today)
    return today.dayNumber * 1440 + today.hour * 60 + (today.minute or 0)
end

function Sims2Calendar.CallHour(event)
    local info = Sims2Calendar.TypeInfo(event.type)
    return info and info.callHour or event.hour
end

function Sims2Calendar.CallMinute(event)
    local info = Sims2Calendar.TypeInfo(event.type)
    if info and info.callHour then
        return 0
    end
    return event.minute or 0
end

function Sims2Calendar.EventStart(event)
    return event.dayNumber * 1440 + Sims2Calendar.CallHour(event) * 60 + Sims2Calendar.CallMinute(event)
end

function Sims2Calendar.NextEventStart(event, events)
    local start = Sims2Calendar.EventStart(event)
    local nextStart = nil
    for index = 1, table.getn(events) do
        local other = events[index].dayNumber * 1440 +
            Sims2Calendar.EventSlotMinute(events[index].type, events[index].hour, events[index].minute)
        if other > start and not Sims2Calendar.SameEvent(events[index], event) and
            (not nextStart or other < nextStart) then
            nextStart = other
        end
    end
    return nextStart
end

function Sims2Calendar.EventDeadline(event, events)
    local deadline = math.min(Sims2Calendar.EventStart(event) + Sims2Calendar.WaitMinutes(),
        event.dayNumber * 1440 + 1440)
    local info = Sims2Calendar.TypeInfo(event.type)
    local latest = info and info.latestCallHour
    if latest then
        deadline = math.min(deadline, event.dayNumber * 1440 + latest * 60)
    end
    local agingHour = Sims2Calendar.GetAgingHour()
    if Sims2Calendar.TypeKey(event.type) == "birthday" and agingHour and agingHour > 0 then
        deadline = math.min(deadline, event.dayNumber * 1440 + agingHour * 60)
    end
    local nextStart = Sims2Calendar.NextEventStart(event, events or Sims2Calendar.LoadEvents(Sims2Calendar.GetToday()))
    if nextStart then
        deadline = math.min(deadline, nextStart - Sims2Calendar.EventBlockMinutes())
    end
    return deadline
end

function Sims2Calendar.HostObject(event)
    local id = Sims2Calendar.Try(function() return Neighbor.new(event.host):GetObjectID() end)
    if type(id) ~= "number" or id <= 0 then
        return nil
    end
    if not Sims2Calendar.Try(function() return GetObjectName(id) end) then
        return nil
    end
    return id
end

Sims2Calendar.UseStandInHost = true
Sims2Calendar.HostRefreshMinutes = 60

function Sims2Calendar.PresentObject(id)
    if type(id) ~= "number" or id <= 0 then
        return nil
    end
    if not Sims2Calendar.Try(function() return GetObjectName(id) end) then
        return nil
    end
    return id
end

function Sims2Calendar.AtHome(id)
    if not Sims2Calendar.PresentObject(id) then
        return nil
    end
    if not Sims2Calendar.IsHome({ objectId = id }) then
        return nil
    end
    return id
end

function Sims2Calendar.StandInHost(event, today)
    if not Sims2Calendar.StandInAllowed() or (Sims2Calendar.TypeInfo(event.type) or {}).plannedHostOnly then
        return nil
    end
    local sims = Sims2Calendar.HouseholdSims(today)
    local context = Sims2Calendar.NewHostContext(today, { offset = 0, dayNumber = today.dayNumber }, sims)
    for index = 1, table.getn(sims) do
        local sim = sims[index]
        if sim.nid ~= event.host and Sims2Calendar.AtHome(sim.objectId) and
            Sims2Calendar.CanHost(sim, event.type, context) then
            return sim
        end
    end
    return nil
end

function Sims2Calendar.IsEarlier(first, second)
    return Sims2Calendar.EventStart(first) < Sims2Calendar.EventStart(second)
end

function Sims2Calendar.LoadParty(controller, event, hostObject)
    SetObjectArray(controller, Sims2Calendar.GuestArray, event.guests or {})
    SetObjectAttribute(controller, Sims2Calendar.Attr.PartyKind, Sims2Calendar.PartyKind(event.type))
    SetObjectAttribute(controller, Sims2Calendar.Attr.Host, hostObject or 0)
end

function Sims2Calendar.Arm(controller, event)
    local year, month, day = Sims2Calendar.DateFromDayNumber(event.dayNumber)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Armed, 0)
    Sims2Calendar.LoadParty(controller, event, Sims2Calendar.HostObject(event))
    SetObjectAttribute(controller, Sims2Calendar.Attr.Year, year)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Month, month)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Day, day)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Hour, Sims2Calendar.CallHour(event))
    if Sims2Calendar.CallMinute(event) == 0 then
        SetObjectAttribute(controller, Sims2Calendar.Attr.Armed, 1)
    end
    Sims2Calendar.armedEvent = event
    local key = controller .. ":" .. event.dayNumber .. ":" .. tostring(event.type) .. ":" .. tostring(event.host) .. ":" ..
        Sims2Calendar.CallHour(event) .. ":" .. Sims2Calendar.CallMinute(event)
    if Sims2Calendar.scheduledKey == key then
        return
    end
    Sims2Calendar.scheduledKey = key
    Sims2Calendar.Log("scheduled " .. Sims2Calendar.EventName(event) .. " by " .. tostring(event.hostName) ..
        " for " .. year .. "-" .. month .. "-" .. day .. " " ..
        Sims2Calendar.HourText(Sims2Calendar.CallHour(event), Sims2Calendar.CallMinute(event)) ..
        " on controller " .. controller)
end

function Sims2Calendar.CheckLeftHosts(today)
    local known = Sims2Calendar.knownEvents
    Sims2Calendar.knownEvents = nil
    if not known or known.family ~= today.family then
        return false
    end
    local living = {}
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        living[members[index]] = true
    end
    local now = Sims2Calendar.Minutes(today)
    for index = 1, table.getn(known.events) do
        local event = known.events[index]
        if not living[event.host] and now < Sims2Calendar.EventStart(event) then
            local text = Sims2Calendar.T("notify.hostLeft", { event = Sims2Calendar.EventName(event),
                host = tostring(event.hostName), time = Sims2Calendar.HourText(event.hour, event.minute) })
            Sims2Calendar.Log("host " .. tostring(event.hostName) .. " left the household, cancelling " ..
                Sims2Calendar.EventName(event) .. " planned for day " .. event.dayNumber .. " at " ..
                Sims2Calendar.HourText(event.hour, event.minute))
            local started = Sims2Calendar.DropEvent(today, event, function(extra)
                Sims2Calendar.Notify(text .. extra)
            end)
            if started and event.honeymoon then
                return true
            end
        end
    end
    return false
end

function Sims2Calendar.Disarm(controller)
    Sims2Calendar.armedEvent = nil
    Sims2Calendar.scheduledKey = nil
    if controller then
        SetObjectAttribute(controller, Sims2Calendar.Attr.Armed, 0)
    end
end

function Sims2Calendar.BeginPending(event, now, events)
    Sims2Calendar.pending = {
        event = event,
        deadline = Sims2Calendar.EventDeadline(event, events),
        nextTry = now,
        waitingResult = false,
        pushed = false,
    }
    Sims2Calendar.Log("pending " .. Sims2Calendar.EventName(event) .. " by " .. tostring(event.hostName))
end

function Sims2Calendar.FinishPending(today, message)
    local pending = Sims2Calendar.pending
    Sims2Calendar.pending = nil
    if Sims2Calendar.scheduleController then
        pcall(SetObjectAttribute, Sims2Calendar.scheduleController, Sims2Calendar.Attr.Stage, 0)
    end
    if not pending then
        return
    end
    Sims2Calendar.RemoveEvent(today, pending.event)
    if message then
        Sims2Calendar.Notify(message)
    end
end

function Sims2Calendar.NotifyWaiting(pending, reason)
    if pending.notified then
        return
    end
    pending.notified = true
    local event = pending.event
    local name = pending.standIn and pending.standIn.name or event.hostName
    local deadline = math.mod(pending.deadline, 1440)
    Sims2Calendar.Notify(Sims2Calendar.T("notify.waiting." .. reason, { host = tostring(name),
        event = Sims2Calendar.EventName(event), time = Sims2Calendar.HourText(math.floor(deadline / 60), math.mod(deadline, 60)) }))
end

function Sims2Calendar.PendingHost(pending, today)
    local event = pending.event
    local plannedObject = Sims2Calendar.AtHome(Sims2Calendar.HostObject(event))
    if plannedObject and (pending.hostFailures or 0) == 0 then
        return plannedObject, event.hostName, false
    end
    local standIn = pending.standIn
    if not standIn or not Sims2Calendar.AtHome(standIn.objectId) then
        standIn = Sims2Calendar.StandInHost(event, today)
    end
    if standIn then
        return standIn.objectId, standIn.name, standIn
    end
    if plannedObject then
        return plannedObject, event.hostName, false
    end
    return nil
end

function Sims2Calendar.TryPending(controller, today, now)
    local pending = Sims2Calendar.pending
    local event = pending.event
    local graceEnd = pending.pushedAt and pending.pushedAt + Sims2Calendar.PushGraceMinutes
    if now >= pending.deadline and pending.pushed and graceEnd and now < graceEnd then
        pending.nextTry = graceEnd
        return false
    end
    if now >= pending.deadline or (pending.presentSince and now > pending.presentSince + Sims2Calendar.GiveUpMinutes) then
        local text = Sims2Calendar.T("notify.couldNotStart", { host = tostring(event.hostName),
            event = Sims2Calendar.EventName(event), time = Sims2Calendar.HourText(event.hour, event.minute) })
        Sims2Calendar.DropEvent(today, event, function(extra)
            Sims2Calendar.FinishPending(today, text .. extra)
            Sims2Calendar.SafeSync()
        end)
        return false
    end
    pending.nextTry = now + Sims2Calendar.RetryEvery()
    if pending.pushed then
        pending.pushed = false
        pending.hostFailures = (pending.hostFailures or 0) + 1
    end
    local hostObject, hostName, standIn = Sims2Calendar.PendingHost(pending, today)
    if not hostObject then
        pending.standIn = nil
        pending.presentSince = nil
        Sims2Calendar.NotifyWaiting(pending, "away")
        return false
    end
    if standIn then
        if not pending.standIn or pending.standIn.nid ~= standIn.nid then
            pending.presentSince = nil
            Sims2Calendar.Notify(Sims2Calendar.T("notify.standIn", { host = tostring(event.hostName),
                event = Sims2Calendar.EventName(event), standIn = standIn.name }))
        end
        pending.standIn = standIn
    else
        pending.standIn = nil
        if (pending.hostFailures or 0) > 0 then
            Sims2Calendar.NotifyWaiting(pending, "busy")
        end
    end
    Sims2Calendar.Disarm(controller)
    Sims2Calendar.LoadParty(controller, event, hostObject)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Request, Sims2Calendar.Code.Start)
    pending.waitingResult = true
    Sims2Calendar.Log("asking " .. tostring(hostName) .. " (object " .. hostObject .. ") to start the " ..
        Sims2Calendar.EventName(event))
    return false
end

function Sims2Calendar.ReadResult(controller, now)
    local result = GetObjectAttribute(controller, Sims2Calendar.Attr.Request)
    if result ~= Sims2Calendar.Code.Started and result ~= Sims2Calendar.Code.NotStarted then
        return false
    end
    SetObjectAttribute(controller, Sims2Calendar.Attr.Request, 0)
    Sims2Calendar.Log("controller result " .. result)
    if not Sims2Calendar.pending then
        if not Sims2Calendar.armedEvent then
            return true
        end
        Sims2Calendar.BeginPending(Sims2Calendar.armedEvent, now)
        Sims2Calendar.armedEvent = nil
    end
    local pending = Sims2Calendar.pending
    pending.waitingResult = false
    pending.nextTry = now + Sims2Calendar.RetryEvery()
    if result == Sims2Calendar.Code.Started then
        pending.pushed = true
        pending.pushedAt = now
        pending.presentSince = pending.presentSince or now
    else
        pending.presentSince = nil
        pending.hostFailures = (pending.hostFailures or 0) + 1
        if pending.hostFailures == 1 then
            pending.nextTry = now
        end
    end
    return true
end

--- Keeps the handshake between the controller and the stored events in sync. Missed or Skipped events notifies the user.
--- Event that are due now are started, upcoming events are armed on the controller with the necessary params
--- Reads pending results from the controller & skips everything if the controller is busy.
--- This is only for events/parties Vacations are handled in TickVacations
function Sims2Calendar.Sync()
    if Sims2Calendar.guestPick or Sims2Calendar.vacationBook then -- necessary check fix for vacationBook because if the controller was busy the result from either of them would be lost.
        return
    end
    if Sims2Calendar.LotProblem() then
        Sims2Calendar.scheduleController = nil
        Sims2Calendar.pending = nil
        return
    end
    local lot = Sims2Calendar.Global("Current House")
    if Sims2Calendar.loadedLot ~= lot then
        Sims2Calendar.ForgetLot()
        Sims2Calendar.loadedLot = lot
    end
    local today = Sims2Calendar.GetToday()
    local now = Sims2Calendar.Minutes(today)
    if Sims2Calendar.CheckLeftHosts(today) then
        return
    end
    Sims2Calendar.CancelMovedEvents(today)
    local controller = Sims2Calendar.FindController()
    if controller then
        Sims2Calendar.ReadResult(controller, now)
    end
    local pending = Sims2Calendar.pending
    local events = Sims2Calendar.LoadEvents(today)
    Sims2Calendar.knownEvents = { family = today.family, events = events }
    table.sort(events, function(first, second)
        return Sims2Calendar.IsEarlier(first, second)
    end)
    local found, party = pcall(Sims2Calendar.OngoingParty, true)
    local partyRunning = (found and party ~= nil) or Sims2Calendar.NewYearRunning()
    local nextEvent = nil
    local apartment = nil
    for index = 1, table.getn(events) do
        local event = events[index]
        local start = Sims2Calendar.EventStart(event)
        local supported = Sims2Calendar.PartyKind(event.type) ~= nil
        local wrongLot = false
        if (Sims2Calendar.TypeInfo(event.type) or {}).apartmentOnly then
            if apartment == nil then
                apartment = Sims2Calendar.IsApartment(lot)
            end
            wrongLot = not apartment
        end
        if pending and Sims2Calendar.SameEvent(pending.event, event) then
            pending.event = event
        elseif wrongLot and now >= start then
            Sims2Calendar.RemoveEvent(today, event)
            Sims2Calendar.Notify(Sims2Calendar.T("notify.skippedApartment", { event = Sims2Calendar.EventName(event),
                host = tostring(event.hostName) }))
        elseif wrongLot then
        elseif now >= Sims2Calendar.EventDeadline(event, events) or (not supported and now >= start) then
            local text = Sims2Calendar.T("notify.unsupported", { event = Sims2Calendar.EventName(event),
                host = tostring(event.hostName) })
            if supported then
                text = Sims2Calendar.T("notify.missed", { event = Sims2Calendar.EventName(event), host = tostring(event.hostName),
                    time = Sims2Calendar.HourText(event.hour, event.minute) })
            end
            local started = Sims2Calendar.DropEvent(today, event, function(extra)
                Sims2Calendar.Notify(text .. extra)
            end)
            if started and event.honeymoon then
                return
            end
        elseif supported and now >= start and not pending and not partyRunning then
            Sims2Calendar.BeginPending(event, now, events)
            pending = Sims2Calendar.pending
        elseif supported and now < start and (not nextEvent or Sims2Calendar.IsEarlier(event, nextEvent)) then
            nextEvent = event
        end
    end
    if pending and not Sims2Calendar.pending then
        pending = nil
    end
    if (pending or nextEvent) and not controller then
        controller = Sims2Calendar.Controller()
    end
    Sims2Calendar.scheduleController = controller
    if not controller then
        return
    end
    if pending then
        Sims2Calendar.Disarm(controller)
        return
    end
    if nextEvent and not partyRunning then
        Sims2Calendar.Arm(controller, nextEvent)
    else
        Sims2Calendar.Disarm(controller)
    end
end

function Sims2Calendar.RemoveIdleController()
    if Sims2Calendar.guestPick or Sims2Calendar.vacationBook or Sims2Calendar.pending or
        Sims2Calendar.armedEvent then
        return
    end
    if Sims2Calendar.LotProblem() then
        return
    end
    local family = Sims2Calendar.Global("Current Family")
    if type(family) ~= "number" or family <= 0 then
        return
    end
    local controller = Sims2Calendar.FindController()
    if not controller then
        return
    end
    local today = Sims2Calendar.GetToday()
    local events = Sims2Calendar.LoadEvents(today)
    if table.getn(events) > 0 then
        Sims2Calendar.Log("kept controller " .. controller .. ": " .. table.getn(events) .. " events planned")
        return
    end
    Sims2Calendar.RemoveController(controller)
end

function Sims2Calendar.HourlySync()
    if Sims2Calendar.guestPick or Sims2Calendar.vacationBook or
        (Sims2Calendar.pending and Sims2Calendar.pending.waitingResult) then
        return
    end
    if not Sims2Calendar.SameLot() then  -- possible crash fix, calendar tried to read the hour before it was available. I wasn't able to replicate it though. 
        return
    end
    local hour = Sims2Calendar.Global("Hour") 
    if hour == Sims2Calendar.syncHour then
        return
    end
    if Sims2Calendar.syncHour == nil then
        Sims2Calendar.syncHour = hour
        return
    end
    Sims2Calendar.syncHour = hour
    if (Sims2Calendar.armedEvent or Sims2Calendar.pending) and Sims2Calendar.IsController(Sims2Calendar.scheduleController) then
        return
    end
    Sims2Calendar.SafeSync()
end

function Sims2Calendar.SafeSync()
    local ok, problem = pcall(Sims2Calendar.Sync)
    if not ok then
        Sims2Calendar.Log("sync failed: " .. tostring(problem))
    end
end

Sims2Calendar.ReminderMinutes = 60

function Sims2Calendar.RemindEvent(event, now, start)
    if now < start - Sims2Calendar.ReminderMinutes or now >= start then
        return
    end
    local key = tostring(event.family) ..
    ":" ..
    tostring(event.dayNumber) ..
    ":" .. tostring(event.hour) .. ":" .. tostring(event.minute) .. ":" .. tostring(event.type)
    if Sims2Calendar.remindedEvent == key then
        return
    end
    Sims2Calendar.remindedEvent = key
    Sims2Calendar.Notify(Sims2Calendar.T("notify.reminder", { event = Sims2Calendar.EventName(event) }))
end

function Sims2Calendar.ForgetLot()
    Sims2Calendar.loadedLot = nil
    Sims2Calendar.scheduleController = nil
    Sims2Calendar.controllerId = nil
    Sims2Calendar.controllerCreated = false
    Sims2Calendar.pending = nil
    Sims2Calendar.armedEvent = nil
    Sims2Calendar.scheduledKey = nil
    Sims2Calendar.syncHour = nil
    Sims2Calendar.scannedParty = nil
    Sims2Calendar.liveCalendar = nil
    Sims2Calendar.honeymoonWaiting = nil
end

function Sims2Calendar.InLot()
    if Sims2Calendar.leftLot then
        return false
    end
    local mode = Sims2UI.GetMode()
    return mode == Sims2UI.Mode.Live or mode == Sims2UI.Mode.Buy or mode == Sims2UI.Mode.Build
end

function Sims2Calendar.SameLot()
    local lot = Sims2Calendar.loadedLot
    if not lot then
        return false
    end
    if not Sims2Calendar.InLot() then
        return false
    end
    if Sims2Calendar.Global("Current House") ~= lot then
        Sims2Calendar.ForgetLot()
        return false
    end
    return true
end

function Sims2Calendar.CheckStarted()
    Sims2Calendar.scheduleFrames = (Sims2Calendar.scheduleFrames or 0) + 1
    if Sims2Calendar.scheduleFrames < Sims2Calendar.ResultCheckFrames then
        return
    end
    Sims2Calendar.scheduleFrames = 0
    local controller = Sims2Calendar.scheduleController
    if not controller or Sims2Calendar.guestPick or Sims2Calendar.vacationBook then
        return
    end
    if not Sims2Calendar.pending and not Sims2Calendar.armedEvent then
        return
    end
    if not Sims2Calendar.SameLot() then
        return
    end
    local ok, result = pcall(GetObjectAttribute, controller, Sims2Calendar.Attr.Request)
    if not ok then
        Sims2Calendar.scheduleController = nil
        return
    end
    if result == Sims2Calendar.Code.Started or result == Sims2Calendar.Code.NotStarted then
        Sims2Calendar.SafeSync()
        return
    end
    local pending = Sims2Calendar.pending
    local armed = Sims2Calendar.armedEvent
    if not pending and armed then
        local today = Sims2Calendar.GetToday()
        local now = Sims2Calendar.Minutes(today)
        local start = Sims2Calendar.EventStart(armed)
        if now >= start - Sims2Calendar.HostRefreshMinutes then
            SetObjectAttribute(controller, Sims2Calendar.Attr.Host, Sims2Calendar.HostObject(armed) or 0)
        end
        if now >= start and Sims2Calendar.CallMinute(armed) > 0 then
            Sims2Calendar.SafeSync()
            return
        end
        Sims2Calendar.RemindEvent(armed, now, start)
        return
    end
    if not pending or pending.waitingResult then
        return
    end
    local today = Sims2Calendar.GetToday()
    local now = Sims2Calendar.Minutes(today)
    if pending.pushed and GetObjectAttribute(controller, Sims2Calendar.Attr.Stage) ~= Sims2Calendar.StageStarting and
        (Sims2Calendar.OngoingParty() ~= nil or Sims2Calendar.NewYearRunning()) then
        Sims2Calendar.Log("the " .. Sims2Calendar.EventName(pending.event) .. " started")
        local event = pending.event
        Sims2Calendar.FinishPending(today, nil)
        if event.honeymoon then
            Sims2Calendar.GiveHoneymoon(controller, event, function()
                Sims2Calendar.Log("the honeymoon was given to " .. tostring(event.hostName))
                Sims2Calendar.honeymoonWaiting = true
                Sims2Calendar.SafeSync()
            end)
        else
            Sims2Calendar.SafeSync()
        end
        return
    end
    if now < pending.nextTry then
        return
    end
    if Sims2Calendar.TryPending(controller, today, now) then
        Sims2Calendar.SafeSync()
    end
end

Sims2Calendar.LiveUpdateFrames = 60

function Sims2Calendar.PartyTimeUp()
    if Sims2Calendar.Global("Paused") ~= 0 then
        return false
    end
    local found, party = pcall(Sims2Calendar.OngoingParty)
    return found and party ~= nil and party.started and type(party.minutesLeft) == "number" and party.minutesLeft <= 0
end

function Sims2Calendar.WatchPartyTiming()
    if not Sims2Calendar.SameLot() then
        return
    end
    local now = Sims2Calendar.GameMinute()
    local timing = Sims2Calendar.partyTiming
    if not now or (timing and timing.checked == now) then
        return
    end
    local found, party = pcall(Sims2Calendar.OngoingParty)
    party = found and party or nil
    if not party then
        if timing then
            Sims2Calendar.Log("party timing: party object gone, " .. (now - timing.appeared) .. " min after it appeared" ..
                (timing.counting and (", " .. (now - timing.counting) .. " min after the countdown started") or ""))
            Sims2Calendar.partyTiming = nil
        end
        return
    end
    if not timing then
        timing = { appeared = now }
        Sims2Calendar.partyTiming = timing
        Sims2Calendar.Log("party timing: party object appeared, minutes left " .. tostring(party.minutesLeft))
    end
    timing.checked = now
    if party.started and not timing.counting then
        timing.counting = now
        Sims2Calendar.Log("party timing: countdown started " .. (now - timing.appeared) ..
            " min after the party object appeared, minutes left " .. tostring(party.minutesLeft))
    end
end

function Sims2Calendar.TickCalendar()
    local live = Sims2Calendar.liveCalendar
    if not live then
        return
    end
    Sims2Calendar.liveFrames = (Sims2Calendar.liveFrames or 0) + 1
    if Sims2Calendar.liveFrames < Sims2Calendar.LiveUpdateFrames then
        return
    end
    Sims2Calendar.liveFrames = 0
    if not Sims2Calendar.InLot() then
        return
    end
    if Sims2Calendar.loadedLot and not Sims2Calendar.SameLot() then
        return
    end
    if Sims2Calendar.PartyTimeUp() then
        Sims2Calendar.liveCalendar = nil
        Sims2Calendar.Log("the party's time is up, closing the calendar so the game can end it")
        Sims2UI.Close(live.window)
        return
    end
    live.update(live.window)
end

Sims2Calendar.PartyControllerName = "Controller - Party"
Sims2Calendar.PartyControllerGuid = tonumber("2C91C16A", 16)

Sims2Calendar.PartyRanks = {
    { 175,  "roofRaiser" },
    { 70,   "goodTime" },
    { 30,   "notBad" },
    { -25,  "snoozer" },
    { -100, "realDud" },
}

function Sims2Calendar.PartyRank(score)
    for index = 1, table.getn(Sims2Calendar.PartyRanks) do
        if score >= Sims2Calendar.PartyRanks[index][1] then
            return Sims2Calendar.T("party.rank." .. Sims2Calendar.PartyRanks[index][2])
        end
    end
    return Sims2Calendar.T("party.rank.disaster")
end

function Sims2Calendar.IsPartyController(id)
    return type(id) == "number" and id > 0 and
        Sims2Calendar.Try(function() return GetObjectName(id) end) == Sims2Calendar.PartyControllerName
end

function Sims2Calendar.FindPartyController(quick)
    local controller = Sims2Calendar.FindController()
    local id = controller and Sims2Calendar.Try(function()
        return GetObjectAttribute(controller, Sims2Calendar.Attr.PartyObject)
    end)
    if Sims2Calendar.IsPartyController(id) then
        return id
    end
    if quick then
        return Sims2Calendar.IsPartyController(Sims2Calendar.scannedParty) and Sims2Calendar.scannedParty or nil
    end
    Sims2Calendar.scannedParty = nil
    for _, found in pairs(Sims2Calendar.ObjectIds(Sims2Calendar.PartyControllerGuid)) do
        if Sims2Calendar.IsPartyController(found) then
            Sims2Calendar.scannedParty = found
            return found
        end
    end
    return nil
end

Sims2Calendar.NewYearControllerGuid = tonumber("6C7C5AC1", 16)

function Sims2Calendar.NewYearRunning()
    return table.getn(Sims2Calendar.ObjectIds(Sims2Calendar.NewYearControllerGuid)) > 0
end

function Sims2Calendar.PartyType(id, kind)
    local cache = Sims2Calendar.partyTypeCache
    if cache and cache.id == id and cache.kind == kind then
        return cache.type
    end
    local info = Sims2Calendar.TypeByGameParty[kind]
    if kind == Sims2Calendar.Types.house.gamePartyType and Sims2Calendar.NewYearRunning() then
        info = Sims2Calendar.Types.newYear
    end
    local eventType = info and info.number
    Sims2Calendar.partyTypeCache = { id = id, kind = kind, type = eventType }
    return eventType
end

function Sims2Calendar.PartyHostName(id, host)
    local cache = Sims2Calendar.partyHostCache
    if cache and cache.id == id and cache.host == host then
        return cache.name
    end
    local sim = type(host) == "number" and host > 0 and Sims2Calendar.ReadSim(host)
    Sims2Calendar.partyHostCache = { id = id, host = host, name = sim and sim.name }
    return sim and sim.name
end

function Sims2Calendar.OngoingParty(quick)
    local id = Sims2Calendar.FindPartyController(quick)
    if not id then
        return nil
    end
    local minutes = GetObjectAttribute(id, 0)
    local score = GetObjectAttribute(id, 8)
    local kind = GetObjectAttribute(id, 2)
    local host = GetObjectAttribute(id, 9)
    local elapsed = GetObjectAttribute(id, 26)
    return {
        started = type(elapsed) == "number" and elapsed > 0,
        minutesLeft = minutes,
        score = score,
        rank = Sims2Calendar.PartyRank(score),
        type = Sims2Calendar.PartyType(id, kind),
        host = host,
        hostName = Sims2Calendar.PartyHostName(id, host),
    }
end

Sims2Calendar.PartyEndingMinutes = 60

function Sims2Calendar.PartyPhase(party)
    if not party.started then
        return Sims2Calendar.T("party.phase.starting")
    end
    if type(party.minutesLeft) == "number" and party.minutesLeft <= Sims2Calendar.PartyEndingMinutes then
        return Sims2Calendar.T("party.phase.ending")
    end
    return Sims2Calendar.T("party.phase.ongoing")
end

function Sims2Calendar.PartyStatusText(party)
    if not party.started then
        return Sims2Calendar.T("party.waiting")
    end
    return Sims2Calendar.T("party.status", { rank = party.rank, left = Sims2Calendar.TimeLeftText(party.minutesLeft) })
end

function Sims2Calendar.TimeLeftText(minutes)
    if type(minutes) ~= "number" or minutes < 0 then
        return ""
    end
    return Sims2Calendar.T("party.timeLeft", { time = string.format("%d:%02d", math.floor(minutes / 60), math.mod(minutes, 60)) })
end
