Config = {}

Config.Chains = {
    StealingTime = 5000,
    PuttingOnTime = 3500,

    -- Require target to have hands up or be dead to steal jewelry
    -- Set to false to allow stealing anytime (easier but less realistic)
    -- Set to true for realistic roleplay (target must have hands up or be dead)
    RequireHandsUpOrDead = true,  -- Changed to false for easier testing

    -- Hands up animation dictionary and name (customize based on your server's hands up system)
    HandsUpAnimDict = 'random@mugging3',
    HandsUpAnimName = 'handsup_standing_base',
}

Config.Chains.Presets = {}

Config.Chains.PresetIds = {
    ['Bag'] = { component_id = 5 },
    ['BProof'] = { component_id = 9 },
    ['Chains'] = { component_id = 7 },
    ['Decals'] = { component_id = 10 },
    ['TShirt'] = { component_id = 8 },
    ['Watches'] = { prop_id = 6 }, -- Watches use prop_id 6
}

-- List of jewelry items that cannot be stolen from players
-- Add any premium or special jewelry items here
Config.Chains.UnsnatchableChains = {
    ['chain_vino'] = false,
    ['chain_freedom2'] = true,
    ['chain_as'] = true,
    ['chain_yktv'] = true,
    ['chain_heart'] = true,
    ['chain_purpheart'] = true,
    ['chain_peng'] = true,
    ['chain_mercury'] = true,
    ['chain_mercurygold'] = true,
    ['chain_mercuryredwhite'] = true,
    ['chain_mercuryblackwhite'] = true,
    ['chain_mercurygreen'] = true,
    ['chain_mercurypink'] = true,
    ['chain_mercuryred'] = true,
    ['chain_mercurygb'] = true,
    ['chain_mercuryplanet'] = true,
    ['chain_mercuryblue'] = true,
    ['chain_mercurysilver'] = true,
    ['chain_mercurypurpblue'] = true,
    ['chain_mercuryorange'] = true,
    ['chain_mercurynye'] = true,
    ['chain_vis'] = true,
    ['chain_gunna'] = true,
    ['chain_crip'] = true,
    ['chain_glitch'] = true,
    ['chain_glitch2'] = true,
    ['chain_crip2'] = true,
    ['chain_crip3'] = true,

    -- Example unsnatchable watches (add your premium watches here)
    ['watch_rolex'] = true,
    ['watch_luxury'] = true,
}