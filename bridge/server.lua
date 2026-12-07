Bridge = {}

local QB = exports['qb-core']:GetCoreObject()
local inv = GetResourceState('ox_inventory') ~= 'missing' and 'ox_inventory' or 'qb'
Bridge.Inventory = inv

local function QBPlayer(src)
    return QB.Functions.GetPlayer(src)
end

function Bridge.IsLoaded(src)
    return QBPlayer(src) ~= nil
end

function Bridge.GetIdentifier(src)
    local p = QBPlayer(src)
    return p and p.PlayerData.citizenid
end

function Bridge.GetCharacter(src)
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
    local p = QBPlayer(src)
    if not p then return nil end
    local j = p.PlayerData.job or {}
    local g = j.grade or {}
    return { name = j.name, grade = tonumber(g.level) or 0, onduty = j.onduty == true, isboss = j.isboss == true or g.isboss == true }
end

function Bridge.RegisterUsable(item, cb)
    QB.Functions.CreateUseableItem(item, function(src, data) cb(src, data and data.slot) end)
end

function Bridge.GetSlot(src, slot)
    slot = tonumber(slot)
    if not slot then return nil end
    if inv == 'ox_inventory' then
        local item = exports.ox_inventory:GetSlot(src, slot)
        if not item then return nil end
        return item.name, item.metadata or {}
    end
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
    local p = QBPlayer(src)
    if not p then return false end
    local ok = p.Functions.AddItem(item, 1, false, meta)
    if ok then TriggerClientEvent('inventory:client:ItemBox', src, QB.Shared.Items[item], 'add', 1) end
    return ok
end

function Bridge.Notify(src, msg, nType)
    TriggerClientEvent('QBCore:Notify', src, msg, nType or 'primary', 4000)
end

function Bridge.GetPlayers()
    local list = {}
    for src in pairs(QB.Functions.GetQBPlayers()) do list[#list + 1] = src end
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
