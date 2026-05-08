Config = {}

Config.Wearables = {
    StealingTime = 5000,
    PuttingOnTime = 3500,

    RequireHandsUpOrDead = true,

    HandsUpAnimDict = 'random@mugging3',
    HandsUpAnimName = 'handsup_standing_base',
}

Config.Wearables.Presets = {}

-- Maps each category to its GTA component_id or prop_id
Config.Wearables.PresetIds = {
    ['Bag']     = { component_id = 5 },
    ['BProof']  = { component_id = 9 },
    ['Chains']  = { component_id = 7 },
    ['Decals']  = { component_id = 10 },
    ['TShirt']  = { component_id = 8 },
    ['Watches'] = { prop_id = 6 },
    ['Glasses'] = { prop_id = 1 },
}

-- Display info for each category used in ox_target labels and progress bars
Config.Wearables.CategoryLabels = {
    ['Chains']  = { label = 'Take Chain',   icon = 'fas fa-gem',          snatchLabel = 'Snatching chain...' },
    ['Watches'] = { label = 'Take Watch',   icon = 'fas fa-clock',        snatchLabel = 'Snatching watch...' },
    ['Bag']     = { label = 'Take Bag',     icon = 'fas fa-bag-shopping', snatchLabel = 'Snatching bag...' },
    ['Glasses'] = { label = 'Take Glasses', icon = 'fas fa-glasses',      snatchLabel = 'Snatching glasses...' },
    ['BProof']  = { label = 'Take Vest',    icon = 'fas fa-shield',       snatchLabel = 'Snatching vest...' },
    ['Decals']  = { label = 'Take Decal',   icon = 'fas fa-spray-can',    snatchLabel = 'Snatching decal...' },
    ['TShirt']  = { label = 'Take Shirt',   icon = 'fas fa-shirt',        snatchLabel = 'Snatching shirt...' },
}

-- Items set to true cannot be snatched from players
Config.Wearables.UnsnatchableItems = {
    ['chain_vino']              = false,
    ['chain_freedom2']          = true,
    ['chain_as']                = true,
    ['chain_yktv']              = true,
    ['chain_heart']             = true,
    ['chain_purpheart']         = true,
    ['chain_peng']              = true,
    ['chain_mercury']           = true,
    ['chain_mercurygold']       = true,
    ['chain_mercuryredwhite']   = true,
    ['chain_mercuryblackwhite'] = true,
    ['chain_mercurygreen']      = true,
    ['chain_mercurypink']       = true,
    ['chain_mercuryred']        = true,
    ['chain_mercurygb']         = true,
    ['chain_mercuryplanet']     = true,
    ['chain_mercuryblue']       = true,
    ['chain_mercurysilver']     = true,
    ['chain_mercurypurpblue']   = true,
    ['chain_mercuryorange']     = true,
    ['chain_mercurynye']        = true,
    ['chain_vis']               = true,
    ['chain_gunna']             = true,
    ['chain_crip']              = true,
    ['chain_glitch']            = true,
    ['chain_glitch2']           = true,
    ['chain_crip2']             = true,
    ['chain_crip3']             = true,

    ['watch_rolex']  = true,
    ['watch_luxury'] = true,
}
