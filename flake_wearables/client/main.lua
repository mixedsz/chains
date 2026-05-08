local appearance = exports['illenium-appearance']
local inventory = exports['ox_inventory']

local saved_wearables = {
    props = {},
    components = {}
}

local listeningSkinParams = {
    props = {},
    components = {}
}

local currentSex = appearance:getPedModel(cache.ped) == 'mp_f_freemode_01' and 'female' or 'male'

local globalWearableConfig = {}

-- item name → category name reverse lookup, built at init
local itemToCategory = {}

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

local function mergeTables(tables)
    local merged = {}
    for preset, tbl in pairs(tables) do
        for k, v in pairs(tbl) do
            local x = Config.Wearables.PresetIds[preset]
            if x then
                if x.component_id then v.component_id = x.component_id end
                if x.prop_id then v.prop_id = x.prop_id end
                merged[k] = v
            end
        end
    end
    return merged
end

local function forceRemoveWearable(item, index)
    local itemCfg = globalWearableConfig?[item]?[currentSex]
    local id = globalWearableConfig?[item].component_id or globalWearableConfig?[item].prop_id

    if not itemCfg then return end

    local currentAppearance = appearance:getPedAppearance(cache.ped)

    if globalWearableConfig?[item].prop_id then
        currentAppearance.props[index] = { drawable = -1, prop_id = id, texture = 0 }
        saved_wearables.props[id] = nil
    elseif globalWearableConfig?[item].component_id then
        currentAppearance.components[id + 1] = { drawable = 0, component_id = id, texture = 0 }
        saved_wearables.components[id] = nil
    end

    appearance:setPedAppearance(cache.ped, currentAppearance)

    local all_wearables = LocalPlayer.state.wearables
    if all_wearables then
        for k, v in ipairs(all_wearables) do
            if v == item then
                remove(all_wearables, k)
                break
            end
        end
        LocalPlayer.state:set('wearables', all_wearables, true)
    end
end

local function processWearablesConfiguration()
    listeningSkinParams.props = {}
    listeningSkinParams.components = {}

    for k, v in pairs(globalWearableConfig) do
        local item = v[currentSex]
        if item then
            if v.prop_id then
                if not listeningSkinParams.props[v.prop_id] then
                    listeningSkinParams.props[v.prop_id] = {}
                end
                local n = #listeningSkinParams.props[v.prop_id] + 1
                listeningSkinParams.props[v.prop_id][n] = { item.drawable, item.texture, k }
            elseif v.component_id then
                if not listeningSkinParams.components[v.component_id] then
                    listeningSkinParams.components[v.component_id] = {}
                end
                local n = #listeningSkinParams.components[v.component_id] + 1
                listeningSkinParams.components[v.component_id][n] = { item.drawable, item.texture, k }
            end
        end
    end
end

local function processSkinConfiguration()
    local currentAppearance = appearance:getPedAppearance(cache.ped)
    local itemsToCheck, itemsToCheckHash = {}, {}
    local n = 0

    local propsHash = {}
    for prop_id, data in pairs(listeningSkinParams.props) do
        propsHash[prop_id] = data
    end

    local componentsHash = {}
    for component_id, data in pairs(listeningSkinParams.components) do
        componentsHash[component_id] = data
    end

    for _, prop in ipairs(currentAppearance.props) do
        local data = propsHash[prop.prop_id]
        if data then
            for _, entry in ipairs(data) do
                if prop.drawable == entry[1] and prop.texture == entry[2] then
                    n = n + 1
                    itemsToCheck[n] = entry[3]
                    itemsToCheckHash[entry[3]] = prop.prop_id
                end
            end
        end
    end

    for _, component in ipairs(currentAppearance.components) do
        local data = componentsHash[component.component_id]
        if data then
            for _, entry in ipairs(data) do
                if component.drawable == entry[1] and component.texture == entry[2] then
                    n = n + 1
                    itemsToCheck[n] = entry[3]
                    itemsToCheckHash[entry[3]] = component.component_id
                end
            end
        end
    end

    if n == 0 then return end

    local items = lib.callback.await('flake_wearables:CheckForItems', false, itemsToCheck)
    local itemsToRegister = {}
    local registerCount = 0

    if items then
        for _, item in ipairs(items) do
            if itemsToCheckHash[item] then
                itemsToCheckHash[item] = nil
                registerCount = registerCount + 1
                itemsToRegister[registerCount] = item
            end
        end
    end

    if next(itemsToCheckHash) then
        for item, idx in pairs(itemsToCheckHash) do
            forceRemoveWearable(item, idx)
        end
        lib.notify({
            type = 'error',
            description = 'You tried to equip a wearable that you don\'t have in your inventory'
        })
    end

    if registerCount > 0 then
        local all_wearables = LocalPlayer.state.wearables or {}
        local count = #all_wearables

        for _, new_item in ipairs(itemsToRegister) do
            local found = false
            for _, worn in ipairs(all_wearables) do
                if worn == new_item then found = true; break end
            end
            if not found then
                count = count + 1
                all_wearables[count] = new_item
            end
        end

        LocalPlayer.state:set('wearables', all_wearables, true)
    end
end

lib.onCache('ped', function(ped)
    local new_ped_model = appearance:getPedModel(ped)
    local old_ped_model = appearance:getPedModel(cache.ped)
    currentSex = new_ped_model == 'mp_f_freemode_01' and 'female' or 'male'
    if new_ped_model == old_ped_model then return end
    processWearablesConfiguration()
end)

RegisterNetEvent('flake_wearables:ToggleWearable', function(item)
    local itemCfg = globalWearableConfig?[item]?[currentSex]
    local id = globalWearableConfig?[item].component_id or globalWearableConfig?[item].prop_id

    if not itemCfg then
        return lib.notify({ type = 'error', description = 'You can\'t use this wearable' })
    end

    local currentAppearance = appearance:getPedAppearance(cache.ped)
    local hasItemOn, foundIdx = false, nil

    if globalWearableConfig?[item].prop_id then
        foundIdx = findItemInTable(currentAppearance.props, { 'prop_id', id })
        if foundIdx
            and currentAppearance.props[foundIdx].drawable == itemCfg.drawable
            and currentAppearance.props[foundIdx].texture  == itemCfg.texture then
            hasItemOn = true
        end
    elseif globalWearableConfig?[item].component_id then
        local comp = currentAppearance.components[id + 1]
        if comp.drawable == itemCfg.drawable and comp.texture == itemCfg.texture then
            hasItemOn = true
        end
    end

    local completed = lib.progressCircle({
        duration     = Config.Wearables.PuttingOnTime,
        position     = 'bottom',
        label        = hasItemOn and 'Removing Wearable' or 'Putting on Wearable',
        useWhileDead = false,
        canCancel    = true,
        disable      = { combat = true },
        anim         = { dict = 'clothingtie', clip = 'try_tie_positive_a' }
    })

    if completed then
        hasItemOn = not hasItemOn
        if globalWearableConfig?[item].prop_id then
            if hasItemOn then
                currentAppearance.props[foundIdx] = { drawable = itemCfg.drawable, prop_id = id, texture = itemCfg.texture }
                saved_wearables.props[id] = item
            else
                currentAppearance.props[foundIdx] = { drawable = -1, prop_id = id, texture = 0 }
                saved_wearables.props[id] = nil
            end
        elseif globalWearableConfig?[item].component_id then
            local compIndex = id + 1
            if hasItemOn then
                currentAppearance.components[compIndex] = { drawable = itemCfg.drawable, component_id = id, texture = itemCfg.texture }
                saved_wearables.components[id] = item
            else
                currentAppearance.components[compIndex] = { drawable = 0, component_id = id, texture = 0 }
                saved_wearables.components[id] = nil
            end
        end

        appearance:setPedAppearance(cache.ped, currentAppearance)

        local all_wearables = getValuesInTable(saved_wearables.props) or {}
        local component_wearables = getValuesInTable(saved_wearables.components)
        if component_wearables then
            local count = #all_wearables
            for _, v in ipairs(component_wearables) do
                count = count + 1
                all_wearables[count] = v
            end
        end

        LocalPlayer.state:set('wearables', all_wearables, true)
    end
end)

AddEventHandler('esx:removeInventoryItem', function(item, count)
    if not globalWearableConfig[item] then return end

    local id = globalWearableConfig?[item].component_id or globalWearableConfig?[item].prop_id

    if count <= 0 then
        local wearingItem = false
        local all_wearables = LocalPlayer.state.wearables
        if all_wearables == nil then return end

        for k, v in ipairs(all_wearables) do
            if v == item then
                wearingItem = true
                remove(all_wearables, k)
                break
            end
        end

        if wearingItem then
            local currentAppearance = appearance:getPedAppearance(cache.ped)
            if globalWearableConfig?[item].prop_id then
                local idx = findItemInTable(currentAppearance.props, { 'prop_id', id })
                currentAppearance.props[idx] = { drawable = -1, texture = 0, prop_id = id }
                saved_wearables.props[id] = nil
            elseif globalWearableConfig?[item].component_id then
                currentAppearance.components[id + 1] = { drawable = 0, texture = 0, component_id = id }
                saved_wearables.components[id] = nil
            end

            appearance:setPedAppearance(cache.ped, currentAppearance)
            LocalPlayer.state:set('wearables', all_wearables, true)
        end
    end
end)

local function isPlayerHandsUp(ped)
    if not ped or not DoesEntityExist(ped) then return false end

    if IsEntityPlayingAnim(ped, Config.Wearables.HandsUpAnimDict, Config.Wearables.HandsUpAnimName, 3) then
        return true
    end

    local handsUpAnims = {
        { dict = 'random@mugging3',                         anim = 'handsup_standing_base' },
        { dict = 'missminuteman_1ig_2',                     anim = 'handsup_base' },
        { dict = 'mp_am_hold_up',                           anim = 'handsup_base' },
        { dict = 'anim@mp_player_intuppersurrender',        anim = 'idle' },
        { dict = 'random@arrests',                          anim = 'idle_2_hands_up' },
        { dict = 'random@arrests@busted',                   anim = 'idle_a' },
        { dict = 'anim@heists@ornate_bank@hostages@ped_c@', anim = 'flinch_loop' },
        { dict = 'anim@heists@ornate_bank@hostages@ped_d@', anim = 'flinch_loop' },
    }

    for _, animData in ipairs(handsUpAnims) do
        if IsEntityPlayingAnim(ped, animData.dict, animData.anim, 3) then
            return true
        end
    end

    if not IsPedRagdoll(ped) then
        local headCoords = GetPedBoneCoords(ped, 31086, 0.0, 0.0, 0.0)
        local leftHand   = GetPedBoneCoords(ped, 18905, 0.0, 0.0, 0.0)
        local rightHand  = GetPedBoneCoords(ped, 57005, 0.0, 0.0, 0.0)
        if leftHand.z > headCoords.z and rightHand.z > headCoords.z then
            return true
        end
    end

    return false
end

-- Server sends which specific item was chosen and what category it belongs to
RegisterNetEvent('flake_wearables:TryToSnatch', function(item, t_source, category)
    if not item then
        return lib.notify({
            type = 'error',
            description = 'That player doesn\'t have any wearables you can take'
        })
    end

    if LocalPlayer.state.dead then return end

    exports.ox_target:disableTargeting(true)
    Wait(100)

    local success = lib.skillCheck({'easy', 'easy', 'medium'}, {'e'})

    exports.ox_target:disableTargeting(false)

    if not success then
        lib.notify({ type = 'error', description = 'You failed to snatch the wearable' })
        return
    end

    if LocalPlayer.state.dead then return end

    local catInfo    = Config.Wearables.CategoryLabels[category]
    local snatchLabel = catInfo and catInfo.snatchLabel or 'Snatching wearable...'

    if lib.progressBar({
        duration     = Config.Wearables.StealingTime,
        label        = snatchLabel,
        useWhileDead = false,
        canCancel    = true,
        disable      = { car = true, move = true, combat = true }
    }) then
        if LocalPlayer.state.dead then return end
        TriggerServerEvent('flake_wearables:SnatchItem', t_source, item)
    else
        lib.notify({ type = 'error', description = 'You cancelled the action' })
    end
end)

RegisterNetEvent('flake_wearables:ForceRemoveWearable', function(item)
    local itemCfg = globalWearableConfig?[item]?[currentSex]
    local id = globalWearableConfig?[item].component_id or globalWearableConfig?[item].prop_id

    if not itemCfg then return end

    local currentAppearance = appearance:getPedAppearance(cache.ped)

    if globalWearableConfig?[item].prop_id then
        local foundIdx = findItemInTable(currentAppearance.props, { 'prop_id', id })
        if foundIdx then
            currentAppearance.props[foundIdx] = { drawable = -1, prop_id = id, texture = 0 }
            saved_wearables.props[id] = nil
        end
    elseif globalWearableConfig?[item].component_id then
        currentAppearance.components[id + 1] = { drawable = 0, component_id = id, texture = 0 }
        saved_wearables.components[id] = nil
    end

    appearance:setPedAppearance(cache.ped, currentAppearance)

    local all_wearables = LocalPlayer.state.wearables
    if all_wearables then
        for k, v in ipairs(all_wearables) do
            if v == item then
                remove(all_wearables, k)
                break
            end
        end
        LocalPlayer.state:set('wearables', all_wearables, true)
    end
end)

AddEventHandler('esx:onPlayerDeath', function()
    lib.hideMenu()
end)

-- Main init thread
CreateThread(function()
    Wait(1000)
    globalWearableConfig = mergeTables(Config.Wearables.Presets)

    -- Build reverse lookup: item name → category name
    for itemName, itemData in pairs(globalWearableConfig) do
        local cid = itemData.component_id
        local pid = itemData.prop_id
        for category, catData in pairs(Config.Wearables.PresetIds) do
            if (catData.component_id and catData.component_id == cid) or
               (catData.prop_id and catData.prop_id == pid) then
                itemToCategory[itemName] = category
                break
            end
        end
    end

    processWearablesConfiguration()
    processSkinConfiguration()

    exports['ox_inventory']:displayMetadata('chain', 'Chain')
    exports['ox_inventory']:displayMetadata('watch', 'Watch')
    exports['ox_inventory']:displayMetadata('glasses', 'Glasses')
    exports['ox_inventory']:displayMetadata('bag', 'Bag')
end)

-- ox_inventory item use
RegisterNetEvent('ox_inventory:itemUsed', function(item)
    if globalWearableConfig[item] then
        TriggerServerEvent('flake_wearables:UseWearableItem', item)
    end
end)

AddEventHandler('ox_inventory:usedItem', function(name, slot, data)
    if globalWearableConfig[name] then
        TriggerServerEvent('flake_wearables:UseWearableItem', name)
    end
end)

-- Build one ox_target option per category.
-- Each option only appears when the target has at least one snatchable item from that category.
CreateThread(function()
    Wait(1500)

    local options = {}

    for category, catInfo in pairs(Config.Wearables.CategoryLabels) do
        local cat = category -- explicit capture for closure
        options[#options + 1] = {
            name     = 'steal_wearable_' .. cat:lower(),
            icon     = catInfo.icon,
            label    = catInfo.label,
            distance = 2.0,
            canInteract = function(entity)
                if entity == cache.ped then return false end

                if Config.Wearables.RequireHandsUpOrDead then
                    local isDead = IsEntityDead(entity) or IsPedDeadOrDying(entity, true)
                    if not isDead and not isPlayerHandsUp(entity) then
                        return false
                    end
                end

                local playerIdx = NetworkGetPlayerIndexFromPed(entity)
                if playerIdx == -1 then return false end

                local wearables = Player(playerIdx).state.wearables
                if not wearables then return false end

                for _, item in ipairs(wearables) do
                    if itemToCategory[item] == cat and not Config.Wearables.UnsnatchableItems[item] then
                        return true
                    end
                end

                return false
            end,
            onSelect = function(data)
                local targetId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.entity))
                TriggerServerEvent('flake_wearables:RequestSnatch', targetId, cat)
            end
        }
    end

    exports.ox_target:addGlobalPlayer(options)
end)

RegisterNetEvent('KlGjpdDHLh-basics:WeatherSync', function(boolean)
    if boolean then return end

    processSkinConfiguration()
    Wait(500)

    local all_wearables = lib.callback.await('flake_wearables:GetWearables', false)

    if all_wearables then
        local p_appearance = appearance:getPedAppearance(cache.ped)

        for _, item in ipairs(all_wearables) do
            local id          = globalWearableConfig[item].component_id or globalWearableConfig[item].prop_id
            local current_cfg = globalWearableConfig[item][currentSex]

            if globalWearableConfig[item].component_id then
                p_appearance.components[id + 1] = { drawable = current_cfg.drawable, component_id = id, texture = current_cfg.texture or 0 }
            elseif globalWearableConfig[item].prop_id then
                p_appearance.props[id] = { drawable = current_cfg.drawable, prop_id = id, texture = current_cfg.texture or 0 }
            end
        end

        appearance:setPedAppearance(cache.ped, p_appearance)
    end
end)

AddEventHandler('illenium-appearance:UpdatedSkin', processSkinConfiguration)
