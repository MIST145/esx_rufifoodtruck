fx_version 'cerulean'
game 'gta5'
lua54 'yes'
description 'mist_cook by mist_goat'

dependencies {
    '/onesync',
    'es_extended',
    'oxmysql',
    'ox_lib',
    'ox_target',
    'esx_status'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared.lua',
    'menu_shared.lua'
}

client_scripts {
    'trucks.lua',
    'client.lua',
    'editor.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'menu_server.lua',
    'server.lua',
    'editor_server.lua'
}

data_file 'VEHICLE_METADATA_FILE' 'common/vehicles.meta'
data_file 'VEHICLE_VARIATION_FILE' 'common/carvariations.meta'
