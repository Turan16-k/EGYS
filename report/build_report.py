#!/usr/bin/env python3
"""
EGYS BSM 211 Proje Raporu (Rapor.pdf) olusturucu.
Playwright Chromium PDF motoru ile HTML + CSS -> Rapor.pdf uretir.
Grup bilgileri guncellendiginde tekrar calistirilarak PDF aninda yenilenebilir.
"""

import html
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent.parent
REPORT_DIR = ROOT / "report"
SCREENSHOTS_DIR = REPORT_DIR / "screenshots"

# Grup uyeleri (Kullanicidan gelen bilgilerle guncellenebilir)
GROUP_MEMBERS = [
    {"ad": "Abdurrahman Turan", "soyad": "Özcan", "no": "B251210043", "email": "abdurrahman.ozcan@ogr.sakarya.edu.tr"},
    {"ad": "Sevilay", "soyad": "Bayram", "no": "Y255012065", "email": "sevilay.bayram1@ogr.sakarya.edu.tr"},
]


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def img_uri(path: Path) -> str:
    return path.resolve().as_uri()


def build_html() -> str:
    sql_schema = html.escape(read_text(ROOT / "sql" / "01_schema.sql"))
    sql_functions = html.escape(read_text(ROOT / "sql" / "02_functions.sql"))
    sql_triggers = html.escape(read_text(ROOT / "sql" / "03_triggers.sql"))
    sql_seed = html.escape(read_text(ROOT / "sql" / "04_seed_data.sql"))

    java_db = html.escape(read_text(ROOT / "src" / "com" / "egys" / "Database.java"))
    java_auth = html.escape(read_text(ROOT / "src" / "com" / "egys" / "AuthHandler.java"))
    java_api = html.escape(read_text(ROOT / "src" / "com" / "egys" / "ApiHandler.java"))
    java_main = html.escape(read_text(ROOT / "src" / "com" / "egys" / "Main.java"))

    members_rows = "\n".join(
        f"<tr><td>{i}</td><td>{html.escape(m['no'])}</td><td>{html.escape(m['ad'])}</td>"
        f"<td>{html.escape(m['soyad'])}</td><td>{html.escape(m['email'])}</td></tr>"
        for i, m in enumerate(GROUP_MEMBERS, 1)
    )

    screenshots = [
        ("01_dashboard.png", "Şekil 3: Sistem Giriş Sonrası Genel Bakış (Dashboard) ve Fiyat Değişiklik Logu"),
        ("02_arama.png", "Şekil 4: Arama İşlemi — fn_gayrimenkul_ara() ile Filtreli Gayrimenkul Arama"),
        ("03_ekleme.png", "Şekil 5: Ekleme İşlemi — fn_gayrimenkul_ekle() ile Kalıtımlı Gayrimenkul Ekleme Formu"),
        ("04_ekleme_sonuc.png", "Şekil 6: Ekleme İşlemi Sonucu — Veritabanına Başarılı Kayıt Bildirimi"),
        ("05_guncelleme.png", "Şekil 7: Güncelleme İşlemi — İlan Fiyat Güncelleme ve Tetikleyici Tabanlı Fiyat Geçmişi"),
        ("06_silme_tetikleyici.png", "Şekil 8: Silme İşlemi — Gayrimenkul Kaydının Silinmesi"),
        ("06b_tetikleyici_koruma.png", "Şekil 9: Tetikleyici Koruması — Sözleşme Fiziksel Silme Engeli (trg_sozlesme_silme_engelle)"),
        ("07_sozlesme_odeme.png", "Şekil 10: Sözleşme İmzalama (fn_sozlesme_imzala) ve Kira Ödeme Planı / Tahsilat"),
    ]

    screenshot_blocks = []
    for fname, caption in screenshots:
        p = SCREENSHOTS_DIR / fname
        if p.exists():
            screenshot_blocks.append(
                f"""
                <div class="figure">
                  <img src="{img_uri(p)}" alt="{html.escape(caption)}" />
                  <div class="caption">{html.escape(caption)}</div>
                </div>
                """
            )

    er_diagram_uri = img_uri(REPORT_DIR / "er_diyagram.png")
    schema_diagram_uri = img_uri(REPORT_DIR / "iliskisel_sema.png")

    return f"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<style>
@page {{
  size: A4;
  margin: 16mm 15mm 18mm 15mm;
}}
body {{
  font-family: "Helvetica Neue", Helvetica, Arial, sans-serif;
  font-size: 10pt;
  line-height: 1.48;
  color: #0f172a;
}}
.cover {{
  page-break-after: always;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  min-height: 210mm;
  border: 1.5px solid #cbd5e1;
  border-radius: 10px;
  padding: 14mm 14mm;
  background: linear-gradient(180deg, #f8fafc 0%, #ffffff 45%);
}}
.cover-top {{ text-align: center; }}
.uni {{ font-size: 13pt; font-weight: 700; color: #1e3a8a; letter-spacing: 0.4px; }}
.dept {{ font-size: 11pt; font-weight: 600; color: #334155; margin-top: 4px; }}
.course {{ font-size: 12pt; font-weight: 700; color: #0f172a; margin-top: 10mm; }}
.project-title {{ font-size: 20pt; font-weight: 800; color: #1d4ed8; margin-top: 8px; line-height: 1.25; }}
.project-sub {{ font-size: 11pt; color: #475569; margin-top: 8px; }}
.meta-box {{ margin-top: 8mm; }}
.meta-box h3 {{ font-size: 10.5pt; color: #1e3a8a; margin-bottom: 6px; border-bottom: 1px solid #cbd5e1; padding-bottom: 4px; }}
table {{ width: 100%; border-collapse: collapse; margin: 8px 0 14px; font-size: 9pt; }}
th, td {{ border: 1px solid #cbd5e1; padding: 6px 8px; text-align: left; vertical-align: top; }}
th {{ background: #f1f5f9; font-weight: 700; color: #1e293b; }}
h1 {{ font-size: 15pt; color: #1e3a8a; border-bottom: 2px solid #1d4ed8; padding-bottom: 4px; margin-top: 18px; page-break-after: avoid; }}
h2 {{ font-size: 12pt; color: #0f172a; margin-top: 14px; margin-bottom: 6px; page-break-after: avoid; }}
h3 {{ font-size: 10.5pt; color: #1e40af; margin-top: 10px; margin-bottom: 4px; page-break-after: avoid; }}
ul, ol {{ margin: 4px 0 10px 18px; padding: 0; }}
li {{ margin-bottom: 3px; }}
.code-block {{
  background: #f8fafc;
  border: 1px solid #e2e8f0;
  border-left: 3px solid #1d4ed8;
  border-radius: 4px;
  padding: 8px 10px;
  font-family: Menlo, Monaco, Consolas, monospace;
  font-size: 7.4pt;
  line-height: 1.35;
  white-space: pre-wrap;
  word-break: break-word;
  margin-bottom: 12px;
}}
.schema-grid {{
  display: block;
}}
.figure {{
  text-align: center;
  margin: 12px 0 16px;
  page-break-inside: avoid;
}}
.figure img {{
  max-width: 100%;
  max-height: 195mm;
  border: 1px solid #cbd5e1;
  border-radius: 6px;
}}
.caption {{
  font-size: 8.8pt;
  color: #475569;
  font-weight: 600;
  margin-top: 5px;
}}
.page-break {{ page-break-before: always; }}
@page er {{ size: A4 landscape; margin: 12mm 10mm 14mm 10mm; }}
.landscape-page {{ page: er; page-break-before: always; page-break-after: always; text-align: center; }}
.landscape-page img {{ width: 100%; max-height: 165mm; object-fit: contain; }}
.landscape-page .caption {{ font-size: 8.5pt; margin-top: 4px; }}
.note-box {{
  background: #eff6ff;
  border: 1px solid #bfdbfe;
  border-radius: 6px;
  padding: 9px 12px;
  margin: 8px 0 12px;
  font-size: 9.2pt;
}}
</style>
</head>
<body>

<!-- KAPAK SAYFASI -->
<div class="cover">
  <div class="cover-top">
    <div class="uni">SAKARYA ÜNİVERSİTESİ</div>
    <div class="dept">BİLGİSAYAR VE BİLİŞİM BİLİMLERİ FAKÜLTESİ — BİLGİSAYAR MÜHENDİSLİĞİ BÖLÜMÜ</div>
    <div class="course">BSM 211 VERİTABANI YÖNETİM SİSTEMLERİ PROJE ÇALIŞMASI</div>
    <div class="project-title">Emlak ve Gayrimenkul Yönetim Sistemi (EGYS)</div>
    <div class="project-sub">PostgreSQL 18 (Database-First) ve Java 17 JDBC Tabanlı Web Uygulaması</div>
  </div>

  <div class="meta-box">
    <h3>Proje Grubu Bilgileri</h3>
    <table>
      <thead>
        <tr><th>#</th><th>Öğrenci Numarası</th><th>Adı</th><th>Soyadı</th><th>E-posta</th></tr>
      </thead>
      <tbody>
        {members_rows}
      </tbody>
    </table>

    <h3>Proje Teknik Özeti</h3>
    <table>
      <tbody>
        <tr><th style="width:32%">Veritabanı Yönetim Sistemi</th><td>PostgreSQL 18 (Database-First Yaklaşımı)</td></tr>
        <tr><th>Tablo Sayısı ve Kalıtım</th><td>22 Tablo — Ayrık ve Zorunlu Genelleme (gayrimenkul → daire, villa, arsa, isyeri)</td></tr>
        <tr><th>İşlev / Saklı Yordam &amp; Tetikleyici</th><td>5 Uygulama İşlevi, 8 Tetikleyici Fonksiyonu (13 Tetikleyici)</td></tr>
        <tr><th>Uygulama Teknolojisi</th><td>OpenJDK 17 (HttpServer + JDBC) ve HTML/CSS/JavaScript Web Arayüzü</td></tr>
        <tr><th>Kaynak Kod Deposu (GitHub)</th><td>https://github.com/Turan16-k/EGYS</td></tr>
        <tr><th>Teslim Tarihi</th><td>13 Aralık 2026</td></tr>
      </tbody>
    </table>
  </div>

  <div style="text-align:center; font-size:9pt; color:#64748b;">
    Sakarya, Aralık 2026
  </div>
</div>

<!-- a) UYGULAMANIN KISA TANITIMI VE İŞ KURALLARI -->
<h1>a) Uygulamanın Kısa Tanıtımı ve İş Kuralları</h1>

<h2>1. Uygulamanın Tanıtımı</h2>
<p>
  <strong>Emlak ve Gayrimenkul Yönetim Sistemi (EGYS)</strong>, bir emlak ofisinin gayrimenkul portföyünü,
  mülkiyet ve yetki süreçlerini, ilanları, müşterileri, gösterim randevularını, satış ve kira sözleşmelerini,
  kira tahsilatlarını ve danışman komisyonlarını tek bir <strong>PostgreSQL</strong> veritabanı üzerinden
  yöneten <strong>Database-First</strong> yaklaşımlı bir yazılımdır. Kullanıcı rolleri <em>Yönetici</em>
  (tüm kayıtlar, kullanıcı yönetimi, raporlar) ve <em>Danışman</em> (kendi ilan, randevu, sözleşme ve komisyonları)
  olarak ayrılır.
</p>
<p>
  <strong>Temel iş akışı:</strong> Gayrimenkul, hissedarlarıyla kaydedilir → ofis ile mülk sahibi arasında yetki
  sözleşmesi imzalanır → danışman ilan açar (fiyat değişiklikleri tetikleyici ile geçmişe yazılır) → müşteriler için
  gösterim randevusu alınır → satış veya kira sözleşmesi imzalanır, ilan otomatik kapanır → kirada aylık ödeme planı
  oluşur → komisyonlar hesaplanır.
</p>
<p>
  <strong>Uygulama modülleri:</strong> Gayrimenkul, yetki sözleşmesi, ilan, müşteri, randevu, sözleşme/ödeme ve
  kullanıcı modüllerinin her biri arama, ekleme, silme (veya iptal) ve güncelleme işlemlerini içerir.
</p>

<h2>2. İş Kuralları</h2>
<h3>A. Konum</h3>
<ol>
  <li>Her şehirde birden çok ilçe bulunur; her ilçe tek bir şehre bağlıdır.</li>
  <li>Her gayrimenkul tek bir ilçede bulunur.</li>
</ol>
<h3>B. Gayrimenkul ve Mülkiyet</h3>
<ol start="3">
  <li>Her gayrimenkulün bir veya daha fazla sahibi (hissedarı) olabilir; sahiplik <em>hisse oranı</em> ile tutulur.</li>
  <li>Bir gayrimenkulün hisse oranlarının toplamı %100 olmalıdır (veritabanında, işlem sonunda çalışan ertelenmiş kısıt tetikleyicisiyle zorlanır; sahipsiz gayrimenkul kaydedilemez). Bir mülk sahibi birden çok gayrimenkulde hissedar olabilir.</li>
  <li>Her gayrimenkul daire, villa, arsa veya iş yerinden <strong>yalnızca biri</strong> olmak zorundadır (ayrık ve zorunlu genelleme).</li>
  <li>Gayrimenkulün metrekaresi sıfırdan büyük olmalıdır.</li>
  <li>Bir gayrimenkul birden çok özelliğe (klima, balkon, güvenlik vb.) sahip olabilir; bir özellik birden çok gayrimenkulde bulunabilir.</li>
  <li>Bir gayrimenkulün birden çok fotoğrafı olabilir; her fotoğraf tek bir gayrimenkule aittir.</li>
  <li>Mülk sahibinin TC kimlik numarası benzersizdir.</li>
</ol>
<h3>C. Yetki Sözleşmesi</h3>
<ol start="10">
  <li>Bir gayrimenkul için ilan açılabilmesi için o gayrimenkule ait <strong>geçerli (aktif) bir yetki sözleşmesi</strong> bulunmalıdır.</li>
  <li>Yetki sözleşmesi; imzalayan mülk sahibi, başlangıç ve bitiş tarihi, komisyon oranı ve münhasırlık bilgisini içerir. Bitiş tarihi başlangıçtan sonra olmalıdır.</li>
  <li>Bir gayrimenkul için aynı anda yalnızca bir aktif yetki sözleşmesi bulunabilir.</li>
</ol>
<h3>D. İlan</h3>
<ol start="13">
  <li>Bir gayrimenkul zaman içinde birden çok ilana konu olabilir; ancak aynı anda yalnızca <strong>bir aktif ilanı</strong> bulunabilir.</li>
  <li>İlan tipi “Satılık” veya “Kiralık” olmalıdır; durum “Aktif”, “Kapandı” veya “İptal” değerlerinden biridir.</li>
  <li>Her ilan tek bir danışmana ve tek bir yetki sözleşmesine bağlıdır. İlan fiyatı sıfırdan büyük olmalıdır.</li>
  <li>İlan fiyatı değiştiğinde eski ve yeni fiyat, değişiklik tarihi ve değiştiren kullanıcı ile birlikte fiyat geçmişine kaydedilir.</li>
</ol>
<h3>E. Randevu</h3>
<ol start="17">
  <li>Müşteri, bir ilan için gösterim randevusu alabilir; bir müşteri birden çok randevu alabilir. Randevudaki danışman, ilanın danışmanıdır ve yeni randevu yalnızca <strong>Aktif</strong> bir ilan için planlanabilir (kapanmış veya iptal edilmiş ilana randevu verilemez; geçmiş randevuların durumu ilan kapandıktan sonra da güncellenebilir).</li>
  <li>Bir danışmanın aynı tarih ve saatte birden fazla geçerli randevusu olamaz (bir randevu 1 saat sürer, çakışan randevular reddedilir). <strong>İptal edilmiş</strong> randevular çakışma sayılmaz; iptal edilen saate yeni randevu verilebilir.</li>
  <li>Randevu durumu “Planlandı”, “Tamamlandı” veya “İptal” olabilir.</li>
</ol>
<h3>F. Sözleşme</h3>
<ol start="20">
  <li>Bir ilanın aynı anda en fazla bir geçerli (iptal edilmemiş) sözleşmesi olabilir; sözleşme iptal edilirse aynı ilana yeni sözleşme yapılabilir. Her sözleşme bir ilana, bir müşteriye ve bir danışmana bağlıdır; sözleşmenin danışmanı ilanın danışmanıdır.</li>
  <li>Sözleşme tipi “Satış” veya “Kira” olmalıdır; kira sözleşmesinde bitiş tarihi zorunludur. Depozito yalnızca kira sözleşmesinde bulunabilir.</li>
  <li>Sözleşme imzalandığında ilan durumu otomatik olarak “Kapandı” olur. Sözleşme iptal edilirse ve aynı gayrimenkul için başka aktif ilan yoksa ve yetki sözleşmesi hâlâ geçerliyse ilan yeniden “Aktif” olur.</li>
  <li>Sözleşmeler fiziksel olarak silinmez; durumu “Aktif”, “Sona Erdi” veya “İptal” olarak izlenir.</li>
</ol>
<h3>G. Ödeme ve Komisyon</h3>
<ol start="24">
  <li>Kira sözleşmesi için sözleşme süresindeki her ay için bir ödeme kaydı oluşturulur; satış sözleşmelerinde ödeme planı oluşturulmaz.</li>
  <li>Ödeme yapıldığında ödeme tarihi ve ödeme yöntemi girilir, “ödendi” işaretlenir. Vadesi geçen ödemelerde gecikme tutarı hesaplanır.</li>
  <li>Mali kayıtlar (sözleşme, ödeme, komisyon) silme zinciriyle yok edilmez; ilişkili kaydı olan sözleşme silinemez.</li>
  <li>Satış sözleşmesinde komisyon, yetki sözleşmesindeki oran üzerinden hem satıcıdan hem alıcıdan alınır (iki kayıt). Kira sözleşmesinde ev sahibinden bir aylık kira bedeli kadar tek komisyon alınır.</li>
  <li>Her danışmanın bir prim oranı (%) vardır; danışman payı = komisyon tutarı × prim oranı olarak hesaplanır. Bir sözleşmede aynı taraftan yalnızca bir komisyon kaydı bulunur.</li>
</ol>
<h3>H. Kullanıcı</h3>
<ol start="29">
  <li>Her kullanıcının benzersiz bir kullanıcı adı ve rolü (Yönetici veya Danışman) vardır. Danışman rolündeki kullanıcı bir danışman kaydına bağlıdır.</li>
  <li>Kullanıcılar silinmez, pasife alınır (geçmiş kayıtların izlenebilirliği için).</li>
</ol>

<!-- b) VARLIK BAĞINTI MODELİ VE İLİŞKİSEL ŞEMA -->
<h1 class="page-break">b) Varlık Bağıntı Modeli (Crow’s Foot, Kalıtım) ve İlişkisel Şema</h1>

<h2>1. Kalıtım (Genelleme) Yapısı</h2>
<p>
  <strong>Üst tür:</strong> <code>gayrimenkul</code> &nbsp;|&nbsp; <strong>Alt türler:</strong> <code>daire</code>, <code>villa</code>, <code>arsa</code>, <code>isyeri</code>.
  Genelleme <strong>ayrık (disjoint, d)</strong> ve <strong>zorunlu (total, çift çizgi)</strong> tiptedir: her gayrimenkul alt türlerden
  tam olarak birine aittir. Her alt tablonun birincil anahtarı (<code>gayrimenkul_id</code>) aynı zamanda üst tabloya
  <code>ON DELETE CASCADE</code> yabancı anahtardır. Üst tablodaki <code>tur</code> sütunu ayırt edici niteliktir; alt tablo
  kayıtlarının bu değerle uyumu ve ayrıklık kuralı tetikleyici (<code>fn_trg_alt_tur_dogrula</code>) ile denetlenir.
</p>

<h2>2. Kavramsal Varlık-Bağıntı (VB) Diyagramı</h2>
<p>
  Şekil 1, <em>kavramsal</em> modeli gösterir: varlıklar ve <strong>adlandırılmış ilişkiler</strong> (eşkenar dörtgen), çokluklar (1, N, M),
  katılım türü (çift çizgi: zorunlu, tek çizgi: isteğe bağlı) ve ayrık-zorunlu kalıtım. Kavramsal modelde yabancı anahtar sütunları ve ara
  tablolar <strong>yer almaz</strong>; çoka-çok ilişkiler doğrudan gösterilir: <em>Gayrimenkul — hissedardır — Mülk Sahibi</em> (ilişkinin niteliği
  <code>hisse_orani</code>) ve <em>Gayrimenkul — sahiptir — Özellik</em>. Bu iki ilişki, ilişkisel şemada sırasıyla
  <code>gayrimenkul_sahiplik</code> ve <code>gayrimenkul_ozellik</code> ara tablolarına dönüşür (Şekil 2).
  Sayfa yönü bu şekil için yataydır.
</p>

<div class="landscape-page">
  <img src="{er_diagram_uri}" alt="Kavramsal Varlık-Bağıntı Diyagramı" />
  <div class="caption">Şekil 1: EGYS Kavramsal Varlık-Bağıntı (VB) Diyagramı — altı çizili: tanımlayıcı (anahtar) nitelik; çift çizgi: zorunlu katılım; (d): ayrık ve zorunlu genelleme; yeşil not: ilişkinin kendi niteliği. Bir ilan zaman içinde birden çok (iptal edilmiş) sözleşmeye konu olabilir, aynı anda en çok bir geçerli sözleşmesi vardır.</div>
</div>

<h2>3. İlişkisel Şema Diyagramı (Tablo Görünümü)</h2>
<p>
  Şekil 2, kavramsal modelin 22 tabloya dönüştürülmüş halidir (Crow’s Foot gösterimi). Birincil anahtar PK, yabancı anahtar FK,
  benzersiz sütun UQ, kısmi benzersiz indeks UQ* ile belirtilmiştir. Diyagram, çalışan PostgreSQL şemasından otomatik üretilir
  (<code>report/build_schema_diagram.py</code>).
</p>
<div class="figure">
  <img src="{schema_diagram_uri}" alt="İlişkisel Şema Diyagramı" />
  <div class="caption">Şekil 2: EGYS İlişkisel Şema Diyagramı (22 tablo, Crow’s Foot gösterimi)</div>
</div>

<h2>4. İlişkisel Şema (Metinsel Gösterim — 22 Tablo)</h2>
<p><em>Gösterim: PK birincil anahtar, FK yabancı anahtar, UQ benzersiz, NN boş olamaz, CK kontrol kısıtı.</em></p>
<div class="code-block">sehir(sehir_id INT PK, sehir_adi VARCHAR(50) NN UQ)
ilce(ilce_id INT PK, ilce_adi VARCHAR(50) NN, sehir_id INT NN FK -&gt; sehir(sehir_id), UQ(ilce_adi, sehir_id))
mulk_sahibi(sahip_id INT PK, ad VARCHAR(50) NN, soyad VARCHAR(50) NN, tc_no CHAR(11) NN UQ, telefon VARCHAR(15) NN, email VARCHAR(100))
gayrimenkul(gayrimenkul_id INT PK, adres VARCHAR(250) NN, mahalle VARCHAR(80), metrekare NUMERIC(10,2) NN CK(&gt;0), bina_yasi INT CK(&gt;=0), tur VARCHAR(10) NN CK(IN ('Daire','Villa','Arsa','Isyeri')), kayit_tarihi DATE NN, ilce_id INT NN FK -&gt; ilce(ilce_id))
daire(gayrimenkul_id INT PK FK -&gt; gayrimenkul ON DELETE CASCADE, kat_no INT NN, oda_sayisi VARCHAR(10) NN, asansor_var_mi BOOLEAN NN, esyali_mi BOOLEAN NN)
villa(gayrimenkul_id INT PK FK -&gt; gayrimenkul ON DELETE CASCADE, bahce_m2 NUMERIC(10,2), havuz_var_mi BOOLEAN NN, kat_sayisi INT NN CK(&gt;0), oda_sayisi VARCHAR(10) NN)
arsa(gayrimenkul_id INT PK FK -&gt; gayrimenkul ON DELETE CASCADE, imar_durumu VARCHAR(30) NN, ada_no VARCHAR(10) NN, parsel_no VARCHAR(10) NN)
isyeri(gayrimenkul_id INT PK FK -&gt; gayrimenkul ON DELETE CASCADE, isyeri_tipi VARCHAR(30) NN, vitrin_var_mi BOOLEAN NN, depo_var_mi BOOLEAN NN)
gayrimenkul_sahiplik(gayrimenkul_id INT FK -&gt; gayrimenkul ON DELETE CASCADE, sahip_id INT FK -&gt; mulk_sahibi, hisse_orani NUMERIC(5,2) NN CK(&gt;0 AND &lt;=100), PK(gayrimenkul_id, sahip_id))
ozellik(ozellik_id INT PK, ozellik_adi VARCHAR(50) NN UQ)
gayrimenkul_ozellik(gayrimenkul_id INT FK -&gt; gayrimenkul ON DELETE CASCADE, ozellik_id INT FK -&gt; ozellik, PK(gayrimenkul_id, ozellik_id))
fotograf(foto_id INT PK, gayrimenkul_id INT NN FK -&gt; gayrimenkul ON DELETE CASCADE, dosya_yolu VARCHAR(250) NN, yuklenme_tarihi TIMESTAMP NN)
danisman(danisman_id INT PK, ad VARCHAR(50) NN, soyad VARCHAR(50) NN, telefon VARCHAR(15) NN, email VARCHAR(100) NN UQ, prim_orani NUMERIC(5,2) NN CK(0..100), ise_giris_tarihi DATE NN)
kullanici(kullanici_id INT PK, kullanici_adi VARCHAR(40) NN UQ, sifre_hash VARCHAR(255) NN, rol VARCHAR(10) NN CK(IN ('Yonetici','Danisman')), danisman_id INT UQ FK -&gt; danisman, aktif_mi BOOLEAN NN, son_giris TIMESTAMP)
musteri(musteri_id INT PK, ad VARCHAR(50) NN, soyad VARCHAR(50) NN, telefon VARCHAR(15) NN, email VARCHAR(100), musteri_tipi VARCHAR(10) NN CK(IN ('Alici','Kiraci','Her_ikisi')))
yetki_sozlesmesi(yetki_id INT PK, gayrimenkul_id INT NN FK -&gt; gayrimenkul, sahip_id INT NN FK -&gt; mulk_sahibi, baslangic_tarihi DATE NN, bitis_tarihi DATE NN, komisyon_orani NUMERIC(5,2) NN, munhasir_mi BOOLEAN NN, durum VARCHAR(10) NN, UQ(yetki_id, gayrimenkul_id))
ilan(ilan_id INT PK, gayrimenkul_id INT NN FK -&gt; gayrimenkul, danisman_id INT NN FK -&gt; danisman, yetki_id INT NN, ilan_tipi VARCHAR(10) NN, fiyat NUMERIC(14,2) NN CK(&gt;0), durum VARCHAR(10) NN, ilan_tarihi DATE NN, FK(yetki_id, gayrimenkul_id) -&gt; yetki_sozlesmesi(yetki_id, gayrimenkul_id), UQ(ilan_id, danisman_id))
ilan_fiyat_gecmisi(gecmis_id INT PK, ilan_id INT NN FK -&gt; ilan, eski_fiyat NUMERIC(14,2) NN, yeni_fiyat NUMERIC(14,2) NN, degisim_tarihi TIMESTAMP NN, degistiren_id INT FK -&gt; kullanici)
randevu(randevu_id INT PK, ilan_id INT NN FK -&gt; ilan, musteri_id INT NN FK -&gt; musteri, danisman_id INT NN FK -&gt; danisman, randevu_zamani TIMESTAMP NN, durum VARCHAR(12) NN)   -- (danisman_id, randevu_zamani) benzersizliği: kısmi indeks, aşağıda
sozlesme(sozlesme_id INT PK, ilan_id INT NN, musteri_id INT NN FK -&gt; musteri, danisman_id INT NN FK -&gt; danisman, FK(ilan_id, danisman_id) -&gt; ilan(ilan_id, danisman_id), UQ(sozlesme_id, danisman_id), sozlesme_tipi VARCHAR(10) NN, tutar NUMERIC(14,2) NN CK(&gt;0), depozito NUMERIC(14,2), imza_tarihi DATE NN, bitis_tarihi DATE, durum VARCHAR(10) NN)
odeme(odeme_id INT PK, sozlesme_id INT NN FK -&gt; sozlesme, vade_tarihi DATE NN, tutar NUMERIC(14,2) NN CK(&gt;0), odendi_mi BOOLEAN NN, odeme_tarihi DATE, odeme_yontemi VARCHAR(10), gecikme_tutari NUMERIC(14,2) NN)
komisyon(komisyon_id INT PK, sozlesme_id INT NN, danisman_id INT NN FK -&gt; danisman, FK(sozlesme_id, danisman_id) -&gt; sozlesme(sozlesme_id, danisman_id), taraf VARCHAR(10) NN, tutar NUMERIC(14,2) NN, danisman_payi NUMERIC(14,2) NN, hesap_tarihi DATE NN, UQ(sozlesme_id, taraf))

Kısmi Benzersiz İndeksler:
- CREATE UNIQUE INDEX uq_ilan_aktif ON ilan(gayrimenkul_id) WHERE durum = 'Aktif';
- CREATE UNIQUE INDEX uq_yetki_aktif ON yetki_sozlesmesi(gayrimenkul_id) WHERE durum = 'Aktif';
- CREATE UNIQUE INDEX uq_randevu_danisman_zaman ON randevu(danisman_id, randevu_zamani) WHERE durum &lt;&gt; 'Iptal';
- CREATE UNIQUE INDEX uq_sozlesme_ilan_aktif ON sozlesme(ilan_id) WHERE durum &lt;&gt; 'Iptal';</div>

<h2>5. Bilinçli Tekrarlar (Kontrollü Denormalizasyon) ve Gerekçesi</h2>
<p>
  Şemada üç sütun, başka bir yoldan türetilebilir olmasına rağmen bilinçli olarak tekrar tutulur:
  <code>ilan.gayrimenkul_id</code> (<code>yetki_id</code> üzerinden), <code>sozlesme.danisman_id</code> (<code>ilan_id</code> üzerinden) ve
  <code>komisyon.danisman_id</code> (<code>sozlesme_id</code> üzerinden). Bu, üçüncü normal formdan (3NF) kontrollü bir sapmadır.
  Gerekçe: (i) <code>ilan.gayrimenkul_id</code> “bir gayrimenkulün aynı anda tek aktif ilanı olur” kuralını kısmi benzersiz indeksle
  (<code>uq_ilan_aktif</code>) doğrudan zorlamayı mümkün kılar; sözleşme ve komisyondaki danışman sütunları ise danışman bazlı yetkilendirme,
  prim ve komisyon sorgularında birleştirme (join) zincirini kısaltır; (ii) sözleşme/komisyon mali kayıttır ve ilanın danışmanı sonradan
  değişse bile imza anındaki danışman değişmeden saklanmalıdır.
</p>
<p>
  Tekrarın tutarsızlığa yol açmaması için tutarlılık <strong>veritabanı düzeyinde ve her işlemde (INSERT ve UPDATE)</strong> bileşik yabancı
  anahtarlarla garanti edilir; yalnızca <code>INSERT</code>'te çalışan bir tetikleyiciye güvenilmez:
</p>
<ul>
  <li><code>fk_ilan_yetki_gayrimenkul</code>: <code>ilan(yetki_id, gayrimenkul_id)</code> → <code>yetki_sozlesmesi(yetki_id, gayrimenkul_id)</code></li>
  <li><code>fk_sozlesme_ilan_danisman</code>: <code>sozlesme(ilan_id, danisman_id)</code> → <code>ilan(ilan_id, danisman_id)</code></li>
  <li><code>fk_komisyon_sozlesme_danisman</code>: <code>komisyon(sozlesme_id, danisman_id)</code> → <code>sozlesme(sozlesme_id, danisman_id)</code></li>
</ul>
<p>Böylece bir ilanın <code>yetki_id</code>'si veya <code>gayrimenkul_id</code>'si sonradan <code>UPDATE</code> ile tutarsız hâle getirilemez.</p>

<!-- c) VERİTABANINI VE VERİLERİ OLUŞTURAN SQL İFADELERİ -->
<h1 class="page-break">c) Veritabanını Verilerle Birlikte Oluşturan SQL İfadeleri</h1>
<p>
  Veritabanı, PostgreSQL 18 üzerinde <strong>Database-First</strong> yaklaşımıyla dört modüler SQL betiği halinde
  hazırlanmıştır (tüm betikler birleşik olarak <code>sql/egys_full.sql</code> dosyasında da mevcuttur).
</p>

<h2>1. Tablo, Kısıt ve İndeks Tanımları (01_schema.sql)</h2>
<div class="code-block">{sql_schema}</div>

<h2>2. İşlevler / Saklı Yordamlar (02_functions.sql)</h2>
<div class="code-block">{sql_functions}</div>

<h2>3. Tetikleyiciler (03_triggers.sql)</h2>
<div class="code-block">{sql_triggers}</div>

<h2>4. Örnek Başlangıç Verileri (04_seed_data.sql)</h2>
<div class="code-block">{sql_seed}</div>

<!-- d) SAKLI YORDAM (4+ ADET) VE TETİKLEYİCİ (4+ ADET) İŞLEVSEL AÇIKLAMALARI -->
<h1 class="page-break">d) Saklı Yordam / İşlevler ve Tetikleyiciler</h1>
<div class="note-box">
  Proje isterleri doğrultusunda aşağıda tanımlanan tüm işlevler ve tetikleyiciler <code>.sql</code> kodlarından
  bağımsız olarak işlevsel görevleriyle açıklanmıştır. Tanımlanan uygulama işlevlerinin tamamı Java 17 JDBC
  uygulaması tarafından doğrudan çağrılmaktadır.
</div>

<h2>1. İşlevler / Saklı Yordamlar (Tetikleyiciler Hariç)</h2>
<ul>
  <li>
    <strong>1) <code>fn_gayrimenkul_ekle</code> (Kalıtımlı Gayrimenkul ve Sahiplik Kaydı):</strong>
    Üst tablo olan <code>gayrimenkul</code> tablosuna ana kaydı ekler, seçilen türe (<em>Daire</em>, <em>Villa</em>, <em>Arsa</em> veya <em>İş Yeri</em>) göre
    ilgili alt tablonun kendine özgü niteliklerini aynı işlem içinde kaydeder ve mülk sahibini hisse oranıyla
    <code>gayrimenkul_sahiplik</code> tablosuna işler. Uygulamadaki <em>Yeni Gayrimenkul Ekle</em> modülü bu işlevi kullanır.
  </li>
  <li>
    <strong>2) <code>fn_ilan_yayinla</code> (Yetki Doğrulamalı İlan Yayınlama):</strong>
    Seçilen gayrimenkul için geçerli tarih aralığında ve <em>Aktif</em> durumda bir yetki sözleşmesi bulunup bulunmadığını,
    ayrıca gayrimenkule ait başka bir aktif ilan olup olmadığını denetler; koşullar sağlanıyorsa yeni ilanı oluşturur
    ve ilan numarasını döndürür. Uygulamadaki <em>İlan Yayınla</em> modülü bu işlevi çağırır.
  </li>
  <li>
    <strong>3) <code>fn_sozlesme_imzala</code> (Sözleşme, Kira Ödeme Planı ve Komisyon Oluşturma):</strong>
    Aktif bir ilan için <em>Satış</em> veya <em>Kira</em> sözleşmesini oluşturur. Kira sözleşmelerinde sözleşme süresi boyunca
    her ay için <code>odeme</code> tablosunda aylık taksit planı üretir ve ev sahibinden 1 aylık kira tutarında tek
    <code>komisyon</code> kaydı oluşturur. Satış sözleşmelerinde ise yetki oranına göre hem alıcı hem satıcı için iki ayrı
    komisyon kaydı açar ve danışmanın prim oranına göre <code>danisman_payi</code> tutarını hesaplar. Uygulamadaki
    <em>Sözleşme İmzala</em> modülü tarafından kullanılır.
  </li>
  <li>
    <strong>4) <code>fn_gayrimenkul_ara</code> (Çok Kriterli Portföy ve İlan Arama):</strong>
    Şehir, ilçe, gayrimenkul türü, ilan tipi (Satılık/Kiralık), metrekare aralığı, azami fiyat ve serbest metin
    kriterlerine göre <code>gayrimenkul</code>, alt tür tabloları, konum tabloları, sahiplik bilgisi ve aktif ilanları
    birleştirerek filtrelenmiş sonuç tablosu döndürür. Uygulamadaki <em>Gayrimenkuller Arama</em> ekranı bu işlevi kullanır.
  </li>
  <li>
    <strong>5) <code>fn_odeme_tahsil_et</code> (Kira Tahsilatı ve Gecikme Tutarı Hesaplama — Ek İşlev):</strong>
    Bekleyen bir kira taksidini ödendi olarak işaretler, ödeme tarihi ile yöntemini kaydeder ve ödeme vade tarihini
    geçmişse gecikilen gün sayısına göre gecikme tutarını hesaplayıp günceller. Uygulamadaki <em>Kira Ödeme Planı</em>
    modülünde tahsilat işlemi için kullanılır.
  </li>
</ul>

<h2>2. Tetikleyiciler (Triggers)</h2>
<ul>
  <li>
    <strong>1) <code>trg_ilan_fiyat_gecmisi</code> (İlan Fiyat Değişikliği İzleme):</strong>
    <code>ilan</code> tablosunda <code>fiyat</code> sütunu güncellendikten sonra (<code>AFTER UPDATE OF fiyat</code>) tetiklenir;
    eski fiyat, yeni fiyat, değişim zamanı ve işlemi yapan kullanıcı bilgisini <code>ilan_fiyat_gecmisi</code>
    tablosuna otomatik olarak yazar.
  </li>
  <li>
    <strong>2) <code>trg_sozlesme_ilan_kapat</code> (Sözleşme Sonrası İlanı Otomatik Kapatma):</strong>
    <code>sozlesme</code> tablosuna yeni bir kayıt eklendikten sonra (<code>AFTER INSERT</code>) tetiklenir ve sözleşmeye
    konu olan ilanın durumunu otomatik olarak <code>Kapandi</code> değerine günceller.
  </li>
  <li>
    <strong>3) <code>trg_randevu_cakisma_kontrol</code> (Danışman Randevu Saat Çakışması Engelleme):</strong>
    <code>randevu</code> tablosunda ekleme veya güncelleme öncesinde (<code>BEFORE INSERT OR UPDATE</code>) tetiklenir;
    iptal edilmemiş randevular için aynı danışmanın 1 saatlik zaman dilimi içinde çakışan başka bir randevusu varsa
    işlemi hata mesajıyla reddeder. Aynı saatin birebir tekrarı ayrıca <code>uq_randevu_danisman_zaman</code> kısmi benzersiz
    indeksiyle (<code>WHERE durum &lt;&gt; 'Iptal'</code>) engellenir; iptal edilen randevunun saati yeniden kullanılabilir.
  </li>
  <li>
    <strong>4) <code>trg_daire_tur_kontrol</code>, <code>trg_villa_tur_kontrol</code>, <code>trg_arsa_tur_kontrol</code>, <code>trg_isyeri_tur_kontrol</code> (Kalıtım Tutarlılığı ve Ayrıklık):</strong>
    Dört alt tür tablosunda ekleme ve güncelleme öncesinde çalışarak üst tablodaki <code>tur</code> değerinin ilgili
    alt tabloyla eşleştiğini ve aynı gayrimenkulün birden fazla alt tabloda yer almadığını (disjoint genelleme) denetler.
  </li>
  <li>
    <strong>5) <code>trg_ilan_yetki_dogrula</code> (Yetki Sözleşmesi Geçerlilik Kontrolü — Ek Tetikleyici):</strong>
    <code>ilan</code> tablosuna ekleme öncesinde seçilen yetki sözleşmesinin aynı gayrimenkule ait, aktif ve geçerli tarih
    aralığında olduğunu doğrular. İlan–yetki gayrimenkul tutarlılığı ayrıca <code>UPDATE</code> sırasında da bileşik yabancı anahtarla
    (<code>fk_ilan_yetki_gayrimenkul</code>) korunur.
  </li>
  <li>
    <strong>6) <code>trg_sozlesme_silme_engelle</code> (Mali Kayıt Bütünlüğü — Ek Tetikleyici):</strong>
    <code>sozlesme</code> tablosundan fiziksel <code>DELETE</code> işlemini engeller ve kayıtların yalnızca <code>Iptal</code>
    durumuyla izlenmesini zorunlu kılar.
  </li>
  <li>
    <strong>7) <code>trg_sahiplik_hisse_toplam</code>, <code>trg_gayrimenkul_hisse_toplam</code> (Hisse Toplamı %100 — İş Kuralı 4):</strong>
    <code>DEFERRABLE INITIALLY DEFERRED</code> kısıt tetikleyicileridir; <code>gayrimenkul_sahiplik</code> tablosunda ekleme, güncelleme
    veya silme (ve <code>gayrimenkul</code> eklemesi) sonrasında, işlem <em>onaylanırken</em> ilgili gayrimenkulün hisse toplamını denetler.
    Toplam %100 değilse işlem tümüyle geri alınır. Hisseler tek tek eklendiği için (örn. %60 + %40) denetim satır sonunda değil işlem sonunda yapılır.
  </li>
  <li>
    <strong>8) <code>trg_randevu_ilan_kontrol</code> (Randevu–İlan Tutarlılığı):</strong>
    <code>randevu</code> tablosunda ekleme/güncelleme öncesinde randevudaki danışmanın ilanın danışmanı olduğunu ve yeni
    (“Planlandı”) randevunun yalnızca <code>Aktif</code> bir ilana verilebildiğini denetler. Mevcut randevunun durumu
    (örn. Tamamlandı) ilan kapandıktan sonra da güncellenebilir.
  </li>
  <li>
    <strong>9) <code>trg_sozlesme_iptal_ilan_ac</code> (İptal Edilen Sözleşmede İlanı Yeniden Açma):</strong>
    <code>sozlesme.durum</code> “Iptal” olduğunda (<code>AFTER UPDATE OF durum ... WHEN</code>), ilan “Kapandı” ise ve aynı gayrimenkul için
    başka aktif ilan yoksa, yetki sözleşmesi de hâlâ geçerliyse ilanı yeniden <code>Aktif</code> yapar. Koşullar sağlanmazsa
    ilan “Kapandı” kalır; sözleşme iptali yine de gerçekleşir. <code>sozlesme.ilan_id</code> artık yalnızca iptal edilmemiş
    sözleşmeler için benzersiz olduğundan (<code>uq_sozlesme_ilan_aktif</code>) aynı ilana yeni sözleşme yapılabilir.
  </li>
</ul>

<!-- e) EKRAN GÖRÜNTÜLERİ -->
<h1 class="page-break">e) Arama, Ekleme, Silme ve Güncelleme Ekran Görüntüleri</h1>
<p>
  Aşağıdaki ekran görüntüleri, PostgreSQL 18 veritabanına JDBC üzerinden bağlı çalışan Java 17 EGYS Web Uygulamasından
  canlı test senaryoları sırasında alınmıştır.
</p>
{''.join(screenshot_blocks)}

<!-- f) UYGULAMANIN KAYNAK KODLARI -->
<h1 class="page-break">f) Uygulamanın Kaynak Kodları</h1>
<p>
  <strong>GitHub Kaynak Kod Deposu:</strong> <code>https://github.com/Turan16-k/EGYS</code><br>
  Depoda PostgreSQL SQL betikleri (<code>sql/</code>), Java 17 JDBC sunucu kodları (<code>src/com/egys/</code>),
  web arayüzü dosyaları (<code>web/</code>), yapılandırma dosyası (<code>config/db.properties</code>) ve çalıştırma betiği
  (<code>run.sh</code>) yer almaktadır. Aşağıda Java sunucu tarafındaki temel kaynak dosyalar sunulmuştur.
</p>

<h2>1. Main.java (HTTP Sunucu ve Yönlendirme)</h2>
<div class="code-block">{java_main}</div>

<h2>2. Database.java (PostgreSQL JDBC Bağlantısı ve JSON Yardımcıları)</h2>
<div class="code-block">{java_db}</div>

<h2>3. AuthHandler.java (Rol Bazlı Oturum Yönetimi)</h2>
<div class="code-block">{java_auth}</div>

<h2>4. ApiHandler.java (Modüllerin CRUD ve Saklı Yordam / İşlev Çağrıları)</h2>
<div class="code-block">{java_api}</div>

</body>
</html>
"""


def launch_browser(p):
    for kwargs in ({}, {"channel": "chrome"}, {"channel": "msedge"}):
        try:
            return p.chromium.launch(headless=True, **kwargs)
        except Exception:
            continue
    return p.chromium.launch(headless=True)


def main():
    html_str = build_html()
    html_path = REPORT_DIR / "Rapor.html"
    pdf_report_path = REPORT_DIR / "Rapor.pdf"
    pdf_root_path = ROOT / "Rapor.pdf"

    html_path.write_text(html_str, encoding="utf-8")

    with sync_playwright() as p:
        browser = launch_browser(p)
        page = browser.new_page()
        page.goto(html_path.resolve().as_uri(), wait_until="networkidle")
        pdf_bytes = page.pdf(
            format="A4",
            print_background=True,
            prefer_css_page_size=True,
            display_header_footer=True,
            header_template="<div></div>",
            footer_template=(
                '<div style="width:100%;font-size:8pt;color:#64748b;padding:0 16mm;'
                'display:flex;justify-content:space-between;font-family:Helvetica,Arial,sans-serif;">'
                '<span>BSM 211 Veritabanı Yönetim Sistemleri — EGYS Proje Raporu</span>'
                '<span>Sayfa <span class="pageNumber"></span> / <span class="totalPages"></span></span>'
                '</div>'
            ),
            margin={"top": "16mm", "right": "15mm", "bottom": "18mm", "left": "15mm"},
        )
        browser.close()

    pdf_report_path.write_bytes(pdf_bytes)
    pdf_root_path.write_bytes(pdf_bytes)
    print(f"Rapor olusturuldu: {pdf_report_path} ({len(pdf_bytes) // 1024} KB)")
    print(f"Kopya olusturuldu: {pdf_root_path}")


if __name__ == "__main__":
    main()
