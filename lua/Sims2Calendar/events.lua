Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.EventTypes = {
    "House Party",
    "Wedding",
    "Golden Anniversary",
    "Birthday",
    "Graduation",
    "Toga Party",
    "Sports Party",
    "New Year's Bash",
}

Sims2Calendar.EventIcons = { [2] = 2, [3] = 3, [4] = 4 }

Sims2Calendar.FixedEventHours = {
    [8] = 20,
}

Sims2Calendar.EventTableId = 51742
Sims2Calendar.EventTableName = "Sims2Calendar Events"

function Sims2Calendar.Split(text, separator)
    local parts = {}
    for part in string.gfind(text .. separator, "(.-)" .. separator) do
        parts[table.getn(parts) + 1] = part
    end
    return parts
end

function Sims2Calendar.NumberField(text)
    local numbers = {}
    for part in string.gfind(text or "", "([^,]+)") do
        local number = tonumber(part)
        if number then
            numbers[table.getn(numbers) + 1] = number
        end
    end
    return numbers
end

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

function Sims2Calendar.SimName(nid)
    if not nid then
        return nil
    end
    local objectId = Sims2Calendar.Try(function() return Neighbor.new(nid):GetObjectID() end)
    local fullName = objectId and Sims2Calendar.Try(function() return GetObjectName(objectId) end)
    return Sims2Calendar.ShortName(fullName) or ("Sim " .. nid)
end

function Sims2Calendar.EncodeEvent(event)
    return event.hour .. "|" .. event.type .. "|" .. tostring(event.celebrant or "") .. "|" ..
        table.concat(event.guests or {}, ",")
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
    local celebrant = tonumber(fields[3] or "")
    return {
        family = family,
        dayNumber = dayNumber,
        hour = hour,
        type = eventType,
        host = host,
        hostName = Sims2Calendar.SimName(host),
        celebrant = celebrant,
        celebrantName = Sims2Calendar.SimName(celebrant),
        guests = Sims2Calendar.NumberField(fields[4]),
    }
end

function Sims2Calendar.LoadEvents(today)
    local events = {}
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local nid = members[index]
        local data = Sims2Calendar.Try(function() return Sims2Calendar.EventTable(nid, false) end)
        local keys = data and Sims2Calendar.Try(function() return data:getTableKeys(Sims2Calendar.EventTableId) end)
        if type(keys) == "table" then
            for _, dayNumber in pairs(keys) do
                local value = data:getTableValue(Sims2Calendar.EventTableId, dayNumber)
                local event = Sims2Calendar.DecodeEvent(today.family, nid, tonumber(dayNumber), value)
                if event then
                    events[table.getn(events) + 1] = event
                end
            end
        end
    end
    return events
end

function Sims2Calendar.RemoveEvent(today, dayNumber)
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local data = Sims2Calendar.EventTable(members[index], false)
        if data and data:hasTableValue(Sims2Calendar.EventTableId, dayNumber) then
            data:removeTableValue(Sims2Calendar.EventTableId, dayNumber)
        end
    end
end

function Sims2Calendar.AddEvent(today, event)
    Sims2Calendar.RemoveEvent(today, event.dayNumber)
    local data = Sims2Calendar.EventTable(event.host, true)
    data:setTableValue(Sims2Calendar.EventTableId, event.dayNumber, Sims2Calendar.EncodeEvent(event))
end

function Sims2Calendar.EventOnDay(events, family, dayNumber)
    return Sims2Calendar.EventsOnDay(events, family, dayNumber)[1]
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
        return first.hour < second.hour
    end)
    return found
end

function Sims2Calendar.EventName(event)
    return Sims2Calendar.EventTypes[event.type] or "Event"
end

function Sims2Calendar.EventLabel(event)
    return Sims2Calendar.HourText(event.hour) .. " " .. Sims2Calendar.EventName(event)
end
