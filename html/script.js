const RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'PixelGovRecords';
const MOCK = location.protocol === 'file:';

let setup = null;
let payload = null;
let fromArchive = false;
let archiveFilter = '';
let searchTimer = null;

const $ = id => document.getElementById(id);

function S(key, arg) {
    const v = (setup && setup.strings && setup.strings[key]) || key;
    return arg !== undefined ? v.replace('%s', arg) : v;
}

function L(v) {
    if (v && typeof v === 'object') return v[setup.locale] || v.en || v.ar || '';
    return v || '';
}

function esc(v) {
    return String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

function fdate(ts) {
    if (!ts) return '—';
    const d = new Date(ts * 1000);
    return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0') + ' ' +
        String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
}

async function post(name, data) {
    if (MOCK) return Mock(name, data);
    try {
        const r = await fetch(`https://${RES}/${name}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(data || {}),
        });
        return await r.json();
    } catch (e) {
        return null;
    }
}

function toast(msg, ok = true) {
    if (!msg) return;
    const t = $('toast');
    t.textContent = msg;
    t.style.background = ok ? 'var(--c)' : '#b3122a';
    t.classList.remove('hidden');
    clearTimeout(t._timer);
    t._timer = setTimeout(() => t.classList.add('hidden'), 2000);
}

function applySetup(s) {
    setup = s;
    document.documentElement.dir = s.locale === 'ar' ? 'rtl' : 'ltr';
    document.documentElement.lang = s.locale;
}

function fieldHTML(f, value, readonly) {
    const v = value ?? '';
    const label = f.label ? `<label>${esc(L(f.label))}${f.required && !readonly ? '<span class="req">*</span>' : ''}</label>` : '';
    const ph = esc(L(f.placeholder) || '');
    let input;
    if (readonly) {
        input = `<div class="ro">${esc(v) || '—'}</div>`;
    } else if (f.type === 'select') {
        input = `<select data-f="${f.id}"><option value="">—</option>${(f.options || []).map(o => `<option value="${esc(o)}" ${o === v ? 'selected' : ''}>${esc(o)}</option>`).join('')}</select>`;
    } else if (f.type === 'number') {
        input = `<input data-f="${f.id}" type="number" min="0" ${f.max ? `max="${f.max}"` : ''} value="${esc(v)}" placeholder="${ph || '0'}">`;
    } else if (f.type === 'date') {
        input = `<input data-f="${f.id}" type="date" value="${esc(v)}">`;
    } else {
        input = `<input data-f="${f.id}" type="text" maxlength="${f.max || 80}" value="${esc(v)}" placeholder="${ph}">`;
    }
    return `<div class="cell ${f.wide ? 'wide' : ''}" data-cell="${f.id}">${label}${input}</div>`;
}

function sectionHTML(section, values, readonly) {
    const fields = section.fields || [];
    const onlyText = fields.length === 1 && fields[0].type === 'textarea';
    if (onlyText) {
        const f = fields[0];
        return `<div class="block" data-cell="${f.id}">
            <div class="block-label">${esc(L(section.section))}${f.required && !readonly ? '<span class="req">*</span>' : ''}</div>
            ${readonly ? `<div class="ro text">${esc(values[f.id] ?? '') || '—'}</div>` : `<textarea data-f="${f.id}" rows="3" maxlength="${f.max || 500}" placeholder="${esc(L(f.placeholder) || '')}">${esc(values[f.id] ?? '')}</textarea>`}
        </div>`;
    }
    const cols = Math.min(3, fields.filter(f => f.type !== 'textarea').length) || 1;
    return `<div class="block">
        <div class="block-label">${esc(L(section.section))}</div>
        <div class="info-grid" style="grid-template-columns: repeat(${cols}, 1fr)">
            ${fields.map(f => f.type === 'textarea'
                ? `<div class="cell wide" data-cell="${f.id}">${f.label ? `<label>${esc(L(f.label))}</label>` : ''}${readonly ? `<div class="ro text">${esc(values[f.id] ?? '') || '—'}</div>` : `<textarea data-f="${f.id}" rows="3" maxlength="${f.max || 500}" placeholder="${esc(L(f.placeholder) || '')}">${esc(values[f.id] ?? '')}</textarea>`}</div>`
                : fieldHTML(f, values[f.id], readonly)).join('')}
        </div>
    </div>`;
}

function renderPaper() {
    const doc = setup.documents[payload.doc];
    const meta = payload.meta || {};
    const values = meta.fields || {};
    const header = payload.header || doc.headers.default;
    const readonly = !payload.canEdit;

    document.documentElement.style.setProperty('--c', doc.color || '#c8102e');
    document.documentElement.style.setProperty('--a', doc.accent || doc.color || '#c8102e');

    const badges = [];
    if (meta.copy) badges.push(`<span class="badge copy">${S('copy_badge')}</span>`);
    else if (readonly) badges.push(`<span class="badge">${S(payload.reason === 'locked' ? 'locked' : 'readonly')}</span>`);

    $('actions').innerHTML = `
        <div class="badges">${badges.join('')}</div>
        <div class="spacer"></div>
        <button class="act ghost" id="closeBtn"><i class="fa-solid ${fromArchive ? 'fa-arrow-left' : 'fa-xmark'}"></i> ${S('close')}</button>
        ${payload.features && payload.features.Autofill ? `<button class="act alt" id="fillBtn"><i class="fa-solid fa-user-plus"></i> ${S('fill')}</button>` : ''}
        ${payload.features && payload.features.GiveCopy ? `<button class="act alt" id="copyBtn"><i class="fa-solid fa-copy"></i> ${S('copy')}</button>` : ''}
        ${payload.canEdit ? `<button class="act save" id="saveBtn"><i class="fa-solid fa-floppy-disk"></i> ${S('save')}</button>` : ''}`;

    const date = meta.created_at ? fdate(meta.created_at) : (meta.legacy_date || '—');
    const updated = meta.updated_at && meta.updated_at !== meta.created_at ? fdate(meta.updated_at) : null;

    $('paper').className = 'paper' + (readonly ? ' readonly' : '');
    $('paper').innerHTML = `
        ${meta.copy ? `<div class="watermark">${S('copy_badge')}</div>` : ''}
        <div class="paper-header">
            <div class="paper-center">
                <div class="ministry-logo">${header.logo ? `<img src="${esc(header.logo)}" onerror="this.outerHTML='<i class=&quot;fa-solid fa-landmark&quot;></i>'">` : '<i class="fa-solid fa-landmark"></i>'}</div>
                <div class="ministry-name">${esc(L(header.name))}</div>
                <div class="ministry-sub">${esc(L(header.sub))}</div>
            </div>
        </div>
        <div class="paper-rule"></div>
        <div class="paper-title">${esc(L(doc.title))}</div>
        <div class="paper-meta">
            <span>${esc(L(doc.numberLabel) || S('number'))}: <b>${meta.number ? '#' + esc(meta.number) : '—'}</b></span>
            <span>${S('date')}: <b>${esc(date)}</b>${updated ? ` <span class="upd">· ${S('updated')}: ${esc(updated)}</span>` : ''}</span>
        </div>
        ${doc.fields.map(sec => sectionHTML(sec, values, readonly)).join('')}
        <div class="paper-footer">
            <div class="sign">
                <div class="sign-line"></div>
                <span>${esc(L(doc.signerLabel))}</span>
                <b>${esc(meta.author || payload.signer || '—')}</b>
            </div>
            <div class="stamp">${esc(L(header.stamp || header.name))}</div>
        </div>`;

    if (readonly) {
        $('paper').querySelectorAll('[data-f]').forEach(el => { el.disabled = true; });
    }

    $('closeBtn').onclick = close;
    if ($('saveBtn')) $('saveBtn').onclick = save;
    if ($('fillBtn')) $('fillBtn').onclick = autofill;
    if ($('copyBtn')) $('copyBtn').onclick = giveCopy;
}

function collect() {
    const out = {};
    $('paper').querySelectorAll('[data-f]').forEach(el => { out[el.dataset.f] = el.value.trim(); });
    return out;
}

async function save() {
    const btn = $('saveBtn');
    btn.disabled = true;
    $('paper').querySelectorAll('.missing').forEach(el => el.classList.remove('missing'));
    const fields = collect();
    const res = await post('save', { slot: payload.slot, fields });
    btn.disabled = false;
    if (!res) return;
    if (res.missing) {
        const cell = $('paper').querySelector(`[data-cell="${res.missing}"]`);
        if (cell) {
            cell.classList.add('missing');
            cell.scrollIntoView({ behavior: 'smooth', block: 'center' });
        }
    }
    toast(res.msg, res.ok);
    if (res.ok && res.meta) {
        payload.meta = res.meta;
        renderPaper();
    }
}

async function autofill() {
    const res = await post('autofill', { doc: payload.doc });
    if (!res) return;
    toast(res.msg, res.ok);
    if (!res.ok || !res.values) return;
    const doc = setup.documents[payload.doc];
    doc.fields.forEach(sec => (sec.fields || []).forEach(f => {
        if (!f.autofill) return;
        const v = res.values[f.autofill];
        if (v === undefined || v === null || v === '') return;
        const el = $('paper').querySelector(`[data-f="${f.id}"]`);
        if (!el) return;
        if (f.type === 'select') {
            if ((f.options || []).includes(String(v))) el.value = String(v);
        } else {
            el.value = String(v);
        }
    }));
}

async function giveCopy() {
    const res = await post('copy', { slot: payload.slot });
    if (res) toast(res.msg, res.ok);
}

function close() {
    if (fromArchive && !$('sheetView').classList.contains('hidden')) {
        $('sheetView').classList.add('hidden');
        $('archiveView').classList.remove('hidden');
        return;
    }
    $('app').classList.add('hidden');
    fromArchive = false;
    post('close', {});
}

function showPaper(p) {
    payload = p;
    $('archiveView').classList.add('hidden');
    $('sheetView').classList.remove('hidden');
    renderPaper();
    $('app').classList.remove('hidden');
}

function docColor(key) {
    const d = setup.documents[key];
    return d ? (d.color || '#888') : '#888';
}

async function searchArchive() {
    const res = await post('archiveSearch', { query: $('archiveQuery').value.trim(), doc: archiveFilter });
    if (!res || !res.ok) {
        if (res) toast(res.msg, false);
        return;
    }
    const docs = res.docs || [];
    $('archiveFilters').innerHTML = docs.length > 1
        ? [`<span class="chip ${archiveFilter === '' ? 'active' : ''}" data-doc="">${S('all')}</span>`]
            .concat(docs.map(k => `<span class="chip ${archiveFilter === k ? 'active' : ''}" data-doc="${esc(k)}">${esc(L(setup.documents[k].label))}</span>`)).join('')
        : '';
    $('archiveFilters').querySelectorAll('[data-doc]').forEach(c => c.onclick = () => { archiveFilter = c.dataset.doc; searchArchive(); });

    const rows = res.rows || [];
    $('archiveCount').textContent = S('results', rows.length);
    $('archiveList').innerHTML = rows.length ? rows.map(r => `
        <div class="rec" data-id="${r.id}">
            <div class="bar" style="background:${esc(docColor(r.doc))}"></div>
            <div>
                <div class="t1">${esc(r.subject || '—')}</div>
                <div class="t2">
                    <span class="num">#${esc(r.number)}</span>
                    <span>${esc(L(setup.documents[r.doc] ? setup.documents[r.doc].label : r.doc))}</span>
                    ${r.citizenid ? `<span><i class="fa-solid fa-id-card"></i> ${esc(r.citizenid)}</span>` : ''}
                    ${r.author ? `<span><i class="fa-solid fa-pen-nib"></i> ${esc(r.author)}</span>` : ''}
                </div>
            </div>
            <div class="t2">${fdate(r.updated_at)}</div>
        </div>`).join('') : `<div class="empty">${S('no_records')}</div>`;
    $('archiveList').querySelectorAll('[data-id]').forEach(el => el.onclick = async () => {
        const r = await post('archiveOpen', { id: Number(el.dataset.id) });
        if (r && r.ok && r.payload) {
            fromArchive = true;
            showPaper(r.payload);
        } else if (r) {
            toast(r.msg, false);
        }
    });
}

function showArchive() {
    fromArchive = true;
    archiveFilter = '';
    $('archiveTitle').textContent = S('archive');
    $('archiveClose').innerHTML = `<i class="fa-solid fa-xmark"></i> ${S('close')}`;
    $('archiveQuery').placeholder = S('search');
    $('archiveQuery').value = '';
    $('sheetView').classList.add('hidden');
    $('archiveView').classList.remove('hidden');
    $('app').classList.remove('hidden');
    searchArchive();
}

$('archiveClose').onclick = () => {
    $('app').classList.add('hidden');
    fromArchive = false;
    post('close', {});
};

$('archiveQuery').addEventListener('input', () => {
    clearTimeout(searchTimer);
    searchTimer = setTimeout(searchArchive, 300);
});

window.addEventListener('message', e => {
    const d = e.data;
    if (!d || !d.action) return;
    if (d.setup) applySetup(d.setup);
    if (d.action === 'open') {
        fromArchive = false;
        showPaper(d.payload);
    } else if (d.action === 'archive') {
        showArchive();
    }
});

document.addEventListener('keydown', e => {
    if (e.key === 'Escape' && !$('app').classList.contains('hidden')) close();
});

function Mock(name, data) {
    if (name === 'save') return { ok: true, msg: 'Document saved', meta: Object.assign({}, payload.meta, { fields: data.fields, number: 'MR-261207042', created_at: Date.now() / 1000, updated_at: Date.now() / 1000, author: 'Dr. Saad' }) };
    if (name === 'autofill') return { ok: true, msg: 'Filled from Khalid Saleh', values: { name: 'Khalid Saleh', citizenid: 'AB12', age: '27', gender: 'Male', blood: 'O+', phone: '5550001', dob: '1999-02-01' } };
    if (name === 'archiveSearch') return { ok: true, docs: ['medical', 'doj', 'police'], rows: [
        { id: 1, number: 'MR-261207042', doc: 'medical', subject: 'Khalid Saleh', citizenid: 'AB12', author: 'Dr. Saad', updated_at: Date.now() / 1000 - 3600 },
        { id: 2, number: 'IR-261206118', doc: 'police', subject: 'Reem Ali', citizenid: 'CD34', author: 'Sgt. Fahad', updated_at: Date.now() / 1000 - 90000 },
        { id: 3, number: 'DOJ-261205007', doc: 'doj', subject: 'Majed Omar', citizenid: 'EF56', author: 'Judge Sara', updated_at: Date.now() / 1000 - 200000 },
    ] };
    return { ok: true };
}
