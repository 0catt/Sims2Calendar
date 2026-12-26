Sims2Calendar = Sims2Calendar or {}

Sims2Calendar.WeatherKinds = {
    None = 0,
    Snow = 1,
    Rain = 2,
    Hail = 3,
}

Sims2Calendar.WeatherImages = {
    [Sims2Calendar.WeatherKinds.None] = "{7faa9089,00000001}",
    [Sims2Calendar.WeatherKinds.Snow] = "{7fa3211c,00000001}",
    [Sims2Calendar.WeatherKinds.Rain] = "{7f609690,00000004}",
    [Sims2Calendar.WeatherKinds.Hail] = "{7f609690,00000003}",
}

Sims2Calendar.WeatherIds = {
    [Sims2Calendar.WeatherKinds.None] = "clear",
    [Sims2Calendar.WeatherKinds.Snow] = "snow",
    [Sims2Calendar.WeatherKinds.Rain] = "rain",
    [Sims2Calendar.WeatherKinds.Hail] = "hail",
}

Sims2Calendar.IntensityIds = {
    [Sims2Calendar.WeatherKinds.Rain] = { [1] = "light", [2] = "heavy", [3] = "torrential" },
    [Sims2Calendar.WeatherKinds.Snow] = { [1] = "light", [2] = "heavy" },
    [Sims2Calendar.WeatherKinds.Hail] = { [1] = "light", [2] = "heavy" },
}

function Sims2Calendar.WeatherKindName(kind)
    return Sims2Calendar.T("weather." .. tostring(Sims2Calendar.WeatherIds[kind]))
end

function Sims2Calendar.IntensityName(kind, intensity)
    local ids = Sims2Calendar.IntensityIds[kind]
    if ids and ids[intensity] then
        return Sims2Calendar.T("weather." .. Sims2Calendar.WeatherIds[kind] .. "." .. ids[intensity])
    end
    return nil
end

Sims2Calendar.WeatherHeaderImages = {
    sunny = "{499db772,ca1e5054}",
    sunnyCloud = "{499db772,ca1e5053}",
    rain = "{499db772,ca1e504e}",
    rainThunder = "{499db772,ca1e504d}",
    thunder = "{499db772,ca1e5050}",
    snow = "{499db772,ca1e504f}",
    hail = "{499db772,ca1e504c}",
    night = "{499db772,ca1e5052}",
}
Sims2Calendar.WeatherBigImages = {
    sunny = "{499db772,ca1e5034}",
    sunnyCloud = "{499db772,ca1e5040}",
    rain = "{499db772,ca1e503e}",
    rainThunder = "{499db772,ca1e5042}",
    thunder = "{499db772,ca1e5041}",
    snow = "{499db772,ca1e503f}",
    hail = "{499db772,ca1e5036}",
    night = "{499db772,ca1e5037}",
}
Sims2Calendar.StormIntensity = 2
Sims2Calendar.HourLowChance = 10
Sims2Calendar.WeatherCardImages = {
    sunny = "{499db772,ca1e5043}",
    sunnyCloud = "{499db772,ca1e5044}",
    rain = "{499db772,ca1e5046}",
    snow = "{499db772,ca1e5047}",
    night = "{499db772,ca1e5048}",
    hail = "{499db772,ca1e5049}",
    rainThunder = "{499db772,ca1e504a}",
    thunder = "{499db772,ca1e504b}",
}
Sims2Calendar.HourIcons = {
    [Sims2Calendar.WeatherKinds.None] = "sunny",
    [Sims2Calendar.WeatherKinds.Snow] = "snow",
    [Sims2Calendar.WeatherKinds.Rain] = "rain",
    [Sims2Calendar.WeatherKinds.Hail] = "hail",
}
Sims2Calendar.NightStartHour = 20
Sims2Calendar.NightEndHour = 7

function Sims2Calendar.MostlyNight(from, to)
    local night = 0
    for hour = from, to do
        if hour >= Sims2Calendar.NightStartHour or hour < Sims2Calendar.NightEndHour then
            night = night + 1
        end
    end
    return night * 2 > to - from + 1
end

Sims2Calendar.WeatherIconRules = {
    { icon = "snow", when = function(weather) return weather.kind == Sims2Calendar.WeatherKinds.Snow end },
    { icon = "rainThunder", when = function(weather)
        return weather.kind == Sims2Calendar.WeatherKinds.Rain and (weather.lightning or weather.intense)
    end },
    { icon = "rain", when = function(weather) return weather.kind == Sims2Calendar.WeatherKinds.Rain end },
    { icon = "hail", when = function(weather) return weather.kind == Sims2Calendar.WeatherKinds.Hail end },
    { icon = "thunder", when = function(weather) return weather.lightning end },
    { icon = "sunnyCloud", when = function(weather)
        return weather.kind == Sims2Calendar.WeatherKinds.None and weather.cloudy
    end },
    { icon = "night", when = function(weather) return weather.kind == Sims2Calendar.WeatherKinds.None and weather.night end },
    { icon = "sunny", when = function(weather) return weather.kind == Sims2Calendar.WeatherKinds.None end },
}

function Sims2Calendar.WeatherImage(kind)
    return Sims2Calendar.WeatherImages[kind]
end

function Sims2Calendar.LotWeatherValue(method)
    local lot = Sims2Calendar.Global("Current House")
    if not lot or lot == 0 then
        return nil
    end
    local ok, value = pcall(function()
        local info = WeatherInfo.new(lot)
        return info[method](info)
    end)
    if ok and type(value) == "number" then
        return value
    end
    return nil
end

function Sims2Calendar.ControllerValue(controller, attribute)
    local ok, value = pcall(GetObjectAttribute, controller, attribute)
    if ok and type(value) == "number" then
        return value
    end
    return nil
end

function Sims2Calendar.ReadWeather()
    local kind = Sims2Calendar.CurrentWeather()
    if kind == nil then
        return nil
    end
    local controller = Sims2Calendar.ObjectIds(Sims2Calendar.ClimateGuid)[1]
    local stormMode = controller and Sims2Calendar.ControllerValue(controller, 13)
    local stormMinutes = controller and Sims2Calendar.ControllerValue(controller, 15)
    local intensity = Sims2Calendar.LotWeatherValue("getPrecipitationIntensity")
    local clarity = Sims2Calendar.LotWeatherValue("getSkyClarity")
    local hour = Sims2Calendar.Global("Hour")
    return {
        kind = kind,
        lightning = (stormMode ~= nil and stormMode ~= 0) or (stormMinutes ~= nil and stormMinutes ~= 0),
        intensity = intensity,
        intense = intensity ~= nil and intensity >= Sims2Calendar.StormIntensity,
        cloudy = clarity ~= nil and clarity > 0,
        night = hour ~= nil and (hour >= Sims2Calendar.NightStartHour or hour < Sims2Calendar.NightEndHour),
    }
end

function Sims2Calendar.WeatherName(weather)
    return Sims2Calendar.IntensityName(weather.kind, weather.intensity) or Sims2Calendar.WeatherKindName(weather.kind)
end

function Sims2Calendar.WeatherIcon(weather)
    if not weather then
        return nil
    end
    local rules = Sims2Calendar.WeatherIconRules
    for index = 1, table.getn(rules) do
        if rules[index].when(weather) then
            return rules[index].icon
        end
    end
    return nil
end

function Sims2Calendar.ForecastWeather(entry)
    return { kind = entry.kind, intensity = entry.intensity,
        intense = entry.storm or entry.intensity >= Sims2Calendar.StormIntensity }
end

function Sims2Calendar.ForecastText(entry)
    local text = Sims2Calendar.WeatherName(Sims2Calendar.ForecastWeather(entry))
    if entry.kind == Sims2Calendar.WeatherKinds.None then
        return text
    end
    if entry.knownFrom then
        text = Sims2Calendar.T("weather.from", { weather = text, time = Sims2Calendar.ClockText(entry.knownFrom) })
    end
    return Sims2Calendar.T("weather.withChance", { weather = text, chance = entry.chance })
end

function Sims2Calendar.ForecastTip(entry)
    return Sims2Calendar.Tooltip(Sims2Calendar.T("tip.weatherForecast"), Sims2Calendar.ForecastText(entry))
end

function Sims2Calendar.CurrentWeather()
    local controller = Sims2Calendar.ObjectIds(Sims2Calendar.ClimateGuid)[1]
    if not controller then
        return nil
    end
    local okMachine, machine = pcall(GetObjectAttribute, controller, 10)
    local okForced, forced = pcall(GetObjectAttribute, controller, 14)
    if not okMachine or not okForced or type(machine) ~= "number" or type(forced) ~= "number" then
        return nil
    end
    local kind = nil
    if machine ~= -1 and forced ~= -1 then
        kind = forced
    else
        local ok, current = pcall(GetObjectAttribute, controller, 2)
        if ok and type(current) == "number" then
            kind = current
        end
    end
    return kind
end

function Sims2Calendar.CurrentTemperature()
    local controller = Sims2Calendar.ObjectIds(Sims2Calendar.ClimateGuid)[1]
    if not controller then
        return nil
    end
    local ok, temperature = pcall(GetObjectAttribute, controller, 6)
    if ok and type(temperature) == "number" then
        return temperature
    end
    return nil
end

Sims2Calendar.TemperatureRanges = {
    { below = -50, id = "freezing", image = "{499db772,dafe0137}" },
    { below = -25, id = "cold", image = "{499db772,dafe0140}" },
    { below = 25, id = "comfortable", image = "{499db772,dafe0366}" },
    { below = 50, id = "hot", image = "{499db772,dafe0141}" },
    { id = "veryHot", image = "{499db772,dafe0142}" },
}

Sims2Calendar.DayBlockIds = { "night", "morning", "afternoon", "evening" }
Sims2Calendar.DayBlockCount = 4

function Sims2Calendar.DayBlockName(index)
    return Sims2Calendar.T("weather.block." .. tostring(Sims2Calendar.DayBlockIds[index]))
end

function Sims2Calendar.TemperatureName(band)
    local range = Sims2Calendar.TemperatureRanges[band]
    return Sims2Calendar.T("temperature." .. tostring(range and range.id))
end

function Sims2Calendar.TemperatureBand(temperature)
    local ranges = Sims2Calendar.TemperatureRanges
    for index = 1, table.getn(ranges) do
        if not ranges[index].below or temperature < ranges[index].below then
            return index
        end
    end
    return table.getn(ranges)
end

function Sims2Calendar.TemperatureForecastText(entry)
    if not entry or not entry.temperatures then
        return nil
    end
    local likely = entry.temperatures[1]
    if not likely then
        return nil
    end
    return Sims2Calendar.T("weather.withChance", { weather = Sims2Calendar.TemperatureName(likely.band), chance = likely.chance })
end
