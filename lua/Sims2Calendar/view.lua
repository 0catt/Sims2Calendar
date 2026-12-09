Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.WeekdayShort = { [0] = "Mon", [1] = "Tue", [2] = "Wed", [3] = "Thu", [4] = "Fri", [5] = "Sat", [6] = "Sun" }
Sims2Calendar.WeeksShown = 4

function Sims2Calendar.CellName(kind, row, column)
    return kind .. "_" .. row .. "_" .. column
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
    function view:Apply(window)
        for index = 1, table.getn(self.changes) do
            local change = self.changes[index]
            if change.text ~= nil then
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

function Sims2Calendar.AddPanel(view, today, events, day)
    local event = Sims2Calendar.EventOnDay(events, today.family, day.dayNumber)
    local ongoing = nil
    if day.offset == 0 and not event then
        local ok, party = pcall(Sims2Calendar.OngoingParty)
        ongoing = ok and party or nil
    end
    local canPlan = event == nil and ongoing == nil and Sims2Calendar.FirstEventHour(today, day) ~= nil
    view:Text("selectedDay", Sims2Calendar.DayName(day))
    view:Show("plan", canPlan)
    view:Show("planDisabled", not canPlan)

    local thumbnailGuid = nil
    if ongoing then
        event = { type = ongoing.type, host = ongoing.host, hostName = ongoing.hostName, ongoing = true }
        local name = ongoing.type and Sims2Calendar.EventName(event) or "Party"
        local info = Sims2Calendar.TypeInfo(ongoing.type)
        if info and info.shortName then
            name = info.shortName
        end
        view:Text("eventTitleWide", name .. " - " .. Sims2Calendar.PartyPhase(ongoing))
        view:Text("eventHostName", ongoing.hostName and ("Thrown by " .. ongoing.hostName) or "")
        view:Text("eventStart", Sims2Calendar.PartyStatusText(ongoing))
        thumbnailGuid = ongoing.host and Sims2Calendar.SimGuid(ongoing.host)
        if thumbnailGuid then
            view:Thumbnail("eventHost", thumbnailGuid)
        end
    elseif event then
        view:Text("eventTitle", Sims2Calendar.EventName(event))
        local line = event.hostName and ("Thrown by " .. event.hostName) or ""
        local pictured = event.host
        if event.celebrant then
            pictured = event.celebrant
            line = "For " .. (event.celebrantName or "?")
            if event.hostName and event.hostName ~= event.celebrantName then
                line = line .. ", by " .. event.hostName
            end
        end
        view:Text("eventHostName", line)
        view:Text("eventStart", "Starts at " .. Sims2Calendar.HourText(event.hour))
        thumbnailGuid = pictured and Sims2Calendar.SimGuid(pictured)
        if thumbnailGuid then
            view:Thumbnail("eventHost", thumbnailGuid)
        end
    end
    view:Show("eventCard", event ~= nil)
    local icon = event and (Sims2Calendar.TypeInfo(event.type) or {}).icon
    for index = 2, 4 do
        view:Show("eventIcon_" .. index, icon == index)
    end
    view:Show("eventIcon_party", event ~= nil and icon == nil)
    view:Show("eventTitle", event ~= nil and not event.ongoing)
    view:Show("eventTitleWide", event ~= nil and event.ongoing == true)
    view:Show("eventHost", thumbnailGuid ~= nil)
    view:Show("eventHostName", event ~= nil)
    view:Show("eventStart", event ~= nil)
    view:Show("cancelEvent", event ~= nil and not event.ongoing and day.offset >= 0)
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
        end
    end
end

function Sims2Calendar.ShowRowIcons(view, index, items)
    local variants = Sims2Calendar.rowIconVariants or {}
    local order = {}
    for item = 1, table.getn(items) do
        for variant = 1, table.getn(variants) do
            if variants[variant].icon == items[item].icon then
                table.insert(order, variant)
            end
        end
    end
    local count = math.min(table.getn(order), Sims2Calendar.RowIconSlots)
    for slot = 0, Sims2Calendar.RowIconSlots - 1 do
        for variant = 1, table.getn(variants) do
            view:Show(Sims2Calendar.RowIconName(index, slot, variant), order[count - slot] == variant)
        end
    end
end

function Sims2Calendar.SchedulePanel(view, rows)
    local shown = Sims2Calendar.scheduleRows or 0
    local count = table.getn(rows)
    local overflow = count > shown
    for index = 1, shown do
        local entry = rows[index]
        if overflow and index == shown then
            entry = nil
        end
        if entry then
            local texts = {}
            for item = 1, table.getn(entry.items) do
                table.insert(texts, entry.items[item].text)
            end
            view:Text("scheduleName_" .. index, entry.sim.name)
            view:Text("scheduleText_" .. index, table.concat(texts, ", "))
            if entry.sim.guid then
                view:Thumbnail("scheduleSim_" .. index, entry.sim.guid)
            end
            view:Show("scheduleSim_" .. index, entry.sim.guid ~= nil)
            view:Show("scheduleRow_" .. index, true)
            Sims2Calendar.ShowRowIcons(view, index, entry.items)
        else
            Sims2Calendar.ShowRowIcons(view, index, {})
            view:Text("scheduleName_" .. index, "")
            view:Text("scheduleText_" .. index, "")
            view:Show("scheduleSim_" .. index, false)
            view:Show("scheduleRow_" .. index, false)
        end
    end
    if overflow then
        view:Text("scheduleName_" .. shown, "And " .. (count - shown + 1) .. " more")
        view:Show("scheduleRow_" .. shown, true)
        Sims2Calendar.ShowRowIcons(view, shown, {})
    end
    view:Show("scheduleEmpty", count == 0)
end

function Sims2Calendar.ConfirmCancel(event, day)
    return Sims2UI.Confirm("Cancel Event", "Are you sure you want to cancel " .. Sims2Calendar.EventName(event) ..
        " on " .. Sims2Calendar.DayName(day) .. "?")
end

function Sims2Calendar.BuildCalendarView(today, events, selected, party)
    local view = Sims2Calendar.NewView()
    local ok, sims = pcall(Sims2Calendar.ScheduleSims, today)
    if not ok then
        sims = {}
    end

    view:Text("title", "Calendar")
    view:Text("season", Sims2Calendar.SeasonNames[today.season] .. ", day " .. (today.dayIndex + 1) .. " of " .. today.length)
    view:Text("weekday", Sims2Calendar.WeekdayNames[today.weekday])

    for column = 0, Sims2Calendar.WeekLength - 1 do
        view:Text("header_" .. column, Sims2Calendar.WeekdayShort[column])
    end

    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column = 0, Sims2Calendar.WeekLength - 1 do
            local day = Sims2Calendar.DayAt(today, Sims2Calendar.CellOffset(today, row, column))
            for index = 0, Sims2Calendar.SeasonCount - 1 do
                view:Show(Sims2Calendar.CellName("seasonIcon" .. index, row, column), day.season == index)
            end
            local isSelected = row == selected.row and column == selected.column
            view:Show(Sims2Calendar.CellName("card", row, column), true)
            for ring = 0, Sims2Calendar.TodayRings - 1 do
                view:Show(Sims2Calendar.CellName("today" .. ring, row, column), day.offset == 0 and not isSelected)
            end
            view:Show(Sims2Calendar.CellName("selected", row, column), isSelected)

            Sims2Calendar.ShowDayIcons(view, Sims2Calendar.ScheduleOn(sims, day, today), row, column)

            local event = Sims2Calendar.EventOnDay(events, today.family, day.dayNumber)
            local label = ""
            if event then
                label = Sims2Calendar.EventLabel(event)
            elseif party and day.offset == 0 then
                label = "Event " .. Sims2Calendar.PartyPhase(party)
            end
            view:Text(Sims2Calendar.CellName("label", row, column), label)
        end
    end

    local selectedDay = Sims2Calendar.DayAt(today, Sims2Calendar.CellOffset(today, selected.row, selected.column))
    Sims2Calendar.AddPanel(view, today, events, selectedDay)
    Sims2Calendar.SchedulePanel(view, Sims2Calendar.ScheduleOn(sims, selectedDay, today))
    return view
end

function Sims2Calendar.CellFromButton(control)
    if type(control) ~= "string" then
        return nil
    end
    local _, _, row, column = string.find(control, "^day_(%d+)_(%d+)$")
    if not row then
        return nil
    end
    return tonumber(row), tonumber(column)
end

function Sims2Calendar.PickGuestsFor(today, planned, selected)
    local event = planned.event
    local name = Sims2Calendar.TypeName(event.type)
    local started, problem = Sims2Calendar.PickGuests(event.host, event.type, planned.sims, function(guests)
        if not guests then
            Sims2Calendar.Notify("no guests picked, the " .. name .. " was not planned.")
        elseif table.getn(guests) == 0 then
            Sims2Calendar.Notify("the " .. name .. " needs at least one guest, so it was not planned.")
        else
            event.guests = guests
            Sims2Calendar.AddEvent(today, event)
            Sims2Calendar.SafeSync()
            Sims2Calendar.Notify(name .. " thrown by " .. planned.hostName .. " planned for " ..
                Sims2Calendar.DayName(planned.day) .. " at " .. Sims2Calendar.HourText(event.hour) ..
                " with " .. table.getn(guests) .. " guests.")
        end
        Sims2Calendar.OpenCalendar(selected)
    end)
    if not started then
        Sims2Calendar.Notify("could not open the guest list: " .. tostring(problem))
        Sims2Calendar.OpenCalendar(selected)
    end
end

function Sims2Calendar.OpenCalendar(selected)
    Sims2Calendar.SafeSync()
    local state = { selected = selected }
    local function TodayParty(quick)
        if not state.today or Sims2Calendar.EventOnDay(state.events, state.today.family, state.today.dayNumber) then
            return nil
        end
        local found, party = pcall(Sims2Calendar.OngoingParty, quick)
        return found and party or nil
    end
    local function Refresh(window)
        state.today = Sims2Calendar.GetToday()
        state.events = Sims2Calendar.LoadEvents(state.today)
        if not state.selected then
            state.selected = { row = 0, column = state.today.weekday }
        end
        state.party = TodayParty()
        state.partyPhase = state.party and Sims2Calendar.PartyPhase(state.party)
        Sims2Calendar.BuildCalendarView(state.today, state.events, state.selected, state.party):Apply(window)
    end
    local function SelectedDay()
        return Sims2Calendar.DayAt(state.today, Sims2Calendar.CellOffset(state.today, state.selected.row, state.selected.column))
    end
    local function UpdateLive(window)
        local party = TodayParty(true)
        local phase = party and Sims2Calendar.PartyPhase(party)
        if phase ~= state.partyPhase then
            Refresh(window)
        elseif party and SelectedDay().offset == 0 then
            if not Sims2UI.SetText(window, "eventStart", Sims2Calendar.PartyStatusText(party)) then
                Sims2Calendar.liveCalendar = nil
            end
        end
    end

    local hasToday, today = pcall(Sims2Calendar.GetToday)
    if not hasToday then
        today = nil
    end
    local found, sims = pcall(Sims2Calendar.ScheduleSims, today)
    local ok, problem = Sims2UI.Open(Sims2Calendar.BuildCalendarLayout(found and sims or {}, today), {
        OnOpen = function(window)
            Refresh(window)
            Sims2Calendar.liveCalendar = { window = window, update = UpdateLive }
        end,
        OnClose = function()
            Sims2Calendar.liveCalendar = nil
        end,
        OnClick = function(window, control)
            local row, column = Sims2Calendar.CellFromButton(control)
            if row then
                state.selected = { row = row, column = column }
                Refresh(window)
            elseif control == "plan" then
                local day = SelectedDay()
                local first = Sims2Calendar.FirstEventHour(state.today, day)
                local planned = first and Sims2Calendar.AddEventFlow(state.today, day, first)
                if planned then
                    Sims2UI.Close(window)
                    Sims2Calendar.PickGuestsFor(state.today, planned, state.selected)
                end
            elseif control == "cancelEvent" then
                local day = SelectedDay()
                local event = Sims2Calendar.EventOnDay(state.events, state.today.family, day.dayNumber)
                if event and Sims2Calendar.ConfirmCancel(event, day) then
                    Sims2Calendar.RemoveEvent(state.today, day.dayNumber)
                    Sims2Calendar.SafeSync()
                    Sims2Calendar.Notify(Sims2Calendar.EventName(event) .. " on " .. Sims2Calendar.DayName(day) .. " was cancelled.")
                    Refresh(window)
                end
            end
        end,
    })
    if not ok then
        Sims2Calendar.Notify("the calendar window could not open: " .. tostring(problem))
    end
end
