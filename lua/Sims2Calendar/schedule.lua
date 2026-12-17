Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.JobTuning = {
    start = tonumber("1001", 16),
    hours = tonumber("1002", 16),
    days = tonumber("101A", 16),
}

Sims2Calendar.JobIconGroups = {
    [tonumber("D08F400A", 16)] = "7f5103ab",
    [tonumber("316BD91F", 16)] = "7fa505fd",
    [tonumber("3240CBA5", 16)] = "7fb0e5aa",
    [tonumber("4E6FFFBC", 16)] = "7f2ca2de",
    [tonumber("2C89E95F", 16)] = "7fc82329",
    [tonumber("45196555", 16)] = "7f1575b2",
    [tonumber("F3E1C301", 16)] = "7f4be476",
    [tonumber("6C9EBD0E", 16)] = "7f5aa90e",
    [tonumber("EC9EBD5F", 16)] = "7ff8f9b6",
    [tonumber("D3E09422", 16)] = "7f6a3d46",
    [tonumber("72428B30", 16)] = "7f3f07be",
    [tonumber("B3E09417", 16)] = "7fda8633",
    [tonumber("F240C306", 16)] = "7f0e7a7e",
    [tonumber("33E0940E", 16)] = "7fb895a0",
    [tonumber("7240D944", 16)] = "7fcb6ff2",
    [tonumber("12428B19", 16)] = "7f81cb4f",
    [tonumber("AC9EBCE3", 16)] = "7f05d903",
    [tonumber("0C7761FD", 16)] = "7f0e5d6b",
    [tonumber("6C9EBD32", 16)] = "7f4c28b2",
    [tonumber("B2428B0C", 16)] = "7f22ac84",
    [tonumber("EE70001C", 16)] = "7f6714e2",
    [tonumber("73E09404", 16)] = "7fa22f9f",
    [tonumber("2E6FFF87", 16)] = "7fa4966d",
    [tonumber("2C945B14", 16)] = "7f162387",
    [tonumber("0C9EBD47", 16)] = "7f7201da",
    [tonumber("AE6FFFB0", 16)] = "7f45f250",
    [tonumber("EC77620B", 16)] = "7f2fd049",
    [tonumber("D188A400", 16)] = "7fe5fe77",
    [tonumber("B188A4C1", 16)] = "7f498841",
    [tonumber("D175CC2D", 16)] = "7f6af9b6",
    [tonumber("CC8F4C11", 16)] = "7f2dcbc6",
    [tonumber("D06788B5", 16)] = "7f647bad",
    [tonumber("F240D235", 16)] = "7fe88de7",
    [tonumber("AC89E947", 16)] = "7fbdc3e8",
    [tonumber("4C1E0577", 16)] = "7f83ef68",
    [tonumber("53E1C30F", 16)] = "7fba62e5",
    [tonumber("ACA07ACD", 16)] = "7fcc33d4",
    [tonumber("4CA07B0C", 16)] = "7f6e636c",
    [tonumber("D3E094A5", 16)] = "7f4549db",
    [tonumber("D243BBEC", 16)] = "7f9f6040",
    [tonumber("53E09494", 16)] = "7f3922de",
    [tonumber("1240C962", 16)] = "7f210ee3",
    [tonumber("93E094C0", 16)] = "7f491333",
    [tonumber("5240E212", 16)] = "7f9307bf",
    [tonumber("1243BBDE", 16)] = "7ff193ce",
    [tonumber("6CA07B39", 16)] = "7f3969b0",
    [tonumber("AC89E918", 16)] = "7f98c7b1",
    [tonumber("CCA07B66", 16)] = "7fdab268",
    [tonumber("B243BBD2", 16)] = "7f0dd819",
    [tonumber("13E09443", 16)] = "7f53a90c",
    [tonumber("CCA07B8D", 16)] = "7f80b95d",
    [tonumber("ECA07BB0", 16)] = "7f1611d4",
    [tonumber("6CA07BDC", 16)] = "7f4bc047",
}

Sims2Calendar.WeekdaysOnly = 31
Sims2Calendar.PrivateSchoolGuid = tonumber("CC8F4C11", 16)

function Sims2Calendar.JobConstant(guid, tuning, level)
    local ok, value = pcall(GetConstantWithGuid, guid, tuning, level)
    if ok and type(value) == "number" then
        return value
    end
    return nil
end

function Sims2Calendar.ReadJob(nid, lowField, highField, level)
    local low = Sims2Calendar.Unsigned16(Sims2Calendar.PersonField(nid, lowField))
    local high = Sims2Calendar.Unsigned16(Sims2Calendar.PersonField(nid, highField))
    if low == 0 and high == 0 then
        return nil
    end
    local candidates = { high * 65536 + low, low * 65536 + high }
    for index = 1, 2 do
        local guid = candidates[index]
        local start = Sims2Calendar.JobConstant(guid, Sims2Calendar.JobTuning.start, level)
        if start then
            return {
                guid = guid,
                level = level,
                start = start,
                hours = Sims2Calendar.JobConstant(guid, Sims2Calendar.JobTuning.hours, level) or 0,
                days = Sims2Calendar.JobConstant(guid, Sims2Calendar.JobTuning.days, level) or Sims2Calendar.WeekdaysOnly,
            }
        end
    end
    return nil
end

function Sims2Calendar.ReadRoutine(sim)
    local age = sim.age
    if age == Sims2Calendar.Ages.teen or age == Sims2Calendar.Ages.adult or age == Sims2Calendar.Ages.elder then
        local level = Sims2Calendar.PersonField(sim.nid, "Job Promotion Level")
        if type(level) == "number" and level > 0 then
            sim.job = Sims2Calendar.ReadJob(sim.nid, "Job Object GUID1", "Job Object GUID2", level)
        end
    end
    if age == Sims2Calendar.Ages.child or age == Sims2Calendar.Ages.teen then
        sim.school = Sims2Calendar.ReadJob(sim.nid, "School Object GUID 1", "School Object GUID 2", 0) or
            { start = 9, hours = 6, days = Sims2Calendar.WeekdaysOnly }
        sim.school.private = sim.school.guid == Sims2Calendar.PrivateSchoolGuid
    end
    return sim
end

function Sims2Calendar.ScheduleSims(today)
    local sims = Sims2Calendar.HouseholdSims(today)
    for index = 1, table.getn(sims) do
        pcall(Sims2Calendar.ReadRoutine, sims[index])
    end
    return sims
end

Sims2Calendar.JobNames = {
    [tonumber("D08F400A", 16)] = "Owned Business",
    [tonumber("316BD91F", 16)] = "Owned Business",
    [tonumber("3240CBA5", 16)] = "Adventurer",
    [tonumber("4E6FFFBC", 16)] = "Artist",
    [tonumber("2C89E95F", 16)] = "Athletics",
    [tonumber("45196555", 16)] = "Business",
    [tonumber("F3E1C301", 16)] = "Construction",
    [tonumber("6C9EBD0E", 16)] = "Criminal",
    [tonumber("EC9EBD5F", 16)] = "Culinary",
    [tonumber("D3E09422", 16)] = "Dance",
    [tonumber("72428B30", 16)] = "Education",
    [tonumber("B3E09417", 16)] = "Entertainment",
    [tonumber("F240C306", 16)] = "Gamer",
    [tonumber("33E0940E", 16)] = "Intelligence",
    [tonumber("7240D944", 16)] = "Journalism",
    [tonumber("12428B19", 16)] = "Law",
    [tonumber("AC9EBCE3", 16)] = "Law Enforcement",
    [tonumber("0C7761FD", 16)] = "Medicine",
    [tonumber("6C9EBD32", 16)] = "Military",
    [tonumber("B2428B0C", 16)] = "Music",
    [tonumber("EE70001C", 16)] = "Natural Scientist",
    [tonumber("73E09404", 16)] = "Oceanography",
    [tonumber("2E6FFF87", 16)] = "Paranormal",
    [tonumber("2C945B14", 16)] = "Politics",
    [tonumber("0C9EBD47", 16)] = "Science",
    [tonumber("AE6FFFB0", 16)] = "Show Business",
    [tonumber("EC77620B", 16)] = "Slacker",
    [tonumber("D188A400", 16)] = "Security",
    [tonumber("B188A4C1", 16)] = "Service",
    [tonumber("D175CC2D", 16)] = "Show Business",
    [tonumber("CC8F4C11", 16)] = "Private School",
    [tonumber("D06788B5", 16)] = "School",
    [tonumber("F240D235", 16)] = "Adventurer",
    [tonumber("AC89E947", 16)] = "Athletics",
    [tonumber("4C1E0577", 16)] = "Business",
    [tonumber("53E1C30F", 16)] = "Construction",
    [tonumber("ACA07ACD", 16)] = "Criminal",
    [tonumber("4CA07B0C", 16)] = "Culinary",
    [tonumber("D3E094A5", 16)] = "Dance",
    [tonumber("D243BBEC", 16)] = "Education",
    [tonumber("53E09494", 16)] = "Entertainment",
    [tonumber("1240C962", 16)] = "Gamer",
    [tonumber("93E094C0", 16)] = "Intelligence",
    [tonumber("5240E212", 16)] = "Journalism",
    [tonumber("1243BBDE", 16)] = "Law",
    [tonumber("6CA07B39", 16)] = "Law Enforcement",
    [tonumber("AC89E918", 16)] = "Medicine",
    [tonumber("CCA07B66", 16)] = "Military",
    [tonumber("B243BBD2", 16)] = "Music",
    [tonumber("13E09443", 16)] = "Oceanography",
    [tonumber("CCA07B8D", 16)] = "Politics",
    [tonumber("ECA07BB0", 16)] = "Science",
    [tonumber("6CA07BDC", 16)] = "Slacker",
}

function Sims2Calendar.JobName(job)
    if not job then
        return "Work"
    end
    local name = Sims2Calendar.JobNames[job.guid]
    if name then
        return name
    end
    name = Sims2Calendar.Try(function()
        if GlobalObjManager:isValidObjectGUID(job.guid) then
            return GetCatalogName(job.guid)
        end
    end)
    if type(name) == "string" and name ~= "" then
        return name
    end
    return "Work"
end

function Sims2Calendar.JobIconKey(job)
    local icon = Sims2Calendar.JobIcon(job)
    if icon then
        return icon
    end
    return "work" .. tostring(job.guid)
end

function Sims2Calendar.JobIcon(job)
    local group = job and Sims2Calendar.JobIconGroups[job.guid]
    if group then
        return "{" .. group .. ",00000001}"
    end
    return nil
end

function Sims2Calendar.RoutineHours(routine)
    local finish = math.mod(routine.start + routine.hours, 24)
    return Sims2Calendar.HourText(routine.start) .. " - " .. Sims2Calendar.HourText(finish)
end

function Sims2Calendar.Busy(routine, day)
    return routine ~= nil and Sims2Calendar.FlagSet(routine.days, day.weekday + 1)
end

function Sims2Calendar.ScheduleItems(rows, birthdays)
    local kept = {}
    for index = 1, table.getn(rows) do
        local items = {}
        for item = 1, table.getn(rows[index].items) do
            if (rows[index].items[item].kind == "birthday") == birthdays then
                table.insert(items, rows[index].items[item])
            end
        end
        if table.getn(items) > 0 then
            table.insert(kept, { sim = rows[index].sim, items = items })
        end
    end
    return kept
end

function Sims2Calendar.WorkAndSchool(rows)
    return Sims2Calendar.ScheduleItems(rows, false)
end

function Sims2Calendar.BirthdaysOnly(rows)
    return Sims2Calendar.ScheduleItems(rows, true)
end

Sims2Calendar.NextAgeNames = {
    [1] = "Toddler",
    [2] = "Child",
    [3] = "Teen",
    [16] = "Adult",
    [19] = "Elder",
}

function Sims2Calendar.GrowsUpText(sim)
    local next = Sims2Calendar.NextAgeNames[sim.age or 0]
    if next then
        return "Grows up to " .. next
    end
    return "Birthday"
end

function Sims2Calendar.ScheduleOn(sims, day, today)
    local rows = {}
    if day.offset < 0 then
        return rows
    end
    for index = 1, table.getn(sims) do
        local sim = sims[index]
        local items = {}
        if Sims2Calendar.HasBirthdayOn(sim, day, today) then
            table.insert(items, { kind = "birthday", icon = "birthday", text = Sims2Calendar.GrowsUpText(sim) })
        end
        local timed = {}
        if Sims2Calendar.Busy(sim.job, day) then
            local jobIcon = Sims2Calendar.JobIconKey(sim.job)
            table.insert(timed, { kind = "work", icon = jobIcon, start = sim.job.start,
                text = Sims2Calendar.RoutineHours(sim.job) })
        end
        if Sims2Calendar.Busy(sim.school, day) and not Sims2Calendar.GrownUpBy(sim, day, today) then
            local kind = sim.school.private and "privateSchool" or "school"
            table.insert(timed, { kind = kind, icon = kind, start = sim.school.start,
                text = Sims2Calendar.RoutineHours(sim.school) })
        end
        table.sort(timed, function(first, second) return first.start < second.start end)
        for item = 1, table.getn(timed) do
            table.insert(items, timed[item])
        end
        if table.getn(items) > 0 then
            table.insert(rows, { sim = sim, items = items })
        end
    end
    return rows
end
