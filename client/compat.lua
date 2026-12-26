local ESX = exports['es_extended']:getSharedObject()

AddEventHandler('esx:getSharedObject', function(callback)
    if type(callback) == 'function' then callback(ESX) end
end)
