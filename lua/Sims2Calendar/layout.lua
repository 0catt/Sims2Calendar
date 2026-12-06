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
}

Sims2Calendar.TodayRings = 2

Sims2Calendar.Images = {
    card = "{499db772,cb002265}",
    today = "{499db772,a96d0675}",
    selected = "{499db772,ca1e5010}",
    plus = "{499db772,ac76e150}",
    trash = "{499db772,ac76e155}",
    party = "{499db772,ca1e5011}",
    events = { nil, "{499db772,ca1e5022}", "{499db772,ca1e5023}", "{499db772,ca1e5024}" },
    previous = "{499db772,cb002305}",
    next = "{499db772,cb002300}",
    icons = { "{499db772,ca1e5001}", "{499db772,ca1e5002}", "{499db772,ca1e5003}", "{499db772,ca1e5004}" },
}

function Sims2Calendar.BuildCalendarLayout()
    local L = Sims2UI.Layout
    local grid = Sims2Calendar.Grid
    local images = Sims2Calendar.Images
    local sideLeft = 24
    local sideRight = grid.left - 16
    local children = {
        L.Text({ id = "title", area = { 24, 18, grid.width - 24, 55 }, text = "Calendar", font = "GenHeader",
            align = "centertop", wrapped = false }),
        L.Text({ id = "season", area = { sideLeft, 20, sideRight, 44 }, font = "GenSubHeader", align = "leftcenter",
            wrapped = false }),
        L.Text({ id = "weekday", area = { sideLeft, 42, sideRight, 72 }, font = "GenHeader", align = "leftcenter",
            wrapped = false }),
        L.Text({ id = "selectedDay", area = { sideLeft, 72, sideRight, 98 } }),
        L.Image({ id = "planCard", area = { sideLeft, 100, sideRight, 152 }, image = images.card }),
        L.Image({ id = "planIcon", area = { sideRight - 46, 104, sideRight - 6, 148 }, image = images.party,
            edge = false }),
        L.Button({ id = "plan", area = { sideLeft + 10, 111, sideLeft + 40, 141 }, text = "Plan Event", tip = "Plan Event",
            image = images.plus, showCaption = false }),
        L.Button({ id = "planDisabled", area = { sideLeft + 10, 111, sideLeft + 40, 141 }, text = "Plan Event",
            image = images.plus, showCaption = false, enabled = false, visible = false }),
        L.Text({ id = "planLabel", area = { sideLeft + 46, 110, sideRight - 52, 142 }, text = "Plan Event",
            font = "GenSubHeader", align = "leftcenter", wrapped = false }),
        L.Image({ id = "eventCard", area = { sideLeft, 160, sideRight, 252 }, image = images.card }),
        L.Image({ id = "eventIcon_party", area = { sideRight - 46, 202, sideRight - 6, 246 }, image = images.party,
            visible = false, edge = false }),
        L.Image({ id = "eventIcon_2", area = { sideRight - 46, 202, sideRight - 6, 246 }, image = images.events[2],
            visible = false, edge = false }),
        L.Image({ id = "eventIcon_3", area = { sideRight - 46, 202, sideRight - 6, 246 }, image = images.events[3],
            visible = false, edge = false }),
        L.Image({ id = "eventIcon_4", area = { sideRight - 46, 202, sideRight - 6, 246 }, image = images.events[4],
            visible = false, edge = false }),
        L.Text({ id = "eventTitle", area = { sideLeft + 8, 166, sideRight - 44, 192 }, font = "GenSubHeader",
            wrapped = false }),
        L.Button({ id = "cancelEvent", area = { sideRight - 38, 166, sideRight - 8, 189 }, text = "Cancel Event",
            tip = "Cancel Event", image = images.trash, showCaption = false }),
        L.Image({ id = "eventHost", area = { sideLeft + 8, 196, sideLeft + 52, 240 }, edge = false }),
        L.Text({ id = "eventHostName", area = { sideLeft + 60, 196, sideRight - 50, 218 }, wrapped = false }),
        L.Text({ id = "eventStart", area = { sideLeft + 60, 218, sideRight - 50, 240 }, wrapped = false }),
    }

    for column = 0, Sims2Calendar.WeekLength - 1 do
        local left = grid.left + column * (grid.cellWidth + grid.cellGap)
        table.insert(children, L.Text({ id = "header_" .. column,
            area = { left, grid.headerTop, left + grid.cellWidth, grid.headerTop + grid.headerHeight },
            align = "center", wrapped = false }))
    end

    for row = 0, Sims2Calendar.WeeksShown - 1 do
        local top = grid.rowTop + row * (grid.rowHeight + grid.rowGap)
        local bottom = top + grid.rowHeight
        for column = 0, Sims2Calendar.WeekLength - 1 do
            local left = grid.left + column * (grid.cellWidth + grid.cellGap)
            local right = left + grid.cellWidth
            local iconBox = { right - grid.iconInset - grid.iconWidth, bottom - grid.iconInset - grid.iconHeight,
                right - grid.iconInset, bottom - grid.iconInset }
            table.insert(children, L.Image({ id = Sims2Calendar.CellName("card", row, column), area = { left, top, right, bottom },
                image = images.card }))
            for season = 0, Sims2Calendar.SeasonCount - 1 do
                table.insert(children, L.Image({ id = Sims2Calendar.CellName("icon" .. season, row, column), area = iconBox,
                    image = images.icons[season + 1], visible = false, edge = false }))
            end
            for ring = 0, Sims2Calendar.TodayRings - 1 do
                table.insert(children, L.Image({ id = Sims2Calendar.CellName("today" .. ring, row, column),
                    area = { left + ring, top + ring, right - ring, bottom - ring }, image = images.today, visible = false }))
            end
            table.insert(children, L.Image({ id = Sims2Calendar.CellName("selected", row, column),
                area = { left, top, right, bottom }, image = images.selected, visible = false }))
            table.insert(children, L.Text({ id = Sims2Calendar.CellName("label", row, column),
                area = { left + 4, top + 4, right - 4, bottom - grid.iconHeight - grid.iconInset } }))
            table.insert(children, L.Button({ id = Sims2Calendar.CellName("day", row, column), area = { left, top, right, bottom },
                text = "Select day", image = false }))
        end
    end

    return L.Window({ width = grid.width, height = grid.height, children = children })
end

Sims2Calendar.HostsPerRow = 6
Sims2Calendar.HostTile = 64
Sims2Calendar.HostThumbnailInset = 6

function Sims2Calendar.BuildAddEventLayout(hostNames)
    local hostCount = table.getn(hostNames)
    local L = Sims2UI.Layout
    local images = Sims2Calendar.Images
    local width = 600
    local middle = math.floor(width / 2)
    local children = {
        L.Text({ id = "title", area = { 24, 18, width - 24, 55 }, text = "Add Event",
            font = "GenHeader", align = "centertop", wrapped = false }),
        L.Text({ id = "date", area = { 24, 60, width - 24, 88 }, font = "GenSubHeader", align = "center",
            wrapped = false }),
        L.Text({ id = "summary", area = { 24, 92, width - 24, 118 }, align = "center", wrapped = false }),
        L.Text({ id = "hostLabel", area = { 24, 124, width - 24, 148 }, text = "Who is throwing it?",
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
        local area = { left, top, left + tile, top + tile }
        table.insert(children, L.Image({ id = "hostCard_" .. index, area = area, image = images.card }))
        table.insert(children, L.Image({ id = "hostSelected_" .. index, area = area, image = images.selected,
            visible = false }))
        table.insert(children, L.Image({ id = "hostThumbnail_" .. index,
            area = { left + inset, top + inset, left + tile - inset, top + tile - inset }, edge = false }))
        table.insert(children, L.Button({ id = "host_" .. index, area = area, text = hostNames[index],
            tip = hostNames[index], image = false }))
        table.insert(children, L.Text({ id = "hostName_" .. index,
            area = { left - 7, top + tile + 3, left + tile + 7, top + tile + 23 }, text = hostNames[index],
            align = "center", wrapped = false }))
    end
    local typesTop = 154 + hostRows * rowHeight + 10

    local function Picker(label, top, previousId, valueId, nextId, previousTip, nextTip, halfWidth)
        table.insert(children, L.Text({ id = label .. "Label", area = { 24, top, width - 24, top + 24 },
            text = label, font = "GenSubHeader", align = "center", wrapped = false }))
        local row = top + 26
        table.insert(children, L.Button({ id = previousId,
            area = { middle - halfWidth - 26, row + 4, middle - halfWidth - 6, row + 25 }, text = previousTip,
            tip = previousTip, image = images.previous, showCaption = false }))
        table.insert(children, L.Text({ id = valueId, area = { middle - halfWidth, row, middle + halfWidth, row + 30 },
            font = "GenSubHeader", align = "center", wrapped = false }))
        table.insert(children, L.Button({ id = nextId,
            area = { middle + halfWidth + 6, row + 4, middle + halfWidth + 26, row + 25 }, text = nextTip,
            tip = nextTip, image = images.next, showCaption = false }))
        return row + 30
    end

    local typeBottom = Picker("Event", typesTop, "previousType", "type", "nextType", "Previous event", "Next event", 110)
    local hourTop = typeBottom + 12
    local hourBottom = Picker("Time", hourTop, "earlier", "hour", "later", "Earlier", "Later", 64)
    return L.Window({ width = width, height = hourBottom + 62, children = children, accept = "save",
        acceptTip = "Save Event" })
end
