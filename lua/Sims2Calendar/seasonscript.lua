Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.SeasonTableId = 51743
Sims2Calendar.SeasonTableName = "Sims2Calendar Season"
Sims2Calendar.SeasonKeys = { lot = 1, start = 2, season = 3 }
Sims2Calendar.AlignedLength = 7

function Sims2Calendar.SeasonTable(nid, create)
    local data = NeighborDataTable.new(nid)
    if not data:hasTable(Sims2Calendar.SeasonTableId) then
        if not create then
            return nil
        end
        data:newTable(Sims2Calendar.SeasonTableId, Sims2Calendar.SeasonTableName)
    end
    return data
end

function Sims2Calendar.ReadSeasonValue(today, key)
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local data = Sims2Calendar.Try(function() return Sims2Calendar.SeasonTable(members[index], false) end)
        local value = data and Sims2Calendar.Try(function() return data:getTableValue(Sims2Calendar.SeasonTableId, key) end)
        if tonumber(value) then
            return tonumber(value)
        end
    end
    return nil
end

function Sims2Calendar.WriteSeasonValue(today, key, value)
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local data = Sims2Calendar.Try(function() return Sims2Calendar.SeasonTable(members[index], true) end)
        if data then
            Sims2Calendar.Try(function() data:setTableValue(Sims2Calendar.SeasonTableId, key, tostring(value)) end)
        end
    end
end

function Sims2Calendar.StretchedSeason(today)
    local start = Sims2Calendar.ReadSeasonValue(today, Sims2Calendar.SeasonKeys.start)
    local season = Sims2Calendar.ReadSeasonValue(today, Sims2Calendar.SeasonKeys.season)
    if not start or season ~= today.season then
        return nil
    end
    local dayIndex = today.dayNumber - start
    if dayIndex < 0 then
        return nil
    end
    return dayIndex, dayIndex + today.daysLeft
end

function Sims2Calendar.SeasonCheckDue(today)
    if Sims2Calendar.Global("Days Running") == 0 then
        return true
    end
    return Sims2Calendar.ReadSeasonValue(today, Sims2Calendar.SeasonKeys.lot) ~= today.lot
end

function Sims2Calendar.SeasonPlan(today)
    if today.held then
        return nil, "the season is set to last forever, so there is nothing to line up."
    end
    if today.lengthsSource ~= "game" then
        return nil, "the season lengths could not be read from the game."
    end
    local lengths = today.lengths
    for season = 0, Sims2Calendar.SeasonCount - 1 do
        if lengths[season] ~= Sims2Calendar.AlignedLength then
            return nil, "the seasons are " .. lengths[0] .. "/" .. lengths[1] .. "/" .. lengths[2] .. "/" ..
                lengths[3] .. " days long. Only 7 day seasons can line up with the week."
        end
    end
    if today.pending then
        return nil, nil, true
    end
    local weekday = today.weekday
    if math.mod(today.daysLeft + weekday, Sims2Calendar.AlignedLength) == 0 then
        return nil, "the seasons already line up with the week."
    end
    local cut = Sims2Calendar.AlignedLength - weekday
    local stretch = cut + Sims2Calendar.AlignedLength
    if math.abs(today.daysLeft - cut) <= math.abs(stretch - today.daysLeft) then
        return cut
    end
    return stretch
end

function Sims2Calendar.AlignSeasons(today)
    local target, reason, wait = Sims2Calendar.SeasonPlan(today)
    if wait then
        Sims2Calendar.Notify("the game hasn't counted today's season day yet. Try again later this morning.")
        return false
    end
    if not target then
        Sims2Calendar.Notify("Seasons not changed: " .. reason)
        return true
    end
    local start = today.dayNumber - today.dayIndex
    local weather = WeatherInfo.new(today.lot)
    local ok, problem = pcall(weather.setSeasonDaysStandard, weather, target)
    local after = Sims2Calendar.CallMethod(WeatherInfo.new(today.lot), "getSeasonDaysStandard")
    if not ok or after ~= target then
        Sims2Calendar.Notify("the season days could not be changed (" .. tostring(problem or after) .. ").")
        return true
    end
    if target > Sims2Calendar.AlignedLength then
        Sims2Calendar.WriteSeasonValue(today, Sims2Calendar.SeasonKeys.start, start)
        Sims2Calendar.WriteSeasonValue(today, Sims2Calendar.SeasonKeys.season, today.season)
    end
    local change = target - today.daysLeft
    local verb = "Added"
    if change < 0 then
        verb = "Removed"
    end
    local amount = math.abs(change)
    local unit = " Days"
    if amount == 1 then
        unit = " Day"
    end
    Sims2Calendar.Notify("Season Adjuster Script ran, " .. verb .. " " .. amount .. unit .. ".")
    return true
end

function Sims2Calendar.QueueSeasonCheck()
    Sims2Calendar.seasonCheck = { minute = Sims2Calendar.Global("Minute") }
end

function Sims2Calendar.TickSeasonCheck()
    local check = Sims2Calendar.seasonCheck
    if not check then
        return
    end
    if check.hour == nil then
        if Sims2Calendar.Global("Minute") == check.minute then
            return
        end
    elseif Sims2Calendar.Global("Hour") == check.hour then
        return
    end
    check.hour = Sims2Calendar.Global("Hour")
    local today = Sims2Calendar.GetToday()
    if not Sims2Calendar.SeasonCheckDue(today) then
        Sims2Calendar.seasonCheck = nil
        return
    end
    local target, reason, wait = Sims2Calendar.SeasonPlan(today)
    if wait then
        return
    end
    if target then
        Sims2Calendar.Notify("The seasons don't line up with the calendar's weeks. To adjust them, go to the " ..
            "Sims2Calendar settings and click Run Adjust Seasons Script.")
    else
        Sims2Calendar.Log("season check: " .. reason)
    end
    Sims2Calendar.WriteSeasonValue(today, Sims2Calendar.SeasonKeys.lot, today.lot)
    Sims2Calendar.seasonCheck = nil
end

function Sims2Calendar.AlignSeasonsNow()
    local ok, problem = pcall(Sims2Calendar.LotProblem)
    if not ok or problem then
        Sims2Calendar.Notify("Seasons can only be lined up on a lot.")
        return
    end
    local today = Sims2Calendar.GetToday()
    if Sims2Calendar.AlignSeasons(today) then
        Sims2Calendar.WriteSeasonValue(today, Sims2Calendar.SeasonKeys.lot, today.lot)
    end
end

RegisterCheat("calendarseasons", "calendarseasons: Lines the seasons up with the week (7 day seasons only).", function()
    Sims2Calendar.Run(Sims2Calendar.AlignSeasonsNow)
end)
