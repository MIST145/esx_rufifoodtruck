fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'esx_rufifoodtruck'
description 'Rufi FoodTruck V2 Multi-Model - ESX Legacy, ox_lib and oxmysql'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client/ui.lua',
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

files {
    'common/carvariations.meta',
    'common/vehicles.meta'
}

data_file 'VEHICLE_METADATA_FILE' 'common/vehicles.meta'
data_file 'VEHICLE_VARIATION_FILE' 'common/carvariations.meta'

dependencies {
    'es_extended',
    'ox_lib',
    'oxmysql',
    'esx_status'
}
