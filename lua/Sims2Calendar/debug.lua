Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.TracePath = GetUserDirectory() .. "/Logs/Calendar/trace.txt"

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
    return string.format(
        "%02d:%02d weekday=%s daysRunning=%s date=%s-%s-%s season=%s daysLeft=%s additional=%s storedDay=%s ageDaysLeft=%s",
        raw.hour, raw.minute, tostring(raw.weekday), tostring(raw.daysRunning), tostring(raw.year), tostring(raw.month),
        tostring(raw.dayOfMonth), tostring(raw.season), tostring(raw.daysLeft), tostring(raw.daysAdditional),
        tostring(raw.storedDay), raw.ages)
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
        tostring(raw.season) ..
        "|" .. tostring(raw.daysLeft) .. "|" .. tostring(raw.daysAdditional) .. "|" .. tostring(raw.storedDay) ..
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

Sims2Calendar.PersonDumpPath = GetUserDirectory() .. "/Logs/Calendar/persondata.txt"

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
        lines[table.getn(lines) + 1] = sim.name ..
            " (neighbor " .. tostring(sim.nid) .. ", object " .. tostring(objectId) .. ")"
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

function Sims2Calendar.DescribeHousehold(today)
    local sims = Sims2Calendar.HouseholdSims(today)
    if Sims2Calendar.DumpPersonData then
        local dumped, problem = pcall(Sims2Calendar.DumpPersonData, sims)
        if not dumped then
            Sims2Calendar.Notify("could not write persondata.txt: " .. tostring(problem))
        end
    end
    local context = Sims2Calendar.NewHostContext(today, Sims2Calendar.DayAt(today, 0), sims)
    local lot = Sims2Calendar.Global("Current House")
    local parts = { "aging hour " .. tostring(Sims2Calendar.GetAgingHour()), "lot " ..
    tostring(lot) .. ", zoning " .. tostring(context.zoning) .. ", apartment " ..
    tostring(Sims2Calendar.IsApartment(lot)) .. ", neighborhood type " .. tostring(context.neighborhoodType) }
    for index = 1, table.getn(sims) do
        local sim = sims[index]
        local types = Sims2Calendar.HostTypes(sim, context)
        local names = {}
        for typeIndex = 1, table.getn(types) do
            names[typeIndex] = Sims2Calendar.TypeName(types[typeIndex])
        end
        parts[table.getn(parts) + 1] = sim.name .. " (age " .. tostring(sim.age) .. ", young adult " ..
            tostring(sim.youngAdult) .. ", days to birthday " .. tostring(sim.ageDaysLeft) .. " (stored " ..
            tostring(Sims2Calendar.Try(function() return GetNeighborPersonData(sim.nid, PersonData["Age Days Left"]) end)) ..
            ")): " ..
            (table.getn(names) > 0 and table.concat(names, ", ") or "none")
        pcall(Sims2Calendar.ReadRoutine, sim)
        local job = sim.job
        parts[table.getn(parts) + 1] = sim.name .. " job: level " ..
            tostring(Sims2Calendar.PersonField(sim.nid, "Job Promotion Level")) .. ", guid " ..
            tostring(Sims2Calendar.PersonField(sim.nid, "Job Object GUID1")) .. "/" ..
            tostring(Sims2Calendar.PersonField(sim.nid, "Job Object GUID2")) .. ", read " ..
            (job and (string.format("%08X", job.guid) .. " start " .. job.start .. " hours " .. job.hours .. " days " .. job.days) or "nothing")
    end
    if table.getn(sims) == 0 then
        return "no household Sims found for family " .. tostring(today.family)
    end
    return table.concat(parts, "; ")
end

RegisterCheat("calendartoday", "calendartoday: Shows today's date as Sims2Calendar reads it.", function()
    Sims2Calendar.Run(function()
        Sims2Calendar.Notify(Sims2Calendar.Describe(Sims2Calendar.GetToday()))
        if Sims2Calendar.RawDate then
            Sims2Calendar.Notify(Sims2Calendar.RawText(Sims2Calendar.RawDate()))
        end
    end)
end)

RegisterCheat("calendarhousehold", "calendarhousehold: Shows the household Sims and which events each can throw.",
    function()
        Sims2Calendar.Run(function()
            Sims2Calendar.Notify(Sims2Calendar.DescribeHousehold(Sims2Calendar.GetToday()))
        end)
    end)

RegisterCheat("calendarping", "calendarping: Writes request 1 to the controller to test that it answers.", function()
    local ok, problem = pcall(function()
        local controller = Sims2Calendar.FindController()
        if not controller then
            Sims2Calendar.Notify("calendarping: no controller found.")
            return
        end
        SetObjectAttribute(controller, Sims2Calendar.Attr.Request, Sims2Calendar.Code.PickGuests)
        Sims2Calendar.Notify("calendarping: wrote request 1 to controller " .. controller .. ".")
    end)
    if not ok then
        Sims2Calendar.Notify("calendarping failed: " .. tostring(problem))
    end
end)

RegisterCheat("calendarvacations", "calendarvacations: Lists the stored vacations.", function()
    Sims2Calendar.Run(function()
        Sims2Calendar.ShowVacations()
    end)
end)

function Sims2Calendar.ShowVacations()
    local vacations = Sims2Calendar.LoadVacations(Sims2Calendar.GetToday())
    local lines = {}
    for index = 1, table.getn(vacations) do
        local v = vacations[index]
        lines[index] = "day " .. v.dayNumber .. ": " .. v.bookerName .. ", hood " .. v.hood .. ", lot " .. v.lot ..
            ", §" .. Sims2Calendar.VacationPrice(v) .. ", " .. v.length .. " days, nanny " .. v.nanny ..
            ", family " .. v.family .. ", reminded " .. v.reminded ..
            ", travellers " .. table.concat(Sims2Calendar.SimNames(v.travellers), ", ") ..
            ", handedOff " .. v.handedOff
    end
    Sims2Calendar.Notify(table.getn(lines) > 0 and table.concat(lines, "\n") or "no vacations stored")
end

RegisterCheat("calendarbookvacation", "calendarbookvacation: Cheat test for the booking of vacations", function()
    Sims2Calendar.TestBookVacation()
end)

function Sims2Calendar.TestBookVacation()
    local ok, problem = pcall(function()
        local controller = Sims2Calendar.Controller()
        if not controller then
            Sims2Calendar.Notify("calendarbookvacation: no controller found.")
            return
        end
        local all = Sims2Calendar.Try(function()
            return GlobalObjManager:getObjectIds(ObjectManager.kQuery_All)
        end)

        local count = 0
        local countAllObjectsInLot = 0
        local withGuid = 0
        if type(all) == "table" then
            for _, id in pairs(all) do
                local guid = Sims2Calendar.Try(function() return GlobalObjManager:getObjectGUIDFromObjectId(id) end)
                if guid == tonumber("1318620C", 16) then count = count + 1 end
                countAllObjectsInLot = countAllObjectsInLot + 1
                if id == controller then
                    Sims2Calendar.Notify("controller is in the list, its guid is " .. tostring(guid))
                end

                if guid then withGuid = withGuid + 1 end
            end
        end
        Sims2Calendar.Notify("Number of Objects: " ..
            count .. "\n All ObjectIds In lot: " .. countAllObjectsInLot .. "\n With Guid: " .. withGuid)

        local sims = Sims2Calendar.HouseholdSims(Sims2Calendar.GetToday())
        local simTestnId = nil
        local booker = nil
        for index = 1, table.getn(sims) do
            if Sims2Calendar.IsAtLeast(sims[index], Sims2Calendar.Ages.teen) then
                simTestnId = sims[index].nid
                booker = sims[index]
                break
            end
        end
        if simTestnId then
            Sims2Calendar.Notify("Booking as " .. tostring(booker.name) .. " (" .. booker.nid .. ")")
            local family = Sims2Calendar.PersonField(simTestnId, "family number") or
                Sims2Calendar.Global("Current Family")
            Sims2Calendar.Notify("Test sim found: " .. tostring(simTestnId) .. ", family " .. tostring(family) ..
                "\nSetting Attributes")
            local ok, problem = Sims2Calendar.BookVacation(simTestnId, function(booking)
                if not booking then
                    Sims2Calendar.Notify("Vacation not booked")
                    return
                end
                Sims2Calendar.Notify("Booked: hood " .. booking.hood .. ", lot " .. booking.lot .. ", §" ..
                    (booking.priceDiv * 10000 + booking.priceMod) ..
                    ", " .. booking.length .. " days, nanny " .. booking.nanny ..
                    ", travellers " .. table.concat(Sims2Calendar.SimNames(booking.travellers), ", "))
                local today = Sims2Calendar.GetToday()
                booking.dayNumber = today.dayNumber + 1
                Sims2Calendar.AddVacation(today, booking)
                Sims2Calendar.Notify("Saved for tomorrow (day " .. booking.dayNumber .. ")")
            end)
            if not ok then
                Sims2Calendar.Notify(problem)
            end
        end
    end)
    if not ok then
        Sims2Calendar.Notify("calendarbookvacation failed: " .. tostring(problem))
    end
end

function Sims2Calendar.TestCalendarController()
    local ok, problem = pcall(function()
        local controller = Sims2Calendar.FindController()
        local raw = Sims2Calendar.Try(function()
            return GlobalObjManager:getObjectIds(ObjectManager.kQuery_ByGUID,
                Sims2Calendar.ControllerGuid)
        end)
        local rawText = ""
        if type(raw) == "table" then
            for key, value in pairs(raw) do
                rawText = rawText .. tostring(key) .. "=" .. tostring(value) .. " "
            end
        end
        local text = "lookup {" .. rawText .. "} controller " .. tostring(controller)
        if controller then
            text = text .. " named " .. tostring(Sims2Calendar.Try(function() return GetObjectName(controller) end)) ..
                ", stage " .. tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.Stage))
            text = text .. ", request " .. tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.Request)) ..
                ", title " .. tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.Title)) ..
                ", arrays " .. tostring(Sims2Calendar.Try(function() return GetNumObjectArrays(controller) end)) ..
                ", guests " .. table.concat(Sims2Calendar.NumberList(Sims2Calendar.Try(function()
                    return GetObjectArrayCopy(controller, Sims2Calendar.GuestArray)
                end)), ",")
            text = text .. ", Vacation Attr: \n" ..
                ", HoodId: " .. tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.VacationNeighborHoodId)) ..
                ", LotId: " .. tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.VacationLotId)) ..
                ", PaidAmount MOD: " ..
                tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.VacationPaidAmountMOD)) ..
                ", PaidAmount DIV: " ..
                tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.VacationPaidAmountDIV)) ..
                ", Length DIV: " .. tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.VacationLength)) ..
                ", Nanny: " .. tostring(GetObjectAttribute(controller, Sims2Calendar.Attr.VacationNanny)) ..
                ", Travellers: " .. table.concat(Sims2Calendar.SimNames(Sims2Calendar.Try(function()
                    return GetObjectArrayCopy(controller, Sims2Calendar.TravellerArray)
                end)), ",")

            Sims2Calendar.ClearVacation(controller)
            SetObjectAttribute(controller, Sims2Calendar.Attr.Request, 0)
        end
        text = text .. ", waiting " .. tostring(Sims2Calendar.guestPick ~= nil or Sims2Calendar.partyStart ~= nil) ..
            ", watcher " .. tostring(Sims2Calendar.controllerCallback)
        Sims2Calendar.guestPick = nil
        Sims2Calendar.partyStart = nil
        Sims2Calendar.vacationBook = nil
        local today = Sims2Calendar.GetToday()
        local vacations = Sims2Calendar.LoadVacations(today)
        for index = 1, table.getn(vacations) do
            Sims2Calendar.RemoveVacation(today, vacations[index].dayNumber)
        end
        text = text .. ", removed " .. table.getn(vacations) .. " stored vacations"
        Sims2Calendar.Notify(text .. ". Cleared.")
    end)
    if not ok then
        Sims2Calendar.Notify("calendarcontroller failed: " .. tostring(problem))
    end
end

RegisterCheat("calendarcontroller",
    "calendarcontroller: Shows the calendar controller's state and clears a stuck guest list.", function()
        Sims2Calendar.TestCalendarController()
    end)


RegisterCheat("calendarstart", "calendarstart: Starts today's planned event now (test).", function()
    local ok, problem = pcall(function()
        local today = Sims2Calendar.GetToday()
        local event = Sims2Calendar.EventOnDay(Sims2Calendar.LoadEvents(today), today.family, today.dayNumber)
        if not event then
            Sims2Calendar.Notify("no event is planned for today.")
            return
        end
        local started, why = Sims2Calendar.StartParty(event, function(success)
            if success then
                Sims2Calendar.Notify(event.hostName .. " is starting the " .. Sims2Calendar.EventName(event) .. ".")
            else
                Sims2Calendar.Notify("the game refused to start the " .. Sims2Calendar.EventName(event) .. ".")
            end
        end)
        if not started then
            Sims2Calendar.Notify("could not start the event: " .. tostring(why))
        end
    end)
    if not ok then
        Sims2Calendar.Notify("calendarstart failed: " .. tostring(problem))
    end
end)
