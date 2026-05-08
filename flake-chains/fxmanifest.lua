shared_script '@xeroshieldv3/init.lua'
fx_version 'cerulean'
game 'gta5'

author 'Flake Development'
description 'Chains system'
version '1.0.0'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'shared.lua'
}

client_scripts {
    'client/main.lua',
    'chains/*.lua'
}

server_script 'server/main.lua'

dependencies {
    'ox_lib',
    'ox_inventory',
    'illenium-appearance'
}

escrow_ignore {
    'chains/*.lua',
    'config.lua',
    'shared.lua'
}