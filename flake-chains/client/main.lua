local appearance = exports['illenium-appearance']
local inventory = exports['ox_inventory']

local saved_chains = {
    props = {},
    components = {}
}

local listeningSkinParams = {
    props = {},
    components = {}
}

local currentSex = appearance:getPedModel(cache.ped) == 'mp_f_freemode_01' and 'female' or 'male'

-- Forward declaration of functions
local processChainsConfiguration

local function mergeTables(tables)
    local merged = {}

    for preset, tbl in pairs(tables) do
        for k, v in pairs(tbl) do
            local x = Config.Chains.PresetIds[preset]
            if x then
                if x.component_id then
                    v.component_id = x.component_id
                end
                if x.prop_id then
                    v.prop_id = x.prop_id
                end
                merged[k] = v
            end
        end
    end

    return merged
end

-- Initialize the global chain configuration
local globalChainConfig = {}

local remove = table.remove

local function findItemInTable(tbl, match)
    local key, value = match[1], match[2]
    for index, item in ipairs(tbl) do
        if item[key] == value then
            return index
        end
    end
end

local function getValuesInTable(tbl)
    local ret, n = {}, 0
    for _, v in pairs(tbl) do
        n = n + 1
        ret[n] = v
    end
    return n > 0 and ret or nil
end

local function forceRemoveChain(chain, index)
    local chainCfg = globalChainConfig?[chain]?[currentSex]
    local id = globalChainConfig?[chain].component_id or globalChainConfig?[chain].prop_id

    if not chainCfg then return end

    local currentAppearance = appearance:getPedAppearance(cache.ped)

    if globalChainConfig?[chain].prop_id then
        currentAppearance.props[index] = { drawable = -1, prop_id = id, texture = 0 }
        saved_chains.props[id] = nil
    elseif globalChainConfig?[chain].component_id then
        currentAppearance.components[id + 1] = { drawable = 0, component_id = id, texture = 0 }
        saved_chains.components[id] = nil
    end

    appearance:setPedAppearance(cache.ped, currentAppearance)

    local all_chains = LocalPlayer.state.chains
    if all_chains then
        for k, v in ipairs(all_chains) do
            if v == chain then
                remove(all_chains, k)
                break
            end
        end

        LocalPlayer.state:set('chains', all_chains, true)
    end
end

local function processChainsConfiguration()
    -- Process chains configuration
    listeningSkinParams.props = {}
    listeningSkinParams.components = {}

    for k, v in pairs(globalChainConfig) do
        local chain = v[currentSex]
        if chain then
            if v.prop_id then
                if not listeningSkinParams.props[v.prop_id] then
                    listeningSkinParams.props[v.prop_id] = {}
                end
                local n = #listeningSkinParams.props[v.prop_id] + 1
                listeningSkinParams.props[v.prop_id][n] = { chain.drawable, chain.texture, k }
            elseif v.component_id then
                if not listeningSkinParams.components[v.component_id] then
                    listeningSkinParams.components[v.component_id] = {}
                end
                local n = #listeningSkinParams.components[v.component_id] + 1
                listeningSkinParams.components[v.component_id][n] = { chain.drawable, chain.texture, k }
            end
        end
    end
end

local function processSkinConfiguration()
    local currentAppearance = appearance:getPedAppearance(cache.ped)
    local chainsToCheck, chainsToCheckHash = {}, {}
    local n = 0

    -- Create hash maps for fast lookups
    local propsHash = {}
    for prop_id, data in pairs(listeningSkinParams.props) do
        propsHash[prop_id] = data
    end

    local componentsHash = {}
    for component_id, data in pairs(listeningSkinParams.components) do
        componentsHash[component_id] = data
    end

    -- Check props
    for _, prop in ipairs(currentAppearance.props) do
        local data = propsHash[prop.prop_id]
        if data then
            for _, entry in ipairs(data) do
                if prop.drawable == entry[1] and prop.texture == entry[2] then
                    n = n + 1
                    chainsToCheck[n] = entry[3]
                    chainsToCheckHash[entry[3]] = prop.prop_id
                end
            end
        end
    end

    -- Check components
    for _, component in ipairs(currentAppearance.components) do
        local data = componentsHash[component.component_id]
        if data then
            for _, entry in ipairs(data) do
                if component.drawable == entry[1] and component.texture == entry[2] then
                    n = n + 1
                    chainsToCheck[n] = entry[3]
                    chainsToCheckHash[entry[3]] = component.component_id
                end
            end
        end
    end

    if n == 0 then
        return
    end

    local items = lib.callback.await('KlGjpdDHLh-basics:CheckForItems', false, chainsToCheck)
    local chainsToRegister = {}
    local registerCount = 0

    if items then
        for _, item in ipairs(items) do
            if chainsToCheckHash[item] then
                chainsToCheckHash[item] = nil
                registerCount = registerCount + 1
                chainsToRegister[registerCount] = item
            end
        end
    end

    if next(chainsToCheckHash) then
        for chain, idx in pairs(chainsToCheckHash) do
            forceRemoveChain(chain, idx)
        end

        lib.notify({
            type = 'error',
            description = 'You tried to equip jewelry that you don\'t have in your inventory'
        })
    end

    if registerCount > 0 then
        local all_chains = LocalPlayer.state.chains or {}
        local all_chains_count = #all_chains

        for _, new_chain in ipairs(chainsToRegister) do
            local found = false
            for _, chain in ipairs(all_chains) do
                if chain == new_chain then
                    found = true
                    break
                end
            end

            if not found then
                all_chains_count = all_chains_count + 1
                all_chains[all_chains_count] = new_chain
            end
        end

        LocalPlayer.state:set('chains', all_chains, true)
    end
end

lib.onCache('ped', function(ped)
    local new_ped_model = appearance:getPedModel(ped)
    local old_ped_model = appearance:getPedModel(cache.ped)
    currentSex = new_ped_model == 'mp_f_freemode_01' and 'female' or 'male'

    if new_ped_model == old_ped_model then return end

    processChainsConfiguration()
end)



RegisterNetEvent('KlGjpdDHLh-basics:Chains:ToggleChain', function(chain)
    local chainCfg = globalChainConfig?[chain]?[currentSex]
    local id = globalChainConfig?[chain].component_id or globalChainConfig?[chain].prop_id

    if not chainCfg then
        return lib.notify({
            type = 'error',
            description = 'You can\'t use this jewelry'
        })
    end

    local currentAppearance = appearance:getPedAppearance(cache.ped)
    local hasChainOn, foundIdx = false, nil

    if globalChainConfig?[chain].prop_id then
        foundIdx = findItemInTable(currentAppearance.props, { 'prop_id', id })
        if foundIdx and currentAppearance.props[foundIdx].drawable == chainCfg.drawable and currentAppearance.props[foundIdx].texture == chainCfg.texture then
            hasChainOn = true
        end
    elseif globalChainConfig?[chain].component_id then
        local comp = currentAppearance.components[id + 1]
        if comp.drawable == chainCfg.drawable and comp.texture == chainCfg.texture then
            hasChainOn = true
        end
    end

    local completed = lib.progressCircle({
        duration = Config.Chains.PuttingOnTime,
        position = 'bottom',
        label = hasChainOn and 'Removing Jewelry' or 'Putting on Jewelry',
        useWhileDead = false,
        canCancel = true,
        disable = { combat = true },
        anim = { dict = 'clothingtie', clip = 'try_tie_positive_a' }
    })

    if completed then
        hasChainOn = not hasChainOn
        if globalChainConfig?[chain].prop_id then
            if hasChainOn then
                currentAppearance.props[foundIdx] = { drawable = chainCfg.drawable, prop_id = id, texture = chainCfg.texture }
                saved_chains.props[id] = chain
            else
                currentAppearance.props[foundIdx] = { drawable = -1, prop_id = id, texture = 0 }
                saved_chains.props[id] = nil
            end
        elseif globalChainConfig?[chain].component_id then
            local compIndex = id + 1
            if hasChainOn then
                currentAppearance.components[compIndex] = { drawable = chainCfg.drawable, component_id = id, texture = chainCfg.texture }
                saved_chains.components[id] = chain
            else
                currentAppearance.components[compIndex] = { drawable = 0, component_id = id, texture = 0 }
                saved_chains.components[id] = nil
            end
        end

        appearance:setPedAppearance(cache.ped, currentAppearance)

        local all_chains = getValuesInTable(saved_chains.props) or {}
        local component_chains = getValuesInTable(saved_chains.components)

        if component_chains then
            local n = #all_chains
            for k, v in ipairs(component_chains) do
                n = n + 1
                all_chains[n] = v
            end
        end

        LocalPlayer.state:set('chains', all_chains, true)
    end
end)

AddEventHandler('esx:removeInventoryItem', function(item, count)
    if not globalChainConfig[item] then return end

    local chainCfg = globalChainConfig?[item]?[currentSex]
    local id = globalChainConfig?[item].component_id or globalChainConfig?[item].prop_id

    if count <= 0 then
        local wearingChain = false
        local all_chains = LocalPlayer.state.chains

        if all_chains == nil then
            return
        end

        for k, v in ipairs(all_chains) do
            if v == item then
                wearingChain = true
                remove(all_chains, k)
                break
            end
        end

        if wearingChain then
            local currentAppearance = appearance:getPedAppearance(cache.ped)
            if globalChainConfig?[item].prop_id then
                local idx = findItemInTable(currentAppearance.props, { 'prop_id', id })
                currentAppearance.props[idx] = { drawable = -1, texture = 0, prop_id = id }
                saved_chains.props[id] = nil
            elseif globalChainConfig?[item].component_id then
                currentAppearance.components[id + 1] = { drawable = 0, texture = 0, component_id = id }
                saved_chains.components[id] = nil
            end

            appearance:setPedAppearance(cache.ped, currentAppearance)

            LocalPlayer.state:set('chains', all_chains, true)
        end
    end
end)

-- Helper function to check if player has hands up
local function isPlayerHandsUp(ped)
    if not ped or not DoesEntityExist(ped) then return false end

    -- Check if player is playing hands up animation
    if IsEntityPlayingAnim(ped, Config.Chains.HandsUpAnimDict, Config.Chains.HandsUpAnimName, 3) then
        return true
    end

    -- Check for common hands up animations used by different scripts
    local handsUpAnims = {
        {dict = 'random@mugging3', anim = 'handsup_standing_base'},
        {dict = 'missminuteman_1ig_2', anim = 'handsup_base'},
        {dict = 'mp_am_hold_up', anim = 'handsup_base'},
        {dict = 'anim@mp_player_intuppersurrender', anim = 'idle'},
        {dict = 'random@arrests', anim = 'idle_2_hands_up'},
        {dict = 'random@arrests@busted', anim = 'idle_a'},
        {dict = 'anim@heists@ornate_bank@hostages@ped_c@', anim = 'flinch_loop'},
        {dict = 'anim@heists@ornate_bank@hostages@ped_d@', anim = 'flinch_loop'},
    }

    for _, animData in ipairs(handsUpAnims) do
        if IsEntityPlayingAnim(ped, animData.dict, animData.anim, 3) then
            return true
        end
    end

    -- Check if ped has hands raised (native check)
    if IsPedRagdoll(ped) == false then
        local pedCoords = GetEntityCoords(ped)
        local leftHand = GetPedBoneCoords(ped, 18905, 0.0, 0.0, 0.0) -- Left hand bone
        local rightHand = GetPedBoneCoords(ped, 57005, 0.0, 0.0, 0.0) -- Right hand bone
        local headCoords = GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0) -- Head bone

        -- Check if both hands are above head level
        if leftHand.z > headCoords.z and rightHand.z > headCoords.z then
            return true
        end
    end

    return false
end

RegisterNetEvent('KlGjpdDHLh-basics:Chains:TryToSantch', function(chain, t_source)
    if not chain then
        return lib.notify({
            type = 'error',
            description = 'Player doesn\'t have any jewelry'
        })
    end

    if LocalPlayer.state.dead then
        return
    end

    -- Close ox_target menu to prevent interference
    exports.ox_target:disableTargeting(true)

    -- Small delay to ensure ox_target is fully closed
    Wait(100)

    -- Perform skill check without using the map function
    local success = lib.skillCheck({'easy', 'easy', 'medium'}, {'e'})

    -- Re-enable ox_target
    exports.ox_target:disableTargeting(false)

    if not success then
        lib.notify({
            type = 'error',
            description = 'You failed to snatch the jewelry'
        })
        return
    end

    if LocalPlayer.state.dead then
        return
    end

    -- Use a simpler progress bar that doesn't cause freezing
    if lib.progressBar({
        duration = Config.Chains.StealingTime,
        label = 'Snatching jewelry...',
        useWhileDead = false,
        canCancel = true,
        disable = {
            car = true,
            move = true,
            combat = true
        }
    }) then
        if LocalPlayer.state.dead then
            return
        end

        TriggerServerEvent('KlGjpdDHLh-basics:Chains:SnatchChain', t_source, chain)
    else
        lib.notify({
            type = 'error',
            description = 'You cancelled the action'
        })
    end
end)

AddEventHandler('esx:onPlayerDeath', function()
    lib.hideMenu()
end)

-- Add event handler for force removing chains
RegisterNetEvent('KlGjpdDHLh-basics:Chains:ForceRemoveChain', function(chain)
    local chainCfg = globalChainConfig?[chain]?[currentSex]
    local id = globalChainConfig?[chain].component_id or globalChainConfig?[chain].prop_id

    if not chainCfg then return end

    local currentAppearance = appearance:getPedAppearance(cache.ped)
    local foundIdx = nil

    if globalChainConfig?[chain].prop_id then
        foundIdx = findItemInTable(currentAppearance.props, { 'prop_id', id })
        if foundIdx then
            currentAppearance.props[foundIdx] = { drawable = -1, prop_id = id, texture = 0 }
            saved_chains.props[id] = nil
        end
    elseif globalChainConfig?[chain].component_id then
        -- For components, we directly set it to 0 (default/none)
        currentAppearance.components[id + 1] = { drawable = 0, component_id = id, texture = 0 }
        saved_chains.components[id] = nil
    end

    appearance:setPedAppearance(cache.ped, currentAppearance)

    -- Update state
    local all_chains = LocalPlayer.state.chains
    if all_chains then
        for k, v in ipairs(all_chains) do
            if v == chain then
                remove(all_chains, k)
                break
            end
        end

        LocalPlayer.state:set('chains', all_chains, true)
    end
end)

-- Main initialization thread
CreateThread(function()
    Wait(1000) -- Wait to ensure Config is fully loaded
    globalChainConfig = mergeTables(Config.Chains.Presets)

    -- Process chains configuration after initialization
    processChainsConfiguration()

    -- On script start verify that user has chains
    processSkinConfiguration()

    -- Register item usage with ox_inventory
    exports['ox_inventory']:displayMetadata('chain', 'Chain')
    exports['ox_inventory']:displayMetadata('watch', 'Watch')
end)

-- Register client-side events to handle item usage from inventory
-- For ox_inventory v2
RegisterNetEvent('ox_inventory:itemUsed', function(item)
    if globalChainConfig[item] then
        TriggerServerEvent('KlGjpdDHLh-basics:UseChainItem', item)
    end
end)

-- For ox_inventory v3
AddEventHandler('ox_inventory:usedItem', function(name, slot, data)
    if globalChainConfig[name] then
        TriggerServerEvent('KlGjpdDHLh-basics:UseChainItem', name)
    end
end)

-- Setup ox_target for chain snatching
CreateThread(function()
    -- Wait for ox_target to be loaded
    Wait(1000)

    -- Add option to snatch jewelry from players
    exports.ox_target:addGlobalPlayer({
        {
            name = 'snatch_jewelry',
            icon = 'fas fa-gem',
            label = 'Steal Jewelry',
            distance = 2.0,
            canInteract = function(entity, distance, coords, name)
                -- Don't show option for yourself
                if entity == cache.ped then return false end

                -- If config requires hands up or dead, check for it
                if Config.Chains.RequireHandsUpOrDead then
                    -- Check if target has hands up via animation
                    local isHandsUp = isPlayerHandsUp(entity)

                    -- Check if target is dead
                    local isDead = IsEntityDead(entity) or IsPedDeadOrDying(entity, true)

                    -- Only show option if hands up or dead
                    if not isHandsUp and not isDead then
                        return false
                    end
                end

                return true
            end,
            onSelect = function(data)
                -- Get target player's server ID
                local targetId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.entity))

                -- Trigger the jewelry snatching event
                TriggerServerEvent('KlGjpdDHLh-basics:Chains:TryToSnatch', targetId)
            end
        }
    })
end)

RegisterNetEvent('KlGjpdDHLh-spawnselector:WeatherSync', function(boolean)
    if boolean then return end



    processSkinConfiguration()

    Wait(500)

    local all_chains = lib.callback.await('KlGjpdDHLh-basics:Chains:GetChains', false)

    if all_chains then
        -- Force the chains on player
        local p_appearance = appearance:getPedAppearance(cache.ped)

        for _, chain in ipairs(all_chains) do
            local id = globalChainConfig[chain].component_id or globalChainConfig[chain].prop_id
            local current_cfg = globalChainConfig[chain][currentSex]

            if globalChainConfig[chain].component_id then
                p_appearance.components[id + 1] = { drawable = current_cfg.drawable, component_id = id, texture = current_cfg.texture or 0 }
            elseif globalChainConfig[chain].prop_id then
                p_appearance.props[id] = { drawable = current_cfg.drawable, prop_id = id, texture = current_cfg.texture or 0 }
            end
        end

        appearance:setPedAppearance(cache.ped, p_appearance)
    end
end)

AddEventHandler('illenium-appearance:UpdatedSkin', processSkinConfiguration)
