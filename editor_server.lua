local ESX = exports['es_extended']:getSharedObject()

local resource = GetCurrentResourceName()
local positions = json.decode(LoadResourceFile(resource, 'positions.json') or '{}') or {}

local models = {}
for _, entry in ipairs(Config.Trucks) do models[entry.model] = true end

local function allowed(src)
    if not Config.Editor.Enabled then return false end
    local xPlayer = ESX.GetPlayerFromId(src)
    return xPlayer ~= nil and Config.Editor.Groups[xPlayer.getGroup()] == true
end

local function number(value, limit)
    if type(value) ~= 'number' or value ~= value or math.abs(value) > limit then return end
    return value + 0.0
end

local function point(value)
    if type(value) ~= 'table' then return end
    local x, y, z = number(value.x, 8.0), number(value.y, 8.0), number(value.z, 8.0)
    if x and y and z then return { x = x, y = y, z = z } end
end

local function doorList(value)
    local list, seen = {}, {}
    if type(value) ~= 'table' then return list end
    for i = 1, 6 do
        local door = math.tointeger(value[i])
        if door and door >= 0 and door <= 5 and not seen[door] then
            seen[door] = true
            list[#list + 1] = door
        end
    end
    return list
end

local function sanitize(data)
    if type(data) ~= 'table' then return end
    local clean = { sell = point(data.sell), exit = point(data.exit) }
    local seat = point(data.seat)
    local heading = seat and number(data.seat.h, 360.0)
    if heading then
        seat.h = heading
        clean.seat = seat
    end
    if type(data.doors) == 'table' then
        clean.doors = { entry = doorList(data.doors.entry), serve = doorList(data.doors.serve) }
    end
    if type(data.props) == 'table' then
        clean.props = {}
        for i = 1, math.min(#data.props, Config.Editor.MaxVehicleProps or 10) do
            local entry = data.props[i]
            if type(entry) == 'table' then
                local model = type(entry.model) == 'string' and entry.model:match('^[%w_%-]+
end

lib.callback.register('mist_cook:GetPositions', function()
    return positions
end)

RegisterNetEvent('mist_cook:SavePosition', function(model, data)
    local src = source
    if not allowed(src) or not models[model] then return end
    local value
    if data ~= false then
        value = sanitize(data)
        if not value then return end
    end
    positions[model] = value
    local ok = SaveResourceFile(resource, 'positions.json', json.encode(positions, { indent = true }), -1)
    TriggerClientEvent('mist_cook:Positions', -1, positions)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'FoodTruck editor',
        description = ok and 'Positions saved.' or 'Could not write positions.json.',
        type = ok and 'success' or 'error'
    })
end)

if Config.Editor.Enabled then
    RegisterCommand(Config.Editor.Command, function(src)
        if src == 0 or not allowed(src) then return end
        TriggerClientEvent('mist_cook:OpenEditor', src)
    end, false)
end
) and #entry.model <= 60 and entry.model or nil
                local offset = point(entry)
                local heading = number(entry.h or 0.0, 360.0)
                local rx, ry, rz = number(entry.rx or 0.0, 360.0), number(entry.ry or 0.0, 360.0), number(entry.rz or 0.0, 360.0)
                if model and offset and heading and rx and ry and rz then
                    clean.props[#clean.props + 1] = {
                        model = model, x = offset.x, y = offset.y, z = offset.z,
                        h = heading, rx = rx, ry = ry, rz = rz
                    }
                end
            end
        end
    end
    if next(clean) then return clean end
end

lib.callback.register('mist_cook:GetPositions', function()
    return positions
end)

RegisterNetEvent('mist_cook:SavePosition', function(model, data)
    local src = source
    if not allowed(src) or not models[model] then return end
    local value
    if data ~= false then
        value = sanitize(data)
        if not value then return end
    end
    positions[model] = value
    local ok = SaveResourceFile(resource, 'positions.json', json.encode(positions, { indent = true }), -1)
    TriggerClientEvent('mist_cook:Positions', -1, positions)
    TriggerClientEvent('ox_lib:notify', src, {
        title = 'FoodTruck editor',
        description = ok and 'Positions saved.' or 'Could not write positions.json.',
        type = ok and 'success' or 'error'
    })
end)

if Config.Editor.Enabled then
    RegisterCommand(Config.Editor.Command, function(src)
        if src == 0 or not allowed(src) then return end
        TriggerClientEvent('mist_cook:OpenEditor', src)
    end, false)
end
