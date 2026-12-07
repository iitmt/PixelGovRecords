Bridge = {}

local function Exists(res)
    local s = GetResourceState(res)
    return s ~= 'missing' and s ~= 'unknown'
end

local fw = Config.Framework
if fw == 'auto' then
    if Exists('qbx_core') then fw = 'qbx'
    elseif Exists('qb-core') then fw = 'qb'
    elseif Exists('es_extended') then fw = 'esx'
    end
end
Bridge.Framework = fw

local inv = Config.Inventory
if inv == 'auto' then inv = Exists('ox_inventory') and 'ox_inventory' or 'framework' end
Bridge.Inventory = inv

local QB, ESX
if fw == 'qb' then
    QB = exports['qb-core']:GetCoreObject()
elseif fw == 'esx' then
    ESX = exports['es_extended']:getSharedObject()
end

local function QBPlayer(src)
    if fw == 'qbx' then return exports.qbx_core:GetPlayer(src) end
    return QB and QB.Functions.GetPlayer(src)
end

local function ESXPlayer(src)
    return ESX and ESX.GetPlayerFromId(src)
end

function Bridge.IsLoaded(src)
    if fw == 'esx' then return ESXPlayer(src) ~= nil end
    return QBPlayer(src) ~= nil
end

function Bridge.GetIdentifier(src)
    if fw == 'esx' then
        local x = ESXPlayer(src)
        return x and x.identifier
    end
    local p = QBPlayer(src)
    return p and p.PlayerData.citizenid
end

function Bridge.GetCharacter(src)
    if fw == 'esx' then
        local x = ESXPlayer(src)
        if not x then return nil end
        local first, last = x.get('firstName') or '', x.get('lastName') or ''
        return {
            name = first ~= '' and (first .. ' ' .. last) or x.getName(),
            birthdate = x.get('dateofbirth'),
            gender = (x.get('sex') == 'f' or x.get('sex') == 'F') and 1 or 0,
            phone = x.get('phone_number'),
            blood = x.getMeta and x.getMeta('bloodtype') or nil,
        }
    end
    local p = QBPlayer(src)
    if not p then return nil end
    local c = p.PlayerData.charinfo or {}
    return {
        name = (c.firstname or '') .. ' ' .. (c.lastname or ''),
        birthdate = c.birthdate,
        gender = tonumber(c.gender) or 0,
        phone = c.phone,
        blood = p.PlayerData.metadata and p.PlayerData.metadata.bloodtype,
    }
end

function Bridge.GetJob(src)
    if fw == 'esx' then
        local x = ESXPlayer(src)
        if not x then return nil end
        local name, onduty = x.job.name, true
        if Config.ESX.DutyMode == 'prefix' and name:sub(1, #Config.ESX.OffDutyPrefix) == Config.ESX.OffDutyPrefix then
            name = name:sub(#Config.ESX.OffDutyPrefix + 1)
            onduty = false
        end
        return { name = name, grade = tonumber(x.job.grade) or 0, onduty = onduty, isboss = x.job.grade_name == 'boss' }
    end
    local p = QBPlayer(src)
    if not p then return nil end
    local j = p.PlayerData.job or {}
    local g = j.grade or {}
    return { name = j.name, grade = tonumber(g.level) or 0, onduty = j.onduty == true, isboss = j.isboss == true or g.isboss == true }
end

function Bridge.RegisterUsable(item, cb)
    if fw == 'qb' then
        QB.Functions.CreateUseableItem(item, function(src, data) cb(src, data and data.slot) end)
    elseif fw == 'qbx' then
        exports.qbx_core:CreateUseableItem(item, function(src, data) cb(src, data and data.slot) end)
    elseif fw == 'esx' then
        ESX.RegisterUsableItem(item, function(src, _, data) cb(src, type(data) == 'table' and data.slot or nil) end)
    end
end

-- Returns name, metadata of an item in a slot
function Bridge.GetSlot(src, slot)
    slot = tonumber(slot)
    if not slot then return nil end
    if inv == 'ox_inventory' then
        local item = exports.ox_inventory:GetSlot(src, slot)
        if not item then return nil end
        return item.name, item.metadata or {}
    end
    if fw == 'esx' then return nil end
    local p = QBPlayer(src)
    local item = p and p.PlayerData.items and p.PlayerData.items[slot]
    if not item then return nil end
    return item.name, item.info or {}
end

function Bridge.SetSlotMetadata(src, slot, meta)
    slot = tonumber(slot)
    if inv == 'ox_inventory' then
        exports.ox_inventory:SetMetadata(src, slot, meta)
        return true
    end
    if fw == 'esx' then return false end
    local p = QBPlayer(src)
    if not p then return false end
    local items = p.PlayerData.items
    if not items or not items[slot] then return false end
    items[slot].info = meta
    p.Functions.SetInventory(items)
    return true
end

function Bridge.AddItem(src, item, meta)
    if inv == 'ox_inventory' then
        if not exports.ox_inventory:CanCarryItem(src, item, 1, meta) then return false end
        return exports.ox_inventory:AddItem(src, item, 1, meta) == true
    end
    if fw == 'esx' then return false end
    local p = QBPlayer(src)
    if not p then return false end
    local ok = p.Functions.AddItem(item, 1, false, meta)
    if ok and QB then TriggerClientEvent('inventory:client:ItemBox', src, QB.Shared.Items[item], 'add', 1) end
    return ok
end

function Bridge.Notify(src, msg, nType)
    if fw == 'esx' then
        TriggerClientEvent('esx:showNotification', src, msg)
    elseif fw == 'qbx' then
        TriggerClientEvent('ox_lib:notify', src, { description = msg, type = nType == 'error' and 'error' or (nType == 'success' and 'success' or 'inform') })
    else
        TriggerClientEvent('QBCore:Notify', src, msg, nType or 'primary', 4000)
    end
end

function Bridge.GetPlayers()
    local list = {}
    if fw == 'esx' then
        for _, x in pairs(ESX.GetExtendedPlayers()) do list[#list + 1] = x.source end
    elseif fw == 'qbx' then
        for src in pairs(exports.qbx_core:GetQBPlayers()) do list[#list + 1] = src end
    elseif QB then
        for src in pairs(QB.Functions.GetQBPlayers()) do list[#list + 1] = src end
    end
    return list
end

function Bridge.ClosestPlayer(src, maxDist)
    local mine = GetEntityCoords(GetPlayerPed(src))
    local best, bestDist
    for _, other in ipairs(Bridge.GetPlayers()) do
        if other ~= src then
            local d = #(GetEntityCoords(GetPlayerPed(other)) - mine)
            if d <= maxDist and (not bestDist or d < bestDist) then
                best, bestDist = other, d
            end
        end
    end
    return best
end

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    print(('^2[PixelGovRecords] Framework: %s | Inventory: %s^0'):format(tostring(fw), tostring(inv)))
    if fw == 'esx' and inv ~= 'ox_inventory' then
        print('^3[PixelGovRecords] ESX needs ox_inventory to store document data on items^0')
    end
end)
