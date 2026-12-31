local ESX = exports['es_extended']:getSharedObject()

local resource = GetCurrentResourceName()
Menu.saved = json.decode(LoadResourceFile(resource, 'categories.json') or '{}') or {}

local models = {}
for _, entry in ipairs(Config.Trucks) do models[entry.model] = true end

local ingredients = {}
for _, entry in ipairs(Config.Ingredients.Items) do ingredients[entry.item] = true end

local function allowed(src)
    if not Config.Editor.Enabled then return false end
    local xPlayer = ESX.GetPlayerFromId(src)
    return xPlayer ~= nil and Config.Editor.Groups[xPlayer.getGroup()] == true
end

local function number(value, min, max)
    if type(value) ~= 'number' or value ~= value or value < min or value > max then return end
    return value
end

local function text(value, max, pattern)
    if type(value) ~= 'string' or #value < 1 or #value > max then return end
    if pattern and not value:match(pattern) then return end
    return value
end

local function place(value)
    if type(value) ~= 'table' then return end
    local x, y, z = number(value.x, -8, 8), number(value.y, -8, 8), number(value.z, -8, 8)
    local h = number(value.h, -360, 360)
    if x and y and z and h then return { x = x, y = y, z = z, h = h } end
end

local function itemExists(name)
    if GetResourceState('ox_inventory') == 'started' then
        return exports.ox_inventory:Items(name) ~= nil
    end
    return MySQL.scalar.await('SELECT 1 FROM items WHERE name = ?', { name }) ~= nil
end

local function cleanItem(value)
    if type(value) ~= 'table' then return nil, 'Invalid item.' end
    local name = text(value.item, 50, '^[%w_%-]+$')
    local label = text(value.label, 40)
    local prop = text(value.prop, 60, '^[%w_%-]+$')
    local price = number(value.price, 0, 10000)
    if not name or not label or not prop or not price then return nil, 'Check item, label, prop and price.' end
    if not itemExists(name) then return nil, ('Item "%s" does not exist in the inventory.'):format(name) end
    local recipe = {}
    for ingredient, amount in pairs(type(value.recipe) == 'table' and value.recipe or {}) do
        if ingredients[ingredient] and number(amount, 1, 50) then recipe[ingredient] = math.floor(amount) end
    end
    local effect = type(value.effect) == 'table' and value.effect or {}
    local kind = (effect.type == 'hunger' or effect.type == 'thirst') and effect.type or 'none'
    return {
        item = name, label = label, prop = prop, price = math.floor(price),
        height = number(value.height, -1, 1) or 0.0,
        recipe = recipe,
        effect = { type = kind, amount = math.floor(number(effect.amount, 0, 1000000) or 0) },
        place = place(value.place)
    }
end

local function cleanCategory(value)
    if type(value) ~= 'table' then return nil, 'Invalid category.' end
    local title, duration = text(value.title, 30), number(value.duration, 1000, 60000)
    if not title or not duration then return nil, 'Check title and duration (1-60 seconds).' end
    local clean = {
        title = title,
        duration = math.floor(duration),
        scenario = value.scenario == 'PROP_HUMAN_BUM_BIN' and 'PROP_HUMAN_BUM_BIN' or 'PROP_HUMAN_BBQ',
        position = place(value.position),
        items = {}
    }
    if value.anim then
        local dict = text(value.anim.dict, 100, '^[%w_@%-%.]+$')
        local clip = text(value.anim.clip, 100, '^[%w_@%-%.%+]+$')
        if not dict or not clip then return nil, 'Check the animation dictionary and name.' end
        clean.anim = { dict = dict, clip = clip, flag = math.floor(number(value.anim.flag, 0, 63) or 1) }
    end
    for i, entry in ipairs(type(value.items) == 'table' and value.items or {}) do
        if i > 20 then return nil, 'Maximum 20 items per category.' end
        local item, err = cleanItem(entry)
        if not item then return nil, err end
        clean.items[i] = item
    end
    return clean
end

local function cleanMenu(value)
    if type(value) ~= 'table' or type(value.categories) ~= 'table' then return nil, 'Invalid data.' end
    if #value.categories > 10 then return nil, 'Maximum 10 categories.' end
    local clean = { categories = {}, slots = {} }
    for i, entry in ipairs(value.categories) do
        local category, err = cleanCategory(entry)
        if not category then return nil, err end
        clean.categories[i] = category
    end
    for i = 1, 4 do
        local key = tostring(i)
        clean.slots[key] = place(type(value.slots) == 'table' and value.slots[key])
    end
    return clean
end

lib.callback.register('mist_cook:GetMenus', function()
    return Menu.saved
end)

lib.callback.register('mist_cook:SaveMenu', function(src, model, data)
    if not allowed(src) or not models[model] then return false, 'Not allowed.' end
    local value
    if data ~= false then
        local err
        value, err = cleanMenu(data)
        if not value then return false, err end
    end
    local previous = Menu.saved[model]
    Menu.saved[model] = value
    if not SaveResourceFile(resource, 'categories.json', json.encode(Menu.saved, { indent = true }), -1) then
        Menu.saved[model] = previous
        return false, 'Could not write categories.json.'
    end
    Menu.registerEffects()
    TriggerClientEvent('mist_cook:Menus', -1, Menu.saved)
    return true
end)
