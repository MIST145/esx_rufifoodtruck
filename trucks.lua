Truck = { models = {}, positions = {}, editing = false }

local byHash = {}
for _, entry in ipairs(Config.Trucks) do
    Truck.models[#Truck.models + 1] = entry.model
    byHash[joaat(entry.model) & 0xFFFFFFFF] = entry.model
end

local original = { taco = true, taco2 = true }

function Truck.model(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return end
    return byHash[GetEntityModel(vehicle) & 0xFFFFFFFF]
end

local function saved(vehicle)
    return Truck.positions[Truck.model(vehicle)]
end

local function toVector(point)
    return vector3(point.x + 0.0, point.y + 0.0, point.z + 0.0)
end

function Truck.attachAt(vehicle, seat)
    AttachEntityToEntity(cache.ped, vehicle, 0, seat.x + 0.0, seat.y + 0.0, seat.z + 0.0, 0.0, 0.0, seat.h + 0.0, false, false, false, false, 20, true)
end

function Truck.defaultSeat(vehicle)
    local min = GetModelDimensions(GetEntityModel(vehicle))
    return { x = 0.3, y = min.y + 1.2, z = 0.6, h = -90.0 }
end

function Truck.attach(vehicle)
    local data = saved(vehicle)
    if data and data.seat then return Truck.attachAt(vehicle, data.seat) end
    if original[Truck.model(vehicle)] then
        AttachEntityToEntity(cache.ped, vehicle, 19, 1.1, -3.2, 0.6, 0.0, 0.0, -90.0, false, false, false, false, 20, true)
        return
    end
    Truck.attachAt(vehicle, Truck.defaultSeat(vehicle))
end

function Truck.counter(vehicle)
    local data = saved(vehicle)
    if original[Truck.model(vehicle)] and not (data and data.seat) then return 2.0 end
    local min, max = GetModelDimensions(GetEntityModel(vehicle))
    local position = GetOffsetFromEntityGivenWorldCoords(vehicle, GetEntityCoords(cache.ped))
    local ahead = GetOffsetFromEntityGivenWorldCoords(vehicle, GetEntityCoords(cache.ped) + GetEntityForwardVector(cache.ped))
    local x, y = ahead.x - position.x, ahead.y - position.y
    local edge = 20.0
    if math.abs(x) > 0.01 then edge = math.min(edge, ((x > 0 and max.x or min.x) - position.x) / x) end
    if math.abs(y) > 0.01 then edge = math.min(edge, ((y > 0 and max.y or min.y) - position.y) / y) end
    return math.max(2.0, math.min(edge + 0.7, 6.0))
end

function Truck.atSellPoint(vehicle)
    local coords = GetEntityCoords(cache.ped)
    local data = saved(vehicle)
    if data and data.sell then
        local point = toVector(data.sell)
        return #(coords - GetOffsetFromEntityInWorldCoords(vehicle, point.x, point.y, point.z)) <= Config.SellRadius
    end
    if original[Truck.model(vehicle)] then
        local rear = GetWorldPositionOfEntityBone(vehicle, GetEntityBoneIndexByName(vehicle, 'platelight'))
        local front = GetWorldPositionOfEntityBone(vehicle, GetEntityBoneIndexByName(vehicle, 'bonnet'))
        return #(coords - rear) < 2.0 and #(coords - front) > 6.0
    end
    local min = GetModelDimensions(GetEntityModel(vehicle))
    return #(coords - GetOffsetFromEntityInWorldCoords(vehicle, 0.0, min.y - 0.5, 0.0)) <= Config.SellRadius
end

function Truck.exit(vehicle)
    local data = saved(vehicle)
    if data and data.exit then
        local point = toVector(data.exit)
        return GetOffsetFromEntityInWorldCoords(vehicle, point.x, point.y, point.z - 1.0)
    end
    if original[Truck.model(vehicle)] then
        return GetOffsetFromEntityInWorldCoords(vehicle, 0.0, -6.0, 0.0)
    end
    local min = GetModelDimensions(GetEntityModel(vehicle))
    return GetOffsetFromEntityInWorldCoords(vehicle, 0.0, min.y - 1.5, 0.0)
end

function Truck.doors(vehicle)
    local data = saved(vehicle)
    local doors = data and data.doors
    return { entry = doors and doors.entry or { 2, 3 }, serve = doors and doors.serve or { 5 } }
end

function Truck.setDoors(vehicle, doors, open)
    for _, door in ipairs(doors) do
        if open then
            SetVehicleDoorOpen(vehicle, door, false, false)
        else
            SetVehicleDoorShut(vehicle, door, false)
        end
    end
end

RegisterNetEvent('mist_cook:Positions', function(positions)
    Truck.positions = positions or {}
end)

CreateThread(function()
    Truck.positions = lib.callback.await('mist_cook:GetPositions', false) or {}
end)

function Truck.relative(vehicle)
    local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, GetEntityCoords(cache.ped))
    local h = (GetEntityHeading(cache.ped) - GetEntityHeading(vehicle) + 180.0) % 360.0 - 180.0
    return { x = offset.x, y = offset.y, z = offset.z, h = h }
end

function Truck.glide(vehicle, from, to, alive)
    local dx, dy, dz = to.x - from.x, to.y - from.y, to.z - from.z
    local distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    if distance > 0.05 then
        local heading = math.deg(math.atan(-dx, dy))
        local walk = Config.Cook.WalkAnim
        if DoesAnimDictExist(walk.dict) then
            lib.requestAnimDict(walk.dict, 5000)
            TaskPlayAnim(cache.ped, walk.dict, walk.clip, 4.0, -4.0, -1, 1, 0.0, false, false, false)
        end
        local duration, started = distance / Config.Cook.WalkSpeed * 1000, GetGameTimer()
        local progress = 0.0
        while progress < 1.0 and alive() do
            progress = math.min(1.0, (GetGameTimer() - started) / duration)
            Truck.attachAt(vehicle, { x = from.x + dx * progress, y = from.y + dy * progress, z = from.z + dz * progress, h = heading })
            Wait(0)
        end
        ClearPedTasks(cache.ped)
    end
    if alive() then Truck.attachAt(vehicle, to) end
end

function Truck.counterSpot(home, slot)
    local angle = math.rad(home.h)
    local side = slot and (slot - 2.5) * 0.25 or 0.0
    return {
        x = home.x - math.sin(angle) * 0.6 + math.cos(angle) * side,
        y = home.y + math.cos(angle) * 0.6 + math.sin(angle) * side,
        z = home.z + 0.04,
        h = home.h
    }
end

function Truck.attachProp(object, vehicle, spot)
    AttachEntityToEntity(object, vehicle, 0,
        spot.x + 0.0, spot.y + 0.0, spot.z + 0.0,
        spot.rx or 0.0, spot.ry or 0.0, spot.rz or spot.h or 0.0,
        false, false, false, false, 2, true)
end

function Truck.createVehicleProps(vehicle)
    if Config.Editor.VehiclePropsEnabled == false then return {} end
    local data = saved(vehicle)
    local created = {}
    if not data or type(data.props) ~= 'table' then return created end
    for _, entry in ipairs(data.props) do
        local hash = joaat(entry.model)
        if IsModelInCdimage(hash) then
            lib.requestModel(hash, 5000)
            if HasModelLoaded(hash) then
                local coords = GetEntityCoords(vehicle)
                local object = CreateObject(hash, coords.x, coords.y, coords.z, true, true, true)
                SetModelAsNoLongerNeeded(hash)
                if object and object ~= 0 and DoesEntityExist(object) then
                    SetEntityAsMissionEntity(object, true, true)
                    Truck.attachProp(object, vehicle, entry)
                    created[#created + 1] = object
                end
            end
        end
    end
    return created
end

function Truck.deleteVehicleProps(objects)
    for _, object in ipairs(objects or {}) do
        if object and DoesEntityExist(object) then
            if NetworkGetEntityIsNetworked(object) then
                local started = GetGameTimer()
                NetworkRequestControlOfEntity(object)
                while not NetworkHasControlOfEntity(object) and GetGameTimer() - started < 750 do
                    Wait(0)
                    NetworkRequestControlOfEntity(object)
                end
            end
            DetachEntity(object, true, true)
            SetEntityAsMissionEntity(object, true, true)
            DeleteEntity(object)
        end
    end
end

RegisterNetEvent('mist_cook:Menus', function(menus)
    Menu.saved = menus or {}
end)

CreateThread(function()
    Menu.saved = lib.callback.await('mist_cook:GetMenus', false) or {}
end)
