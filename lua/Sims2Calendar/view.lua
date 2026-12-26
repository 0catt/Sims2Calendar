Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.WeeksShown = 4

function Sims2Calendar.CellName(kind, row, column)
    return kind .. "_" .. row .. "_" .. column
end

function Sims2Calendar.CelebrantLine(event)
    local ids = event.celebrants or { event.celebrant }
    local count = table.getn(ids)
    local first = event.celebrantName or "?"
    local hostIsOnly = count == 1 and event.hostName == event.celebrantName
    local function Line(id, values)
        values.first = first
        if event.hostName and not hostIsOnly then
            values.host = event.hostName
            return Sims2Calendar.T(id .. ".by", values)
        end
        return Sims2Calendar.T(id, values)
    end
    if count <= 1 then
        return Line("celebrant.one", {})
    end
    if count == 2 then
        local line = Line("celebrant.two", { second = Sims2Calendar.SimName(ids[2]) })
        if string.len(line) <= (Sims2Calendar.eventLineChars or 40) then
            return line
        end
        return Line("celebrant.oneOther", {})
    end
    return Line("celebrant.others", { count = count - 1 })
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
    return Sims2Calendar.Mode().CellOffset(today, row, column)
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
        return Sims2Calendar.T("side.honeymoonBooked")
    end
    if (Sims2Calendar.TypeInfo(event.type) or {}).noGuests then
        return Sims2Calendar.T("side.everyoneInvited")
    end
    return Sims2Calendar.TCount("side.guestsInvited", table.getn(event.guests or {}))
end

function Sims2Calendar.ShowEventCard(view, index, event, canCancel)
    local suffix = "_" .. index
    local thumbnailGuid = nil
    if event and event.ongoing then
        local party = event.party
        view:Text("eventTitleWide" .. suffix, Sims2Calendar.CardName(party.type) .. " - " .. Sims2Calendar.PartyPhase(party))
        view:Text("eventHostName" .. suffix, party.hostName and Sims2Calendar.T("side.thrownBy", { host = party.hostName }) or "")
        view:Text("eventStart" .. suffix, Sims2Calendar.PartyStatusText(party))
        thumbnailGuid = party.host and Sims2Calendar.SimGuid(party.host)
    elseif event then
        view:Text("eventTitle" .. suffix, Sims2Calendar.CardName(event.type))
        local line = event.hostName and Sims2Calendar.T("side.thrownBy", { host = event.hostName }) or ""
        local pictured = event.host
        if event.celebrant then
            pictured = event.celebrant
            line = Sims2Calendar.CelebrantLine(event)
        end
        view:Text("eventHostName" .. suffix, line)
        view:Text("eventStart" .. suffix, Sims2Calendar.T("side.startsAt", { time = Sims2Calendar.HourText(event.hour, event.minute) }))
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
        view:Text("vacationTitle", destination and Sims2Calendar.T("vacation.cardTitle",
            { place = Sims2Calendar.VacationPlaceName(destination) }) or Sims2Calendar.T("vacation.card"))
        view:Text("vacationBookerName", Sims2Calendar.T(vacation.fromPhone and "vacation.bookedByPhone" or "vacation.bookedBy",
            { name = vacation.bookerName or Sims2Calendar.T("vacation.yourSim") }))
        view:Text("vacationPlace", Sims2Calendar.T("vacation.at", { lot = Sims2Calendar.VacationLotName(vacation) }))
        view:Text("vacationLength", Sims2Calendar.TCount("vacation.duration", vacation.length))
        view:Text("vacationStart", Sims2Calendar.T("vacation.leavesAt",
            { time = Sims2Calendar.HourText(Sims2Calendar.VacationStartHour, 0) }))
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
            text = Sims2Calendar.T("weather.until", { weather = text, time = Sims2Calendar.ClockText(untilMinute) })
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

function Sims2Calendar.ShowRowIcons(view, index, items, low, shift)
    local variants = Sims2Calendar.rowIconVariants or {}
    local order = {}
    local labels = {}
    for item = 1, table.getn(items) do
        for variant = 1, table.getn(variants) do
            if variants[variant].icon == items[item].icon then
                table.insert(order, variant)
                local label = items[item].label
                if not label then
                    label = items[item].kind == "work" and Sims2Calendar.T("tip.careerShort") or Sims2Calendar.T("tip.schoolShort")
                end
                table.insert(labels, label)
            end
        end
    end
    local count = math.min(table.getn(order), Sims2Calendar.RowIconSlots)
    if not shift then
        shift = low and math.floor(Sims2Calendar.SideExtraHeight / 2) or 0
    end
    for slot = 0, Sims2Calendar.RowIconSlots - 1 do
        local prefix = ""
        if low and labels[count - slot] and labels[count - slot] ~= "" then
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
        table.insert(lines, { head = "work", title = Sims2Calendar.T("side.workSchool") })
        for index = 1, table.getn(work) do
            table.insert(lines, { entry = work[index], icons = true })
        end
    end
    local birthdays = Sims2Calendar.BirthdaysOnly(rows)
    if table.getn(birthdays) > 0 then
        table.insert(lines, { head = "birthday", title = Sims2Calendar.T("side.birthdays") })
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

function Sims2Calendar.LineTexts(line)
    if line.texts then
        return line.texts
    end
    local first, second = Sims2Calendar.SideTexts(line.entry)
    local texts = { first }
    if second then
        table.insert(texts, second)
    end
    return texts
end

function Sims2Calendar.ExtraTextHeight(count)
    if count <= 1 then
        return 0
    end
    return Sims2Calendar.SideExtraHeight + (count - 2) * (Sims2Calendar.SideExtraHeight + 2)
end

function Sims2Calendar.SideLineHeight(line)
    if line.entry then
        return Sims2Calendar.SideHeadHeight + Sims2Calendar.ExtraTextHeight(table.getn(Sims2Calendar.LineTexts(line)))
    end
    return Sims2Calendar.SideHeadHeight
end

function Sims2Calendar.ShowSideLine(view, index, line)
    local head = line and line.head
    local entry = line and line.entry
    view:Show("sideLine_" .. index, line ~= nil)
    view:Show("sideHeadWork_" .. index, head == "work")
    view:Show("sideHeadBirthday_" .. index, head == "birthday")
    view:Show("sideHeadSchool_" .. index, head == "school")
    view:Text("sideHeadTitle_" .. index, head and line.title or "")
    view:Show("sideHeadTitle_" .. index, head ~= nil)
    view:Show("sideHeadLine_" .. index, head ~= nil)
    local texts = entry and Sims2Calendar.LineTexts(line) or {}
    local count = table.getn(texts)
    view:Text("scheduleText_" .. index, texts[1] or "")
    for number = 2, Sims2Calendar.SideTextLines do
        view:Text("scheduleText" .. number .. "_" .. index, texts[number] or "")
        view:Show("scheduleText" .. number .. "_" .. index, texts[number] ~= nil)
    end
    if entry then
        view:Text("scheduleName_" .. index, entry.sim.name)
        if entry.sim.guid then
            view:Thumbnail("scheduleSim_" .. index, entry.sim.guid)
        end
    else
        view:Text("scheduleName_" .. index, "")
    end
    view:Show("scheduleSim_" .. index, entry ~= nil and entry.sim.guid ~= nil)
    view:Show("scheduleSimBack_" .. index, entry ~= nil and entry.sim.guid ~= nil)
    local simShift = math.floor(Sims2Calendar.ExtraTextHeight(count) / 2)
    local simTop = Sims2Calendar.SideLineTop + simShift
    view:Area("scheduleSimBack_" .. index, 6, simTop - 2, 38, 38)
    view:Area("scheduleSim_" .. index, 8, simTop, 34, 34)
    view:Show("scheduleName_" .. index, entry ~= nil)
    view:Show("scheduleText_" .. index, entry ~= nil)
    local height = line and Sims2Calendar.SideLineHeight(line) or Sims2Calendar.SideHeadHeight
    view:Height("sideLine_" .. index, height)
    local selectable = line ~= nil and line.select ~= nil
    local width = Sims2Calendar.sideLineWidth or 0
    view:Show("sideLineButton_" .. index, selectable)
    view:Area("sideLineButton_" .. index, 0, 0, width, height)
    view:Show("sideLineSelected_" .. index, selectable and line.selected == true)
    local outset = Sims2Calendar.SideSelectedOutset
    view:Area("sideLineSelected_" .. index, -outset, -outset, width + outset * 2, height + outset * 2)
    Sims2Calendar.sideLineSelect = Sims2Calendar.sideLineSelect or {}
    Sims2Calendar.sideLineSelect[index] = selectable and line.select or nil
    Sims2Calendar.ShowRowIcons(view, index, entry and line.icons and entry.items or {}, count > 1, simShift)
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
            view:Tip(face .. "Tip", faces[slot].tip or Sims2Calendar.Tooltip(sim.name, Sims2Calendar.GrowsUpText(sim)))
        end
        view:Show(face .. "Tip", shown)
        local selectable = shown and faces[slot].select ~= nil
        view:Show(face .. "Selected", selectable and faces[slot].selected == true)
        Sims2Calendar.faceSelect = Sims2Calendar.faceSelect or {}
        Sims2Calendar.faceSelect[face .. "Tip"] = selectable and faces[slot].select or nil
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

function Sims2Calendar.SidePanel(view, rows, eventCards, hasVacation, extraLines)
    local entries = {}
    local lines = Sims2Calendar.SideLines(rows)
    for index = table.getn(extraLines or {}), 1, -1 do
        table.insert(lines, 1, extraLines[index])
    end
    for index = 1, table.getn(lines) do
        table.insert(entries, { line = lines[index], height = Sims2Calendar.SideLineHeight(lines[index]) })
    end
    table.insert(entries, { plan = true, height = Sims2Calendar.PlanHeight })

    for index = 1, eventCards do
        table.insert(entries, { event = index, height = Sims2Calendar.EventCardHeight(index),
            need = Sims2Calendar.eventNeed - (Sims2Calendar.EventHeight - Sims2Calendar.EventCardHeight(index)) })
    end
    if Sims2Calendar.Mode().CanBookVacation() then
        table.insert(entries, { vacation = true, height = Sims2Calendar.PlanHeight })
    end
    if hasVacation then
        table.insert(entries,
            { vacationCard = true, height = Sims2Calendar.VacationCardHeight, need = Sims2Calendar.VacationCardHeight })
    end
    Sims2Calendar.sideEntries = entries
    local maxOffset = Sims2Calendar.SideMaxOffset(entries)
    local offset = 0
    if Sims2Calendar.keepSideScroll then
        offset = math.min(Sims2Calendar.sideOffset or 0, maxOffset)
    end
    Sims2Calendar.keepSideScroll = nil
    Sims2Calendar.sideOffset = offset
    Sims2Calendar.ShowSideEntries(view, entries, offset)
    if maxOffset > 0 then
        local shown = Sims2Calendar.SideFit(entries, 0)
        view:Scroll("sideScroll", maxOffset + shown, shown, offset)
    end
    view:Show("sideScroll", maxOffset > 0)
end

function Sims2Calendar.ConfirmCancel(event, day)
    return Sims2UI.Confirm(Sims2Calendar.T("confirm.cancelEventTitle"), Sims2Calendar.T("confirm.cancelEvent",
        { event = Sims2Calendar.EventName(event), day = Sims2Calendar.DayName(day) }))
end

function Sims2Calendar.BuildCalendarView(today, events, vacations, selected, party)
    local view = Sims2Calendar.NewView()
    local ok, sims = pcall(Sims2Calendar.ScheduleSims, today)
    if not ok then
        sims = {}
    end

    local mode = Sims2Calendar.Mode()
    view:Text("title", mode.Title())
    mode.ShowHeaders(view)

    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column = 0, mode.Columns() - 1 do
            if mode.HasCell(row, column) then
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
                local label = mode.CardLabel(row, column)
                if party and day.offset == 0 then
                    label = Sims2Calendar.T("day.eventPhase", { phase = Sims2Calendar.PartyPhase(party) })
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
                local showStrip = upcoming and (weatherShown or event ~= nil or vacation ~= nil or (party and day.offset == 0))
                for index = 0, Sims2Calendar.SeasonCount - 1 do
                    view:Show(Sims2Calendar.CellName("strip" .. index, row, column), showStrip and day.season == index)
                end
            end
        end
    end

    local selectedDay = Sims2Calendar.DayAt(today, Sims2Calendar.CellOffset(today, selected.row, selected.column))
    local weekdayText = mode.DayTitle(selected.row, selected.column, selectedDay)
    local seasonText = Sims2Calendar.T("day.seasonDay", { season = Sims2Calendar.SeasonName(selectedDay.season),
        day = selectedDay.position + 1, length = selectedDay.length })
    view:Text("weekday", weekdayText)
    view:Text("season", seasonText)
    view:Text("weekdayCentered", weekdayText)
    view:Text("seasonCentered", seasonText)
    for index = 0, Sims2Calendar.SeasonCount - 1 do
        view:Show("headerSeason_" .. index, selectedDay.season == index)
        view:Show("headerSeasonTip_" .. index, selectedDay.season == index)
        view:Show("sideCard_" .. index, selectedDay.season == index)
        view:Show("sideSeasonIcon_" .. index, selectedDay.season == index)
    end
    local hasWeather = Sims2Calendar.ShowHeaderWeather(view, selectedDay)
    view:Show("weekday", hasWeather)
    view:Show("season", hasWeather)
    view:Show("weekdayCentered", not hasWeather)
    view:Show("seasonCentered", not hasWeather)
    Sims2Calendar.ShowTemperature(view, selectedDay)
    local eventCards = Sims2Calendar.AddPanel(view, today, events, vacations, selectedDay)
    local hasVacation = Sims2Calendar.AddVacationPanel(view, today, events, vacations, selectedDay)
    Sims2Calendar.SidePanel(view, Sims2Calendar.ScheduleOn(sims, selectedDay, today), eventCards, hasVacation,
        mode.SideLines(selected.row, selected.column, sims))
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
            Sims2Calendar.Notify(Sims2Calendar.T("notify.honeymoonBooked"))
        else
            Sims2Calendar.Notify(Sims2Calendar.T("notify.honeymoonNotBooked"))
        end
        Sims2Calendar.OpenCalendar(selected)
    end, true)
    if not started then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.honeymoonFailed", { problem = tostring(problem) }))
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
        Sims2Calendar.Notify(Sims2Calendar.T("notify.plannedEveryone", { event = name, host = planned.hostName,
            day = Sims2Calendar.DayName(planned.day), time = Sims2Calendar.HourText(event.hour, event.minute) }))
        Sims2Calendar.OpenCalendar(selected)
        return
    end
    local started, problem = Sims2Calendar.PickGuests(event.host, event.type, planned.sims, function(guests)
        if not guests then
            Sims2Calendar.Notify(Sims2Calendar.T("notify.noGuestsPicked", { event = name }))
        elseif table.getn(guests) == 0 then
            Sims2Calendar.Notify(Sims2Calendar.T("notify.needsGuest", { event = name }))
        else
            event.guests = guests
            Sims2Calendar.AddEvent(today, event)
            Sims2Calendar.SafeSync()
            Sims2Calendar.Notify(Sims2Calendar.TCount("notify.plannedGuests", table.getn(guests), { event = name,
                host = planned.hostName, day = Sims2Calendar.DayName(planned.day),
                time = Sims2Calendar.HourText(event.hour, event.minute) }))
            if planned.honeymoon then
                Sims2Calendar.BookHoneymoonFor(today, event, selected)
                return
            end
        end
        Sims2Calendar.OpenCalendar(selected)
    end)
    if not started then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.guestListFailed", { problem = tostring(problem) }))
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
            temperature = { band = band, text = Sims2Calendar.TemperatureName(band) }
        end
        summary, summaryIcon = nil, nil
        local weather = Sims2Calendar.ReadWeather()
        if weather then
            local ok, state = pcall(Sims2Calendar.ReadWeatherState)
            local untilMinute = ok and state and Sims2Calendar.CurrentWeatherUntil(state)
            local untilText = Sims2Calendar.T("weather.now")
            if untilMinute then
                untilText = Sims2Calendar.T("weather.untilTime", { time = Sims2Calendar.ClockText(untilMinute) })
            end
            current = { icon = Sims2Calendar.WeatherIcon(weather), lines = { Sims2Calendar.WeatherName(weather), "", untilText } }
        end
    end
    local paused = Sims2Calendar.PauseGame()
    local dayName = Sims2Calendar.T("day.titleSeasonDay", { title = Sims2Calendar.DayTitle(day),
        season = Sims2Calendar.SeasonName(day.season), day = day.position + 1, length = day.length })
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
        Sims2Calendar.Notify(Sims2Calendar.T("notify.weatherFailed", { problem = tostring(problem) }))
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
        Sims2Calendar.Notify(Sims2Calendar.T("notify.nobodyCanBook"))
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
            view:Text("title", Sims2Calendar.T("vacation.titleFor", { day = Sims2Calendar.DayName(day) }))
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
        Sims2Calendar.Notify(Sims2Calendar.T("notify.bookVacationFailed", { problem = tostring(problem) }))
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
                    Sims2Calendar.Notify(Sims2Calendar.T("notify.leavingNow"))
                    return
                end
                Sims2Calendar.Notify(Sims2Calendar.T("notify.vacationCouldNotStart"))
            else
                Sims2Calendar.Notify(Sims2Calendar.T("notify.vacationBooked", { name = booker.name, day = Sims2Calendar.DayName(day) }))
            end
        end
        Sims2Calendar.OpenCalendar(selected)
    end)
    if not started then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.vacationFailed", { problem = tostring(problem) }))
        Sims2Calendar.OpenCalendar(selected)
    end
end

function Sims2Calendar.CancelVacationFor(today, vacation, day, selected)
    local started, problem = Sims2Calendar.CancelVacation(today, vacation, function()
        Sims2Calendar.Notify(Sims2Calendar.T("notify.vacationCancelled", { day = Sims2Calendar.DayName(day),
            price = Sims2Calendar.VacationPrice(vacation) }))
        Sims2Calendar.OpenCalendar(selected)
    end)
    if not started then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.cancelVacationFailed", { problem = tostring(problem) }))
        Sims2Calendar.OpenCalendar(selected)
    end
end

function Sims2Calendar.OpenCalendar(selected)
    Sims2Calendar.SafeSync()
    local state = { selected = selected }
    local reopen = nil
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
        state.selected = Sims2Calendar.Mode().DefaultSelection(state.today, state.selected)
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
    local function RebuildCards(window)
        local selectedDay = state.today and state.selected and SelectedDay().dayNumber
        local today = Sims2Calendar.GetToday()
        local shape = Sims2Calendar.Mode().Shape()
        local mode = Sims2Calendar.CalendarMode(today)
        local sameCards = shape ~= nil and mode.Shape() == shape
        if mode == Sims2Calendar.calendarMode and (sameCards or Sims2Calendar.ReplaceCalendarCells(window, today)) then
            mode.Remember(state)
            state.builtDay = today.dayNumber
            state.selected = selectedDay and mode.FindDay(selectedDay - today.dayNumber, today) or nil
            Refresh(window)
            return
        end
        Sims2Calendar.liveCalendar = nil
        reopen = { selected = state.selected }
        Sims2UI.Close(window)
    end
    local function UpdateLive(window)
        if Sims2Calendar.Mode().Changed(state) then
            RebuildCards(window)
            return
        end
        if RefreshIfHourChanged(window) then
            if state.today.dayNumber ~= state.builtDay then
                Sims2Calendar.liveCalendar = nil
                reopen = { selected = state.selected }
                Sims2UI.Close(window)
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
    Sims2Calendar.calendarMode = Sims2Calendar.CalendarMode(today)
    Sims2Calendar.calendarMode.Remember(state)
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
                Sims2Calendar.sideOffset = value
                local view = Sims2Calendar.NewView()
                Sims2Calendar.ShowSideEntries(view, Sims2Calendar.sideEntries, value)
                view:Apply(window)
            end
        end,
        OnClick = function(window, control)
            local row, column = Sims2Calendar.CellFromButton(control)
            local weatherRow, weatherColumn = Sims2Calendar.CellFromWeatherTip(control)
            local _, _, cancelIndex = string.find(tostring(control), "^cancelEvent_(%d+)$")
            local _, _, sideIndex = string.find(tostring(control), "^sideLineButton_(%d+)$")
            local sideValue = sideIndex and Sims2Calendar.sideLineSelect and Sims2Calendar.sideLineSelect[tonumber(sideIndex)]
            sideValue = sideValue or (Sims2Calendar.faceSelect and Sims2Calendar.faceSelect[tostring(control)])
            if weatherRow then
                Sims2Calendar.OpenHourlyWeather(state.today, Sims2Calendar.DayAt(state.today,
                    Sims2Calendar.CellOffset(state.today, weatherRow, weatherColumn)))
            elseif row then
                state.selected = { row = row, column = column }
                Refresh(window)
            elseif sideValue then
                if Sims2Calendar.Mode().SelectSideLine(sideValue) then
                    Sims2Calendar.keepSideScroll = true
                    RebuildCards(window)
                end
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
                    local text = Sims2Calendar.T("notify.eventCancelled", { event = Sims2Calendar.EventName(event),
                        day = Sims2Calendar.DayName(day) })
                    Sims2UI.Close(window)
                    local started, problem = Sims2Calendar.DropEvent(state.today, event, function(extra)
                        Sims2Calendar.Notify(text .. extra)
                        Sims2Calendar.OpenCalendar(state.selected)
                    end)
                    if not started then
                        Sims2Calendar.Notify(Sims2Calendar.T("notify.cancelEventFailed", { problem = tostring(problem) }))
                        Sims2Calendar.OpenCalendar(state.selected)
                    end
                end
            elseif control == "cancelVacation" then
                local day = SelectedDay()
                local vacation = Sims2Calendar.VacationOnDay(state.vacations, day.dayNumber)
                if vacation and not vacation.fromPhone and Sims2UI.Confirm(Sims2Calendar.T("confirm.cancelVacationTitle"),
                        Sims2Calendar.T("confirm.cancelVacation", { day = Sims2Calendar.DayName(day) })) then
                    Sims2UI.Close(window)
                    Sims2Calendar.CancelVacationFor(state.today, vacation, day, state.selected)
                end
            end
        end,
    })
    if not ok then
        Sims2Calendar.Notify(Sims2Calendar.T("notify.calendarFailed", { problem = tostring(problem) }))
    end
    if reopen then
        Sims2Calendar.OpenCalendar(reopen.selected)
    end
end
