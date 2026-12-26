Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.ResidentialCalendar = {}
local Residential = Sims2Calendar.ResidentialCalendar

function Residential.BusySlots(day, nid)
    return {}
end

function Residential.Title()
    return Sims2Calendar.T("calendar.title")
end

function Residential.GridWidth(grid)
    return grid.width
end

function Residential.AddHeaders(L, grid, children)
    Sims2Calendar.AddDayHeaders(L, grid, children)
end

function Residential.ShowHeaders(view)
    for column = 0, Sims2Calendar.WeekLength - 1 do
        view:Text("header_" .. column, Sims2Calendar.WeekdayShortName(column))
    end
end

function Residential.Columns()
    return Sims2Calendar.WeekLength
end

function Residential.HasCell(row, column)
    return true
end

function Residential.CellOffset(today, row, column)
    return row * Sims2Calendar.WeekLength + column - today.weekday
end

function Residential.CellLeft(grid, row, column)
    return grid.left + column * (grid.cellWidth + grid.cellGap)
end

function Residential.CellGrid(grid, row, column)
    return grid
end

function Residential.CardLabel(row, column)
    return ""
end

function Residential.DayTitle(row, column, day)
    return Sims2Calendar.DayTitle(day)
end

function Residential.DefaultSelection(today, selected)
    return selected or { row = 0, column = today.weekday }
end

function Residential.FindDay(offset, today)
    local position = offset + today.weekday
    local row = math.floor(position / Sims2Calendar.WeekLength)
    if position < 0 or row >= Sims2Calendar.WeeksShown then
        return nil
    end
    return { row = row, column = math.mod(position, Sims2Calendar.WeekLength) }
end

function Residential.CanBookVacation()
    return true
end

function Residential.SideLines(row, column, sims)
    return {}
end

function Residential.SelectSideLine(value)
    return false
end

function Residential.RowIconVariants(sims)
    return {}
end

function Residential.Shape()
    return nil
end

function Residential.Remember(state)
end

function Residential.Changed(state)
    return false
end
