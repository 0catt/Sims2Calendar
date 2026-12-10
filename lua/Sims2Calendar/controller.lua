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
}

Sims2Calendar.Code = {
    PickGuests = 1,
    Picked = 2,
    Cancelled = 3,
    Start = 4,
    Started = 5,
    NotStarted = 6,
}

Sims2Calendar.GuestArray = 0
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
        local ids = Sims2Calendar.Try(function()
            return GlobalObjManager:getObjectIds(ObjectManager.kQuery_ByGUID, guid)
        end)
        if type(ids) == "table" then
            for _, id in pairs(ids) do
                if Sims2Calendar.IsController(id) then
                    Sims2Calendar.controllerId = id
                    return id
                end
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

function Sims2Calendar.Controller()
    local controller = Sims2Calendar.FindController()
    if controller then
        return controller
    end
    if Sims2Calendar.controllerCreated then
        return nil
    end
    Sims2Calendar.controllerCreated = true
    controller = Sims2Calendar.Try(function() return GlobalObjManager:createNewObject(Sims2Calendar.ControllerGuid) end) -- created the controller object for the events
    if not Sims2Calendar.IsController(controller) then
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

function Sims2Calendar.GuestCandidates(hostNid, household)
    local skip = { [hostNid] = true }
    for index = 1, table.getn(household) do
        skip[household[index].nid] = true
    end
    local candidates = {}
    local all = Sims2Calendar.AllNeighborIds()
    for index = 1, table.getn(all) do
        local nid = all[index]
        if not skip[nid] and Sims2Calendar.HasMet(hostNid, nid) then
            local neighbor = Sims2Calendar.Try(function() return Neighbor.new(nid) end)
            local alive = neighbor and Sims2Calendar.Try(function() return neighbor:IsAlive() end)
            local pet = neighbor and Sims2Calendar.Try(function() return neighbor:IsPet() end)
            if alive ~= false and pet ~= true then
                candidates[table.getn(candidates) + 1] = nid
            end
        end
    end
    return candidates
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
    if Sims2Calendar.guestCallback then
        return
    end
    local onFrameUpdate = 2
    if Delegates and Delegates.OnFrameUpdate then
        onFrameUpdate = Delegates.OnFrameUpdate
    end
    Sims2Calendar.guestCallback = AddGameCallback(onFrameUpdate, function()
        if not Sims2Calendar.guestPick and not Sims2Calendar.partyStart then
            return
        end
        if not Sims2Calendar.InLot() then
            return
        end
        local ok, problem = pcall(function()
            Sims2Calendar.WatchGuestPicker()
            Sims2Calendar.WatchPartyStart()
        end)
        if not ok then
            Sims2Calendar.guestPick = nil
            Sims2Calendar.partyStart = nil
            Sims2Calendar.Notify("the guest list failed: " .. tostring(problem))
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
    local candidates = Sims2Calendar.GuestCandidates(hostNid, household)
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
