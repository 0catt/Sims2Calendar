Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.TracePath = GetUserDirectory() .. "/Lua/Sims2Calendar/trace.txt"

function Sims2Calendar.RawDate()
    local raw = {
        hour = Sims2Calendar.Global("Hour"),
        minute = Sims2Calendar.Global("Minute"),
        weekday = Sims2Calendar.Global("Day Of Week"),
        daysRunning = Sims2Calendar.Global("Days Running"),
        dayOfMonth = Sims2Calendar.Global("Day of Month"),
        month = Sims2Calendar.Global("Month"),
        year = Sims2Calendar.Global("Year"),
        lot = Sims2Calendar.Global("Current House"),
    }
    raw.season = -1
    raw.daysLeft = -1
    raw.daysAdditional = -1
    if raw.lot and raw.lot ~= 0 then
        local weather = WeatherInfo.new(raw.lot)
        raw.season = Sims2Calendar.CallMethod(weather, "getSeason")
        raw.daysLeft = Sims2Calendar.CallMethod(weather, "getSeasonDaysStandard")
        raw.daysAdditional = Sims2Calendar.CallMethod(weather, "getSeasonDaysAdditional")
    end
    raw.storedDay = Sims2Calendar.ClimateStoredDay and Sims2Calendar.ClimateStoredDay()
    raw.ages = ""
    local family = Sims2Calendar.Global("Current Family")
    if family and family > 0 and Sims2Calendar.FamilyMembers then
        local members = Sims2Calendar.FamilyMembers(family)
        for index = 1, table.getn(members) do
            raw.ages = raw.ages .. " " .. members[index] .. ":" ..
                tostring(Sims2Calendar.PersonField(members[index], "Age Days Left"))
        end
    end
    return raw
end

function Sims2Calendar.RawText(raw)
    return string.format("%02d:%02d weekday=%s daysRunning=%s date=%s-%s-%s season=%s daysLeft=%s additional=%s storedDay=%s ageDaysLeft=%s",
        raw.hour, raw.minute, tostring(raw.weekday), tostring(raw.daysRunning), tostring(raw.year), tostring(raw.month),
        tostring(raw.dayOfMonth), tostring(raw.season), tostring(raw.daysLeft), tostring(raw.daysAdditional), tostring(raw.storedDay), raw.ages)
end

function Sims2Calendar.TraceLine(text)
    local old = ReadFile(Sims2Calendar.TracePath) or ""
    WriteFile(Sims2Calendar.TracePath, old .. text .. "\n")
end

function Sims2Calendar.TraceFrame()
    local state = Sims2Calendar.trace
    if not state then
        return
    end
    local minute = Sims2Calendar.Global("Minute")
    if minute == state.minute then
        return
    end
    state.minute = minute
    local raw = Sims2Calendar.RawDate()
    local key = tostring(raw.weekday) .. "|" .. tostring(raw.daysRunning) .. "|" .. tostring(raw.dayOfMonth) .. "|" ..
        tostring(raw.season) .. "|" .. tostring(raw.daysLeft) .. "|" .. tostring(raw.daysAdditional) .. "|" .. tostring(raw.storedDay) ..
        "|" .. raw.ages
    if key ~= state.key then
        state.key = key
        Sims2Calendar.TraceLine(Sims2Calendar.RawText(raw))
    end
end

RegisterCheat("calendartrace", "calendartrace: Logs when the date and season values change.", function()
    if Sims2Calendar.trace then
        Sims2Calendar.trace = nil
        Sims2Calendar.Notify("trace stopped.")
        return
    end
    local onFrameUpdate = 2
    if Delegates and Delegates.OnFrameUpdate then
        onFrameUpdate = Delegates.OnFrameUpdate
    end
    Sims2Calendar.trace = {}
    if not Sims2Calendar.traceCallback then
        Sims2Calendar.traceCallback = AddGameCallback(onFrameUpdate, function()
            local ok, problem = pcall(Sims2Calendar.TraceFrame)
            if not ok then
                Sims2Calendar.trace = nil
                Sims2Calendar.Notify("trace stopped: " .. tostring(problem))
            end
        end, 0)
    end
    Sims2Calendar.TraceLine("--- trace started")
    Sims2Calendar.Notify("trace started. Values are written to Lua\\Sims2Calendar\\trace.txt whenever they change.")
end)

Sims2Calendar.PersonDumpPath = GetUserDirectory() .. "/Lua/Sims2Calendar/persondata.txt"

function Sims2Calendar.DescribeValues(...)
    local parts = {}
    for index = 1, table.getn(arg) do
        local value = arg[index]
        local text = type(value) .. " " .. tostring(value)
        if type(value) == "table" then
            local fields = {}
            for key, field in pairs(value) do
                fields[table.getn(fields) + 1] = tostring(key) .. "=" .. tostring(field)
            end
            text = "table {" .. table.concat(fields, ", ") .. "}"
        end
        parts[index] = text
    end
    if table.getn(parts) == 0 then
        return "nothing"
    end
    return table.concat(parts, " | ")
end

function Sims2Calendar.TryAll(call)
    local results = { pcall(call) }
    if not results[1] then
        return "error " .. tostring(results[2])
    end
    table.remove(results, 1)
    return Sims2Calendar.DescribeValues(unpack(results))
end

function Sims2Calendar.DumpPersonData(sims)
    local names = {}
    for name, index in pairs(PersonData) do
        if type(index) == "number" then
            names[table.getn(names) + 1] = name
        end
    end
    table.sort(names, function(a, b) return PersonData[a] < PersonData[b] end)
    local lines = { "--- " .. Sims2Calendar.RawText(Sims2Calendar.RawDate()) }
    for simIndex = 1, table.getn(sims) do
        local sim = sims[simIndex]
        local neighbor = Neighbor.new(sim.nid)
        local objectId = sim.objectId or Sims2Calendar.Try(function() return neighbor:GetObjectID() end)
        lines[table.getn(lines) + 1] = ""
        lines[table.getn(lines) + 1] = sim.name .. " (neighbor " .. tostring(sim.nid) .. ", object " .. tostring(objectId) .. ")"
        lines[table.getn(lines) + 1] = "  GetLivePersonData() no argument: " ..
            Sims2Calendar.TryAll(function() return neighbor:GetLivePersonData() end)
        for nameIndex = 1, table.getn(names) do
            local name = names[nameIndex]
            local index = PersonData[name]
            lines[table.getn(lines) + 1] = "  " .. index .. " " .. name ..
                ": stored " .. Sims2Calendar.TryAll(function() return GetNeighborPersonData(sim.nid, index) end) ..
                "; object " .. Sims2Calendar.TryAll(function() return GetPersonData(objectId, index) end) ..
                "; GetLivePersonData " .. Sims2Calendar.TryAll(function() return neighbor:GetLivePersonData(index) end)
        end
    end
    WriteFile(Sims2Calendar.PersonDumpPath, table.concat(lines, "\n") .. "\n")
end
