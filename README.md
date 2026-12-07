<div align="center">

# PixelGovRecords

أوراق رسمية (آيتمات) لكل وظائف الحكومة: طبي، عدل، شرطة — وتقدر تضيف وظائف من الكونفق

QBCore · Qbox · ESX

</div>

| Medical | Police (Copy) |
|---|---|
| ![](docs/medical.png) | ![](docs/police.png) |
| **DOJ** | **Archive** |
| ![](docs/doj.png) | ![](docs/archive.png) |

## التوافق
- QBCore / Qbox / ESX (تلقائي)
- ox_inventory أو qb-inventory (في **ESX لازم ox_inventory** عشان الميتاداتا)
- `oxmysql` (للأرشيف)

## التركيب
1. `ensure PixelGovRecords` بعد الفريمورك والإنفنتوري.
2. احذف `PixelDojRecords` و `PixelMedicalRecords` (هذا يغني عنهم و**يقرأ الأوراق القديمة** تلقائياً).
3. أضف الآيتمات:

**ox_inventory** (`data/items.lua`):
```lua
['medical_records'] = { label = 'Medical Record', weight = 50, stack = false, close = true },
['doj_records']     = { label = 'DOJ Record',     weight = 50, stack = false, close = true },
['police_records']  = { label = 'Police Report',  weight = 50, stack = false, close = true },
```
**qb-core** (`shared/items.lua`):
```lua
medical_records = { name = 'medical_records', label = 'Medical Record', weight = 50, type = 'item', image = 'medical_records.png', unique = true, useable = true, shouldClose = true, description = '' },
doj_records     = { name = 'doj_records',     label = 'DOJ Record',     weight = 50, type = 'item', image = 'doj_records.png',     unique = true, useable = true, shouldClose = true, description = '' },
police_records  = { name = 'police_records',  label = 'Police Report',  weight = 50, type = 'item', image = 'police_records.png',  unique = true, useable = true, shouldClose = true, description = '' },
```

## الكونفق
- `config/main.lua`: اللغة، `RequireDuty`، `LockMode` (`job` أي واحد بالوظيفة يعدل، `author` الكاتب بس، `none` تنقفل بعد أول حفظ)، `Features`، أمر الأرشيف `/govrecords`.
- `config/documents.lua`: كل ورقة = آيتم + وظائف + لون + شعار + حقول. لإضافة وظيفة جديدة انسخ بلوك وعدله:
```lua
mechanic = {
    item = 'mechanic_records', jobs = { mechanic = 0 }, prefix = 'MEC', color = '#e67e22',
    header = { default = { title = { en = 'LS Customs', ar = 'لوس سانتوس كستمز' }, logo = 'img/doj_logo.png' } },
    fields = { { id = 'owner', type = 'text', label = { en = 'Owner', ar = 'المالك' }, required = true } },
}
```
أنواع الحقول: `text`, `number`, `date`, `select`, `textarea`.

## الميزات
- تعبئة بيانات أقرب شخص (الاسم، الهوية، العمر، فصيلة الدم، الجوال)
- إعطاء نسخة للقراءة فقط (عليها علامة COPY)
- رقم ورقة تلقائي + الكاتب + وقت التعديل
- أرشيف بالداتابيس مع بحث (`/govrecords`)
- وصف الآيتم يعرض تفاصيل الورقة في ox_inventory

---

## English
Configurable government paper records as items (medical, DOJ, police; add any job in `config/documents.lua`). QBCore/Qbox/ESX, ox or qb inventory (ESX requires ox_inventory). Features: autofill from nearest player, read-only copies, auto numbering, DB archive (`/govrecords`), legacy PixelDojRecords/PixelMedicalRecords metadata is read automatically. Add the three items above, then `ensure PixelGovRecords`.
