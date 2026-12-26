Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.weatherTuning = nil
Sims2Calendar.forecastCache = nil
Sims2Calendar.weatherStore = nil
Sims2Calendar.WeatherStorePath = GetUserDirectory() .. "/Lua/Sims2Calendar/weather/weather.txt"
Sims2Calendar.WeatherStoreEvery = 60
Sims2Calendar.ForecastVersion = 5
Sims2Calendar.BlockHours = 6
Sims2Calendar.TemperatureHour = 12

local NONE, SNOW, RAIN, HAIL = 0, 1, 2, 3
local LIGHT, HEAVY, TORRENTIAL = 1, 2, 3

Sims2Calendar.SimDays = 7
Sims2Calendar.TemperatureDays = Sims2Calendar.SimDays - 1
Sims2Calendar.SimRuns = 500
Sims2Calendar.SimStormShare = 50
Sims2Calendar.SimWetChance = 30
Sims2Calendar.SimMinWetMinutes = 60
Sims2Calendar.SimDayMinutes = 1440 -- minutes in a day 24 * 60 = 1440
Sims2Calendar.SimDayStartHour = 7
Sims2Calendar.SimDayEndHour = 18
Sims2Calendar.SimLowestTemperature = -100
Sims2Calendar.SimHighestTemperature = 100
Sims2Calendar.SimSegmentGrace = 2
Sims2Calendar.SimFallbackMinutes = 30 -- fall back, copied from the game's code, this is not tunnable its hardcoded by the game

local function hex(text)
    return tonumber(text, 16)
end

Sims2Calendar.SimTuningIds = {
    season = { [0] = hex("1002"), [1] = hex("1005"), [2] = hex("1009"), [3] = hex("100E") }, -- season tables: spring, summer, fall, winter
    [RAIN] = { [0] = hex("1001"), [1] = hex("1007"), [2] = hex("1010"), [3] = hex("100B") }, -- rain tables: spring, summer, fall, winter
    [HAIL] = { [0] = hex("1003"), [1] = hex("1006"), [2] = hex("100A"), [3] = hex("100F") }, -- hail tables: spring, summer, fall, winter
    [SNOW] = { [0] = hex("1004"), [1] = hex("1008"), [2] = hex("100C"), [3] = hex("100D") }, -- snow tables: spring, summer, fall, winter
    mods = { [0] = hex("1012"), [1] = hex("1013"), [2] = hex("1014"), [3] = hex("1015") }, -- temperature modifiers: spring, summer, fall, winter
}

Sims2Calendar.SimTuningSizes = { season = 10, [RAIN] = 14, [HAIL] = 9, [SNOW] = 9, mods = 12 }

Sims2Calendar.SimTuningShared = {
    ranges = { id = hex("1011"), size = 8 }, -- daily temperature min and max: spring, summer, fall, winter
    lengths = { id = hex("1016"), size = 4 }, -- season lengths: spring, summer, fall, winter
    valid = { id = hex("1018"), size = 6 }, -- temperature allowed: rain min/max, hail min/max, snow min/max
}

function Sims2Calendar.ReadTuningTable(id, size)
    local ok, values = pcall(GetConstantsTableByGuid, Sims2Calendar.ClimateGuid, id)
    if not ok or type(values) ~= "table" then
        return nil
    end
    for index = 1, size do
        if type(values[index]) ~= "number" then
            return nil
        end
    end
    return values
end

--- some checks to see if tunnable values are available or not, send a notification and write in to the log.
function Sims2Calendar.WeatherTuningFailed(id)
    if not Sims2Calendar.weatherTuningFailed then
        Sims2Calendar.weatherTuningFailed = true
        Sims2Calendar.Log("weather forecast: could not read tuning " .. string.format("%X", id))
        Sims2Calendar.Notify(Sims2Calendar.T("notify.noWeatherConstants"))
    end
    return nil
end

function Sims2Calendar.LoadWeatherTuning()
    if Sims2Calendar.weatherTuning then
        return Sims2Calendar.weatherTuning
    end
    local tuning = {}
    for part, ids in pairs(Sims2Calendar.SimTuningIds) do
        tuning[part] = {}
        for season = 0, 3 do
            local values = Sims2Calendar.ReadTuningTable(ids[season], Sims2Calendar.SimTuningSizes[part])
            if not values then
                return Sims2Calendar.WeatherTuningFailed(ids[season])
            end
            tuning[part][season] = values
        end
    end
    for part, info in pairs(Sims2Calendar.SimTuningShared) do
        local values = Sims2Calendar.ReadTuningTable(info.id, info.size)
        if not values then
            return Sims2Calendar.WeatherTuningFailed(info.id)
        end
        tuning[part] = values
    end
    Sims2Calendar.weatherTuning = tuning
    return tuning
end

function Sims2Calendar.SimDuration(min, max)
    if max < 1 then
        return min
    end
    local minutes = math.random(max)
    if minutes <= min then
        minutes = min
    end
    return minutes
end

function Sims2Calendar.SimCleanSky(seasonTable, count)
    return NONE, 0, Sims2Calendar.SimDuration(seasonTable[4], seasonTable[5]), count
end

function Sims2Calendar.SimFromClear(seasonTable, chances, count)
    local minutes = Sims2Calendar.SimDuration(seasonTable[9], seasonTable[10])
    local roll = math.random(100)
    if roll <= chances[1] then
        return RAIN, LIGHT, minutes, count
    end
    if roll <= chances[2] then
        return HAIL, LIGHT, minutes, count
    end
    if roll <= chances[3] then
        return SNOW, LIGHT, minutes, count
    end
    return Sims2Calendar.SimCleanSky(seasonTable, count)
end

function Sims2Calendar.SimHailOrSnow(seasonTable, steps, kind, intensity, count)
    local roll = math.random(100)
    if intensity == LIGHT then
        if roll <= steps[1] then
            return Sims2Calendar.SimCleanSky(seasonTable, count)
        end
        if roll <= steps[2] then
            return kind, LIGHT, Sims2Calendar.SimDuration(steps[6], steps[7]), count
        end
        return kind, HEAVY, Sims2Calendar.SimDuration(steps[8], steps[9]), count
    end
    if intensity == HEAVY then
        if roll <= steps[4] then
            return kind, LIGHT, Sims2Calendar.SimDuration(steps[6], steps[7]), count
        end
        return kind, HEAVY, Sims2Calendar.SimDuration(steps[8], steps[9]), count
    end
    return NONE, 0, Sims2Calendar.SimFallbackMinutes, count
end

function Sims2Calendar.SimRain(seasonTable, steps, intensity, count)
    local roll = math.random(100)
    if intensity == LIGHT then
        if roll <= steps[1] then
            return Sims2Calendar.SimCleanSky(seasonTable, count)
        end
        if roll <= steps[2] then
            return RAIN, LIGHT, Sims2Calendar.SimDuration(steps[9], steps[10]), count
        end
        if roll <= steps[3] then
            return RAIN, HEAVY, Sims2Calendar.SimDuration(steps[11], steps[12]), count
        end
    elseif intensity == HEAVY then
        if roll <= steps[4] then
            return RAIN, LIGHT, Sims2Calendar.SimDuration(steps[11], steps[12]), count
        end
        if roll <= steps[5] then
            return RAIN, HEAVY, Sims2Calendar.SimDuration(steps[11], steps[12]), count
        end
        if roll <= steps[6] then
            return RAIN, TORRENTIAL, Sims2Calendar.SimDuration(steps[13], steps[14]), count
        end
    elseif intensity == TORRENTIAL then
        if roll <= steps[7] then
            return RAIN, HEAVY, Sims2Calendar.SimDuration(steps[11], steps[12]), count
        end
        if roll <= steps[8] then
            return RAIN, TORRENTIAL, Sims2Calendar.SimDuration(steps[13], steps[14]), count
        end
    end
    return NONE, 0, Sims2Calendar.SimFallbackMinutes, count
end


---Limit is used to see how many counts on the weather still has by roll, each season has a number of "limits" the count (Attribute 4 of the weather controller "Weather - Num Continuous") can be, once this count has reached its limit (tunnable, by season) the game forces a clear weather.
---Eg: Summer with a limit of 4 
--- Light rain starts: 1+ to the count, count = 1
--- Progress into heavy rain: 1+ to the count, count = 2
--- Goes back to light: + 1 ,count = 3
--- Rain Stops for around 8 in game hours: count = 3, Clearing the weather doesn't reset count but also doesn't add to it.
--- Hail starts, count = 4 
--- Stays light precipitation (new segment): +1 counter = 5
--- On next roll for the weather, checks is counter > than limt (4) then forces a clear weather for 6,12 (default tunnable value) hours and counter resets.
--- Repeat.
--- The check runs before any roll, even if the weather is already clear. A high count value that gets carried into the neighboring season with a lower limit forces the clear weather, even if its already clear.
function Sims2Calendar.SimGetNextWeather(tuning, season, blend, kind, intensity, count)
    local seasonTable = tuning.season[season]
    local chances = { seasonTable[1], seasonTable[2], seasonTable[3] }
    if blend then
        local other = tuning.season[blend]
        for index = 1, 3 do
            chances[index] = (chances[index] + other[index]) / 2
        end
    end
    local limit = seasonTable[6]
    if limit ~= -1 and count > limit then
        return Sims2Calendar.SimCleanSky(seasonTable, 0)
    end
    if kind == NONE then
        return Sims2Calendar.SimFromClear(seasonTable, chances, count)
    end
    if kind == HAIL or kind == SNOW then
        return Sims2Calendar.SimHailOrSnow(seasonTable, tuning[kind][season], kind, intensity, count)
    end
    if kind == RAIN then
        return Sims2Calendar.SimRain(seasonTable, tuning[RAIN][season], intensity, count)
    end
    return NONE, 0, Sims2Calendar.SimFallbackMinutes, count
end


function Sims2Calendar.SimBlendSeason(tuning, today, info)
    if today.held then
        return nil
    end
    local seasonTable = tuning.season[info.season]
    local length = tuning.lengths[info.season + 1]
    local daysLeft = info.length - info.position
    if length - daysLeft <= seasonTable[7] then
        return (Sims2Calendar.NextSeason(today, info.season, info.quadrant, -1))
    end
    if daysLeft <= seasonTable[8] then
        return (Sims2Calendar.NextSeason(today, info.season, info.quadrant, 1))
    end
    return nil
end

local function half(value)
    local result = value / 2
    if result < 0 then
        return math.ceil(result)
    end
    return math.floor(result)
end

--- how much the daily temperature can change from yesterday (default tuning): spring -15/+20, summer -10/+20, fall -20/+15, winter -30/+10
function Sims2Calendar.SimDailyTemperature(tuning, season, blend, yesterday)
    local ranges = tuning.ranges
    local low, high = ranges[season * 2 + 1], ranges[season * 2 + 2]
    if blend then
        low = half(low + ranges[blend * 2 + 1])
        high = half(high + ranges[blend * 2 + 2])
    end
    local value = low
    if high > low then
        value = low + math.random(high - low) - 1
    end
    local mods = tuning.mods[season]
    local change = value - yesterday
    if change < mods[11] then
        value = yesterday + mods[11]
    elseif change > mods[12] then
        value = yesterday + mods[12]
    end
    return value
end

function Sims2Calendar.SimActualTemperature(tuning, season, kind, intensity, hour, daily)
    local mods = tuning.mods[season]
    local effect = 0
    if kind == RAIN then
        if intensity == LIGHT then
            effect = mods[1]
        elseif intensity == HEAVY then
            effect = mods[2]
        else
            effect = mods[3]
        end
    elseif kind == HAIL then
        if intensity == LIGHT then
            effect = mods[4]
        else
            effect = mods[5]
        end
    elseif kind == SNOW then
        if intensity == LIGHT then
            effect = mods[6]
        else
            effect = mods[7]
        end
    end
    if hour >= Sims2Calendar.SimDayStartHour and hour <= Sims2Calendar.SimDayEndHour then
        effect = effect + mods[9]
    else
        effect = effect + mods[10]
    end
    local actual = daily + effect
    if actual < Sims2Calendar.SimLowestTemperature then
        actual = Sims2Calendar.SimLowestTemperature
    elseif actual > Sims2Calendar.SimHighestTemperature then
        actual = Sims2Calendar.SimHighestTemperature
    end
    return actual
end

function Sims2Calendar.SimTemperatureAllows(tuning, kind, actual)
    local valid = tuning.valid
    if kind == RAIN then
        return actual >= valid[1] and actual <= valid[2]
    elseif kind == HAIL then
        return actual >= valid[3] and actual <= valid[4]
    elseif kind == SNOW then
        return actual >= valid[5] and actual <= valid[6]
    end
    return true
end

function Sims2Calendar.ReadWeatherState()
    local controller = Sims2Calendar.ObjectIds(Sims2Calendar.ClimateGuid)[1]
    if not controller then
        return nil
    end
    local state = {
        segment = Sims2Calendar.ControllerValue(controller, 1),
        kind = Sims2Calendar.ControllerValue(controller, 2),
        nextKind = Sims2Calendar.ControllerValue(controller, 3),
        count = Sims2Calendar.ControllerValue(controller, 4),
        intensity = Sims2Calendar.ControllerValue(controller, 8),
        nextIntensity = Sims2Calendar.ControllerValue(controller, 9),
        machine = Sims2Calendar.ControllerValue(controller, 10),
        nextMinutes = Sims2Calendar.ControllerValue(controller, 11),
        daily = Sims2Calendar.ControllerValue(controller, 5),
        actual = Sims2Calendar.ControllerValue(controller, 6),
    }
    for _, name in pairs({ "segment", "kind", "nextKind", "count", "intensity", "nextIntensity", "machine", "nextMinutes",
        "daily", "actual" }) do
        if state[name] == nil then
            return nil
        end
    end
    state.today = Sims2Calendar.GetToday()
    state.segmentLeft, state.segmentSource = Sims2Calendar.SegmentMinutesLeft(state)
    return state
end

Sims2Calendar.SegmentWatchAttributes = { 1, 2, 3, 6, 8, 9, 10, 11 }

function Sims2Calendar.GameMinute()
    local hour, minute = Sims2Calendar.Global("Hour"), Sims2Calendar.Global("Minute")
    local day = Sims2Calendar.DayNumber(Sims2Calendar.Global("Year"), Sims2Calendar.Global("Month"),
        Sims2Calendar.Global("Day of Month"))
    if type(hour) ~= "number" or type(minute) ~= "number" or type(day) ~= "number" then
        return nil
    end
    return day * Sims2Calendar.SimDayMinutes + hour * 60 + minute
end

local function clock(gameMinute)
    local inDay = math.mod(gameMinute, Sims2Calendar.SimDayMinutes)
    return string.format("%02d:%02d", math.floor(inDay / 60), math.mod(inDay, 60))
end
function Sims2Calendar.ClockText(minutes)
    local inDay = math.mod(minutes, Sims2Calendar.SimDayMinutes)
    return Sims2Calendar.HourText(math.floor(inDay / 60), math.mod(inDay, 60))
end

local function serialize(value)
    local kind = type(value)
    if kind == "number" then
        return string.format("%.14g", value)
    elseif kind == "boolean" then
        return tostring(value)
    elseif kind == "string" then
        return string.format("%q", value)
    elseif kind == "table" then
        local parts = {}
        for key, item in pairs(value) do
            local keyText, itemText = serialize(key), serialize(item)
            if keyText and itemText then
                table.insert(parts, "[" .. keyText .. "]=" .. itemText)
            end
        end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return nil
end

function Sims2Calendar.LoadWeatherStore()
    if Sims2Calendar.weatherStore then
        return Sims2Calendar.weatherStore
    end
    local store = {}
    local file = Sims2Calendar.OpenLog(Sims2Calendar.WeatherStorePath, "r")
    if file then
        local text = file:read("*a") or ""
        file:close()
        local chunk = loadstring("return " .. text)
        if chunk then
            setfenv(chunk, {})
            local ok, saved = pcall(chunk)
            if ok and type(saved) == "table" then
                store = saved
            end
        end
    end
    Sims2Calendar.weatherStore = store
    return store
end

function Sims2Calendar.SaveWeatherStore()
    local file = Sims2Calendar.OpenLog(Sims2Calendar.WeatherStorePath, "w")
    if not file then
        return
    end
    file:write(serialize(Sims2Calendar.LoadWeatherStore()))
    file:close()
end

function Sims2Calendar.RememberWeather(watch, now)
    if not watch or not watch.lot or not now then
        return
    end
    local entry = { values = watch.values, source = watch.source }
    if watch.ends then
        entry.left = math.max(watch.ends - now, 0)
    end
    local cache = Sims2Calendar.forecastCache
    if cache and cache.lot == watch.lot then
        entry.key = cache.key
        entry.forecast = cache.forecast
        entry.version = Sims2Calendar.ForecastVersion
    end
    Sims2Calendar.LoadWeatherStore()[watch.lot] = entry
    watch.saved = now
    Sims2Calendar.SaveWeatherStore()
end

function Sims2Calendar.RestoreWeather(watch, now)
    local store = Sims2Calendar.LoadWeatherStore()
    local entry = store[watch.lot]
    watch.saved = now
    if not entry then
        return
    end
    local same = type(entry.values) == "table"
    for index = 1, table.getn(Sims2Calendar.SegmentWatchAttributes) do
        if same and entry.values[index] ~= watch.values[index] then
            same = false
        end
    end
    if not same then
        store[watch.lot] = nil
        Sims2Calendar.SaveWeatherStore()
        Sims2Calendar.Log("weather store: lot " .. tostring(watch.lot) .. " weather changed, saved forecast removed")
        return
    end
    if entry.left then
        watch.ends = now + entry.left
        watch.source = entry.source
    end
    if entry.key and entry.version == Sims2Calendar.ForecastVersion then
        Sims2Calendar.forecastCache = { lot = watch.lot, key = entry.key, forecast = entry.forecast }
    end
    Sims2Calendar.Log("weather store: lot " .. tostring(watch.lot) .. " restored, " .. tostring(entry.left) ..
        " min left (" .. tostring(entry.source) .. ")")
end

function Sims2Calendar.WatchWeatherSegment()
    local minute = Sims2Calendar.Global("Minute")
    local watch = Sims2Calendar.segmentWatch
    if watch and watch.minute == minute then
        return
    end
    local now = Sims2Calendar.GameMinute()
    local lot = Sims2Calendar.Global("Current House")
    local controller = Sims2Calendar.ObjectIds(Sims2Calendar.ClimateGuid)[1]
    if not now or not controller or Sims2Calendar.LotProblem() then
        if watch then
            Sims2Calendar.RememberWeather(watch, watch.now)
        end
        Sims2Calendar.segmentWatch = nil
        return
    end
    local values = {}
    for index = 1, table.getn(Sims2Calendar.SegmentWatchAttributes) do
        values[index] = Sims2Calendar.ControllerValue(controller, Sims2Calendar.SegmentWatchAttributes[index])
    end
    if values[1] == 0 then
        return
    end
    if not watch or watch.lot ~= lot then
        if watch then
            Sims2Calendar.RememberWeather(watch, watch.now)
        end
        watch = { lot = lot, minute = minute, now = now, values = values }
        Sims2Calendar.segmentWatch = watch
        Sims2Calendar.RestoreWeather(watch, now)
        return
    end
    watch.minute = minute
    watch.now = now
    local changed = false
    local what = ""
    for index = 1, table.getn(values) do
        if values[index] ~= watch.values[index] then
            changed = true
            what = what .. " attr" .. Sims2Calendar.SegmentWatchAttributes[index] .. " " .. tostring(watch.values[index]) ..
                "->" .. tostring(values[index])
        end
    end
    watch.values = values
    if changed then
        local note = ""
        if watch.ends then
            note = ", expected " .. clock(watch.ends) .. " (off by " .. (now - watch.ends) .. " min)"
        end
        watch.ends = now + values[1]
        watch.source = "seen"
        Sims2Calendar.Log("weather segment started at " .. clock(now) .. ", lasts " .. values[1] .. " min" .. note .. ", changed:" .. what)
        Sims2Calendar.RememberWeather(watch, now)
    elseif watch.ends and now > watch.ends + Sims2Calendar.SimSegmentGrace and (values[2] == NONE or values[2] == SNOW) then
        watch.ends = watch.ends + values[1]
        watch.source = "expected"
        Sims2Calendar.Log("weather segment ended with no change seen, next ends at " .. clock(watch.ends))
        Sims2Calendar.RememberWeather(watch, now)
    elseif not watch.saved or now - watch.saved >= Sims2Calendar.WeatherStoreEvery then
        Sims2Calendar.RememberWeather(watch, now)
    end
end

function Sims2Calendar.SegmentMinutesLeft(state)
    local watch = Sims2Calendar.segmentWatch
    local now = Sims2Calendar.GameMinute()
    if watch and watch.ends and now and watch.lot == Sims2Calendar.Global("Current House") then
        return math.max(watch.ends - now, 0), watch.source or "seen"
    end
    return math.floor(state.segment / 2), "guessed"
end

--- adds the segment's minutes to its day, splitting them if it goes past midnight
function Sims2Calendar.SimAddMinutes(result, kind, from, to, intensity)
    while from < to do
        local day = math.floor(from / Sims2Calendar.SimDayMinutes)
        local dayEnd = (day + 1) * Sims2Calendar.SimDayMinutes
        local part = math.min(to, dayEnd) - from
        if result[day] and result[day][kind] then
            result[day][kind] = result[day][kind] + part
            if kind ~= NONE and intensity then
                local levels = result[day].levels
                levels[kind] = levels[kind] or {}
                levels[kind][intensity] = (levels[kind][intensity] or 0) + part
            end
            if kind ~= NONE then
                local inDay = from - day * Sims2Calendar.SimDayMinutes
                for hour = math.floor(inDay / 60), math.floor((inDay + part - 1) / 60) do
                    local hourKinds = result[day].hours[hour] or {}
                    result[day].hours[hour] = hourKinds
                    hourKinds[kind] = math.max(hourKinds[kind] or 0, intensity or LIGHT)
                end
            end
        end
        from = from + part
    end
end

function Sims2Calendar.SimDayInfos(tuning, today, days)
    local infos = {}
    for day = 0, days do
        local info = Sims2Calendar.DayAt(today, day)
        infos[day] = { season = info.season, blend = Sims2Calendar.SimBlendSeason(tuning, today, info) }
    end
    return infos
end

function Sims2Calendar.WeatherSimRun(state, tuning, infos, days)
    local today = state.today
    local result = {}
    for day = 0, days - 1 do
        result[day] = { [NONE] = 0, [SNOW] = 0, [RAIN] = 0, [HAIL] = 0, levels = {}, hours = {} }
    end
    local stop = days * Sims2Calendar.SimDayMinutes
    local now = today.hour * 60 + today.minute
    local segmentEnd = now + state.segmentLeft
    local kind, intensity = state.kind, state.intensity
    local nextKind, nextIntensity, nextMinutes = state.nextKind, state.nextIntensity, state.nextMinutes
    local count = state.count
    local daily, actual = state.daily, state.actual
    local dailyDay = 0
    if today.pending then
        dailyDay = -1
    end
    result[0].daily = daily
    while now < stop do
        Sims2Calendar.SimAddMinutes(result, kind, now, math.min(segmentEnd, stop), intensity)
        now = segmentEnd
        local day = math.floor(now / Sims2Calendar.SimDayMinutes)
        local info = infos[day] or infos[days]
        local blend = info.blend
        if day ~= dailyDay then
            dailyDay = day
            daily = Sims2Calendar.SimDailyTemperature(tuning, info.season, blend, daily)
            if result[day] then
                result[day].daily = daily
            end
        end
        kind, intensity = nextKind, nextIntensity
        segmentEnd = now + nextMinutes
        if kind ~= NONE then
            count = count + 1
        end
        nextKind, nextIntensity, nextMinutes, count = Sims2Calendar.SimGetNextWeather(tuning, info.season, blend, kind,
            intensity, count)
        if not Sims2Calendar.SimTemperatureAllows(tuning, nextKind, actual) then
            nextKind, nextIntensity = NONE, 0
        end
        local hour = math.floor(math.mod(now, Sims2Calendar.SimDayMinutes) / 60)
        actual = Sims2Calendar.SimActualTemperature(tuning, info.season, kind, intensity, hour, daily)
    end
    return result
end

function Sims2Calendar.WeatherSimPrediction(state, days, runs)
    days = days or Sims2Calendar.SimDays
    runs = runs or Sims2Calendar.SimRuns
    if not state or state.machine ~= -1 then
        return nil
    end
    local tuning = Sims2Calendar.LoadWeatherTuning()
    if not tuning then
        return nil
    end
    local infos = Sims2Calendar.SimDayInfos(tuning, state.today, days)
    local forecast = {}
    for day = 0, days - 1 do
        forecast[day] = { [NONE] = 0, [SNOW] = 0, [RAIN] = 0, [HAIL] = 0, dailyTotal = 0, runs = runs,
            strength = { [SNOW] = {}, [RAIN] = {}, [HAIL] = {} }, hours = {}, storms = 0, hourKinds = {},
            hourKind = {}, hourChance = {}, hourStrong = {}, hourIntense = {}, bands = {}, blockKinds = {},
            blockStrong = {}, blocks = {} }
        for block = 1, 24 / Sims2Calendar.BlockHours do
            forecast[day].blockKinds[block] = { [SNOW] = 0, [RAIN] = 0, [HAIL] = 0 }
            forecast[day].blockStrong[block] = { [SNOW] = 0, [RAIN] = 0, [HAIL] = 0 }
        end
        for hour = 0, 23 do
            forecast[day].hours[hour] = 0
            forecast[day].hourKinds[hour] = { [SNOW] = 0, [RAIN] = 0, [HAIL] = 0 }
            forecast[day].hourStrong[hour] = { [SNOW] = 0, [RAIN] = 0, [HAIL] = 0 }
        end
    end
    for run = 1, runs do
        local result = Sims2Calendar.WeatherSimRun(state, tuning, infos, days)
        for day = 0, days - 1 do
            local kind = Sims2Calendar.SimDayKind(result[day])
            forecast[day][kind] = forecast[day][kind] + 1
            local seen = {}
            for hour, kinds in pairs(result[day].hours) do
                forecast[day].hours[hour] = forecast[day].hours[hour] + 1
                local block = math.floor(hour / Sims2Calendar.BlockHours) + 1
                seen[block] = seen[block] or {}
                for kind, level in pairs(kinds) do
                    forecast[day].hourKinds[hour][kind] = forecast[day].hourKinds[hour][kind] + 1
                    if level >= Sims2Calendar.StormIntensity then
                        forecast[day].hourStrong[hour][kind] = forecast[day].hourStrong[hour][kind] + 1
                    end
                    seen[block][kind] = math.max(seen[block][kind] or 0, level)
                end
            end
            for block, kinds in pairs(seen) do
                for kind, level in pairs(kinds) do
                    forecast[day].blockKinds[block][kind] = forecast[day].blockKinds[block][kind] + 1
                    if level >= Sims2Calendar.StormIntensity then
                        forecast[day].blockStrong[block][kind] = forecast[day].blockStrong[block][kind] + 1
                    end
                end
            end
            if kind ~= NONE then
                local main, mainMinutes = LIGHT, 0
                for level, minutes in pairs(result[day].levels[kind] or {}) do
                    if minutes > mainMinutes then
                        main, mainMinutes = level, minutes
                    end
                end
                local counts = forecast[day].strength[kind]
                counts[main] = (counts[main] or 0) + 1
                if kind == RAIN and result[day].levels[RAIN] and result[day].levels[RAIN][TORRENTIAL] then
                    forecast[day].storms = forecast[day].storms + 1
                end
            end
            forecast[day].dailyTotal = forecast[day].dailyTotal + (result[day].daily or state.daily)
            if day >= 1 and day <= Sims2Calendar.TemperatureDays then
                local band = Sims2Calendar.TemperatureBand(Sims2Calendar.SimActualTemperature(tuning, infos[day].season,
                    NONE, nil, Sims2Calendar.TemperatureHour, result[day].daily or state.daily))
                forecast[day].bands[band] = (forecast[day].bands[band] or 0) + 1
            end
        end
    end
    for day = 0, days - 1 do
        local entry = forecast[day]
        entry.wetKind = RAIN
        for _, kind in pairs({ SNOW, RAIN, HAIL }) do
            if entry[kind] > entry[entry.wetKind] then
                entry.wetKind = kind
            end
        end
        entry.wetChance = math.floor(entry[entry.wetKind] * 100 / runs + 0.5)
        entry.kind = NONE
        if entry.wetChance >= Sims2Calendar.SimWetChance then
            entry.kind = entry.wetKind
        end
        entry.chance = entry.wetChance
        entry.storm = entry.kind == RAIN and entry.storms * 100 >= Sims2Calendar.SimStormShare * entry[RAIN]
        entry.peakHour, entry.peakChance = nil, 0
        for hour = 0, 23 do
            entry.hours[hour] = math.floor(entry.hours[hour] * 100 / runs + 0.5)
            if entry.hours[hour] > entry.peakChance then
                entry.peakHour, entry.peakChance = hour, entry.hours[hour]
            end
            local kinds, best = entry.hourKinds[hour], RAIN
            for _, kind in pairs({ SNOW, RAIN, HAIL }) do
                if kinds[kind] > kinds[best] then
                    best = kind
                end
            end
            entry.hourKind[hour] = best
            entry.hourChance[hour] = math.floor(kinds[best] * 100 / runs + 0.5)
            entry.hourIntense[hour] = kinds[best] > 0 and entry.hourStrong[hour][best] * 2 >= kinds[best]
        end
        entry.intensity = 0
        if entry.kind ~= NONE then
            local counts, best = entry.strength[entry.kind], 0
            for level = LIGHT, TORRENTIAL do
                if (counts[level] or 0) > best then
                    entry.intensity, best = level, counts[level]
                end
            end
        end
        entry.daily = math.floor(entry.dailyTotal / runs + 0.5)
        for block = 1, table.getn(entry.blockKinds) do
            local kinds, best = entry.blockKinds[block], RAIN
            for _, kind in pairs({ SNOW, RAIN, HAIL }) do
                if kinds[kind] > kinds[best] then
                    best = kind
                end
            end
            entry.blocks[block] = { kind = best, chance = math.floor(kinds[best] * 100 / runs + 0.5),
                intense = kinds[best] > 0 and entry.blockStrong[block][best] * 2 >= kinds[best] }
        end
        entry.temperatures = nil
        if day >= 1 and day <= Sims2Calendar.TemperatureDays then
            entry.temperatures = {}
            for band, count in pairs(entry.bands) do
                table.insert(entry.temperatures, { band = band, chance = math.floor(count * 100 / runs + 0.5) })
            end
            table.sort(entry.temperatures, function(a, b)
                return a.chance > b.chance
            end)
            entry.temperatureBand = entry.temperatures[1] and entry.temperatures[1].band
        end
    end
    return forecast
end

function Sims2Calendar.SimDayKind(minutes)
    local best, bestMinutes = NONE, Sims2Calendar.SimMinWetMinutes - 1
    for _, kind in pairs({ SNOW, RAIN, HAIL }) do
        if minutes[kind] > bestMinutes then
            best, bestMinutes = kind, minutes[kind]
        end
    end
    return best
end

function Sims2Calendar.KnownWeather(state)
    local known = {}
    local now = state.today.hour * 60 + state.today.minute
    if state.kind ~= NONE then
        table.insert(known, { kind = state.kind, intensity = state.intensity, from = now, to = now + state.segmentLeft })
    end
    if state.nextKind ~= NONE then
        local from = now + state.segmentLeft
        table.insert(known, { kind = state.nextKind, intensity = state.nextIntensity, from = from,
            to = from + state.nextMinutes })
    end
    return known
end

function Sims2Calendar.CurrentWeatherUntil(state)
    if state.segmentSource == "guessed" or state.machine ~= -1 or
        (state.nextKind == state.kind and state.nextIntensity == state.intensity) then
        return nil
    end
    return state.today.hour * 60 + state.today.minute + state.segmentLeft
end

function Sims2Calendar.AddKnownStarts(forecast, state)
    if state.segmentSource == "guessed" then
        return
    end
    local known = Sims2Calendar.KnownWeather(state)
    for index = 1, table.getn(known) do
        local part = known[index]
        local day = math.floor(part.from / Sims2Calendar.SimDayMinutes)
        local entry = forecast[day]
        if day > 0 and entry and not entry.knownFrom and part.kind == entry.kind then
            entry.knownFrom = part.from
        end
    end
end

function Sims2Calendar.ForecastKey(state)
    return table.concat({ state.today.lot, state.today.dayNumber, state.segment, state.kind, state.intensity,
        state.nextKind, state.nextIntensity, state.nextMinutes, state.machine, state.segmentSource,
        tostring(state.today.season), tostring(state.today.daysLeft), tostring(state.today.daysAdditional) }, ",")
end

function Sims2Calendar.CalendarForecast()
    local ok, forecast = pcall(function()
        local state = Sims2Calendar.ReadWeatherState()
        if not state then
            return nil
        end
        local key = Sims2Calendar.ForecastKey(state)
        local saved = Sims2Calendar.forecastCache
        if saved and saved.key == key then
            return saved.forecast
        end
        local result = Sims2Calendar.WeatherSimPrediction(state)
        if result then
            Sims2Calendar.AddKnownStarts(result, state)
        end
        Sims2Calendar.forecastCache = { lot = state.today.lot, key = key, forecast = result }
        local watch = Sims2Calendar.segmentWatch
        if watch and watch.lot == state.today.lot then
            Sims2Calendar.RememberWeather(watch, Sims2Calendar.GameMinute())
        end
        return result
    end)
    if not ok then
        Sims2Calendar.LogProblem("weather forecast", forecast)
        return nil
    end
    return forecast
end
