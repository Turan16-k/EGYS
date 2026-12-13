let currentUser = null;
let currentTab = 'dashboard';
let lookups = {
  sehirler: [], ilceler: [], sahipler: [], danismanlar: [],
  musteriler: [], ozellikler: [], gayrimenkuller: [], aktif_ilanlar: []
};
let contractSubTab = 'contracts';
let userSubTab = 'users';

document.addEventListener('DOMContentLoaded', () => {
  document.getElementById('login-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const kullanici_adi = document.getElementById('login-username').value.trim();
    const sifre = document.getElementById('login-password').value;
    try {
      const user = await api('/api/login', { method: 'POST', body: { kullanici_adi, sifre } });
      onLoggedIn(user);
    } catch (err) {
      const box = document.getElementById('login-error');
      box.textContent = err.message;
      box.classList.remove('hidden');
    }
  });

  document.querySelectorAll('.nav-item').forEach((btn) => {
    btn.addEventListener('click', () => switchTab(btn.dataset.tab));
  });

  checkSession();
});

function fillDemo(u, p) {
  document.getElementById('login-username').value = u;
  document.getElementById('login-password').value = p;
}

async function checkSession() {
  try {
    const user = await api('/api/me');
    onLoggedIn(user);
  } catch {
    document.getElementById('login-view').classList.remove('hidden');
    document.getElementById('app-view').classList.add('hidden');
  }
}

async function onLoggedIn(user) {
  currentUser = user;
  document.getElementById('login-view').classList.add('hidden');
  document.getElementById('app-view').classList.remove('hidden');
  document.getElementById('user-display').textContent = user.ad_soyad;
  document.getElementById('user-role-badge').textContent = user.rol + ' (@' + user.kullanici_adi + ')';
  document.getElementById('nav-users').classList.toggle('hidden', user.rol !== 'Yonetici');
  await loadLookups();
  switchTab('dashboard');
}

async function logout() {
  await api('/api/logout', { method: 'POST' });
  currentUser = null;
  document.getElementById('app-view').classList.add('hidden');
  document.getElementById('login-view').classList.remove('hidden');
}

async function loadLookups() {
  lookups = await api('/api/lookups');
}

async function api(url, opts = {}) {
  const cfg = { method: opts.method || 'GET', headers: {} };
  if (opts.body !== undefined) {
    cfg.headers['Content-Type'] = 'application/json';
    cfg.body = JSON.stringify(opts.body);
  }
  const res = await fetch(url, cfg);
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || ('HTTP ' + res.status));
  return data;
}

function showToast(msg, isError = false) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.className = 'toast ' + (isError ? 'toast-err' : 'toast-ok');
  el.classList.remove('hidden');
  clearTimeout(window._toastTimer);
  window._toastTimer = setTimeout(() => el.classList.add('hidden'), 6000);
}

function money(val) {
  if (val === null || val === undefined || val === '') return '-';
  return Number(val).toLocaleString('tr-TR', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + ' ₺';
}

function badge(text, cls) {
  return `<span class="badge ${cls}">${esc(text)}</span>`;
}

function statusBadge(s) {
  if (!s) return '-';
  if (['Aktif', 'Tamamlandi', 'Satis', 'Satilik', 'Yonetici'].includes(s)) return badge(s, 'badge-green');
  if (['Planlandi', 'Kira', 'Kiralik', 'Danisman'].includes(s)) return badge(s, 'badge-blue');
  if (['Kapandi', 'Sona_erdi'].includes(s)) return badge(s, 'badge-yellow');
  return badge(s, 'badge-red');
}

function esc(v) {
  if (v === null || v === undefined) return '';
  return String(v).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

function switchTab(tab) {
  currentTab = tab;
  document.querySelectorAll('.nav-item').forEach((b) => b.classList.toggle('active', b.dataset.tab === tab));
  const titles = {
    dashboard: ['Genel Bakış', 'Portföy, aktif ilanlar, randevular ve sözleşme özeti'],
    properties: ['Gayrimenkuller', 'fn_gayrimenkul_ara() ile arama ve fn_gayrimenkul_ekle() ile kalıtımlı kayıt'],
    authorities: ['Yetki Sözleşmeleri', 'Ofis ile mülk sahipleri arasındaki yetki anlaşmaları'],
    listings: ['İlanlar & Fiyat Geçmişi', 'fn_ilan_yayinla() ile yayınlama ve tetikleyici tabanlı fiyat geçmişi'],
    customers: ['Müşteriler', 'Alıcı ve kiracı müşteri portföyü yönetimi'],
    appointments: ['Gösterim Randevuları', '1 saatlik danışman çakışma kontrolü tetikleyicisi ile randevular'],
    contracts: ['Sözleşme, Ödeme & Komisyon', 'fn_sozlesme_imzala() ve fn_odeme_tahsil_et() süreçleri'],
    users: ['Kullanıcılar & Danışmanlar', 'Rol bazlı erişim ve danışman prim tanımları']
  };
  document.getElementById('page-title').textContent = titles[tab][0];
  document.getElementById('page-subtitle').textContent = titles[tab][1];
  document.getElementById('topbar-actions').innerHTML = '';

  if (tab === 'dashboard') renderDashboard();
  else if (tab === 'properties') renderProperties();
  else if (tab === 'authorities') renderAuthorities();
  else if (tab === 'listings') renderListings();
  else if (tab === 'customers') renderCustomers();
  else if (tab === 'appointments') renderAppointments();
  else if (tab === 'contracts') renderContractsArea();
  else if (tab === 'users') renderUsersArea();
}

// 1. GENEL BAKIŞ
async function renderDashboard() {
  const data = await api('/api/dashboard');
  const s = data.stats;
  document.getElementById('content-area').innerHTML = `
    <div class="kpi-grid">
      <div class="kpi-card"><div class="kpi-label">Toplam Gayrimenkul</div><div class="kpi-value">${s.toplam_gayrimenkul}</div></div>
      <div class="kpi-card"><div class="kpi-label">Aktif İlan</div><div class="kpi-value">${s.aktif_ilan}</div></div>
      <div class="kpi-card"><div class="kpi-label">Planlı Randevu</div><div class="kpi-value">${s.bekleyen_randevu}</div></div>
      <div class="kpi-card"><div class="kpi-label">Aktif Sözleşme</div><div class="kpi-value">${s.aktif_sozlesme}</div></div>
      <div class="kpi-card"><div class="kpi-label">Bekleyen Kira Ödemesi</div><div class="kpi-value">${s.bekleyen_odeme}</div></div>
      <div class="kpi-card"><div class="kpi-label">Toplam Ofis Komisyonu</div><div class="kpi-value" style="font-size:19px">${money(s.toplam_komisyon)}</div></div>
    </div>
    <div class="two-col">
      <div class="card">
        <h3 class="card-title">Son İlanlar</h3>
        <div class="table-wrap"><table>
          <thead><tr><th>#</th><th>Tür</th><th>Konum</th><th>Tip</th><th>Fiyat</th><th>Durum</th></tr></thead>
          <tbody>
            ${data.son_ilanlar.map((r) => `
              <tr>
                <td>#${r.ilan_id}</td><td>${esc(r.tur)}</td>
                <td>${esc(r.sehir_adi)} / ${esc(r.ilce_adi)}</td>
                <td>${statusBadge(r.ilan_tipi)}</td><td>${money(r.fiyat)}</td><td>${statusBadge(r.durum)}</td>
              </tr>`).join('')}
          </tbody>
        </table></div>
      </div>
      <div class="card">
        <h3 class="card-title">Son İlan Fiyat Değişiklikleri (Tetikleyici Logu)</h3>
        <div class="table-wrap"><table>
          <thead><tr><th>İlan</th><th>Eski Fiyat</th><th>Yeni Fiyat</th><th>Değiştiren</th><th>Tarih</th></tr></thead>
          <tbody>
            ${data.fiyat_gecmisi.map((f) => `
              <tr>
                <td>#${f.ilan_id} (${esc(f.tur)})</td>
                <td>${money(f.eski_fiyat)}</td><td><strong>${money(f.yeni_fiyat)}</strong></td>
                <td>${esc(f.degistiren)}</td><td>${esc(f.degisim_tarihi)}</td>
              </tr>`).join('')}
          </tbody>
        </table></div>
      </div>
    </div>`;
}

// 2. GAYRİMENKULLER (Arama + Ekleme + Güncelleme + Silme)
function renderProperties() {
  document.getElementById('topbar-actions').innerHTML =
    `<button class="btn btn-primary" onclick="openPropertyModal()">+ Yeni Gayrimenkul Ekle</button>`;
  document.getElementById('content-area').innerHTML = `
    <div class="filter-bar">
      <div class="filter-field"><label>Anahtar Kelime</label><input id="prop-q" placeholder="Adres, mahalle, ilçe..."></div>
      <div class="filter-field"><label>Şehir</label>
        <select id="prop-sehir" onchange="loadPropertiesTable()"><option value="">Tümü</option>
          ${lookups.sehirler.map(s => `<option value="${s.sehir_id}">${esc(s.sehir_adi)}</option>`).join('')}
        </select>
      </div>
      <div class="filter-field"><label>Gayrimenkul Türü (Kalıtım)</label>
        <select id="prop-tur" onchange="loadPropertiesTable()">
          <option value="">Tümü</option><option value="Daire">Daire</option><option value="Villa">Villa</option><option value="Arsa">Arsa</option><option value="Isyeri">Isyeri</option>
        </select>
      </div>
      <div class="filter-field"><label>İlan Tipi</label>
        <select id="prop-ilan-tipi" onchange="loadPropertiesTable()">
          <option value="">Tümü</option><option value="Satilik">Satılık</option><option value="Kiralik">Kiralık</option>
        </select>
      </div>
      <div class="filter-field"><label>Min m²</label><input id="prop-minm2" type="number" placeholder="0"></div>
      <button class="btn btn-primary" onclick="loadPropertiesTable()">Ara (fn_gayrimenkul_ara)</button>
      <button class="btn btn-secondary" onclick="resetPropFilters()">Temizle</button>
    </div>
    <div class="card"><div class="table-wrap" id="prop-table-wrap">Yükleniyor...</div></div>`;
  loadPropertiesTable();
}

function resetPropFilters() {
  ['prop-q', 'prop-sehir', 'prop-tur', 'prop-ilan-tipi', 'prop-minm2'].forEach(id => document.getElementById(id).value = '');
  loadPropertiesTable();
}

async function loadPropertiesTable() {
  const params = new URLSearchParams();
  const q = document.getElementById('prop-q').value.trim();
  const sehir = document.getElementById('prop-sehir').value;
  const tur = document.getElementById('prop-tur').value;
  const ilanTipi = document.getElementById('prop-ilan-tipi').value;
  const minM2 = document.getElementById('prop-minm2').value;
  if (q) params.set('q', q);
  if (sehir) params.set('sehir_id', sehir);
  if (tur) params.set('tur', tur);
  if (ilanTipi) params.set('ilan_tipi', ilanTipi);
  if (minM2) params.set('min_m2', minM2);

  const rows = await api('/api/properties?' + params.toString());
  document.getElementById('prop-table-wrap').innerHTML = `
    <table>
      <thead><tr><th>ID</th><th>Tür</th><th>Konum</th><th>m²</th><th>Alt Tür Detayı</th><th>Mülk Sahibi</th><th>Aktif İlan</th><th>İşlemler</th></tr></thead>
      <tbody>
        ${rows.length ? rows.map(r => `
          <tr>
            <td>#${r.gayrimenkul_id}</td>
            <td>${badge(r.tur, 'badge-blue')}</td>
            <td><strong>${esc(r.sehir_adi)} / ${esc(r.ilce_adi)}</strong><br><small style="color:var(--muted)">${esc(r.mahalle || '')} — ${esc(r.adres)}</small></td>
            <td>${r.metrekare} m²</td>
            <td><small>${esc(r.alt_tur_ozeti)}</small></td>
            <td><small>${esc(r.sahipler)}</small></td>
            <td>${r.aktif_ilan_id ? `${statusBadge(r.ilan_tipi)}<br><strong>${money(r.fiyat)}</strong>` : '<span style="color:var(--muted)">Yok</span>'}</td>
            <td class="actions-cell">
              <button class="btn btn-sm btn-secondary" onclick="openPropertyModal(${r.gayrimenkul_id})">Düzenle</button>
              <button class="btn btn-sm btn-danger" onclick="deleteProperty(${r.gayrimenkul_id})">Sil</button>
            </td>
          </tr>`).join('') : '<tr><td colspan="8">Kayıt bulunamadı.</td></tr>'}
      </tbody>
    </table>`;
}

async function openPropertyModal(id = null) {
  let item = null;
  if (id) item = await api('/api/properties/' + id);
  const ilceOpts = lookups.ilceler.map(i => `<option value="${i.ilce_id}" ${item && item.ilce_id == i.ilce_id ? 'selected' : ''}>${esc(i.ilce_adi)}</option>`).join('');
  const sahipOpts = lookups.sahipler.map(s => `<option value="${s.sahip_id}" ${item && item.sahip_id == s.sahip_id ? 'selected' : ''}>${esc(s.ad_soyad)} (${esc(s.tc_no)})</option>`).join('');
  const tur = item ? item.tur : 'Daire';

  openModal(id ? `Gayrimenkul #${id} Güncelle` : 'Yeni Gayrimenkul Ekle (fn_gayrimenkul_ekle)', `
    <form id="prop-form">
      <div class="form-row">
        <div class="form-group"><label>Tür (Kalıtım Alt Türü)</label>
          <select id="f-tur" ${id ? 'disabled' : ''} onchange="toggleSubtypeFields()">
            <option value="Daire" ${tur==='Daire'?'selected':''}>Daire</option>
            <option value="Villa" ${tur==='Villa'?'selected':''}>Villa</option>
            <option value="Arsa" ${tur==='Arsa'?'selected':''}>Arsa</option>
            <option value="Isyeri" ${tur==='Isyeri'?'selected':''}>İş Yeri</option>
          </select>
        </div>
        <div class="form-group"><label>İlçe</label><select id="f-ilce">${ilceOpts}</select></div>
      </div>
      <div class="form-row">
        <div class="form-group"><label>Mahalle</label><input id="f-mahalle" value="${esc(item?.mahalle || '')}"></div>
        <div class="form-group"><label>Metrekare (m²)</label><input id="f-m2" type="number" step="0.01" min="1" required value="${item?.metrekare || ''}"></div>
      </div>
      <div class="form-row">
        <div class="form-group"><label>Bina Yaşı</label><input id="f-yas" type="number" min="0" value="${item?.bina_yasi ?? 0}"></div>
        <div class="form-group"><label>Adres</label><input id="f-adres" required value="${esc(item?.adres || '')}"></div>
      </div>
      ${!id ? `
      <div class="form-row">
        <div class="form-group"><label>Mülk Sahibi</label><select id="f-sahip">${sahipOpts}</select></div>
        <div class="form-group"><label>Hisse Oranı (%)</label><input id="f-hisse" type="number" min="1" max="100" value="100"></div>
      </div>` : ''}

      <div id="sub-Daire" class="subtype-box">
        <div class="subtype-title">Daire Alt Türü Nitelikleri</div>
        <div class="form-row">
          <div class="form-group"><label>Kat No</label><input id="f-kat-no" type="number" value="${item?.kat_no ?? 2}"></div>
          <div class="form-group"><label>Oda Sayısı</label><input id="f-d-oda" value="${esc(item?.d_oda_sayisi || '3+1')}"></div>
        </div>
        <div class="form-row">
          <label class="checkbox-inline"><input type="checkbox" id="f-asansor" ${item?.asansor_var_mi ? 'checked' : ''}> Asansör Var</label>
          <label class="checkbox-inline"><input type="checkbox" id="f-esyali" ${item?.esyali_mi ? 'checked' : ''}> Eşyalı</label>
        </div>
      </div>

      <div id="sub-Villa" class="subtype-box hidden">
        <div class="subtype-title">Villa Alt Türü Nitelikleri</div>
        <div class="form-row-3">
          <div class="form-group"><label>Bahçe (m²)</label><input id="f-bahce" type="number" value="${item?.bahce_m2 ?? 200}"></div>
          <div class="form-group"><label>Kat Sayısı</label><input id="f-kat-sayisi" type="number" min="1" value="${item?.kat_sayisi ?? 2}"></div>
          <div class="form-group"><label>Oda Sayısı</label><input id="f-v-oda" value="${esc(item?.v_oda_sayisi || '5+1')}"></div>
        </div>
        <label class="checkbox-inline"><input type="checkbox" id="f-havuz" ${item?.havuz_var_mi ? 'checked' : ''}> Yüzme Havuzu Var</label>
      </div>

      <div id="sub-Arsa" class="subtype-box hidden">
        <div class="subtype-title">Arsa Alt Türü Nitelikleri</div>
        <div class="form-row-3">
          <div class="form-group"><label>İmar Durumu</label><input id="f-imar" value="${esc(item?.imar_durumu || 'Konut')}"></div>
          <div class="form-group"><label>Ada No</label><input id="f-ada" value="${esc(item?.ada_no || '101')}"></div>
          <div class="form-group"><label>Parsel No</label><input id="f-parsel" value="${esc(item?.parsel_no || '1')}"></div>
        </div>
      </div>

      <div id="sub-Isyeri" class="subtype-box hidden">
        <div class="subtype-title">İş Yeri Alt Türü Nitelikleri</div>
        <div class="form-group"><label>İş Yeri Tipi</label><input id="f-isyeri-tipi" value="${esc(item?.isyeri_tipi || 'Dükkan')}"></div>
        <div class="form-row">
          <label class="checkbox-inline"><input type="checkbox" id="f-vitrin" ${item?.vitrin_var_mi ? 'checked' : ''}> Vitrin Var</label>
          <label class="checkbox-inline"><input type="checkbox" id="f-depo" ${item?.depo_var_mi ? 'checked' : ''}> Depo Var</label>
        </div>
      </div>

      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">${id ? 'Güncelle' : 'Kaydet'}</button>
      </div>
    </form>`);
  toggleSubtypeFields();

  document.getElementById('prop-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const selTur = document.getElementById('f-tur').value;
    const body = {
      tur: selTur,
      ilce_id: document.getElementById('f-ilce').value,
      mahalle: document.getElementById('f-mahalle').value,
      metrekare: document.getElementById('f-m2').value,
      bina_yasi: document.getElementById('f-yas').value,
      adres: document.getElementById('f-adres').value,
      kat_no: document.getElementById('f-kat-no').value,
      oda_sayisi: selTur === 'Villa' ? document.getElementById('f-v-oda').value : document.getElementById('f-d-oda').value,
      asansor_var_mi: document.getElementById('f-asansor').checked,
      esyali_mi: document.getElementById('f-esyali').checked,
      bahce_m2: document.getElementById('f-bahce').value,
      kat_sayisi: document.getElementById('f-kat-sayisi').value,
      havuz_var_mi: document.getElementById('f-havuz').checked,
      imar_durumu: document.getElementById('f-imar').value,
      ada_no: document.getElementById('f-ada').value,
      parsel_no: document.getElementById('f-parsel').value,
      isyeri_tipi: document.getElementById('f-isyeri-tipi').value,
      vitrin_var_mi: document.getElementById('f-vitrin').checked,
      depo_var_mi: document.getElementById('f-depo').checked
    };
    if (!id) {
      body.sahip_id = document.getElementById('f-sahip').value;
      body.hisse_orani = document.getElementById('f-hisse').value;
    }
    try {
      if (id) {
        await api('/api/properties/' + id, { method: 'PUT', body });
        showToast('Gayrimenkul #' + id + ' güncellendi.');
      } else {
        const res = await api('/api/properties', { method: 'POST', body });
        showToast('Gayrimenkul #' + res.gayrimenkul_id + ' (fn_gayrimenkul_ekle ile) kaydedildi.');
      }
      closeModal();
      await loadLookups();
      loadPropertiesTable();
    } catch (err) {
      showToast(err.message, true);
    }
  });
}

function toggleSubtypeFields() {
  const t = document.getElementById('f-tur').value;
  ['Daire', 'Villa', 'Arsa', 'Isyeri'].forEach(k => {
    document.getElementById('sub-' + k).classList.toggle('hidden', k !== t);
  });
}

async function deleteProperty(id) {
  if (!confirm(`Gayrimenkul #${id} silinsin mi?`)) return;
  try {
    await api('/api/properties/' + id, { method: 'DELETE' });
    showToast('Gayrimenkul #' + id + ' silindi.');
    await loadLookups();
    loadPropertiesTable();
  } catch (err) {
    showToast(err.message, true);
  }
}

// 3. YETKİ SÖZLEŞMELERİ
function renderAuthorities() {
  document.getElementById('topbar-actions').innerHTML =
    `<button class="btn btn-primary" onclick="openAuthorityModal()">+ Yeni Yetki Sözleşmesi</button>`;
  document.getElementById('content-area').innerHTML = `
    <div class="filter-bar">
      <div class="filter-field"><label>Arama</label><input id="auth-q" placeholder="Mülk sahibi veya adres..."></div>
      <div class="filter-field"><label>Durum</label>
        <select id="auth-durum" onchange="loadAuthoritiesTable()">
          <option value="">Tümü</option><option value="Aktif">Aktif</option><option value="Sona_erdi">Sona_erdi</option><option value="Iptal">Iptal</option>
        </select>
      </div>
      <button class="btn btn-primary" onclick="loadAuthoritiesTable()">Ara</button>
    </div>
    <div class="card"><div class="table-wrap" id="auth-table-wrap"></div></div>`;
  loadAuthoritiesTable();
}

async function loadAuthoritiesTable() {
  const p = new URLSearchParams();
  if (document.getElementById('auth-q').value.trim()) p.set('q', document.getElementById('auth-q').value.trim());
  if (document.getElementById('auth-durum').value) p.set('durum', document.getElementById('auth-durum').value);
  const rows = await api('/api/authorities?' + p.toString());
  window._authRows = rows;
  document.getElementById('auth-table-wrap').innerHTML = `
    <table>
      <thead><tr><th>ID</th><th>Gayrimenkul</th><th>Mülk Sahibi</th><th>Tarih Aralığı</th><th>Komisyon %</th><th>Münhasır</th><th>Durum</th><th>İşlemler</th></tr></thead>
      <tbody>
        ${rows.map(r => `
          <tr>
            <td>#${r.yetki_id}</td><td>${esc(r.gayrimenkul_ozet)}</td><td>${esc(r.sahip_ad_soyad)}</td>
            <td>${esc(r.baslangic_tarihi)} → ${esc(r.bitis_tarihi)}</td>
            <td>%${r.komisyon_orani}</td>
            <td>${r.munhasir_mi ? badge('Evet', 'badge-blue') : 'Hayır'}</td>
            <td>${statusBadge(r.durum)}</td>
            <td class="actions-cell">
              <button class="btn btn-sm btn-secondary" onclick="openAuthorityModal(${r.yetki_id})">Düzenle</button>
              <button class="btn btn-sm btn-danger" onclick="cancelAuthority(${r.yetki_id})">İptal Et</button>
            </td>
          </tr>`).join('')}
      </tbody>
    </table>`;
}

function openAuthorityModal(id = null) {
  const item = id ? window._authRows.find(x => x.yetki_id === id) : null;
  const today = new Date().toISOString().slice(0, 10);
  const next6m = new Date(Date.now() + 180 * 86400000).toISOString().slice(0, 10);
  openModal(id ? `Yetki Sözleşmesi #${id} Güncelle` : 'Yeni Yetki Sözleşmesi', `
    <form id="auth-form">
      ${!id ? `
      <div class="form-group"><label>Gayrimenkul</label><select id="a-g">${lookups.gayrimenkuller.map(g => `<option value="${g.gayrimenkul_id}">${esc(g.etiket)}</option>`).join('')}</select></div>
      <div class="form-group"><label>İmzalayan Mülk Sahibi</label><select id="a-s">${lookups.sahipler.map(s => `<option value="${s.sahip_id}">${esc(s.ad_soyad)}</option>`).join('')}</select></div>
      ` : ''}
      <div class="form-row">
        <div class="form-group"><label>Başlangıç Tarihi</label><input id="a-bas" type="date" required value="${item ? item.baslangic_tarihi : today}"></div>
        <div class="form-group"><label>Bitiş Tarihi</label><input id="a-bit" type="date" required value="${item ? item.bitis_tarihi : next6m}"></div>
      </div>
      <div class="form-row">
        <div class="form-group"><label>Komisyon Oranı (%)</label><input id="a-kom" type="number" step="0.1" required value="${item ? item.komisyon_orani : 2}"></div>
        <div class="form-group"><label>Durum</label>
          <select id="a-durum">
            <option value="Aktif" ${!item || item.durum==='Aktif'?'selected':''}>Aktif</option>
            <option value="Sona_erdi" ${item?.durum==='Sona_erdi'?'selected':''}>Sona_erdi</option>
            <option value="Iptal" ${item?.durum==='Iptal'?'selected':''}>Iptal</option>
          </select>
        </div>
      </div>
      <label class="checkbox-inline"><input type="checkbox" id="a-mun" ${item?.munhasir_mi ? 'checked' : ''}> Münhasır Yetki</label>
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">Kaydet</button>
      </div>
    </form>`);
  document.getElementById('auth-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const body = {
      baslangic_tarihi: document.getElementById('a-bas').value,
      bitis_tarihi: document.getElementById('a-bit').value,
      komisyon_orani: document.getElementById('a-kom').value,
      durum: document.getElementById('a-durum').value,
      munhasir_mi: document.getElementById('a-mun').checked
    };
    if (!id) {
      body.gayrimenkul_id = document.getElementById('a-g').value;
      body.sahip_id = document.getElementById('a-s').value;
    }
    try {
      await api(id ? '/api/authorities/' + id : '/api/authorities', { method: id ? 'PUT' : 'POST', body });
      showToast('Yetki sözleşmesi kaydedildi.');
      closeModal();
      loadAuthoritiesTable();
    } catch (err) { showToast(err.message, true); }
  });
}

async function cancelAuthority(id) {
  if (!confirm(`Yetki sözleşmesi #${id} iptal edilsin mi?`)) return;
  try {
    await api('/api/authorities/' + id, { method: 'DELETE' });
    showToast('Yetki sözleşmesi iptal edildi.');
    loadAuthoritiesTable();
  } catch (err) { showToast(err.message, true); }
}

// 4. İLANLAR
function renderListings() {
  document.getElementById('topbar-actions').innerHTML =
    `<button class="btn btn-primary" onclick="openPublishListingModal()">+ İlan Yayınla (fn_ilan_yayinla)</button>`;
  document.getElementById('content-area').innerHTML = `
    <div class="filter-bar">
      <div class="filter-field"><label>Arama</label><input id="lst-q" placeholder="Adres, ilçe veya tür..."></div>
      <div class="filter-field"><label>İlan Tipi</label>
        <select id="lst-tip" onchange="loadListingsTable()"><option value="">Tümü</option><option value="Satilik">Satılık</option><option value="Kiralik">Kiralık</option></select>
      </div>
      <div class="filter-field"><label>Durum</label>
        <select id="lst-durum" onchange="loadListingsTable()"><option value="">Tümü</option><option value="Aktif">Aktif</option><option value="Kapandi">Kapandı</option><option value="Iptal">İptal</option></select>
      </div>
      <button class="btn btn-primary" onclick="loadListingsTable()">Ara</button>
    </div>
    <div class="card"><div class="table-wrap" id="lst-table-wrap"></div></div>`;
  loadListingsTable();
}

async function loadListingsTable() {
  const p = new URLSearchParams();
  if (document.getElementById('lst-q').value.trim()) p.set('q', document.getElementById('lst-q').value.trim());
  if (document.getElementById('lst-tip').value) p.set('ilan_tipi', document.getElementById('lst-tip').value);
  if (document.getElementById('lst-durum').value) p.set('durum', document.getElementById('lst-durum').value);
  const rows = await api('/api/listings?' + p.toString());
  window._lstRows = rows;
  document.getElementById('lst-table-wrap').innerHTML = `
    <table>
      <thead><tr><th>ID</th><th>Gayrimenkul</th><th>Danışman</th><th>Tip</th><th>Fiyat</th><th>Durum</th><th>Tarih</th><th>İşlemler</th></tr></thead>
      <tbody>
        ${rows.map(r => `
          <tr>
            <td>#${r.ilan_id}</td>
            <td><strong>${esc(r.tur)}</strong> (${r.metrekare} m²)<br><small style="color:var(--muted)">${esc(r.sehir_adi)} / ${esc(r.ilce_adi)} — ${esc(r.adres)}</small></td>
            <td>${esc(r.danisman_ad_soyad)}</td>
            <td>${statusBadge(r.ilan_tipi)}</td>
            <td><strong>${money(r.fiyat)}</strong></td>
            <td>${statusBadge(r.durum)}</td>
            <td>${esc(r.ilan_tarihi)}</td>
            <td class="actions-cell">
              <button class="btn btn-sm btn-secondary" onclick="openUpdateListingModal(${r.ilan_id})">Fiyat / Durum</button>
              <button class="btn btn-sm btn-ghost" onclick="viewPriceHistory(${r.ilan_id})">Fiyat Geçmişi</button>
              ${r.durum === 'Aktif' ? `<button class="btn btn-sm btn-danger" onclick="cancelListing(${r.ilan_id})">İptal</button>` : ''}
            </td>
          </tr>`).join('')}
      </tbody>
    </table>`;
}

function openPublishListingModal() {
  openModal('Yeni İlan Yayınla (fn_ilan_yayinla)', `
    <form id="lst-add-form">
      <div class="form-group"><label>Gayrimenkul (Aktif Yetki Sözleşmesi Gereklidir)</label>
        <select id="l-g">${lookups.gayrimenkuller.map(g => `<option value="${g.gayrimenkul_id}">${esc(g.etiket)}</option>`).join('')}</select>
      </div>
      ${currentUser.rol === 'Yonetici' ? `
      <div class="form-group"><label>Danışman</label>
        <select id="l-d">${lookups.danismanlar.map(d => `<option value="${d.danisman_id}">${esc(d.ad_soyad)}</option>`).join('')}</select>
      </div>` : ''}
      <div class="form-row">
        <div class="form-group"><label>İlan Tipi</label><select id="l-tip"><option value="Satilik">Satılık</option><option value="Kiralik">Kiralık</option></select></div>
        <div class="form-group"><label>Fiyat (₺)</label><input id="l-fiyat" type="number" min="1" step="0.01" required></div>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">Yayınla</button>
      </div>
    </form>`);
  document.getElementById('lst-add-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      const res = await api('/api/listings', {
        method: 'POST',
        body: {
          gayrimenkul_id: document.getElementById('l-g').value,
          danisman_id: document.getElementById('l-d')?.value,
          ilan_tipi: document.getElementById('l-tip').value,
          fiyat: document.getElementById('l-fiyat').value
        }
      });
      showToast('İlan #' + res.ilan_id + ' (fn_ilan_yayinla ile) yayınlandı.');
      closeModal();
      await loadLookups();
      loadListingsTable();
    } catch (err) { showToast(err.message, true); }
  });
}

function openUpdateListingModal(id) {
  const item = window._lstRows.find(x => x.ilan_id === id);
  openModal(`İlan #${id} Güncelle (Fiyat Değişikliği Tetikleyiciye Yazılır)`, `
    <form id="lst-upd-form">
      <div class="form-row">
        <div class="form-group"><label>Yeni Fiyat (₺)</label><input id="lu-fiyat" type="number" step="0.01" min="1" required value="${item.fiyat}"></div>
        <div class="form-group"><label>Durum</label>
          <select id="lu-durum">
            <option value="Aktif" ${item.durum==='Aktif'?'selected':''}>Aktif</option>
            <option value="Kapandi" ${item.durum==='Kapandi'?'selected':''}>Kapandi</option>
            <option value="Iptal" ${item.durum==='Iptal'?'selected':''}>Iptal</option>
          </select>
        </div>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">Güncelle</button>
      </div>
    </form>`);
  document.getElementById('lst-upd-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      await api('/api/listings/' + id, {
        method: 'PUT',
        body: { fiyat: document.getElementById('lu-fiyat').value, durum: document.getElementById('lu-durum').value }
      });
      showToast('İlan #' + id + ' güncellendi. Fiyat değiştiyse geçmişe kaydedildi.');
      closeModal();
      await loadLookups();
      loadListingsTable();
    } catch (err) { showToast(err.message, true); }
  });
}

async function viewPriceHistory(id) {
  const rows = await api(`/api/listings/${id}/history`);
  openModal(`İlan #${id} Fiyat Değişiklik Geçmişi`, rows.length ? `
    <table><thead><tr><th>Eski Fiyat</th><th>Yeni Fiyat</th><th>Değiştiren</th><th>Tarih</th></tr></thead>
      <tbody>${rows.map(r => `<tr><td>${money(r.eski_fiyat)}</td><td><strong>${money(r.yeni_fiyat)}</strong></td><td>${esc(r.degistiren)}</td><td>${esc(r.degisim_tarihi)}</td></tr>`).join('')}</tbody>
    </table>` : '<p>Bu ilan için henüz fiyat değişikliği kaydı bulunmamaktadır.</p>');
}

async function cancelListing(id) {
  if (!confirm(`İlan #${id} iptal edilsin mi?`)) return;
  await api('/api/listings/' + id, { method: 'DELETE' });
  showToast('İlan #' + id + ' iptal edildi.');
  await loadLookups();
  loadListingsTable();
}

// 5. MÜŞTERİLER
function renderCustomers() {
  document.getElementById('topbar-actions').innerHTML =
    `<button class="btn btn-primary" onclick="openCustomerModal()">+ Yeni Müşteri Ekle</button>`;
  document.getElementById('content-area').innerHTML = `
    <div class="filter-bar">
      <div class="filter-field"><label>Arama</label><input id="cust-q" placeholder="Ad, soyad veya telefon..."></div>
      <div class="filter-field"><label>Müşteri Tipi</label>
        <select id="cust-tip" onchange="loadCustomersTable()">
          <option value="">Tümü</option><option value="Alici">Alıcı</option><option value="Kiraci">Kiracı</option><option value="Her_ikisi">Her İkisi</option>
        </select>
      </div>
      <button class="btn btn-primary" onclick="loadCustomersTable()">Ara</button>
    </div>
    <div class="card"><div class="table-wrap" id="cust-table-wrap"></div></div>`;
  loadCustomersTable();
}

async function loadCustomersTable() {
  const p = new URLSearchParams();
  if (document.getElementById('cust-q').value.trim()) p.set('q', document.getElementById('cust-q').value.trim());
  if (document.getElementById('cust-tip').value) p.set('musteri_tipi', document.getElementById('cust-tip').value);
  const rows = await api('/api/customers?' + p.toString());
  window._custRows = rows;
  document.getElementById('cust-table-wrap').innerHTML = `
    <table>
      <thead><tr><th>ID</th><th>Ad Soyad</th><th>Telefon</th><th>E-posta</th><th>Tip</th><th>İşlemler</th></tr></thead>
      <tbody>
        ${rows.map(r => `
          <tr>
            <td>#${r.musteri_id}</td><td><strong>${esc(r.ad)} ${esc(r.soyad)}</strong></td>
            <td>${esc(r.telefon)}</td><td>${esc(r.email || '-')}</td><td>${badge(r.musteri_tipi, 'badge-blue')}</td>
            <td class="actions-cell">
              <button class="btn btn-sm btn-secondary" onclick="openCustomerModal(${r.musteri_id})">Düzenle</button>
              <button class="btn btn-sm btn-danger" onclick="deleteCustomer(${r.musteri_id})">Sil</button>
            </td>
          </tr>`).join('')}
      </tbody>
    </table>`;
}

function openCustomerModal(id = null) {
  const item = id ? window._custRows.find(x => x.musteri_id === id) : null;
  openModal(id ? `Müşteri #${id} Güncelle` : 'Yeni Müşteri Ekle', `
    <form id="cust-form">
      <div class="form-row">
        <div class="form-group"><label>Ad</label><input id="c-ad" required value="${esc(item?.ad || '')}"></div>
        <div class="form-group"><label>Soyad</label><input id="c-soyad" required value="${esc(item?.soyad || '')}"></div>
      </div>
      <div class="form-row">
        <div class="form-group"><label>Telefon</label><input id="c-tel" required value="${esc(item?.telefon || '')}"></div>
        <div class="form-group"><label>E-posta</label><input id="c-email" type="email" value="${esc(item?.email || '')}"></div>
      </div>
      <div class="form-group"><label>Müşteri Tipi</label>
        <select id="c-tip">
          <option value="Alici" ${item?.musteri_tipi==='Alici'?'selected':''}>Alıcı</option>
          <option value="Kiraci" ${item?.musteri_tipi==='Kiraci'?'selected':''}>Kiracı</option>
          <option value="Her_ikisi" ${item?.musteri_tipi==='Her_ikisi'?'selected':''}>Her İkisi</option>
        </select>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">Kaydet</button>
      </div>
    </form>`);
  document.getElementById('cust-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      await api(id ? '/api/customers/' + id : '/api/customers', {
        method: id ? 'PUT' : 'POST',
        body: {
          ad: document.getElementById('c-ad').value, soyad: document.getElementById('c-soyad').value,
          telefon: document.getElementById('c-tel').value, email: document.getElementById('c-email').value,
          musteri_tipi: document.getElementById('c-tip').value
        }
      });
      showToast('Müşteri kaydı kaydedildi.');
      closeModal();
      await loadLookups();
      loadCustomersTable();
    } catch (err) { showToast(err.message, true); }
  });
}

async function deleteCustomer(id) {
  if (!confirm(`Müşteri #${id} silinsin mi?`)) return;
  try {
    await api('/api/customers/' + id, { method: 'DELETE' });
    showToast('Müşteri #' + id + ' silindi.');
    await loadLookups();
    loadCustomersTable();
  } catch (err) { showToast(err.message, true); }
}

// 6. RANDEVULAR
function renderAppointments() {
  document.getElementById('topbar-actions').innerHTML =
    `<button class="btn btn-primary" onclick="openAppointmentModal()">+ Yeni Randevu Oluştur</button>`;
  document.getElementById('content-area').innerHTML = `
    <div class="filter-bar">
      <div class="filter-field"><label>Arama</label><input id="app-q" placeholder="Müşteri veya ilçe..."></div>
      <div class="filter-field"><label>Durum</label>
        <select id="app-durum" onchange="loadAppointmentsTable()">
          <option value="">Tümü</option><option value="Planlandi">Planlandi</option><option value="Tamamlandi">Tamamlandi</option><option value="Iptal">Iptal</option>
        </select>
      </div>
      <button class="btn btn-primary" onclick="loadAppointmentsTable()">Ara</button>
    </div>
    <div class="card"><div class="table-wrap" id="app-table-wrap"></div></div>`;
  loadAppointmentsTable();
}

async function loadAppointmentsTable() {
  const p = new URLSearchParams();
  if (document.getElementById('app-q').value.trim()) p.set('q', document.getElementById('app-q').value.trim());
  if (document.getElementById('app-durum').value) p.set('durum', document.getElementById('app-durum').value);
  const rows = await api('/api/appointments?' + p.toString());
  window._appRows = rows;
  document.getElementById('app-table-wrap').innerHTML = `
    <table>
      <thead><tr><th>ID</th><th>Tarih &amp; Saat</th><th>İlan</th><th>Müşteri</th><th>Danışman</th><th>Durum</th><th>İşlemler</th></tr></thead>
      <tbody>
        ${rows.map(r => `
          <tr>
            <td>#${r.randevu_id}</td><td><strong>${esc(r.randevu_zamani)}</strong></td>
            <td>#${r.ilan_id} (${esc(r.ilan_ozet)})</td><td>${esc(r.musteri_ad_soyad)}</td>
            <td>${esc(r.danisman_ad_soyad)}</td><td>${statusBadge(r.durum)}</td>
            <td class="actions-cell">
              <button class="btn btn-sm btn-secondary" onclick="openAppointmentModal(${r.randevu_id})">Güncelle</button>
              <button class="btn btn-sm btn-danger" onclick="deleteAppointment(${r.randevu_id})">Sil</button>
            </td>
          </tr>`).join('')}
      </tbody>
    </table>`;
}

function openAppointmentModal(id = null) {
  const item = id ? window._appRows.find(x => x.randevu_id === id) : null;
  const defDt = new Date(Date.now() + 86400000).toISOString().slice(0, 13) + ':00';
  openModal(id ? `Randevu #${id} Güncelle` : 'Yeni Gösterim Randevusu (Çakışma Tetikleyicili)', `
    <form id="app-form">
      ${!id ? `
      <div class="form-group"><label>Aktif İlan</label><select id="r-ilan">${lookups.aktif_ilanlar.map(i => `<option value="${i.ilan_id}">${esc(i.etiket)}</option>`).join('')}</select></div>
      <div class="form-row">
        <div class="form-group"><label>Müşteri</label><select id="r-musteri">${lookups.musteriler.map(m => `<option value="${m.musteri_id}">${esc(m.ad_soyad)}</option>`).join('')}</select></div>
        <div class="form-group"><label>Danışman</label><input type="text" value="Seçilen ilanın danışmanı" disabled></div>
      </div>` : ''}
      <div class="form-row">
        <div class="form-group"><label>Randevu Zamanı</label><input id="r-zaman" type="datetime-local" required value="${item ? item.randevu_zamani_iso : defDt}"></div>
        ${id ? `<div class="form-group"><label>Durum</label>
          <select id="r-durum">
            <option value="Planlandi" ${item.durum==='Planlandi'?'selected':''}>Planlandi</option>
            <option value="Tamamlandi" ${item.durum==='Tamamlandi'?'selected':''}>Tamamlandi</option>
            <option value="Iptal" ${item.durum==='Iptal'?'selected':''}>Iptal</option>
          </select></div>` : ''}
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">Kaydet</button>
      </div>
    </form>`);
  document.getElementById('app-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      const body = { randevu_zamani: document.getElementById('r-zaman').value };
      if (!id) {
        body.ilan_id = document.getElementById('r-ilan').value;
        body.musteri_id = document.getElementById('r-musteri').value;
      } else {
        body.durum = document.getElementById('r-durum').value;
      }
      await api(id ? '/api/appointments/' + id : '/api/appointments', { method: id ? 'PUT' : 'POST', body });
      showToast('Randevu kaydedildi.');
      closeModal();
      loadAppointmentsTable();
    } catch (err) { showToast(err.message, true); }
  });
}

async function deleteAppointment(id) {
  if (!confirm(`Randevu #${id} silinsin mi?`)) return;
  await api('/api/appointments/' + id, { method: 'DELETE' });
  showToast('Randevu #' + id + ' silindi.');
  loadAppointmentsTable();
}

// 7. SÖZLEŞMELER, ÖDEMELER & KOMİSYONLAR
function renderContractsArea() {
  document.getElementById('topbar-actions').innerHTML =
    `<button class="btn btn-primary" onclick="openSignContractModal()">+ Sözleşme İmzala (fn_sozlesme_imzala)</button>`;
  document.getElementById('content-area').innerHTML = `
    <div class="subtabs">
      <button class="subtab-btn ${contractSubTab==='contracts'?'active':''}" onclick="contractSubTab='contracts';loadContractSubView()">Sözleşmeler</button>
      <button class="subtab-btn ${contractSubTab==='payments'?'active':''}" onclick="contractSubTab='payments';loadContractSubView()">Kira Ödeme Planı</button>
      <button class="subtab-btn ${contractSubTab==='commissions'?'active':''}" onclick="contractSubTab='commissions';loadContractSubView()">Danışman Komisyonları</button>
    </div>
    <div id="contract-sub-content"></div>`;
  loadContractSubView();
}

async function loadContractSubView() {
  document.querySelectorAll('.subtab-btn').forEach(b => b.classList.remove('active'));
  const idx = contractSubTab === 'contracts' ? 0 : contractSubTab === 'payments' ? 1 : 2;
  document.querySelectorAll('.subtab-btn')[idx].classList.add('active');

  if (contractSubTab === 'contracts') {
    const rows = await api('/api/contracts');
    document.getElementById('contract-sub-content').innerHTML = `
      <div class="card"><div class="table-wrap"><table>
        <thead><tr><th>ID</th><th>Tip</th><th>Gayrimenkul</th><th>Müşteri</th><th>Danışman</th><th>Tutar</th><th>Depozito</th><th>İmza / Bitiş</th><th>Durum</th><th>İşlem</th></tr></thead>
        <tbody>
          ${rows.map(r => `
            <tr>
              <td>#${r.sozlesme_id}</td><td>${statusBadge(r.sozlesme_tipi)}</td>
              <td>${esc(r.gayrimenkul_ozet)}</td><td>${esc(r.musteri_ad_soyad)}</td><td>${esc(r.danisman_ad_soyad)}</td>
              <td><strong>${money(r.tutar)}</strong></td><td>${money(r.depozito)}</td>
              <td>${esc(r.imza_tarihi)} ${r.bitis_tarihi ? '→ ' + esc(r.bitis_tarihi) : ''}</td>
              <td>${statusBadge(r.durum)}</td>
              <td class="actions-cell">
                ${r.durum === 'Aktif' ? `<button class="btn btn-sm btn-secondary" onclick="cancelContract(${r.sozlesme_id}, true)">İptal Et</button>` : ''}
                <button class="btn btn-sm btn-danger" onclick="cancelContract(${r.sozlesme_id}, false)" title="Tetikleyici korumasını test et">Sil (Test)</button>
              </td>
            </tr>`).join('')}
        </tbody>
      </table></div></div>`;
  } else if (contractSubTab === 'payments') {
    const rows = await api('/api/payments');
    document.getElementById('contract-sub-content').innerHTML = `
      <div class="card"><div class="table-wrap"><table>
        <thead><tr><th>Ödeme #</th><th>Sözleşme #</th><th>Müşteri</th><th>Vade Tarihi</th><th>Tutar</th><th>Durum</th><th>Ödeme Tarihi / Yöntem</th><th>Gecikme</th><th>İşlem</th></tr></thead>
        <tbody>
          ${rows.map(r => `
            <tr>
              <td>#${r.odeme_id}</td><td>#${r.sozlesme_id}</td><td>${esc(r.musteri_ad_soyad)}</td>
              <td>${esc(r.vade_tarihi)}</td><td><strong>${money(r.tutar)}</strong></td>
              <td>${r.odendi_mi ? badge('Ödendi', 'badge-green') : badge('Bekliyor', 'badge-yellow')}</td>
              <td>${r.odendi_mi ? `${esc(r.odeme_tarihi)} (${esc(r.odeme_yontemi)})` : '-'}</td>
              <td>${money(r.gecikme_tutari)}</td>
              <td>${!r.odendi_mi ? `<button class="btn btn-sm btn-success" onclick="openCollectPaymentModal(${r.odeme_id})">Tahsil Et</button>` : '-'}</td>
            </tr>`).join('')}
        </tbody>
      </table></div></div>`;
  } else {
    const rows = await api('/api/commissions');
    document.getElementById('contract-sub-content').innerHTML = `
      <div class="card"><div class="table-wrap"><table>
        <thead><tr><th>Komisyon #</th><th>Sözleşme #</th><th>Tip</th><th>Danışman</th><th>Taraf</th><th>Ofis Komisyonu</th><th>Danışman Payı</th><th>Tarih</th></tr></thead>
        <tbody>
          ${rows.map(r => `
            <tr>
              <td>#${r.komisyon_id}</td><td>#${r.sozlesme_id}</td><td>${statusBadge(r.sozlesme_tipi)}</td>
              <td>${esc(r.danisman_ad_soyad)}</td><td>${badge(r.taraf, 'badge-blue')}</td>
              <td><strong>${money(r.tutar)}</strong></td><td>${money(r.danisman_payi)}</td><td>${esc(r.hesap_tarihi)}</td>
            </tr>`).join('')}
        </tbody>
      </table></div></div>`;
  }
}

function openSignContractModal() {
  if (!lookups.aktif_ilanlar.length) {
    showToast('Sözleşme imzalanabilecek aktif ilan bulunmuyor.', true);
    return;
  }
  const nextYear = new Date(Date.now() + 365 * 86400000).toISOString().slice(0, 10);
  openModal('Sözleşme İmzala (fn_sozlesme_imzala)', `
    <form id="sign-form">
      <div class="form-group"><label>Aktif İlan</label>
        <select id="sz-ilan" onchange="syncContractFields()">
          ${lookups.aktif_ilanlar.map(i => `<option value="${i.ilan_id}" data-tip="${i.ilan_tipi}" data-fiyat="${i.fiyat}">${esc(i.etiket)} — ${money(i.fiyat)}</option>`).join('')}
        </select>
      </div>
      <div class="form-row">
        <div class="form-group"><label>Müşteri</label><select id="sz-musteri">${lookups.musteriler.map(m => `<option value="${m.musteri_id}">${esc(m.ad_soyad)}</option>`).join('')}</select></div>
        <div class="form-group"><label>Sözleşme Tutarı (₺)</label><input id="sz-tutar" type="number" step="0.01" required></div>
      </div>
      <div id="sz-kira-fields" class="form-row hidden">
        <div class="form-group"><label>Depozito (₺)</label><input id="sz-depozito" type="number" step="0.01"></div>
        <div class="form-group"><label>Bitiş Tarihi (Kira)</label><input id="sz-bitis" type="date" value="${nextYear}"></div>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">Sözleşmeyi İmzala</button>
      </div>
    </form>`);
  syncContractFields();
  document.getElementById('sign-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const sel = document.getElementById('sz-ilan').selectedOptions[0];
    const isKira = sel.dataset.tip === 'Kiralik';
    try {
      const res = await api('/api/contracts', {
        method: 'POST',
        body: {
          ilan_id: sel.value,
          musteri_id: document.getElementById('sz-musteri').value,
          tutar: document.getElementById('sz-tutar').value,
          depozito: isKira ? document.getElementById('sz-depozito').value : null,
          bitis_tarihi: isKira ? document.getElementById('sz-bitis').value : null
        }
      });
      showToast('Sözleşme #' + res.sozlesme_id + ' imzalandı, ilan kapatıldı ve komisyon/ödeme kayıtları oluşturuldu.');
      closeModal();
      await loadLookups();
      loadContractSubView();
    } catch (err) { showToast(err.message, true); }
  });
}

function syncContractFields() {
  const sel = document.getElementById('sz-ilan').selectedOptions[0];
  document.getElementById('sz-tutar').value = sel.dataset.fiyat;
  const isKira = sel.dataset.tip === 'Kiralik';
  document.getElementById('sz-kira-fields').classList.toggle('hidden', !isKira);
  if (isKira) document.getElementById('sz-depozito').value = Number(sel.dataset.fiyat) * 2;
}

function openCollectPaymentModal(id) {
  const today = new Date().toISOString().slice(0, 10);
  openModal(`Ödeme #${id} Tahsil Et (fn_odeme_tahsil_et)`, `
    <form id="pay-form">
      <div class="form-row">
        <div class="form-group"><label>Ödeme Yöntemi</label>
          <select id="p-yontem"><option value="Havale">Havale</option><option value="Kart">Kart</option><option value="Nakit">Nakit</option></select>
        </div>
        <div class="form-group"><label>Ödeme Tarihi</label><input id="p-tarih" type="date" required value="${today}"></div>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-success">Tahsilatı Onayla</button>
      </div>
    </form>`);
  document.getElementById('pay-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      const res = await api(`/api/payments/${id}/collect`, {
        method: 'POST',
        body: { odeme_yontemi: document.getElementById('p-yontem').value, odeme_tarihi: document.getElementById('p-tarih').value }
      });
      showToast(`Ödeme #${id} tahsil edildi. Hesaplanan gecikme: ${money(res.gecikme_tutari)}`);
      closeModal();
      loadContractSubView();
    } catch (err) { showToast(err.message, true); }
  });
}

async function cancelContract(id, isIptal) {
  try {
    await api(`/api/contracts/${id}${isIptal ? '?iptal=true' : ''}`, { method: 'DELETE' });
    showToast('Sözleşme #' + id + ' iptal edildi.');
    loadContractSubView();
  } catch (err) { showToast(err.message, true); }
}

// 8. KULLANICILAR & DANIŞMANLAR
function renderUsersArea() {
  document.getElementById('topbar-actions').innerHTML =
    `<button class="btn btn-primary" onclick="openUserModal()">+ Yeni Kullanıcı Ekle</button>`;
  document.getElementById('content-area').innerHTML = `
    <div class="subtabs">
      <button class="subtab-btn ${userSubTab==='users'?'active':''}" onclick="userSubTab='users';loadUsersSubView()">Kullanıcı Hesapları</button>
      <button class="subtab-btn ${userSubTab==='advisors'?'active':''}" onclick="userSubTab='advisors';loadUsersSubView()">Danışmanlar</button>
    </div>
    <div id="users-sub-content"></div>`;
  loadUsersSubView();
}

async function loadUsersSubView() {
  document.querySelectorAll('.subtab-btn').forEach(b => b.classList.remove('active'));
  document.querySelectorAll('.subtab-btn')[userSubTab === 'users' ? 0 : 1].classList.add('active');
  if (userSubTab === 'users') {
    const rows = await api('/api/users');
    window._userRows = rows;
    document.getElementById('users-sub-content').innerHTML = `
      <div class="card"><div class="table-wrap"><table>
        <thead><tr><th>ID</th><th>Kullanıcı Adı</th><th>Rol</th><th>Bağlı Danışman</th><th>Durum</th><th>Son Giriş</th><th>İşlem</th></tr></thead>
        <tbody>
          ${rows.map(r => `
            <tr>
              <td>#${r.kullanici_id}</td><td><strong>${esc(r.kullanici_adi)}</strong></td>
              <td>${statusBadge(r.rol)}</td><td>${esc(r.danisman_ad_soyad)}</td>
              <td>${r.aktif_mi ? badge('Aktif', 'badge-green') : badge('Pasif', 'badge-red')}</td>
              <td>${esc(r.son_giris || '-')}</td>
              <td class="actions-cell">
                <button class="btn btn-sm btn-secondary" onclick="openUserModal(${r.kullanici_id})">Düzenle</button>
                ${r.aktif_mi ? `<button class="btn btn-sm btn-danger" onclick="deactivateUser(${r.kullanici_id})">Pasife Al</button>` : ''}
              </td>
            </tr>`).join('')}
        </tbody>
      </table></div></div>`;
  } else {
    const rows = await api('/api/advisors');
    document.getElementById('users-sub-content').innerHTML = `
      <div class="card"><div class="table-wrap"><table>
        <thead><tr><th>ID</th><th>Ad Soyad</th><th>Telefon</th><th>E-posta</th><th>Prim Oranı</th><th>İşe Giriş</th></tr></thead>
        <tbody>
          ${rows.map(r => `<tr><td>#${r.danisman_id}</td><td><strong>${esc(r.ad)} ${esc(r.soyad)}</strong></td><td>${esc(r.telefon)}</td><td>${esc(r.email)}</td><td>%${r.prim_orani}</td><td>${esc(r.ise_giris_tarihi)}</td></tr>`).join('')}
        </tbody>
      </table></div></div>`;
  }
}

function openUserModal(id = null) {
  const item = id ? window._userRows.find(x => x.kullanici_id === id) : null;
  openModal(id ? `Kullanıcı #${id} Güncelle` : 'Yeni Kullanıcı Ekle', `
    <form id="usr-form">
      <div class="form-row">
        <div class="form-group"><label>Kullanıcı Adı</label><input id="u-ad" ${id ? 'disabled' : ''} required value="${esc(item?.kullanici_adi || '')}"></div>
        <div class="form-group"><label>Şifre ${id ? '(Boş bırakılabilir)' : ''}</label><input id="u-sifre" type="password" ${id ? '' : 'required'}></div>
      </div>
      <div class="form-row">
        <div class="form-group"><label>Rol</label>
          <select id="u-rol"><option value="Danisman" ${item?.rol==='Danisman'?'selected':''}>Danışman</option><option value="Yonetici" ${item?.rol==='Yonetici'?'selected':''}>Yönetici</option></select>
        </div>
        <div class="form-group"><label>Danışman (Danışman rolü için)</label>
          <select id="u-danisman"><option value="">Seçilmedi</option>${lookups.danismanlar.map(d => `<option value="${d.danisman_id}" ${item?.danisman_id==d.danisman_id?'selected':''}>${esc(d.ad_soyad)}</option>`).join('')}</select>
        </div>
      </div>
      ${id ? `<label class="checkbox-inline"><input type="checkbox" id="u-aktif" ${item?.aktif_mi ? 'checked' : ''}> Aktif Kullanıcı</label>` : ''}
      <div class="modal-footer">
        <button type="button" class="btn btn-secondary" onclick="closeModal()">Vazgeç</button>
        <button type="submit" class="btn btn-primary">Kaydet</button>
      </div>
    </form>`);
  document.getElementById('usr-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    try {
      await api(id ? '/api/users/' + id : '/api/users', {
        method: id ? 'PUT' : 'POST',
        body: {
          kullanici_adi: document.getElementById('u-ad').value,
          sifre: document.getElementById('u-sifre').value || null,
          rol: document.getElementById('u-rol').value,
          danisman_id: document.getElementById('u-danisman').value || null,
          aktif_mi: id ? document.getElementById('u-aktif').checked : true
        }
      });
      showToast('Kullanıcı kaydedildi.');
      closeModal();
      loadUsersSubView();
    } catch (err) { showToast(err.message, true); }
  });
}

async function deactivateUser(id) {
  if (!confirm(`Kullanıcı #${id} pasife alınsın mı?`)) return;
  await api('/api/users/' + id, { method: 'DELETE' });
  showToast('Kullanıcı #' + id + ' pasife alındı (İş Kuralı 30).');
  loadUsersSubView();
}

function openModal(title, html) {
  document.getElementById('modal-title').textContent = title;
  document.getElementById('modal-body').innerHTML = html;
  document.getElementById('modal-backdrop').classList.remove('hidden');
}

function closeModal() {
  document.getElementById('modal-backdrop').classList.add('hidden');
}
