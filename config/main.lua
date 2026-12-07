Config = {}

-- ===================================================================
--  PixelGovRecords - General settings / الإعدادات العامة
-- ===================================================================

Config.Framework = 'auto'          -- 'auto' | 'qb' | 'qbx' | 'esx'
Config.Inventory = 'auto'          -- 'auto' | 'ox_inventory' | 'framework'  (ESX needs ox_inventory for item data)
Config.Locale = 'en'               -- UI language for buttons and messages: 'en' | 'ar'

-- ESX duty handling (same as PixelGovApps)
Config.ESX = {
    DutyMode = 'always',           -- 'always' | 'prefix'
    OffDutyPrefix = 'off',
}

Config.RequireDuty = false          -- staff must be on duty to write/edit documents

-- Who can edit a saved document
-- 'job'    = anyone allowed for that document
-- 'author' = only the person who wrote it (bosses can always edit)
-- 'none'   = nobody, the document is locked after the first save
Config.LockMode = 'job'

Config.Features = {
    Autofill = true,                -- "Fill from nearest citizen" button
    GiveCopy = true,                -- give a read-only copy to the nearest citizen
    Archive = true,                 -- save a copy of every document in the database
    ArchiveViewer = true,           -- command to search the archive
    ItemDescription = true,         -- ox_inventory: show number / subject on the item
}

Config.ArchiveCommand = 'govrecords'
Config.ArchiveTable = 'pixelgov_records'
Config.NearbyDistance = 3.0

Config.Strings = {
    en = {
        save = 'Save', close = 'Close', fill = 'Fill from nearest', copy = 'Give copy', print = 'Print',
        number = 'No.', date = 'Date', updated = 'Updated', readonly = 'Read only', copy_badge = 'COPY',
        saved = 'Document saved', no_permission = 'You are not authorized', locked = 'This document is locked',
        no_nearby = 'No citizen nearby', filled = 'Filled from %s', copy_given = 'Copy given to %s',
        save_first = 'Save the document first', required = 'Fill the required fields', invalid = 'Invalid document',
        archive = 'Records Archive', search = 'Search by name, ID or number', no_records = 'No records found',
        all = 'All', open = 'Open', results = '%s results', inv_full = 'Their inventory is full',
    },
    ar = {
        save = 'حفظ', close = 'إغلاق', fill = 'تعبئة من أقرب مواطن', copy = 'إعطاء نسخة', print = 'طباعة',
        number = 'رقم', date = 'التاريخ', updated = 'آخر تعديل', readonly = 'للقراءة فقط', copy_badge = 'نسخة',
        saved = 'تم حفظ المستند', no_permission = 'ما عندك صلاحية', locked = 'المستند مقفل',
        no_nearby = 'ما فيه مواطن قريب', filled = 'تمت التعبئة من %s', copy_given = 'تم إعطاء نسخة لـ %s',
        save_first = 'احفظ المستند أول', required = 'عبّ الحقول المطلوبة', invalid = 'مستند غير صالح',
        archive = 'أرشيف السجلات', search = 'ابحث بالاسم أو الهوية أو الرقم', no_records = 'ما فيه سجلات',
        all = 'الكل', open = 'فتح', results = '%s نتيجة', inv_full = 'شنطته ممتلئة',
    },
}
