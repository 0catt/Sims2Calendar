Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.SeasonNames = { [0] = "Spring", [1] = "Summer", [2] = "Fall", [3] = "Winter" }
Sims2Calendar.WeekdayNames = { [0] = "Monday", [1] = "Tuesday", [2] = "Wednesday", [3] = "Thursday", [4] = "Friday", [5] = "Saturday", [6] = "Sunday" }
Sims2Calendar.SeasonCount = 4
Sims2Calendar.WeekLength = 7
Sims2Calendar.DefaultSeasonLength = 7
Sims2Calendar.ClimateGuid = tonumber("322E8B61", 16)
Sims2Calendar.SeasonLengthsConstant = tonumber("1016", 16)

function Sims2Calendar.ReadSeasonLength(guid, season)
    local ok, value = pcall(GetConstantWithGuid, guid, Sims2Calendar.SeasonLengthsConstant, season)
    if ok and type(value) == "number" and value > 0 and value < 1000 then
        return value
    end
    return nil
end

function Sims2Calendar.SeasonLengths() -- checks season lengths or returns default 7 days 
    local candidates = { Sims2Calendar.ClimateGuid }
    if CreateObjectGUID then
        local ok, guid = pcall(CreateObjectGUID, tonumber("322E", 16), tonumber("8B61", 16))
        if ok then
            candidates[table.getn(candidates) + 1] = guid
        end
        ok, guid = pcall(CreateObjectGUID, tonumber("8B61", 16), tonumber("322E", 16))
        if ok then
            candidates[table.getn(candidates) + 1] = guid
        end
    end
    for index = 1, table.getn(candidates) do
        local lengths = {}
        local complete = true
        for season = 0, Sims2Calendar.SeasonCount - 1 do
            lengths[season] = Sims2Calendar.ReadSeasonLength(candidates[index], season)
            if not lengths[season] then
                complete = false
            end
        end
        if complete then
            return lengths, "game"
        end  
    end
    local lengths = {}
    for season = 0, Sims2Calendar.SeasonCount - 1 do
        lengths[season] = Sims2Calendar.DefaultSeasonLength
    end
    return lengths, "default"
end

function Sims2Calendar.DayNumber(year, month, day)
    if month <= 2 then
        year = year - 1
    end
    local era = math.floor(year / 400)
    local yearOfEra = year - era * 400
    local shiftedMonth = math.mod(month + 9, 12)
    local dayOfYear = math.floor((153 * shiftedMonth + 2) / 5) + day - 1
    local dayOfEra = yearOfEra * 365 + math.floor(yearOfEra / 4) - math.floor(yearOfEra / 100) + dayOfYear
    return era * 146097 + dayOfEra
end

function Sims2Calendar.FindObjects(guid)
    local manager = GlobalObjManager
    if not manager or not ObjectManager then
        return nil
    end
    local attempts = {
        function() return manager:getObjectIds(ObjectManager.kQuery_ByGUID, guid) end,
        function() return manager:getObjectIds(guid, ObjectManager.kQuery_ByGUID) end,
        function() return ObjectManager.getObjectIds(manager, ObjectManager.kQuery_ByGUID, guid) end,
    }
    for index = 1, table.getn(attempts) do
        local ok, ids = pcall(attempts[index])
        if ok and type(ids) == "table" then
            for _, id in pairs(ids) do
                if type(id) == "number" then
                    return id
                end
            end
        end
    end
    return nil
end

function Sims2Calendar.ClimateStoredDay()
    local controller = Sims2Calendar.FindObjects(Sims2Calendar.ClimateGuid)
    if not controller then
        return nil
    end
    local ok, value = pcall(GetObjectAttribute, controller, 0)
    if ok and type(value) == "number" then
        return value
    end
    return nil
end

function Sims2Calendar.SeasonOrder(neighborhood)
    local manager = Sims2Calendar.Try(function() return NeighborhoodManager.new() end)
    local order = {}
    for quadrant = 0, Sims2Calendar.SeasonCount - 1 do
        local season = manager and Sims2Calendar.Try(function()
            return manager:getSeasonOfQuadrant(neighborhood, quadrant)
        end)
        if type(season) ~= "number" or not Sims2Calendar.SeasonNames[season] then
            return nil
        end
        order[quadrant] = season
    end
    return order
end

function Sims2Calendar.NextSeason(today, season, quadrant, step)
    if today.order and quadrant then
        quadrant = Sims2Calendar.Wrap(quadrant + step, Sims2Calendar.SeasonCount)
        return today.order[quadrant], quadrant
    end
    return Sims2Calendar.Wrap(season + step, Sims2Calendar.SeasonCount), nil
end

function Sims2Calendar.GetToday()
    local lot = Sims2Calendar.Global("Current House")
    local today = {
        lot = lot,
        hour = Sims2Calendar.Global("Hour"),
        minute = Sims2Calendar.Global("Minute"),
        weekday = Sims2Calendar.Wrap(Sims2Calendar.Global("Day Of Week"), Sims2Calendar.WeekLength),
        family = Sims2Calendar.Global("Current Family"),
        neighborhood = Sims2Calendar.Global("Current Neighborhood ID"),
    }
    today.dayNumber = Sims2Calendar.DayNumber(Sims2Calendar.Global("Year"), Sims2Calendar.Global("Month"), Sims2Calendar.Global("Day of Month"))
    local weather = WeatherInfo.new(lot)
    today.season = Sims2Calendar.CallMethod(weather, "getSeason")
    today.order = Sims2Calendar.SeasonOrder(today.neighborhood)
    today.quadrant = Sims2Calendar.Try(function() return weather:getSeasonQuadrant() end)
    if type(today.quadrant) ~= "number" or today.quadrant < 0 or today.quadrant >= Sims2Calendar.SeasonCount then
        today.quadrant = nil
    end
    today.daysLeft = Sims2Calendar.CallMethod(weather, "getSeasonDaysStandard")
    today.daysAdditional = Sims2Calendar.CallMethod(weather, "getSeasonDaysAdditional")
    today.lengths, today.lengthsSource = Sims2Calendar.SeasonLengths()
    today.held = today.daysAdditional < 0

    today.storedDay = Sims2Calendar.ClimateStoredDay()
    today.pending = false
    if today.storedDay and today.storedDay ~= 0 and today.storedDay ~= Sims2Calendar.Global("Day of Month") and not today.held then
        today.pending = true
        today.daysLeft = today.daysLeft - 1
        if today.daysLeft <= 0 then
            today.season, today.quadrant = Sims2Calendar.NextSeason(today, today.season, today.quadrant, 1)
            today.daysLeft = today.lengths[today.season] or Sims2Calendar.DefaultSeasonLength
        end
    end

    local length = today.lengths[today.season] or Sims2Calendar.DefaultSeasonLength
    local dayIndex = length - today.daysLeft
    if dayIndex < 0 then
        dayIndex = 0
    end
    if dayIndex > length - 1 then
        dayIndex = length - 1
    end
    if today.daysLeft > length then
        local stretchedIndex, stretchedLength
        if Sims2Calendar.StretchedSeason then
            stretchedIndex, stretchedLength = Sims2Calendar.StretchedSeason(today)
        end
        dayIndex = stretchedIndex or 0
        length = stretchedLength or today.daysLeft
    end
    today.length = length
    today.dayIndex = dayIndex
    return today
end

function Sims2Calendar.Clock(today)
    return string.format("%02d:%02d", today.hour, today.minute)
end

function Sims2Calendar.Describe(today)
    return Sims2Calendar.WeekdayNames[today.weekday] .. ", " .. Sims2Calendar.SeasonNames[today.season] ..
        " day " .. (today.dayIndex + 1) .. " of " .. today.length .. ", " .. Sims2Calendar.Clock(today) ..
        " (season lengths " .. today.lengths[0] .. "/" .. today.lengths[1] .. "/" .. today.lengths[2] .. "/" ..
        today.lengths[3] .. " from " .. today.lengthsSource .. ")"
end

function Sims2Calendar.DayAt(today, offset)
    local day = { offset = offset, dayNumber = today.dayNumber + offset }
    day.weekday = Sims2Calendar.Wrap(today.weekday + offset, Sims2Calendar.WeekLength)
    if today.held then
        day.season = today.season
        day.position = today.dayIndex
        day.length = today.length
        return day
    end
    local season = today.season
    local quadrant = today.quadrant
    local position = today.dayIndex + offset
    local length = today.length or today.lengths[season]
    while position >= length do
        position = position - length
        season, quadrant = Sims2Calendar.NextSeason(today, season, quadrant, 1)
        length = today.lengths[season]
    end
    while position < 0 do
        season, quadrant = Sims2Calendar.NextSeason(today, season, quadrant, -1)
        length = today.lengths[season]
        position = position + length
    end
    day.season = season
    day.position = position
    day.length = length
    return day
end

function Sims2Calendar.DayTitle(day)
    if day.offset == 0 then
        return "Today"
    end
    if day.offset == 1 then
        return "Tomorrow"
    end
    return Sims2Calendar.WeekdayNames[day.weekday]
end

function Sims2Calendar.DayName(day)
    local text = Sims2Calendar.WeekdayNames[day.weekday] .. ", " .. Sims2Calendar.SeasonNames[day.season] .. " day " .. (day.position + 1)
    if day.offset == 0 then
        return "Today, " .. text
    end
    if day.offset == 1 then
        return "Tomorrow, " .. text
    end
    return text
end

function Sims2Calendar.HourText(hour, minute)
    minute = minute or 0
    if Sims2Calendar.Clock24 == nil or Sims2Calendar.Clock24() then
        return string.format("%02d:%02d", hour, minute)
    end
    local suffix = "AM"
    if hour >= 12 then
        suffix = "PM"
    end
    local shown = math.mod(hour, 12)
    if shown == 0 then
        shown = 12
    end
    return shown .. string.format(":%02d ", minute) .. suffix
end
