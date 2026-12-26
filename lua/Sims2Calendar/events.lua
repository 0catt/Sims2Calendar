Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.PartyKinds = {
    House = 0,
    Birthday = 1,
    Wedding = 2,
    Anniversary = 3,
    Sports = 4,
    Graduation = 5,
    Toga = 6,
    Building = 8,
    NewYear = 100,
}

Sims2Calendar.GuestTitles = {
    House = 3,
    Birthday = 4,
    Wedding = 5,
    Anniversary = 6,
    Graduation = 11,
    Toga = 12,
    Sports = 13,
    NewYear = 15,
}

local kinds = Sims2Calendar.PartyKinds
local titles = Sims2Calendar.GuestTitles

Sims2Calendar.Types = {
    house = { number = 1, partyKind = kinds.House, gamePartyType = 0, guestTitle = titles.House },
    wedding = { number = 2, icon = 2, hours = { 7, 21 }, partyKind = kinds.Wedding, gamePartyType = 2,
        guestTitle = titles.Wedding, plannedHostOnly = true },
    anniversary = { number = 3, icon = 3,
        partyKind = kinds.Anniversary, gamePartyType = 3, guestTitle = titles.Anniversary, plannedHostOnly = true },
    birthday = { number = 4, icon = 4, partyKind = kinds.Birthday, gamePartyType = 1,
        guestTitle = titles.Birthday },
    graduation = { number = 5, partyKind = kinds.Graduation, gamePartyType = 5, guestTitle = titles.Graduation },
    toga = { number = 6, partyKind = kinds.Toga, gamePartyType = 6, guestTitle = titles.Toga },
    sports = { number = 7, partyKind = kinds.Sports, gamePartyType = 4, guestTitle = titles.Sports },
    newYear = { number = 8, fixedHour = 20, callHour = 18,
        latestCallHour = 21, slotHour = 19, slotMinute = 30, partyKind = kinds.NewYear, guestTitle = titles.NewYear },
    building = { number = 9, partyKind = kinds.Building,
        gamePartyType = 8, noGuests = true, apartmentOnly = true },
}

Sims2Calendar.DefaultPartyHours = { 8, 23 }
Sims2Calendar.TypeList = {}
Sims2Calendar.TypeByGameParty = {}

for key, info in pairs(Sims2Calendar.Types) do
    info.key = key
    Sims2Calendar.TypeList[info.number] = info
    if info.gamePartyType then
        Sims2Calendar.TypeByGameParty[info.gamePartyType] = info
    end
end

function Sims2Calendar.TypeInfo(number)
    return Sims2Calendar.TypeList[number]
end

function Sims2Calendar.TypeKey(number)
    local info = Sims2Calendar.TypeList[number]
    return info and info.key
end

function Sims2Calendar.TypeName(number)
    local info = Sims2Calendar.TypeList[number]
    if info then
        return Sims2Calendar.T("event." .. info.key)
    end
    return Sims2Calendar.T("event.fallback")
end

function Sims2Calendar.TypeCount()
    return table.getn(Sims2Calendar.TypeList)
end

function Sims2Calendar.PartyKind(eventType)
    local info = Sims2Calendar.TypeInfo(eventType)
    return info and info.partyKind
end

function Sims2Calendar.HoursFor(eventType)
    local info = Sims2Calendar.TypeInfo(eventType)
    return info and info.hours or Sims2Calendar.DefaultPartyHours
end

function Sims2Calendar.FixedHourFor(eventType)
    local info = Sims2Calendar.TypeInfo(eventType)
    return info and info.fixedHour
end

function Sims2Calendar.EarliestHourFor(eventType)
    return Sims2Calendar.HoursFor(eventType)[1]
end

function Sims2Calendar.LatestHourFor(eventType)
    local latest = Sims2Calendar.HoursFor(eventType)[2]
    local agingHour = Sims2Calendar.GetAgingHour()
    if Sims2Calendar.TypeKey(eventType) == "birthday" and agingHour > 0 then
        latest = math.min(latest, agingHour - 1)
    end
    return latest
end

Sims2Calendar.EventTableId = 51742
Sims2Calendar.EventTableName = "Sims2Calendar Events"

function Sims2Calendar.EventTable(nid, create)
    local data = NeighborDataTable.new(nid)
    if not data:hasTable(Sims2Calendar.EventTableId) then
        if not create then
            return nil
        end
        data:newTable(Sims2Calendar.EventTableId, Sims2Calendar.EventTableName)
    end
    return data
end

function Sims2Calendar.EncodeEvent(event)
    local text = event.hour .. "|" .. event.type .. "|" .. table.concat(event.celebrants or { event.celebrant }, ",") ..
        "|" .. table.concat(event.guests or {}, ",") .. "|" .. (event.minute or 0)
    local trip = event.honeymoon
    local tripText = ""
    if trip then
        tripText = table.concat({ trip.hood, trip.lot, trip.priceDiv, trip.priceMod, trip.length }, ",")
    end
    return text .. "|" .. tripText .. "|" .. tostring(event.plannedFamily or event.family)
end

function Sims2Calendar.DecodeEvent(family, host, dayNumber, value)
    if type(value) ~= "string" or type(dayNumber) ~= "number" then
        return nil
    end
    local fields = Sims2Calendar.Split(value, "|")
    local hour = tonumber(fields[1] or "")
    local eventType = tonumber(fields[2] or "")
    if not hour or not eventType then
        return nil
    end
    local trip = Sims2Calendar.NumberField(fields[6])
    local honeymoon = nil
    if table.getn(trip) == 5 then
        honeymoon = { booker = host, hood = trip[1], lot = trip[2], priceDiv = trip[3], priceMod = trip[4], length = trip[5] }
    end
    local celebrants = Sims2Calendar.NumberField(fields[3])
    local celebrant = celebrants[1]
    return {
        family = family,
        plannedFamily = tonumber(fields[7] or "") or family,
        dayNumber = dayNumber,
        hour = hour,
        minute = tonumber(fields[5] or "") or 0,
        type = eventType,
        host = host,
        hostName = Sims2Calendar.SimName(host),
        celebrant = celebrant,
        celebrantName = Sims2Calendar.SimName(celebrant),
        celebrants = celebrants,
        guests = Sims2Calendar.NumberField(fields[4]),
        honeymoon = honeymoon
    }
end

Sims2Calendar.EventSeparator = ";"

function Sims2Calendar.EventMinute(event)
    return event.hour * 60 + (event.minute or 0)
end

function Sims2Calendar.SameEvent(first, second)
    return first.host == second.host and first.dayNumber == second.dayNumber and
        Sims2Calendar.EventMinute(first) == Sims2Calendar.EventMinute(second)
end

function Sims2Calendar.HostDayEvents(data, family, host, dayNumber, key)
    local events = {}
    local value = data:getTableValue(Sims2Calendar.EventTableId, key or dayNumber)
    if type(value) ~= "string" then
        return events
    end
    local parts = Sims2Calendar.Split(value, Sims2Calendar.EventSeparator)
    for index = 1, table.getn(parts) do
        local event = Sims2Calendar.DecodeEvent(family, host, dayNumber, parts[index])
        if event then
            table.insert(events, event)
        end
    end
    return events
end

function Sims2Calendar.SaveHostDay(data, dayNumber, events)
    if table.getn(events) == 0 then
        if data:hasTableValue(Sims2Calendar.EventTableId, dayNumber) then
            data:removeTableValue(Sims2Calendar.EventTableId, dayNumber)
        end
        return
    end
    table.sort(events, function(first, second)
        return Sims2Calendar.EventMinute(first) < Sims2Calendar.EventMinute(second)
    end)
    local parts = {}
    for index = 1, table.getn(events) do
        parts[index] = Sims2Calendar.EncodeEvent(events[index])
    end
    data:setTableValue(Sims2Calendar.EventTableId, dayNumber, table.concat(parts, Sims2Calendar.EventSeparator))
end

function Sims2Calendar.LoadEvents(today)
    local events = {}
    local all = Sims2Calendar.LoadAllEvents(today)
    for index = 1, table.getn(all) do
        if all[index].plannedFamily == today.family then
            table.insert(events, all[index])
        end
    end
    return events
end

function Sims2Calendar.MovedEvents(today)
    local events = {}
    local all = Sims2Calendar.LoadAllEvents(today)
    for index = 1, table.getn(all) do
        if all[index].plannedFamily ~= today.family then
            table.insert(events, all[index])
        end
    end
    return events
end

function Sims2Calendar.LoadAllEvents(today)
    local events = {}
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local nid = members[index]
        local data = Sims2Calendar.Try(function() return Sims2Calendar.EventTable(nid, false) end)
        local keys = data and Sims2Calendar.Try(function() return data:getTableKeys(Sims2Calendar.EventTableId) end)
        if type(keys) == "table" then
            for _, key in pairs(keys) do
                local dayEvents = Sims2Calendar.HostDayEvents(data, today.family, nid, tonumber(key), key)
                for item = 1, table.getn(dayEvents) do
                    table.insert(events, dayEvents[item])
                end
            end
        end
    end
    return events
end

function Sims2Calendar.RemoveEvent(today, event)
    local data = Sims2Calendar.EventTable(event.host, false)
    if not data or not data:hasTableValue(Sims2Calendar.EventTableId, event.dayNumber) then
        return
    end
    local kept = {}
    local dayEvents = Sims2Calendar.HostDayEvents(data, today.family, event.host, event.dayNumber)
    for index = 1, table.getn(dayEvents) do
        if not Sims2Calendar.SameEvent(dayEvents[index], event) then
            table.insert(kept, dayEvents[index])
        end
    end
    Sims2Calendar.SaveHostDay(data, event.dayNumber, kept)
end

function Sims2Calendar.CancelMovedEvents(today)
    local moved = Sims2Calendar.MovedEvents(today)
    for index = 1, table.getn(moved) do
        local event = moved[index]
        Sims2Calendar.RemoveEvent(today, event)
        Sims2Calendar.Log("cancelled " .. Sims2Calendar.EventName(event) .. " by " .. tostring(event.hostName) ..
            ", it was planned in household " .. tostring(event.plannedFamily))
        Sims2Calendar.Notify(Sims2Calendar.T("notify.hostMoved", { event = Sims2Calendar.EventName(event),
            host = tostring(event.hostName), time = Sims2Calendar.HourText(event.hour, event.minute) }))
    end
end

function Sims2Calendar.DropEvent(today, event, done)
    if not event.honeymoon then
        Sims2Calendar.RemoveEvent(today, event)
        done("")
        return true
    end
    return Sims2Calendar.RefundVacation(today, event.honeymoon, function()
        Sims2Calendar.RemoveEvent(today, event)
        done(" " .. Sims2Calendar.T("notify.honeymoonRefunded"))
    end)
end

function Sims2Calendar.AddEvent(today, event)
    local data = Sims2Calendar.EventTable(event.host, true)
    local kept = {}
    if data:hasTableValue(Sims2Calendar.EventTableId, event.dayNumber) then
        local dayEvents = Sims2Calendar.HostDayEvents(data, today.family, event.host, event.dayNumber)
        for index = 1, table.getn(dayEvents) do
            if not Sims2Calendar.SameEvent(dayEvents[index], event) then
                table.insert(kept, dayEvents[index])
            end
        end
    end
    table.insert(kept, event)
    Sims2Calendar.SaveHostDay(data, event.dayNumber, kept)
end

function Sims2Calendar.EventOnDay(events, family, dayNumber)
    return Sims2Calendar.EventsOnDay(events, family, dayNumber)[1]
end

Sims2Calendar.EventArrivalMinutes = 60
Sims2Calendar.EventPartyMinutes = 300
Sims2Calendar.EventGapMinutes = 15

function Sims2Calendar.EventBlockMinutes()
    return Sims2Calendar.EventArrivalMinutes + Sims2Calendar.EventPartyMinutes + Sims2Calendar.EventGapMinutes
end

function Sims2Calendar.RoundUpHalfHour(minutes)
    return math.ceil(minutes / 30) * 30
end

function Sims2Calendar.LastOfDay(eventType)
    local info = Sims2Calendar.TypeInfo(eventType)
    return info ~= nil and info.callHour ~= nil
end

function Sims2Calendar.EventCallMinute(eventType, hour, minute)
    local info = Sims2Calendar.TypeInfo(eventType)
    if info and info.callHour then
        return info.callHour * 60
    end
    return hour * 60 + (minute or 0)
end

function Sims2Calendar.EventSlotMinute(eventType, hour, minute)
    local info = Sims2Calendar.TypeInfo(eventType)
    if info and info.slotHour then
        return info.slotHour * 60 + (info.slotMinute or 0)
    end
    return Sims2Calendar.EventCallMinute(eventType, hour, minute)
end

function Sims2Calendar.EventSlot(eventType, hour, minute)
    local from = Sims2Calendar.EventSlotMinute(eventType, hour, minute)
    local to = Sims2Calendar.RoundUpHalfHour(from + Sims2Calendar.EventBlockMinutes())
    if Sims2Calendar.LastOfDay(eventType) then
        to = 2 * 1440
    end
    return { from = from, to = to }
end

function Sims2Calendar.DaySlots(today, day, events, party)
    local slots = {}
    local dayEvents = Sims2Calendar.EventsOnDay(events, today.family, day.dayNumber)
    for index = 1, table.getn(dayEvents) do
        local event = dayEvents[index]
        table.insert(slots, Sims2Calendar.EventSlot(event.type, event.hour, event.minute))
    end
    if day.offset == 0 then
        local now = today.hour * 60 + (today.minute or 0)
        if party then
            local left = Sims2Calendar.EventPartyMinutes
            if type(party.minutesLeft) == "number" and party.started then
                left = party.minutesLeft
            elseif not party.started then
                left = left + Sims2Calendar.EventArrivalMinutes
            end
            table.insert(slots, { from = 0,
                to = Sims2Calendar.RoundUpHalfHour(now + left + Sims2Calendar.EventGapMinutes) })
        else
            local found, running = pcall(Sims2Calendar.NewYearRunning)
            if found and running then
                table.insert(slots, { from = 0, to = 2 * 1440 })
            end
        end
    end
    return slots
end

function Sims2Calendar.TimeFits(slots, eventType, hour, minute)
    local mine = Sims2Calendar.EventSlot(eventType, hour, minute)
    for index = 1, table.getn(slots) do
        local slot = slots[index]
        if not (mine.to <= slot.from or slot.to <= mine.from) then
            return false
        end
    end
    return true
end

function Sims2Calendar.FreeTimes(slots, eventType, firstHour)
    local times = {}
    local fixed = eventType and Sims2Calendar.FixedHourFor(eventType)
    if fixed then
        if fixed >= firstHour and Sims2Calendar.TimeFits(slots, eventType, fixed, 0) then
            table.insert(times, fixed * 60)
        end
        return times
    end
    local first = Sims2Calendar.EarliestEventHour
    local last = Sims2Calendar.LatestEventHour
    if eventType then
        first = Sims2Calendar.EarliestHourFor(eventType)
        last = Sims2Calendar.LatestHourFor(eventType)
    end
    for hour = math.max(first, firstHour), last do
        for minute = 0, 50, 10 do
            if Sims2Calendar.TimeFits(slots, eventType, hour, minute) then
                table.insert(times, hour * 60 + minute)
            end
        end
    end
    return times
end

function Sims2Calendar.EventsOnDay(events, family, dayNumber)
    local found = {}
    for index = 1, table.getn(events) do
        local event = events[index]
        if event.family == family and event.dayNumber == dayNumber then
            found[table.getn(found) + 1] = event
        end
    end
    table.sort(found, function(first, second)
        return first.hour * 60 + (first.minute or 0) < second.hour * 60 + (second.minute or 0)
    end)
    return found
end

function Sims2Calendar.EventName(event)
    return Sims2Calendar.TypeName(event.type)
end

function Sims2Calendar.CardName(eventType)
    local info = Sims2Calendar.TypeInfo(eventType)
    if info then
        return Sims2Calendar.T("eventCard." .. info.key)
    end
    return Sims2Calendar.T("eventCard.fallback")
end
