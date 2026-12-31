local ESX = exports['es_extended']:getSharedObject()

local truckModels = {}
for _, entry in ipairs(Config.Trucks) do truckModels[joaat(entry.model) & 0xFFFFFFFF] = entry.model end
local orders, bills, cooking, lastOrder, buying, lastAnnounce = {}, {}, {}, {}, {}, {}

local function notify(target, description, kind)
    TriggerClientEvent('ox_lib:notify', target, { title = 'FoodTruck', description = description, type = kind or 'inform' })
end

local function trim(value)
    return value and value:match('^%s*(.-)%s*$')
end

local function getPlate(identifier)
    return MySQL.scalar.await('SELECT plate FROM foodtruck_owners WHERE identifier = ? LIMIT 1', { identifier })
end

local function isAtOwnTruck(src, xPlayer)
    local plate = getPlate(xPlayer.identifier)
    if not plate then return false end
    local coords = GetEntityCoords(GetPlayerPed(src))
    for _, vehicle in ipairs(GetAllVehicles()) do
        if truckModels[GetEntityModel(vehicle) & 0xFFFFFFFF]
            and trim(GetVehicleNumberPlateText(vehicle)) == plate
            and #(GetEntityCoords(vehicle) - coords) <= Config.TruckDistance then
            return truckModels[GetEntityModel(vehicle) & 0xFFFFFFFF]
        end
    end
    return false
end

local function generatePlate()
    local digits, letters = {}, {}
    for i = 1, PlateNumbers do digits[i] = tostring(math.random(0, 9)) end
    for i = 1, PlateLetters do letters[i] = string.char(math.random(65, 90)) end
    if PlateUseSpace then
        return table.concat(digits) .. ' ' .. table.concat(letters)
    end
    return table.concat(letters) .. table.concat(digits)
end

local function hasIngredients(xPlayer, recipe)
    if not Config.Ingredients.Enabled then return true end
    for ingredient, amount in pairs(recipe) do
        local entry = xPlayer.getInventoryItem(ingredient)
        if not entry or entry.count < amount then return false end
    end
    return true
end

lib.callback.register('mist_cook:StartCook', function(src, categoryId, itemId)
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return false end
    local model = isAtOwnTruck(src, xPlayer)
    if not model then return false end
    local category = Menu.get(model).categories[categoryId]
    local item = category and category.items[itemId]
    if not item then return false end
    if not hasIngredients(xPlayer, item.recipe) then return false, 'Missing ingredients.' end
    local progress = item.prepMode == 'custom' and item.progress or category.progress
    local duration = progress and progress.duration or category.duration
    cooking[src] = { item = item, ready = GetGameTimer() + duration - 250 }
    return true
end)

lib.callback.register('mist_cook:CancelCook', function(src)
    cooking[src] = nil
    return true
end)

lib.callback.register('mist_cook:FinishCook', function(src, forCustomer)
    local pending = cooking[src]
    cooking[src] = nil
    local xPlayer = ESX.GetPlayerFromId(src)
    if not pending or not xPlayer or GetGameTimer() < pending.ready or not isAtOwnTruck(src, xPlayer) then return false end
    local item = pending.item
    if not hasIngredients(xPlayer, item.recipe) then return false, 'Missing ingredients.' end
    local order = forCustomer and orders[src]
    local wanted = order and (order.done[item.item] or 0) < (order.need[item.item] or 0)
    if not wanted and xPlayer.canCarryItem and not xPlayer.canCarryItem(item.item, 1) then
        return false, 'You cannot carry more of this item.'
    end
    if Config.Ingredients.Enabled then
        for ingredient, amount in pairs(item.recipe) do
            xPlayer.removeInventoryItem(ingredient, amount)
        end
    end
    if wanted then
        order.done[item.item] = (order.done[item.item] or 0) + 1
        order.count = order.count + 1
        return 'order', order.count
    end
    xPlayer.addInventoryItem(item.item, 1)
    return 'inventory'
end)

lib.callback.register('mist_cook:NewOrder', function(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    local now = GetGameTimer()
    if not xPlayer or (lastOrder[src] and now - lastOrder[src] < MinNPCWaitTime) then return end
    lastOrder[src] = now
    local model = isAtOwnTruck(src, xPlayer)
    if not model then return end
    local pool = {}
    for _, category in ipairs(Menu.get(model).categories) do
        for _, item in ipairs(category.items) do pool[#pool + 1] = item end
    end
    if #pool == 0 then return end
    local max = math.max(1, math.min(4, Config.Order.MaxItems))
    local min = math.max(1, math.min(max, Config.Order.MinItems))
    local list, need, total = {}, {}, 0
    for i = 1, math.random(min, max) do
        local item = pool[math.random(#pool)]
        list[i] = { item = item.item, label = item.label, prop = item.prop }
        need[item.item] = (need[item.item] or 0) + 1
        total = total + item.price
    end
    local price = total * GetSellingZone(GetEntityCoords(GetPlayerPed(src))).price
    if Config.Ingredients.Enabled then price = price * Config.Ingredients.SalePriceMultiplier end
    orders[src] = { price = math.max(1, math.floor(price + 0.5)), created = now, need = need, done = {}, count = 0, size = #list }
    return list
end)

RegisterNetEvent('mist_cook:CancelOrder', function()
    orders[source] = nil
end)

lib.callback.register('mist_cook:NPCPay', function(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    local order = orders[src]
    if not xPlayer or not order or GetGameTimer() - order.created < Config.NpcMinServeTime then return false end
    if order.count < order.size then return false end
    orders[src] = nil
    if not isAtOwnTruck(src, xPlayer) then return false end
    if math.random(1, 2) == 1 then
        xPlayer.addMoney(order.price)
        notify(src, ('You receive $%s CASH payment from: NPC customer.'):format(order.price), 'success')
    else
        xPlayer.addAccountMoney('bank', order.price)
        notify(src, ('You receive $%s BANK payment from: NPC customer.'):format(order.price), 'success')
    end
    return true
end)

local function isClose(a, b)
    return #(GetEntityCoords(GetPlayerPed(a)) - GetEntityCoords(GetPlayerPed(b))) <= Config.BillDistance
end

RegisterNetEvent('mist_cook:OpenBillMenu', function(target, amount)
    local src = source
    target, amount = tonumber(target), math.tointeger(tonumber(amount))
    if not target or not amount or target == src or amount < 1 or amount > Config.MaxBillAmount then return end
    local xSeller, xTarget = ESX.GetPlayerFromId(src), ESX.GetPlayerFromId(target)
    if not xSeller or not xTarget or not isClose(src, target) or not isAtOwnTruck(src, xSeller) then return end
    local pending = bills[target]
    if pending and GetGameTimer() < pending.expires then
        return notify(src, 'This player already has a pending bill.', 'error')
    end
    bills[target] = { seller = src, identifier = xSeller.identifier, amount = amount, expires = GetGameTimer() + 60000 }
    TriggerClientEvent('mist_cook:PayBill', target, amount)
end)

RegisterNetEvent('mist_cook:Pay', function(method)
    local src = source
    local bill = bills[src]
    bills[src] = nil
    if not bill or GetGameTimer() > bill.expires or (method ~= 'cash' and method ~= 'bank') then return end
    local xPlayer, xSeller = ESX.GetPlayerFromId(src), ESX.GetPlayerFromId(bill.seller)
    if not xPlayer or not xSeller or xSeller.identifier ~= bill.identifier then return end
    local amount = bill.amount
    if method == 'cash' then
        if xPlayer.getMoney() < amount then return notify(src, 'You do not have enough cash.', 'error') end
        xPlayer.removeMoney(amount)
        xSeller.addMoney(amount)
    else
        if xPlayer.getAccount('bank').money < amount then return notify(src, 'You do not have enough money in the bank.', 'error') end
        xPlayer.removeAccountMoney('bank', amount)
        xSeller.addAccountMoney('bank', amount)
    end
    notify(src, 'Payment completed.', 'success')
    notify(bill.seller, ('You receive $%s %s payment from id: %s'):format(amount, method:upper(), src), 'success')
end)

local function buyTruck(src, xPlayer, account)
    if getPlate(xPlayer.identifier) then return end
    local price = Config.FoodtruckBuyPrice
    local plate
    repeat
        plate = generatePlate()
    until not MySQL.scalar.await('SELECT 1 FROM foodtruck_owners WHERE plate = ?', { plate })
    if xPlayer.getAccount(account).money < price then
        return notify(src, account == 'money' and 'Not enough cash!' or 'Not enough money in the bank!', 'error')
    end
    xPlayer.removeAccountMoney(account, price)
    local ok, id = pcall(MySQL.insert.await, 'INSERT INTO foodtruck_owners (identifier, plate) VALUES (?, ?)', { xPlayer.identifier, plate })
    if not ok or not id then
        xPlayer.addAccountMoney(account, price)
        return notify(src, 'Purchase failed, you were refunded.', 'error')
    end
    TriggerClientEvent('mist_cook:SetPlate', src, plate)
    notify(src, 'You have bought a FoodTruck!', 'success')
end

RegisterNetEvent('mist_cook:RegisterOwner', function(cash)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer or buying[src] then return end
    if #(GetEntityCoords(GetPlayerPed(src)) - BuyFoodtruckPos) > 5.0 then return end
    buying[src] = true
    local ok, err = pcall(buyTruck, src, xPlayer, cash == true and 'money' or 'bank')
    buying[src] = nil
    if not ok then print(err) end
end)

lib.callback.register('mist_cook:CheckOwner', function(src)
    local xPlayer = ESX.GetPlayerFromId(src)
    return xPlayer and getPlate(xPlayer.identifier) or nil
end)

RegisterNetEvent('mist_cook:Announce', function()
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    if not Config.Announce.Enabled or not xPlayer then return end
    local identifier, now = xPlayer.identifier, GetGameTimer()
    local last = lastAnnounce[identifier]
    if last and now - last < Config.Announce.Cooldown * 1000 then
        local left = math.ceil((Config.Announce.Cooldown * 1000 - (now - last)) / 1000)
        return notify(src, ('You can announce again in %s seconds.'):format(left), 'error')
    end
    if not isAtOwnTruck(src, xPlayer) then return end
    lastAnnounce[identifier] = now
    TriggerClientEvent('mist_cook:ShowAnnounce', -1, GetEntityCoords(GetPlayerPed(src)))
end)

RegisterNetEvent('mist_cook:BuyIngredient', function(item, quantity, cash)
    local src = source
    local xPlayer = ESX.GetPlayerFromId(src)
    local settings = Config.Ingredients
    quantity = math.tointeger(tonumber(quantity))
    if not settings.Enabled or not xPlayer or not quantity or quantity < 1 or quantity > settings.MaxPerPurchase then return end
    local ingredient
    for _, entry in ipairs(settings.Items) do
        if entry.item == item then ingredient = entry break end
    end
    if not ingredient or #(GetEntityCoords(GetPlayerPed(src)) - settings.Shop.coords) > 5.0 then return end
    if settings.OwnersOnly and not getPlate(xPlayer.identifier) then
        return notify(src, 'Only FoodTruck owners can buy here.', 'error')
    end
    if xPlayer.canCarryItem and not xPlayer.canCarryItem(ingredient.item, quantity) then
        return notify(src, 'You cannot carry that much.', 'error')
    end
    local account, total = cash == true and 'money' or 'bank', ingredient.price * quantity
    if xPlayer.getAccount(account).money < total then return notify(src, 'Not enough money.', 'error') end
    xPlayer.removeAccountMoney(account, total)
    xPlayer.addInventoryItem(ingredient.item, quantity)
    notify(src, ('Bought %sx %s for $%s.'):format(quantity, ingredient.label, total), 'success')
end)

AddEventHandler('playerDropped', function()
    local src = source
    orders[src], bills[src], cooking[src], lastOrder[src] = nil, nil, nil, nil
end)

local builtin, custom = {}, {}

local function usable(item, client, prop, statuses)
    builtin[item] = true
    ESX.RegisterUsableItem(item, function(source)
        local xPlayer = ESX.GetPlayerFromId(source)
        if not xPlayer then return end
        xPlayer.removeInventoryItem(item, 1)
        for _, status in ipairs(statuses) do
            TriggerClientEvent('esx_status:' .. status[1], source, status[2], status[3])
        end
        TriggerClientEvent(client, source, prop)
    end)
end

local eat, drink = 'mist_cook:onEat', 'mist_cook:onDrink'

usable('rtaco', eat, 'prop_taco_02', { { 'add', 'hunger', 400000 } })
usable('rburger', eat, 'prop_cs_burger_01', { { 'add', 'hunger', 400000 } })
usable('rhotdog', eat, 'prop_cs_hotdog_01', { { 'add', 'hunger', 400000 } })
usable('rchocolate', eat, 'prop_choc_ego', { { 'add', 'hunger', 100000 } })
usable('rsandwich', eat, 'prop_sandwich_01', { { 'add', 'hunger', 150000 } })
usable('rhamburger', eat, 'prop_cs_burger_01', { { 'add', 'hunger', 350000 } })
usable('rcupcake', eat, 'ng_proc_food_ornge1a', { { 'add', 'hunger', 100000 } })
usable('rchips', eat, 'v_ret_ml_chips4', { { 'add', 'hunger', 250000 } })
usable('rcola', drink, 'prop_ecola_can', { { 'add', 'thirst', 200000 } })
usable('ricetea', drink, 'prop_ld_can_01', { { 'add', 'thirst', 200000 }, { 'add', 'hunger', 80000 } })
usable('rcoffe', drink, 'prop_fib_coffee', { { 'add', 'thirst', 200000 } })
usable('rbeer', drink, 'prop_amb_beer_bottle', { { 'add', 'drunk', 150000 }, { 'remove', 'stress', 200000 } })

function Menu.registerEffects()
    for _, menu in pairs(Menu.saved) do
        for _, category in ipairs(menu.categories) do
            for _, item in ipairs(category.items) do
                local name = item.item
                if item.effect.type ~= 'none' and not builtin[name] then
                    local registered = custom[name] ~= nil
                    custom[name] = item
                    if not registered then
                        ESX.RegisterUsableItem(name, function(source)
                            local xPlayer = ESX.GetPlayerFromId(source)
                            local data = custom[name]
                            if not xPlayer then return end
                            xPlayer.removeInventoryItem(name, 1)
                            TriggerClientEvent('esx_status:add', source, data.effect.type, data.effect.amount)
                            TriggerClientEvent(data.effect.type == 'thirst' and drink or eat, source, data.prop)
                        end)
                    end
                end
            end
        end
    end
end

Menu.registerEffects()
