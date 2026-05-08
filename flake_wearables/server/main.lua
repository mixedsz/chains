-- Reverse lookup: item name → category name, built from shared preset data
local itemToCategory = {}

CreateThread(function()
    Wait(0) -- let all shared scripts finish loading
    for category, items in pairs(Config.Wearables.Presets) do
        for itemName in pairs(items) do
            itemToCategory[itemName] = category
        end
    end
end)

-- Returns which of the provided items the player actually has in inventory
lib.callback.register('flake_wearables:CheckForItems', function(source, itemsToCheck)
    local result = {}
    for _, item in ipairs(itemsToCheck) do
        if exports['ox_inventory']:GetItem(source, item, nil, true) then
            result[#result + 1] = item
        end
    end
    return result
end)

-- Returns the player's currently worn wearables from their statebag
lib.callback.register('flake_wearables:GetWearables', function(source)
    return Player(source).state.wearables
end)

-- Player used a wearable item from inventory — verify ownership then toggle on client
RegisterNetEvent('flake_wearables:UseWearableItem', function(item)
    local source = source
    if exports['ox_inventory']:GetItem(source, item, nil, true) then
        TriggerClientEvent('flake_wearables:ToggleWearable', source, item)
    else
        lib.notify(source, { type = 'error', description = 'You don\'t have this wearable' })
    end
end)

-- Player is requesting to snatch a specific wearable category from a target
RegisterNetEvent('flake_wearables:RequestSnatch', function(targetId, category)
    local source = source

    if not GetPlayerName(targetId) then
        return lib.notify(source, { type = 'error', description = 'Player not found' })
    end

    local targetWearables = Player(targetId).state.wearables
    if not targetWearables or #targetWearables == 0 then
        TriggerClientEvent('flake_wearables:TryToSnatch', source, nil, targetId, category)
        return
    end

    -- Collect snatchable items that belong to the requested category
    local snatchable = {}
    for _, item in ipairs(targetWearables) do
        if itemToCategory[item] == category and not Config.Wearables.UnsnatchableItems[item] then
            snatchable[#snatchable + 1] = item
        end
    end

    if #snatchable == 0 then
        TriggerClientEvent('flake_wearables:TryToSnatch', source, nil, targetId, category)
        return
    end

    local chosen = snatchable[math.random(#snatchable)]
    TriggerClientEvent('flake_wearables:TryToSnatch', source, chosen, targetId, category)
end)

-- Complete the snatch — transfer item from target to snatcher
RegisterNetEvent('flake_wearables:SnatchItem', function(targetId, item)
    local source = source

    if not GetPlayerName(targetId) then return end
    if not item then return end

    -- Verify the target is still wearing the item
    local targetWearables = Player(targetId).state.wearables
    local targetHasItem = false
    if targetWearables then
        for _, w in ipairs(targetWearables) do
            if w == item then
                targetHasItem = true
                break
            end
        end
    end

    if not targetHasItem then
        lib.notify(source, { type = 'error', description = 'Target is no longer wearing that wearable' })
        return
    end

    if not exports['ox_inventory']:GetItem(targetId, item, nil, true) then
        lib.notify(source, { type = 'error', description = 'Target no longer has that wearable' })
        return
    end

    if not exports['ox_inventory']:CanCarryItem(source, item, 1) then
        lib.notify(source, { type = 'error', description = 'Your inventory is full' })
        return
    end

    exports['ox_inventory']:RemoveItem(targetId, item, 1)
    exports['ox_inventory']:AddItem(source, item, 1)

    TriggerClientEvent('flake_wearables:ForceRemoveWearable', targetId, item)

    lib.notify(source,   { type = 'success', description = 'You snatched the wearable!' })
    lib.notify(targetId, { type = 'error',   description = 'Your wearable was snatched!' })
end)
