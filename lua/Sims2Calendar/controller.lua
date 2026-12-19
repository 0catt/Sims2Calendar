Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.ControllerGuid = tonumber("CA1E0C01", 16)

Sims2Calendar.Attr = {
    Request = 0,
    Title = 1,
    Stage = 2,
    Host = 3,
    Armed = 4,
    Year = 5,
    Month = 6,
    PartyKind = 7,
    Day = 8,
    Hour = 9,
    PartyObject = 10,
    VacationSimBooker = 11,
    VacationSimBookerObject = 12,
    VacationNeighborHoodId = 13,
    VacationLotId = 14,
    VacationPaidAmountMOD = 15, -- Game splits the value of the paid maount into 2 parts because of the limitations of a 16 bit number. So this MOD is the reminder of a division made from VacationPaidAmountDIV
    VacationPaidAmountDIV = 16, -- the price divided by 10000, so the game the formula would be: (Price = DIV * 10000 + MOD)
    VacationLength = 17,
    VacationFamily = 18,
    VacationNanny = 19
}

Sims2Calendar.Code = {
    PickGuests = 1,
    Picked = 2,
    Cancelled = 3,
    Start = 4,
    Started = 5,
    NotStarted = 6,
    BookVacation = 7,
    Booked = 8,
    NotBooked = 9,
    CancelVacation = 10,
    Refunded = 11,
    BookHoneymoon = 12,
    GiveHoneymoon = 13,
    HoneymoonGiven = 14,
}

Sims2Calendar.GuestArray = 0
Sims2Calendar.TravellerArray = 1
Sims2Calendar.StageStarting = 3
Sims2Calendar.ControllerName = "Sims2Calendar - Controller"

function Sims2Calendar.IsController(id)
    return type(id) == "number" and id > 0 and
        Sims2Calendar.Try(function() return GetObjectName(id) end) == Sims2Calendar.ControllerName
end

Sims2Calendar.LotTableId = 51743
Sims2Calendar.LotTableName = "Sims2Calendar Lot"

function Sims2Calendar.LotTable(nid, create)
    local data = NeighborDataTable.new(nid)
    if not data:hasTable(Sims2Calendar.LotTableId) then
        if not create then
            return nil
        end
        data:newTable(Sims2Calendar.LotTableId, Sims2Calendar.LotTableName)
    end
    return data
end

function Sims2Calendar.ControllerKey(today)
    return "controller" .. tostring(today.lot)
end

function Sims2Calendar.SavedController()
    local today = Sims2Calendar.Try(Sims2Calendar.GetToday)
    if not today then
        return nil
    end
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local nid = members[index]
        local id = Sims2Calendar.Try(function()
            local data = Sims2Calendar.LotTable(nid, false)
            if data and data:hasTableValue(Sims2Calendar.LotTableId, Sims2Calendar.ControllerKey(today)) then
                return tonumber(data:getTableValue(Sims2Calendar.LotTableId, Sims2Calendar.ControllerKey(today)))
            end
        end)
        if Sims2Calendar.IsController(id) then
            return id
        end
    end
    return nil
end

function Sims2Calendar.SaveController(id)
    local today = Sims2Calendar.Try(Sims2Calendar.GetToday)
    if not today then
        return
    end
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local nid = members[index]
        Sims2Calendar.Try(function()
            Sims2Calendar.LotTable(nid, true):setTableValue(Sims2Calendar.LotTableId, Sims2Calendar.ControllerKey(today),
                tostring(id))
        end)
    end
end

function Sims2Calendar.FindController()
    if Sims2Calendar.IsController(Sims2Calendar.controllerId) then
        return Sims2Calendar.controllerId
    end
    Sims2Calendar.controllerId = Sims2Calendar.SavedController()
    if Sims2Calendar.controllerId then
        return Sims2Calendar.controllerId
    end
    local guids = { Sims2Calendar.ControllerGuid, Sims2Calendar.ControllerGuid - 4294967296 }
    for _, guid in pairs(guids) do
        for _, id in pairs(Sims2Calendar.ObjectIds(guid)) do
            if Sims2Calendar.IsController(id) then
                Sims2Calendar.controllerId = id
                return id
            end
        end
    end
    return nil
end

function Sims2Calendar.RemoveController(controller)
    if not pcall(function() GlobalObjManager:removeObjectInstance(controller) end) then
        pcall(function() ObjectManager.removeObjectInstance(GlobalObjManager, controller) end)
    end
    if Sims2Calendar.IsController(controller) then
        Sims2Calendar.Log("could not remove unused controller " .. controller)
        return false
    end
    Sims2Calendar.controllerId = nil
    Sims2Calendar.scheduleController = nil
    Sims2Calendar.controllerCreated = false
    Sims2Calendar.Log("removed unused controller " .. controller)
    return true
end


--- Finds/creates the controller on the lot and returns it 
function Sims2Calendar.Controller()
    local controller = Sims2Calendar.FindController()
    if controller then
        return controller
    end
    if Sims2Calendar.controllerCreated then
        Sims2Calendar.Log("controller: already tried to create one on this lot, not trying again")
        return nil
    end
    Sims2Calendar.controllerCreated = true
    controller = Sims2Calendar.Try(function() return GlobalObjManager:createNewObject(Sims2Calendar.ControllerGuid) end) -- created the controller object for the events
    if not Sims2Calendar.IsController(controller) then
        Sims2Calendar.Log("controller: create returned " .. tostring(controller) .. ", named " ..
            tostring(Sims2Calendar.Try(function() return GetObjectName(controller) end)))
        return nil
    end
    Sims2Calendar.controllerId = controller
    Sims2Calendar.SaveController(controller)
    Sims2Calendar.Log("created controller " .. controller)
    return controller
end

function Sims2Calendar.HasMet(hostNid, otherNid)
    local kinds = { RelVars.STR, RelVars.LTR, RelVars.Flags }
    for index = 1, table.getn(kinds) do
        local kind = kinds[index]
        local value = Sims2Calendar.Try(function() return GetNeighborRelationship(hostNid, otherNid, kind) end)
        if type(value) == "number" and value ~= 0 then
            return true
        end
    end
    return false
end

Sims2Calendar.ReservedFamily = 32765
Sims2Calendar.VacationFamilies = { first = 32740, last = 32754 }
Sims2Calendar.HouseNumberField = 6

function Sims2Calendar.PartyAble(nid)
    local family = Sims2Calendar.PersonField(nid, "family number")
    if family == 0 or family == Sims2Calendar.ReservedFamily then
        return false
    end
    if type(family) == "number" and family >= Sims2Calendar.VacationFamilies.first and
        family <= Sims2Calendar.VacationFamilies.last then
        return false
    end
    local age = Sims2Calendar.PersonField(nid, "Person Age")
    if type(age) == "number" and age < Sims2Calendar.Ages.child then
        return false
    end
    local house = Sims2Calendar.Try(function() return GetNeighborData(nid, Sims2Calendar.HouseNumberField) end)
    if house ~= nil and house == Sims2Calendar.Global("Current House") then
        return false
    end
    return true
end

function Sims2Calendar.GuestCandidates(hostNid, household, fiance)
    local skip = { [hostNid] = true }
    for index = 1, table.getn(household) do
        skip[household[index].nid] = true
    end
    local members = Sims2Calendar.FamilyMembers(Sims2Calendar.Global("Current Family"))
    for index = 1, table.getn(members) do
        skip[members[index]] = true
    end
    local candidates = {}
    local all = Sims2Calendar.AllNeighborIds()
    for index = 1, table.getn(all) do
        local nid = all[index]
        if not skip[nid] and (Sims2Calendar.HasMet(hostNid, nid) or (fiance and Sims2Calendar.HasMet(fiance, nid))) then
            local neighbor = Sims2Calendar.Try(function() return Neighbor.new(nid) end)
            local alive = neighbor and Sims2Calendar.Try(function() return neighbor:IsAlive() end)
            local pet = neighbor and Sims2Calendar.Try(function() return neighbor:IsPet() end)
            if alive ~= false and pet ~= true and Sims2Calendar.PartyAble(nid) then
                candidates[table.getn(candidates) + 1] = nid
            end
        end
    end
    return candidates
end

function Sims2Calendar.ClearVacation(controller)
    for attr = Sims2Calendar.Attr.VacationSimBooker, Sims2Calendar.Attr.VacationNanny do
        SetObjectAttribute(controller, attr, 0)
    end
    SetObjectArray(controller, Sims2Calendar.TravellerArray, {})
end

function Sims2Calendar.BookVacation(bookerNid, done, honeymoon)
    if Sims2Calendar.guestPick or Sims2Calendar.partyStart or Sims2Calendar.vacationBook or
        (Sims2Calendar.pending and Sims2Calendar.pending.waitingResult) then
        return false, "the calendar controller is busy."
    end
    local bookerObject = Sims2Calendar.Try(function() return Neighbor.new(bookerNid):GetObjectID() end)
    if type(bookerObject) ~= "number" or bookerObject <= 0 then
        return false, Sims2Calendar.SimName(bookerNid) .. " is not on this lot."
    end
    local controller = Sims2Calendar.Controller()
    if not controller then
        return false, "could not create the calendar controller. Is sims2calendar.package installed?"
    end
    local family = Sims2Calendar.PersonField(bookerNid, "family number") or Sims2Calendar.Global("Current Family")
    Sims2Calendar.ClearVacation(controller)
    SetObjectAttribute(controller, Sims2Calendar.Attr.VacationSimBooker, bookerNid)
    SetObjectAttribute(controller, Sims2Calendar.Attr.VacationSimBookerObject, bookerObject)
    SetObjectAttribute(controller, Sims2Calendar.Attr.VacationFamily, family)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Request,honeymoon and Sims2Calendar.Code.BookHoneymoon or Sims2Calendar.Code.BookVacation)
    Sims2Calendar.vacationBook = { controller = controller, booker = bookerNid, done = done, honeymoon = honeymoon }
    Sims2Calendar.StartWatching()
    return true
end

function Sims2Calendar.RefundVacation(today, vacation, done)
    if Sims2Calendar.guestPick or Sims2Calendar.partyStart or Sims2Calendar.vacationBook or --checks if the controller is "free"
        (Sims2Calendar.pending and Sims2Calendar.pending.waitingResult) then
        return false, "the calendar controller is busy, try again in a moment."
    end
    local simObject = nil
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local nid = members[index]
        local object = Sims2Calendar.Try(function() return Neighbor.new(nid):GetObjectID() end)
        if type(object) == "number" and object > 0 and (not simObject or nid == vacation.booker) then
            simObject = object
        end
    end
    if not simObject then
        return false, "nobody from the household is on the lot."
    end
    local controller = Sims2Calendar.Controller()
    if not controller then
        return false, "could not create the calendar controller. Is sims2calendar.package installed?"
    end
    local attr = Sims2Calendar.Attr
    Sims2Calendar.ClearVacation(controller)
    SetObjectAttribute(controller, attr.VacationSimBookerObject, simObject)
    SetObjectAttribute(controller, attr.VacationPaidAmountDIV, vacation.priceDiv)
    SetObjectAttribute(controller, attr.VacationPaidAmountMOD, vacation.priceMod)
    SetObjectAttribute(controller, attr.Request, Sims2Calendar.Code.CancelVacation)
    Sims2Calendar.vacationBook = { controller = controller, refund = true, done = done }
    Sims2Calendar.StartWatching()
    return true
end


function Sims2Calendar.GiveHoneymoon(controller, event, done)
    local attr = Sims2Calendar.Attr
    local trip = event.honeymoon
    Sims2Calendar.ClearVacation(controller)
    SetObjectAttribute(controller, attr.VacationSimBooker, event.host)
    SetObjectAttribute(controller, attr.VacationNeighborHoodId, trip.hood)
    SetObjectAttribute(controller, attr.VacationLotId, trip.lot)
    SetObjectAttribute(controller, attr.VacationPaidAmountMOD, trip.priceMod)
    SetObjectAttribute(controller, attr.VacationPaidAmountDIV, trip.priceDiv)
    SetObjectAttribute(controller, attr.VacationLength, trip.length)
    SetObjectAttribute(controller, attr.Request, Sims2Calendar.Code.GiveHoneymoon)
    Sims2Calendar.vacationBook = { controller = controller, token = true, done = done }
    Sims2Calendar.StartWatching()
end


--- Watches the controller for by looking at the request number, if its 0 means its "free"
--- Handles cleanup after the controller is "finished"
--- handles the refund (code 11) and resets the controllers request
function Sims2Calendar.WatchVacationBooking()
    local book = Sims2Calendar.vacationBook
    if not book then
        return
    end
    local controller = book.controller
    local result = GetObjectAttribute(controller, Sims2Calendar.Attr.Request)
    if book.refund or book.token then
        local expected = book.refund and Sims2Calendar.Code.Refunded or Sims2Calendar.Code.HoneymoonGiven
        if result == expected then
            Sims2Calendar.vacationBook = nil
            Sims2Calendar.ClearVacation(controller)
            SetObjectAttribute(controller, Sims2Calendar.Attr.Request, 0)
            book.done()
        end
        return
    end
    if result ~= Sims2Calendar.Code.Booked and result ~= Sims2Calendar.Code.NotBooked then
        return
    end
    Sims2Calendar.vacationBook = nil
    local booking = nil
    if result == Sims2Calendar.Code.Booked then
        local attr = Sims2Calendar.Attr
        booking = {
            booker = book.booker,
            hood = GetObjectAttribute(controller, attr.VacationNeighborHoodId),
            lot = GetObjectAttribute(controller, attr.VacationLotId),
            priceDiv = GetObjectAttribute(controller, attr.VacationPaidAmountDIV),
            priceMod = GetObjectAttribute(controller, attr.VacationPaidAmountMOD),
            length = GetObjectAttribute(controller, attr.VacationLength),
            nanny = GetObjectAttribute(controller, attr.VacationNanny),
            family = GetObjectAttribute(controller, attr.VacationFamily),
            travellers = Sims2Calendar.NumberList(GetObjectArrayCopy(controller, Sims2Calendar.TravellerArray)),
        }
        if booking.length <= 0 or (not book.honeymoon and table.getn(booking.travellers) == 0) then
            Sims2Calendar.Log("vacation: answer was booked but the booking is empty (length " .. tostring(booking.length) ..
                ", travellers " .. table.getn(booking.travellers) .. "), ignoring it")
            booking = nil
        end
    end
    Sims2Calendar.ClearVacation(controller)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Request, 0)
    book.done(booking)
end

function Sims2Calendar.WatchGuestPicker()  -- reads the controller 
    local pick = Sims2Calendar.guestPick
    if not pick then
        return
    end
    local result = GetObjectAttribute(pick.controller, Sims2Calendar.Attr.Request)
    if result ~= Sims2Calendar.Code.Picked and result ~= Sims2Calendar.Code.Cancelled then
        return
    end
    Sims2Calendar.guestPick = nil
    SetObjectAttribute(pick.controller, Sims2Calendar.Attr.Request, 0)
    local guests = nil
    if result == Sims2Calendar.Code.Picked then
        guests = Sims2Calendar.NumberList(GetObjectArrayCopy(pick.controller, Sims2Calendar.GuestArray))
    end
    pick.done(guests)
end

function Sims2Calendar.StartWatching()
    if Sims2Calendar.controllerCallback  then
        return
    end
    local onFrameUpdate = 2
    if Delegates and Delegates.OnFrameUpdate then
        onFrameUpdate = Delegates.OnFrameUpdate
    end
    Sims2Calendar.controllerCallback = AddGameCallback(onFrameUpdate, function()
        if not Sims2Calendar.guestPick and not Sims2Calendar.partyStart and not Sims2Calendar.vacationBook then
            return
        end
        if not Sims2Calendar.InLot() or not Sims2Calendar.SimulatorReady() then
            return
        end
        local ok, problem = pcall(function()
            Sims2Calendar.WatchGuestPicker()
            Sims2Calendar.WatchPartyStart()
            Sims2Calendar.WatchVacationBooking()
        end)
        if not ok then
            Sims2Calendar.guestPick = nil
            Sims2Calendar.partyStart = nil
            Sims2Calendar.vacationBook = nil
            Sims2Calendar.Notify("The calendar controller failed: " .. tostring(problem))
        end
    end, 0)
end

function Sims2Calendar.PickGuests(hostNid, eventType, household, done)
    if Sims2Calendar.guestPick then
        return false, "a guest list is already open."
    end
    local controller = Sims2Calendar.Controller()
    if not controller then
        return false, "could not create the calendar controller. Is sims2calendar.package installed?"
    end
    local fiance = nil
    if Sims2Calendar.TypeKey(eventType) == "wedding" then
        fiance = Sims2Calendar.PartnerWith(hostNid, Sims2Calendar.RelationshipFlags.engaged)
    end
    local candidates = Sims2Calendar.GuestCandidates(hostNid, household, fiance)
    SetObjectArray(controller, Sims2Calendar.GuestArray, candidates)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Title, (Sims2Calendar.TypeInfo(eventType) or Sims2Calendar.Types.house).guestTitle)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Request, Sims2Calendar.Code.PickGuests)
    Sims2Calendar.guestPick = { controller = controller, done = done }
    Sims2Calendar.StartWatching()
    return true, table.getn(candidates)
end

function Sims2Calendar.WatchPartyStart()
    local start = Sims2Calendar.partyStart
    if not start then
        return
    end
    local result = GetObjectAttribute(start.controller, Sims2Calendar.Attr.Request)
    if result ~= Sims2Calendar.Code.Started and result ~= Sims2Calendar.Code.NotStarted then
        return
    end
    Sims2Calendar.partyStart = nil
    SetObjectAttribute(start.controller, Sims2Calendar.Attr.Request, 0)
    start.done(result == Sims2Calendar.Code.Started)
end

function Sims2Calendar.StartParty(event, done)
    if Sims2Calendar.guestPick or Sims2Calendar.partyStart then
        return false, "the calendar controller is busy."
    end
    local kind = Sims2Calendar.PartyKind(event.type)
    if not kind then
        return false, Sims2Calendar.EventName(event) .. " cannot be started yet."
    end
    local hostObject = Sims2Calendar.Try(function() return Neighbor.new(event.host):GetObjectID() end)
    if type(hostObject) ~= "number" or hostObject <= 0 then
        return false, (event.hostName or "the host") .. " is not on this lot."
    end
    local controller = Sims2Calendar.Controller()
    if not controller then
        return false, "could not create the calendar controller. Is Sims2Calendar.package installed?"
    end
    SetObjectArray(controller, Sims2Calendar.GuestArray, event.guests or {})
    SetObjectAttribute(controller, Sims2Calendar.Attr.PartyKind, kind)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Host, hostObject)
    SetObjectAttribute(controller, Sims2Calendar.Attr.Request, Sims2Calendar.Code.Start)
    Sims2Calendar.partyStart = { controller = controller, done = done }
    Sims2Calendar.StartWatching()
    return true
end
