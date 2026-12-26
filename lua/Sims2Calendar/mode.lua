Sims2Calendar = Sims2Calendar or {}

function Sims2Calendar.CalendarMode(today)
    local university = Sims2Calendar.UniversityCalendar
    if university and today and university.Start(today) then
        return university
    end
    return Sims2Calendar.ResidentialCalendar
end

function Sims2Calendar.Mode()
    return Sims2Calendar.calendarMode or Sims2Calendar.ResidentialCalendar
end
