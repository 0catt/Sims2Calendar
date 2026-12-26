Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.SemesterDays = 3
Sims2Calendar.SemestersPerYear = 2
Sims2Calendar.LastSemester = 8
Sims2Calendar.HonorIds = { "uni.cumLaude", "uni.magnaCumLaude", "uni.summaCumLaude" }
Sims2Calendar.YearLabelWidth = 76
Sims2Calendar.SemesterGap = 24

Sims2Calendar.MajorTuning = {
    start = tonumber("1002", 16),
    hours = tonumber("1003", 16),
}

Sims2Calendar.UniversityGroup = tonumber("7F17E3A4", 16)
Sims2Calendar.GradeTokenGuid = tonumber("AE82B295", 16)
Sims2Calendar.ClassTitleList = tonumber("93", 16)
Sims2Calendar.GradeTextList = tonumber("12D", 16)
Sims2Calendar.GradeLetterLine = 20
Sims2Calendar.GradeBands = 12
Sims2Calendar.UndeclaredMajor = tonumber("8E97BF1D", 16)
Sims2Calendar.UndeclaredLastSemester = 4
Sims2Calendar.ExamHours = 2

Sims2Calendar.GradeTuning = {
    letters = tonumber("2008", 16),
    money = tonumber("2009", 16),
    honors = tonumber("2004", 16),
}

Sims2Calendar.MajorIconGroups = {
    [tonumber("2E9CF007", 16)] = "7f2d0a4a",
    [tonumber("4E9CF02B", 16)] = "7f6cc45c",
    [tonumber("4E9CF04D", 16)] = "7f95413a",
    [tonumber("EE9CF044", 16)] = "7f33ac79",
    [tonumber("2E9CF074", 16)] = "7f867334",
    [tonumber("CE9CF085", 16)] = "7f14e9e5",
    [tonumber("EE9CF08D", 16)] = "7f58e489",
    [tonumber("2E9CF057", 16)] = "7f5c245a",
    [tonumber("AE9CF063", 16)] = "7f042061",
    [tonumber("4E9CF06D", 16)] = "7f4418a5",
    [tonumber("CE9CF07C", 16)] = "7f8af557",
    [tonumber("8E97BF1D", 16)] = "7f8f917f",
}

Sims2Calendar.uniPlan = nil

function Sims2Calendar.SemesterValue(nid, field)
    local index = PersonData[field]
    if not index then
        return nil
    end
    return Sims2Calendar.Try(
        function() return Sims2Calendar.LivePersonField(nid, index) end,
        function() return GetNeighborPersonData(nid, index) end)
end

function Sims2Calendar.ReadStudent(nid)
    if Sims2Calendar.SemesterValue(nid, "kEP1 - Young Adult( 0=no, 1=yes )") ~= 1 then
        return nil
    end
    local semester = Sims2Calendar.SemesterValue(nid, "kEP1 - College Semester")
    local timeLeft = Sims2Calendar.SemesterValue(nid, "kEP1 - Time Left In Grading Period")
    local graduated = Sims2Calendar.FlagSet(Sims2Calendar.PersonField(nid, "kEP1 - Semester Info Flags"),
        Sims2Calendar.GraduatedFlag)
    if graduated and type(semester) == "number" and semester > Sims2Calendar.LastSemester then
        semester = Sims2Calendar.LastSemester
    end
    if type(semester) ~= "number" or semester < 1 or semester > Sims2Calendar.LastSemester or type(timeLeft) ~= "number" then
        return nil
    end
    return {
        nid = nid,
        semester = semester,
        timeLeft = timeLeft,
        graduated = graduated,
        objectId = Sims2Calendar.Try(function() return Neighbor.new(nid):GetObjectID() end),
    }
end

function Sims2Calendar.GradedBefore(student)
    if student.graduated then
        return student.semester + 1
    end
    return student.semester
end

function Sims2Calendar.GraduationText(nid, major)
    local gpa = Sims2Calendar.PersonField(nid, "kEP1 - Current GPA")
    local honor = nil
    if type(gpa) == "number" then
        local source = major or next(Sims2Calendar.MajorIconGroups)
        for index = 0, table.getn(Sims2Calendar.HonorIds) - 1 do
            local value = Sims2Calendar.JobConstant(source, Sims2Calendar.GradeTuning.honors, index)
            if value and gpa >= value then
                honor = Sims2Calendar.HonorIds[index + 1]
            end
        end
    end
    if honor then
        return Sims2Calendar.T("uni.graduatedHonors", { honor = Sims2Calendar.T(honor) })
    end
    return Sims2Calendar.T("uni.graduated")
end

function Sims2Calendar.InUniversityNeighborhood()
    return Sims2Calendar.Global("Neighborhood Type") == Sims2Calendar.UniversityNeighborhood
end

function Sims2Calendar.Students()
    local students = {}
    local members = Sims2Calendar.FamilyMembers(Sims2Calendar.Global("Current Family"))
    for index = 1, table.getn(members) do
        local student = Sims2Calendar.ReadStudent(members[index])
        if student then
            students[table.getn(students) + 1] = student
        end
    end
    return students
end

function Sims2Calendar.ShownStudent()
    local students = Sims2Calendar.Students()
    local selected = Sims2Calendar.Global("Selected Person ID")
    local choice = Sims2Calendar.uniStudentChoice
    if choice and choice.person == selected then
        for index = 1, table.getn(students) do
            if students[index].nid == choice.nid then
                return students[index]
            end
        end
    end
    for index = 1, table.getn(students) do
        if students[index].objectId == selected then
            return students[index]
        end
    end
    return students[1]
end

function Sims2Calendar.SemesterYear(semester)
    return math.floor((semester + 1) / 2)
end

function Sims2Calendar.SemesterHalf(semester)
    return 2 - math.mod(semester, 2)
end

function Sims2Calendar.SemesterTodayCard(timeLeft, hour)
    local daysToExam = math.floor((hour + math.max(timeLeft, 0)) / 24)
    return math.max(1, Sims2Calendar.SemesterDays - daysToExam)
end

function Sims2Calendar.StudentDay(student, offset)
    local days = Sims2Calendar.SemesterDays
    local todayCard = Sims2Calendar.SemesterTodayCard(student.timeLeft, Sims2Calendar.Global("Hour") or 0)
    local position = offset + todayCard - 1
    local semesters = math.floor(position / days)
    return student.semester + semesters, position - semesters * days + 1
end

function Sims2Calendar.BuildUniversityPlan(today)
    if not today or not Sims2Calendar.InUniversityNeighborhood() then
        return nil
    end
    local student = Sims2Calendar.ShownStudent()
    if not student then
        return nil
    end
    local days = Sims2Calendar.SemesterDays
    local todayCard = Sims2Calendar.SemesterTodayCard(student.timeLeft, Sims2Calendar.Global("Hour") or 0)
    local plan = { student = student, rows = {} }
    for row = 0, Sims2Calendar.WeeksShown - 1 do
        plan.rows[row] = {}
    end
    for semester = 1, Sims2Calendar.LastSemester do
        local year = Sims2Calendar.SemesterYear(semester)
        local half = Sims2Calendar.SemesterHalf(semester)
        local cells = plan.rows[year - 1]
        local lastOffset = (semester - student.semester) * days + days - todayCard
        if cells and student.graduated and semester == student.semester then
            cells[(half - 1) * days] = { offset = 0, semester = semester, year = year, half = half,
                day = days, span = days, passed = true, graduated = true }
        elseif cells and lastOffset < 0 then
            cells[(half - 1) * days] = { offset = lastOffset, semester = semester, year = year, half = half,
                day = days, span = days, passed = true }
        elseif cells then
            for day = 1, days do
                cells[(half - 1) * days + day - 1] = { offset = (semester - student.semester) * days + day - todayCard,
                    semester = semester, year = year, half = half, day = day, exam = day == days }
            end
        end
    end
    local shape = {}
    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column, cell in pairs(plan.rows[row]) do
            table.insert(shape, row .. ":" .. column .. ":" .. cell.offset .. ":" .. tostring(cell.span))
        end
    end
    table.sort(shape)
    plan.shape = table.concat(shape, ",")
    plan.grades = Sims2Calendar.SemesterGrades(student.nid, Sims2Calendar.GradedBefore(student))
    plan.key = tostring(student.nid) .. "_" .. student.semester .. "_" .. todayCard .. "_" ..
        tostring(student.graduated)
    return plan
end

function Sims2Calendar.ReadMajor(nid)
    local low = Sims2Calendar.Unsigned16(Sims2Calendar.PersonField(nid, "kEP1 - College Major GUID#1"))
    local high = Sims2Calendar.Unsigned16(Sims2Calendar.PersonField(nid, "kEP1 - College Major GUID#2"))
    if low == 0 and high == 0 then
        return nil
    end
    local candidates = { high * 65536 + low, low * 65536 + high }
    for index = 1, 2 do
        if Sims2Calendar.JobConstant(candidates[index], Sims2Calendar.MajorTuning.start, 1) then
            return candidates[index]
        end
    end
    return nil
end

function Sims2Calendar.MajorName(guid)
    local name = guid and Sims2Calendar.Try(function() return GetCatalogName(guid) end)
    if type(name) == "string" and name ~= "" then
        return name
    end
    return Sims2Calendar.T("uni.undeclared")
end

function Sims2Calendar.GpaText(nid)
    local gpa = Sims2Calendar.PersonField(nid, "kEP1 - Current GPA")
    if type(gpa) ~= "number" then
        return nil
    end
    local text = "-"
    if gpa > 0 then
        text = string.format("%.1f", math.floor(gpa / 25) / 10)
    end
    return Sims2Calendar.T("uni.gpa", { gpa = text })
end

function Sims2Calendar.ClassSubject(guid, semester, exam)
    if exam then
        return Sims2Calendar.T("uni.exam")
    end
    if not guid or not Sims2Calendar.ClassesKnown(guid, semester) then
        return nil
    end
    return Sims2UI.GetObjectString(guid, Sims2Calendar.ClassTitleList, 2 * semester)
end

function Sims2Calendar.StudentGrades(nid)
    local grades = {}
    local ok, tokens = pcall(function()
        return Inventory.new(Inventory.kTypeNeighbor, nid):getTokensByGUID(Sims2Calendar.GradeTokenGuid)
    end)
    if not ok or type(tokens) ~= "table" then
        return grades
    end
    for _, token in pairs(tokens) do
        for property = 1, Sims2Calendar.LastSemester do
            local got, value = pcall(function() return token:getProperty(property) end)
            if not got or type(value) ~= "number" then
                break
            end
            table.insert(grades, value)
        end
        return grades
    end
    return grades
end

function Sims2Calendar.SemesterGrades(nid, current)
    local grades = Sims2Calendar.StudentGrades(nid)
    local count = table.getn(grades)
    local chosen = {}
    for pass = 0, 1 do
        for semester = current - 1, 1, -1 do
            if table.getn(chosen) < count and math.mod(semester, 2) == pass then
                table.insert(chosen, semester)
            end
        end
    end
    table.sort(chosen)
    local bySemester = {}
    local first = count - table.getn(chosen)
    for index = 1, table.getn(chosen) do
        bySemester[chosen[index]] = grades[first + index]
    end
    return bySemester
end

function Sims2Calendar.GradeResult(major, grade)
    local source = major or next(Sims2Calendar.MajorIconGroups)
    local tuning = Sims2Calendar.GradeTuning
    local band = Sims2Calendar.GradeBands
    for index = 0, Sims2Calendar.GradeBands - 1 do
        local value = Sims2Calendar.JobConstant(source, tuning.letters, index)
        if value and grade >= value then
            band = index
            break
        end
    end
    local money = 0
    if band < Sims2Calendar.GradeBands then
        money = Sims2Calendar.JobConstant(source, tuning.money, band) or 0
    end
    local honors = Sims2Calendar.JobConstant(source, tuning.honors, 0)
    return {
        letter = Sims2UI.GetString(Sims2Calendar.UniversityGroup, Sims2Calendar.GradeTextList,
            Sims2Calendar.GradeLetterLine + band) or "-",
        money = money,
        deansList = honors ~= nil and grade >= honors,
    }
end

function Sims2Calendar.ClassesKnown(guid, semester)
    return guid ~= Sims2Calendar.UndeclaredMajor or semester <= Sims2Calendar.UndeclaredLastSemester
end

function Sims2Calendar.ClassHours(guid, semester, exam)
    local start = guid and Sims2Calendar.JobConstant(guid, Sims2Calendar.MajorTuning.start, semester)
    if exam then
        return "-"
    end
    if not Sims2Calendar.ClassesKnown(guid, semester) then
        return nil
    end
    if not start then
        return nil
    end
    local hours = Sims2Calendar.JobConstant(guid, Sims2Calendar.MajorTuning.hours, semester) or 0
    return Sims2Calendar.T("uni.classTime", { start = Sims2Calendar.HourText(start, 0),
        finish = Sims2Calendar.HourText(math.mod(start + hours, 24), 0) })
end

function Sims2Calendar.MajorIconKey(guid)
    return "major" .. tostring(guid)
end

function Sims2Calendar.WrapText(text, width)
    local limit = math.max(1, math.floor(width / Sims2Calendar.SideCharWidth))
    local lines = {}
    local current = ""
    for word in string.gfind(text, "%S+") do
        if current == "" then
            current = word
        elseif string.len(current) + 1 + string.len(word) > limit then
            table.insert(lines, current)
            current = word
        else
            current = current .. " " .. word
        end
    end
    if current ~= "" then
        table.insert(lines, current)
    end
    return lines
end

function Sims2Calendar.StudentLine(sim, semester, exam, past, grade, future)
    local major = Sims2Calendar.ReadMajor(sim.nid)
    local texts = { Sims2Calendar.MajorName(major), "-", "-", "-" }
    if semester and not past then
        texts = { texts[1], "-" }
        if not future then
            texts[2] = Sims2Calendar.GpaText(sim.nid)
        end
        local subject = Sims2Calendar.ClassSubject(major, semester, exam) or "-"
        local wrapped = Sims2Calendar.WrapText(subject, Sims2Calendar.sideTextWidth or 200)
        for index = 1, table.getn(wrapped) do
            if table.getn(texts) < Sims2Calendar.SideTextLines - 1 then
                table.insert(texts, wrapped[index])
            end
        end
        table.insert(texts, Sims2Calendar.ClassHours(major, semester, exam) or "-")
    elseif grade then
        local result = Sims2Calendar.GradeResult(major, grade)
        texts[2] = Sims2Calendar.T("uni.grade", { letter = result.letter })
        texts[3] = Sims2Calendar.T("uni.grant", { money = result.money })
        if result.deansList then
            texts[4] = Sims2Calendar.T("uni.deansList")
        end
    end
    local items = {}
    if major then
        items = { { icon = Sims2Calendar.MajorIconKey(major), kind = "major", label = "" } }
    end
    return { entry = { sim = sim, items = items }, icons = true, texts = texts }
end

function Sims2Calendar.StudentTip(sim, semester, exam, finished, grade, future)
    local major = Sims2Calendar.ReadMajor(sim.nid)
    local gpa = Sims2Calendar.GpaText(sim.nid) or Sims2Calendar.T("uni.gpa", { gpa = "-" })
    if future then
        gpa = Sims2Calendar.T("uni.gpa", { gpa = "-" })
    end
    local parts = {}
    if finished then
        local result = grade and Sims2Calendar.GradeResult(major, grade)
        table.insert(parts, Sims2Calendar.T("uni.grant", { money = result and result.money or "-" }))
        table.insert(parts, gpa)
        if result and result.deansList then
            table.insert(parts, Sims2Calendar.T("uni.deansList"))
        end
    else
        table.insert(parts, gpa)
        if exam then
            table.insert(parts, Sims2Calendar.T("uni.exam"))
        else
            table.insert(parts, Sims2Calendar.ClassHours(major, semester, exam) or "-")
        end
    end
    return Sims2Calendar.Tooltip(Sims2Calendar.MajorName(major), table.concat(parts, "\n"))
end

function Sims2Calendar.CompactLines(lines)
    local compact = {}
    local slots = Sims2Calendar.faceSlots or 1
    local faces = nil
    for index = 1, table.getn(lines) do
        local line = lines[index]
        if not faces or table.getn(faces) >= slots then
            faces = {}
            table.insert(compact, { faces = faces })
        end
        table.insert(faces, { sim = line.entry.sim, tip = line.tip, select = line.select, selected = line.selected })
    end
    return compact
end

Sims2Calendar.UniversityCalendar = {}
local University = Sims2Calendar.UniversityCalendar

local function Cell(row, column)
    local plan = Sims2Calendar.uniPlan
    local cells = plan and plan.rows[tonumber(row)]
    return cells and cells[tonumber(column)]
end

local function TodayCell()
    local best = nil
    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column = 0, University.Columns() - 1 do
            local cell = Cell(row, column)
            if cell and cell.offset >= 0 and (not best or cell.offset < best.offset) then
                best = { row = row, column = column, offset = cell.offset }
            end
        end
    end
    return best and { row = best.row, column = best.column } or nil
end

local function PlanKey()
    local ok, plan = pcall(Sims2Calendar.BuildUniversityPlan, Sims2Calendar.GetToday())
    return ok and plan and plan.key or nil
end

function University.Start(today)
    Sims2Calendar.uniPlan = nil
    local ok, plan = pcall(Sims2Calendar.BuildUniversityPlan, today)
    if not ok then
        Sims2Calendar.LogProblem("university plan", plan)
        return false
    end
    Sims2Calendar.uniPlan = plan
    return plan ~= nil
end

function University.Shape()
    return Sims2Calendar.uniPlan and Sims2Calendar.uniPlan.shape
end

function University.Title()
    return Sims2Calendar.T("calendar.universityTitle")
end

function University.GridWidth(grid)
    return grid.left + Sims2Calendar.YearLabelWidth + University.Columns() * (grid.cellWidth + grid.cellGap) +
        (Sims2Calendar.SemestersPerYear - 1) * Sims2Calendar.SemesterGap + 22
end

function University.AddHeaders(L, grid, children)
    local days = Sims2Calendar.SemesterDays
    for half = 1, Sims2Calendar.SemestersPerYear do
        table.insert(children, L.Text({ id = "semesterHeader_" .. half, x = University.CellLeft(grid, 0, (half - 1) * days),
            y = grid.headerTop, width = days * grid.cellWidth + (days - 1) * grid.cellGap, height = grid.headerHeight,
            text = Sims2Calendar.T("uni.semester", { semester = half }), align = "center", wrapped = false }))
    end
    for row = 0, Sims2Calendar.WeeksShown - 1 do
        local top = grid.rowTop + row * (grid.rowHeight + grid.rowGap)
        table.insert(children, L.Text({ id = "yearLabel_" .. row, x = grid.left, y = top,
            width = Sims2Calendar.YearLabelWidth - 8, height = grid.rowHeight,
            text = Sims2Calendar.T("uni.year", { year = row + 1 }), align = "center", wrapped = false }))
    end
end

function University.ShowHeaders(view)
end

function University.Columns()
    return Sims2Calendar.SemestersPerYear * Sims2Calendar.SemesterDays
end

function University.HasCell(row, column)
    return Cell(row, column) ~= nil
end

function University.CellOffset(today, row, column)
    local cell = Cell(row, column)
    return cell and cell.offset or 0
end

function University.CellLeft(grid, row, column)
    local gaps = math.floor(column / Sims2Calendar.SemesterDays)
    return grid.left + Sims2Calendar.YearLabelWidth + column * (grid.cellWidth + grid.cellGap) +
        gaps * Sims2Calendar.SemesterGap
end

function University.CellGrid(grid, row, column)
    local cell = Cell(row, column)
    if not cell or not cell.span then
        return grid
    end
    local wide = {}
    for key, value in pairs(grid) do
        wide[key] = value
    end
    wide.cellWidth = cell.span * grid.cellWidth + (cell.span - 1) * grid.cellGap
    return wide
end

function University.CardLabel(row, column)
    local cell = Cell(row, column)
    if cell and cell.exam then
        return Sims2Calendar.T("uni.exam")
    end
    local plan = Sims2Calendar.uniPlan
    local grade = cell and cell.passed and plan.grades and plan.grades[cell.semester]
    if grade then
        local result = Sims2Calendar.GradeResult(Sims2Calendar.ReadMajor(plan.student.nid), grade)
        local label = Sims2Calendar.T("uni.cardGrade", { letter = result.letter }) .. "\n" ..
            Sims2Calendar.T("uni.cardAmount", { money = result.money })
        if result.deansList then
            label = label .. "\n" .. Sims2Calendar.T("uni.deansList")
        end
        if cell.graduated then
            label = label .. "\n" .. Sims2Calendar.GraduationText(plan.student.nid, Sims2Calendar.ReadMajor(plan.student.nid))
        end
        return label
    end
    return ""
end

function University.DayTitle(row, column, day)
    local cell = Cell(row, column)
    if not cell then
        return Sims2Calendar.DayTitle(day)
    end
    return Sims2Calendar.T("uni.semesterTitle", { year = cell.year, semester = cell.half })
end

function University.DefaultSelection(today, selected)
    if selected and Cell(selected.row, selected.column) then
        return selected
    end
    return TodayCell() or { row = 0, column = 0 }
end

function University.FindDay(offset)
    for row = 0, Sims2Calendar.WeeksShown - 1 do
        for column = 0, University.Columns() - 1 do
            local cell = Cell(row, column)
            if cell and (cell.offset == offset or
                    (cell.span and offset <= cell.offset and offset > cell.offset - cell.span)) then
                return { row = row, column = column }
            end
        end
    end
    return nil
end

function University.CanBookVacation()
    return Sims2Calendar.Global("Lot Zoning") ~= Sims2Calendar.LotType.Dorm
end

function University.SideLines(row, column, sims)
    local cell = Cell(row, column)
    local shown = Sims2Calendar.uniPlan and Sims2Calendar.uniPlan.student
    if not cell or not shown then
        return {}
    end
    local lines = {}
    for index = 1, table.getn(sims) do
        local student = Sims2Calendar.ReadStudent(sims[index].nid)
        if student then
            local semester = cell.semester
            local finished = semester < Sims2Calendar.GradedBefore(student)
            local grade = nil
            if finished then
                grade = Sims2Calendar.SemesterGrades(student.nid, Sims2Calendar.GradedBefore(student))[semester]
            end
            local future = semester > student.semester
            local line = Sims2Calendar.StudentLine(sims[index], semester, cell.exam == true, finished, grade, future)
            line.select = sims[index].nid
            line.selected = sims[index].nid == shown.nid
            if Sims2Calendar.CompactSchedule() then
                line.tip = Sims2Calendar.StudentTip(sims[index], semester, cell.exam == true, finished, grade, future)
            end
            table.insert(lines, line)
        end
    end
    if table.getn(lines) > 0 and Sims2Calendar.CompactSchedule() then
        lines = Sims2Calendar.CompactLines(lines)
    end
    if table.getn(lines) > 0 then
        local title = Sims2Calendar.T("side.schedule")
        if cell.span and not cell.graduated then
            title = Sims2Calendar.T("side.oldSchedule")
        end
        table.insert(lines, 1, { head = "school", title = title })
    end
    return lines
end

function University.BusySlots(day, nid)
    local slots = {}
    local student = Sims2Calendar.ReadStudent(nid)
    if not student or student.graduated then
        return slots
    end
    local semester, schoolDay = Sims2Calendar.StudentDay(student, day.offset)
    local hour = Sims2Calendar.Global("Hour") or 0
    local examHour = math.mod(hour + math.max(student.timeLeft, 0), 24)
    local examEnd = (examHour + Sims2Calendar.ExamHours) * 60
    if semester > Sims2Calendar.LastSemester + 1 or
            (semester == Sims2Calendar.LastSemester + 1 and schoolDay == Sims2Calendar.SemesterDays) then
        local from = 0
        if semester == Sims2Calendar.LastSemester + 1 then
            from = examEnd
        end
        table.insert(slots, { from = from, to = 2 * 1440 })
        return slots
    end
    if semester < student.semester or semester > Sims2Calendar.LastSemester then
        return slots
    end
    local major = Sims2Calendar.ReadMajor(nid)
    if schoolDay == Sims2Calendar.SemesterDays then
        table.insert(slots, { from = examHour * 60, to = examEnd })
    elseif major and Sims2Calendar.ClassesKnown(major, semester) then
        local start = Sims2Calendar.JobConstant(major, Sims2Calendar.MajorTuning.start, semester)
        local hours = Sims2Calendar.JobConstant(major, Sims2Calendar.MajorTuning.hours, semester) or 0
        if start and hours > 0 then
            table.insert(slots, { from = start * 60, to = (start + hours) * 60 })
        end
    end
    return slots
end

function University.SelectSideLine(nid)
    local shown = Sims2Calendar.uniPlan and Sims2Calendar.uniPlan.student
    if shown and shown.nid == nid then
        return false
    end
    Sims2Calendar.uniStudentChoice = { nid = nid, person = Sims2Calendar.Global("Selected Person ID") }
    return true
end

function University.RowIconVariants(sims)
    local variants = {}
    local seen = {}
    for index = 1, table.getn(sims or {}) do
        local major = Sims2Calendar.ReadStudent(sims[index].nid) and Sims2Calendar.ReadMajor(sims[index].nid)
        if major and not seen[major] then
            seen[major] = true
            local group = Sims2Calendar.MajorIconGroups[major]
            local image = Sims2Calendar.Images.scheduleIcons.school
            if group then
                image = { image = "{" .. group .. ",00000001}", width = Sims2Calendar.DayIconSize,
                    height = Sims2Calendar.DayIconSize }
            end
            table.insert(variants, { icon = Sims2Calendar.MajorIconKey(major), image = image,
                tip = Sims2Calendar.Tooltip(Sims2Calendar.MajorName(major), Sims2Calendar.T("tip.major")) })
        end
    end
    return variants
end

function University.Remember(state)
    state.uniKey = Sims2Calendar.uniPlan and Sims2Calendar.uniPlan.key
    state.uniPerson = Sims2Calendar.Global("Selected Person ID")
    state.uniHour = Sims2Calendar.Global("Hour")
end

function University.Changed(state)
    local person = Sims2Calendar.Global("Selected Person ID")
    local hour = Sims2Calendar.Global("Hour")
    if person == state.uniPerson and hour == state.uniHour then
        return false
    end
    state.uniPerson = person
    state.uniHour = hour
    return PlanKey() ~= state.uniKey
end
