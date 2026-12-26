Sims2Calendar = Sims2Calendar or {}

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

function Sims2Calendar.ReportSection(lines, title, build)
    table.insert(lines, "[" .. title .. "]")
    local ok, problem = pcall(build, function(text)
        table.insert(lines, "  " .. text)
    end)
    if not ok then
        table.insert(lines, "  could not read: " .. tostring(problem))
    end
end

function Sims2Calendar.ReportVersions(add)
    add("calendar " .. tostring(Sims2Calendar.Version))
    add("framework " .. tostring(Sims2UI and Sims2UI.Version and Sims2UI.Version()))
    add("file that did not load: " .. tostring(Sims2Calendar.MissingFile() or "none"))
    add("is simulation ready " .. tostring(Sims2Calendar.SimulatorReady() or 0))
end

function Sims2Calendar.ReportDate(add)
    add(Sims2Calendar.RawText(Sims2Calendar.RawDate()))
    add(Sims2Calendar.Describe(Sims2Calendar.GetToday()))
    add("lot problem: " .. tostring(Sims2Calendar.LotProblem() or "none"))
end

function Sims2Calendar.ReportSettings(add)
    add("New Year's Bash " .. tostring(Sims2Calendar.NewYearAllowed()) .. ", stand-in host " ..
        tostring(Sims2Calendar.StandInAllowed()) .. ", wait " .. tostring(Sims2Calendar.WaitMinutes()) ..
        " minutes, retry every " .. tostring(Sims2Calendar.RetryEvery()) .. " minutes, window " ..
        tostring(Sims2Calendar.WindowSize()))
end

function Sims2Calendar.ReportHousehold(add)
    local sims = Sims2Calendar.HouseholdSims(Sims2Calendar.GetToday())
    for index = 1, table.getn(sims) do
        local sim = sims[index]
        add(tostring(sim.name) .. " (" .. tostring(sim.nid) .. "), object " .. tostring(sim.objectId) ..
            ", age " .. tostring(sim.age) .. ", home " .. tostring(Sims2Calendar.IsHome(sim)))
    end
end

function Sims2Calendar.DaysText(days)
    local names = {}
    for weekday = 0, 6 do
        if Sims2Calendar.FlagSet(days, weekday + 1) then
            table.insert(names, string.sub(Sims2Calendar.WeekdayIds[weekday], 1, 3))
        end
    end
    return table.concat(names, " ")
end

function Sims2Calendar.RoutineText(routine)
    return Sims2Calendar.HourText(routine.start, 0) .. " for " .. tostring(routine.hours) .. " h, " ..
        Sims2Calendar.DaysText(routine.days)
end

function Sims2Calendar.ReportJobs(add)
    local sims = Sims2Calendar.HouseholdSims(Sims2Calendar.GetToday())
    for index = 1, table.getn(sims) do
        local sim = sims[index]
        Sims2Calendar.ReadRoutine(sim)
        local level = Sims2Calendar.PersonField(sim.nid, "Job Promotion Level")
        local text
        if sim.job then
            text = Sims2Calendar.JobName(sim.job) .. " (" .. string.format("%04X%04X", math.floor(sim.job.guid / 65536), math.mod(sim.job.guid, 65536)) .. "), level " ..
                tostring(level) .. ", " .. Sims2Calendar.RoutineText(sim.job)
        elseif type(level) == "number" and level > 0 then
            text = "job level " .. level .. " but no work hours found"
        else
            text = "no job"
        end
        if sim.school then
            text = text .. "; school " .. Sims2Calendar.RoutineText(sim.school)
        end
        add(tostring(sim.name) .. ": " .. text)
    end
end

Sims2Calendar.WeatherTypes = { [0] = "none", [1] = "snow", [2] = "rain", [3] = "hail" }
Sims2Calendar.WeatherIntensities = { [0] = "none", [1] = "light", [2] = "heavy", [3] = "torrential" }
Sims2Calendar.WeatherAttributeNames = {
    [0] = "Last Day Checked",
    [1] = "Idle Time - Current",
    [2] = "Weather - Current",
    [3] = "Weather - Next",
    [4] = "Weather - Num Continuous",
    [5] = "Temp - Daily Base",
    [6] = "Temp - Actual",
    [7] = "Firestorm?",
    [8] = "Intensity - Current",
    [9] = "Intensity - Next",
    [10] = "WCD - Forced Weather",
    [11] = "Idle Time - Next",
    [12] = "Pond Frozen State Pending",
    [13] = "Lightning Storm?",
    [14] = "WCD - Current Forced Weather",
    [15] = "Minutes in Current Lightning Storm Mode",
    [16] = "Restart Controller?",
}

function Sims2Calendar.WeatherText(values, typeAttr, intensityAttr, minutesAttr)
    local kind = values[typeAttr]
    local intensity = values[intensityAttr]
    return tostring(Sims2Calendar.WeatherTypes[kind] or kind) .. ", " ..
        tostring(Sims2Calendar.WeatherIntensities[intensity] or intensity) .. ", " .. tostring(values[minutesAttr]) ..
        " minutes"
end

function Sims2Calendar.ReportWeather(add)
    local controller = Sims2Calendar.ObjectIds(Sims2Calendar.ClimateGuid)[1]
    add("weather controller object: " .. tostring(controller))
    if controller then
        local count = Sims2Calendar.Try(function()
            return GetObjectDefinitionField(Sims2Calendar.ClimateGuid, ObjDef["num attributes"])
        end)
        if type(count) ~= "number" or count <= 0 or count > 64 then
            count = 12
        end
        add("attribute count: " .. count)
        local values = {}
        for attr = 0, count - 1 do
            local ok, value = pcall(GetObjectAttribute, controller, attr)
            if not ok or type(value) ~= "number" then
                break
            end
            values[attr] = value
            add(attr .. " " .. (Sims2Calendar.WeatherAttributeNames[attr] or "(no name)") .. ": " .. value)
        end
        add("now: " .. Sims2Calendar.WeatherText(values, 2, 8, 1))
        add("next: " .. Sims2Calendar.WeatherText(values, 3, 9, 11))
    end
    local lot = Sims2Calendar.Global("Current House")
    if not lot or lot == 0 then
        add("no lot, no weather info")
        return
    end
    local weather = WeatherInfo.new(lot)
    local names = { "getSeason", "getSeasonQuadrant", "getSeasonDaysStandard", "getSeasonDaysAdditional",
        "getTemperature", "getSkyClarity", "getPrecipitationType", "getPrecipitationIntensity",
        "getAccumulationType", "getAccumulationLevel", "getPondFrozenState" }
    local parts = {}
    for index = 1, table.getn(names) do
        local ok, value = pcall(weather[names[index]], weather)
        table.insert(parts, string.sub(names[index], 4) .. "=" .. (ok and tostring(value) or "error"))
    end
    add(table.concat(parts, " "))
end

function Sims2Calendar.ReportForecast(add)
    local state = Sims2Calendar.ReadWeatherState()
    if not state then
        add("no climate controller")
        return
    end
    add("start: weather " .. state.kind .. "/" .. state.intensity .. ", next " .. state.nextKind .. "/" ..
        state.nextIntensity .. " for " .. state.nextMinutes .. " min, segment " .. state.segment .. " min (" ..
        state.segmentLeft .. " left, " .. state.segmentSource .. "), count " ..
        state.count .. ", machine " .. state.machine .. ", daily temperature " .. state.daily .. ", actual " .. state.actual)
    local forecast = Sims2Calendar.WeatherSimPrediction(state)
    if not forecast then
        if state.machine ~= -1 then
            add("weather machine is on, no forecast")
        else
            add("could not read the weather tuning, no forecast")
        end
        return
    end
    local function clock(minutes)
        local inDay = math.mod(minutes, Sims2Calendar.SimDayMinutes)
        return string.format("%02d:%02d", math.floor(inDay / 60), math.mod(inDay, 60))
    end
    local known = Sims2Calendar.KnownWeather(state)
    for index = 1, table.getn(known) do
        local part = known[index]
        add("known: " .. Sims2Calendar.WeatherName(part) .. " on day +" ..
            math.floor(part.from / Sims2Calendar.SimDayMinutes) .. " from " .. clock(part.from) .. " to " .. clock(part.to) ..
            " (" .. state.segmentSource .. ")")
    end
    add(Sims2Calendar.SimRuns .. " runs")
    local function percent(entry, kind)
        return math.floor(entry[kind] * 100 / entry.runs + 0.5) .. "%"
    end
    for day = 0, Sims2Calendar.SimDays - 1 do
        local entry = forecast[day]
        local info = Sims2Calendar.DayAt(state.today, day)
        add("day +" .. day .. " " .. Sims2Calendar.SeasonIds[info.season] .. " (average daily temperature " ..
            entry.daily .. "): clear " .. percent(entry, 0) .. ", snow " .. percent(entry, 1) .. ", rain " ..
            percent(entry, 2) .. ", hail " .. percent(entry, 3) .. " -> " .. Sims2Calendar.ForecastText(entry) ..
            ", torrential on " .. entry.storms .. " of " .. entry[2] .. " rainy runs")
        if day == 0 then
            local hours = ""
            for hour = 0, 23 do
                hours = hours .. " " .. hour .. ":" .. entry.hours[hour]
            end
            local peak = "none"
            if entry.peakHour then
                peak = string.format("%02d:00", entry.peakHour) .. " (" .. entry.peakChance .. "%)"
            end
            add("  precipitation by hour (%):" .. hours .. ", most likely " .. peak)
        end
    end
end

function Sims2Calendar.ReportEvents(add)
    local events = Sims2Calendar.LoadEvents(Sims2Calendar.GetToday())
    for index = 1, table.getn(events) do
        local event = events[index]
        add("day " .. event.dayNumber .. " " .. Sims2Calendar.HourText(event.hour, event.minute) .. ": " ..
            Sims2Calendar.EventName(event) .. " by " .. tostring(event.hostName) .. ", " ..
            table.getn(event.guests or {}) .. " guests")
    end
    add(table.getn(events) .. " planned")
end

function Sims2Calendar.ReportVacations(add)
    local today = Sims2Calendar.GetToday()
    local vacations = Sims2Calendar.LoadVacations(today)
    for index = 1, table.getn(vacations) do
        local vacation = vacations[index]
        add("day " .. vacation.dayNumber .. ": by " .. tostring(vacation.bookerName) .. ", hood " .. vacation.hood ..
            ", lot " .. vacation.lot .. ", price " .. Sims2Calendar.VacationPrice(vacation) .. ", " ..
            vacation.length .. " days, nanny " .. vacation.nanny .. ", reminded " .. vacation.reminded ..
            ", handed over " .. vacation.handedOff .. ", phone object " ..
            tostring(Sims2Calendar.VacationPhone(today, vacation)) .. ", travellers " ..
            table.concat(Sims2Calendar.SimNames(vacation.travellers), ", "))
    end
    add(table.getn(vacations) .. " booked, today is day " .. today.dayNumber)
end

function Sims2Calendar.ReportController(add)
    add("waiting for: guest list " .. tostring(Sims2Calendar.guestPick ~= nil) .. ", vacation " ..
        tostring(Sims2Calendar.vacationBook ~= nil))
    local pending = Sims2Calendar.pending
    local armed = Sims2Calendar.armedEvent
    add("pending event: " .. (pending and Sims2Calendar.EventName(pending.event) or "none") ..
        ", next event: " .. (armed and Sims2Calendar.EventName(armed) or "none"))
    local controller = Sims2Calendar.FindController()
    add("controller object: " .. tostring(controller))
    if controller then
        local values = {}
        for attr = Sims2Calendar.Attr.Request, Sims2Calendar.Attr.VacationNanny do
            table.insert(values, attr .. "=" .. tostring(GetObjectAttribute(controller, attr)))
        end
        add("attributes: " .. table.concat(values, " "))
    end
end

function Sims2Calendar.GuidText(guid)
    if type(guid) ~= "number" then
        return tostring(guid)
    end
    return string.format("%04X%04X", math.floor(guid / 65536), math.mod(guid, 65536))
end

function Sims2Calendar.SavedPersonField(nid, field)
    local index = PersonData[field]
    return index and Sims2Calendar.Try(function() return GetNeighborPersonData(nid, index) end)
end

function Sims2Calendar.ReportUniversity(add)
    if not Sims2Calendar.InUniversityNeighborhood() then
        add("not in a university neighborhood")
        return
    end
    local plan = Sims2Calendar.uniPlan
    add("neighborhood type " .. tostring(Sims2Calendar.Global("Neighborhood Type")) .. ", lot zoning " ..
        tostring(Sims2Calendar.Global("Lot Zoning")) .. ", calendar mode " ..
        tostring(Sims2Calendar.calendarMode == Sims2Calendar.UniversityCalendar and "university" or (Sims2Calendar.calendarMode and "residential" or "not opened yet")) ..
        ", shown student " .. tostring(plan and plan.student and plan.student.nid) .. ", hour " ..
        tostring(Sims2Calendar.Global("Hour")))
    local members = Sims2Calendar.FamilyMembers(Sims2Calendar.Global("Current Family"))
    for index = 1, table.getn(members) do
        local nid = members[index]
        local name = tostring(Sims2Calendar.SimName(nid)) .. " (" .. nid .. ")"
        local student = Sims2Calendar.ReadStudent(nid)
        if not student then
            add(name .. ": not a student (young adult " ..
                tostring(Sims2Calendar.SemesterValue(nid, "kEP1 - Young Adult( 0=no, 1=yes )")) .. ", semester " ..
                tostring(Sims2Calendar.SemesterValue(nid, "kEP1 - College Semester")) .. ")")
        else
            local flags = Sims2Calendar.PersonField(nid, "kEP1 - Semester Info Flags")
            local todayCard = Sims2Calendar.SemesterTodayCard(student.timeLeft, Sims2Calendar.Global("Hour") or 0)
            add(name .. ": semester " .. student.semester .. ", time left " .. student.timeLeft .. " h, today card " ..
                todayCard .. " of " .. Sims2Calendar.SemesterDays .. ", flags " .. tostring(flags) .. " [" ..
                Sims2Calendar.SetFlags(flags) .. "], graduated " ..
                tostring(Sims2Calendar.FlagSet(flags, Sims2Calendar.GraduatedFlag)))
            add("  GPA " .. tostring(Sims2Calendar.PersonField(nid, "kEP1 - Current GPA")) .. " (" ..
                tostring(Sims2Calendar.GpaText(nid)) .. "), running grade " ..
                tostring(Sims2Calendar.PersonField(nid, "kEP1 - Current Grade")))
            local major = Sims2Calendar.ReadMajor(nid)
            add("  major " .. Sims2Calendar.GuidText(major) .. " " .. tostring(Sims2Calendar.MajorName(major)) ..
                ", live GUID parts " .. tostring(Sims2Calendar.PersonField(nid, "kEP1 - College Major GUID#1")) .. "/" ..
                tostring(Sims2Calendar.PersonField(nid, "kEP1 - College Major GUID#2")) .. ", saved GUID parts " ..
                tostring(Sims2Calendar.SavedPersonField(nid, "kEP1 - College Major GUID#1")) .. "/" ..
                tostring(Sims2Calendar.SavedPersonField(nid, "kEP1 - College Major GUID#2")))
            local exam = todayCard == Sims2Calendar.SemesterDays
            local examHour = math.mod((Sims2Calendar.Global("Hour") or 0) + math.max(student.timeLeft, 0), 24)
            add("  today: subject " .. tostring(Sims2Calendar.ClassSubject(major, student.semester, exam)) ..
                ", hours " .. tostring(Sims2Calendar.ClassHours(major, student.semester, exam)) ..
                ", exam at " .. Sims2Calendar.HourText(examHour, 0))
            local grades = Sims2Calendar.StudentGrades(nid)
            local parts = {}
            for item = 1, table.getn(grades) do
                parts[item] = tostring(grades[item])
            end
            add("  grade token: " .. (table.getn(parts) > 0 and table.concat(parts, ", ") or "none"))
            local bySemester = Sims2Calendar.SemesterGrades(nid, student.semester)
            for semester = 1, Sims2Calendar.LastSemester do
                local grade = bySemester[semester]
                if grade then
                    local result = Sims2Calendar.GradeResult(major, grade)
                    add("  semester " .. semester .. ": grade " .. grade .. " = " .. tostring(result.letter) ..
                        ", grant " .. tostring(result.money) .. ", dean's list " .. tostring(result.deansList))
                end
            end
        end
    end
end

function Sims2Calendar.Report()
    local lines = { "===== calendar report =====" }
    Sims2Calendar.ReportSection(lines, "Versions", Sims2Calendar.ReportVersions)
    Sims2Calendar.ReportSection(lines, "Date", Sims2Calendar.ReportDate)
    Sims2Calendar.ReportSection(lines, "Settings", Sims2Calendar.ReportSettings)
    Sims2Calendar.ReportSection(lines, "Household", Sims2Calendar.ReportHousehold)
    Sims2Calendar.ReportSection(lines, "Jobs and school", Sims2Calendar.ReportJobs)
    Sims2Calendar.ReportSection(lines, "University", Sims2Calendar.ReportUniversity)
    Sims2Calendar.ReportSection(lines, "Weather", Sims2Calendar.ReportWeather)
    Sims2Calendar.ReportSection(lines, "Weather forecast", Sims2Calendar.ReportForecast)
    Sims2Calendar.ReportSection(lines, "Events", Sims2Calendar.ReportEvents)
    Sims2Calendar.ReportSection(lines, "Vacations", Sims2Calendar.ReportVacations)
    Sims2Calendar.ReportSection(lines, "Controller", Sims2Calendar.ReportController)
    table.insert(lines, "===== end of report =====")
    local text = table.concat(lines, "\n")
    if Sims2Calendar.AppendLog(Sims2Calendar.LogPath, text) then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.reportSaved", { path = "Lua\\Sims2Calendar\\logs\\calendar.log" }))
    elseif Sims2Calendar.AppendLog(Sims2Calendar.FallbackLogPath, text) then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.reportSaved", { path = "Logs\\Sims2Calendar.log" }))
    else
        Sims2Calendar.Notify(Sims2Calendar.T("notify.reportFailed"))
    end
end

function Sims2Calendar.ResetController()
    Sims2Calendar.guestPick = nil
    Sims2Calendar.vacationBook = nil
    Sims2Calendar.pending = nil
    Sims2Calendar.armedEvent = nil
    Sims2Calendar.scheduledKey = nil
    Sims2Calendar.scheduleController = nil
    Sims2Calendar.controllerId = nil
    Sims2Calendar.controllerCreated = false
    local controller = Sims2Calendar.FindController()
    if controller then
        SetObjectAttribute(controller, Sims2Calendar.Attr.Armed, 0)
        SetObjectAttribute(controller, Sims2Calendar.Attr.Request, 0)
        SetObjectAttribute(controller, Sims2Calendar.Attr.Stage, 0)
        SetObjectArray(controller, Sims2Calendar.GuestArray, {})
        Sims2Calendar.ClearVacation(controller)
    end
end

function Sims2Calendar.Reset()
    pcall(Sims2Calendar.WatchVacationBooking)
    Sims2Calendar.ResetController()
    Sims2Calendar.SafeSync()
    local controller = Sims2Calendar.FindController()
    local request = controller and GetObjectAttribute(controller, Sims2Calendar.Attr.Request)
    Sims2Calendar.Notify(Sims2Calendar.T("notify.calendarReset", { request = tostring(request or "no controller on this lot") }))
end

function Sims2Calendar.ClearNextVacation(family, refunded)
    local today = Sims2Calendar.GetToday()
    if today.family ~= family then
        return
    end
    local events = Sims2Calendar.LoadEvents(today)
    for index = 1, table.getn(events) do
        local event = events[index]
        if event.honeymoon then
            local started, problem = Sims2Calendar.DropEvent(today, event, function()
                Sims2Calendar.SafeSync()
                Sims2Calendar.ClearNextVacation(family, refunded + Sims2Calendar.VacationPrice(event.honeymoon))
            end)
            if not started then
                Sims2Calendar.Notify(Sims2Calendar.T("notify.honeymoonsNotRefunded", { problem = tostring(problem) }))
            end
            return
        end
    end
    local vacations = Sims2Calendar.LoadVacations(today)
    local leaving = 0
    for index = 1, table.getn(vacations) do
        local vacation = vacations[index]
        if vacation.handedOff == 1 and not Sims2Calendar.VacationPhone(today, vacation) then
            Sims2Calendar.RemoveVacation(today, vacation.dayNumber)
        elseif vacation.handedOff == 1 and vacation.dayNumber <= today.dayNumber then
            leaving = leaving + 1
        else
            local started, problem = Sims2Calendar.CancelVacation(today, vacation, function()
                Sims2Calendar.ClearNextVacation(family, refunded + Sims2Calendar.VacationPrice(vacation))
            end)
            if not started then
                Sims2Calendar.Notify(Sims2Calendar.T("notify.vacationsNotRemoved", { problem = tostring(problem) }))
            end
            return
        end
    end
    local text = Sims2Calendar.T("notify.calendarCleared", { amount = refunded })
    if leaving > 0 then
        text = text .. " " .. Sims2Calendar.T("notify.vacationKept")
    end
    Sims2Calendar.Notify(text)
end

function Sims2Calendar.Clear()
    if Sims2Calendar.guestPick or Sims2Calendar.vacationBook then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.calendarBusy"))
        return
    end
    if not Sims2UI.Confirm("Clear Calendar",
            "Remove every planned event and vacation of this household?") then
        return
    end
    local today = Sims2Calendar.GetToday()
    local events = Sims2Calendar.LoadEvents(today)
    for index = 1, table.getn(events) do
        if not events[index].honeymoon then
            Sims2Calendar.RemoveEvent(today, events[index])
        end
    end
    Sims2Calendar.ResetController()
    Sims2Calendar.SafeSync()
    Sims2Calendar.ClearNextVacation(today.family, 0)
end

function Sims2Calendar.RunOnLot(action)
    Sims2Calendar.Run(function()
        local problem = Sims2Calendar.LotProblem()
        if problem then
            Sims2Calendar.Notify(problem)
            return
        end
        action()
    end)
end

RegisterCheat("calendarreport", "calendarreport: Saves the calendar's state to the log, for bug reports.", function()
    local ok, problem = pcall(Sims2Calendar.Report)
    if not ok then
        Sims2Calendar.Log("report failed: " .. tostring(problem))
    end
end)

RegisterCheat("calendarreset", "calendarreset: Gets a stuck calendar working again. Keeps events and vacations.",
    function()
        Sims2Calendar.RunOnLot(Sims2Calendar.Reset)
    end)

RegisterCheat("calendarclear", "calendarclear: Removes all planned events and vacations and refunds the vacations.",
    function()
        Sims2Calendar.RunOnLot(Sims2Calendar.Clear)
    end)

function Sims2Calendar.SetFlags(value)
    local set = {}
    for flag = 1, 16 do
        if Sims2Calendar.FlagSet(value, flag) then
            set[table.getn(set) + 1] = tostring(flag)
        end
    end
    return table.concat(set, ",")
end
