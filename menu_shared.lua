Menu = { saved = {} }

local function seed(list, npc, scenario, title, duration)
    local prices, items = {}, {}
    for _, entry in ipairs(npc) do prices[entry.label] = entry.price end
    for _, entry in ipairs(list) do
        items[#items + 1] = {
            item = entry.item,
            label = entry.label,
            prop = entry.prop,
            price = prices[entry.label] or 1,
            height = 0.0,
            recipe = Config.Ingredients.Recipes[entry.item] or {},
            effect = { type = 'none', amount = 0 }
        }
    end
    return { title = title, scenario = scenario, duration = duration, items = items }
end

function Menu.get(model)
    return Menu.saved[model] or {
        categories = {
            seed(Foods, NPCFood, 'PROP_HUMAN_BBQ', 'Food', 5000),
            seed(Drinks, NPCDrink, 'PROP_HUMAN_BUM_BIN', 'Drinks', 3000)
        },
        slots = {}
    }
end
