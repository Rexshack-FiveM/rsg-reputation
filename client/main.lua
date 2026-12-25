local labels = LocaleTable()
local isOpen = false

local function notify(msg, kind, icon) exports['rsg-core']:Notify({ description = msg, type = kind, icon = icon }) end

---------------------------------------------------------------- screen
-- Keeps push-to-talk working while the screen has the mouse: the game ignores every other control meanwhile.
local function holdControls()
    CreateThread(function()
        while isOpen do
            DisableAllControlActions(0)
            EnableControlAction(0, 249, true) -- push to talk
            Wait(0)
        end
    end)
end

local function close()
    if not isOpen then return end
    isOpen = false
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'hide' })
end

local function open()
    if isOpen then return end
    local res = Callback.await('open')
    if not res or not res.ok then
        notify(L(res and res.err or 'err_generic'), 'error')
        return
    end
    isOpen = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(true)
    holdControls()
    SendNUIMessage({ action = 'show', labels = labels, tracks = res.tracks, perks = res.perks, history = res.history, name = res.name })
end

RegisterNUICallback('close', function(_, cb) close() cb({}) end)
RegisterNUICallback('board', function(data, cb)
    if not isOpen then return cb({ ok = false, err = 'err_generic' }) end
    cb(Callback.await('board', data and data.track) or { ok = false, err = 'err_generic' })
end)

if Config.Command then
    RegisterCommand(Config.Command, function() if isOpen then close() elseif not IsNuiFocused() then open() end end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.Command, L('cmd_open'))
end
if Config.OpenKey then
    RegisterKeyMapping(Config.Command or 'reputation', L('cmd_open'), 'keyboard', Config.OpenKey)
end

---------------------------------------------------------------- commend
local function commend(serverId)
    local res = Callback.await('commend', serverId)
    if not res or not res.ok then notify(L(res and res.err or 'err_generic'), 'error') end
end

RegisterCommand('commend', function(_, args)
    if not Config.Commend.enabled then return end
    local id = math.tointeger(tonumber(args[1]))
    if not id then return notify(L('commend_usage'), 'warn') end
    commend(id)
end, false)
TriggerEvent('chat:addSuggestion', '/commend', L('cmd_commend'), { { name = 'id', help = L('cmd_commend_id') } })

local function useTarget() return Config.UseTarget and Config.Commend.enabled and GetResourceState('rsg-target') == 'started' end
local registered = false

local function registerTarget()
    if registered or not useTarget() then return end
    registered = true
    exports['rsg-target']:addGlobalPlayer({
        { name = 'rep_commend', label = L('target_commend'), icon = 'fa-solid fa-thumbs-up', distance = Config.Commend.distance,
          onSelect = function(data)
              local ped = data and data.entity
              if not ped or not IsPedAPlayer(ped) then return end
              local idx = NetworkGetPlayerIndexFromPed(ped)
              if idx and idx ~= -1 then commend(GetPlayerServerId(idx)) end
          end },
    })
end

AddEventHandler('onClientResourceStart', function(res) if res == 'rsg-target' then registered = false registerTarget() end end)
CreateThread(function()
    local waited = 0
    while GetResourceState('rsg-target') ~= 'started' and waited < 100 do Wait(100) waited = waited + 1 end
    registerTarget()
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if isOpen then SetNuiFocusKeepInput(false) SetNuiFocus(false, false) end
end)
