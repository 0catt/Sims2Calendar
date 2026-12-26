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
Sims2Calendar.CardStripHeight = 29
Sims2Calendar.BigCardStripHeight = 37
Sims2Calendar.WeatherIconSize = 25
Sims2Calendar.StripIconSize = 25
Sims2Calendar.StripIconInset = 4
Sims2Calendar.StripIconStep = 27
Sims2Calendar.BigStripIconSize = 30
Sims2Calendar.BigStripIconStep = 32
Sims2Calendar.DayIconSize = 36
Sims2Calendar.DayIconStep = 44
Sims2Calendar.DayIconInset = 4
Sims2Calendar.DayIconRight = 8
Sims2Calendar.SelectedOutset = 2
Sims2Calendar.SideSelectedOutset = 4
Sims2Calendar.RowIconSize = 40
Sims2Calendar.RowIconStep = 44
Sims2Calendar.RowIconSlots = 2
Sims2Calendar.ScheduleRowHeight = 34
Sims2Calendar.SideGap = 4
Sims2Calendar.SideHeadHeight = 46
Sims2Calendar.SideLineTop = 4
Sims2Calendar.SideExtraHeight = 12
Sims2Calendar.SideTextLines = 7
Sims2Calendar.SideCharWidth = 6
Sims2Calendar.PlanHeight = 46
Sims2Calendar.EventHeight = 108
Sims2Calendar.EventCards = 4
Sims2Calendar.EventCardTrim = 10

function Sims2Calendar.EventCardHeight(index)
    if index == 1 then
        return Sims2Calendar.EventHeight
    end
    return Sims2Calendar.EventHeight - Sims2Calendar.EventCardTrim
end
Sims2Calendar.VacationCardHeight = 128

Sims2Calendar.Images = {
    card = "{499db772,cb002265}",
    faceBack = "{499db772,000b0358}",
    cardPast = "Sims2Calendar/assets/card_past.png",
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
        vacation = { image = "{499db772,ca1e5025}", width = 40, height = 44 }
    },
    headerSeasonIcons = {
        [0] = "{499db772,dafe0103}",
        [1] = "{499db772,ca1e5027}",
        [2] = "{499db772,dafe0102}",
        [3] = "{499db772,dafe0104}",
    },
    eventSmallIcons = {
        graduation = "{499db772,ca1e5028}",
        birthday = "{499db772,ca1e5029}",
        anniversary = "{499db772,ca1e5030}",
        wedding = "{499db772,ca1e5031}",
    },
    eventSmallIcon = "{499db772,ca1e5032}",
    vacationSmallIcon = "{499db772,ca1e5033}",
    bigEventSmallIcons = {
        graduation = "{499db772,ca1e503b}",
        birthday = "{499db772,ca1e503a}",
        anniversary = "{499db772,ca1e5039}",
        wedding = "{499db772,ca1e503d}",
    },
    bigEventSmallIcon = "{499db772,ca1e5038}",
    bigVacationSmallIcon = "{499db772,ca1e503c}",
    seasonIcons = {
        "Sims2Calendar/assets/flower_spring_30_faded.png",
        "Sims2Calendar/assets/sun_summer_40_faded.png",
        "Sims2Calendar/assets/leaf_autumn_30_faded.png",
        "Sims2Calendar/assets/snow_winter_40_faded.png" 
    },
}

Sims2Calendar.SeasonImages = {
    [0] = { card = "Sims2Calendar/assets/card_spring_60.png", strip = "Sims2Calendar/assets/icon_cards/sub_card_spring.png",
        bigStrip = "Sims2Calendar/assets/icon_cards/sub_card_spring_36.png" },
    [1] = { card = "Sims2Calendar/assets/card_summer_60.png", strip = "Sims2Calendar/assets/icon_cards/sub_card_summer.png",
        bigStrip = "Sims2Calendar/assets/icon_cards/sub_card_summer_36.png" },
    [2] = { card = "Sims2Calendar/assets/card_fall_60.png", strip = "Sims2Calendar/assets/icon_cards/sub_card_fall.png",
        bigStrip = "Sims2Calendar/assets/icon_cards/sub_card_fall_36.png" },
    [3] = { card = "Sims2Calendar/assets/card_winter_60.png", strip = "Sims2Calendar/assets/icon_cards/sub_card_winter.png",
        bigStrip = "Sims2Calendar/assets/icon_cards/sub_card_winter_36.png" },
}

function Sims2Calendar.SeasonImage(season, part, fallback)
    local images = season and Sims2Calendar.SeasonImages[season]
    return images and images[part] or fallback
end

Sims2Calendar.WindowSizes = {
    medium = { cellWidth = 110, rowHeight = 122, seasonIconSize = 88, seasonIconShift = 20 },
    big = { cellWidth = 130, rowHeight = 144, seasonIconSize = 104, seasonIconShift = 20 },
    verybig = { cellWidth = 150, rowHeight = 166, seasonIconSize = 104, seasonIconShift = 40 },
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
    grid.bigIcons = size ~= "medium" and Sims2Calendar.BigSectionIcons()
    grid.stripHeight = Sims2Calendar.CardStripHeight
    grid.stripPart = "strip"
    grid.stripIconSize = Sims2Calendar.StripIconSize
    grid.stripIconStep = Sims2Calendar.StripIconStep
    if grid.bigIcons then
        grid.stripHeight = Sims2Calendar.BigCardStripHeight
        grid.stripPart = "bigStrip"
        grid.stripIconSize = Sims2Calendar.BigStripIconSize
        grid.stripIconStep = Sims2Calendar.BigStripIconStep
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
        { icon = "work", image = icons.work, tip = "Work" },
        { icon = "birthday", image = icons.birthday },
    }
end

function Sims2Calendar.DayIconKind(item)
    if item.kind == "privateSchool" or item.kind == "school" then
        return "work"
    end
    return item.kind
end

function Sims2Calendar.RowIconVariants(sims)
    local icons = Sims2Calendar.Images.scheduleIcons
    local variants = { { icon = "birthday", image = icons.birthday }, { icon = "work", image = icons.work, tip = Sims2Calendar.T("tip.work") } }
    local seen = { birthday = true }
    for index = 1, table.getn(sims or {}) do
        local job = sims[index].job
        if job and not seen[Sims2Calendar.JobIconKey(job)] then
            local key = Sims2Calendar.JobIconKey(job)
            local image = icons.work
            local jobIcon = Sims2Calendar.JobIcon(job)
            if jobIcon then
                image = { image = jobIcon, width = Sims2Calendar.DayIconSize, height = Sims2Calendar.DayIconSize }
            end
            seen[key] = true
            table.insert(variants, { icon = key, image = image,
                tip = Sims2Calendar.Tooltip(Sims2Calendar.JobName(job), Sims2Calendar.T("tip.career")) })
        end
    end
    local extra = Sims2Calendar.Mode().RowIconVariants(sims)
    for index = 1, table.getn(extra) do
        table.insert(variants, extra[index])
    end
    table.insert(variants, { icon = "privateSchool", image = icons.privateSchool, tip = Sims2Calendar.T("tip.privateSchool") })
    table.insert(variants, { icon = "school", image = icons.school, tip = Sims2Calendar.T("tip.publicSchool") })
    return variants
end

function Sims2Calendar.DayIconSlots(grid)
    return math.max(1, math.floor((grid.cellWidth - Sims2Calendar.DayIconRight - Sims2Calendar.DayIconSize) /
        Sims2Calendar.DayIconStep) + 1)
end

function Sims2Calendar.DayIconName(slot, variant, row, column)
    return Sims2Calendar.CellName("dayIcon" .. slot .. "_" .. variant, row, column)
end

function Sims2Calendar.DayTipName(slot, variant, row, column)
    return Sims2Calendar.CellName("dayTip" .. slot .. "_" .. variant, row, column)
end

function Sims2Calendar.RowIconName(index, slot, variant)
    return "scheduleIcon_" .. index .. "_" .. slot .. "_" .. variant
end

Sims2Calendar.rowIconAreas = {}

function Sims2Calendar.RowIconImages(L, index, left, top)
    local images = {}
    local size = Sims2Calendar.RowIconSize
    local variants = Sims2Calendar.rowIconVariants or {}
    for slot = 0, Sims2Calendar.RowIconSlots - 1 do
        local slotLeft = left - (slot + 1) * size - slot * (Sims2Calendar.RowIconStep - size)
        for variant = 1, table.getn(variants) do
            local image = variants[variant].image
            local name = Sims2Calendar.RowIconName(index, slot, variant)
            local imageArea = { slotLeft + math.floor((size - image.width) / 2),
                top + math.floor((Sims2Calendar.ScheduleRowHeight - image.height) / 2), image.width, image.height }
            Sims2Calendar.rowIconAreas[name] = imageArea
            table.insert(images, L.Image({ id = name, x = imageArea[1], y = imageArea[2], width = imageArea[3],
                height = imageArea[4], image = image.image, visible = false, edge = false }))
            if variants[variant].tip then
                local tipArea = { slotLeft, top + math.floor((Sims2Calendar.ScheduleRowHeight - size) / 2), size, size }
                Sims2Calendar.rowIconAreas[name .. "Tip"] = tipArea
                table.insert(images, L.Tip({ id = name .. "Tip", x = tipArea[1], y = tipArea[2], width = tipArea[3],
                    height = tipArea[4], tip = variants[variant].tip, visible = false }))
            end
        end
    end
    return images
end

Sims2Calendar.FaceSize = 34
Sims2Calendar.FaceStep = 44

function Sims2Calendar.FaceName(index, slot)
    return "sideFace_" .. index .. "_" .. slot
end

function Sims2Calendar.SideLine(L, index, sideWidth)
    local icons = Sims2Calendar.Images.scheduleIcons
    local right = sideWidth - 8
    local top = Sims2Calendar.SideLineTop
    local textWidth = right - 50 - Sims2Calendar.RowIconSlots * Sims2Calendar.RowIconStep
    local children = {
        L.Image({ id = "sideHeadWork_" .. index, x = 8, y = 0, width = icons.work.width, height = icons.work.height,
            image = icons.work.image, edge = false, visible = false }),
        L.Image({ id = "sideHeadBirthday_" .. index, x = 8, y = 0, width = icons.birthday.width,
            height = icons.birthday.height, image = icons.birthday.image, edge = false, visible = false }),
        L.Image({ id = "sideHeadSchool_" .. index, x = 10, y = 4, width = icons.school.width,
            height = icons.school.height, image = icons.school.image, edge = false, visible = false }),
        L.Text({ id = "sideHeadTitle_" .. index, x = 54, y = 8, width = right - 54, height = 30,
            font = "GenSubHeader", align = "leftcenter", wrapped = false, visible = false }),
        L.Separator({ id = "sideHeadLine_" .. index, x = 8, y = Sims2Calendar.SideHeadHeight - 2, width = right - 8,
            visible = false }),
        L.Image({ id = "scheduleSimBack_" .. index, x = 6, y = top - 2, width = 38, height = 38,
            image = Sims2Calendar.Images.faceBack, visible = false }),
        L.Image({ id = "scheduleSim_" .. index, x = 8, y = top, width = 34, height = 34, edge = false, visible = false }),
        L.Text({ id = "scheduleName_" .. index, x = 50, y = top - 2, width = textWidth, height = 20, wrapped = false,
            visible = false }),
        L.Text({ id = "scheduleText_" .. index, x = 50, y = top + 16, width = textWidth, height = 20,
            font = "DefaultFont11", wrapped = false, visible = false }),
    }
    for number = 2, Sims2Calendar.SideTextLines do
        table.insert(children, L.Text({ id = "scheduleText" .. number .. "_" .. index, x = 50,
            y = top + 16 + (Sims2Calendar.SideExtraHeight + 2) * (number - 1), width = textWidth, height = 20,
            font = "DefaultFont11", wrapped = false, visible = false }))
    end
    Sims2Calendar.sideLineWidth = sideWidth
    Sims2Calendar.sideTextWidth = textWidth
    table.insert(children, L.Image({ id = "sideLineSelected_" .. index,
        x = -Sims2Calendar.SideSelectedOutset, y = -Sims2Calendar.SideSelectedOutset,
        width = sideWidth + Sims2Calendar.SideSelectedOutset * 2,
        height = Sims2Calendar.SideHeadHeight + Sims2Calendar.SideSelectedOutset * 2, image = Sims2Calendar.Images.selected, visible = false }))
    table.insert(children, L.Button({ id = "sideLineButton_" .. index, x = 0, y = 0, width = sideWidth,
        height = Sims2Calendar.SideHeadHeight, text = "Select", image = false, visible = false }))
    local rowIcons = Sims2Calendar.RowIconImages(L, index, right, top)
    for icon = 1, table.getn(rowIcons) do
        table.insert(children, rowIcons[icon])
    end
    Sims2Calendar.faceSlots = math.max(1, math.floor((right - 8 - Sims2Calendar.FaceSize) / Sims2Calendar.FaceStep) + 1)
    for slot = 1, Sims2Calendar.faceSlots do
        local faceLeft = 8 + (slot - 1) * Sims2Calendar.FaceStep
        local face = Sims2Calendar.FaceName(index, slot)
        local outset = Sims2Calendar.SideSelectedOutset + 2
        table.insert(children, L.Image({ id = face .. "Selected", x = faceLeft - outset, y = top - outset,
            width = Sims2Calendar.FaceSize + outset * 2, height = Sims2Calendar.FaceSize + outset * 2,
            image = Sims2Calendar.Images.selected, visible = false }))
        table.insert(children, L.Image({ id = face .. "Back", x = faceLeft - 2, y = top - 2,
            width = Sims2Calendar.FaceSize + 4, height = Sims2Calendar.FaceSize + 4,
            image = Sims2Calendar.Images.faceBack, visible = false }))
        table.insert(children, L.Image({ id = face, x = faceLeft, y = top, width = Sims2Calendar.FaceSize,
            height = Sims2Calendar.FaceSize, edge = false, visible = false }))
        table.insert(children, L.Tip({ id = face .. "Tip", x = faceLeft, y = top, width = Sims2Calendar.FaceSize,
            height = Sims2Calendar.FaceSize, visible = false }))
    end
    return L.Group({ id = "sideLine_" .. index, height = Sims2Calendar.SideHeadHeight, visible = false,
        children = children })
end

Sims2Calendar.PlanBlocked = {
    past = "blocked.past",
    full = "blocked.planFull",
    vacation = "blocked.planVacation",
    late = "blocked.planLate",
}

Sims2Calendar.BookBlocked = {
    past = "blocked.past",
    event = "blocked.bookEvent",
    vacation = "blocked.bookVacation",
    noDestination = "blocked.bookNoDestination",
}

function Sims2Calendar.AddBlockedTips(L, group, name, reasons, sideWidth)
    for reason, text in pairs(reasons) do
        table.insert(group, L.Tip({ id = name .. reason, x = sideWidth - 38, y = 8, width = 30, height = 30,
            tip = Sims2Calendar.T(text), visible = false }))
    end
    return group
end

function Sims2Calendar.PlanGroup(L, grid, sideWidth, inner)
    local images = Sims2Calendar.Images
    return L.Group({ id = "planGroup", height = Sims2Calendar.PlanHeight, children = Sims2Calendar.AddBlockedTips(L, {
        L.Image({ id = "planIcon", x = 8, y = 0, width = 40, height = 44, image = "{499db772,ca1e5026}",
            edge = false }),
        L.Text({ id = "planLabel", x = 54, y = 8, width = inner - 84, height = 30,
            text = Sims2Calendar.T("side.planEvent"), font = "GenSubHeader", align = "leftcenter", wrapped = false }),
        L.Button({ id = "plan", x = sideWidth - 38, y = 8, width = 30, height = 30, text = Sims2Calendar.T("side.planEvent"),
            tip = Sims2Calendar.T("side.planEvent"), image = images.plus, showCaption = false }),
        L.Button({ id = "planDisabled", x = sideWidth - 38, y = 8, width = 30, height = 30, text = Sims2Calendar.T("side.planEvent"),
            image = images.plus, showCaption = false, enabled = false, visible = false }),
    }, "planBlocked_", Sims2Calendar.PlanBlocked, sideWidth) })
end

function Sims2Calendar.VacationGroup(L, grid, sideWidth, inner)
    local images = Sims2Calendar.Images
    return L.Group({ id = "vacationGroup", height = Sims2Calendar.PlanHeight, children = Sims2Calendar.AddBlockedTips(L, {
        L.Image({ id = "vacationIcon", x = 8, y = 0, width = 40, height = 44, image = "{499db772,acdc3064}",
            edge = false }),
        L.Text({ id = "vacationLabel", x = 54, y = 8, width = inner - 84, height = 30,
            text = Sims2Calendar.T("side.bookVacation"), font = "GenSubHeader", align = "leftcenter", wrapped = false }),
        L.Button({ id = "vacation", x = sideWidth - 38, y = 8, width = 30, height = 30, text = Sims2Calendar.T("side.bookVacation"),
            tip = Sims2Calendar.T("side.bookVacation"), image = images.plus, showCaption = false, visible = false }),
        L.Button({ id = "vacationDisabled", x = sideWidth - 38, y = 8, width = 30, height = 30, text = Sims2Calendar.T("side.bookVacation"),
            image = images.plus, showCaption = false, enabled = false, visible = false }),
    }, "bookBlocked_", Sims2Calendar.BookBlocked, sideWidth) })
end

function Sims2Calendar.EventCard(L, grid, sideWidth, inner, index)
    local images = Sims2Calendar.Images
    local iconLeft = sideWidth - 46
    local suffix = "_" .. index
    local top = index == 1 and 0 or -Sims2Calendar.EventCardTrim
    local children = {}
    if index == 1 then
        table.insert(children, L.Separator({ x = 8, y = 0, width = inner }))
    end
    table.insert(children, L.Image({ id = "eventIcon_party" .. suffix, x = iconLeft, y = top + 48, width = grid.iconWidth,
        height = grid.iconHeight, image = images.party, visible = false, edge = false }))
    for icon = 2, 4 do
        table.insert(children, L.Image({ id = "eventIcon_" .. icon .. suffix, x = iconLeft, y = top + 48, width = grid.iconWidth,
            height = grid.iconHeight, image = images.eventIcons[icon], visible = false, edge = false }))
    end
    table.insert(children, L.Text({ id = "eventTitle" .. suffix, x = 8, y = top + 12, width = sideWidth - 52, height = 26,
        font = "GenSubHeader", wrapped = false }))
    table.insert(children, L.Text({ id = "eventTitleWide" .. suffix, x = 8, y = top + 12, width = inner, height = 26,
        font = "GenSubHeader", wrapped = false }))
    table.insert(children, L.Button({ id = "cancelEvent" .. suffix, x = sideWidth - 38, y = top + 12, width = 30, height = 23,
        text = "Cancel Event", tip = "Cancel Event", image = images.trash, showCaption = false }))
    table.insert(children, L.Image({ id = "eventHostBack" .. suffix, x = 6, y = top + 40, width = 48, height = 48,
        image = Sims2Calendar.Images.faceBack }))
    table.insert(children, L.Image({ id = "eventHost" .. suffix, x = 8, y = top + 42, width = 44, height = 44, edge = false }))
    table.insert(children, L.Text({ id = "eventHostName" .. suffix, x = 60, y = top + 42, width = sideWidth - 110, height = 20,
        wrapped = false }))
    table.insert(children, L.Text({ id = "eventStart" .. suffix, x = 60, y = top + 62, width = sideWidth - 110, height = 20,
        wrapped = false }))
    table.insert(children, L.Text({ id = "eventInfo" .. suffix, x = 60, y = top + 82, width = sideWidth - 110, height = 20,
        wrapped = false }))
    return L.Group({ id = "eventCard" .. suffix, height = Sims2Calendar.EventCardHeight(index), children = children })
end

function Sims2Calendar.VacationCard(L, grid, sideWidth, inner)
    local children = {
        L.Separator({ x = 8, y = 0, width = inner }),
         L.Text({ id = "vacationTitle", x = 8, y = 12, width = sideWidth - 52, height = 26,
            font = "GenSubHeader", wrapped = false }),
        L.Button({ id = "cancelVacation", x = sideWidth - 38, y = 12, width = 30, height = 23,
            text = "Cancel Vacation", tip = "Cancel Vacation", image = Sims2Calendar.Images.trash, showCaption = false }),
        L.Image({ id = "vacationDest_0", x = 8, y = 42, width = 40, height = 44,
            image = Sims2Calendar.Images.scheduleIcons.vacation.image, visible = false, edge = false }),
        L.Text({ id = "vacationBookerName", x = 60, y = 42, width = sideWidth - 70, height = 20, wrapped = false }),
        L.Text({ id = "vacationPlace", x = 60, y = 62, width = sideWidth - 70, height = 20, wrapped = false }),
        L.Text({ id = "vacationLength", x = 60, y = 82, width = sideWidth - 70, height = 20, wrapped = false }),
        L.Text({ id = "vacationStart", x = 60, y = 102, width = sideWidth - 70, height = 20, wrapped = false }),
    }
    for hoodType, destination in pairs(Sims2Calendar.VacationDestinations) do
        table.insert(children, L.Image({ id = "vacationDest_" .. hoodType, x = 8, y = 42, width = 40, height = 44,
            image = destination.icon, visible = false, edge = false }))
    end
    return L.Group({ id = "vacationCard", height = Sims2Calendar.VacationCardHeight, children = children })
end

function Sims2Calendar.AddSidePanel(L, grid, season, children)
    local sideLeft = 24
    local sideWidth = grid.left - 16 - sideLeft
    local sideTop = 100
    local sideBottom = grid.rowTop + Sims2Calendar.WeeksShown * (grid.rowHeight + grid.rowGap) - grid.rowGap
    local stackTop = sideTop + 6
    local gap = Sims2Calendar.SideGap
    local sideHeight = sideBottom - stackTop
    local lineStep = Sims2Calendar.SideHeadHeight + gap
    local lines = math.max(3, math.floor((sideHeight + gap) / lineStep))
    Sims2Calendar.sideLineCount = lines
    Sims2Calendar.sideHeight = sideHeight
    Sims2Calendar.eventNeed = math.max(102, 48 + grid.iconHeight)
    Sims2Calendar.eventLineChars = math.floor((sideWidth - 110) / 7)
    local inner = sideWidth - 16

    local side = {}
    for index = 1, lines do
        table.insert(side, Sims2Calendar.SideLine(L, index, sideWidth))
    end
    table.insert(side, Sims2Calendar.PlanGroup(L, grid, sideWidth, inner))
    for index = 1, Sims2Calendar.EventCards do
        table.insert(side, Sims2Calendar.EventCard(L, grid, sideWidth, inner, index))
    end
    table.insert(side, Sims2Calendar.VacationGroup(L, grid, sideWidth, inner))
    table.insert(side, Sims2Calendar.VacationCard(L, grid, sideWidth, inner))
    table.insert(children, L.Text({ id = "weekday", x = sideLeft, y = 20, width = sideWidth, height = 30,
        font = "GenHeader", align = "center", wrapped = false }))
    table.insert(children, L.Text({ id = "season", x = sideLeft, y = 44, width = sideWidth, height = 24,
        font = "GenSubHeader", align = "center", wrapped = false }))
    table.insert(children, L.Text({ id = "weekdayCentered", x = sideLeft, y = 34, width = sideWidth, height = 30,
        font = "GenHeader", align = "center", wrapped = false, visible = false }))
    table.insert(children, L.Text({ id = "seasonCentered", x = sideLeft, y = 58, width = sideWidth, height = 24,
        font = "GenSubHeader", align = "center", wrapped = false, visible = false }))
    for index = 0, Sims2Calendar.SeasonCount - 1 do
        table.insert(children, L.Image({ id = "headerSeason_" .. index, x = sideLeft + 8, y = 36, width = 40, height = 44,
            image = Sims2Calendar.Images.headerSeasonIcons[index], edge = false, visible = false }))
        table.insert(children, L.Tip({ id = "headerSeasonTip_" .. index, x = sideLeft + 8, y = 36, width = 40, height = 44,
            tip = Sims2Calendar.SeasonName(index), visible = false }))
    end
    local weatherSize = Sims2Calendar.WeatherIconSize
    local weatherLeft = sideLeft + math.floor(sideWidth / 2) - 42
    local weatherTop = 72
    Sims2Calendar.headerWeatherBox = { left = sideLeft + 8, right = sideLeft + sideWidth - 25,
        center = sideLeft + math.floor(sideWidth / 2), iconLeft = weatherLeft, top = weatherTop, size = weatherSize, gap = 4 }
    for icon, image in pairs(Sims2Calendar.WeatherHeaderImages) do
        table.insert(children, L.Image({ id = "headerWeather_" .. icon, x = weatherLeft, y = weatherTop,
            width = weatherSize, height = weatherSize, image = image, edge = false, visible = false }))
    end
    table.insert(children, L.Text({ id = "headerWeatherText", x = weatherLeft + weatherSize + 4, y = weatherTop,
        width = sideWidth - (weatherLeft - sideLeft) - weatherSize - 4, height = weatherSize, font = "DefaultFont11",
        align = "leftcenter", wrapped = false }))
    local ranges = Sims2Calendar.TemperatureRanges
    for index = 1, table.getn(ranges) do
        local range = ranges[index]
        table.insert(children, L.Image({ id = "headerTemperature_" .. index, x = sideLeft + sideWidth - 21, y = 44,
            width = 21, height = 52, image = range.image, edge = false, visible = false }))
        table.insert(children, L.Tip({ id = "headerTemperatureTip_" .. index, x = sideLeft + sideWidth - 21, y = 44,
            width = 21, height = 52, tip = Sims2Calendar.Tooltip(Sims2Calendar.T("tip.temperature"),
            Sims2Calendar.TemperatureName(index)), visible = false }))
        table.insert(children, L.Tip({ id = "headerTemperatureForecastTip_" .. index, x = sideLeft + sideWidth - 21,
            y = 44, width = 21, height = 52, tip = Sims2Calendar.Tooltip(Sims2Calendar.T("tip.temperatureForecast"),
            Sims2Calendar.T("tip.likely", { temperature = Sims2Calendar.TemperatureName(index) })),
            visible = false }))
    end
    table.insert(children, L.Image({ id = "sideCard", x = sideLeft, y = sideTop, width = sideWidth,
        height = sideBottom - sideTop, image = Sims2Calendar.Images.card, visible = season == nil }))
    local iconSize = Sims2Calendar.SeasonIconFullSize
    for index = 0, Sims2Calendar.SeasonCount - 1 do
        table.insert(children, L.Image({ id = "sideCard_" .. index, x = sideLeft, y = sideTop, width = sideWidth,
            height = sideBottom - sideTop, image = Sims2Calendar.SeasonImage(index, "card", Sims2Calendar.Images.card),
            visible = season == index }))
        table.insert(children, L.Image({ id = "sideSeasonIcon_" .. index, x = sideLeft + 6, y = sideBottom - iconSize,
            width = iconSize, height = iconSize, image = Sims2Calendar.Images.seasonIcons[index + 1], edge = false,
            visible = season == index }))
    end
    table.insert(children, L.Stack({ x = sideLeft, y = stackTop, gap = gap, children = side }))
    local barLeft = sideLeft + sideWidth + math.floor((grid.left - sideLeft - sideWidth - Sims2UI.Layout.ScrollWidth) / 2)
    table.insert(children, L.Scroll({ id = "sideScroll", x = barLeft, y = sideTop, height = sideBottom - sideTop,
        visible = false, area = { x = sideLeft, y = sideTop, width = grid.left - sideLeft, height = sideBottom - sideTop } }))
end

function Sims2Calendar.AddDayHeaders(L, grid, children)
    for column = 0, Sims2Calendar.WeekLength - 1 do
        local left = grid.left + column * (grid.cellWidth + grid.cellGap)
        table.insert(children, L.Text({ id = "header_" .. column, x = left, y = grid.headerTop,
            width = grid.cellWidth, height = grid.headerHeight, align = "center", wrapped = false }))
    end
end

function Sims2Calendar.JoinNames(names)
    local count = table.getn(names)
    if count < 2 then
        return names[1] or ""
    end
    local rest = {}
    for index = 1, count - 1 do
        table.insert(rest, names[index])
    end
    return Sims2Calendar.T("list.and", { first = table.concat(rest, ", "), last = names[count] })
end

function Sims2Calendar.Tooltip(title, text)
    return title .. "|" .. text .. "|||"
end

function Sims2Calendar.DayTips(sims, today, day)
    local names = { birthday = {}, work = {} }
    local hasWork = false
    local hasSchool = false
    local rows = Sims2Calendar.ScheduleOn(sims or {}, day, today)
    for entry = 1, table.getn(rows) do
        local seen = {}
        for item = 1, table.getn(rows[entry].items) do
            local kind = Sims2Calendar.DayIconKind(rows[entry].items[item])
            if rows[entry].items[item].kind == "work" then
                hasWork = true
            elseif kind == "work" then
                hasSchool = true
            end
            if names[kind] and not seen[kind] then
                seen[kind] = true
                table.insert(names[kind], rows[entry].sim.name)
            end
        end
    end
    local workTitle = Sims2Calendar.T("tip.work")
    if hasWork and hasSchool then
        workTitle = Sims2Calendar.T("tip.workSchool")
    elseif hasSchool then
        workTitle = Sims2Calendar.T("tip.school")
    end
    return {
        birthday = Sims2Calendar.Tooltip(Sims2Calendar.T("tip.birthday"),
            Sims2Calendar.TCount("tip.growsUp", table.getn(names.birthday), { names = Sims2Calendar.JoinNames(names.birthday) })),
        work = Sims2Calendar.Tooltip(workTitle, Sims2Calendar.JoinNames(names.work)),
    }
end

function Sims2Calendar.StripIconTop(grid, top)
    return top + math.floor((grid.stripHeight - grid.stripIconSize) / 2) + 1
end

function Sims2Calendar.StripWeatherImages(grid)
    if grid.bigIcons then
        return Sims2Calendar.WeatherBigImages
    end
    return Sims2Calendar.WeatherHeaderImages
end

function Sims2Calendar.AddWeatherIcons(L, grid, row, column, left, top, children)
    local size = grid.stripIconSize
    local iconLeft = left + grid.cellWidth - Sims2Calendar.DayIconInset - size - 2
    local iconTop = Sims2Calendar.StripIconTop(grid, top)
    for name, image in pairs(Sims2Calendar.StripWeatherImages(grid)) do
        table.insert(children, L.Image({ id = Sims2Calendar.CellName("weather_" .. name, row, column),
            x = iconLeft, y = iconTop, width = size, height = size, image = image,
            visible = false, edge = false }))
    end
end

function Sims2Calendar.AddWeatherTips(L, grid, row, column, left, top, children, forecast)
    local size = grid.stripIconSize
    local iconLeft = left + grid.cellWidth - Sims2Calendar.DayIconInset - size - 2
    local iconTop = Sims2Calendar.StripIconTop(grid, top)
    local forecastTip = Sims2Calendar.T("tip.weatherForecast")
    if forecast then
        forecastTip = Sims2Calendar.ForecastTip(forecast)
    end
    table.insert(children, L.Tip({ id = Sims2Calendar.CellName("weatherForecastTip", row, column),
        x = iconLeft, y = iconTop, width = size, height = size, tip = forecastTip, visible = false }))
    for _, kind in pairs(Sims2Calendar.WeatherKinds) do
        table.insert(children, L.Tip({ id = Sims2Calendar.CellName("weatherTip" .. kind, row, column),
            x = iconLeft, y = iconTop, width = size, height = size,
            tip = Sims2Calendar.Tooltip(Sims2Calendar.T("tip.currentWeather"), Sims2Calendar.WeatherKindName(kind)),
            visible = false }))
    end
end

function Sims2Calendar.EventSmallIcon(event, grid)
    local images = Sims2Calendar.Images
    local key = event and Sims2Calendar.TypeKey(event.type)
    if grid.bigIcons then
        return images.bigEventSmallIcons[key or ""] or images.bigEventSmallIcon
    end
    return images.eventSmallIcons[key or ""] or images.eventSmallIcon
end

function Sims2Calendar.AddStripIcons(L, grid, row, column, left, top, children, event)
    local size = grid.stripIconSize
    local iconLeft = left + Sims2Calendar.StripIconInset
    local iconTop = Sims2Calendar.StripIconTop(grid, top)
    table.insert(children, L.Image({ id = Sims2Calendar.CellName("eventSmall", row, column), x = iconLeft, y = iconTop,
        width = size, height = size, image = Sims2Calendar.EventSmallIcon(event, grid), visible = false, edge = false }))
    for slot = 0, 1 do
        table.insert(children, L.Image({ id = Sims2Calendar.CellName("vacationSmall" .. slot, row, column),
            x = iconLeft + slot * grid.stripIconStep, y = iconTop, width = size, height = size,
            image = grid.bigIcons and Sims2Calendar.Images.bigVacationSmallIcon or Sims2Calendar.Images.vacationSmallIcon,
            visible = false, edge = false }))
    end
end

function Sims2Calendar.AddStripTips(L, grid, row, column, left, top, children, dayEvents)
    local size = grid.stripIconSize
    local iconLeft = left + Sims2Calendar.StripIconInset
    local iconTop = Sims2Calendar.StripIconTop(grid, top)
    local eventTip = Sims2Calendar.T("tip.event")
    local count = table.getn(dayEvents)
    if count == 1 then
        local event = dayEvents[1]
        eventTip = Sims2Calendar.Tooltip(Sims2Calendar.CardName(event.type), Sims2Calendar.HourText(event.hour, event.minute))
    elseif count > 1 then
        local parts = {}
        for index = 1, count do
            local event = dayEvents[index]
            parts[index] = Sims2Calendar.CardName(event.type) .. " " .. Sims2Calendar.HourText(event.hour, event.minute)
        end
        eventTip = Sims2Calendar.Tooltip(Sims2Calendar.T("tip.events"), table.concat(parts, ", "))
    end
    table.insert(children, L.Tip({ id = Sims2Calendar.CellName("eventSmallTip", row, column), x = iconLeft, y = iconTop,
        width = size, height = size, tip = eventTip, visible = false }))
    for slot = 0, 1 do
        table.insert(children, L.Tip({ id = Sims2Calendar.CellName("vacationSmallTip" .. slot, row, column),
            x = iconLeft + slot * grid.stripIconStep, y = iconTop, width = size, height = size,
            tip = Sims2Calendar.T("tip.vacation"), visible = false }))
    end
end

function Sims2Calendar.AddDayCell(L, grid, today, row, column, children, sims, events)
    local images = Sims2Calendar.Images
    local top = grid.rowTop + row * (grid.rowHeight + grid.rowGap)
    local mode = Sims2Calendar.Mode()
    local left = mode.CellLeft(grid, row, column)
    grid = mode.CellGrid(grid, row, column)
    local day = today and Sims2Calendar.DayAt(today, Sims2Calendar.CellOffset(today, row, column))
    local dayEvents = day and Sims2Calendar.EventsOnDay(events or {}, today.family, day.dayNumber) or {}
    local event = dayEvents[1]
    local card = Sims2Calendar.SeasonImage(day and day.season, "card", images.card)
    if day and day.offset < 0 then
        card = images.cardPast
    end
    table.insert(children, L.Image({ id = Sims2Calendar.CellName("card", row, column), x = left, y = top,
        width = grid.cellWidth, height = grid.rowHeight, image = card }))
    for season = 0, Sims2Calendar.SeasonCount - 1 do
        table.insert(children, L.Image({ id = Sims2Calendar.CellName("strip" .. season, row, column),
            x = left, y = top, width = grid.cellWidth, height = grid.stripHeight,
            image = Sims2Calendar.SeasonImage(season, grid.stripPart), visible = false }))
    end

    local seasonLeft = left + grid.cellWidth - grid.seasonIconInset - grid.seasonIconSize - grid.seasonIconShift
    local seasonTop = top + grid.rowHeight - grid.seasonIconInset - grid.seasonIconSize
    for season = 0, Sims2Calendar.SeasonCount - 1 do
        table.insert(children, L.Image({ id = Sims2Calendar.CellName("seasonIcon" .. season, row, column),
            x = seasonLeft, y = seasonTop, width = grid.seasonIconSize, height = grid.seasonIconSize,
            image = Sims2Calendar.SizedImage(images.seasonIcons[season + 1], grid.seasonIconSize), visible = false,
            edge = false }))
    end

    Sims2Calendar.AddWeatherIcons(L, grid, row, column, left, top, children)
    Sims2Calendar.AddStripIcons(L, grid, row, column, left, top, children, event)

    local size = Sims2Calendar.DayIconSize
    local iconTop = top + grid.rowHeight - Sims2Calendar.DayIconInset - size
    local variants = Sims2Calendar.dayIconVariants
    for slot = 0, Sims2Calendar.dayIconSlots - 1 do
        local slotLeft = left + grid.cellWidth - Sims2Calendar.DayIconRight - size - slot * Sims2Calendar.DayIconStep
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
    local outset = Sims2Calendar.SelectedOutset
    table.insert(children, L.Image({ id = Sims2Calendar.CellName("selected", row, column), x = left - outset,
        y = top - outset, width = grid.cellWidth + outset * 2, height = grid.rowHeight + outset * 2,
        image = images.selected, visible = false }))
    local labelTop = top + grid.stripHeight + 2
    table.insert(children, L.Text({ id = Sims2Calendar.CellName("label", row, column), x = left + 4,
        y = labelTop, width = grid.cellWidth - 8,
        height = top + grid.rowHeight - grid.iconHeight - grid.iconInset - labelTop }))
    table.insert(children, L.Button({ id = Sims2Calendar.CellName("day", row, column), x = left, y = top,
        width = grid.cellWidth, height = grid.rowHeight, text = "Select day", image = false }))
    local forecast = day and day.offset > 0 and Sims2Calendar.calendarForecast and Sims2Calendar.calendarForecast[day.offset]
    Sims2Calendar.AddWeatherTips(L, grid, row, column, left, top, children, forecast)
    Sims2Calendar.AddStripTips(L, grid, row, column, left, top, children, dayEvents)
    local tips = day and Sims2Calendar.DayTips(sims, today, day) or {}
    for slot = 0, Sims2Calendar.dayIconSlots - 1 do
        local slotLeft = left + grid.cellWidth - Sims2Calendar.DayIconRight - size - slot * Sims2Calendar.DayIconStep
        for variant = 1, table.getn(variants) do
            local tip = tips[variants[variant].icon] or variants[variant].tip
            table.insert(children, L.Tip({ id = Sims2Calendar.DayTipName(slot, variant, row, column),
                x = slotLeft, y = iconTop, width = size, height = size, tip = tip, visible = false }))
        end
    end
end

function Sims2Calendar.NameRecorder(L, names)
    local recorder = {}
    setmetatable(recorder, { __index = function(_, key)
        local value = L[key]
        if type(value) ~= "function" then
            return value
        end
        return function(...)
            local options = arg[1]
            if type(options) == "table" and options.id then
                table.insert(names, options.id)
            end
            return value(unpack(arg))
        end
    end })
    return recorder
end

function Sims2Calendar.AddCalendarCells(L, grid, today, children, sims, events)
    local names = {}
    local recorder = Sims2Calendar.NameRecorder(L, names)
    local mode = Sims2Calendar.Mode()
    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column = 0, mode.Columns() - 1 do
            if mode.HasCell(row, column) then
                Sims2Calendar.AddDayCell(recorder, grid, today, row, column, children, sims, events)
            end
        end
    end
    Sims2Calendar.cellControls = names
end

function Sims2Calendar.ReplaceCalendarCells(window, today)
    local grid = Sims2Calendar.calendarGrid
    if not grid or not S2UI_AddControls then
        return false
    end
    local names = Sims2Calendar.cellControls or {}
    for index = 1, table.getn(names) do
        Sims2UI.RemoveControl(window, names[index])
    end
    local found, sims = pcall(Sims2Calendar.ScheduleSims, today)
    local events = Sims2Calendar.Try(function() return Sims2Calendar.LoadEvents(today) end) or {}
    local children = {}
    Sims2Calendar.AddCalendarCells(Sims2UI.Layout, grid, today, children, found and sims or {}, events)
    local added, problem = Sims2UI.AddControls(window, children)
    if not added then
        Sims2Calendar.LogProblem("replace calendar cards", problem)
        return false
    end
    return true
end

function Sims2Calendar.BuildCalendarLayout(sims, today)
    local L = Sims2UI.Layout
    local grid = Sims2Calendar.CalendarGrid()
    local season = today and today.season
    Sims2Calendar.dayIconVariants = Sims2Calendar.DayIconVariants()
    Sims2Calendar.dayIconSlots = Sims2Calendar.DayIconSlots(grid)
    Sims2Calendar.rowIconVariants = Sims2Calendar.RowIconVariants(sims)
    local events = today and Sims2Calendar.Try(function() return Sims2Calendar.LoadEvents(today) end) or {}
    Sims2Calendar.calendarForecast = today and Sims2Calendar.CalendarForecast() or nil
    local mode = Sims2Calendar.Mode()
    grid.width = mode.GridWidth(grid)

    local children = {
        L.Text({ id = "title", x = 24, y = 18, width = grid.width - 48, height = 37, text = mode.Title(),
            font = "GenHeader", align = "centertop", wrapped = false }),
        L.Text({ x = grid.width - 184, y = grid.height - 36, width = 160, height = 24,
            text = "v" .. Sims2Calendar.Version, font = "DefaultFont11", align = "rightcenter", wrapped = false }),
    }
    Sims2Calendar.AddSidePanel(L, grid, season, children)
    mode.AddHeaders(L, grid, children)
    Sims2Calendar.calendarGrid = grid
    Sims2Calendar.AddCalendarCells(L, grid, today, children, sims, events)
    return L.Window({ width = grid.width, height = grid.height, children = children,
        background = Sims2Calendar.SeasonImage(season, "window") })
end

Sims2Calendar.HostsPerRow = 6
Sims2Calendar.HostTile = 64
Sims2Calendar.HostThumbnailInset = 6


--- the sim thumbnail tiles
function Sims2Calendar.AddSimTiles(L, children, names, windowWidth, top)
    local images = Sims2Calendar.Images
    local middle = math.floor(windowWidth / 2)
    local tile = Sims2Calendar.HostTile
    local inset = Sims2Calendar.HostThumbnailInset
    local gap = 14
    local rowHeight = tile + 30
    local perRow = Sims2Calendar.HostsPerRow
    local count = table.getn(names)
    local rows = math.max(1, math.floor((count + perRow - 1) / perRow))
    for index = 1, count do
        local row = math.floor((index - 1) / perRow)
        local inRow = math.min(perRow, count - row * perRow)
        local rowLeft = middle - math.floor((inRow * tile + (inRow - 1) * gap) / 2)
        local left = rowLeft + math.mod(index - 1, perRow) * (tile + gap)
        local tileTop = top + row * rowHeight
        table.insert(children, L.Image({ id = "hostCard_" .. index, x = left, y = tileTop, width = tile,
            height = tile, image = images.card }))
        table.insert(children, L.Image({ id = "hostSelected_" .. index, x = left, y = tileTop, width = tile,
            height = tile, image = images.selected, visible = false }))
        table.insert(children, L.Image({ id = "hostThumbnail_" .. index, x = left + inset, y = tileTop + inset,
            width = tile - inset * 2, height = tile - inset * 2, edge = false }))
        table.insert(children, L.Button({ id = "host_" .. index, x = left, y = tileTop, width = tile,
            height = tile, text = names[index], tip = names[index], image = false }))
        table.insert(children, L.Text({ id = "hostName_" .. index, x = left - 7, y = tileTop + tile + 3,
            width = tile + 14, height = 20, text = names[index], align = "center", wrapped = false }))
    end
    return top + rows * rowHeight
end

function Sims2Calendar.BuildAddEventLayout(hostNames)
    local L = Sims2UI.Layout
    local images = Sims2Calendar.Images
    local windowWidth = 600
    local textWidth = windowWidth - 48
    local middle = math.floor(windowWidth / 2)
    local children = {
        L.Text({ id = "title", x = 24, y = 18, width = textWidth, height = 37, text = Sims2Calendar.T("addEvent.title"),
            font = "GenHeader", align = "centertop", wrapped = false }),
        L.Text({ id = "hostLabel", x = 24, y = 60, width = textWidth, height = 24, text = Sims2Calendar.T("addEvent.who"),
            font = "GenSubHeader", align = "center", wrapped = false }),
    }

    local typesTop = Sims2Calendar.AddSimTiles(L, children, hostNames, windowWidth, 90) + 10
    local function Picker(name, label, top, previousId, valueId, nextId, previousTip, nextTip, halfWidth)
        table.insert(children, L.Text({ id = name .. "Label", x = 24, y = top, width = textWidth, height = 24,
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

    local typeBottom = Picker("Event", Sims2Calendar.T("addEvent.event"), typesTop, "previousType", "type", "nextType",
        Sims2Calendar.T("addEvent.previous"), Sims2Calendar.T("addEvent.next"), 110)
    local honeymoonHeight = 24
    local honeymoon = L.Group({ id = "honeymoonRow", height = honeymoonHeight, visible = false, children = {
        L.Checkbox({ id = "honeymoon", x = middle - 90, y = 5, width = 20, height = 14 }),
        L.Text({ id = "honeymoonLabel", x = middle - 64, y = 0, width = 200, height = 24,
            text = Sims2Calendar.T("addEvent.honeymoon", { price = "§800" }), wrapped = false }),
    } })

    local clock12 = not Sims2Calendar.Clock24()
    local shift = clock12 and -40 or 0
    local timeRow = 32
    local timeChildren = {
        L.Text({ id = "TimeLabel", x = 24, y = 0, width = textWidth, height = 24, text = Sims2Calendar.T("addEvent.time"),
            font = "GenSubHeader",
            align = "center", wrapped = false }),
        L.Number({ id = "eventHour", x = middle - 76 + shift, y = timeRow, min = 0, max = 23,
            value = Sims2Calendar.DefaultEventHour, tip = Sims2Calendar.T("addEvent.hour") }),
        L.Text({ id = "timeColon", x = middle - 6 + shift, y = timeRow - 2, width = 12, height = 24, text = ":",
            font = "GenSubHeader", align = "center", wrapped = false }),
        L.Number({ id = "eventMinute", x = middle + 10 + shift, y = timeRow, min = 0, max = 59, step = 10, snap = true,
            pad = 2, value = 0, tip = Sims2Calendar.T("addEvent.minutes") }),
        L.Text({ id = "fixedTime", x = 24, y = timeRow - 2, width = textWidth, height = 24, text = "",
            font = "GenSubHeader", align = "center", wrapped = false, visible = false }),
    }
    if clock12 then
        local left = middle + 50
        table.insert(timeChildren, L.Image({ id = "eventAmPmFrame", x = left, y = timeRow, width = 36,
            height = L.NumberHeight, image = L.Images.NumberFrame }))
        table.insert(timeChildren, L.Text({ id = "eventAmPm", x = left, y = timeRow, width = 36,
            height = L.NumberHeight, text = Sims2Calendar.T("clock.am"), align = "center", wrapped = false }))
        table.insert(timeChildren, L.Button({ id = "eventAmPmUp", x = left + 40, y = timeRow - 2, width = 20,
            height = 14, text = Sims2Calendar.T("addEvent.amPm"), tip = Sims2Calendar.T("addEvent.amPm"), image = L.Images.NumberUp,
            showCaption = false }))
        table.insert(timeChildren, L.Button({ id = "eventAmPmDown", x = left + 40, y = timeRow + 10, width = 20,
            height = 14, text = Sims2Calendar.T("addEvent.amPm"), tip = Sims2Calendar.T("addEvent.amPm"), image = L.Images.NumberDown,
            showCaption = false }))
    end
    local timeHeight = timeRow + 30
    local time = L.Group({ id = "timeRow", height = timeHeight, children = timeChildren })

    local gap = 8
    table.insert(children, L.Stack({ x = 0, y = typeBottom + gap, gap = gap, children = { honeymoon, time } }))
    local height = typeBottom + gap + honeymoonHeight + gap + timeHeight + 56
    return L.Window({ width = windowWidth, height = height, children = children, accept = "save",
        acceptTip = Sims2Calendar.T("addEvent.save") })
end

function Sims2Calendar.HourGroups(entry, firstHour)
    local groups = {}
    for hour = firstHour, 23 do
        local kind, chance = entry.hourKind[hour], entry.hourChance[hour]
        local intense = entry.hourIntense and entry.hourIntense[hour] or false
        if chance < Sims2Calendar.HourLowChance then
            kind, intense = Sims2Calendar.WeatherKinds.None, false
        end
        local last = groups[table.getn(groups)]
        if last and last.kind == kind and last.intense == intense then
            last.to = hour
            last.high = math.max(last.high, chance)
        else
            table.insert(groups, { from = hour, to = hour, kind = kind, intense = intense, high = chance })
        end
    end
    return groups
end

function Sims2Calendar.AddHourCard(L, children, left, top, width, height, card, image, prefix, visible, number)
    local iconWidth, iconHeight, lineHeight, iconGap, partGap = 47, 45, 26, 22, 8
    local contentTop = top + math.floor((height - lineHeight - partGap - iconHeight - iconGap - 3 * lineHeight) / 2)
    local ids = { prefix .. "_card", prefix .. "_number" }
    table.insert(children, L.Image({ id = ids[1], x = left, y = top, width = width, height = height, image = image,
        visible = visible }))
    table.insert(children, L.Text({ id = ids[2], x = left + 4, y = contentTop, width = width - 8,
        height = lineHeight - 2, text = tostring(number), font = "GenSubHeader", align = "center", wrapped = false,
        visible = visible }))
    contentTop = contentTop + lineHeight + partGap
    if card.icon then
        table.insert(ids, prefix .. "_icon")
        table.insert(children, L.Image({ id = prefix .. "_icon", x = left + math.floor((width - iconWidth) / 2),
            y = contentTop, width = iconWidth, height = iconHeight, image = Sims2Calendar.WeatherCardImages[card.icon],
            edge = false, visible = visible }))
    end
    for index = 1, table.getn(card.lines) do
        local id = prefix .. "_line" .. index
        table.insert(ids, id)
        table.insert(children, L.Text({ id = id, x = left + 4,
            y = contentTop + iconHeight + iconGap + (index - 1) * lineHeight, width = width - 8,
            height = lineHeight - 2, text = card.lines[index], font = "GenSubHeader", align = "center",
            wrapped = false, visible = visible }))
    end
    return ids
end

Sims2Calendar.HourCardsPerPage = 3
Sims2Calendar.HeaderCharWidth = 6

function Sims2Calendar.BlockCards(entry)
    local kinds = Sims2Calendar.WeatherKinds
    local cards = {}
    for index = 1, Sims2Calendar.DayBlockCount do
        local block = entry.blocks and entry.blocks[index]
        local icon, name, chance = Sims2Calendar.HourIcons[kinds.None], Sims2Calendar.WeatherKindName(kinds.None), ""
        if block and block.kind == entry.kind and block.chance >= Sims2Calendar.HourLowChance and
            block.chance * 2 >= entry.chance then
            icon, name, chance = Sims2Calendar.HourIcons[block.kind], Sims2Calendar.WeatherKindName(block.kind), block.chance .. "%"
            if block.intense then
                name = Sims2Calendar.IntensityName(block.kind, Sims2Calendar.StormIntensity) or name
                if block.kind == kinds.Rain then
                    icon = "rainThunder"
                end
            end
        elseif block and block.chance >= Sims2Calendar.HourLowChance then
            chance = Sims2Calendar.T("weather.chanceOf." .. tostring(Sims2Calendar.WeatherIds[block.kind]), { chance = block.chance })
        end
        local from = (index - 1) * Sims2Calendar.BlockHours
        if icon == "sunny" and Sims2Calendar.MostlyNight(from, from + Sims2Calendar.BlockHours - 1) then
            icon = "night"
        end
        table.insert(cards, { icon = icon, lines = { name, chance, Sims2Calendar.DayBlockName(index) } })
    end
    return cards
end

function Sims2Calendar.BuildHourlyLayout(dayName, summary, summaryIcon, entry, firstHour, current, season, useBlocks,
    temperature)
    local L = Sims2UI.Layout
    local images = Sims2Calendar.Images
    local perPage, cardWidth, cardHeight, gap, minWidth = Sims2Calendar.HourCardsPerPage, 190, 220, 14, 480
    local arrowWidth, arrowHeight, arrowSpace = 20, 21, 36
    local size = Sims2Calendar.WeatherIconSize

    local cards = {}
    if current then
        table.insert(cards, current)
    end
    local groups = {}
    if useBlocks then
        local blockCards = Sims2Calendar.BlockCards(entry)
        for index = 1, table.getn(blockCards) do
            table.insert(cards, blockCards[index])
        end
    else
        groups = Sims2Calendar.HourGroups(entry, firstHour)
    end
    for index = 1, table.getn(groups) do
        local group = groups[index]
        local chance = ""
        if group.kind ~= Sims2Calendar.WeatherKinds.None then
            chance = group.high .. "%"
        end
        local icon, name = Sims2Calendar.HourIcons[group.kind], Sims2Calendar.WeatherKindName(group.kind)
        if group.intense then
            name = Sims2Calendar.IntensityName(group.kind, Sims2Calendar.StormIntensity) or name
            if group.kind == Sims2Calendar.WeatherKinds.Rain then
                icon = "rainThunder"
            end
        end
        if icon == "sunny" and Sims2Calendar.MostlyNight(group.from, group.to) then
            icon = "night"
        end
        table.insert(cards, { icon = icon, lines = { name,
            chance, Sims2Calendar.HourText(group.from) .. " - " .. Sims2Calendar.HourText(math.mod(group.to + 1, 24)) } })
    end

    local count = table.getn(cards)
    local pages = math.max(math.floor((count + perPage - 1) / perPage), 1)
    local gridWidth = perPage * cardWidth + (perPage - 1) * gap
    local windowWidth = math.max(gridWidth + 48 + 2 * arrowSpace, minWidth)
    local gridLeft = math.floor((windowWidth - gridWidth) / 2)
    local textWidth = windowWidth - 48
    local gridTop = 72
    local children = {
        L.Text({ x = 24, y = 18, width = textWidth, height = 37, text = Sims2Calendar.T("weather.forecastFor", { day = dayName }),
            font = "GenHeader", align = "centertop", wrapped = false }),
    }
    local temperatureText = summary and Sims2Calendar.TemperatureForecastText(entry)
    local temperatureBand = temperatureText and entry.temperatures[1].band
    if temperature then
        temperatureText, temperatureBand = temperature.text, temperature.band
    end
    local topCards = {}
    if summary then
        table.insert(topCards, { image = summaryIcon and Sims2Calendar.WeatherCardImages[summaryIcon], width = 47,
            height = 45, text = summary })
    end
    if temperatureText then
        table.insert(topCards, { image = Sims2Calendar.TemperatureRanges[temperatureBand].image, width = 21,
            height = 52, text = temperatureText })
    end
    local topCount = table.getn(topCards)
    if topCount > 0 then
        local boxWidth, boxHeight, boxGap, boxTop = 220, 98, 12, 62
        local boxesLeft = math.floor((windowWidth - topCount * boxWidth - (topCount - 1) * boxGap) / 2)
        for index = 1, topCount do
            local box = topCards[index]
            local left = boxesLeft + (index - 1) * (boxWidth + boxGap)
            table.insert(children, L.Image({ x = left, y = boxTop, width = boxWidth, height = boxHeight,
                image = Sims2Calendar.SeasonImage(season, "card", images.card) }))
            if box.image then
                table.insert(children, L.Image({ x = left + math.floor((boxWidth - box.width) / 2),
                    y = boxTop + 6 + math.floor((52 - box.height) / 2), width = box.width, height = box.height,
                    image = box.image, edge = false }))
            end
            table.insert(children, L.Text({ x = left + 6, y = boxTop + 62, width = boxWidth - 12, height = 26,
                text = box.text, font = "GenSubHeader", align = "center", wrapped = false }))
        end
        gridTop = boxTop + boxHeight + 16
    end
    local cardImage = Sims2Calendar.SeasonImage(season, "card", images.card)
    local pageIds = {}
    for index = 1, count do
        local page = math.floor((index - 1) / perPage) + 1
        local slot = math.mod(index - 1, perPage)
        local onPage = math.min(count - (page - 1) * perPage, perPage)
        local pageWidth = onPage * cardWidth + (onPage - 1) * gap
        local left = gridLeft + math.floor((gridWidth - pageWidth) / 2) + slot * (cardWidth + gap)
        local ids = Sims2Calendar.AddHourCard(L, children, left, gridTop, cardWidth, cardHeight, cards[index],
            cardImage, "hourCard" .. index, page == 1, index)
        pageIds[page] = pageIds[page] or {}
        for part = 1, table.getn(ids) do
            table.insert(pageIds[page], ids[part])
        end
    end
    if pages > 1 then
        local arrowTop = gridTop + math.floor((cardHeight - arrowHeight) / 2)
        local arrows = {
            { "hourPrevious", gridLeft - arrowSpace + 8, images.previous, Sims2Calendar.T("weather.previous"), false },
            { "hourNext", gridLeft + gridWidth + arrowSpace - 8 - arrowWidth, images.next, Sims2Calendar.T("weather.next"), true },
        }
        for index = 1, 2 do
            local arrow = arrows[index]
            table.insert(children, L.Button({ id = arrow[1], x = arrow[2], y = arrowTop, width = arrowWidth,
                height = arrowHeight, text = arrow[4], tip = arrow[4], image = arrow[3], showCaption = false,
                visible = arrow[5] }))
            table.insert(children, L.Button({ id = arrow[1] .. "Off", x = arrow[2], y = arrowTop, width = arrowWidth,
                height = arrowHeight, image = arrow[3], showCaption = false, enabled = false,
                visible = not arrow[5] }))
        end
    end
    return L.Window({ width = windowWidth, height = gridTop + cardHeight + 70, children = children }), pageIds
end

function Sims2Calendar.BuildBookerLayout(names)
    local L = Sims2UI.Layout
    local windowWidth = 600
    local textWidth = windowWidth - 48
    local children = {
        L.Text({ id = "title", x = 24, y = 18, width = textWidth, height = 37, text = Sims2Calendar.T("vacation.title"),
            font = "GenHeader", align = "centertop", wrapped = false }),
        L.Text({ id = "hostLabel", x = 24, y = 60, width = textWidth, height = 24, text = Sims2Calendar.T("vacation.who"),
            font = "GenSubHeader", align = "center", wrapped = false }),
    }
    local bottom = Sims2Calendar.AddSimTiles(L, children, names, windowWidth, 90)
    return L.Window({ width = windowWidth, height = bottom + 62, children = children, accept = "save",
        acceptTip = Sims2Calendar.T("vacation.choose") })
end