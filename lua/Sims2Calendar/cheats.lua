Sims2Calendar = Sims2Calendar or {}

function Sims2Calendar.MissingFile()
    if not Sims2UI or not Sims2UI.Layout or not Sims2UI.Available() then
        return "Sims2UIFramework"
    end
    if not Sims2Calendar.GetToday then
        return "date.lua"
    end
    if not Sims2Calendar.LoadEvents then
        return "events.lua"
    end
    if not Sims2Calendar.OpenCalendar then
        return "view.lua"
    end
    if not Sims2Calendar.AddEventFlow then
        return "addevent.lua"
    end
    if not Sims2Calendar.HouseholdSims then
        return "household.lua"
    end
    if not Sims2Calendar.BuildCalendarLayout then
        return "layout.lua"
    end
    if not Sims2Calendar.PickGuests then
        return "controller.lua"
    end
    if not Sims2Calendar.SafeSync then
        return "schedule.lua"
    end
    return nil
end

Sims2Calendar.LogPath = GetUserDirectory() .. "/Lua/Sims2Calendar/calendar.log"

function Sims2Calendar.Log(message)
    pcall(function()
        local text = ReadFile(Sims2Calendar.LogPath) or ""
        if string.len(text) > 50000 then
            text = ""
        end
        WriteFile(Sims2Calendar.LogPath, text .. message .. "\n")
    end)
end

function Sims2Calendar.Notify(message)
    Sims2Calendar.Log(message)
    nUI.ShowTextNotification(1, "Sims2Calendar: " .. message)
end

function Sims2Calendar.Run(action)
    local missing = Sims2Calendar.MissingFile()
    if missing then
        if missing == "Sims2UIFramework" then
            Sims2Calendar.Notify("Sims2UIFramework is not installed or did not load. The calendar needs it.")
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

RegisterCheat("calendar", "calendar: Opens the Sims2Calendar window.", function()
    Sims2Calendar.Run(function()
        local problem = Sims2Calendar.LotProblem()
        if problem then
            Sims2Calendar.Notify(problem)
            return
        end
        Sims2Calendar.OpenCalendar()
    end)
end)

RegisterCheat("calendartoday", "calendartoday: Shows today's date as Sims2Calendar reads it.", function()
    Sims2Calendar.Run(function()
        Sims2Calendar.Notify(Sims2Calendar.Describe(Sims2Calendar.GetToday()))
        if Sims2Calendar.RawDate then
            Sims2Calendar.Notify(Sims2Calendar.RawText(Sims2Calendar.RawDate()))
        end
    end)
end)

RegisterCheat("calendarhousehold", "calendarhousehold: Shows the household Sims and which events each can throw.", function()
    Sims2Calendar.Run(function()
        Sims2Calendar.Notify(Sims2Calendar.DescribeHousehold(Sims2Calendar.GetToday()))
    end)
end)
