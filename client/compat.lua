local ESX = exports['es_extended']:getSharedObject()
_G.ESX = ESX

local menuSequence, activeMenus = 0, {}

local function stripMarkup(value)
    if type(value) ~= 'string' then return tostring(value or '') end
    return value:gsub('<[^>]->', ''):gsub('&nbsp;', ' '):gsub('&amp;', '&')
end

local function buildOptions(state)
    local options = {}
    for i = 1, #state.elements do
        local element = state.elements[i]
        options[#options + 1] = {
            label = stripMarkup(element.label or element.name or ('Option ' .. i)),
            description = element.description and stripMarkup(element.description) or nil,
            value = i,
            args = { index = i }
        }
    end
    return options
end

local function registerState(state, reopen)
    lib.registerMenu({
        id = state.id,
        title = stripMarkup(state.menuData.title or 'FoodTruck'),
        position = state.menuData.align or 'bottom-right',
        options = buildOptions(state),
        onClose = function()
            if state.programmaticClose then state.programmaticClose = false return end
            activeMenus[state.id] = nil
            if state.cancel then state.cancel({ current = nil }, state.facade) end
        end
    }, function(selected)
        local element = state.elements[selected]
        if element and state.select then state.select({ current = element }, state.facade) end
    end)
    if reopen then lib.showMenu(state.id) end
end

local function closeState(state)
    if not state then return end
    state.programmaticClose = true
    activeMenus[state.id] = nil
    lib.hideMenu()
end

ESX.UI = ESX.UI or {}
ESX.UI.Menu = ESX.UI.Menu or {}

function ESX.UI.Menu.CloseAll()
    for _, state in pairs(activeMenus) do state.programmaticClose = true end
    activeMenus = {}
    lib.hideMenu()
end

function ESX.UI.Menu.Open(_type, _namespace, name, menuData, onSelect, onCancel)
    menuSequence = menuSequence + 1
    local id = ('rufifoodtruck_%s_%s'):format(tostring(_namespace or 'resource'):gsub('[^%w_]', ''), tostring(name or 'menu'):gsub('[^%w_]', ''))
    local state = {
        id = id, menuData = menuData or {}, elements = {},
        select = onSelect, cancel = onCancel, programmaticClose = false
    }
    for i = 1, #(menuData and menuData.elements or {}) do state.elements[i] = menuData.elements[i] end

    state.facade = {
        close = function() closeState(state) end,
        refresh = function() registerState(state, true) end,
        update = function(query, replacement)
            if type(query) ~= 'table' or type(replacement) ~= 'table' then return end
            for i = 1, #state.elements do
                local matches = true
                for key, value in pairs(query) do
                    if state.elements[i][key] ~= value then matches = false break end
                end
                if matches then state.elements[i] = replacement break end
            end
        end
    }

    activeMenus[id] = state
    registerState(state, false)
    lib.showMenu(id)
    return state.facade
end

function ESX.ShowNotification(message)
    lib.notify({ title = 'Rufi FoodTruck', description = stripMarkup(message), type = 'inform' })
end

function ESX.ShowHelpNotification(message)
    if message == nil or message == '' then lib.hideTextUI()
    else lib.showTextUI(stripMarkup(message), { position = 'right-center' }) end
end

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() then lib.hideMenu() lib.hideTextUI() end
end)
