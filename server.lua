local ESX = exports['es_extended']:getSharedObject()
local supportedFoodtruckModels = {}

for _, entry in ipairs(Config.FoodtruckModels or {}) do
    if type(entry) == 'table' and type(entry.model) == 'string' and entry.model ~= '' then
        supportedFoodtruckModels[GetHashKey(entry.model)] = true
    end
end

local purchaseLocks, itemCooldowns, invoiceByBuyer, npcPaymentCooldowns = {}, {}, {}, {}

local usableItems = {
    rtaco = { status = { hunger = 400000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'prop_taco_02' },
    rburger = { status = { hunger = 400000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'prop_cs_burger_01' },
    rhotdog = { status = { hunger = 400000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'prop_cs_hotdog_01' },
    rchocolate = { status = { hunger = 100000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'prop_choc_ego' },
    rsandwich = { status = { hunger = 150000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'prop_sandwich_01' },
    rhamburger = { status = { hunger = 350000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'prop_cs_burger_01' },
    rcupcake = { status = { hunger = 100000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'ng_proc_food_ornge1a' },
    rchips = { status = { hunger = 250000 }, event = 'Esx_RufiFoodtruck:onEat', prop = 'v_ret_ml_chips4' },
    rcola = { status = { rthirst = 200000 }, event = 'Esx_RufiFoodtruck:onDrink', prop = 'prop_ecola_can' },
    ricetea = { status = { thirst = 200000, hunger = 80000 }, event = 'Esx_RufiFoodtruck:onDrink', prop = 'prop_ld_can_01' },
    rcoffe = { status = { thirst = 200000 }, event = 'Esx_RufiFoodtruck:onDrink', prop = 'prop_fib_coffee' },
    rbeer = { status = { drunk = 150000, stress = -200000 }, event = 'Esx_RufiFoodtruck:onDrink', prop = 'prop_amb_beer_bottle' }
}

local allowedGiveItems = {
    rhotdog = true, rburger = true, rsandwich = true, rchips = true, rchocolate = true,
    rcupcake = true, rcoffe = true, ricetea = true, rbeer = true, rtaco = true,
    rcola = true, water = true
}

local function notify(id, message, kind)
    TriggerClientEvent('ox_lib:notify', id, { title = 'Rufi FoodTruck', description = message, type = kind or 'inform' })
end

local function getPlayer(id)
    if type(id) ~= 'number' or id <= 0 then return nil end
    return ESX.GetPlayerFromId(id)
end

local function validAmount(value, minimum, maximum)
    local amount = tonumber(value)
    if not amount or amount ~= math.floor(amount) or amount < minimum or amount > maximum then return nil end
    return amount
end

local function cleanPlate(value)
    if type(value) ~= 'string' then return nil end
    local plate = value:upper():gsub('^%s+', ''):gsub('%s+$', '')
    if #plate < 2 or #plate > 8 or not plate:match('^[A-Z0-9 ]+$') then return nil end
    return plate
end

local function ownerRow(xPlayer)
    return MySQL.single.await('SELECT id, identifier, plate FROM foodtruck_owners WHERE identifier = ? LIMIT 1', { xPlayer.identifier })
end

local function ownsTruck(xPlayer)
    return xPlayer and ownerRow(xPlayer) ~= nil
end

local function nearOwnedTruck(src, xPlayer, distance)
    local row = xPlayer and ownerRow(xPlayer)
    local playerPed = GetPlayerPed(src)
    if not row or playerPed == 0 then return false end
    local plate = cleanPlate(row.plate)
    local playerCoords = GetEntityCoords(playerPed)
    for _, vehicle in ipairs(GetAllVehicles()) do
        if DoesEntityExist(vehicle) and supportedFoodtruckModels[GetEntityModel(vehicle)] and cleanPlate(GetVehicleNumberPlateText(vehicle)) == plate then
            if #(playerCoords - GetEntityCoords(vehicle)) <= (distance or 10.0) then
                return true
            end
        end
    end
    return false
end

local function nearby(a, b, distance)
    local pedA, pedB = GetPlayerPed(a), GetPlayerPed(b)
    if pedA == 0 or pedB == 0 or GetPlayerRoutingBucket(a) ~= GetPlayerRoutingBucket(b) then return false end
    return #(GetEntityCoords(pedA) - GetEntityCoords(pedB)) <= distance
end

local function charge(xPlayer, account, amount)
    if account == 'cash' then
        if xPlayer.getMoney() < amount then return false end
        xPlayer.removeMoney(amount)
        return true
    end
    local bank = xPlayer.getAccount('bank')
    if not bank or bank.money < amount then return false end
    xPlayer.removeAccountMoney('bank', amount)
    return true
end

local function refund(xPlayer, account, amount)
    if account == 'cash' then xPlayer.addMoney(amount) else xPlayer.addAccountMoney('bank', amount) end
end

RegisterNetEvent('esx_RufiFoodTruck:GiveItem', function(itemName)
    local src, xPlayer = source, getPlayer(source)
    if not xPlayer or type(itemName) ~= 'string' or not allowedGiveItems[itemName] then return end
    if not nearOwnedTruck(src, xPlayer, 12.0) then return end
    local now = GetGameTimer()
    if itemCooldowns[src] and itemCooldowns[src] > now then return end
    itemCooldowns[src] = now + 3000
    if not xPlayer.canCarryItem or xPlayer.canCarryItem(itemName, 1) then
        xPlayer.addInventoryItem(itemName, 1)
    else
        notify(src, 'You cannot carry any more of this item.', 'error')
    end
end)

RegisterNetEvent('esx_RufiFoodTruck:OpenBillMenu', function(targetId, requestedAmount)
    local src, seller = source, getPlayer(source)
    local buyerId = tonumber(targetId)
    local buyer = getPlayer(buyerId)
    local amount = validAmount(requestedAmount, 1, 50000)
    if not seller or not buyer or buyerId == src or not amount then return end
    if not nearOwnedTruck(src, seller, 12.0) or not nearby(src, buyerId, 5.0) then return end
    invoiceByBuyer[buyerId] = { seller = src, amount = amount, expires = os.time() + 60 }
    TriggerClientEvent('Esx_RufiFoodtruck:PayBill', buyerId, amount, src)
end)

RegisterNetEvent('esx_RufiFoodTruck:Pay', function(method, requestedAmount, sellerId)
    local src, buyer = source, getPlayer(source)
    sellerId = tonumber(sellerId)
    local seller, invoice = getPlayer(sellerId), invoiceByBuyer[src]
    if not buyer or not seller or not invoice then return end
    if invoice.seller ~= sellerId or invoice.expires < os.time() then
        invoiceByBuyer[src] = nil
        notify(src, 'This invoice has expired.', 'error')
        return
    end
    local amount = validAmount(requestedAmount, 1, 50000)
    if not amount or amount ~= invoice.amount or (method ~= 'cash' and method ~= 'bank') then return end
    if not nearby(src, sellerId, 8.0) then return end
    invoiceByBuyer[src] = nil
    if not charge(buyer, method, amount) then
        notify(src, method == 'cash' and 'You do not have enough cash.' or 'You do not have enough money in the bank.', 'error')
        return
    end
    if method == 'cash' then seller.addMoney(amount) else seller.addAccountMoney('bank', amount) end
    notify(src, 'Payment completed.', 'success')
    notify(sellerId, ('You received $%s from player ID %s.'):format(amount, src), 'success')
end)

RegisterNetEvent('esx_RufiFoodTruck:NPCPay', function(requestedAmount)
    local src, xPlayer = source, getPlayer(source)
    if not xPlayer or not nearOwnedTruck(src, xPlayer, 12.0) then return end
    local now = GetGameTimer()
    if npcPaymentCooldowns[src] and npcPaymentCooldowns[src] > now then return end
    local amount = validAmount(requestedAmount, 1, 8)
    if not amount then return end
    local valid = {}
    for _, food in ipairs(NPCFood or {}) do
        valid[tonumber(food.price)] = true
        for _, drink in ipairs(NPCDrink or {}) do valid[tonumber(food.price) + tonumber(drink.price)] = true end
    end
    for _, drink in ipairs(NPCDrink or {}) do valid[tonumber(drink.price)] = true end
    if not valid[amount] then return end
    npcPaymentCooldowns[src] = now + 45000
    if math.random(1, 2) == 1 then
        xPlayer.addMoney(amount)
        notify(src, ('You received $%s cash from an NPC customer.'):format(amount), 'success')
    else
        xPlayer.addAccountMoney('bank', amount)
        notify(src, ('You received $%s by bank transfer from an NPC customer.'):format(amount), 'success')
    end
end)

RegisterNetEvent('esx_RufiFoodTruck:RegisterOwner', function(plateValue, _clientAmount, cash)
    local src, xPlayer = source, getPlayer(source)
    if not xPlayer or purchaseLocks[src] then return end
    local plate = cleanPlate(plateValue)
    local price = validAmount(Config.FoodtruckBuyPrice, 1, 100000000)
    if not plate or not price or type(cash) ~= 'boolean' then return end
    purchaseLocks[src] = true
    if ownerRow(xPlayer) then
        purchaseLocks[src] = nil
        notify(src, 'You already own a FoodTruck.', 'error')
        return
    end
    local account = cash and 'cash' or 'bank'
    local bank = xPlayer.getAccount('bank')
    local balance = account == 'cash' and xPlayer.getMoney() or (bank and bank.money or 0)
    if balance < price or not charge(xPlayer, account, price) then
        purchaseLocks[src] = nil
        notify(src, account == 'cash' and 'Not enough cash.' or 'Not enough money in the bank.', 'error')
        return
    end
    local ok, inserted = pcall(function()
        return MySQL.insert.await('INSERT INTO foodtruck_owners (identifier, plate) VALUES (?, ?)', { xPlayer.identifier, plate })
    end)
    if not ok or not inserted then
        refund(xPlayer, account, price)
        purchaseLocks[src] = nil
        notify(src, 'The purchase failed. Your payment was refunded.', 'error')
        return
    end
    purchaseLocks[src] = nil
    notify(src, 'You have bought a FoodTruck!', 'success')
end)

ESX.RegisterServerCallback('esx_RufiFoodTruck:CheckOwner', function(src, cb)
    local xPlayer = getPlayer(src)
    if not xPlayer then cb({ { chk = false, plate = nil } }) return end
    local rows = MySQL.query.await('SELECT plate FROM foodtruck_owners WHERE identifier = ?', { xPlayer.identifier }) or {}
    if #rows == 0 then cb({ { chk = false, plate = nil } }) return end
    local result = {}
    for i = 1, #rows do result[#result + 1] = { chk = true, plate = rows[i].plate } end
    cb(result)
end)

for itemName, data in pairs(usableItems) do
    ESX.RegisterUsableItem(itemName, function(src)
        local xPlayer = getPlayer(src)
        if not xPlayer then return end
        local item = xPlayer.getInventoryItem(itemName)
        if not item or (item.count or 0) < 1 then return end
        xPlayer.removeInventoryItem(itemName, 1)
        for status, value in pairs(data.status) do
            if value > 0 then
                TriggerClientEvent('esx_status:add', src, status, value)
            else
                TriggerClientEvent('esx_status:remove', src, status, math.abs(value))
            end
        end
        TriggerClientEvent(data.event, src, data.prop)
    end)
end

AddEventHandler('playerDropped', function()
    local src = source
    purchaseLocks[src], itemCooldowns[src], npcPaymentCooldowns[src], invoiceByBuyer[src] = nil, nil, nil, nil
    for buyerId, invoice in pairs(invoiceByBuyer) do
        if invoice.seller == src then
            invoiceByBuyer[buyerId] = nil
            notify(buyerId, 'The seller is no longer available.', 'error')
        end
    end
end)
