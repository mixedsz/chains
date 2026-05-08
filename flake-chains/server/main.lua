-- Check which chains from the provided list the player actually has in inventory
lib.callback.register('KlGjpdDHLh-basics:CheckForItems', function(source, chainsToCheck)
    local result = {}
    for _, chain in ipairs(chainsToCheck) do
        if exports['ox_inventory']:GetItem(source, chain, nil, true) then
            result[#result + 1] = chain
        end
    end
    return result
end)

-- Return the player's currently equipped chains from their statebag
lib.callback.register('KlGjpdDHLh-basics:Chains:GetChains', function(source)
    return Player(source).state.chains
end)

-- Player used a jewelry item from inventory — verify ownership then toggle on client
RegisterNetEvent('KlGjpdDHLh-basics:UseChainItem', function(item)
    local source = source
    if exports['ox_inventory']:GetItem(source, item, nil, true) then
        TriggerClientEvent('KlGjpdDHLh-basics:Chains:ToggleChain', source, item)
    else
        lib.notify(source, { type = 'error', description = 'You don\'t have this jewelry' })
    end
end)

-- Player is attempting to snatch jewelry from a target
RegisterNetEvent('KlGjpdDHLh-basics:Chains:TryToSnatch', function(targetId)
    local source = source

    if not GetPlayerName(targetId) then
        return lib.notify(source, { type = 'error', description = 'Player not found' })
    end

    local targetChains = Player(targetId).state.chains
    if not targetChains or #targetChains == 0 then
        TriggerClientEvent('KlGjpdDHLh-basics:Chains:TryToSantch', source, nil, targetId)
        return
    end

    -- Collect chains that are allowed to be snatched
    local snatchable = {}
    for _, chain in ipairs(targetChains) do
        if not Config.Chains.UnsnatchableChains[chain] then
            snatchable[#snatchable + 1] = chain
        end
    end

    if #snatchable == 0 then
        TriggerClientEvent('KlGjpdDHLh-basics:Chains:TryToSantch', source, nil, targetId)
        return
    end

    local chosen = snatchable[math.random(#snatchable)]
    TriggerClientEvent('KlGjpdDHLh-basics:Chains:TryToSantch', source, chosen, targetId)
end)

-- Complete the snatch — move jewelry from target inventory to snatcher's inventory
RegisterNetEvent('KlGjpdDHLh-basics:Chains:SnatchChain', function(targetId, chain)
    local source = source

    if not GetPlayerName(targetId) then return end
    if not chain then return end

    -- Verify the target still has the chain equipped in their statebag
    local targetChains = Player(targetId).state.chains
    local targetHasChain = false
    if targetChains then
        for _, c in ipairs(targetChains) do
            if c == chain then
                targetHasChain = true
                break
            end
        end
    end

    if not targetHasChain then
        lib.notify(source, { type = 'error', description = 'Target is no longer wearing that jewelry' })
        return
    end

    -- Verify target still has item in inventory
    if not exports['ox_inventory']:GetItem(targetId, chain, nil, true) then
        lib.notify(source, { type = 'error', description = 'Target no longer has that jewelry' })
        return
    end

    -- Check snatcher can carry it
    if not exports['ox_inventory']:CanCarryItem(source, chain, 1) then
        lib.notify(source, { type = 'error', description = 'Your inventory is full' })
        return
    end

    -- Transfer
    exports['ox_inventory']:RemoveItem(targetId, chain, 1)
    exports['ox_inventory']:AddItem(source, chain, 1)

    -- Force remove from target's appearance
    TriggerClientEvent('KlGjpdDHLh-basics:Chains:ForceRemoveChain', targetId, chain)

    lib.notify(source, { type = 'success', description = 'You snatched the jewelry!' })
    lib.notify(targetId, { type = 'error', description = 'Your jewelry was snatched!' })
end)
