Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.VacationPhoneGuid = tonumber("1318620C", 16)
Sims2Calendar.HoneymoonPhoneGuid = tonumber("131EE48B", 16)
Sims2Calendar.HoneymoonCheckFrames = 60
Sims2Calendar.VacationPhoneTravellers = 1 
Sims2Calendar.WeekdayGlobal = 34 -- Aka "Current weekday"
Sims2Calendar.PhoneAttr = { scheduled = 0, dayOfWeek = 1, primarySim = 2, hood = 3, lot = 4,
    priceMod = 5, priceDiv = 6, length = 7, nanny = 8, goNow = 9 }

Sims2Calendar.VacationTableId = 51744
Sims2Calendar.VacationTableName = "Sims2Calendar Vacations"
Sims2Calendar.VacationStartHour = 8
Sims2Calendar.VacationReminderHour = 9
Sims2Calendar.VacationFields = { "hood", "lot", "priceDiv", "priceMod", "length", "nanny", "family", "reminded", "handedOff"}
Sims2Calendar.VacationDestinations = {
    [5] = { key = "farEast", name = "Far East", icon = "{7f61d765,00000001}" },
    [6] = { key = "mountains", name = "Mountains", icon = "{7fb537fe,00000001}" },
    [7] = { key = "island", name = "Island", icon = "{7ff23508,00000001}" },
}

function Sims2Calendar.VacationLotName(vacation)
    if vacation.lot == 0 then
        return "Lot chosen on arrival"
    end
    local hood = Sims2Calendar.Try(function() return Neighborhood.new() end)
    local lotName = hood and Sims2Calendar.Try(function() return hood:getLotName(vacation.lot) end)
    if type(lotName) == "string" and lotName ~= "" then
        return lotName
    end
    return "Lot " .. vacation.lot
end

Sims2Calendar.VacationHoodNames = { "asia", "mountains", "tropics" }

function Sims2Calendar.HasVacationHood()
    local manager = Sims2Calendar.Try(function() return NeighborhoodManager.new() end)
    if not manager then
        return true
    end
    for index = 1, table.getn(Sims2Calendar.VacationHoodNames) do
        local count = Sims2Calendar.Try(function()
            return manager:getNumNeighborhoodsOfType(Sims2Calendar.VacationHoodNames[index])
        end)
        if type(count) ~= "number" or count > 0 then
            return true
        end
    end
    return false
end

function Sims2Calendar.VacationHoodType(hood)
    local manager = Sims2Calendar.Try(function() return NeighborhoodManager.new() end)
    local hoodType = manager and Sims2Calendar.Try(function() return manager:getNeighborhoodType(hood) end)
    if type(hoodType) == "string" then
        return NeighborhoodType[hoodType]
    end
    return hoodType
end

function Sims2Calendar.VacationTable(nid, create)
    local data = NeighborDataTable.new(nid)
    if not data:hasTable(Sims2Calendar.VacationTableId) then
        if not create then
            return nil
        end
        data:newTable(Sims2Calendar.VacationTableId, Sims2Calendar.VacationTableName)
    end
    return data
end

function Sims2Calendar.EncodeVacation(vacation)
    local parts = {}
    for index = 1, table.getn(Sims2Calendar.VacationFields) do
        parts[index] = vacation[Sims2Calendar.VacationFields[index]] or 0
    end
    return table.concat(parts, ",") .. "|" .. table.concat(vacation.travellers or {}, ",")
end

function Sims2Calendar.DecodeVacation(booker, dayNumber, value)
    if type(value) ~= "string" or type(dayNumber) ~= "number" then
        return nil
    end
    local halves = Sims2Calendar.Split(value, "|")
    local numbers = Sims2Calendar.Split(halves[1] or "", ",")
    local vacation = { booker = booker, bookerName = Sims2Calendar.SimName(booker), dayNumber = dayNumber }
    for index = 1, table.getn(Sims2Calendar.VacationFields) do
        vacation[Sims2Calendar.VacationFields[index]] = tonumber(numbers[index] or "") or 0
    end
    vacation.travellers = Sims2Calendar.NumberField(halves[2])
    return vacation
end

function Sims2Calendar.VacationPrice(vacation)
    return vacation.priceDiv * 10000 + vacation.priceMod
end

function Sims2Calendar.LoadVacations(today)
    local vacations = {}
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local nid = members[index]
        local data = Sims2Calendar.Try(function() return Sims2Calendar.VacationTable(nid, false) end)
        local keys = data and Sims2Calendar.Try(function() return data:getTableKeys(Sims2Calendar.VacationTableId) end)
        if type(keys) == "table" then
            for _, dayNumber in pairs(keys) do
                local value = data:getTableValue(Sims2Calendar.VacationTableId, dayNumber)
                local vacation = Sims2Calendar.DecodeVacation(nid, tonumber(dayNumber), value)
                if vacation then
                    vacations[table.getn(vacations) + 1] = vacation
                end
            end
        end
    end
    return vacations
end

function Sims2Calendar.VacationOnDay(vacations, dayNumber)
    for index = 1, table.getn(vacations) do
        if vacations[index].dayNumber == dayNumber then
            return vacations[index]
        end
    end
    return nil
end

function Sims2Calendar.RemoveVacation(today, dayNumber)
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local data = Sims2Calendar.VacationTable(members[index], false)
        if data and data:hasTableValue(Sims2Calendar.VacationTableId, dayNumber) then
            data:removeTableValue(Sims2Calendar.VacationTableId, dayNumber)
        end
    end
end

function Sims2Calendar.SaveVacation(vacation)
    local data = Sims2Calendar.VacationTable(vacation.booker, true)
    data:setTableValue(Sims2Calendar.VacationTableId, vacation.dayNumber, Sims2Calendar.EncodeVacation(vacation))
end

function Sims2Calendar.AddVacation(today, vacation)
    Sims2Calendar.RemoveVacation(today, vacation.dayNumber)
    Sims2Calendar.SaveVacation(vacation)
end

function Sims2Calendar.RemindVacation(vacation)
    Sims2Calendar.Notify((vacation.bookerName or "Your Sims") .. "'s vacation starts tomorrow at " ..
        Sims2Calendar.VacationStartHour .. ":00.")
    vacation.reminded = 1
    Sims2Calendar.SaveVacation(vacation)
end

function Sims2Calendar.PhonesOnDay(today, dayNumber)
    local phones = {}
    local daysAway = dayNumber - today.dayNumber
    if daysAway < 0 or daysAway > 6 then
        return phones
    end
    local ids = Sims2Calendar.Try(function()
        return GlobalObjManager:getObjectIds(ObjectManager.kQuery_ByGUID, Sims2Calendar.VacationPhoneGuid)
    end)
    if type(ids) ~= "table" then
        return phones
    end
    local attr = Sims2Calendar.PhoneAttr
    local weekday = Sims2Calendar.Wrap(GetSimulatorGlobal(Sims2Calendar.WeekdayGlobal) + daysAway, 7)
    for _, id in pairs(ids) do
        if GetObjectAttribute(id, attr.scheduled) == 1 and GetObjectAttribute(id, attr.dayOfWeek) == weekday then
            table.insert(phones, id)
        end
    end
    return phones
end

function Sims2Calendar.PhoneBooked(today, dayNumber)
    return table.getn(Sims2Calendar.PhonesOnDay(today, dayNumber)) > 0
end

--- helper function checks for the vacation phone object on lot
function Sims2Calendar.VacationPhone(today, vacation)
    local attr = Sims2Calendar.PhoneAttr
    local phones = Sims2Calendar.PhonesOnDay(today, vacation.dayNumber)
    for index = 1, table.getn(phones) do
        local id = phones[index]
        if GetObjectAttribute(id, attr.hood) == vacation.hood and
            GetObjectAttribute(id, attr.length) == vacation.length and
            GetObjectAttribute(id, attr.priceMod) == vacation.priceMod and
            GetObjectAttribute(id, attr.priceDiv) == vacation.priceDiv then
            return id
        end
    end
    return nil
end

function Sims2Calendar.SimFromObject(today, object)
    if type(object) ~= "number" or object <= 0 then
        return nil
    end
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local nid = members[index]
        if Sims2Calendar.Try(function() return Neighbor.new(nid):GetObjectID() end) == object then
            return nid
        end
    end
    return nil
end

function Sims2Calendar.PhoneVacations(today)
    local vacations = {}
    local ids = Sims2Calendar.Try(function()
        return GlobalObjManager:getObjectIds(ObjectManager.kQuery_ByGUID, Sims2Calendar.VacationPhoneGuid)
    end)
    if type(ids) ~= "table" then
        return vacations
    end
    local attr = Sims2Calendar.PhoneAttr
    local weekday = GetSimulatorGlobal(Sims2Calendar.WeekdayGlobal)
    for _, id in pairs(ids) do
        local dayOfWeek = GetObjectAttribute(id, attr.dayOfWeek)
        if GetObjectAttribute(id, attr.scheduled) == 1 and dayOfWeek >= 0 and dayOfWeek <= 6 then
            local booker = Sims2Calendar.SimFromObject(today, GetObjectAttribute(id, attr.primarySim))
            table.insert(vacations, {
                fromPhone = true,
                booker = booker,
                bookerName = booker and Sims2Calendar.SimName(booker),
                dayNumber = today.dayNumber + Sims2Calendar.Wrap(dayOfWeek - weekday, 7),
                hood = GetObjectAttribute(id, attr.hood),
                lot = GetObjectAttribute(id, attr.lot),
                length = GetObjectAttribute(id, attr.length),
            })
        end
    end
    return vacations
end

function Sims2Calendar.ShownVacations(today)
    local shown = {}
    local saved = Sims2Calendar.LoadVacations(today)
    for index = 1, table.getn(saved) do
        if saved[index].handedOff == 0 or Sims2Calendar.VacationPhone(today, saved[index]) then
            table.insert(shown, saved[index])
        end
    end
    local phoned = Sims2Calendar.PhoneVacations(today)
    for index = 1, table.getn(phoned) do
        if not Sims2Calendar.VacationOnDay(shown, phoned[index].dayNumber) then
            table.insert(shown, phoned[index])
        end
    end
    return shown
end

--- Check Vacation does the check from when to remove the vacation from the calendar and deliver the handoff to the game
function Sims2Calendar.CheckVacations(today)
    local vacations = Sims2Calendar.LoadVacations(today)
    for index = 1, table.getn(vacations) do
        local vacation = vacations[index] 
        local daysAway = vacation.dayNumber - today.dayNumber
       if vacation.handedOff == 1 and not Sims2Calendar.VacationPhone(today, vacation) then
            Sims2Calendar.Log("vacation: " .. tostring(vacation.bookerName) .. "'s vacation is over, removing it")
            Sims2Calendar.RemoveVacation(today, vacation.dayNumber)
        elseif vacation.handedOff == 0 and Sims2Calendar.PhoneBooked(today, vacation.dayNumber) then
            Sims2Calendar.ReplaceVacation(today, vacation)
        elseif daysAway < 0 then
            if vacation.handedOff == 0 then
                Sims2Calendar.MissVacation(today, vacation)
            else
                Sims2Calendar.RemoveVacation(today, vacation.dayNumber)
            end
        elseif daysAway == 1 and today.hour >= Sims2Calendar.VacationReminderHour then
            if vacation.reminded == 0 then
                Sims2Calendar.RemindVacation(vacation)
            end
            if vacation.handedOff == 0 then
                Sims2Calendar.HandOverVacation(vacation, daysAway)
            end
        elseif daysAway == 0 and vacation.handedOff == 0 then
            if today.hour < Sims2Calendar.VacationStartHour then
                Sims2Calendar.HandOverVacation(vacation, daysAway)
            else
                Sims2Calendar.MissVacation(today, vacation)
            end
        end
    end
end

function Sims2Calendar.CancelVacation(today, vacation, done)
    return Sims2Calendar.RefundVacation(today, vacation, function()
        local phone = Sims2Calendar.VacationPhone(Sims2Calendar.GetToday(), vacation)
        if vacation.handedOff == 1 and phone then
            GlobalObjManager:removeObjectInstance(phone)
        end
        Sims2Calendar.RemoveVacation(today, vacation.dayNumber)
        Sims2Calendar.Log("vacation: cancelled and refunded " .. Sims2Calendar.VacationPrice(vacation))
        done()
    end)
end


--- cases when the handoff, eg: booker is not on the lot.
function Sims2Calendar.MissVacation(today, vacation)
    local started, problem = Sims2Calendar.CancelVacation(today, vacation, function()
        Sims2Calendar.Notify(tostring(vacation.bookerName) .. "'s vacation was missed, so §" ..
            Sims2Calendar.VacationPrice(vacation) .. " was refunded.")
    end)
    if not started then
        Sims2Calendar.Log("vacation: missed, the refund will be tried again: " .. tostring(problem))
    end
end

function Sims2Calendar.ReplaceVacation(today, vacation)
    local started, problem = Sims2Calendar.CancelVacation(today, vacation, function()
        Sims2Calendar.Notify("Another vacation was booked by phone for the same day, so " ..
            tostring(vacation.bookerName) .. "'s vacation from the calendar was cancelled and §" ..
            Sims2Calendar.VacationPrice(vacation) .. " was refunded.")
    end)
    if not started then
        Sims2Calendar.Log("vacation: booked by phone too, the refund will be tried again: " .. tostring(problem))
    end
end

function Sims2Calendar.WatchHoneymoon()
    if not Sims2Calendar.honeymoonWaiting then
        return
    end
    Sims2Calendar.honeymoonFrames = (Sims2Calendar.honeymoonFrames or 0) + 1
    if Sims2Calendar.honeymoonFrames < Sims2Calendar.HoneymoonCheckFrames then
        return
    end
    Sims2Calendar.honeymoonFrames = 0
    if not Sims2Calendar.SameLot() then
        return
    end
    local ids = Sims2Calendar.Try(function()
        return GlobalObjManager:getObjectIds(ObjectManager.kQuery_ByGUID, Sims2Calendar.HoneymoonPhoneGuid)
    end)
    if type(ids) ~= "table" then
        return
    end
    for _, id in pairs(ids) do
        if type(id) == "number" and id > 0 then
            Sims2Calendar.honeymoonWaiting = nil
            Sims2Calendar.Notify("Congratulations on the Wedding! The shuttle to take you to your honeymoon is on its way.")
            return
        end
    end
end

function Sims2Calendar.TickVacations()
    Sims2Calendar.WatchHoneymoon()
    if not Sims2Calendar.SameLot() then
        Sims2Calendar.vacationHour = nil
        return
    end
    local hour = Sims2Calendar.Global("Hour")
    if hour == Sims2Calendar.vacationHour then
        return
    end
    Sims2Calendar.vacationHour = hour
    Sims2Calendar.CheckVacations(Sims2Calendar.GetToday())
end


--- Does the handoff of the game objects we stored previously to the games own "internal logic" to handle the scheduling of vacations. "internal logic" is just slang for the game running its own bhavs lol
--- The sim that made the booking has to be on the lot otherwise it goes into retry mode, like the events.
function Sims2Calendar.HandOverVacation(vacation, daysAway, goNow)
    local bookerObject = Sims2Calendar.Try(function() return Neighbor.new(vacation.booker):GetObjectID() end)
    if type(bookerObject) ~= "number" or bookerObject <= 0 then
        return false
    end
    local phone = Sims2Calendar.Try(function() return GlobalObjManager:createNewObject(Sims2Calendar.VacationPhoneGuid) end)
    if type(phone) ~= "number" or phone <= 0 then
        Sims2Calendar.Log("vacation: could not create the phone call object")
        return false
    end
    local attr = Sims2Calendar.PhoneAttr
    SetObjectAttribute(phone, attr.dayOfWeek, Sims2Calendar.Wrap(GetSimulatorGlobal(Sims2Calendar.WeekdayGlobal) + daysAway, 7))
    SetObjectAttribute(phone, attr.primarySim, bookerObject)
    SetObjectAttribute(phone, attr.hood, vacation.hood)
    SetObjectAttribute(phone, attr.lot, vacation.lot)
    SetObjectAttribute(phone, attr.priceMod, vacation.priceMod)
    SetObjectAttribute(phone, attr.priceDiv, vacation.priceDiv)
    SetObjectAttribute(phone, attr.length, vacation.length)
    SetObjectAttribute(phone, attr.nanny, vacation.nanny)
    SetObjectAttribute(phone, attr.goNow, goNow and 1 or 0)
    SetObjectArray(phone, Sims2Calendar.VacationPhoneTravellers, vacation.travellers)
    SetObjectAttribute(phone, attr.scheduled, 1)
    vacation.handedOff = 1
    Sims2Calendar.SaveVacation(vacation)
    Sims2Calendar.Log("vacation: handed over to phone object " .. phone)
    return true
end