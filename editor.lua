local session
local clearVehiclePreviews
local savePositions
local run
local show

local function notify(description, kind)
    lib.notify({ title = 'FoodTruck editor', description = description, type = kind or 'inform' })
end

local function alive()
    return session and DoesEntityExist(session.vehicle) and not IsEntityDead(cache.ped)
end

local function closePreviewDoors()
    if not session or not session.previewDoors then return end
    if DoesEntityExist(session.vehicle) then
        for door = 0, 5 do SetVehicleDoorShut(session.vehicle, door, false) end
    end
    session.previewDoors = false
end

local function finish()
    closePreviewDoors()
    clearVehiclePreviews()
    if session and session.camera then
        RenderScriptCams(false, true, 250, true, true)
        DestroyCam(session.camera, false)
        session.camera = nil
    end
    session = nil
    Truck.editing = false
    lib.hideTextUI()
end

local function relative()
    local offset = GetOffsetFromEntityGivenWorldCoords(session.vehicle, GetEntityCoords(cache.ped))
    return { x = offset.x, y = offset.y, z = offset.z }
end

local openMenu

local function nudge(start, apply)
    local spot = { x = start.x, y = start.y, z = start.z, h = start.h or 0.0, rx = start.rx or 0.0, ry = start.ry or 0.0, rz = start.rz or start.h or 0.0 }
    local cameraMode, confirmed = false, false
    local cameraOffset = { x = 2.5, y = -2.5, z = 1.4 }
    local cameraHeading = 0.0

    local function targetCoords()
        return GetOffsetFromEntityInWorldCoords(session.vehicle, spot.x, spot.y, spot.z)
    end

    local function updateEditorCamera()
        if not session.camera then return end
        local target = targetCoords()
        local angle = math.rad(cameraHeading)
        local x = cameraOffset.x * math.cos(angle) - cameraOffset.y * math.sin(angle)
        local y = cameraOffset.x * math.sin(angle) + cameraOffset.y * math.cos(angle)
        SetCamCoord(session.camera, target.x + x, target.y + y, target.z + cameraOffset.z)
        PointCamAtCoord(session.camera, target.x, target.y, target.z)
    end

    local function setCameraMode(enabled)
        cameraMode = enabled
        if enabled then
            session.camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
            updateEditorCamera()
            SetCamActive(session.camera, true)
            RenderScriptCams(true, true, 250, true, true)
        elseif session.camera then
            RenderScriptCams(false, true, 250, true, true)
            DestroyCam(session.camera, false)
            session.camera = nil
        end
        lib.showTextUI(('[%s] Arrows: move  |  PageUp/PageDown: height  |  Q/E: Z rotate  |  R/F: X rotate  |  Z/C: Y rotate  |  [TAB] %s mode  |  [SPACE] doors  |  [SHIFT] fine  |  [ENTER] confirm  |  [BACKSPACE] cancel'):format(
            cameraMode and 'CAMERA' or 'TARGET', cameraMode and 'Target' or 'Camera'
        ))
    end

    apply(spot)
    lib.showTextUI('[TARGET] Arrows: move  |  PageUp/PageDown: height  |  Q/E: Z rotate  |  R/F: X rotate  |  Z/C: Y rotate  |  [TAB] Camera mode  |  [SPACE] doors  |  [SHIFT] fine  |  [ENTER] confirm  |  [BACKSPACE] cancel')

    while alive() do
        Wait(0)
        for _, control in ipairs({ 21, 22, 23, 30, 31, 38, 44, 75 }) do DisableControlAction(0, control, true) end

        if IsDisabledControlJustPressed(0, 22) then
            session.previewDoors = not session.previewDoors
            for door = 0, 5 do
                if session.previewDoors then
                    SetVehicleDoorOpen(session.vehicle, door, false, false)
                else
                    SetVehicleDoorShut(session.vehicle, door, false)
                end
            end
        end

        if IsControlJustPressed(0, 37) then setCameraMode(not cameraMode) end

        local step = IsDisabledControlPressed(0, 21) and 0.002 or 0.01
        local x, y, z, h = 0.0, 0.0, 0.0, 0.0
        if IsControlPressed(0, 174) then x = -step elseif IsControlPressed(0, 175) then x = step end
        if IsControlPressed(0, 172) then y = step elseif IsControlPressed(0, 173) then y = -step end
        if IsControlPressed(0, 10) then z = step elseif IsControlPressed(0, 11) then z = -step end
        if IsDisabledControlPressed(0, 44) then h = step * 100 elseif IsDisabledControlPressed(0, 38) then h = -step * 100 end
        local rx, ry = 0.0, 0.0
        if IsControlPressed(0, 45) then rx = 1.0 elseif IsDisabledControlPressed(0, 23) then rx = -1.0 end
        if IsControlPressed(0, 20) then ry = 1.0 elseif IsControlPressed(0, 26) then ry = -1.0 end

        if cameraMode then
            cameraOffset.x = math.max(-12.0, math.min(12.0, cameraOffset.x + x))
            cameraOffset.y = math.max(-12.0, math.min(12.0, cameraOffset.y + y))
            cameraOffset.z = math.max(-8.0, math.min(8.0, cameraOffset.z + z))
            cameraHeading = (cameraHeading + h + 180.0) % 360.0 - 180.0
            updateEditorCamera()
        elseif x ~= 0.0 or y ~= 0.0 or z ~= 0.0 or h ~= 0.0 or rx ~= 0.0 or ry ~= 0.0 then
            spot.x = math.max(-8.0, math.min(8.0, spot.x + x))
            spot.y = math.max(-8.0, math.min(8.0, spot.y + y))
            spot.z = math.max(-8.0, math.min(8.0, spot.z + z))
            spot.h = (spot.h + h + 180.0) % 360.0 - 180.0
            spot.rx = (spot.rx + rx + 360.0) % 360.0
            spot.ry = (spot.ry + ry + 360.0) % 360.0
            spot.rz = spot.h
            apply(spot)
        end

        if IsControlJustPressed(0, 191) then confirmed = true break end
        if IsControlJustPressed(0, 194) then break end
    end

    if session and session.camera then
        RenderScriptCams(false, true, 250, true, true)
        DestroyCam(session.camera, false)
        session.camera = nil
    end
    closePreviewDoors()
    lib.hideTextUI()
    if confirmed then return spot end
end

local function placePed(current)
    local vehicle = session.vehicle
    local back = GetEntityCoords(cache.ped)
    local start = current or session.data.seat
    if not start then
        Truck.attach(vehicle)
        Wait(200)
        start = Truck.relative(vehicle)
    end
    local spot = nudge(start, function(value) Truck.attachAt(vehicle, value) end)
    DetachEntity(cache.ped, true, false)
    SetEntityCoords(cache.ped, back.x, back.y, back.z - 1.0, false, false, false, false)
    return spot
end

local function placeProp(model, current)
    local vehicle = session.vehicle
    local hash = joaat(model)
    if not IsModelInCdimage(hash) then return notify('Prop model not found.', 'error') end
    lib.requestModel(hash, 5000)
    local coords = GetEntityCoords(cache.ped) + GetEntityForwardVector(cache.ped) * 0.8
    local object = CreateObject(hash, coords.x, coords.y, coords.z, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    local start = current
    if not start then
        local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, coords)
        start = { x = offset.x, y = offset.y, z = offset.z, h = 0.0 }
    end
    session.preview = object
    FreezeEntityPosition(cache.ped, true)
    local spot = nudge(start, function(value) Truck.attachProp(object, vehicle, value) end)
    FreezeEntityPosition(cache.ped, false)
    DeleteEntity(object)
    return spot
end

local function editSeat()
    session.data.seat = placePed(session.data.seat) or session.data.seat
end

local function editPoint(key, label)
    lib.showTextUI(('Walk to the %s  \n[Enter] Confirm  \n[Backspace] Cancel'):format(label))
    while alive() do
        Wait(0)
        local coords = GetEntityCoords(cache.ped)
        DrawMarker(28, coords.x, coords.y, coords.z - 0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.15, 0.15, 0.15, 0, 200, 0, 150, false, false, 2, false, nil, nil, false)
        if IsControlJustPressed(0, 191) then
            local point = relative()
            if math.abs(point.x) <= 8.0 and math.abs(point.y) <= 8.0 and math.abs(point.z) <= 8.0 then
                session.data[key] = point
                break
            end
            notify('Too far from the truck.', 'error')
        end
        if IsControlJustPressed(0, 194) then break end
    end
    lib.hideTextUI()
end

clearVehiclePreviews = function()
    for _, object in ipairs(session and session.propPreviews or {}) do
        if DoesEntityExist(object) then DeleteEntity(object) end
    end
    if session then session.propPreviews = {} end
end

local function refreshVehiclePreviews()
    clearVehiclePreviews()
    for _, entry in ipairs(session.data.props or {}) do
        local hash = joaat(entry.model)
        if IsModelInCdimage(hash) then
            lib.requestModel(hash, 5000)
            if HasModelLoaded(hash) then
                local coords = GetEntityCoords(session.vehicle)
                local object = CreateObject(hash, coords.x, coords.y, coords.z, false, false, false)
                SetModelAsNoLongerNeeded(hash)
                if object and object ~= 0 then
                    Truck.attachProp(object, session.vehicle, entry)
                    session.propPreviews[#session.propPreviews + 1] = object
                end
            end
        end
    end
end

local function openVehicleProps()
    session.data.props = session.data.props or {}
    refreshVehiclePreviews()
    local options = {
        { title = 'Add prop', onSelect = run(function()
            if #session.data.props >= (Config.Editor.MaxVehicleProps or 10) then return notify(('Maximum %s props per model.'):format(Config.Editor.MaxVehicleProps or 10), 'error') end
            local input = lib.inputDialog('New vehicle prop', {
                { type = 'input', label = 'Prop model', required = true }
            })
            if not input then return end
            local spot = placeProp(input[1])
            if spot then
                spot.model = input[1]
                session.data.props[#session.data.props + 1] = spot
                savePositions()
            end
        end, openVehicleProps) }
    }
    for index, entry in ipairs(session.data.props) do
        options[#options + 1] = {
            title = ('%s (%s)'):format(entry.model, index),
            description = 'Edit position / rotation',
            arrow = true,
            onSelect = run(function()
                local actions = lib.inputDialog(entry.model, {
                    { type = 'select', label = 'Action', required = true, options = {
                        { value = 'edit', label = 'Edit position' },
                        { value = 'delete', label = 'Delete prop' }
                    } }
                })
                if not actions then return end
                if actions[1] == 'delete' then
                    table.remove(session.data.props, index)
                    savePositions()
                else
                    local spot = placeProp(entry.model, entry)
                    if spot then
                        spot.model = entry.model
                        session.data.props[index] = spot
                        savePositions()
                    end
                end
            end, openVehicleProps)
        }
    end
    options[#options + 1] = { title = 'Back', onSelect = function() clearVehiclePreviews() openMenu() end }
    show('mist_vehicle_props', 'Vehicle props: ' .. session.model, 'mist_editor', options)
end

savePositions = function()
    TriggerServerEvent('mist_cook:SavePosition', session.model, session.data)
    notify('Vehicle props and positions saved.', 'success')
    refreshVehiclePreviews()
end

local function editDoors()
    local current = session.data.doors or Truck.doors(session.vehicle)
    local options = {}
    for id, label in ipairs({ 'Front left', 'Front right', 'Rear left', 'Rear right', 'Hood', 'Trunk' }) do
        options[id] = { value = tostring(id - 1), label = ('%s (%s)'):format(label, id - 1) }
    end
    local function text(list)
        local values = {}
        for i, door in ipairs(list) do values[i] = tostring(door) end
        return values
    end
    local input = lib.inputDialog('Doors', {
        { type = 'multi-select', label = 'Entry doors', options = options, default = text(current.entry) },
        { type = 'multi-select', label = 'Counter doors', options = options, default = text(current.serve) }
    })
    if not input or not alive() then return end
    local function numbers(list)
        local values = {}
        for i, door in ipairs(list or {}) do values[i] = tonumber(door) end
        return values
    end
    local vehicle = session.vehicle
    local doors = { entry = numbers(input[1]), serve = numbers(input[2]) }
    session.data.doors = doors
    Truck.setDoors(vehicle, doors.entry, true)
    Truck.setDoors(vehicle, doors.serve, true)
    Wait(2000)
    Truck.setDoors(vehicle, doors.entry, false)
    Truck.setDoors(vehicle, doors.serve, false)
end

local function copy(value)
    if type(value) ~= 'table' then return value end
    local result = {}
    for key, entry in pairs(value) do result[key] = copy(entry) end
    return result
end

local function reload()
    session.menu = copy(Menu.get(session.model))
end

local function saveMenu()
    local ok, err = lib.callback.await('mist_cook:SaveMenu', false, session.model, session.menu)
    if not session then return end
    if ok then
        notify('Saved.', 'success')
    else
        notify(err or 'Could not save.', 'error')
        reload()
    end
end

run = function(action, after)
    return function()
        CreateThread(function()
            if alive() then action() end
            if alive() then (after or openMenu)() else finish() end
        end)
    end
end

local function state(key)
    return session.data[key] and 'Set' or 'Default'
end

show = function(id, title, parent, options)
    lib.registerContext({ id = id, title = title, menu = parent, onExit = finish, options = options })
    lib.showContext(id)
end

local openCategories, openCategory, openItem, openSlots

local function progressForm(current, fallbackDuration)
    current = current or {}
    local disable = current.disable or {}
    local input = lib.inputDialog('Progress settings', {
        { type = 'select', label = 'Display type', required = true, default = current.type or 'bar', options = {
            { value = 'bar', label = 'Progress bar' }, { value = 'circle', label = 'Progress circle' }
        } },
        { type = 'input', label = 'Progress text', required = true, default = current.label or 'Preparing...' },
        { type = 'number', label = 'Duration (seconds)', required = true, default = (current.duration or fallbackDuration or 5000) / 1000, min = 1, max = 60 },
        { type = 'select', label = 'Circle position', default = current.position or 'bottom', options = {
            { value = 'top', label = 'Top' }, { value = 'middle', label = 'Middle' }, { value = 'bottom', label = 'Bottom' }
        } },
        { type = 'checkbox', label = 'Can cancel', checked = current.canCancel ~= false },
        { type = 'checkbox', label = 'Allow while dead', checked = current.useWhileDead == true },
        { type = 'checkbox', label = 'Disable movement', checked = disable.move == true },
        { type = 'checkbox', label = 'Disable vehicle movement', checked = disable.car == true },
        { type = 'checkbox', label = 'Disable combat', checked = disable.combat ~= false },
        { type = 'checkbox', label = 'Disable sprint', checked = disable.sprint == true }
    })
    if not input then return end
    return {
        type = input[1], label = input[2], duration = math.floor(input[3] * 1000),
        position = input[4], canCancel = input[5], useWhileDead = input[6],
        disable = { move = input[7], car = input[8], combat = input[9], sprint = input[10] }
    }
end

local function animationForm(current)
    current = current or {}
    local enabled = lib.alertDialog({
        header = 'Use a custom animation?',
        content = 'Choose whether this preparation should play a custom animation.',
        centered = true, cancel = true
    })
    if enabled ~= 'confirm' then return false end
    local fields = lib.inputDialog('Progress animation', {
        { type = 'input', label = 'Animation dictionary', required = true, default = current.dict },
        { type = 'input', label = 'Animation clip', required = true, default = current.clip },
        { type = 'number', label = 'Flag', default = current.flag or 1, min = 0, max = 63, precision = 0 }
    })
    if not fields then return end
    if not DoesAnimDictExist(fields[1]) then return notify('Animation dictionary not found.', 'error') end
    return { dict = fields[1], clip = fields[2], flag = fields[3] or 1 }
end

local function propForm(current, slot)
    current = current or {}
    local pos, rot = current.pos or {}, current.rot or {}
    local input = lib.inputDialog(('Stock prop %s'):format(slot), {
        { type = 'input', label = 'Prop model (blank removes slot)', default = current.model or '' },
        { type = 'number', label = 'Ped bone ID', default = current.bone or 18905, min = 0, max = 65535, precision = 0 },
        { type = 'number', label = 'Position X', default = pos.x or 0.0, min = -2, max = 2, precision = 3 },
        { type = 'number', label = 'Position Y', default = pos.y or 0.0, min = -2, max = 2, precision = 3 },
        { type = 'number', label = 'Position Z', default = pos.z or 0.0, min = -2, max = 2, precision = 3 },
        { type = 'number', label = 'Rotation X', default = rot.x or 0.0, min = -360, max = 360, precision = 1 },
        { type = 'number', label = 'Rotation Y', default = rot.y or 0.0, min = -360, max = 360, precision = 1 },
        { type = 'number', label = 'Rotation Z', default = rot.z or 0.0, min = -360, max = 360, precision = 1 }
    })
    if not input then return end
    if input[1] == '' then return false end
    return {
        model = input[1], bone = input[2] or 18905,
        pos = { x = input[3] or 0.0, y = input[4] or 0.0, z = input[5] or 0.0 },
        rot = { x = input[6] or 0.0, y = input[7] or 0.0, z = input[8] or 0.0 }
    }
end

local function propsForm(current)
    local result = copy(current or {})
    for slot = 1, (Config.Editor.MaxStockProps or 2) do
        local value = propForm(result[slot], slot)
        if value == nil then return end
        result[slot] = value or nil
    end
    return result
end

local function itemPreparationForm(item, category)
    local input = lib.inputDialog('Item preparation mode', {
        { type = 'select', label = 'Preparation', required = true, default = item.prepMode or 'inherit', options = {
            { value = 'inherit', label = 'Use category settings' },
            { value = 'custom', label = 'Custom progress, animation and props' },
            { value = 'stock', label = 'Use category progress / animation, edit stock props' }
        } }
    })
    if not input then return end
    item.prepMode = input[1]
    if item.prepMode == 'inherit' then
        item.progress, item.anim, item.props = nil, nil, nil
    elseif item.prepMode == 'custom' then
        local progress = progressForm(item.progress, category.duration)
        if not progress then return end
        local anim = animationForm(item.anim)
        if anim == nil then return end
        local props = propsForm(item.props)
        if not props then return end
        item.progress, item.anim, item.props = progress, anim or nil, props
    else
        local props = propsForm(item.props or category.props)
        if not props then return end
        item.progress, item.anim, item.props = nil, nil, props
    end
    return true
end

local function itemForm(item)
    local input = lib.inputDialog('Item', {
        { type = 'input', label = 'Item (inventory name)', required = true, default = item.item },
        { type = 'input', label = 'Label', required = true, default = item.label },
        { type = 'input', label = 'Prop model', required = true, default = item.prop },
        { type = 'number', label = 'Price', required = true, default = item.price or 1, min = 0, max = 10000, precision = 0 },
        { type = 'number', label = 'Height adjustment on counter slots', default = item.height or 0.0, min = -1, max = 1, precision = 2, step = 0.01 },
        { type = 'select', label = 'Effect', required = true, default = item.effect and item.effect.type or 'none', options = {
            { value = 'none', label = 'None' }, { value = 'hunger', label = 'Hunger' }, { value = 'thirst', label = 'Thirst' }
        } },
        { type = 'number', label = 'Effect amount', default = item.effect and item.effect.amount or 200000, min = 0, max = 1000000, precision = 0 }
    })
    if not input then return end
    item.item, item.label, item.prop, item.price, item.height = input[1], input[2], input[3], input[4], input[5] or 0.0
    item.effect = { type = input[6], amount = input[7] or 0 }
    item.recipe = item.recipe or {}
    return item
end

local function recipeForm(item)
    local rows = {}
    for i, entry in ipairs(Config.Ingredients.Items) do
        rows[i] = { type = 'number', label = entry.label, default = item.recipe[entry.item] or 0, min = 0, max = 50, precision = 0 }
    end
    local input = lib.inputDialog('Recipe', rows)
    if not input then return end
    item.recipe = {}
    for i, entry in ipairs(Config.Ingredients.Items) do
        if (input[i] or 0) > 0 then item.recipe[entry.item] = input[i] end
    end
    return true
end

local function categoryForm(category)
    local input = lib.inputDialog('Category', {
        { type = 'input', label = 'Title', required = true, default = category.title },
        { type = 'number', label = 'Duration (seconds)', required = true, default = (category.duration or 5000) / 1000, min = 1, max = 60 },
        { type = 'checkbox', label = 'Use custom animation', checked = category.anim ~= nil },
        { type = 'select', label = 'Default animation (when unchecked)', required = true, default = category.scenario or 'PROP_HUMAN_BBQ', options = {
            { value = 'PROP_HUMAN_BBQ', label = 'Cooking' }, { value = 'PROP_HUMAN_BUM_BIN', label = 'Drinks' }
        } }
    })
    if not input then return end
    local anim
    if input[3] then
        local current = category.anim or {}
        local fields = lib.inputDialog('Animation', {
            { type = 'input', label = 'Dictionary', required = true, default = current.dict },
            { type = 'input', label = 'Name', required = true, default = current.clip },
            { type = 'number', label = 'Flag (1 = loop, 49 = upper body)', default = current.flag or 1, min = 0, max = 63, precision = 0 }
        })
        if not fields then return end
        if not DoesAnimDictExist(fields[1]) then return notify('Animation dictionary not found.', 'error') end
        anim = { dict = fields[1], clip = fields[2], flag = fields[3] or 1 }
    end
    local progress = progressForm(category.progress, math.floor(input[2] * 1000))
    if not progress then return end
    category.title, category.duration, category.scenario, category.anim = input[1], progress.duration, input[4], anim
    category.progress = progress
    category.props = category.props or {}
    category.items = category.items or {}
    return category
end

openItem = function(categoryId, itemId)
    local item = session.menu.categories[categoryId] and session.menu.categories[categoryId].items[itemId]
    if not item then return openCategory(categoryId) end
    local function again() openItem(categoryId, itemId) end
    show('mist_edit_item', item.label, 'mist_edit_category', {
        { title = 'Item, label, prop, price, effect', onSelect = run(function() if itemForm(item) then saveMenu() end end, again) },
        { title = 'Recipe', onSelect = run(function() if recipeForm(item) then saveMenu() end end, again) },
        { title = 'Preparation / stock props', description = item.prepMode or 'inherit', onSelect = run(function()
            if itemPreparationForm(item, session.menu.categories[categoryId]) then saveMenu() end
        end, again) },
        { title = 'Preview: normal menu position', description = item.place and 'Set' or 'Default', onSelect = run(function()
            local spot = placeProp(item.prop, item.place)
            if spot then item.place = spot saveMenu() end
        end, again) },
        { title = 'Preview: NPC serving position', description = item.npcPlace and 'Set' or 'Choose NPC slot', onSelect = run(function()
            local slotInput = lib.inputDialog('NPC serving position', {
                { type = 'select', label = 'Position slot', required = true, default = '1', options = {
                    { value = '1', label = 'Counter position 1' }, { value = '2', label = 'Counter position 2' },
                    { value = '3', label = 'Counter position 3' }, { value = '4', label = 'Counter position 4' }
                } }
            })
            if not slotInput then return end
            local base = session.menu.slots[slotInput[1]] or Truck.counterSpot(session.data.seat or Truck.defaultSeat(session.vehicle), tonumber(slotInput[1]))
            local spot = placeProp(item.prop, item.npcPlace or base)
            if spot then item.npcPlace = spot item.npcSlot = tonumber(slotInput[1]) saveMenu() end
        end, again) },
        { title = 'Delete item', onSelect = run(function()
            table.remove(session.menu.categories[categoryId].items, itemId)
            saveMenu()
        end, function() openCategory(categoryId) end) }
    })
end

openCategory = function(categoryId)
    local category = session.menu.categories[categoryId]
    if not category then return openCategories() end
    local function again() openCategory(categoryId) end
    local options = {
        { title = 'Title, duration, animation', onSelect = run(function() if categoryForm(category) then saveMenu() end end, again) },
        { title = 'Ped position', description = category.position and 'Set' or 'Does not move', onSelect = run(function()
            local spot = placePed(category.position)
            if spot then
                category.position = spot
                saveMenu()
            end
        end, again) },
        { title = 'Stock props (up to 2)', description = ('%s configured'):format(#(category.props or {})), onSelect = run(function()
            local values = propsForm(category.props)
            if values then category.props = values saveMenu() end
        end, again) },
        { title = 'Add item', onSelect = run(function()
            local item = itemForm({})
            if item then
                category.items[#category.items + 1] = item
                saveMenu()
            end
        end, again) },
        { title = 'Delete category', onSelect = run(function()
            table.remove(session.menu.categories, categoryId)
            saveMenu()
        end, function() openCategories() end) }
    }
    for itemId, item in ipairs(category.items) do
        options[#options + 1] = { title = item.label, description = item.item, arrow = true, onSelect = function() openItem(categoryId, itemId) end }
    end
    show('mist_edit_category', category.title, 'mist_edit_categories', options)
end

openCategories = function()
    local options = {
        { title = 'Create category', onSelect = run(function()
            local category = categoryForm({})
            if category then
                session.menu.categories[#session.menu.categories + 1] = category
                saveMenu()
            end
        end, function() openCategories() end) },
        { title = 'Copy from another model', onSelect = run(function()
            local options = {}
            for _, entry in ipairs(Config.Trucks) do
                if entry.model ~= session.model then options[#options + 1] = { value = entry.model, label = entry.Label } end
            end
            local input = lib.inputDialog('Copy (replaces the categories)', { { type = 'select', label = 'Model', required = true, options = options } })
            if not input then return end
            session.menu.categories = copy(Menu.get(input[1]).categories)
            saveMenu()
        end, function() openCategories() end) },
        { title = 'Reset to default', onSelect = run(function()
            lib.callback.await('mist_cook:SaveMenu', false, session.model, false)
            Wait(200)
            if session then reload() end
        end, function() openCategories() end) }
    }
    for categoryId, category in ipairs(session.menu.categories) do
        options[#options + 1] = { title = category.title, description = ('%s items'):format(#category.items), arrow = true, onSelect = function() openCategory(categoryId) end }
    end
    show('mist_edit_categories', 'Categories', 'mist_editor', options)
end

openSlots = function()
    local options = {}
    for i = 1, 4 do
        local key = tostring(i)
        options[i] = { title = 'Counter position ' .. i, description = session.menu.slots[key] and 'Set' or 'Default', onSelect = run(function()
            local first = session.menu.categories[1] and session.menu.categories[1].items[1]
            local spot = placeProp(first and first.prop or 'prop_cs_burger_01', session.menu.slots[key])
            if spot then
                session.menu.slots[key] = spot
                saveMenu()
            end
        end, function() openSlots() end) }
    end
    show('mist_edit_slots', 'NPC order positions', 'mist_editor', options)
end

openMenu = function()
    show('mist_editor', 'Editor: ' .. session.model, nil, {
        { title = 'Seller position', description = state('seat'), onSelect = run(editSeat) },
        { title = '"Start selling" point', description = state('sell'), onSelect = run(function() editPoint('sell', 'selling point') end) },
        { title = 'Exit point', description = state('exit'), onSelect = run(function() editPoint('exit', 'exit point') end) },
        { title = 'Doors', description = state('doors'), onSelect = run(editDoors) },
        { title = 'Vehicle props', description = ('%s configured'):format(#(session.data.props or {})), arrow = true, disabled = Config.Editor.VehiclePropsEnabled == false, onSelect = function() openVehicleProps() end },
        { title = 'Save positions and doors', onSelect = function()
            TriggerServerEvent('mist_cook:SavePosition', session.model, session.data)
            finish()
        end },
        { title = 'Reset positions and doors', onSelect = function()
            TriggerServerEvent('mist_cook:SavePosition', session.model, false)
            finish()
        end },
        { title = 'Categories', description = 'Saved on each change', arrow = true, onSelect = function() openCategories() end },
        { title = 'NPC order positions', arrow = true, onSelect = function() openSlots() end },
        { title = 'Close', onSelect = finish }
    })
end

RegisterNetEvent('mist_cook:OpenEditor', function()
    if Truck.isSelling() or cache.vehicle then return notify('Leave the vehicle and stop selling first.', 'error') end
    local vehicle = lib.getClosestVehicle(GetEntityCoords(cache.ped), 8.0, false)
    local model = Truck.model(vehicle)
    if not model then return notify('No foodtruck nearby.', 'error') end
    local data = {}
    for key, value in pairs(Truck.positions[model] or {}) do data[key] = value end
    session = { vehicle = vehicle, model = model, data = data }
    reload()
    Truck.editing = true
    openMenu()
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() or not session then return end
    if session.preview and DoesEntityExist(session.preview) then DeleteEntity(session.preview) end
    FreezeEntityPosition(cache.ped, false)
    DetachEntity(cache.ped, true, false)
    lib.hideContext()
    finish()
end)
