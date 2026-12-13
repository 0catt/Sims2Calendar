Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.PartyKinds = {
    House = 0,
    Birthday = 1,
    Wedding = 2,
    Anniversary = 3,
    Sports = 4,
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
    house = { number = 1, name = "House Party", partyKind = kinds.House, gamePartyType = 0, guestTitle = titles.House },
    wedding = { number = 2, name = "Wedding", cardName = "Wedding Party", icon = 2, hours = { 7, 21 }, partyKind = kinds.Wedding, gamePartyType = 2,
        guestTitle = titles.Wedding, plannedHostOnly = true },
    anniversary = { number = 3, name = "Golden Anniversary", shortName = "Anniversary", cardName = "Anniversary Party", icon = 3,
        partyKind = kinds.Anniversary, gamePartyType = 3, guestTitle = titles.Anniversary, plannedHostOnly = true },
    birthday = { number = 4, name = "Birthday", cardName = "Birthday Party", icon = 4, partyKind = kinds.Birthday, gamePartyType = 1,
        guestTitle = titles.Birthday },
    graduation = { number = 5, name = "Graduation", cardName = "Graduation Party", guestTitle = titles.Graduation },
    toga = { number = 6, name = "Toga Party", guestTitle = titles.Toga },
    sports = { number = 7, name = "Sports Party", partyKind = kinds.Sports, gamePartyType = 4, guestTitle = titles.Sports },
    newYear = { number = 8, name = "New Year's Bash", shortName = "New Year's", fixedHour = 20, callHour = 18,
        latestCallHour = 21, partyKind = kinds.NewYear, guestTitle = titles.NewYear },
    building = { number = 9, name = "Building Party", shortName = "Building", partyKind = kinds.Building,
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
    return info and info.name or "event"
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
    if trip then
        text = text .. "|" .. table.concat({ trip.hood, trip.lot, trip.priceDiv, trip.priceMod, trip.length }, ",")
    end
    return text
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

function Sims2Calendar.DropEvent(today, event, done)
    if not event.honeymoon then
        Sims2Calendar.RemoveEvent(today, event.dayNumber)
        done("")
        return true
    end
    return Sims2Calendar.RefundVacation(today, event.honeymoon, function()
        Sims2Calendar.RemoveEvent(today, event.dayNumber)
        done(" The honeymoon was refunded.")
    end)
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
        return first.hour * 60 + (first.minute or 0) < second.hour * 60 + (second.minute or 0)
    end)
    return found
end

function Sims2Calendar.EventName(event)
    return Sims2Calendar.TypeName(event.type)
end

function Sims2Calendar.CardName(eventType)
    local info = Sims2Calendar.TypeInfo(eventType)
    return info and (info.cardName or info.name) or "Party"
end

function Sims2Calendar.EventLabel(event)
    local info = Sims2Calendar.TypeInfo(event.type) or {}
    local name = info.shortName or Sims2Calendar.EventName(event)
    return name .. "\n" .. Sims2Calendar.HourText(event.hour, event.minute)
end
