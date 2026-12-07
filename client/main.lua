local Pending = {}
local ReqId = 0
local IsOpen = false

local function ServerCall(name, data, cb)
    ReqId = ReqId + 1
    local id = ReqId
    Pending[id] = cb
    TriggerServerEvent('PixelGovRecords:server:cb', name, id, data or {})
    SetTimeout(10000, function()
        if Pending[id] then
            Pending[id] = nil
            cb({ ok = false })
        end
    end)
end

RegisterNetEvent('PixelGovRecords:client:cb', function(id, res)
    local cb = Pending[id]
    if cb then
        Pending[id] = nil
        cb(res or { ok = false })
    end
end)

local function Setup()
    return {
        documents = Config.Documents,
        strings = Config.Strings[Config.Locale] or Config.Strings.en,
        locale = Config.Locale,
        archive = Config.Features.Archive and Config.Features.ArchiveViewer,
    }
end

local function Show(action, payload)
    IsOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = action, setup = Setup(), payload = payload })
end

RegisterNetEvent('PixelGovRecords:client:open', function(payload)
    Show('open', payload)
end)

RegisterNetEvent('PixelGovRecords:client:archive', function()
    Show('archive')
end)

for _, name in ipairs({ 'save', 'autofill', 'copy', 'archiveSearch', 'archiveOpen' }) do
    RegisterNUICallback(name, function(data, cb)
        ServerCall(name, data, cb)
    end)
end

RegisterNUICallback('close', function(_, cb)
    IsOpen = false
    SetNuiFocus(false, false)
    cb('ok')
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and IsOpen then SetNuiFocus(false, false) end
end)
