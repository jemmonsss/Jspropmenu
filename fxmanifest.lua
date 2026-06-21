fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'J_emmons_07 | MTLCITY'
description 'An Advanced Prop menu'
version '1.0.0'

shared_script {
    'config.lua',
}

server_script {
    'server/version.lua',
}

client_script {
    'client.lua',
}

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/script.js'
}

escrow_ignore {
    'config.lua',
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'version.lua'
}
