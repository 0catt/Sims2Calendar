Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.Version = "1.0.3"


function Sims2Calendar.FrameworkReady()
    return Sims2UI ~= nil and Sims2UI.Layout ~= nil and Sims2UI.Available ~= nil and Sims2UI.Available()
end

function Sims2Calendar.MissingFile()
    if not Sims2Calendar.FrameworkReady() then
        return "Sims2UIFramework"
    end
    if not Sims2UI.OnTick then
        return "Sims2UIFramework 0.4.9 or newer"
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

Sims2Calendar.LogFolder = GetUserDirectory() .. "/Lua/Sims2Calendar/logs/"
Sims2Calendar.LogPath = Sims2Calendar.LogFolder .. "calendar.log"
Sims2Calendar.FallbackLogPath = GetUserDirectory() .. "/Logs/Sims2Calendar.log"

function Sims2Calendar.OpenLog(path, mode)
    if Sims2UI and Sims2UI.OpenFile then
        return Sims2UI.OpenFile(path, mode)
    end
    return io.open(path, mode)
end

function Sims2Calendar.AppendLog(path, message)
    local ok, written = pcall(function()
        local file = Sims2Calendar.OpenLog(path, "a")
        if file and file:seek("end") > 50000 then
            file:close()
            file = Sims2Calendar.OpenLog(path, "w")
        end
        if not file then
            return false
        end
        file:write(message .. "\n")
        file:close()
        return true
    end)
    return ok and written
end

Sims2Calendar.lastRun = Sims2Calendar.lastRun or {}

function Sims2Calendar.Due(name, seconds)
    if not os or not os.clock then
        return true
    end
    local now = os.clock()
    local last = Sims2Calendar.lastRun[name]
    if last and now - last < seconds then
        return false
    end
    Sims2Calendar.lastRun[name] = now
    return true
end

function Sims2Calendar.LogTime()
    local text = ""
    if os and os.date then
        local ok, clock = pcall(os.date, "%H:%M:%S")
        if ok and clock then
            text = clock .. " "
        end
    end
    local ok, game = pcall(function()
        local G = Sims2Calendar.Global
        return string.format("%d-%d-%d %02d:%02d", G("Year"), G("Month"), G("Day of Month"), G("Hour"), G("Minute"))
    end)
    if ok and game then
        text = text .. "[" .. game .. "] "
    end
    return text
end

function Sims2Calendar.Log(message)
    message = Sims2Calendar.LogTime() .. message
    if not Sims2Calendar.AppendLog(Sims2Calendar.LogPath, message) then
        Sims2Calendar.AppendLog(Sims2Calendar.FallbackLogPath, message)
    end
end

function Sims2Calendar.Notify(message) -- to fire game notifications
    Sims2Calendar.Log(message)
    if Sims2UI and Sims2UI.Notify then
        Sims2UI.Notify(message)
    else
        nUI.ShowTextNotification(1,message, 0, 0, 30, 0)
    end
end

function Sims2Calendar.SimulatorReady()
    if not Sims2UI or not Sims2UI.SimulatorReady then
        return true
    end
    return Sims2UI.SimulatorReady()
end


Sims2Calendar.lastProblems = {}

--- safety net for calling GetSimulatorGlobal, any global that is needed has to go through here.
function Sims2Calendar.Global(name)
    if Sims2UI and not Sims2Calendar.SimulatorReady() then
        return nil
    end
    return GetSimulatorGlobal(SimulatorGlobal[name])
end


function Sims2Calendar.LogProblem(check, problem)
    local message = check .. " failed: " .. tostring(problem)
    if Sims2Calendar.lastProblems[check] == message then
        return
    end
    Sims2Calendar.lastProblems[check] = message
    Sims2Calendar.Log(message)
end

function Sims2Calendar.WarnNoFramework()
    if Sims2Calendar.frameworkWarned then
        return
    end
    Sims2Calendar.frameworkWarned = true
    Sims2Calendar.Notify("Sims2Calendar: Sims2UIFramework is not installed or did not load")
end

function Sims2Calendar.Run(action)
    local missing = Sims2Calendar.MissingFile()
    if missing then
        if missing == "Sims2UIFramework" then
            Sims2Calendar.Notify("Sims2Calendar: Sims2UIFramework is not installed or did not load")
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

function Sims2Calendar.ObjectIds(guid)
    local ids = Sims2Calendar.Try(function()
        return GlobalObjManager:getObjectIds(ObjectManager.kQuery_ByGUID, guid)
    end)
    local found = {}
    if type(ids) == "table" then
        for _, id in pairs(ids) do
            if type(id) == "number" and id > 0 then
                table.insert(found, id)
            end
        end
    end
    return found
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
