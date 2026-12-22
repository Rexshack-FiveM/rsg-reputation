fx_version 'cerulean'
game 'gta5'
name 'rsg-reputation'
author 'RexShack'
version '1.2.10'
repository 'https://github.com/Rexshack-FiveM/rsg-reputation'
description 'RSG player reputation for FiveM for GTA V Enhanced: standing tracks with levels and perks, commendations, decay, leaderboard and an API for other resources'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua' }
client_script 'client/main.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core', 'oxmysql' }
