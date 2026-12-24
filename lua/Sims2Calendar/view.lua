Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.WeekdayShort = { [0] = "Mon", [1] = "Tue", [2] = "Wed", [3] = "Thu", [4] = "Fri", [5] = "Sat", [6] = "Sun" }
Sims2Calendar.WeeksShown = 4

function Sims2Calendar.CellName(kind, row, column)
    return kind .. "_" .. row .. "_" .. column
end

function Sims2Calendar.CelebrantLine(event)
    local ids = event.celebrants or { event.celebrant }
    local count = table.getn(ids)
    local first = event.celebrantName or "?"
    local by = ""
    local hostIsOnly = count == 1 and event.hostName == event.celebrantName
    if event.hostName and not hostIsOnly then
        by = ", by " .. event.hostName
    end
    if count <= 1 then
        return "For " .. first .. by
    end
    if count == 2 then
        local line = "For " .. first .. " & " .. Sims2Calendar.SimName(ids[2]) .. by
        if string.len(line) <= (Sims2Calendar.eventLineChars or 40) then
            return line
        end
        return "For " .. first .. " & 1 other" .. by
    end
    return "For " .. first .. " & " .. (count - 1) .. " others" .. by
end

function Sims2Calendar.NewView()
    local view = { changes = {} }
    function view:Text(id, text)
        table.insert(self.changes, { id = id, text = text })
    end

    function view:Show(id, visible)
        table.insert(self.changes, { id = id, visible = visible })
    end

    function view:Check(id, checked)
        table.insert(self.changes, { id = id, checked = checked })
    end

    function view:Thumbnail(id, guid)
        table.insert(self.changes, { id = id, guid = guid })
    end

    function view:Number(id, value)
        table.insert(self.changes, { id = id, number = value })
    end

    function view:Area(id, left, top, width, height)
        table.insert(self.changes, { id = id, area = { left, top, width, height } })
    end

    function view:Height(id, height)
        table.insert(self.changes, { id = id, height = height })
    end

    function view:Tip(id, text)
        table.insert(self.changes, { id = id, tip = text })
    end

    function view:Scroll(id, total, visible, value)
        table.insert(self.changes, { id = id, scroll = { total, visible, value } })
    end

    function view:Apply(window)
        for index = 1, table.getn(self.changes) do
            local change = self.changes[index]
            if change.area ~= nil then
                if Sims2UI.SetArea then
                    Sims2UI.SetArea(window, change.id, change.area[1], change.area[2], change.area[3], change.area[4])
                end
            elseif change.height ~= nil then
                Sims2UI.SetStackHeight(window, change.id, change.height)
            elseif change.tip ~= nil then
                Sims2UI.SetTip(window, change.id, change.tip)
            elseif change.number ~= nil then
                Sims2UI.SetNumber(window, change.id, change.number)
            elseif change.scroll ~= nil then
                Sims2UI.SetupScroll(window, change.id, change.scroll[1], change.scroll[2], change.scroll[3])
            elseif change.text ~= nil then
                Sims2UI.SetText(window, change.id, change.text)
            elseif change.guid ~= nil then
                Sims2UI.SetSimThumbnail(window, change.id, change.guid)
            elseif change.checked ~= nil then
                Sims2UI.SetChecked(window, change.id, change.checked)
            else
                Sims2UI.SetVisible(window, change.id, change.visible)
            end
        end
    end

    return view
end

function Sims2Calendar.CellOffset(today, row, column)
    return row * Sims2Calendar.WeekLength + column - today.weekday
end

function Sims2Calendar.FirstEventHour(today, day)
    if day.offset < 0 then
        return nil
    end
    local first = Sims2Calendar.EarliestEventHour
    if day.offset == 0 then
        first = math.max(first, today.hour + 1)
    end
    if first > Sims2Calendar.LatestEventHour then
        return nil
    end
    return first
end

function Sims2Calendar.PlanBlockedBy(today, day, slots, hasVacation)
    if day.offset < 0 then
        return "past"
    elseif hasVacation then
        return "vacation"
    end
    local first = Sims2Calendar.FirstEventHour(today, day)
    if first == nil then
        return "late"
    elseif table.getn(Sims2Calendar.FreeTimes(slots, nil, first)) == 0 then
        return "full"
    end
    return nil
end

function Sims2Calendar.BookBlockedBy(day, hasEvent, hasVacation)
    if day.offset < 0 then
        return "past"
    elseif hasVacation then
        return "vacation"
    elseif hasEvent then
        return "event"
    elseif not Sims2Calendar.HasVacationHood() then
        return "noDestination"
    end
    return nil
end

function Sims2Calendar.ShowBlockedTip(view, name, reasons, blocked)
    for reason in pairs(reasons) do
        view:Show(name .. reason, reason == blocked)
    end
end

function Sims2Calendar.EventInfo(event)
    if event.honeymoon then
        return "Honeymoon Booked"
    end
    if (Sims2Calendar.TypeInfo(event.type) or {}).noGuests then
        return "Everyone Invited"
    end
    local count = table.getn(event.guests or {})
    return count .. (count == 1 and " Guest Invited" or " Guests Invited")
end

function Sims2Calendar.ShowEventCard(view, index, event, canCancel)
    local suffix = "_" .. index
    local thumbnailGuid = nil
    if event and event.ongoing then
        local party = event.party
        view:Text("eventTitleWide" .. suffix, Sims2Calendar.CardName(party.type) .. " - " .. Sims2Calendar.PartyPhase(party))
        view:Text("eventHostName" .. suffix, party.hostName and ("Thrown by " .. party.hostName) or "")
        view:Text("eventStart" .. suffix, Sims2Calendar.PartyStatusText(party))
        thumbnailGuid = party.host and Sims2Calendar.SimGuid(party.host)
    elseif event then
        view:Text("eventTitle" .. suffix, Sims2Calendar.CardName(event.type))
        local line = event.hostName and ("Thrown by " .. event.hostName) or ""
        local pictured = event.host
        if event.celebrant then
            pictured = event.celebrant
            line = Sims2Calendar.CelebrantLine(event)
        end
        view:Text("eventHostName" .. suffix, line)
        view:Text("eventStart" .. suffix, "Starts at " .. Sims2Calendar.HourText(event.hour, event.minute))
        view:Text("eventInfo" .. suffix, Sims2Calendar.EventInfo(event))
        thumbnailGuid = pictured and Sims2Calendar.SimGuid(pictured)
    end
    if thumbnailGuid then
        view:Thumbnail("eventHost" .. suffix, thumbnailGuid)
    end
    local icon = event and (Sims2Calendar.TypeInfo(event.type) or {}).icon
    for kind = 2, 4 do
        view:Show("eventIcon_" .. kind .. suffix, icon == kind)
    end
    view:Show("eventIcon_party" .. suffix, event ~= nil and icon == nil)
    view:Show("eventTitle" .. suffix, event ~= nil and not event.ongoing)
    view:Show("eventTitleWide" .. suffix, event ~= nil and event.ongoing == true)
    view:Show("eventHost" .. suffix, thumbnailGuid ~= nil)
    view:Show("eventHostBack" .. suffix, thumbnailGuid ~= nil)
    view:Show("eventHostName" .. suffix, event ~= nil)
    view:Show("eventStart" .. suffix, event ~= nil)
    view:Show("eventInfo" .. suffix, event ~= nil and not event.ongoing)
    view:Show("cancelEvent" .. suffix, event ~= nil and not event.ongoing and canCancel)
end

function Sims2Calendar.AddPanel(view, today, events, vacations, day)
    local cards = {}
    local ongoing = nil
    if day.offset == 0 then
        local ok, party = pcall(Sims2Calendar.OngoingParty)
        ongoing = ok and party or nil
    end
    if ongoing then
        table.insert(cards, { type = ongoing.type, host = ongoing.host, hostName = ongoing.hostName, ongoing = true,
            party = ongoing })
    end
    local dayEvents = Sims2Calendar.EventsOnDay(events, today.family, day.dayNumber)
    for index = 1, table.getn(dayEvents) do
        table.insert(cards, dayEvents[index])
    end
    local slots = Sims2Calendar.DaySlots(today, day, events, ongoing)
    local blocked = Sims2Calendar.PlanBlockedBy(today, day, slots,
        Sims2Calendar.VacationOnDay(vacations, day.dayNumber) ~= nil)
    view:Show("plan", blocked == nil)
    view:Show("planDisabled", blocked ~= nil)
    Sims2Calendar.ShowBlockedTip(view, "planBlocked_", Sims2Calendar.PlanBlocked, blocked)

    for index = 1, Sims2Calendar.EventCards do
        Sims2Calendar.ShowEventCard(view, index, cards[index], day.offset >= 0)
    end
    Sims2Calendar.shownCards = cards
    return math.min(table.getn(cards), Sims2Calendar.EventCards)
end

-- Left Vacation panel
function Sims2Calendar.AddVacationPanel(view, today, events, vacations, day)
    local vacation = Sims2Calendar.VacationOnDay(vacations, day.dayNumber)
    local hoodType = vacation and Sims2Calendar.VacationHoodType(vacation.hood)
    local destination = hoodType and Sims2Calendar.VacationDestinations[hoodType]

    -- left vacation panel when a vacation is booked.
    if vacation then
        view:Text("vacationTitle", destination and (destination.name .. " Vacation") or "Vacation")
        view:Text("vacationBookerName", "Booked by " .. (vacation.bookerName or "your Sim") ..
            (vacation.fromPhone and " (phone)" or ""))
        view:Text("vacationPlace", "At " .. Sims2Calendar.VacationLotName(vacation))
        view:Text("vacationLength", "Duration: " .. vacation.length .. (vacation.length == 1 and " Day" or " Days"))
        view:Text("vacationStart", "Leaves at " .. Sims2Calendar.HourText(Sims2Calendar.VacationStartHour, 0))
    end
    view:Show("vacationDest_0", vacation ~= nil and destination == nil)
    for type in pairs(Sims2Calendar.VacationDestinations) do
        view:Show("vacationDest_" .. type, destination ~= nil and type == hoodType)
    end
    local blocked = Sims2Calendar.BookBlockedBy(day, Sims2Calendar.EventOnDay(events, today.family, day.dayNumber) ~= nil,
        vacation ~= nil) -- check for when the vacation button is enabled, when there is no existing vacation or no events on that day.
    view:Show("vacation", blocked == nil)
    view:Show("vacationDisabled", blocked ~= nil)
    Sims2Calendar.ShowBlockedTip(view, "bookBlocked_", Sims2Calendar.BookBlocked, blocked)
    view:Show("cancelVacation", vacation ~= nil and not vacation.fromPhone and day.offset > 0)
    return vacation ~= nil
end

function Sims2Calendar.ShowWeather(view, day, row, column)
    local weather, forecast = nil, nil
    if day.offset == 0 then
        weather = Sims2Calendar.ReadWeather()
    elseif day.offset > 0 and Sims2Calendar.calendarForecast then
        forecast = Sims2Calendar.calendarForecast[day.offset]
    end
    local icon = nil
    if forecast then
        icon = Sims2Calendar.WeatherIcon(Sims2Calendar.ForecastWeather(forecast))
    else
        icon = Sims2Calendar.WeatherIcon(weather)
    end
    for name in pairs(Sims2Calendar.WeatherHeaderImages) do
        view:Show(Sims2Calendar.CellName("weather_" .. name, row, column), name == icon)
    end
    for _, kind in pairs(Sims2Calendar.WeatherKinds) do
        view:Show(Sims2Calendar.CellName("weatherTip" .. kind, row, column), weather ~= nil and kind == weather.kind)
    end
    view:Show(Sims2Calendar.CellName("weatherForecastTip", row, column), forecast ~= nil)
    return icon ~= nil
end

function Sims2Calendar.ShowHeaderWeather(view, day)
    local weather = nil
    local forecast = nil
    if day.offset == 0 then
        weather = Sims2Calendar.ReadWeather()
    elseif day.offset > 0 and Sims2Calendar.calendarForecast then
        forecast = Sims2Calendar.calendarForecast[day.offset]
    end
    local icon = Sims2Calendar.WeatherIcon(weather)
    local text = weather and Sims2Calendar.WeatherName(weather) or ""
    if forecast then
        icon = Sims2Calendar.WeatherIcon(Sims2Calendar.ForecastWeather(forecast))
        text = Sims2Calendar.ForecastText(forecast)
    end
    if weather then
        local ok, state = pcall(Sims2Calendar.ReadWeatherState)
        local untilMinute = ok and state and Sims2Calendar.CurrentWeatherUntil(state)
        if untilMinute then
            text = text .. " until " .. Sims2Calendar.ClockText(untilMinute)
        end
    end
    local box = Sims2Calendar.headerWeatherBox
    local iconLeft = box and box.iconLeft
    if box then
        local total = box.size + box.gap + string.len(text) * Sims2Calendar.HeaderCharWidth
        iconLeft = math.max(math.min(box.center - math.floor(total / 2), box.right - total), box.left)
    end
    for name in pairs(Sims2Calendar.WeatherHeaderImages) do
        view:Show("headerWeather_" .. name, name == icon)
        if box then
            view:Area("headerWeather_" .. name, iconLeft, box.top, box.size, box.size)
        end
    end
    if box then
        local textLeft = iconLeft + box.size + box.gap
        view:Area("headerWeatherText", textLeft, box.top, box.right - textLeft, box.size)
    end
    view:Text("headerWeatherText", text)
    return weather ~= nil or forecast ~= nil
end

function Sims2Calendar.ShowTemperature(view, day)
    local current = nil
    local predicted = nil
    if day.offset == 0 then
        local temperature = Sims2Calendar.CurrentTemperature()
        if temperature then
            current = Sims2Calendar.TemperatureBand(temperature)
        end
    elseif day.offset > 0 and Sims2Calendar.calendarForecast and Sims2Calendar.calendarForecast[day.offset] then
        predicted = Sims2Calendar.calendarForecast[day.offset].temperatureBand
    end
    local ranges = Sims2Calendar.TemperatureRanges
    for index = 1, table.getn(ranges) do
        view:Show("headerTemperature_" .. index, index == current or index == predicted)
        view:Show("headerTemperatureTip_" .. index, index == current)
        view:Show("headerTemperatureForecastTip_" .. index, index == predicted)
    end
end

function Sims2Calendar.ShowDayIcons(view, rows, row, column)
    local variants = Sims2Calendar.dayIconVariants or {}
    local slots = Sims2Calendar.dayIconSlots or 0
    local present = {}
    for entry = 1, table.getn(rows) do
        for item = 1, table.getn(rows[entry].items) do
            present[Sims2Calendar.DayIconKind(rows[entry].items[item])] = true
        end
    end
    local order = {}
    for variant = 1, table.getn(variants) do
        if present[variants[variant].icon] then
            table.insert(order, variant)
        end
    end
    for slot = 0, slots - 1 do
        for variant = 1, table.getn(variants) do
            view:Show(Sims2Calendar.DayIconName(slot, variant, row, column), order[slot + 1] == variant)
            view:Show(Sims2Calendar.DayTipName(slot, variant, row, column), order[slot + 1] == variant)
        end
    end
end

function Sims2Calendar.ShiftRowIcon(view, name, shift)
    local area = Sims2Calendar.rowIconAreas[name]
    if area then
        view:Area(name, area[1], area[2] + shift, area[3], area[4])
    end
end

function Sims2Calendar.ShowRowIcons(view, index, items, low)
    local variants = Sims2Calendar.rowIconVariants or {}
    local order = {}
    local labels = {}
    for item = 1, table.getn(items) do
        for variant = 1, table.getn(variants) do
            if variants[variant].icon == items[item].icon then
                table.insert(order, variant)
                table.insert(labels, items[item].kind == "work" and "C" or "S")
            end
        end
    end
    local count = math.min(table.getn(order), Sims2Calendar.RowIconSlots)
    local shift = 0
    if low then
        shift = math.floor(Sims2Calendar.SideExtraHeight / 2)
    end
    for slot = 0, Sims2Calendar.RowIconSlots - 1 do
        local prefix = ""
        if low and labels[count - slot] then
            prefix = "(" .. labels[count - slot] .. ") "
        end
        for variant = 1, table.getn(variants) do
            local name = Sims2Calendar.RowIconName(index, slot, variant)
            local shown = order[count - slot] == variant
            view:Show(name, shown)
            if shown then
                Sims2Calendar.ShiftRowIcon(view, name, shift)
            end
            if variants[variant].tip then
                view:Show(name .. "Tip", shown)
                if shown then
                    view:Tip(name .. "Tip", prefix .. variants[variant].tip)
                    Sims2Calendar.ShiftRowIcon(view, name .. "Tip", shift)
                end
            end
        end
    end
end

function Sims2Calendar.SideLines(rows)
    local lines = {}
    local work = Sims2Calendar.WorkAndSchool(rows)
    if table.getn(work) > 0 then
        table.insert(lines, { head = "work", title = "Work / School" })
        for index = 1, table.getn(work) do
            table.insert(lines, { entry = work[index], icons = true })
        end
    end
    local birthdays = Sims2Calendar.BirthdaysOnly(rows)
    if table.getn(birthdays) > 0 then
        table.insert(lines, { head = "birthday", title = "Birthdays" })
        if Sims2Calendar.CompactBirthdays() then
            local slots = Sims2Calendar.faceSlots or 1
            local faces = nil
            for index = 1, table.getn(birthdays) do
                if not faces or table.getn(faces) >= slots then
                    faces = {}
                    table.insert(lines, { faces = faces })
                end
                table.insert(faces, birthdays[index])
            end
        else
            for index = 1, table.getn(birthdays) do
                table.insert(lines, { entry = birthdays[index] })
            end
        end
    end
    return lines
end

function Sims2Calendar.SideTexts(entry)
    local school, work = {}, {}
    for item = 1, table.getn(entry.items) do
        if entry.items[item].kind == "work" then
            table.insert(work, entry.items[item].text)
        else
            table.insert(school, entry.items[item].text)
        end
    end
    if table.getn(school) > 0 and table.getn(work) > 0 then
        return "(S) " .. table.concat(school, ", "), "(C) " .. table.concat(work, ", ")
    end
    local texts = {}
    for item = 1, table.getn(entry.items) do
        table.insert(texts, entry.items[item].text)
    end
    return table.concat(texts, ", "), nil
end

function Sims2Calendar.SideLineHeight(line)
    if line.entry then
        local first, second = Sims2Calendar.SideTexts(line.entry)
        if second then
            return Sims2Calendar.SideHeadHeight + Sims2Calendar.SideExtraHeight
        end
    end
    return Sims2Calendar.SideHeadHeight
end

function Sims2Calendar.ShowSideLine(view, index, line)
    local head = line and line.head
    local entry = line and line.entry
    view:Show("sideLine_" .. index, line ~= nil)
    view:Show("sideHeadWork_" .. index, head == "work")
    view:Show("sideHeadBirthday_" .. index, head == "birthday")
    view:Text("sideHeadTitle_" .. index, head and line.title or "")
    view:Show("sideHeadTitle_" .. index, head ~= nil)
    view:Show("sideHeadLine_" .. index, head ~= nil)
    local second = nil
    if entry then
        local first
        first, second = Sims2Calendar.SideTexts(entry)
        view:Text("scheduleName_" .. index, entry.sim.name)
        view:Text("scheduleText_" .. index, first)
        view:Text("scheduleText2_" .. index, second or "")
        if entry.sim.guid then
            view:Thumbnail("scheduleSim_" .. index, entry.sim.guid)
        end
    else
        view:Text("scheduleName_" .. index, "")
        view:Text("scheduleText_" .. index, "")
    end
    view:Show("scheduleSim_" .. index, entry ~= nil and entry.sim.guid ~= nil)
    view:Show("scheduleSimBack_" .. index, entry ~= nil and entry.sim.guid ~= nil)
    local simShift = second and math.floor(Sims2Calendar.SideExtraHeight / 2) or 0
    local simTop = Sims2Calendar.SideLineTop + simShift
    view:Area("scheduleSimBack_" .. index, 6, simTop - 2, 38, 38)
    view:Area("scheduleSim_" .. index, 8, simTop, 34, 34)
    view:Show("scheduleName_" .. index, entry ~= nil)
    view:Show("scheduleText_" .. index, entry ~= nil)
    view:Show("scheduleText2_" .. index, second ~= nil)
    view:Height("sideLine_" .. index, line and Sims2Calendar.SideLineHeight(line) or Sims2Calendar.SideHeadHeight)
    Sims2Calendar.ShowRowIcons(view, index, entry and line.icons and entry.items or {}, second ~= nil)
    local faces = line and line.faces
    for slot = 1, Sims2Calendar.faceSlots or 0 do
        local face = Sims2Calendar.FaceName(index, slot)
        local sim = faces and faces[slot] and faces[slot].sim
        local shown = sim ~= nil and sim.guid ~= nil
        if shown then
            view:Thumbnail(face, sim.guid)
        end
        view:Show(face, shown)
        view:Show(face .. "Back", shown)
        if shown then
            view:Tip(face .. "Tip", Sims2Calendar.Tooltip(sim.name, Sims2Calendar.GrowsUpText(sim)))
        end
        view:Show(face .. "Tip", shown)
    end
end

function Sims2Calendar.SideFit(entries, offset)
    local space = Sims2Calendar.sideHeight or 0
    local used = 0
    local count = 0
    for index = offset + 1, table.getn(entries) do
        if used + (entries[index].need or entries[index].height) > space then
            break
        end
        used = used + entries[index].height + Sims2Calendar.SideGap
        count = count + 1
    end
    return count
end

function Sims2Calendar.SideMaxOffset(entries)
    local total = table.getn(entries)
    for offset = 0, total do
        if offset + Sims2Calendar.SideFit(entries, offset) >= total then
            return offset
        end
    end
    return total
end

function Sims2Calendar.ShowSideEntries(view, entries, offset)
    offset = math.max(0, math.min(offset or 0, Sims2Calendar.SideMaxOffset(entries)))
    local slot = 0
    local plan = false
    local cards = {}
    local vacation = false
    local vacationCard = false;
    for index = offset + 1, offset + Sims2Calendar.SideFit(entries, offset) do
        local entry = entries[index]
        if entry.line and slot < (Sims2Calendar.sideLineCount or 0) then
            slot = slot + 1
            Sims2Calendar.ShowSideLine(view, slot, entry.line)
        elseif entry.plan then
            plan = true
        elseif entry.vacation then
            vacation = true
        elseif entry.event then
            cards[entry.event] = true
        elseif entry.vacationCard then
            vacationCard = true
        end
    end
    for index = slot + 1, Sims2Calendar.sideLineCount or 0 do
        Sims2Calendar.ShowSideLine(view, index, nil)
    end
    view:Show("planGroup", plan)
    view:Show("vacationGroup", vacation)
    for index = 1, Sims2Calendar.EventCards do
        view:Show("eventCard_" .. index, cards[index] == true)
    end
    view:Show("vacationCard", vacationCard)
end

function Sims2Calendar.SidePanel(view, rows, eventCards, hasVacation)
    local entries = {}
    local lines = Sims2Calendar.SideLines(rows)
    for index = 1, table.getn(lines) do
        table.insert(entries, { line = lines[index], height = Sims2Calendar.SideLineHeight(lines[index]) })
    end
    table.insert(entries, { plan = true, height = Sims2Calendar.PlanHeight })

    for index = 1, eventCards do
        table.insert(entries, { event = index, height = Sims2Calendar.EventHeight, need = Sims2Calendar.eventNeed })
    end
    table.insert(entries, { vacation = true, height = Sims2Calendar.PlanHeight })
    if hasVacation then
        table.insert(entries,
            { vacationCard = true, height = Sims2Calendar.VacationCardHeight, need = Sims2Calendar.VacationCardHeight })
    end
    Sims2Calendar.sideEntries = entries
    Sims2Calendar.ShowSideEntries(view, entries, 0)
    local maxOffset = Sims2Calendar.SideMaxOffset(entries)
    if maxOffset > 0 then
        local shown = Sims2Calendar.SideFit(entries, 0)
        view:Scroll("sideScroll", maxOffset + shown, shown, 0)
    end
    view:Show("sideScroll", maxOffset > 0)
end

function Sims2Calendar.ConfirmCancel(event, day)
    return Sims2UI.Confirm("Cancel Event", "Are you sure you want to cancel " .. Sims2Calendar.EventName(event) ..
        " on " .. Sims2Calendar.DayName(day) .. "?")
end

function Sims2Calendar.BuildCalendarView(today, events, vacations, selected, party)
    local view = Sims2Calendar.NewView()
    local ok, sims = pcall(Sims2Calendar.ScheduleSims, today)
    if not ok then
        sims = {}
    end

    view:Text("title", "Calendar")

    for column = 0, Sims2Calendar.WeekLength - 1 do
        view:Text("header_" .. column, Sims2Calendar.WeekdayShort[column])
    end

    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column = 0, Sims2Calendar.WeekLength - 1 do
            local day = Sims2Calendar.DayAt(today, Sims2Calendar.CellOffset(today, row, column))
            for index = 0, Sims2Calendar.SeasonCount - 1 do
                view:Show(Sims2Calendar.CellName("seasonIcon" .. index, row, column), day.season == index)
            end
            local weatherShown = Sims2Calendar.ShowWeather(view, day, row, column)
            local isSelected = row == selected.row and column == selected.column
            view:Show(Sims2Calendar.CellName("card", row, column), true)
            for ring = 0, Sims2Calendar.TodayRings - 1 do
                view:Show(Sims2Calendar.CellName("today" .. ring, row, column), day.offset == 0 and not isSelected)
            end
            view:Show(Sims2Calendar.CellName("selected", row, column), isSelected)

            local vacation = Sims2Calendar.VacationOnDay(vacations, day.dayNumber)
            Sims2Calendar.ShowDayIcons(view, Sims2Calendar.ScheduleOn(sims, day, today), row, column)

            local event = Sims2Calendar.EventOnDay(events, today.family, day.dayNumber)
            local label = ""
            if party and day.offset == 0 then
                label = "Event " .. Sims2Calendar.PartyPhase(party)
            end
            view:Text(Sims2Calendar.CellName("label", row, column), label)
            local upcoming = day.offset >= 0
            view:Show(Sims2Calendar.CellName("eventSmall", row, column), upcoming and event ~= nil)
            view:Show(Sims2Calendar.CellName("eventSmallTip", row, column), upcoming and event ~= nil)
            local vacationSlot = event and 1 or 0
            for slot = 0, 1 do
                local showVacation = upcoming and vacation ~= nil and slot == vacationSlot
                view:Show(Sims2Calendar.CellName("vacationSmall" .. slot, row, column), showVacation)
                view:Show(Sims2Calendar.CellName("vacationSmallTip" .. slot, row, column), showVacation)
            end
            local showStrip = upcoming and (weatherShown or event ~= nil or vacation ~= nil or label ~= "")
            for index = 0, Sims2Calendar.SeasonCount - 1 do
                view:Show(Sims2Calendar.CellName("strip" .. index, row, column), showStrip and day.season == index)
            end
        end
    end

    local selectedDay = Sims2Calendar.DayAt(today, Sims2Calendar.CellOffset(today, selected.row, selected.column))
    local weekdayText = Sims2Calendar.DayTitle(selectedDay)
    local seasonText = Sims2Calendar.SeasonNames[selectedDay.season] .. ", day " .. (selectedDay.position + 1) ..
        " of " .. selectedDay.length
    view:Text("weekday", weekdayText)
    view:Text("season", seasonText)
    view:Text("weekdayCentered", weekdayText)
    view:Text("seasonCentered", seasonText)
    for index = 0, Sims2Calendar.SeasonCount - 1 do
        view:Show("headerSeason_" .. index, selectedDay.season == index)
        view:Show("headerSeasonTip_" .. index, selectedDay.season == index)
    end
    local hasWeather = Sims2Calendar.ShowHeaderWeather(view, selectedDay)
    view:Show("weekday", hasWeather)
    view:Show("season", hasWeather)
    view:Show("weekdayCentered", not hasWeather)
    view:Show("seasonCentered", not hasWeather)
    Sims2Calendar.ShowTemperature(view, selectedDay)
    local eventCards = Sims2Calendar.AddPanel(view, today, events, vacations, selectedDay)
    local hasVacation = Sims2Calendar.AddVacationPanel(view, today, events, vacations, selectedDay)
    Sims2Calendar.SidePanel(view, Sims2Calendar.ScheduleOn(sims, selectedDay, today), eventCards, hasVacation)
    return view
end

function Sims2Calendar.CellFromButton(control)
    if type(control) ~= "string" then
        return nil
    end
    local _, _, row, column = string.find(control, "^day_(%d+)_(%d+)$")
    if not row then
        _, _, row, column = string.find(control, "^dayTip%d+_%d+_(%d+)_(%d+)$")
    end
    if not row then
        return nil
    end
    return tonumber(row), tonumber(column)
end

function Sims2Calendar.BookHoneymoonFor(today, event, selected)
    local started, problem = Sims2Calendar.BookVacation(event.host, function(booking)
        if booking then
            event.honeymoon = booking
            Sims2Calendar.AddEvent(today, event)
            Sims2Calendar.Notify("The honeymoon is booked. The shuttle will arrive after the wedding.")
        else
            Sims2Calendar.Notify("The honeymoon was not booked, but the wedding is still planned.")
        end
        Sims2Calendar.OpenCalendar(selected)
    end, true)
    if not started then
        Sims2Calendar.Notify("Could not book the honeymoon: " .. tostring(problem))
        Sims2Calendar.OpenCalendar(selected)
    end
end

function Sims2Calendar.PickGuestsFor(today, planned, selected)
    local event = planned.event
    local name = Sims2Calendar.TypeName(event.type)
    if (Sims2Calendar.TypeInfo(event.type) or {}).noGuests then
        event.guests = {}
        Sims2Calendar.AddEvent(today, event)
        Sims2Calendar.SafeSync()
        Sims2Calendar.Notify(name .. " thrown by " .. planned.hostName .. " planned for " ..
            Sims2Calendar.DayName(planned.day) .. " at " .. Sims2Calendar.HourText(event.hour, event.minute) ..
            ". Everyone in the building is invited.")
        Sims2Calendar.OpenCalendar(selected)
        return
    end
    local started, problem = Sims2Calendar.PickGuests(event.host, event.type, planned.sims, function(guests)
        if not guests then
            Sims2Calendar.Notify("No guests picked, the " .. name .. " was not planned.")
        elseif table.getn(guests) == 0 then
            Sims2Calendar.Notify("The " .. name .. " needs at least one guest, so it was not planned.")
        else
            event.guests = guests
            Sims2Calendar.AddEvent(today, event)
            Sims2Calendar.SafeSync()
            Sims2Calendar.Notify(name .. " thrown by " .. planned.hostName .. " planned for " ..
                Sims2Calendar.DayName(planned.day) .. " at " .. Sims2Calendar.HourText(event.hour, event.minute) ..
                " with " .. table.getn(guests) .. " guests.")
            if planned.honeymoon then
                Sims2Calendar.BookHoneymoonFor(today, event, selected)
                return
            end
        end
        Sims2Calendar.OpenCalendar(selected)
    end)
    if not started then
        Sims2Calendar.Notify("Could not open the guest list: " .. tostring(problem))
        Sims2Calendar.OpenCalendar(selected)
    end
end

function Sims2Calendar.CellFromWeatherTip(control)
    if type(control) ~= "string" then
        return nil
    end
    local _, _, row, column = string.find(control, "^weatherForecastTip_(%d+)_(%d+)$")
    if not row then
        _, _, row, column = string.find(control, "^weatherTip%d+_(%d+)_(%d+)$")
    end
    if not row then
        return nil
    end
    return tonumber(row), tonumber(column)
end

function Sims2Calendar.OpenHourlyWeather(today, day)
    local forecast = Sims2Calendar.calendarForecast
    local entry = forecast and forecast[day.offset]
    if not entry or day.offset < 0 then
        return
    end
    local summary = Sims2Calendar.ForecastText(entry)
    local summaryIcon = Sims2Calendar.WeatherIcon(Sims2Calendar.ForecastWeather(entry))
    local firstHour = 0
    local current = nil
    local temperature = nil
    if day.offset == 0 then
        firstHour = today.hour
        local degrees = Sims2Calendar.CurrentTemperature()
        if degrees then
            local band = Sims2Calendar.TemperatureBand(degrees)
            temperature = { band = band, text = Sims2Calendar.TemperatureRanges[band].name }
        end
        summary, summaryIcon = nil, nil
        local weather = Sims2Calendar.ReadWeather()
        if weather then
            local ok, state = pcall(Sims2Calendar.ReadWeatherState)
            local untilMinute = ok and state and Sims2Calendar.CurrentWeatherUntil(state)
            local untilText = "Now"
            if untilMinute then
                untilText = "Until " .. Sims2Calendar.ClockText(untilMinute)
            end
            current = { icon = Sims2Calendar.WeatherIcon(weather), lines = { Sims2Calendar.WeatherName(weather), "", untilText } }
        end
    end
    local paused = Sims2Calendar.PauseGame()
    local dayName = Sims2Calendar.DayTitle(day) .. ", " .. Sims2Calendar.SeasonNames[day.season] .. " day " .. (day.position + 1) .. " of " .. day.length
    local layout, pageIds = Sims2Calendar.BuildHourlyLayout(dayName, summary, summaryIcon, entry, firstHour, current,
        day.season, day.offset > 1, temperature)
    local page = 1
    local function ShowPage(window, newPage)
        local pages = table.getn(pageIds)
        if newPage < 1 or newPage > pages then
            return
        end
        for index = 1, table.getn(pageIds[page]) do
            Sims2UI.SetVisible(window, pageIds[page][index], false)
        end
        page = newPage
        for index = 1, table.getn(pageIds[page]) do
            Sims2UI.SetVisible(window, pageIds[page][index], true)
        end
        Sims2UI.SetVisible(window, "hourPrevious", page > 1)
        Sims2UI.SetVisible(window, "hourPreviousOff", page == 1)
        Sims2UI.SetVisible(window, "hourNext", page < pages)
        Sims2UI.SetVisible(window, "hourNextOff", page == pages)
    end
    local ok, problem = Sims2UI.Open(layout, {
        OnClick = function(window, control)
            local name = Sims2UI.ControlName(control)
            if name == "hourPrevious" then
                ShowPage(window, page - 1)
            elseif name == "hourNext" then
                ShowPage(window, page + 1)
            end
        end,
    })
    Sims2Calendar.ResumeGame(paused)
    if not ok then
        Sims2Calendar.Notify("The Weather Forecast window could not open: " .. tostring(problem))
    end
end

--- who is booking the vacation window
function Sims2Calendar.PickBooker(today, day)
    local sims = {}
    local names = {}
    local household = Sims2Calendar.HouseholdSims(today)
    for index = 1, table.getn(household) do
        local sim = household[index]
        if Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and type(sim.objectId) == "number" and
            sim.objectId > 0 and (day.offset > 0 or Sims2Calendar.IsHome(sim)) then
            table.insert(sims, sim)
            table.insert(names, sim.name)
        end
    end
    if table.getn(sims) == 0 then
        Sims2Calendar.Notify("Nobody at home is old enough to book a vacation.")
        return nil
    end
    if table.getn(sims) == 1 then
        return sims[1]
    end

    local selected = 1
    local booker = nil
    local function ShowSelected(window)
        local view = Sims2Calendar.NewView()
        for index = 1, table.getn(sims) do
            view:Show("hostCard_" .. index, index ~= selected)
            view:Show("hostSelected_" .. index, index == selected)
        end
        view:Apply(window)
    end

    local paused = Sims2Calendar.PauseGame()
    local ok, problem = Sims2UI.Open(Sims2Calendar.BuildBookerLayout(names), {
        OnOpen = function(window)
            local view = Sims2Calendar.NewView()
            view:Text("title", "Book vacation for " .. Sims2Calendar.DayName(day))
            for index = 1, table.getn(sims) do
                if sims[index].guid then
                    view:Thumbnail("hostThumbnail_" .. index, sims[index].guid)
                end
            end
            view:Apply(window)
            ShowSelected(window)
        end,
        OnClick = function(window, control)
            local _, _, index = string.find(tostring(control), "^host_(%d+)$")
            if index then
                selected = tonumber(index)
                ShowSelected(window)
            elseif control == "save" then
                booker = sims[selected]
                Sims2UI.Close(window)
            end
        end,
    })
    Sims2Calendar.ResumeGame(paused)
    if not ok then
        Sims2Calendar.Notify("The Book Vacation window could not open: " .. tostring(problem))
    end
    return booker
end

function Sims2Calendar.BookVacationFor(today, day, booker, selected)
    local started, problem = Sims2Calendar.BookVacation(booker.nid, function(booking)
        if booking then
            booking.dayNumber = day.dayNumber
            Sims2Calendar.AddVacation(today, booking)
            if day.offset == 0 then
                if Sims2Calendar.HandOverVacation(booking, 0, true) then
                    Sims2Calendar.Notify("Leaving for Vacation now")
                    return
                end
                Sims2Calendar.Notify("The vacation could not start now.")
            else
                Sims2Calendar.Notify(booker.name .. " booked a vacation for " .. Sims2Calendar.DayName(day) .. ".")
            end
        end
        Sims2Calendar.OpenCalendar(selected)
    end)
    if not started then
        Sims2Calendar.Notify("Could not book the vacation: " .. tostring(problem))
        Sims2Calendar.OpenCalendar(selected)
    end
end

function Sims2Calendar.CancelVacationFor(today, vacation, day, selected)
    local started, problem = Sims2Calendar.CancelVacation(today, vacation, function()
        Sims2Calendar.Notify("The vacation on " .. Sims2Calendar.DayName(day) .. " was cancelled and §" ..
            Sims2Calendar.VacationPrice(vacation) .. " was refunded.")
        Sims2Calendar.OpenCalendar(selected)
    end)
    if not started then
        Sims2Calendar.Notify("Could not cancel the vacation: " .. tostring(problem))
        Sims2Calendar.OpenCalendar(selected)
    end
end

function Sims2Calendar.OpenCalendar(selected)
    Sims2Calendar.SafeSync()
    local state = { selected = selected }
    local function TodayParty(quick)
        if not state.today then
            return nil
        end
        local found, party = pcall(Sims2Calendar.OngoingParty, quick)
        return found and party or nil
    end
    local function Refresh(window)
        state.today = Sims2Calendar.GetToday()
        state.events = Sims2Calendar.LoadEvents(state.today)
        state.vacations = Sims2Calendar.ShownVacations(state.today)
        if not state.selected then
            state.selected = { row = 0, column = state.today.weekday }
        end
        state.party = TodayParty()
        state.partyPhase = state.party and Sims2Calendar.PartyPhase(state.party)
        Sims2Calendar.BuildCalendarView(state.today, state.events, state.vacations, state.selected, state.party):Apply(
            window)
    end
    local function SelectedDay()
        return Sims2Calendar.DayAt(state.today,
            Sims2Calendar.CellOffset(state.today, state.selected.row, state.selected.column))
    end
    local function RefreshIfHourChanged(window)
        if state.today and Sims2Calendar.Global("Hour") == state.today.hour then
            return false
        end
        Refresh(window)
        return true
    end
    local function UpdateLive(window)
        if RefreshIfHourChanged(window) then
            if state.today.dayNumber ~= state.builtDay then
                Sims2Calendar.liveCalendar = nil
                Sims2UI.Close(window)
                Sims2Calendar.OpenCalendar(state.selected)
            end
            return
        end
        local party = TodayParty(true)
        local phase = party and Sims2Calendar.PartyPhase(party)
        if phase ~= state.partyPhase then
            Refresh(window)
        elseif party and SelectedDay().offset == 0 then
            if not Sims2UI.SetText(window, "eventStart_1", Sims2Calendar.PartyStatusText(party)) then
                Sims2Calendar.liveCalendar = nil
            end
        end
    end

    local hasToday, today = pcall(Sims2Calendar.GetToday)
    if not hasToday then
        today = nil
    end
    state.builtDay = today and today.dayNumber
    local found, sims = pcall(Sims2Calendar.ScheduleSims, today)
    local ok, problem = Sims2UI.Open(Sims2Calendar.BuildCalendarLayout(found and sims or {}, today), {
        OnOpen = function(window)
            Refresh(window)
            Sims2Calendar.liveCalendar = { window = window, update = UpdateLive }
        end,
        OnClose = function()
            Sims2Calendar.liveCalendar = nil
        end,
        OnChange = function(window, control, value)
            if control == "sideScroll" and Sims2Calendar.sideEntries then
                local view = Sims2Calendar.NewView()
                Sims2Calendar.ShowSideEntries(view, Sims2Calendar.sideEntries, value)
                view:Apply(window)
            end
        end,
        OnClick = function(window, control)
            local row, column = Sims2Calendar.CellFromButton(control)
            local weatherRow, weatherColumn = Sims2Calendar.CellFromWeatherTip(control)
            local _, _, cancelIndex = string.find(tostring(control), "^cancelEvent_(%d+)$")
            if weatherRow then
                Sims2Calendar.OpenHourlyWeather(state.today, Sims2Calendar.DayAt(state.today,
                    Sims2Calendar.CellOffset(state.today, weatherRow, weatherColumn)))
            elseif row then
                state.selected = { row = row, column = column }
                Refresh(window)
            elseif control == "plan" then
                RefreshIfHourChanged(window)
                local day = SelectedDay()
                local first = Sims2Calendar.FirstEventHour(state.today, day)
                local slots = Sims2Calendar.DaySlots(state.today, day, state.events, day.offset == 0 and state.party or nil)
                local planned = first and Sims2Calendar.AddEventFlow(state.today, day, first, slots)
                if planned then
                    Sims2UI.Close(window)
                    Sims2Calendar.PickGuestsFor(state.today, planned, state.selected)
                end
            elseif control == "vacation" then
                RefreshIfHourChanged(window)
                local day = SelectedDay()
                local booker = day.offset >= 0 and Sims2Calendar.PickBooker(state.today, day)
                if booker then
                    Sims2UI.Close(window)
                    Sims2Calendar.BookVacationFor(state.today, day, booker, state.selected)
                end
            elseif cancelIndex then
                local day = SelectedDay()
                local event = (Sims2Calendar.shownCards or {})[tonumber(cancelIndex)]
                if event and not event.ongoing and Sims2Calendar.ConfirmCancel(event, day) then
                    local text = Sims2Calendar.EventName(event) ..
                        " on " .. Sims2Calendar.DayName(day) .. " was cancelled."
                    Sims2UI.Close(window)
                    local started, problem = Sims2Calendar.DropEvent(state.today, event, function(extra)
                        Sims2Calendar.Notify(text .. extra)
                        Sims2Calendar.OpenCalendar(state.selected)
                    end)
                    if not started then
                        Sims2Calendar.Notify("Could not cancel the event: " .. tostring(problem))
                        Sims2Calendar.OpenCalendar(state.selected)
                    end
                end
            elseif control == "cancelVacation" then
                local day = SelectedDay()
                local vacation = Sims2Calendar.VacationOnDay(state.vacations, day.dayNumber)
                if vacation and not vacation.fromPhone and Sims2UI.Confirm("Cancel Vacation", "Are you sure you want to cancel the booked vacation on " ..
                        Sims2Calendar.DayName(day) .. "?") then
                    Sims2UI.Close(window)
                    Sims2Calendar.CancelVacationFor(state.today, vacation, day, state.selected)
                end
            end
        end,
    })
    if not ok then
        Sims2Calendar.Notify("The calendar window could not open: " .. tostring(problem))
    end
end
