fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'PixelGovRecords'
author 'Pixel RP'
description 'Government paper records for every job: medical, DOJ, police (QB / QBX / ESX)'
version '1.0.0'

ui_page 'html/index.html'

shared_scripts {
    'config/main.lua',
    'config/documents.lua',
}

client_script 'client/main.lua'

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server.lua',
    'server/main.lua',
}

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'html/img/*.png',
    'html/vendor/**/*',
}

dependency 'oxmysql'

escrow_ignore {
    'config/*.lua',
    'bridge/*.lua',
}
