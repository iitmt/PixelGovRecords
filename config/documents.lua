-- ===================================================================
--  Document types / أنواع المستندات
--  Every document is an inventory item that opens a paper form.
--
--  item       : inventory item name
--  jobs       : jobs that can write/edit + minimum grade  { ['ambulance'] = 0 }
--  viewers    : 'anyone' (anyone holding the item can read it) | 'jobs'
--  headers    : paper header per job (default is used when the job has none)
--  color      : main color of the paper
--  fields     : sections with fields
--      type      : 'text' | 'number' | 'select' | 'textarea' | 'date'
--      options   : list for select
--      max       : max characters (or max value for number)
--      required  : must be filled before saving
--      autofill  : 'name' | 'citizenid' | 'age' | 'dob' | 'gender' | 'blood' | 'phone'
--      subject   : true = this field is the document subject (shown in archive / item)
--      citizen   : true = this field holds the citizen ID (used by the archive search)
--      wide      : true = full width
-- ===================================================================

local Genders = { 'Male', 'Female' }
local BloodTypes = { 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-' }

Config.Documents = {
    medical = {
        item = 'medical_records',
        label = 'Medical Report',
        jobs = { ['ambulance'] = 0, ['doctor'] = 0 },
        viewers = 'anyone',
        color = '#c8102e',
        numberPrefix = 'MR',
        title = 'MEDICAL REPORT',
        numberLabel = 'Report No',
        signerLabel = 'Attending Physician',
        headers = {
            default = { name = 'Ministry Of Health', sub = 'Medical Records System', logo = 'img/moh_logo.png', stamp = 'Ministry Of Health' },
        },
        fields = {
            { section = 'Patient Information', fields = {
                { id = 'patient_name', label = 'Name', type = 'text', max = 60, required = true, autofill = 'name', subject = true },
                { id = 'citizenid', label = 'Citizen ID', type = 'text', max = 40, autofill = 'citizenid', citizen = true },
                { id = 'age', label = 'Age', type = 'number', max = 120, autofill = 'age' },
                { id = 'gender', label = 'Gender', type = 'select', options = Genders, autofill = 'gender' },
                { id = 'blood_type', label = 'Blood Type', type = 'select', options = BloodTypes, autofill = 'blood' },
                { id = 'phone', label = 'Phone', type = 'text', max = 20, autofill = 'phone' },
            } },
            { section = 'Condition', fields = {
                { id = 'condition', type = 'textarea', max = 500, placeholder = 'Patient condition / chief complaint', required = true },
            } },
            { section = 'Diagnosis', fields = {
                { id = 'diagnosis', type = 'textarea', max = 500, placeholder = 'Diagnosis' },
            } },
            { section = 'Treatment', fields = {
                { id = 'treatment', type = 'textarea', max = 500, placeholder = 'Treatment / medication' },
            } },
            { section = 'Notes', fields = {
                { id = 'notes', type = 'textarea', max = 500, placeholder = 'Additional notes' },
            } },
        },
    },

    doj = {
        item = 'doj_records',
        label = 'Case Report',
        jobs = { ['doj'] = 0 },
        viewers = 'anyone',
        color = '#1c2b55',
        accent = '#b07d1c',
        numberPrefix = 'DOJ',
        title = 'CASE REPORT',
        numberLabel = 'Case No',
        signerLabel = 'Presiding Officer',
        headers = {
            default = { name = 'Department Of Justice', sub = 'Case Records System', logo = 'img/doj_logo.png', stamp = 'Department Of Justice' },
        },
        fields = {
            { section = 'Defendant Information', fields = {
                { id = 'defendant_name', label = 'Name', type = 'text', max = 60, required = true, autofill = 'name', subject = true },
                { id = 'citizenid', label = 'Citizen ID', type = 'text', max = 40, autofill = 'citizenid', citizen = true },
                { id = 'age', label = 'Age', type = 'number', max = 120, autofill = 'age' },
                { id = 'case_type', label = 'Case Type', type = 'select', options = { 'Criminal', 'Civil', 'Traffic', 'Federal' } },
                { id = 'status', label = 'Case Status', type = 'select', options = { 'Open', 'Under Investigation', 'Closed', 'Dismissed' } },
                { id = 'hearing', label = 'Hearing Date', type = 'date' },
            } },
            { section = 'Charges', fields = {
                { id = 'charges', type = 'textarea', max = 500, placeholder = 'Charges filed against the defendant', required = true },
            } },
            { section = 'Case Details', fields = {
                { id = 'details', type = 'textarea', max = 800, placeholder = 'Summary of the incident / evidence' },
            } },
            { section = 'Verdict', fields = {
                { id = 'verdict', label = 'Verdict', type = 'select', options = { 'Guilty', 'Not Guilty', 'Pending', 'Plea Deal', 'Dropped' } },
                { id = 'fine', label = 'Fine ($)', type = 'number', max = 10000000 },
                { id = 'jail', label = 'Jail (months)', type = 'number', max = 1000 },
            } },
            { section = 'Sentence / Ruling', fields = {
                { id = 'sentence', type = 'textarea', max = 500, placeholder = 'Sentence, fine, or other ruling' },
            } },
            { section = 'Notes', fields = {
                { id = 'notes', type = 'textarea', max = 500, placeholder = 'Additional notes' },
            } },
        },
    },

    police = {
        item = 'police_records',
        label = 'Incident Report',
        jobs = { ['police'] = 0, ['sheriff'] = 0, ['fbi'] = 0 },
        viewers = 'jobs',
        color = '#1d3a8a',
        accent = '#c9a227',
        numberPrefix = 'IR',
        title = 'INCIDENT REPORT',
        numberLabel = 'Report No',
        signerLabel = 'Reporting Officer',
        headers = {
            default = { name = 'Los Santos Police Department', sub = 'Incident Records System', logo = 'img/lspd_logo.png', stamp = 'LSPD' },
            sheriff = { name = "Blaine County Sheriff's Office", sub = 'Incident Records System', logo = 'img/lspd_logo.png', stamp = 'BCSO' },
            fbi = { name = 'Federal Bureau of Investigation', sub = 'Case Records System', logo = 'img/lspd_logo.png', stamp = 'FBI' },
        },
        fields = {
            { section = 'Subject Information', fields = {
                { id = 'subject_name', label = 'Name', type = 'text', max = 60, required = true, autofill = 'name', subject = true },
                { id = 'citizenid', label = 'Citizen ID', type = 'text', max = 40, autofill = 'citizenid', citizen = true },
                { id = 'dob', label = 'Date of Birth', type = 'text', max = 20, autofill = 'dob' },
                { id = 'gender', label = 'Gender', type = 'select', options = Genders, autofill = 'gender' },
                { id = 'phone', label = 'Phone', type = 'text', max = 20, autofill = 'phone' },
            } },
            { section = 'Incident', fields = {
                { id = 'incident', label = 'Type', type = 'select', required = true, options = { 'Traffic Stop', 'Robbery', 'Assault', 'Shooting', 'Theft', 'Drugs', 'Pursuit', 'Other' } },
                { id = 'location', label = 'Location', type = 'text', max = 80 },
                { id = 'incident_date', label = 'Date', type = 'date' },
            } },
            { section = 'Charges', fields = {
                { id = 'charges', type = 'textarea', max = 500, placeholder = 'Charges / violations' },
            } },
            { section = 'Narrative', fields = {
                { id = 'narrative', type = 'textarea', max = 1000, placeholder = 'What happened, in order', required = true },
            } },
            { section = 'Evidence', fields = {
                { id = 'evidence', type = 'textarea', max = 500, placeholder = 'Evidence collected, photos, witnesses' },
            } },
            { section = 'Outcome', fields = {
                { id = 'action', label = 'Action Taken', type = 'select', options = { 'Warning', 'Citation', 'Arrest', 'Released', 'Referred to DOJ' } },
                { id = 'fine', label = 'Fine ($)', type = 'number', max = 10000000 },
                { id = 'jail', label = 'Jail (months)', type = 'number', max = 1000 },
            } },
        },
    },
}
