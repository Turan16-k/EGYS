-- ============================================================================
-- EMLAK VE GAYRİMENKUL YÖNETİM SİSTEMİ (EGYS)
-- BSM 211 Veritabanı Yönetim Sistemleri - Proje Çalışması
-- 01_schema.sql : Veritabanı Şeması (22 Tablo + Kısıtlar + İndeksler)
-- PostgreSQL 18 uyumlu, Database-First yaklaşımı
-- ============================================================================

-- Mevcut tabloları temiz başlangıç için ters bağımlılık sırasıyla kaldır
DROP TABLE IF EXISTS komisyon CASCADE;
DROP TABLE IF EXISTS odeme CASCADE;
DROP TABLE IF EXISTS sozlesme CASCADE;
DROP TABLE IF EXISTS randevu CASCADE;
DROP TABLE IF EXISTS ilan_fiyat_gecmisi CASCADE;
DROP TABLE IF EXISTS ilan CASCADE;
DROP TABLE IF EXISTS yetki_sozlesmesi CASCADE;
DROP TABLE IF EXISTS musteri CASCADE;
DROP TABLE IF EXISTS kullanici CASCADE;
DROP TABLE IF EXISTS danisman CASCADE;
DROP TABLE IF EXISTS fotograf CASCADE;
DROP TABLE IF EXISTS gayrimenkul_ozellik CASCADE;
DROP TABLE IF EXISTS ozellik CASCADE;
DROP TABLE IF EXISTS gayrimenkul_sahiplik CASCADE;
DROP TABLE IF EXISTS isyeri CASCADE;
DROP TABLE IF EXISTS arsa CASCADE;
DROP TABLE IF EXISTS villa CASCADE;
DROP TABLE IF EXISTS daire CASCADE;
DROP TABLE IF EXISTS gayrimenkul CASCADE;
DROP TABLE IF EXISTS mulk_sahibi CASCADE;
DROP TABLE IF EXISTS ilce CASCADE;
DROP TABLE IF EXISTS sehir CASCADE;

-- 1. ŞEHİR
CREATE TABLE sehir (
    sehir_id   SERIAL PRIMARY KEY,
    sehir_adi  VARCHAR(50) NOT NULL UNIQUE
);

-- 2. İLÇE
CREATE TABLE ilce (
    ilce_id    SERIAL PRIMARY KEY,
    ilce_adi   VARCHAR(50) NOT NULL,
    sehir_id   INT NOT NULL REFERENCES sehir(sehir_id),
    CONSTRAINT uq_ilce_sehir UNIQUE (ilce_adi, sehir_id)
);

-- 3. MÜLK SAHİBİ
CREATE TABLE mulk_sahibi (
    sahip_id   SERIAL PRIMARY KEY,
    ad         VARCHAR(50) NOT NULL,
    soyad      VARCHAR(50) NOT NULL,
    tc_no      CHAR(11) NOT NULL UNIQUE,
    telefon    VARCHAR(15) NOT NULL,
    email      VARCHAR(100)
);

-- 4. GAYRİMENKUL (ÜST TÜR - Supertype)
CREATE TABLE gayrimenkul (
    gayrimenkul_id  SERIAL PRIMARY KEY,
    adres           VARCHAR(250) NOT NULL,
    mahalle         VARCHAR(80),
    metrekare       NUMERIC(10,2) NOT NULL CHECK (metrekare > 0),
    bina_yasi       INT CHECK (bina_yasi >= 0),
    tur             VARCHAR(10) NOT NULL CHECK (tur IN ('Daire', 'Villa', 'Arsa', 'Isyeri')),
    kayit_tarihi    DATE NOT NULL DEFAULT CURRENT_DATE,
    ilce_id         INT NOT NULL REFERENCES ilce(ilce_id)
);

-- 5. DAİRE (ALT TÜR - Subtype)
CREATE TABLE daire (
    gayrimenkul_id  INT PRIMARY KEY REFERENCES gayrimenkul(gayrimenkul_id) ON DELETE CASCADE,
    kat_no          INT NOT NULL,
    oda_sayisi      VARCHAR(10) NOT NULL,
    asansor_var_mi  BOOLEAN NOT NULL DEFAULT FALSE,
    esyali_mi       BOOLEAN NOT NULL DEFAULT FALSE
);

-- 6. VİLLA (ALT TÜR - Subtype)
CREATE TABLE villa (
    gayrimenkul_id  INT PRIMARY KEY REFERENCES gayrimenkul(gayrimenkul_id) ON DELETE CASCADE,
    bahce_m2        NUMERIC(10,2) DEFAULT 0 CHECK (bahce_m2 >= 0),
    havuz_var_mi    BOOLEAN NOT NULL DEFAULT FALSE,
    kat_sayisi      INT NOT NULL CHECK (kat_sayisi > 0),
    oda_sayisi      VARCHAR(10) NOT NULL
);

-- 7. ARSA (ALT TÜR - Subtype)
CREATE TABLE arsa (
    gayrimenkul_id  INT PRIMARY KEY REFERENCES gayrimenkul(gayrimenkul_id) ON DELETE CASCADE,
    imar_durumu     VARCHAR(30) NOT NULL,
    ada_no          VARCHAR(10) NOT NULL,
    parsel_no       VARCHAR(10) NOT NULL
);

-- 8. İŞ YERİ (ALT TÜR - Subtype)
CREATE TABLE isyeri (
    gayrimenkul_id  INT PRIMARY KEY REFERENCES gayrimenkul(gayrimenkul_id) ON DELETE CASCADE,
    isyeri_tipi     VARCHAR(30) NOT NULL,
    vitrin_var_mi   BOOLEAN NOT NULL DEFAULT FALSE,
    depo_var_mi     BOOLEAN NOT NULL DEFAULT FALSE
);

-- 9. GAYRİMENKUL SAHİPLİK (Hisseli Mülkiyet)
CREATE TABLE gayrimenkul_sahiplik (
    gayrimenkul_id  INT REFERENCES gayrimenkul(gayrimenkul_id) ON DELETE CASCADE,
    sahip_id        INT REFERENCES mulk_sahibi(sahip_id),
    hisse_orani     NUMERIC(5,2) NOT NULL CHECK (hisse_orani > 0 AND hisse_orani <= 100),
    PRIMARY KEY (gayrimenkul_id, sahip_id)
);

-- 10. ÖZELLİK
CREATE TABLE ozellik (
    ozellik_id   SERIAL PRIMARY KEY,
    ozellik_adi  VARCHAR(50) NOT NULL UNIQUE
);

-- 11. GAYRİMENKUL ÖZELLİK (Çoka-Çok)
CREATE TABLE gayrimenkul_ozellik (
    gayrimenkul_id  INT REFERENCES gayrimenkul(gayrimenkul_id) ON DELETE CASCADE,
    ozellik_id      INT REFERENCES ozellik(ozellik_id),
    PRIMARY KEY (gayrimenkul_id, ozellik_id)
);

-- 12. FOTOĞRAF
CREATE TABLE fotograf (
    foto_id          SERIAL PRIMARY KEY,
    gayrimenkul_id   INT NOT NULL REFERENCES gayrimenkul(gayrimenkul_id) ON DELETE CASCADE,
    dosya_yolu       VARCHAR(250) NOT NULL,
    yuklenme_tarihi  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 13. DANIŞMAN
CREATE TABLE danisman (
    danisman_id       SERIAL PRIMARY KEY,
    ad                VARCHAR(50) NOT NULL,
    soyad             VARCHAR(50) NOT NULL,
    telefon           VARCHAR(15) NOT NULL,
    email             VARCHAR(100) NOT NULL UNIQUE,
    prim_orani        NUMERIC(5,2) NOT NULL CHECK (prim_orani BETWEEN 0 AND 100),
    ise_giris_tarihi  DATE NOT NULL
);

-- 14. KULLANICI (Rol Bazlı Giriş)
CREATE TABLE kullanici (
    kullanici_id   SERIAL PRIMARY KEY,
    kullanici_adi  VARCHAR(40) NOT NULL UNIQUE,
    sifre_hash     VARCHAR(255) NOT NULL,
    rol            VARCHAR(10) NOT NULL CHECK (rol IN ('Yonetici', 'Danisman')),
    danisman_id    INT UNIQUE REFERENCES danisman(danisman_id),
    aktif_mi       BOOLEAN NOT NULL DEFAULT TRUE,
    son_giris      TIMESTAMP,
    CONSTRAINT chk_kullanici_danisman CHECK (rol = 'Yonetici' OR danisman_id IS NOT NULL)
);

-- 15. MÜŞTERİ
CREATE TABLE musteri (
    musteri_id    SERIAL PRIMARY KEY,
    ad            VARCHAR(50) NOT NULL,
    soyad         VARCHAR(50) NOT NULL,
    telefon       VARCHAR(15) NOT NULL,
    email         VARCHAR(100),
    musteri_tipi  VARCHAR(10) NOT NULL CHECK (musteri_tipi IN ('Alici', 'Kiraci', 'Her_ikisi'))
);

-- 16. YETKİ SÖZLEŞMESİ
CREATE TABLE yetki_sozlesmesi (
    yetki_id          SERIAL PRIMARY KEY,
    gayrimenkul_id    INT NOT NULL REFERENCES gayrimenkul(gayrimenkul_id),
    sahip_id          INT NOT NULL REFERENCES mulk_sahibi(sahip_id),
    baslangic_tarihi  DATE NOT NULL,
    bitis_tarihi      DATE NOT NULL,
    komisyon_orani    NUMERIC(5,2) NOT NULL CHECK (komisyon_orani BETWEEN 0 AND 100),
    munhasir_mi       BOOLEAN NOT NULL DEFAULT FALSE,
    durum             VARCHAR(10) NOT NULL DEFAULT 'Aktif'
                      CHECK (durum IN ('Aktif', 'Sona_erdi', 'Iptal')),
    CONSTRAINT chk_yetki_tarih CHECK (bitis_tarihi > baslangic_tarihi),
    -- Bileşik yabancı anahtar hedefi: ilan(yetki_id, gayrimenkul_id) tutarlılığı için
    CONSTRAINT uq_yetki_id_gayrimenkul UNIQUE (yetki_id, gayrimenkul_id)
);

-- 17. İLAN
CREATE TABLE ilan (
    ilan_id         SERIAL PRIMARY KEY,
    gayrimenkul_id  INT NOT NULL REFERENCES gayrimenkul(gayrimenkul_id),
    danisman_id     INT NOT NULL REFERENCES danisman(danisman_id),
    yetki_id        INT NOT NULL,
    ilan_tipi       VARCHAR(10) NOT NULL CHECK (ilan_tipi IN ('Satilik', 'Kiralik')),
    fiyat           NUMERIC(14,2) NOT NULL CHECK (fiyat > 0),
    durum           VARCHAR(10) NOT NULL DEFAULT 'Aktif'
                    CHECK (durum IN ('Aktif', 'Kapandi', 'Iptal')),
    ilan_tarihi     DATE NOT NULL DEFAULT CURRENT_DATE,
    -- İlanın gayrimenkulü, bağlı olduğu yetki sözleşmesinin gayrimenkulüyle her zaman aynı olmak zorundadır.
    -- (gayrimenkul_id, yetki_id çiftinin tutarlılığı INSERT ve UPDATE'te bildirimsel olarak zorlanır.)
    CONSTRAINT fk_ilan_yetki_gayrimenkul FOREIGN KEY (yetki_id, gayrimenkul_id)
        REFERENCES yetki_sozlesmesi (yetki_id, gayrimenkul_id),
    -- Bileşik yabancı anahtar hedefi: sozlesme(ilan_id, danisman_id) tutarlılığı için
    CONSTRAINT uq_ilan_id_danisman UNIQUE (ilan_id, danisman_id)
);

-- 18. İLAN FİYAT GEÇMİŞİ
CREATE TABLE ilan_fiyat_gecmisi (
    gecmis_id       SERIAL PRIMARY KEY,
    ilan_id         INT NOT NULL REFERENCES ilan(ilan_id),
    eski_fiyat      NUMERIC(14,2) NOT NULL,
    yeni_fiyat      NUMERIC(14,2) NOT NULL,
    degisim_tarihi  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    degistiren_id   INT REFERENCES kullanici(kullanici_id)
);

-- 19. RANDEVU
CREATE TABLE randevu (
    randevu_id      SERIAL PRIMARY KEY,
    ilan_id         INT NOT NULL REFERENCES ilan(ilan_id),
    musteri_id      INT NOT NULL REFERENCES musteri(musteri_id),
    danisman_id     INT NOT NULL REFERENCES danisman(danisman_id),
    randevu_zamani  TIMESTAMP NOT NULL,
    durum           VARCHAR(12) NOT NULL DEFAULT 'Planlandi'
                    CHECK (durum IN ('Planlandi', 'Tamamlandi', 'Iptal'))
    -- Not: (danisman_id, randevu_zamani) benzersizliği, iptal edilmiş randevuların saatini
    -- kilitlememesi için kısıt olarak değil, aşağıda kısmi benzersiz indeks olarak tanımlanır.
);

-- 20. SÖZLEŞME
CREATE TABLE sozlesme (
    sozlesme_id    SERIAL PRIMARY KEY,
    ilan_id        INT NOT NULL REFERENCES ilan(ilan_id),
    musteri_id     INT NOT NULL REFERENCES musteri(musteri_id),
    danisman_id    INT NOT NULL REFERENCES danisman(danisman_id),
    sozlesme_tipi  VARCHAR(10) NOT NULL CHECK (sozlesme_tipi IN ('Satis', 'Kira')),
    tutar          NUMERIC(14,2) NOT NULL CHECK (tutar > 0),
    depozito       NUMERIC(14,2) CHECK (depozito >= 0),
    imza_tarihi    DATE NOT NULL DEFAULT CURRENT_DATE,
    bitis_tarihi   DATE,
    durum          VARCHAR(10) NOT NULL DEFAULT 'Aktif'
                   CHECK (durum IN ('Aktif', 'Sona_erdi', 'Iptal')),
    CONSTRAINT chk_sozlesme_satis_null CHECK (sozlesme_tipi = 'Kira' OR (bitis_tarihi IS NULL AND depozito IS NULL)),
    CONSTRAINT chk_sozlesme_kira_bitis CHECK (sozlesme_tipi = 'Satis' OR bitis_tarihi IS NOT NULL),
    -- Sözleşmenin danışmanı, ilanın danışmanıyla her zaman aynıdır (türetilebilir ama bilinçli tekrar; FK ile tutarlılığı garanti).
    CONSTRAINT fk_sozlesme_ilan_danisman FOREIGN KEY (ilan_id, danisman_id)
        REFERENCES ilan (ilan_id, danisman_id),
    -- Bileşik yabancı anahtar hedefi: komisyon(sozlesme_id, danisman_id) tutarlılığı için
    CONSTRAINT uq_sozlesme_id_danisman UNIQUE (sozlesme_id, danisman_id)
);

-- 21. ÖDEME
CREATE TABLE odeme (
    odeme_id        SERIAL PRIMARY KEY,
    sozlesme_id     INT NOT NULL REFERENCES sozlesme(sozlesme_id),
    vade_tarihi     DATE NOT NULL,
    tutar           NUMERIC(14,2) NOT NULL CHECK (tutar > 0),
    odendi_mi       BOOLEAN NOT NULL DEFAULT FALSE,
    odeme_tarihi    DATE,
    odeme_yontemi   VARCHAR(10) CHECK (odeme_yontemi IN ('Nakit', 'Havale', 'Kart')),
    gecikme_tutari  NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (gecikme_tutari >= 0)
);

-- 22. KOMİSYON
CREATE TABLE komisyon (
    komisyon_id    SERIAL PRIMARY KEY,
    sozlesme_id    INT NOT NULL,
    danisman_id    INT NOT NULL REFERENCES danisman(danisman_id),
    taraf          VARCHAR(10) NOT NULL CHECK (taraf IN ('Satici', 'Alici', 'Ev_sahibi')),
    tutar          NUMERIC(14,2) NOT NULL CHECK (tutar >= 0),
    danisman_payi  NUMERIC(14,2) NOT NULL CHECK (danisman_payi >= 0),
    hesap_tarihi   DATE NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT uq_komisyon_sozlesme_taraf UNIQUE (sozlesme_id, taraf),
    -- Komisyonun danışmanı, sözleşmenin danışmanıyla her zaman aynıdır.
    CONSTRAINT fk_komisyon_sozlesme_danisman FOREIGN KEY (sozlesme_id, danisman_id)
        REFERENCES sozlesme (sozlesme_id, danisman_id)
);

-- Kısmi benzersiz indeksler (İş Kuralı 12, 13, 18 ve 20)
CREATE UNIQUE INDEX uq_ilan_aktif ON ilan(gayrimenkul_id) WHERE durum = 'Aktif';
CREATE UNIQUE INDEX uq_yetki_aktif ON yetki_sozlesmesi(gayrimenkul_id) WHERE durum = 'Aktif';
-- İptal edilmiş randevular danışmanın saatini kilitlemez (İş Kuralı 18)
CREATE UNIQUE INDEX uq_randevu_danisman_zaman ON randevu(danisman_id, randevu_zamani) WHERE durum <> 'Iptal';
-- Bir ilanın aynı anda yalnızca bir geçerli sözleşmesi olur; iptal edilen sözleşmeden sonra yenisi yapılabilir (İş Kuralı 20)
CREATE UNIQUE INDEX uq_sozlesme_ilan_aktif ON sozlesme(ilan_id) WHERE durum <> 'Iptal';

-- Arama ve birleştirme başarımı için indeksler
CREATE INDEX idx_gayrimenkul_ilce_tur ON gayrimenkul(ilce_id, tur);
CREATE INDEX idx_ilan_durum_tip ON ilan(durum, ilan_tipi);
CREATE INDEX idx_randevu_danisman_zaman ON randevu(danisman_id, randevu_zamani);
CREATE INDEX idx_odeme_sozlesme_vade ON odeme(sozlesme_id, vade_tarihi);
