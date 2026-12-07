# PixelGovRecords

Official paperwork for government jobs (medical, DOJ, police), where every record is an actual item in your inventory.
You can add more jobs straight from the config without touching any code.

Works on QBCore, Qbox and ESX.

| Medical | Police (Copy) |
|---|---|
| ![](docs/medical.png) | ![](docs/police.png) |
| **DOJ** | **Archive** |
| ![](docs/doj.png) | ![](docs/archive.png) |

## Requirements

- QBCore, Qbox or ESX (the script detects which one you're running)
- ox_inventory or qb-inventory
  (if you're on ESX you need ox_inventory, the records depend on item metadata)
- oxmysql for the archive

## Installation

Put `ensure PixelGovRecords` in your server.cfg after your framework and inventory, then add the items for whichever inventory you use.

ox_inventory, in `data/items.lua`:

```lua
['medical_records'] = { label = 'Medical Record', weight = 50, stack = false, close = true },
['doj_records']     = { label = 'DOJ Record',     weight = 50, stack = false, close = true },
['police_records']  = { label = 'Police Report',  weight = 50, stack = false, close = true },
```

qb-core, in `shared/items.lua`:

```lua
medical_records = { name = 'medical_records', label = 'Medical Record', weight = 50, type = 'item', image = 'medical_records.png', unique = true, useable = true, shouldClose = true, description = '' },
doj_records     = { name = 'doj_records',     label = 'DOJ Record',     weight = 50, type = 'item', image = 'doj_records.png',     unique = true, useable = true, shouldClose = true, description = '' },
police_records  = { name = 'police_records',  label = 'Police Report',  weight = 50, type = 'item', image = 'police_records.png',  unique = true, useable = true, shouldClose = true, description = '' },
```

## Config

There are two files.

`config/main.lua` has the general settings: language, whether players need to be on duty (`RequireDuty`), which features are turned on, and the archive command `/govrecords`.

It also has `LockMode`, which decides who can edit a record after it's written:
- `job` anyone with the same job can edit it
- `author` only the person who wrote it
- `none` the record locks for good after the first save

`config/documents.lua` is where the records themselves are defined. Each one has its own item, allowed jobs, color, logo and fields.
To add a new job just copy one of the blocks and change it. Here's one for mechanics:

```lua
mechanic = {
    item = 'mechanic_records', jobs = { mechanic = 0 }, prefix = 'MEC', color = '#e67e22',
    header = { default = { title = { en = 'LS Customs', ar = 'لوس سانتوس كستمز' }, logo = 'img/doj_logo.png' } },
    fields = { { id = 'owner', type = 'text', label = { en = 'Owner', ar = 'المالك' }, required = true } },
}
```

Field types you can use: `text` `number` `date` `select` `textarea`

Don't forget to add the new item to your inventory as well.

## What it does

- Fills in the nearest player's info for you (name, ID, age, blood type, phone number)
- Lets you hand someone a copy of a record. Copies are read-only and stamped with COPY
- Every record gets its own number, and it saves who wrote it and when it was last edited
- All records are stored in the database and you can search through them with `/govrecords`
- On ox_inventory, hovering over the item shows a quick summary of the record in its description
