local Callbacks = {}
local ItemToDoc = {}
local S = Config.Strings[Config.Locale] or Config.Strings.en

local function Callback(name, fn) Callbacks[name] = fn end

local function Res(ok, msg, extra)
    local r = extra or {}
    r.ok = ok
    r.msg = msg
    return r
end

local function Clean(v, max)
    v = tostring(v or ''):gsub('[<>]', ''):gsub('^%s+', ''):gsub('%s+$', '')
    if #v > (max or 200) then v = v:sub(1, max or 200) end
    return v
end

for key, doc in pairs(Config.Documents) do
    ItemToDoc[doc.item] = key
end

local function JobAllowed(src, doc)
    local job = Bridge.GetJob(src)
    if not job then return false, job end
    local minGrade = doc.jobs[job.name]
    if minGrade == nil then return false, job end
    if Config.RequireDuty and not job.onduty then return false, job end
    return job.grade >= minGrade, job
end

local function HeaderFor(doc, jobName)
    return doc.headers[jobName] or doc.headers.default
end

local function CanEdit(src, doc, meta)
    local allowed, job = JobAllowed(src, doc)
    if not allowed then return false, 'no_permission' end
    if meta.copy then return false, 'readonly' end
    if not meta.number then return true end
    if Config.LockMode == 'none' then return false, 'locked' end
    if Config.LockMode == 'author' and meta.author_id ~= Bridge.GetIdentifier(src) and not job.isboss then
        return false, 'locked'
    end
    return true
end

local function CanView(src, doc)
    if doc.viewers == 'anyone' then return true end
    return (JobAllowed(src, doc))
end

local function FieldList(doc)
    local list = {}
    for _, section in ipairs(doc.fields) do
        for _, f in ipairs(section.fields) do list[#list + 1] = f end
    end
    return list
end

local function Sanitize(doc, input)
    local out, subject, citizen = {}, '', ''
    for _, f in ipairs(FieldList(doc)) do
        local raw = input[f.id]
        local val
        if f.type == 'number' then
            local n = tonumber(raw)
            if n then
                n = math.floor(n)
                if n < 0 then n = 0 end
                if f.max and n > f.max then n = f.max end
                val = tostring(n)
            else
                val = ''
            end
        elseif f.type == 'select' then
            val = ''
            for _, opt in ipairs(f.options or {}) do
                if opt == raw then val = opt break end
            end
        elseif f.type == 'date' then
            val = tostring(raw or ''):match('^%d%d%d%d%-%d%d%-%d%d$') or ''
        else
            val = Clean(raw, f.max or (f.type == 'textarea' and 500 or 80))
        end
        if f.required and val == '' then return nil, f.id end
        out[f.id] = val
        if f.subject then subject = val end
        if f.citizen then citizen = val end
    end
    return out, nil, subject, citizen
end

local function NewNumber(doc)
    return ('%s-%s%03d'):format(doc.numberPrefix or 'REC', os.date('%y%m%d'), math.random(0, 999))
end

local function Archive(docKey, meta, subject, citizen)
    if not Config.Features.Archive then return end
    MySQL.query(([[
        INSERT INTO `%s` (number, doc, citizenid, subject, data, author, author_id, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE citizenid = VALUES(citizenid), subject = VALUES(subject), data = VALUES(data),
        author = VALUES(author), updated_at = VALUES(updated_at)
    ]]):format(Config.ArchiveTable), {
        meta.number, docKey, citizen, subject, json.encode(meta), meta.author, meta.author_id, meta.created_at, meta.updated_at,
    })
end

local function Normalize(meta)
    meta = meta or {}
    if meta.fields or not (meta.reportno or meta.caseno) then return meta end
    local fields = {}
    for k, v in pairs(meta) do
        if type(v) ~= 'table' then fields[k] = tostring(v) end
    end
    return {
        fields = fields,
        number = meta.reportno or meta.caseno,
        legacy_date = meta.created,
        author = meta.doctor or meta.officer,
    }
end

local function OpenPayload(src, docKey, meta, slot, opts)
    local doc = Config.Documents[docKey]
    meta = Normalize(meta)
    local canEdit, reason = CanEdit(src, doc, meta)
    if opts and opts.readonly then canEdit, reason = false, 'readonly' end
    local job = Bridge.GetJob(src)
    local char = Bridge.GetCharacter(src) or {}
    return {
        doc = docKey,
        slot = slot,
        meta = meta,
        canEdit = canEdit,
        reason = reason,
        signer = char.name,
        header = meta.header or HeaderFor(doc, job and job.name),
        features = {
            Autofill = Config.Features.Autofill and canEdit,
            GiveCopy = Config.Features.GiveCopy and (JobAllowed(src, doc)) and not meta.copy and not (opts and opts.archive),
        },
    }
end

for docKey, doc in pairs(Config.Documents) do
    Bridge.RegisterUsable(doc.item, function(src, slot)
        local name, meta = Bridge.GetSlot(src, slot)
        if name ~= doc.item then
            return Bridge.Notify(src, S.invalid, 'error')
        end
        if not CanView(src, doc) then
            return Bridge.Notify(src, S.no_permission, 'error')
        end
        TriggerClientEvent('PixelGovRecords:client:open', src, OpenPayload(src, docKey, meta or {}, slot))
    end)
end

Callback('save', function(src, data)
    local slot = tonumber(data.slot)
    local name, meta = Bridge.GetSlot(src, slot)
    local docKey = name and ItemToDoc[name]
    if not docKey then return Res(false, S.invalid) end
    local doc = Config.Documents[docKey]
    meta = Normalize(meta)

    local canEdit, reason = CanEdit(src, doc, meta)
    if not canEdit then return Res(false, S[reason] or S.no_permission) end

    local fields, missing, subject, citizen = Sanitize(doc, type(data.fields) == 'table' and data.fields or {})
    if not fields then return Res(false, S.required, { missing = missing }) end

    local job = Bridge.GetJob(src)
    local char = Bridge.GetCharacter(src) or {}
    local now = os.time()
    local newMeta = {
        fields = fields,
        number = meta.number or NewNumber(doc),
        created_at = meta.created_at or now,
        updated_at = now,
        author = meta.author or char.name,
        author_id = meta.author_id or Bridge.GetIdentifier(src),
        editor = char.name,
        header = meta.header or HeaderFor(doc, job.name),
    }
    if Config.Features.ItemDescription and Bridge.Inventory == 'ox_inventory' then
        newMeta.label = doc.label .. ' #' .. newMeta.number
        newMeta.description = subject ~= '' and subject or nil
    end

    if not Bridge.SetSlotMetadata(src, slot, newMeta) then return Res(false, S.invalid) end
    Archive(docKey, newMeta, subject, citizen)
    return Res(true, S.saved, { meta = newMeta })
end)

Callback('autofill', function(src, data)
    if not Config.Features.Autofill then return Res(false, S.no_permission) end
    local doc = Config.Documents[data.doc]
    if not doc or not (JobAllowed(src, doc)) then return Res(false, S.no_permission) end
    local target = Bridge.ClosestPlayer(src, Config.NearbyDistance)
    if not target then return Res(false, S.no_nearby) end
    local c = Bridge.GetCharacter(target) or {}
    local age
    local y, m, d = tostring(c.birthdate or ''):match('(%d%d%d%d)%-(%d%d)%-(%d%d)')
    if not y then d, m, y = tostring(c.birthdate or ''):match('(%d%d)/(%d%d)/(%d%d%d%d)') end
    if y then
        local now = os.date('*t')
        age = now.year - tonumber(y)
        if now.month < tonumber(m) or (now.month == tonumber(m) and now.day < tonumber(d)) then age = age - 1 end
    end
    return Res(true, S.filled:format(c.name or '?'), {
        values = {
            name = c.name,
            citizenid = Bridge.GetIdentifier(target),
            age = age and tostring(age) or '',
            dob = c.birthdate,
            gender = c.gender == 1 and 'Female' or 'Male',
            blood = c.blood,
            phone = c.phone,
        },
    })
end)

Callback('copy', function(src, data)
    if not Config.Features.GiveCopy then return Res(false, S.no_permission) end
    local slot = tonumber(data.slot)
    local name, meta = Bridge.GetSlot(src, slot)
    local docKey = name and ItemToDoc[name]
    if not docKey then return Res(false, S.invalid) end
    local doc = Config.Documents[docKey]
    if not (JobAllowed(src, doc)) then return Res(false, S.no_permission) end
    meta = Normalize(meta)
    if not meta.number then return Res(false, S.save_first) end
    local target = Bridge.ClosestPlayer(src, Config.NearbyDistance)
    if not target then return Res(false, S.no_nearby) end

    local copy = {}
    for k, v in pairs(meta) do copy[k] = v end
    copy.copy = true
    if copy.label then copy.label = copy.label .. ' (' .. S.copy_badge .. ')' end
    if not Bridge.AddItem(target, doc.item, copy) then return Res(false, S.inv_full) end
    local tc = Bridge.GetCharacter(target) or {}
    return Res(true, S.copy_given:format(tc.name or '?'))
end)

local function ArchiveDocsFor(src)
    local list = {}
    for key, doc in pairs(Config.Documents) do
        if JobAllowed(src, doc) then list[#list + 1] = key end
    end
    return list
end

Callback('archiveSearch', function(src, data)
    if not Config.Features.ArchiveViewer or not Config.Features.Archive then return Res(false, S.no_permission) end
    local docs = ArchiveDocsFor(src)
    if #docs == 0 then return Res(false, S.no_permission) end
    local filter = data.doc
    if filter and filter ~= '' then
        local found = false
        for _, k in ipairs(docs) do if k == filter then found = true end end
        if not found then return Res(false, S.no_permission) end
        docs = { filter }
    end
    local q = Clean(data.query, 40)
    local like = '%' .. q:gsub('[%%_]', '') .. '%'
    local placeholders = string.rep('?,', #docs):sub(1, -2)
    local params = {}
    for _, k in ipairs(docs) do params[#params + 1] = k end
    params[#params + 1] = q == '' and '%' or like
    params[#params + 1] = q == '' and '%' or like
    params[#params + 1] = q == '' and '%' or like
    local rows = MySQL.query.await(('SELECT id, number, doc, citizenid, subject, author, updated_at FROM `%s` WHERE doc IN (%s) AND (subject LIKE ? OR citizenid LIKE ? OR number LIKE ?) ORDER BY updated_at DESC LIMIT 50'):format(Config.ArchiveTable, placeholders), params) or {}
    return Res(true, nil, { rows = rows, docs = ArchiveDocsFor(src) })
end)

Callback('archiveOpen', function(src, data)
    if not Config.Features.ArchiveViewer or not Config.Features.Archive then return Res(false, S.no_permission) end
    local row = MySQL.single.await(('SELECT doc, data FROM `%s` WHERE id = ?'):format(Config.ArchiveTable), { tonumber(data.id) or 0 })
    if not row or not Config.Documents[row.doc] then return Res(false, S.invalid) end
    if not (JobAllowed(src, Config.Documents[row.doc])) then return Res(false, S.no_permission) end
    local ok, meta = pcall(json.decode, row.data)
    if not ok or type(meta) ~= 'table' then return Res(false, S.invalid) end
    return Res(true, nil, { payload = OpenPayload(src, row.doc, meta, nil, { readonly = true, archive = true }) })
end)

RegisterCommand(Config.ArchiveCommand, function(src)
    if src == 0 or not Config.Features.ArchiveViewer or not Config.Features.Archive then return end
    if #ArchiveDocsFor(src) == 0 then return Bridge.Notify(src, S.no_permission, 'error') end
    TriggerClientEvent('PixelGovRecords:client:archive', src)
end, false)

RegisterNetEvent('PixelGovRecords:server:cb', function(name, reqId, data)
    local src = source
    local fn = Callbacks[name]
    local res
    if fn and Bridge.IsLoaded(src) then
        local ok, r = pcall(fn, src, type(data) == 'table' and data or {})
        if not ok then print('^1[PixelGovRecords] ' .. tostring(name) .. ': ' .. tostring(r) .. '^0') end
        res = ok and r or Res(false, S.invalid)
    else
        res = Res(false, S.invalid)
    end
    TriggerClientEvent('PixelGovRecords:client:cb', src, reqId, res)
end)

MySQL.ready(function()
    if not Config.Features.Archive then return end
    MySQL.query.await(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            `id` int(11) NOT NULL AUTO_INCREMENT,
            `number` varchar(40) NOT NULL,
            `doc` varchar(30) NOT NULL,
            `citizenid` varchar(60) DEFAULT '',
            `subject` varchar(100) DEFAULT '',
            `data` longtext,
            `author` varchar(100) DEFAULT NULL,
            `author_id` varchar(60) DEFAULT NULL,
            `created_at` int(11) NOT NULL,
            `updated_at` int(11) NOT NULL,
            PRIMARY KEY (`id`),
            UNIQUE KEY `number` (`number`),
            KEY `doc` (`doc`),
            KEY `citizenid` (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]]):format(Config.ArchiveTable))
end)
