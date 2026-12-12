Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.Version = "1.0.0-rc1"


function Sims2Calendar.MissingFile()
    if not Sims2UI or not Sims2UI.Layout or not Sims2UI.Available() then
        return "Sims2UIFramework"
    end
    local needed = {
        { "settings.lua", Sims2Calendar.Setting },
        { "date.lua", Sims2Calendar.GetToday },
        { "events.lua", Sims2Calendar.LoadEvents },
        { "household.lua", Sims2Calendar.HouseholdSims },
        { "schedule.lua", Sims2Calendar.ScheduleOn },
        { "controller.lua", Sims2Calendar.PickGuests },
        { "party.lua", Sims2Calendar.SafeSync },
        { "layout.lua", Sims2Calendar.BuildCalendarLayout },
        { "view.lua", Sims2Calendar.OpenCalendar },
        { "addevent.lua", Sims2Calendar.AddEventFlow },
        { "seasonscript.lua", Sims2Calendar.AlignSeasonsNow },
        { "vacation.lua", Sims2Calendar.LoadVacations },
    }
    for index = 1, table.getn(needed) do
        if not needed[index][2] then
            return needed[index][1]
        end
    end
    return nil
end

Sims2Calendar.LogFolder = GetUserDirectory() .. "/Logs/Calendar/"
Sims2Calendar.LogPath = Sims2Calendar.LogFolder .. "calendar.log"
Sims2Calendar.FallbackLogPath = GetUserDirectory() .. "/Logs/Sims2Calendar.log"

function Sims2Calendar.AppendLog(path, message)
    local ok, written = pcall(function()
        local text = ReadFile(path) or ""
        if string.len(text) > 50000 then
            text = ""
        end
        return WriteFile(path, text .. message .. "\n")
    end)
    return ok and written ~= false
end

function Sims2Calendar.Log(message)
    if not Sims2Calendar.AppendLog(Sims2Calendar.LogPath, message) then
        Sims2Calendar.AppendLog(Sims2Calendar.FallbackLogPath, message)
    end
end

function Sims2Calendar.Notify(message) -- to fire game notifications
    Sims2Calendar.Log(message)
    Sims2UI.Notify("Sims2Calendar: " .. message)
end

function Sims2Calendar.Run(action)
    local missing = Sims2Calendar.MissingFile()
    if missing then
        if missing == "Sims2UIFramework" then
            Sims2Calendar.Notify("Sims2UIFramework is not installed or did not load")
        else
            Sims2Calendar.Notify(missing .. " did not load. Check Lua\\Sims2Calendar for errors.")
        end
        return
    end
    local ok, problem = pcall(action)
    if not ok then
        Sims2Calendar.Notify(tostring(problem))
    end
end

function Sims2Calendar.Wrap(value, modulus)
    local result = math.mod(value, modulus)
    if result < 0 then
        result = result + modulus
    end
    return result
end

function Sims2Calendar.Global(name)
    return GetSimulatorGlobal(SimulatorGlobal[name])
end

function Sims2Calendar.CallMethod(object, name)
    local method = object[name]
    local ok, value = pcall(method, object)
    if ok then
        return value
    end
    return method()
end

function Sims2Calendar.Try(...)
    local attempts = arg
    for index = 1, table.getn(attempts) do
        local ok, value = pcall(attempts[index])
        if ok and value ~= nil then
            return value
        end
    end
    return nil
end

function Sims2Calendar.FlagSet(value, flag)
    if type(value) ~= "number" then
        return false
    end
    local bit = 2 ^ (flag - 1)
    return math.mod(math.floor(value / bit), 2) == 1
end

function Sims2Calendar.NumberList(values)
    local list = {}
    if type(values) == "table" then
        for _, value in pairs(values) do
            if type(value) == "number" and value > 0 then
                list[table.getn(list) + 1] = value
            end
        end
    end
    table.sort(list)
    return list
end

function Sims2Calendar.Unsigned16(value)
    if type(value) ~= "number" then
        return 0
    end
    if value < 0 then
        return value + 65536
    end
    return value
end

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
