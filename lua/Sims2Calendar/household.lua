Sims2Calendar = Sims2Calendar or {}
Sims2Calendar.MaxHosts = 8

Sims2Calendar.Ages = {
    baby = 1,
    toddler = 2,
    child = 3,
    teen = 16,
    adult = 19,
    elder = 51,
}

Sims2Calendar.RelationshipFlags = {
    engaged = 3,
    married = 4,
}

Sims2Calendar.GraduatedFlag = 7
Sims2Calendar.UniversityNeighborhood = 2
Sims2Calendar.AgeControllerGuid = tonumber("2C085A2B", 16)
Sims2Calendar.AgeTuningTable = tonumber("1000", 16)
Sims2Calendar.AgeProcessHourEntry = 12
Sims2Calendar.DefaultAgingHour = 18
Sims2Calendar.AgingHourOffset = 0

function Sims2Calendar.GetAgingHour()
    if not Sims2Calendar.agingHour then
        local ok, value = pcall(GetConstantWithGuid, Sims2Calendar.AgeControllerGuid, Sims2Calendar.AgeTuningTable,
            Sims2Calendar.AgeProcessHourEntry)
        if not ok or type(value) ~= "number" then
            value = Sims2Calendar.DefaultAgingHour
        end
        Sims2Calendar.agingHour = math.mod(value + Sims2Calendar.AgingHourOffset, 24)
    end
    return Sims2Calendar.agingHour
end

function Sims2Calendar.ShortName(name)
    if type(name) ~= "string" then
        return nil
    end
    local _, _, short = string.find(name, " %- ([^%-]+)$")
    return short or name
end

function Sims2Calendar.FamilyMembers(family)
    local cached = Sims2Calendar.Try(
        function() return CachedFamily.new(family) end,
        function() return CachedFamily:new(family) end)
    if not cached then
        return {}
    end
    return Sims2Calendar.NumberList(Sims2Calendar.Try(
        function() return cached:getMembers() end,
        function() return CachedFamily.getMembers(cached) end))
end

function Sims2Calendar.AllNeighborIds()
    return Sims2Calendar.NumberList(Sims2Calendar.Try(
        function() return GlobalObjManager:getNeighborIds() end,
        function() return ObjectManager.getNeighborIds(GlobalObjManager) end))
end

Sims2Calendar.LiveFields = {
    ["Person Age"] = true,
    ["Age Days Left"] = true,
    ["Job Promotion Level"] = true,
    ["Job Object GUID1"] = true,
    ["Job Object GUID2"] = true,
    ["School Object GUID 1"] = true,
    ["School Object GUID 2"] = true,
    ["kEP1 - College Major GUID#1"] = true,
    ["kEP1 - College Major GUID#2"] = true,
    ["kEP1 - Current GPA"] = true,
    ["kEP1 - Current Grade"] = true,
    ["kEP1 - Semester Info Flags"] = true,
}

function Sims2Calendar.LivePersonField(nid, index)
    local value = GetPersonData(Neighbor.new(nid):GetObjectID(), index)
    if type(value) ~= "number" then
        error("no live value")
    end
    return value
end

function Sims2Calendar.PersonField(nid, field)
    local index = PersonData[field]
    if not index then
        return nil
    end
    local live = function() return nil end
    if Sims2Calendar.LiveFields[field] then
        live = function() return Sims2Calendar.LivePersonField(nid, index) end
    end
    return Sims2Calendar.Try(
        live,
        function() return GetNeighborPersonData(nid, index) end,
        function()
            local neighbor = Neighbor.new(nid)
            return GetPersonData(neighbor:GetObjectID(), index)
        end)
end

function Sims2Calendar.Relationship(fromNid, toNid)
    return Sims2Calendar.Try(function() return GetNeighborRelationship(fromNid, toNid, RelVars.Flags) end)
end

function Sims2Calendar.PartnerWith(nid, flag)
    local others = Sims2Calendar.AllNeighborIds()
    for index = 1, table.getn(others) do
        local other = others[index]
        if other ~= nid and Sims2Calendar.FlagSet(Sims2Calendar.Relationship(nid, other), flag) then
            return other
        end
    end
    return nil
end

function Sims2Calendar.NeighborName(nid, objectId)
    local cached = Sims2Calendar.Try(function() return CachedNeighbor:new(nid) end) or
        Sims2Calendar.Try(function() return CachedNeighbor.new(nid) end)
    local name = cached and Sims2Calendar.Try(function() return cached:getName() end)
    if type(name) == "string" and name ~= "" then
        return name
    end
    local fullName = objectId and Sims2Calendar.Try(function() return GetObjectName(objectId) end)
    return Sims2Calendar.ShortName(fullName) or Sims2Calendar.T("sim.fallback", { id = nid })
end

function Sims2Calendar.SimGuid(nid, objectId)
    objectId = objectId or Sims2Calendar.Try(function() return Neighbor.new(nid):GetObjectID() end)
    local cached = Sims2Calendar.Try(function() return CachedNeighbor:new(nid) end) or
        Sims2Calendar.Try(function() return CachedNeighbor.new(nid) end)
    local guid = cached and Sims2Calendar.Try(function() return cached:getGUID() end)
    if type(guid) == "number" and guid ~= 0 then
        return guid
    end
    guid = objectId and Sims2Calendar.Try(function() return GlobalObjManager:getObjectGUIDFromObjectId(objectId) end)
    if type(guid) == "number" and guid ~= 0 then
        return guid
    end
    return nil
end

function Sims2Calendar.ReadSim(nid)
    local neighbor = Sims2Calendar.Try(function() return Neighbor.new(nid) end)
    if neighbor then
        if Sims2Calendar.Try(function() return neighbor:IsAlive() end) == false then
            return nil
        end
        if Sims2Calendar.Try(function() return neighbor:IsPet() end) == true then
            return nil
        end
    end
    local objectId = neighbor and Sims2Calendar.Try(function() return neighbor:GetObjectID() end)
    return {
        nid = nid,
        guid = Sims2Calendar.SimGuid(nid, objectId),
        objectId = objectId,
        name = Sims2Calendar.NeighborName(nid, objectId),
        age = Sims2Calendar.PersonField(nid, "Person Age"),
        youngAdult = Sims2Calendar.PersonField(nid, "kEP1 - Young Adult( 0=no, 1=yes )") == 1,
        ageDaysLeft = Sims2Calendar.PersonField(nid, "Age Days Left"),
        semesterFlags = Sims2Calendar.PersonField(nid, "kEP1 - Semester Info Flags"),
    }
end

function Sims2Calendar.HouseholdSims(today)
    local sims = {}
    local members = Sims2Calendar.FamilyMembers(today.family)
    for index = 1, table.getn(members) do
        local sim = Sims2Calendar.ReadSim(members[index])
        if sim then
            sims[table.getn(sims) + 1] = sim
        end
        if table.getn(sims) >= Sims2Calendar.MaxHosts then
            break
        end
    end
    return sims
end

Sims2Calendar.TVCategory = 10

function Sims2Calendar.LotHasTV()
    local ids = Sims2Calendar.Try(function()
        return GlobalObjManager:getObjectIds(ObjectManager.kQuery_ByObjectDataField, ObjData.category, Sims2Calendar.TVCategory)
    end)
    if type(ids) ~= "table" then
        return nil
    end
    for _, id in pairs(ids) do
        if Sims2Calendar.Try(function() return GetObjectData(id, ObjData.category) end) == Sims2Calendar.TVCategory then
            return true
        end
    end
    return false
end

function Sims2Calendar.NewHostContext(today, day, sims, household)
    return {
        today = today,
        day = day,
        sims = sims,
        household = household or sims,
        zoning = Sims2Calendar.Global("Lot Zoning"),
        neighborhoodType = Sims2Calendar.Global("Neighborhood Type"),
        apartment = Sims2Calendar.IsApartment(Sims2Calendar.Global("Current House")),
        hasTV = Sims2Calendar.LotHasTV(),
    }
end

function Sims2Calendar.IsHome(sim)
    local room = Sims2Calendar.Try(function() return GetObjectData(sim.objectId, ObjData.room) end)
    return room ~= -1
end

function Sims2Calendar.IsAtLeast(sim, age)
    return type(sim.age) == "number" and sim.age >= age
end

function Sims2Calendar.IsElder(sim)
    return sim.age == Sims2Calendar.Ages.elder
end

function Sims2Calendar.IsYoungAdult(sim)
    return sim.age == Sims2Calendar.Ages.adult and sim.youngAdult
end

function Sims2Calendar.BirthdayOffset(sim, today)
    if Sims2Calendar.IsElder(sim) or type(sim.ageDaysLeft) ~= "number" then
        return nil
    end
    local daysLeft = sim.ageDaysLeft
    local agingHour = Sims2Calendar.GetAgingHour()
    if agingHour == 0 then
        agingHour = 24
    end
    if today and today.hour >= agingHour then
        daysLeft = daysLeft + 1
    end
    return math.max(daysLeft, 0)
end

function Sims2Calendar.HasBirthdayOn(sim, day, today)
    local birthday = Sims2Calendar.BirthdayOffset(sim, today)
    return birthday ~= nil and birthday == day.offset
end

function Sims2Calendar.GrownUpBy(sim, day, today)
    if sim.age ~= Sims2Calendar.Ages.teen then
        return false
    end
    local birthday = Sims2Calendar.BirthdayOffset(sim, today)
    return birthday ~= nil and day.offset > birthday
end

function Sims2Calendar.BirthdaySims(context)
    local found = {}
    for index = 1, table.getn(context.household) do
        local sim = context.household[index]
        if Sims2Calendar.HasBirthdayOn(sim, context.day, context.today) then
            found[table.getn(found) + 1] = sim
        end
    end
    return found
end

function Sims2Calendar.InUniversity(context)
    return context.neighborhoodType == Sims2Calendar.UniversityNeighborhood
end

function Sims2Calendar.HasPlanned(context, sim, key)
    local planned = context.planned or {}
    for index = 1, table.getn(planned) do
        local event = planned[index]
        if event.host == sim.nid and Sims2Calendar.TypeKey(event.type) == key then
            return true
        end
    end
    return false
end

Sims2Calendar.HostRules = {
    house = function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen)
    end,
    wedding = function(sim, context)
        return not Sims2Calendar.InUniversity(context) and Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and
            Sims2Calendar.PartnerWith(sim.nid, Sims2Calendar.RelationshipFlags.engaged) ~= nil
    end,
    anniversary = function(sim, context)
        if not Sims2Calendar.IsElder(sim) then
            return false
        end
        local partner = Sims2Calendar.PartnerWith(sim.nid, Sims2Calendar.RelationshipFlags.married)
        return partner ~= nil and Sims2Calendar.PersonField(partner, "Person Age") == Sims2Calendar.Ages.elder
    end,
    birthday = function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and table.getn(Sims2Calendar.BirthdaySims(context)) > 0
    end,
    graduation = function(sim, context)
        return Sims2Calendar.InUniversity(context) and Sims2Calendar.IsYoungAdult(sim) and
            Sims2Calendar.FlagSet(sim.semesterFlags, Sims2Calendar.GraduatedFlag) and
            not Sims2Calendar.HasPlanned(context, sim, "graduation")
    end,
    toga = function(sim, context)
        return context.zoning == Sims2Calendar.LotType.Fraternity
    end,
    building = function(sim, context)
        return context.apartment and Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen)
    end,
    sports = function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and context.hasTV ~= false
    end,
    newYear = function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and
            context.zoning ~= Sims2Calendar.LotType.Dorm and context.zoning ~= Sims2Calendar.LotType.Fraternity
    end,
}

function Sims2Calendar.FixedHourFits(typeIndex, context)
    if context.slots then
        local firstHour = context.firstHour or Sims2Calendar.EarliestEventHour
        return table.getn(Sims2Calendar.FreeTimes(context.slots, typeIndex, firstHour)) > 0
    end
    local fixed = Sims2Calendar.FixedHourFor(typeIndex)
    if fixed then
        return not context.firstHour or fixed >= context.firstHour
    end
    if context.firstHour then
        return math.max(context.firstHour, Sims2Calendar.EarliestHourFor(typeIndex)) <= Sims2Calendar.LatestHourFor(typeIndex)
    end
    return true
end

function Sims2Calendar.CanHost(sim, typeIndex, context)
    local rule = Sims2Calendar.HostRules[Sims2Calendar.TypeKey(typeIndex) or ""]
    if Sims2Calendar.PartyKind(typeIndex) == nil then
        return false
    end
    if not sim or not rule or not Sims2Calendar.FixedHourFits(typeIndex, context) then
        return false
    end
    local ok, allowed = pcall(rule, sim, context)
    return ok and allowed == true
end

function Sims2Calendar.HostTypes(sim, context)
    local allowed = {}
    for index = 1, Sims2Calendar.TypeCount() do
        local offered = Sims2Calendar.TypeKey(index) ~= "newYear" or Sims2Calendar.NewYearAllowed()
        if offered and Sims2Calendar.CanHost(sim, index, context) then
            allowed[table.getn(allowed) + 1] = index
        end
    end
    return allowed
end

function Sims2Calendar.FirstHost(context)
    for index = 1, table.getn(context.sims) do
        if table.getn(Sims2Calendar.HostTypes(context.sims[index], context)) > 0 then
            return index
        end
    end
    return nil
end

function Sims2Calendar.IsApartment(lot)
    local hood = Sims2Calendar.Try(function() return Neighborhood.new() end)
    if not hood then
        return false
    end
    local linked = Sims2Calendar.Try(function() return hood:getApartmentLinkedLots(lot) end)
    if type(linked) == "table" and table.getn(linked) > 0 then
        return true
    end
    local base = Sims2Calendar.Try(function() return hood:getAptBaseLot(lot) end)
    return type(base) == "number" and base > 0 and base ~= lot
end

function Sims2Calendar.LotProblem()
    local lot = Sims2Calendar.Global("Current House")
    if not lot or lot <= 0 then
        return Sims2Calendar.T("problem.notHome")
    end
    local zoning = Sims2Calendar.Global("Lot Zoning")
    if zoning ~= Sims2Calendar.LotType.Residential and zoning ~= Sims2Calendar.LotType.Dorm and
        zoning ~= Sims2Calendar.LotType.Fraternity and not Sims2Calendar.IsApartment(lot) then
        return Sims2Calendar.T("problem.notResidential")
    end
    return nil
end

function Sims2Calendar.SimName(nid)
    if not nid then
        return nil
    end
    local objectId = Sims2Calendar.Try(function() return Neighbor.new(nid):GetObjectID() end)
    return Sims2Calendar.NeighborName(nid, objectId)
end

function Sims2Calendar.SimNames(nids)
    local names = {}
    local list = Sims2Calendar.NumberList(nids)
    for index = 1, table.getn(list) do
        names[index] = Sims2Calendar.SimName(list[index])
    end
    return names
end
