<div align="center">

# PixelGovRecords

**أوراق رسمية لكل وظائف الحكومة — طبي · عدل · شرطة**

QBCore · oxmysql · Pixel RP

</div>

---

<table>
<tr>
<td><img src="docs/medical.png"><p align="center"><b>Medical</b></p></td>
<td><img src="docs/police.png"><p align="center"><b>Police (Copy)</b></p></td>
</tr>
<tr>
<td><img src="docs/doj.png"><p align="center"><b>DOJ</b></p></td>
<td><img src="docs/archive.png"><p align="center"><b>Archive</b></p></td>
</tr>
</table>

## الميزات
- تعبئة بيانات أقرب شخص (الاسم، الهوية، العمر، الفصيلة، الجوال)
- إعطاء نسخة للقراءة فقط عليها علامة COPY
- رقم ورقة تلقائي + الكاتب + وقت التعديل
- أرشيف بالداتابيس مع بحث `/govrecords`
- يقرأ أوراق PixelDojRecords و PixelMedicalRecords القديمة
- تضيف أي وظيفة جديدة من `config/documents.lua`

## التركيب
```cfg
ensure qb-core
ensure oxmysql
ensure PixelGovRecords
```

`qb-core/shared/items.lua`:
```lua
medical_records = { name = 'medical_records', label = 'Medical Record', weight = 50, type = 'item', image = 'medical_records.png', unique = true, useable = true, shouldClose = true, description = '' },
doj_records     = { name = 'doj_records',     label = 'DOJ Record',     weight = 50, type = 'item', image = 'doj_records.png',     unique = true, useable = true, shouldClose = true, description = '' },
police_records  = { name = 'police_records',  label = 'Police Report',  weight = 50, type = 'item', image = 'police_records.png',  unique = true, useable = true, shouldClose = true, description = '' },
```

## الكونفق
- `config/main.lua`: اللغة، `RequireDuty`، `LockMode` (`job` / `author` / `none`)، `Features`
- `config/documents.lua`: الأوراق (آيتم، وظائف، لون، شعار، حقول)
