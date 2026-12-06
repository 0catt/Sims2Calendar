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
Sims2Calendar.FraternityZoning = 3
Sims2Calendar.DormZoning = 2
Sims2Calendar.ResidentialZoning = 0
Sims2Calendar.AgingHour = 18

function Sims2Calendar.Try(...)
    local attempts = arg
    for index = 1, table.getn(attempts) do
        local ok, value = pcall(attempts[index])
        if ok and value ~= nil then
            return value
        end
    end
    return nil
end

function Sims2Calendar.FlagSet(value, flag)
    if type(value) ~= "number" then
        return false
    end
    local bit = 2 ^ (flag - 1)
    return math.mod(math.floor(value / bit), 2) == 1
end

function Sims2Calendar.ShortName(name)
    if type(name) ~= "string" then
        return nil
    end
    local _, _, short = string.find(name, " %- ([^%-]+)$")
    return short or name
end

function Sims2Calendar.NumberList(values)
    local list = {}
    if type(values) == "table" then
        for _, value in pairs(values) do
            if type(value) == "number" then
                list[table.getn(list) + 1] = value
            end
        end
    end
    table.sort(list)
    return list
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

Sims2Calendar.LiveFields = { ["Age Days Left"] = true }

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
    local fullName = objectId and Sims2Calendar.Try(function() return GetObjectName(objectId) end)
    return {
        nid = nid,
        guid = Sims2Calendar.SimGuid(nid, objectId),
        objectId = objectId,
        name = Sims2Calendar.ShortName(fullName) or ("Sim " .. nid),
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

function Sims2Calendar.NewHostContext(today, day, sims)
    return {
        today = today,
        day = day,
        sims = sims,
        zoning = Sims2Calendar.Global("Lot Zoning"),
        neighborhoodType = Sims2Calendar.Global("Neighborhood Type"),
    }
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

function Sims2Calendar.HasBirthdayOn(sim, day, today)
    if Sims2Calendar.IsElder(sim) or type(sim.ageDaysLeft) ~= "number" then
        return false
    end
    local daysLeft = sim.ageDaysLeft
    local agingHour = Sims2Calendar.AgingHour
    if agingHour == 0 then
        agingHour = 24
    end
    if today and today.hour >= agingHour then
        daysLeft = daysLeft + 1
    end
    if day.offset == 0 then
        return daysLeft <= 0
    end
    return daysLeft == day.offset
end

function Sims2Calendar.BirthdaySims(context)
    local found = {}
    for index = 1, table.getn(context.sims) do
        local sim = context.sims[index]
        if Sims2Calendar.HasBirthdayOn(sim, context.day, context.today) then
            found[table.getn(found) + 1] = sim
        end
    end
    return found
end

function Sims2Calendar.InUniversity(context)
    return context.neighborhoodType == Sims2Calendar.UniversityNeighborhood
end

Sims2Calendar.HostRules = {
    function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen)
    end,
    function(sim, context)
        return not Sims2Calendar.InUniversity(context) and Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and
            Sims2Calendar.PartnerWith(sim.nid, Sims2Calendar.RelationshipFlags.engaged) ~= nil
    end,
    function(sim, context)
        if not Sims2Calendar.IsElder(sim) then
            return false
        end
        local partner = Sims2Calendar.PartnerWith(sim.nid, Sims2Calendar.RelationshipFlags.married)
        return partner ~= nil and Sims2Calendar.PersonField(partner, "Person Age") == Sims2Calendar.Ages.elder
    end,
    function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and table.getn(Sims2Calendar.BirthdaySims(context)) > 0
    end,
    function(sim, context)
        return Sims2Calendar.InUniversity(context) and Sims2Calendar.IsYoungAdult(sim) and
            Sims2Calendar.FlagSet(sim.semesterFlags, Sims2Calendar.GraduatedFlag)
    end,
    function(sim, context)
        return context.zoning == Sims2Calendar.FraternityZoning
    end,
    function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen)
    end,
    function(sim, context)
        return Sims2Calendar.IsAtLeast(sim, Sims2Calendar.Ages.teen) and
            context.zoning ~= Sims2Calendar.DormZoning and context.zoning ~= Sims2Calendar.FraternityZoning
    end,
}

function Sims2Calendar.FixedHourFits(typeIndex, context)
    local fixed = Sims2Calendar.FixedEventHours[typeIndex]
    if fixed then
        return not context.firstHour or fixed >= context.firstHour
    end
    if context.firstHour and Sims2Calendar.LatestHourFor then
        return math.max(context.firstHour, Sims2Calendar.EarliestHourFor(typeIndex)) <= Sims2Calendar.LatestHourFor(typeIndex)
    end
    return true
end

function Sims2Calendar.CanHost(sim, typeIndex, context)
    local rule = Sims2Calendar.HostRules[typeIndex]
    if not sim or not rule or not Sims2Calendar.FixedHourFits(typeIndex, context) then
        return false
    end
    local ok, allowed = pcall(rule, sim, context)
    return ok and allowed == true
end

function Sims2Calendar.HostTypes(sim, context)
    local allowed = {}
    for index = 1, table.getn(Sims2Calendar.EventTypes) do
        if Sims2Calendar.CanHost(sim, index, context) then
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

function Sims2Calendar.DescribeHousehold(today)
    local sims = Sims2Calendar.HouseholdSims(today)
    if Sims2Calendar.DumpPersonData then
        local dumped, problem = pcall(Sims2Calendar.DumpPersonData, sims)
        if not dumped then
            Sims2Calendar.Notify("could not write persondata.txt: " .. tostring(problem))
        end
    end
    local context = Sims2Calendar.NewHostContext(today, Sims2Calendar.DayAt(today, 0), sims)
    local lot = Sims2Calendar.Global("Current House")
    local parts = { "lot " .. tostring(lot) .. ", zoning " .. tostring(context.zoning) .. ", apartment " ..
        tostring(Sims2Calendar.IsApartment(lot)) .. ", neighborhood type " .. tostring(context.neighborhoodType) }
    for index = 1, table.getn(sims) do
        local sim = sims[index]
        local types = Sims2Calendar.HostTypes(sim, context)
        local names = {}
        for typeIndex = 1, table.getn(types) do
            names[typeIndex] = Sims2Calendar.EventTypes[types[typeIndex]]
        end
        parts[table.getn(parts) + 1] = sim.name .. " (age " .. tostring(sim.age) .. ", young adult " ..
            tostring(sim.youngAdult) .. ", days to birthday " .. tostring(sim.ageDaysLeft) .. " (stored " ..
                tostring(Sims2Calendar.Try(function() return GetNeighborPersonData(sim.nid, PersonData["Age Days Left"]) end)) .. ")): " ..
            (table.getn(names) > 0 and table.concat(names, ", ") or "none")
    end
    if table.getn(sims) == 0 then
        return "no household Sims found for family " .. tostring(today.family)
    end
    return table.concat(parts, "; ")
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
        return "the calendar only opens on a home lot."
    end
    if Sims2Calendar.Global("Lot Zoning") ~= Sims2Calendar.ResidentialZoning then
        return "the calendar only works on residential lots for now."
    end
    if Sims2Calendar.IsApartment(lot) then
        return "the calendar doesn't work in apartments yet."
    end
    return nil
end
