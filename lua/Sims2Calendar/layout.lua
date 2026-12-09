Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.Grid = {
    width = 980,
    height = 570,
    left = 300,
    cellWidth = 90,
    cellGap = 4,
    headerTop = 70,
    headerHeight = 24,
    rowTop = 100,
    rowHeight = 100,
    rowGap = 4,
    iconWidth = 40,
    iconHeight = 44,
    iconInset = 6,
    seasonIconSize = 104,
    seasonIconShift = 20,
    seasonIconInset = 0,
}

Sims2Calendar.TodayRings = 2
Sims2Calendar.DayIconSize = 36
Sims2Calendar.DayIconStep = 44
Sims2Calendar.DayIconInset = 4
Sims2Calendar.RowIconSize = 40
Sims2Calendar.RowIconStep = 44
Sims2Calendar.RowIconSlots = 2
Sims2Calendar.ScheduleRowHeight = 34
Sims2Calendar.ScheduleRowSpacing = 6
Sims2Calendar.SideGap = 4
Sims2Calendar.SideHeadHeight = 30
Sims2Calendar.PlanHeight = 54
Sims2Calendar.EventHeight = 98

Sims2Calendar.Images = {
    card = "{499db772,cb002265}",
    today = "{499db772,a96d0675}",
    selected = "{499db772,ca1e5010}",
    plus = "{499db772,ac76e150}",
    trash = "{499db772,ac76e155}",
    party = "{499db772,ca1e5011}",
    eventIcons = { nil, "{499db772,ca1e5022}", "{499db772,ca1e5023}", "{499db772,ca1e5024}" },
    previous = "{499db772,cb002305}",
    next = "{499db772,cb002300}",
    scheduleIcons = {
        birthday = { image = "{7f4694fb,00000001}", width = 40, height = 44 },
        work = { image = "{7f778eb6,00000001}", width = 40, height = 44 },
        school = { image = "{7f647bad,00000001}", width = 36, height = 36 },
        privateSchool = { image = "{7f2dcbc6,00000001}", width = 36, height = 36 },
    },
    seasonIcons = {
        "Sims2Calendar/assets/flower_spring_30_faded.png",
        "Sims2Calendar/assets/sun_summer_40_faded.png",
        "Sims2Calendar/assets/leaf_autumn_30_faded.png",
        "Sims2Calendar/assets/snow_winter_40_faded.png" 
    },
}

Sims2Calendar.SeasonImages = {
    [0] = { window = "Sims2Calendar/assets/card.png", card = "Sims2Calendar/assets/card_spring_60.png" },
    [1] = { window = "Sims2Calendar/assets/card.png", card = "Sims2Calendar/assets/card_summer_60.png" },
    [2] = { window = "Sims2Calendar/assets/card.png", card = "Sims2Calendar/assets/card_fall_60.png" },
    [3] = { window = "Sims2Calendar/assets/card.png", card = "Sims2Calendar/assets/card_winter_60.png" },
}

function Sims2Calendar.SeasonImage(season, part, fallback)
    local images = season and Sims2Calendar.SeasonImages[season]
    return images and images[part] or fallback
end

Sims2Calendar.WindowSizes = {
    medium = { cellWidth = 90, rowHeight = 100, seasonIconSize = 72, seasonIconShift = 20 },
    big = { cellWidth = 110, rowHeight = 122, seasonIconSize = 88, seasonIconShift = 20 },
    verybig = { cellWidth = 130, rowHeight = 144, seasonIconSize = 104, seasonIconShift = 20 },
}

Sims2Calendar.WindowSizeOrder = { "verybig", "big", "medium" }
Sims2Calendar.SeasonIconFullSize = 104

function Sims2Calendar.SizedImage(image, size)
    if not image or string.sub(image, 1, 1) == "{" or size == Sims2Calendar.SeasonIconFullSize then
        return image
    end
    local sized = string.gsub(image, "(%.[^%./]+)$", "_" .. size .. "%1")
    return sized
end

function Sims2Calendar.GridFor(size)
    local grid = {}
    for key, value in pairs(Sims2Calendar.Grid) do
        grid[key] = value
    end
    for key, value in pairs(Sims2Calendar.WindowSizes[size] or {}) do
        grid[key] = value
    end
    grid.width = grid.left + Sims2Calendar.WeekLength * (grid.cellWidth + grid.cellGap) + 22
    grid.height = grid.rowTop + Sims2Calendar.WeeksShown * (grid.rowHeight + grid.rowGap) + 54
    return grid
end

function Sims2Calendar.CalendarGrid()
    local wanted = Sims2Calendar.WindowSize()
    local screenWidth, screenHeight = Sims2UI.ScreenSize()
    local allowed = false
    for index = 1, table.getn(Sims2Calendar.WindowSizeOrder) do
        local size = Sims2Calendar.WindowSizeOrder[index]
        if size == wanted then
            allowed = true
        end
        if allowed then
            local grid = Sims2Calendar.GridFor(size)
            if not screenWidth or (grid.width <= screenWidth - 40 and grid.height <= screenHeight - 40) then
                return grid
            end
        end
    end
    return Sims2Calendar.GridFor("medium")
end

function Sims2Calendar.DayIconVariants()
    local icons = Sims2Calendar.Images.scheduleIcons
    return {
        { icon = "birthday", image = icons.birthday },
        { icon = "work", image = icons.work },
        { icon = "school", image = icons.school },
    }
end

function Sims2Calendar.DayIconKind(item)
    if item.kind == "privateSchool" then
        return "school"
    end
    return item.kind
end

function Sims2Calendar.RowIconVariants(sims)
    local icons = Sims2Calendar.Images.scheduleIcons
    local variants = { { icon = "birthday", image = icons.birthday }, { icon = "work", image = icons.work } }
    local seen = { birthday = true }
    for index = 1, table.getn(sims or {}) do
        local jobIcon = Sims2Calendar.JobIcon(sims[index].job)
        if jobIcon and not seen[jobIcon] then
            seen[jobIcon] = true
            table.insert(variants, { icon = jobIcon,
                image = { image = jobIcon, width = Sims2Calendar.DayIconSize, height = Sims2Calendar.DayIconSize } })
        end
    end
    table.insert(variants, { icon = "privateSchool", image = icons.privateSchool })
    table.insert(variants, { icon = "school", image = icons.school })
    return variants
end

function Sims2Calendar.DayIconSlots(grid)
    return math.max(1, math.floor((grid.cellWidth - Sims2Calendar.DayIconInset - Sims2Calendar.DayIconSize) /
        Sims2Calendar.DayIconStep) + 1)
end

function Sims2Calendar.DayIconName(slot, variant, row, column)
    return Sims2Calendar.CellName("dayIcon" .. slot .. "_" .. variant, row, column)
end

function Sims2Calendar.RowIconName(index, slot, variant)
    return "scheduleIcon_" .. index .. "_" .. slot .. "_" .. variant
end

function Sims2Calendar.RowIconImages(L, index, left)
    local images = {}
    local size = Sims2Calendar.RowIconSize
    local variants = Sims2Calendar.rowIconVariants or {}
    for slot = 0, Sims2Calendar.RowIconSlots - 1 do
        local slotLeft = left - (slot + 1) * size - slot * (Sims2Calendar.RowIconStep - size)
        for variant = 1, table.getn(variants) do
            local image = variants[variant].image
            table.insert(images, L.Image({ id = Sims2Calendar.RowIconName(index, slot, variant),
                x = slotLeft + math.floor((size - image.width) / 2),
                y = math.floor((Sims2Calendar.ScheduleRowHeight - image.height) / 2),
                width = image.width, height = image.height, image = image.image, visible = false, edge = false }))
        end
    end
    return images
end

function Sims2Calendar.ScheduleRow(L, index, sideWidth)
    local textWidth = sideWidth - 58 - Sims2Calendar.RowIconSlots * Sims2Calendar.RowIconStep
    local children = {
        L.Image({ id = "scheduleSim_" .. index, x = 8, y = 0, width = 34, height = 34, edge = false, visible = false }),
        L.Text({ id = "scheduleName_" .. index, x = 50, y = -2, width = textWidth, height = 20, wrapped = false }),
        L.Text({ id = "scheduleText_" .. index, x = 50, y = 16, width = textWidth, height = 20,
            font = "DefaultFont11", wrapped = false }),
    }
    local icons = Sims2Calendar.RowIconImages(L, index, sideWidth - 8)
    for icon = 1, table.getn(icons) do
        table.insert(children, icons[icon])
    end
    return L.Group({ id = "scheduleRow_" .. index,
        height = Sims2Calendar.ScheduleRowHeight + Sims2Calendar.ScheduleRowSpacing, visible = false,
        children = children })
end

function Sims2Calendar.PlanGroup(L, grid, sideWidth, inner)
    local images = Sims2Calendar.Images
    return L.Group({ height = Sims2Calendar.PlanHeight, children = {
        L.Separator({ x = 8, y = 0, width = inner }),
        L.Image({ id = "planIcon", x = sideWidth - 46, y = 10, width = grid.iconWidth, height = grid.iconHeight,
            image = images.party, edge = false }),
        L.Button({ id = "plan", x = 10, y = 17, width = 30, height = 30, text = "Plan Event",
            tip = "Plan Event", image = images.plus, showCaption = false }),
        L.Button({ id = "planDisabled", x = 10, y = 17, width = 30, height = 30, text = "Plan Event",
            image = images.plus, showCaption = false, enabled = false, visible = false }),
        L.Text({ id = "planLabel", x = 46, y = 16, width = sideWidth - 98, height = 32,
            text = "Plan Event", font = "GenSubHeader", align = "leftcenter", wrapped = false }),
    } })
end

function Sims2Calendar.EventCard(L, grid, sideWidth, inner)
    local images = Sims2Calendar.Images
    local iconLeft = sideWidth - 46
    local children = {
        L.Separator({ x = 8, y = 0, width = inner }),
        L.Image({ id = "eventIcon_party", x = iconLeft, y = 48, width = grid.iconWidth, height = grid.iconHeight,
            image = images.party, visible = false, edge = false }),
    }
    for index = 2, 4 do
        table.insert(children, L.Image({ id = "eventIcon_" .. index, x = iconLeft, y = 48, width = grid.iconWidth,
            height = grid.iconHeight, image = images.eventIcons[index], visible = false, edge = false }))
    end
    table.insert(children, L.Text({ id = "eventTitle", x = 8, y = 12, width = sideWidth - 52, height = 26,
        font = "GenSubHeader", wrapped = false }))
    table.insert(children, L.Text({ id = "eventTitleWide", x = 8, y = 12, width = inner, height = 26,
        font = "GenSubHeader", wrapped = false }))
    table.insert(children, L.Button({ id = "cancelEvent", x = sideWidth - 38, y = 12, width = 30, height = 23,
        text = "Cancel Event", tip = "Cancel Event", image = images.trash, showCaption = false }))
    table.insert(children, L.Image({ id = "eventHost", x = 8, y = 42, width = 44, height = 44, edge = false }))
    table.insert(children, L.Text({ id = "eventHostName", x = 60, y = 42, width = sideWidth - 110, height = 22,
        wrapped = false }))
    table.insert(children, L.Text({ id = "eventStart", x = 60, y = 64, width = sideWidth - 110, height = 22,
        wrapped = false }))
    return L.Group({ id = "eventCard", height = Sims2Calendar.EventHeight, children = children })
end

function Sims2Calendar.AddSidePanel(L, grid, season, children)
    local sideLeft = 24
    local sideWidth = grid.left - 16 - sideLeft
    local sideTop = 100
    local sideBottom = grid.rowTop + Sims2Calendar.WeeksShown * (grid.rowHeight + grid.rowGap) - grid.rowGap
    local stackTop = sideTop + 6
    local gap = Sims2Calendar.SideGap
    local fixed = Sims2Calendar.SideHeadHeight + gap + Sims2Calendar.PlanHeight + gap + Sims2Calendar.EventHeight
    local rowStep = Sims2Calendar.ScheduleRowHeight + Sims2Calendar.ScheduleRowSpacing + gap
    local rows = math.max(1, math.floor((sideBottom - stackTop - fixed) / rowStep))
    Sims2Calendar.scheduleRows = rows
    local inner = sideWidth - 16

    local side = {
        L.Group({ height = Sims2Calendar.SideHeadHeight, children = {
            L.Text({ id = "scheduleTitle", x = 8, y = 0, width = inner, height = 26, text = "Schedule",
                font = "GenSubHeader", wrapped = false }),
            L.Separator({ x = 8, y = Sims2Calendar.SideHeadHeight - 2, width = inner }),
        } }),
        L.Text({ id = "scheduleEmpty", x = 8, y = 0, width = inner, height = 22, text = "Nothing on this day.",
            wrapped = false }),
    }
    for index = 1, rows do
        table.insert(side, Sims2Calendar.ScheduleRow(L, index, sideWidth))
    end
    table.insert(side, Sims2Calendar.PlanGroup(L, grid, sideWidth, inner))
    table.insert(side, Sims2Calendar.EventCard(L, grid, sideWidth, inner))

    table.insert(children, L.Text({ id = "season", x = sideLeft, y = 20, width = sideWidth, height = 24,
        font = "GenSubHeader", align = "leftcenter", wrapped = false }))
    table.insert(children, L.Text({ id = "weekday", x = sideLeft, y = 42, width = sideWidth, height = 30,
        font = "GenHeader", align = "leftcenter", wrapped = false }))
    table.insert(children, L.Text({ id = "selectedDay", x = sideLeft, y = 72, width = sideWidth, height = 26 }))
    table.insert(children, L.Image({ id = "sideCard", x = sideLeft, y = sideTop, width = sideWidth,
        height = sideBottom - sideTop, image = Sims2Calendar.SeasonImage(season, "card", Sims2Calendar.Images.card) }))
    table.insert(children, L.Stack({ x = sideLeft, y = stackTop, gap = gap, children = side }))
end

function Sims2Calendar.AddDayHeaders(L, grid, children)
    for column = 0, Sims2Calendar.WeekLength - 1 do
        local left = grid.left + column * (grid.cellWidth + grid.cellGap)
        table.insert(children, L.Text({ id = "header_" .. column, x = left, y = grid.headerTop,
            width = grid.cellWidth, height = grid.headerHeight, align = "center", wrapped = false }))
    end
end

function Sims2Calendar.AddDayCell(L, grid, today, row, column, children)
    local images = Sims2Calendar.Images
    local top = grid.rowTop + row * (grid.rowHeight + grid.rowGap)
    local left = grid.left + column * (grid.cellWidth + grid.cellGap)
    local day = today and Sims2Calendar.DayAt(today, Sims2Calendar.CellOffset(today, row, column))
    table.insert(children, L.Image({ id = Sims2Calendar.CellName("card", row, column), x = left, y = top,
        width = grid.cellWidth, height = grid.rowHeight,
        image = Sims2Calendar.SeasonImage(day and day.season, "card", images.card) }))

    local seasonLeft = left + grid.cellWidth - grid.seasonIconInset - grid.seasonIconSize - grid.seasonIconShift
    local seasonTop = top + grid.rowHeight - grid.seasonIconInset - grid.seasonIconSize
    for season = 0, Sims2Calendar.SeasonCount - 1 do
        table.insert(children, L.Image({ id = Sims2Calendar.CellName("seasonIcon" .. season, row, column),
            x = seasonLeft, y = seasonTop, width = grid.seasonIconSize, height = grid.seasonIconSize,
            image = Sims2Calendar.SizedImage(images.seasonIcons[season + 1], grid.seasonIconSize), visible = false,
            edge = false }))
    end

    local size = Sims2Calendar.DayIconSize
    local iconTop = top + grid.rowHeight - Sims2Calendar.DayIconInset - size
    local variants = Sims2Calendar.dayIconVariants
    for slot = 0, Sims2Calendar.dayIconSlots - 1 do
        local slotLeft = left + Sims2Calendar.DayIconInset + slot * Sims2Calendar.DayIconStep
        for variant = 1, table.getn(variants) do
            local image = variants[variant].image
            table.insert(children, L.Image({ id = Sims2Calendar.DayIconName(slot, variant, row, column),
                x = slotLeft + math.floor((size - image.width) / 2),
                y = iconTop + math.floor((size - image.height) / 2),
                width = image.width, height = image.height, image = image.image,
                visible = false, edge = false }))
        end
    end

    for ring = 0, Sims2Calendar.TodayRings - 1 do
        table.insert(children, L.Image({ id = Sims2Calendar.CellName("today" .. ring, row, column),
            x = left + ring, y = top + ring, width = grid.cellWidth - ring * 2,
            height = grid.rowHeight - ring * 2, image = images.today, visible = false }))
    end
    table.insert(children, L.Image({ id = Sims2Calendar.CellName("selected", row, column), x = left, y = top,
        width = grid.cellWidth, height = grid.rowHeight, image = images.selected, visible = false }))
    table.insert(children, L.Text({ id = Sims2Calendar.CellName("label", row, column), x = left + 4,
        y = top + 4, width = grid.cellWidth - 8,
        height = grid.rowHeight - grid.iconHeight - grid.iconInset - 4 }))
    table.insert(children, L.Button({ id = Sims2Calendar.CellName("day", row, column), x = left, y = top,
        width = grid.cellWidth, height = grid.rowHeight, text = "Select day", image = false }))
end

function Sims2Calendar.BuildCalendarLayout(sims, today)
    local L = Sims2UI.Layout
    local grid = Sims2Calendar.CalendarGrid()
    local season = today and today.season
    Sims2Calendar.dayIconVariants = Sims2Calendar.DayIconVariants()
    Sims2Calendar.dayIconSlots = Sims2Calendar.DayIconSlots(grid)
    Sims2Calendar.rowIconVariants = Sims2Calendar.RowIconVariants(sims)

    local children = {
        L.Text({ id = "title", x = 24, y = 18, width = grid.width - 48, height = 37, text = "Calendar",
            font = "GenHeader", align = "centertop", wrapped = false }),
    }
    Sims2Calendar.AddSidePanel(L, grid, season, children)
    Sims2Calendar.AddDayHeaders(L, grid, children)
    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column = 0, Sims2Calendar.WeekLength - 1 do
            Sims2Calendar.AddDayCell(L, grid, today, row, column, children)
        end
    end
    return L.Window({ width = grid.width, height = grid.height, children = children,
        background = Sims2Calendar.SeasonImage(season, "window") })
end

Sims2Calendar.HostsPerRow = 6
Sims2Calendar.HostTile = 64
Sims2Calendar.HostThumbnailInset = 6

function Sims2Calendar.BuildAddEventLayout(hostNames)
    local hostCount = table.getn(hostNames)
    local L = Sims2UI.Layout
    local images = Sims2Calendar.Images
    local windowWidth = 600
    local textWidth = windowWidth - 48
    local middle = math.floor(windowWidth / 2)
    local children = {
        L.Text({ id = "title", x = 24, y = 18, width = textWidth, height = 37, text = "Add Event",
            font = "GenHeader", align = "centertop", wrapped = false }),
        L.Text({ id = "date", x = 24, y = 60, width = textWidth, height = 28, font = "GenSubHeader",
            align = "center", wrapped = false }),
        L.Text({ id = "summary", x = 24, y = 92, width = textWidth, height = 26, align = "center",
            wrapped = false }),
        L.Text({ id = "hostLabel", x = 24, y = 124, width = textWidth, height = 24, text = "Who is throwing it?",
            font = "GenSubHeader", align = "center", wrapped = false }),
    }

    local tile = Sims2Calendar.HostTile
    local inset = Sims2Calendar.HostThumbnailInset
    local hostGap = 14
    local rowHeight = tile + 30
    local perRow = Sims2Calendar.HostsPerRow
    local hostRows = math.max(1, math.floor((hostCount + perRow - 1) / perRow))
    for index = 1, hostCount do
        local row = math.floor((index - 1) / perRow)
        local inRow = math.min(perRow, hostCount - row * perRow)
        local rowLeft = middle - math.floor((inRow * tile + (inRow - 1) * hostGap) / 2)
        local left = rowLeft + math.mod(index - 1, perRow) * (tile + hostGap)
        local top = 154 + row * rowHeight
        table.insert(children, L.Image({ id = "hostCard_" .. index, x = left, y = top, width = tile, height = tile,
            image = images.card }))
        table.insert(children, L.Image({ id = "hostSelected_" .. index, x = left, y = top, width = tile,
            height = tile, image = images.selected, visible = false }))
        table.insert(children, L.Image({ id = "hostThumbnail_" .. index, x = left + inset, y = top + inset,
            width = tile - inset * 2, height = tile - inset * 2, edge = false }))
        table.insert(children, L.Button({ id = "host_" .. index, x = left, y = top, width = tile, height = tile,
            text = hostNames[index], tip = hostNames[index], image = false }))
        table.insert(children, L.Text({ id = "hostName_" .. index, x = left - 7, y = top + tile + 3,
            width = tile + 14, height = 20, text = hostNames[index], align = "center", wrapped = false }))
    end
    local typesTop = 154 + hostRows * rowHeight + 10

    local function Picker(label, top, previousId, valueId, nextId, previousTip, nextTip, halfWidth)
        table.insert(children, L.Text({ id = label .. "Label", x = 24, y = top, width = textWidth, height = 24,
            text = label, font = "GenSubHeader", align = "center", wrapped = false }))
        local row = top + 26
        table.insert(children, L.Button({ id = previousId, x = middle - halfWidth - 26, y = row + 4, width = 20,
            height = 21, text = previousTip, tip = previousTip, image = images.previous, showCaption = false }))
        table.insert(children, L.Text({ id = valueId, x = middle - halfWidth, y = row, width = halfWidth * 2,
            height = 30, font = "GenSubHeader", align = "center", wrapped = false }))
        table.insert(children, L.Button({ id = nextId, x = middle + halfWidth + 6, y = row + 4, width = 20,
            height = 21, text = nextTip, tip = nextTip, image = images.next, showCaption = false }))
        return row + 30
    end

    local typeBottom = Picker("Event", typesTop, "previousType", "type", "nextType", "Previous event", "Next event", 110)
    local hourTop = typeBottom + 12
    local hourBottom = Picker("Time", hourTop, "earlier", "hour", "later", "Earlier", "Later", 64)
    return L.Window({ width = windowWidth, height = hourBottom + 62, children = children, accept = "save",
        acceptTip = "Save Event" })
end
