local productItems, ingredientLabels = {}, {}

for _, entry in ipairs(Foods) do productItems[entry.label] = entry.item end
for _, entry in ipairs(Drinks) do productItems[entry.label] = entry.item end
for _, entry in ipairs(Config.Ingredients.Items) do ingredientLabels[entry.item] = entry.label end

function GetProductItem(entry)
    return entry.item or productItems[entry.label]
end

function GetRecipeText(item, recipe)
    local parts = {}
    for ingredient, amount in pairs(recipe or Config.Ingredients.Recipes[item] or {}) do
        parts[#parts + 1] = ('%sx %s'):format(amount, ingredientLabels[ingredient] or ingredient)
    end
    table.sort(parts)
    return table.concat(parts, ', ')
end

function GetSellingZone(coords)
    if Config.Zones.Enabled then
        for _, zone in ipairs(Config.Zones.List) do
            if #(coords - zone.coords) <= zone.radius then return zone end
        end
    end
    return Config.Zones.Enabled and Config.Zones.Outside or { price = 1.0, wait = 1.0 }
end
