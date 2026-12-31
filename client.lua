local ESX = exports['es_extended']:getSharedObject()

local ownPlate
local selling, transition, cooking = false, false, false
local truck
local counterProps, cookToken = {}, nil
local truckProps = {}
local job, customer, customerBlip, order, speech
local cam, camAngle, camZoom, camHeight = nil, 0.0, 10.0, 0.0
local isAnimated = false
local props = {}
local lastCustomer
local shopBlip
local modifying = false
local extraBlips = {}
local supplierZone

local function notify(description, kind)
    lib.notify({ title = 'FoodTruck', description = description, type = kind or 'inform' })
end

local function context(id, title, options)
    lib.registerContext({ id = id, title = title, options = options })
    lib.showContext(id)
end

local function isTruckModel(vehicle)
    return Truck.model(vehicle) ~= nil
end

local function isOwnTruck(vehicle)
    return ownPlate ~= nil and isTruckModel(vehicle)
        and ESX.Math.Trim(GetVehicleNumberPlateText(vehicle)) == ownPlate
end

local function isAtTruck()
    return selling and isTruckModel(truck) and #(GetEntityCoords(cache.ped) - GetEntityCoords(truck)) <= Config.TruckDistance
end

local function refreshPlate()
    ownPlate = lib.callback.await('mist_cook:CheckOwner', false)
end

local function spawnProp(model, coords)
    local hash = joaat(model)
    if not IsModelInCdimage(hash) then return end
    lib.requestModel(hash, 5000)
    local object = CreateObject(hash, coords.x, coords.y, coords.z, true, true, true)
    SetModelAsNoLongerNeeded(hash)
    props[object] = true
    return object
end

local function deleteProp(object)
    if not object then return end
    props[object] = nil
    if DoesEntityExist(object) then
        SetEntityAsMissionEntity(object, true, true)
        DeleteEntity(object)
    end
end

local function createTruckProps(vehicle)
    Truck.deleteVehicleProps(truckProps)
    truckProps = Truck.createVehicleProps(vehicle)
end

local function deleteTruckProps()
    Truck.deleteVehicleProps(truckProps)
    truckProps = {}
end

local function consume(model, isDrink)
    if isAnimated then return end
    isAnimated = true
    CreateThread(function()
        local ped = PlayerPedId()
        local prop = spawnProp(model, GetEntityCoords(ped) + vector3(0.0, 0.0, 0.2))
        local dict = isDrink and 'mp_player_intdrink' or 'mp_player_inteat@burger'
        if prop then
            if isDrink then
                AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 18905), 0.12, 0.008, 0.03, 240.0, -60.0, 0.0, true, true, false, true, 1, true)
            else
                AttachEntityToEntity(prop, ped, GetPedBoneIndex(ped, 18905), 0.11, 0.045, 0.02, 10.0, 175.0, 0.0, true, true, false, true, 1, true)
            end
        end
        lib.requestAnimDict(dict, 5000)
        if isDrink then
            TaskPlayAnim(ped, dict, 'loop_bottle', 1.0, -1.0, 2000, 0, 1, true, true, true)
        else
            TaskPlayAnim(ped, dict, 'mp_player_int_eat_burger_fp', 8.0, -8, -1, 49, 0, false, false, false)
        end
        RemoveAnimDict(dict)
        Wait(3000)
        ClearPedSecondaryTask(ped)
        deleteProp(prop)
        isAnimated = false
    end)
end

RegisterNetEvent('mist_cook:onEat', function(model)
    consume(model or 'prop_cs_burger_01', false)
end)

RegisterNetEvent('mist_cook:onDrink', function(model)
    consume(model or 'ba_prop_club_water_bottle', true)
end)

local function clearCounter()
    for _, object in ipairs(counterProps) do deleteProp(object) end
    counterProps = {}
end

local function removeCustomerBlip()
    if customerBlip and DoesBlipExist(customerBlip) then RemoveBlip(customerBlip) end
    customerBlip = nil
end

local function releaseCustomer(delete)
    removeCustomerBlip()
    clearCounter()
    if customer and DoesEntityExist(customer) then
        SetEntityAsMissionEntity(customer, true, true)
        if delete then
            DeleteEntity(customer)
        else
            ClearPedTasks(customer)
            SetBlockingOfNonTemporaryEvents(customer, false)
            SetPedAsNoLongerNeeded(customer)
        end
    end
    customer, order, speech = nil, nil, nil
end

local function stopJob()
    if job then TriggerServerEvent('mist_cook:CancelOrder') end
    job = nil
    releaseCustomer(false)
end

local function findCustomer()
    local coords = GetEntityCoords(cache.ped)
    local found = {}
    for _, ped in ipairs(GetGamePool('CPed')) do
        if ped ~= lastCustomer and IsPedHuman(ped) and not IsPedAPlayer(ped) and not IsPedInAnyVehicle(ped, false)
            and not IsPedDeadOrDying(ped, true) and not IsEntityAMissionEntity(ped)
            and #(coords - GetEntityCoords(ped)) <= NPCSearchDistance then
            found[#found + 1] = ped
        end
    end
    if #found > 0 then return found[math.random(#found)] end
end

local function walkTo(token, offset, reach)
    local stillSince
    while job == token and DoesEntityExist(customer) and not IsPedFatallyInjured(customer) do
        local target = GetEntityCoords(cache.ped) + GetEntityForwardVector(cache.ped) * offset
        if #(GetEntityCoords(customer) - target) <= reach then return true end
        TaskGoStraightToCoord(customer, target.x, target.y, target.z, 1.0, -1, 180.0, 0.0)
        if GetEntitySpeed(customer) <= 0.3 then
            stillSince = stillSince or GetGameTimer()
            if GetGameTimer() - stillSince > 8000 then return false end
        else
            stillSince = nil
        end
        Wait(500)
    end
    return false
end

local function showSpeech(token)
    CreateThread(function()
        while job == token and speech and customer and DoesEntityExist(customer) do
            local coords = GetEntityCoords(customer)
            SetFloatingHelpTextStyle(2, 1, 2, -1, 3, 0)
            SetFloatingHelpTextWorldPosition(1, coords.x, coords.y, coords.z + 0.9)
            AddTextEntry('esxFloatingHelpNotification', speech)
            BeginTextCommandDisplayHelp('esxFloatingHelpNotification')
            EndTextCommandDisplayHelp(2, false, false, -1)
            Wait(50)
        end
    end)
end

local function serveCustomer(token)
    lastCustomer = customer
    SetEntityAsMissionEntity(customer, true, true)
    ClearPedTasksImmediately(customer)
    SetBlockingOfNonTemporaryEvents(customer, true)
    SetPedMaxHealth(customer, 187)
    customerBlip = AddBlipForEntity(customer)
    SetBlipAsFriendly(customerBlip, true)
    SetBlipColour(customerBlip, 2)
    SetBlipCategory(customerBlip, 3)
    SetBlipRoute(customerBlip, true)
    notify(CustomerFound, 'success')

    local counter = Truck.counter(truck)
    if not walkTo(token, counter + 3.0, 1.5) or not walkTo(token, counter, 2.0) then return false end

    TaskTurnPedToFaceEntity(customer, cache.ped, -1)
    Wait(600)
    if job ~= token then return true end
    local items = lib.callback.await('mist_cook:NewOrder', false)
    if not items or job ~= token then return false end
    TaskStandStill(customer, math.random(60000, 90000))
    clearCounter()
    order = { items = items, ready = 0 }
    local names, amounts, parts = {}, {}, {}
    for _, entry in ipairs(items) do
        if not amounts[entry.label] then names[#names + 1] = entry.label end
        amounts[entry.label] = (amounts[entry.label] or 0) + 1
    end
    for i, name in ipairs(names) do parts[i] = ('%sx %s'):format(amounts[name], name) end
    speech = ('Can I get %s please?'):format(table.concat(parts, ', '))
    showSpeech(token)

    while job == token and order and DoesEntityExist(customer) and not IsPedFatallyInjured(customer) do
        Wait(500)
    end
    return job ~= token or order == nil
end

local function startJob()
    local token = {}
    job = token
    CreateThread(function()
        notify(StartNpcJob)
        Wait(2000)
        if job ~= token then return end
        notify(WaitingForNpc)
        local zone = GetSellingZone(GetEntityCoords(cache.ped))
        if zone.name then notify(('%s: prices x%s'):format(zone.name, zone.price)) end
        while job == token do
            local wait = GetSellingZone(GetEntityCoords(cache.ped)).wait
            Wait(math.floor(math.random(MinNPCWaitTime, MAxNPCWaitTime) * wait))
            local ped
            while job == token and not ped do
                Wait(math.random(500, 2000))
                ped = findCustomer()
            end
            if job ~= token then return end
            customer = ped
            local ok = serveCustomer(token)
            if job ~= token then return end
            if not ok then
                notify(NpcStuckOrDeadMessage, 'error')
                releaseCustomer(true)
            end
            while job == token and customer do Wait(500) end
        end
    end)
end

local function farewell()
    local ped, served = customer, order
    order = nil
    speech = 'Thank you. Bye!'
    clearCounter()
    CreateThread(function()
        local coords = GetEntityCoords(ped) + vector3(0.0, 0.0, 0.2)
        local first = spawnProp(served.items[1].prop, coords)
        local second = served.items[2] and spawnProp(served.items[2].prop, coords)
        if first then AttachEntityToEntity(first, ped, GetPedBoneIndex(ped, 18905), 0.11, 0.045, 0.02, 10.0, 175.0, 0.0, true, true, false, true, 1, true) end
        if second then AttachEntityToEntity(second, ped, GetPedBoneIndex(ped, 57005), 0.12, 0.008, 0.03, 240.0, -60.0, 0.0, true, true, false, true, 1, true) end
        lib.requestAnimDict('mp_player_inteat@burger', 5000)
        TaskPlayAnim(ped, 'mp_player_inteat@burger', 'mp_player_int_eat_burger_fp', 8.0, -8, -1, 49, 0, false, false, false)
        RemoveAnimDict('mp_player_inteat@burger')
        Wait(3000)
        if customer == ped then releaseCustomer(false) end
        Wait(8000)
        deleteProp(first)
        deleteProp(second)
    end)
end

local function sellToCustomer()
    if not order then return end
    if order.ready < #order.items then return notify(('Order incomplete: %s/%s'):format(order.ready, #order.items), 'error') end
    if lib.callback.await('mist_cook:NPCPay', false) and order then farewell() end
end

local function cook(categoryId, itemId, forCustomer)
    if cooking or not isAtTruck() then return end
    local menu = Menu.get(Truck.model(truck))
    local category = menu.categories[categoryId]
    local entry = category and category.items[itemId]
    if not entry then return end
    cooking = true
    local token = {}
    cookToken = token
    CreateThread(function()
        local vehicle = truck
        local function alive()
            return cookToken == token and selling and DoesEntityExist(vehicle)
        end
        local started, reason = lib.callback.await('mist_cook:StartCook', false, categoryId, itemId)
        if not started or not alive() then
            cooking = false
            return reason and notify(('%s %s'):format(reason, GetRecipeText(entry.item, entry.recipe)), 'error')
        end

        local home = Truck.relative(vehicle)
        if category.position then Truck.glide(vehicle, home, category.position, alive) end
        local completed = false
        if alive() then
            local custom = entry.prepMode == 'custom'
            local progress = custom and entry.progress or category.progress or {}
            local anim = custom and entry.anim or category.anim
            local stock = (entry.prepMode == 'custom' or entry.prepMode == 'stock') and entry.props or category.props
            local duration = progress.duration or category.duration
            local animData = anim and {
                dict = anim.dict, clip = anim.clip, flag = anim.flag or 1
            } or { scenario = category.scenario }
            local data = {
                duration = duration,
                label = progress.label or ('Preparing %s...'):format(entry.label),
                useWhileDead = progress.useWhileDead == true,
                canCancel = progress.canCancel ~= false,
                disable = progress.disable or { move = false, car = false, combat = true, sprint = false },
                anim = animData,
                prop = stock and stock[1] or nil,
                propTwo = stock and stock[2] or nil
            }
            if progress.type == 'circle' then
                data.position = progress.position or 'bottom'
                completed = lib.progressCircle(data) == true
            else
                completed = lib.progressBar(data) == true
            end
            if alive() then ClearPedTasks(cache.ped) end
        end

        if not completed then
            lib.callback.await('mist_cook:CancelCook', false)
            if alive() then
                if category.position then Truck.glide(vehicle, Truck.relative(vehicle), home, alive) end
                if alive() then Truck.attach(vehicle) end
            end
            if cookToken == token then cooking = false end
            return
        end

        if alive() then
            local result, detail = lib.callback.await('mist_cook:FinishCook', false, forCustomer and order ~= nil)
            local spot
            if result == 'order' and order then
                order.ready = detail
                local slot = menu.slots[tostring(detail)] or Truck.counterSpot(home, detail)
                local npcSpot = entry.npcPlace or slot
                spot = { x = npcSpot.x, y = npcSpot.y, z = npcSpot.z + entry.height, h = npcSpot.h, rx = npcSpot.rx, ry = npcSpot.ry, rz = npcSpot.rz }
            elseif result == 'inventory' then
                spot = entry.place or Truck.counterSpot(home)
            elseif detail then
                notify(detail, 'error')
            end
            local object = spot and alive() and spawnProp(entry.prop, GetEntityCoords(vehicle))
            if object then
                Truck.attachProp(object, vehicle, spot)
                if result == 'order' then
                    counterProps[#counterProps + 1] = object
                else
                    SetTimeout(Config.Cook.PropTime, function() deleteProp(object) end)
                end
            end
        end

        if alive() then
            if category.position then
                Truck.glide(vehicle, Truck.relative(vehicle), home, alive)
            end
            if alive() then Truck.attach(vehicle) end
        end
        if cookToken == token then cooking = false end
    end)
end

local openProducts

local function openItems(categoryId, category, forCustomer)
    local options = {}
    for itemId, entry in ipairs(category.items) do
        options[#options + 1] = {
            title = entry.label,
            description = Config.Ingredients.Enabled and GetRecipeText(entry.item, entry.recipe) or nil,
            onSelect = function() cook(categoryId, itemId, forCustomer) end
        }
    end
    if #options == 0 then options[1] = { title = 'No items', disabled = true } end
    context('mist_items', category.title, options)
end

openProducts = function(forCustomer)
    if not isAtTruck() then return end
    local options = {}
    for categoryId, category in ipairs(Menu.get(Truck.model(truck)).categories) do
        options[#options + 1] = { title = category.title, onSelect = function() openItems(categoryId, category, forCustomer) end }
    end
    if forCustomer then
        options[#options + 1] = { title = 'Sell to npc', onSelect = sellToCustomer }
    end
    context('mist_products', 'Menu', options)
end

local function billPlayer(serverId)
    local input = lib.inputDialog('Bill', {
        { type = 'number', label = 'How much $ ?', required = true, min = 1, max = Config.MaxBillAmount, precision = 0 }
    })
    if not input then return end
    local answer = lib.alertDialog({ header = 'Are you sure?', content = ('$%s to ID %s'):format(input[1], serverId), centered = true, cancel = true })
    if answer == 'confirm' then
        TriggerServerEvent('mist_cook:OpenBillMenu', serverId, input[1])
    end
end

local function openBilling()
    local options = {}
    for _, player in ipairs(lib.getNearbyPlayers(GetEntityCoords(cache.ped), 3.0, false)) do
        local serverId = GetPlayerServerId(player.id)
        options[#options + 1] = { title = 'ID: ' .. serverId, onSelect = function() billPlayer(serverId) end }
    end
    if #options == 0 then options[1] = { title = 'Nobody nearby', disabled = true } end
    context('mist_billing', 'Give bill to', options)
end

local function openMainMenu()
    local options = {
        { title = 'Products', onSelect = function() openProducts(false) end },
        { title = 'Billing', onSelect = openBilling }
    }
    if order then
        options[#options + 1] = { title = 'Npc Menu', onSelect = function() if order then openProducts(true) end end }
    end
    if Config.Announce.Enabled then
        options[#options + 1] = { title = 'Announce FoodTruck', onSelect = function() TriggerServerEvent('mist_cook:Announce') end }
    end
    context('mist_main', 'Menu', options)
end

RegisterNetEvent('mist_cook:PayBill', function(amount)
    context('mist_pay', ('Pay $%s bill'):format(amount), {
        { title = 'Cash', onSelect = function() TriggerServerEvent('mist_cook:Pay', 'cash') end },
        { title = 'Bank', onSelect = function() TriggerServerEvent('mist_cook:Pay', 'bank') end }
    })
end)

local camOrigin

local function destroyCamera()
    if not cam then
        camOrigin = nil
        return
    end
    local current = cam
    cam = nil
    camOrigin = nil
    SetCamActive(current, false)
    RenderScriptCams(false, true, 500, true, true)
    DestroyCam(current, false)
end

local function updateCamera()
    if not cam or not camOrigin then return end
    local angle = math.rad(camAngle)
    local look = math.rad((camAngle - 140.0) % 360.0)
    SetCamCoord(cam, camOrigin.x + camZoom * math.cos(angle), camOrigin.y + camZoom * math.sin(angle), camOrigin.z + camHeight)
    PointCamAtCoord(cam, camOrigin.x + camZoom * math.cos(look), camOrigin.y + camZoom * math.sin(look), camOrigin.z + camHeight)
end

local function createCamera()
    local current = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    cam = current
    camOrigin = GetEntityCoords(cache.ped)
    notify(LoadCamMode)
    CreateThread(function()
        updateCamera()
        Wait(1000)
        if cam ~= current then return end
        SetCamActive(current, true)
        RenderScriptCams(true, true, 500, true, true)
        notify(CamLoaded, 'success')
        lib.showTextUI(CamControlsHelpMessage)
        while cam == current do
            local moved = false
            DisableControlAction(0, 14, true)
            DisableControlAction(0, 15, true)
            if IsControlPressed(0, CamLEFT) then camAngle, moved = camAngle - 1, true
            elseif IsControlPressed(0, CamRIGHT) then camAngle, moved = camAngle + 1, true end
            if IsDisabledControlJustPressed(0, 14) then camZoom, moved = math.max(1.0, camZoom - 0.5), true
            elseif IsDisabledControlJustPressed(0, 15) then camZoom, moved = math.min(MaxCamZoomDistance, camZoom + 0.5), true end
            if IsControlPressed(0, CamDOWN) then camHeight, moved = camHeight - 0.1, true
            elseif IsControlPressed(0, CamUP) then camHeight, moved = math.min(MaxCamHeight, camHeight + 0.1), true end
            camAngle = camAngle % 360.0
            updateCamera()
            Wait(0)
        end
    end)
end

local function toggleCamera()
    if cam then
        destroyCamera()
        lib.showTextUI(Config.OptionsHelpText)
    else
        createCamera()
    end
end

local function readCondition(vehicle)
    return {
        engine = GetVehicleEngineHealth(vehicle),
        body = GetVehicleBodyHealth(vehicle),
        tank = GetVehiclePetrolTankHealth(vehicle),
        oil = GetVehicleOilLevel(vehicle),
        dirt = GetVehicleDirtLevel(vehicle)
    }
end

local function applyCondition(vehicle, condition)
    SetVehicleEngineHealth(vehicle, condition.engine)
    SetVehicleBodyHealth(vehicle, condition.body)
    SetVehiclePetrolTankHealth(vehicle, condition.tank)
    SetVehicleOilLevel(vehicle, condition.oil)
    SetVehicleDirtLevel(vehicle, condition.dirt)
end

local function abortSelling()
    selling, cooking, cookToken = false, false, nil
    stopJob()
    destroyCamera()
    DetachEntity(cache.ped, true, false)
    deleteTruckProps()
    ClearPedTasks(cache.ped)
    lib.hideTextUI()
    lib.hideContext()
end

local function stopSelling()
    transition = true
    cooking, cookToken = false, nil
    ClearPedTasks(cache.ped)
    stopJob()
    destroyCamera()
    lib.hideTextUI()
    lib.hideContext()
    local vehicle = truck
    local exit = Truck.exit(vehicle)
    local doors = Truck.doors(vehicle)
    Wait(200)
    Truck.setDoors(vehicle, doors.serve, false)
    for _, door in ipairs(doors.entry) do
        Wait(1000)
        SetVehicleDoorOpen(vehicle, door, false, false)
    end
    Wait(1200)
    selling = false
    DetachEntity(cache.ped, true, false)
    ESX.Game.Teleport(cache.ped, exit)
    SetEntityHeading(cache.ped, GetEntityHeading(vehicle))
    deleteTruckProps()
    for _, door in ipairs(doors.entry) do
        Wait(1000)
        SetVehicleDoorShut(vehicle, door, false)
    end
    Truck.setDoors(vehicle, doors.serve, false)
    SetVehicleDoorsLocked(vehicle, 1)
    Wait(1000)
    local condition = readCondition(vehicle)
    SetVehicleFixed(vehicle)
    Wait(1000)
    applyCondition(vehicle, condition)
    transition = false
end

local function sellingLoop()
    CreateThread(function()
        lib.showTextUI(Config.OptionsHelpText)
        while selling do
            if not DoesEntityExist(truck) or IsEntityDead(cache.ped) then
                abortSelling()
                break
            end
            if cam then
                for _, control in ipairs({ 30, 31, 32, 33, 34, 35 }) do DisableControlAction(2, control, true) end
                DisableControlAction(0, 25, true)
                DisableControlAction(0, 24, true)
            end
            DisableControlAction(0, 22, true)
            DisableControlAction(2, 22, true)
            DisableControlAction(0, 75, true)
            DisableControlAction(27, 75, true)
            DisableControlAction(0, 23, true)
            if not transition then
                if IsControlJustPressed(0, Config.EnterExitKey) then
                    CreateThread(stopSelling)
                elseif IsControlJustPressed(0, Config.CamMenuKey) then
                    toggleCamera()
                elseif IsControlJustReleased(0, Config.NpcJobKey) then
                    if job then
                        stopJob()
                        notify(NpcJobCancel)
                    else
                        startJob()
                    end
                elseif IsControlJustReleased(0, Config.FoodTruckMenuKey) then
                    if cooking then notify('Cooking...') else openMainMenu() end
                elseif IsControlJustReleased(0, Keys['BACKSPACE']) then
                    lib.hideContext()
                end
            end
            Wait(0)
        end
    end)
end

local function startSelling(vehicle)
    if selling or transition or Truck.editing or not isOwnTruck(vehicle) then return end
    transition = true
    truck = vehicle
    local condition = readCondition(vehicle)
    local doors = Truck.doors(vehicle)
    SetVehicleFixed(vehicle)
    Wait(200)
    for _, door in ipairs(doors.entry) do
        SetVehicleDoorOpen(vehicle, door, false, false)
        Wait(1000)
    end
    if not DoesEntityExist(vehicle) then
        transition = false
        return
    end
    createTruckProps(vehicle)
    Truck.attach(vehicle)
    camAngle = (GetEntityHeading(cache.ped) + 90.0) % 360.0
    selling = true
    sellingLoop()
    for _, door in ipairs(doors.entry) do
        SetVehicleDoorShut(vehicle, door, false)
        Wait(1000)
    end
    Truck.setDoors(vehicle, doors.serve, true)
    applyCondition(vehicle, condition)
    transition = false
end

local function openExtras(vehicle)
    local options = {}
    for id = 0, 12 do
        if DoesExtraExist(vehicle, id) then
            local on = IsVehicleExtraTurnedOn(vehicle, id)
            options[#options + 1] = {
                title = ('Extra %s: %s'):format(id, on and 'On' or 'Off'),
                onSelect = function()
                    SetVehicleExtra(vehicle, id, on)
                    openExtras(vehicle)
                end
            }
        end
    end
    if #options == 0 then options[1] = { title = 'No extras', disabled = true } end
    context('mist_extras', 'Extra menu', options)
end

local function openSkins(vehicle)
    local options = {}
    local current = GetVehicleLivery(vehicle)
    for livery = 0, GetVehicleLiveryCount(vehicle) - 1 do
        options[#options + 1] = {
            title = ('Skin: %s%s'):format(livery + 1, livery == current and ' (current)' or ''),
            onSelect = function()
                SetVehicleLivery(vehicle, livery)
                openSkins(vehicle)
            end
        }
    end
    if #options == 0 then options[1] = { title = 'No skins', disabled = true } end
    context('mist_skins', 'Skin menu', options)
end

local function parkOrModify(vehicle)
    modifying = true
    context('mist_park', 'Park or modify?', {
        { title = 'Park', onSelect = function()
            if DoesEntityExist(vehicle) then ESX.Game.DeleteVehicle(vehicle) end
        end },
        { title = 'Modify', onSelect = function()
            context('mist_modify', 'Vehicle mod menu', {
                { title = 'Skin', onSelect = function() openSkins(vehicle) end },
                { title = 'Extras', onSelect = function() openExtras(vehicle) end }
            })
        end }
    })
end

local function spawnTruck(model)
    ESX.Game.SpawnVehicle(joaat(model), vector3(Spawnpos.x, Spawnpos.y, Spawnpos.z), SpawnHeading, function(vehicle)
        TaskWarpPedIntoVehicle(cache.ped, vehicle, -1)
        SetEntityAsMissionEntity(vehicle, true, true)
        SetVehicleNumberPlateText(vehicle, ownPlate)
    end)
end

local function buyTruck()
    local first = lib.alertDialog({ header = ('Buy FoodTruck for $%s?'):format(Config.FoodtruckBuyPrice), content = '', centered = true, cancel = true })
    if first ~= 'confirm' then return end
    local second = lib.alertDialog({ header = 'Are you sure?', content = '', centered = true, cancel = true })
    if second ~= 'confirm' then return end
    context('mist_payment', 'Which payment method?', {
        { title = 'Cash', onSelect = function() TriggerServerEvent('mist_cook:RegisterOwner', true) end },
        { title = 'Bank', onSelect = function() TriggerServerEvent('mist_cook:RegisterOwner', false) end }
    })
end

local function openShop()
    refreshPlate()
    local option
    if ownPlate then
        option = { title = 'Spawn foodtruck', onSelect = function()
            local models = {}
            for _, entry in ipairs(Config.Trucks) do
                local available = IsModelInCdimage(joaat(entry.model))
                models[#models + 1] = {
                    title = entry.Label,
                    description = not available and 'Model not available' or nil,
                    disabled = not available,
                    onSelect = function() spawnTruck(entry.model) end
                }
            end
            context('mist_models', 'Which foodtruck model?', models)
        end }
    else
        option = { title = 'Buy Foodtruck', onSelect = buyTruck }
    end
    context('mist_shop', 'FoodTruck menu', { option })
end

RegisterNetEvent('mist_cook:SetPlate', function(plate)
    ownPlate = plate
end)

RegisterNetEvent('esx:playerLoaded', function()
    refreshPlate()
end)

RegisterNetEvent('esx:onPlayerLogout', function()
    ownPlate = nil
    if selling then abortSelling() end
end)

local shopPoint = lib.points.new({ coords = BuyFoodtruckPos, distance = Config.DrawDistance })

function shopPoint:nearby()
    DrawMarker(Config.MarkerType, BuyFoodtruckPos.x, BuyFoodtruckPos.y, BuyFoodtruckPos.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        Config.ZoneSize.x, Config.ZoneSize.y, Config.ZoneSize.z, Config.MarkerColor.r, Config.MarkerColor.g, Config.MarkerColor.b, 100, true, true, 2, false, nil, nil, false)
end

function shopPoint:onExit()
    lib.hideContext()
end

local shopZone = exports.ox_target:addSphereZone({
    coords = BuyFoodtruckPos,
    radius = 1.5,
    options = {
        { name = 'mist_shop', icon = 'fa-solid fa-truck', label = BuyFoodtruckMarkerText, distance = 2.5, onSelect = openShop }
    }
})

local parkPoint = lib.points.new({ coords = ParkCoords, distance = 20.0 })
local parkText = false

local function hideParkText()
    if parkText then
        parkText = false
        lib.hideTextUI()
    end
end

function parkPoint:nearby()
    local vehicle = cache.vehicle
    if not vehicle or not isTruckModel(vehicle) then return hideParkText() end
    DrawMarker(39, ParkCoords.x, ParkCoords.y, ParkCoords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 255, 0, 0, 96, true, true, 0, false, nil, nil, false)
    if self.currentDistance >= 2.0 then
        if modifying then
            modifying = false
            lib.hideContext()
        end
        return hideParkText()
    end
    if not parkText then
        parkText = true
        lib.showTextUI(ParkText)
    end
    if IsControlJustReleased(0, Config.UseKey) then parkOrModify(vehicle) end
end

function parkPoint:onExit()
    hideParkText()
end

exports.ox_target:addModel(Truck.models, {
    {
        name = 'mist_sell',
        icon = 'fa-solid fa-burger',
        label = 'Start selling',
        distance = 3.0,
        canInteract = function(entity)
            return not selling and not transition and not cache.vehicle and not Truck.editing and isOwnTruck(entity) and Truck.atSellPoint(entity)
        end,
        onSelect = function(data) startSelling(data.entity) end
    },
    {
        name = 'mist_park',
        icon = 'fa-solid fa-square-parking',
        label = 'Park or modify',
        distance = 3.0,
        canInteract = function(entity)
            return not selling and not transition and isOwnTruck(entity) and #(GetEntityCoords(entity) - ParkCoords) < 20.0
        end,
        onSelect = function(data) parkOrModify(data.entity) end
    }
})

CreateThread(function()
    if AllowBlip then
        shopBlip = AddBlipForCoord(BlipCoords.x, BlipCoords.y, BlipCoords.z)
        SetBlipSprite(shopBlip, BlipSprite)
        SetBlipDisplay(shopBlip, 4)
        SetBlipScale(shopBlip, BlipScale)
        SetBlipColour(shopBlip, BlipColour)
        SetBlipAsShortRange(shopBlip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(BlipName)
        EndTextCommandSetBlipName(shopBlip)
    end
    if ESX.IsPlayerLoaded() then refreshPlate() end
end)

local function namedBlip(coords, sprite, colour, label)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, sprite)
    SetBlipColour(blip, colour)
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(blip)
    extraBlips[blip] = true
    return blip
end

RegisterNetEvent('mist_cook:ShowAnnounce', function(coords)
    local settings = Config.Announce
    local blip = namedBlip(coords, settings.Sprite, settings.Colour, settings.Label)
    notify(settings.Message)
    SetTimeout(settings.Duration * 1000, function()
        if extraBlips[blip] then
            extraBlips[blip] = nil
            RemoveBlip(blip)
        end
    end)
end)

if Config.Zones.Enabled and Config.Zones.ShowBlips then
    for _, zone in ipairs(Config.Zones.List) do
        local area = AddBlipForRadius(zone.coords.x, zone.coords.y, zone.coords.z, zone.radius)
        SetBlipColour(area, 46)
        SetBlipAlpha(area, 70)
        extraBlips[area] = true
        local blip = namedBlip(zone.coords, 605, 46, ('FoodTruck zone: %s (x%s)'):format(zone.name, zone.price))
        SetBlipScale(blip, 0.7)
        SetBlipAsShortRange(blip, true)
    end
end

local function buyIngredient(entry)
    local input = lib.inputDialog(entry.label, {
        { type = 'number', label = 'Quantity', required = true, default = 1, min = 1, max = Config.Ingredients.MaxPerPurchase, precision = 0 },
        { type = 'select', label = 'Payment method', required = true, default = 'cash', options = { { value = 'cash', label = 'Cash' }, { value = 'bank', label = 'Bank' } } }
    })
    if not input then return end
    TriggerServerEvent('mist_cook:BuyIngredient', entry.item, input[1], input[2] == 'cash')
end

local function openSupplier()
    local options = {}
    for _, entry in ipairs(Config.Ingredients.Items) do
        options[#options + 1] = { title = entry.label, description = ('$%s'):format(entry.price), onSelect = function() buyIngredient(entry) end }
    end
    context('mist_supplier', Config.Ingredients.Shop.label, options)
end

if Config.Ingredients.Enabled then
    local shop = Config.Ingredients.Shop
    supplierZone = exports.ox_target:addSphereZone({
        coords = shop.coords,
        radius = 1.2,
        options = { { name = 'mist_supplier', icon = 'fa-solid fa-basket-shopping', label = shop.label, distance = 2.5, onSelect = openSupplier } }
    })
    local supplierPoint = lib.points.new({ coords = shop.coords, distance = Config.DrawDistance })
    function supplierPoint:nearby()
        DrawMarker(Config.MarkerType, shop.coords.x, shop.coords.y, shop.coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
            Config.ZoneSize.x, Config.ZoneSize.y, Config.ZoneSize.z, 255, 165, 0, 100, true, true, 2, false, nil, nil, false)
    end
end

function Truck.isSelling()
    return selling or transition
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if selling then abortSelling() else stopJob() destroyCamera() end
    for object in pairs(props) do deleteProp(object) end
    deleteTruckProps()
    hideParkText()
    if shopBlip then RemoveBlip(shopBlip) end
    exports.ox_target:removeZone(shopZone)
    if supplierZone then exports.ox_target:removeZone(supplierZone) end
    for blip in pairs(extraBlips) do RemoveBlip(blip) end
    exports.ox_target:removeModel(Truck.models, { 'mist_sell', 'mist_park' })
end)
