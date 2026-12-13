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
-- ============================================================================
-- EMLAK VE GAYRİMENKUL YÖNETİM SİSTEMİ (EGYS)
-- 02_functions.sql : Uygulama İşlevleri / Saklı Yordamlar (Tetikleyiciler Hariç)
-- ============================================================================

-- 1. İŞLEV: Gayrimenkul + Alt Tür (Kalıtım) + İlk Mülk Sahibi Hissesi Ekleme
CREATE OR REPLACE FUNCTION fn_gayrimenkul_ekle(
    p_adres          VARCHAR,
    p_mahalle        VARCHAR,
    p_metrekare      NUMERIC,
    p_bina_yasi      INT,
    p_tur            VARCHAR,
    p_ilce_id        INT,
    p_sahip_id       INT,
    p_hisse_orani    NUMERIC DEFAULT 100.00,
    -- Daire parametreleri
    p_kat_no         INT DEFAULT NULL,
    p_oda_sayisi     VARCHAR DEFAULT NULL,
    p_asansor_var_mi BOOLEAN DEFAULT FALSE,
    p_esyali_mi      BOOLEAN DEFAULT FALSE,
    -- Villa parametreleri
    p_bahce_m2       NUMERIC DEFAULT 0,
    p_havuz_var_mi   BOOLEAN DEFAULT FALSE,
    p_kat_sayisi     INT DEFAULT NULL,
    -- Arsa parametreleri
    p_imar_durumu    VARCHAR DEFAULT NULL,
    p_ada_no         VARCHAR DEFAULT NULL,
    p_parsel_no      VARCHAR DEFAULT NULL,
    -- İş yeri parametreleri
    p_isyeri_tipi    VARCHAR DEFAULT NULL,
    p_vitrin_var_mi  BOOLEAN DEFAULT FALSE,
    p_depo_var_mi    BOOLEAN DEFAULT FALSE
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_gayrimenkul_id INT;
BEGIN
    -- İş Kuralı 4: hisse toplamı %100 olmalıdır; bu nedenle en az bir sahip zorunludur.
    -- (Toplamın %100 olması işlem sonunda ertelenmiş tetikleyici ile denetlenir; bkz. 03_triggers.sql, Tetikleyici 7.)
    IF p_sahip_id IS NULL THEN
        RAISE EXCEPTION 'Gayrimenkul en az bir mülk sahibiyle kaydedilmelidir (İş Kuralı 4).';
    END IF;

    INSERT INTO gayrimenkul (adres, mahalle, metrekare, bina_yasi, tur, ilce_id)
    VALUES (p_adres, p_mahalle, p_metrekare, p_bina_yasi, p_tur, p_ilce_id)
    RETURNING gayrimenkul_id INTO v_gayrimenkul_id;

    IF p_tur = 'Daire' THEN
        INSERT INTO daire (gayrimenkul_id, kat_no, oda_sayisi, asansor_var_mi, esyali_mi)
        VALUES (
            v_gayrimenkul_id,
            COALESCE(p_kat_no, 1),
            COALESCE(NULLIF(TRIM(p_oda_sayisi), ''), '2+1'),
            COALESCE(p_asansor_var_mi, FALSE),
            COALESCE(p_esyali_mi, FALSE)
        );
    ELSIF p_tur = 'Villa' THEN
        INSERT INTO villa (gayrimenkul_id, bahce_m2, havuz_var_mi, kat_sayisi, oda_sayisi)
        VALUES (
            v_gayrimenkul_id,
            COALESCE(p_bahce_m2, 0),
            COALESCE(p_havuz_var_mi, FALSE),
            COALESCE(p_kat_sayisi, 2),
            COALESCE(NULLIF(TRIM(p_oda_sayisi), ''), '4+1')
        );
    ELSIF p_tur = 'Arsa' THEN
        INSERT INTO arsa (gayrimenkul_id, imar_durumu, ada_no, parsel_no)
        VALUES (
            v_gayrimenkul_id,
            COALESCE(NULLIF(TRIM(p_imar_durumu), ''), 'Konut'),
            COALESCE(NULLIF(TRIM(p_ada_no), ''), '101'),
            COALESCE(NULLIF(TRIM(p_parsel_no), ''), '1')
        );
    ELSIF p_tur = 'Isyeri' THEN
        INSERT INTO isyeri (gayrimenkul_id, isyeri_tipi, vitrin_var_mi, depo_var_mi)
        VALUES (
            v_gayrimenkul_id,
            COALESCE(NULLIF(TRIM(p_isyeri_tipi), ''), 'Dükkan'),
            COALESCE(p_vitrin_var_mi, FALSE),
            COALESCE(p_depo_var_mi, FALSE)
        );
    ELSE
        RAISE EXCEPTION 'Geçersiz gayrimenkul türü: %', p_tur;
    END IF;

    INSERT INTO gayrimenkul_sahiplik (gayrimenkul_id, sahip_id, hisse_orani)
    VALUES (v_gayrimenkul_id, p_sahip_id, COALESCE(p_hisse_orani, 100.00));

    RETURN v_gayrimenkul_id;
END;
$$;


-- 2. İŞLEV: Geçerli Yetki Sözleşmesi Kontrolü ile İlan Yayınlama
CREATE OR REPLACE FUNCTION fn_ilan_yayinla(
    p_gayrimenkul_id INT,
    p_danisman_id    INT,
    p_ilan_tipi      VARCHAR,
    p_fiyat          NUMERIC
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_yetki_id INT;
    v_ilan_id  INT;
BEGIN
    SELECT yetki_id
    INTO v_yetki_id
    FROM yetki_sozlesmesi
    WHERE gayrimenkul_id = p_gayrimenkul_id
      AND durum = 'Aktif'
      AND CURRENT_DATE BETWEEN baslangic_tarihi AND bitis_tarihi
    LIMIT 1;

    IF v_yetki_id IS NULL THEN
        RAISE EXCEPTION 'Gayrimenkul (ID: %) için geçerli ve aktif bir yetki sözleşmesi bulunamadı.', p_gayrimenkul_id;
    END IF;

    IF EXISTS (
        SELECT 1 FROM ilan WHERE gayrimenkul_id = p_gayrimenkul_id AND durum = 'Aktif'
    ) THEN
        RAISE EXCEPTION 'Bu gayrimenkul için zaten aktif bir ilan bulunmaktadır.';
    END IF;

    INSERT INTO ilan (gayrimenkul_id, danisman_id, yetki_id, ilan_tipi, fiyat, durum, ilan_tarihi)
    VALUES (p_gayrimenkul_id, p_danisman_id, v_yetki_id, p_ilan_tipi, p_fiyat, 'Aktif', CURRENT_DATE)
    RETURNING ilan_id INTO v_ilan_id;

    RETURN v_ilan_id;
END;
$$;


-- 3. İŞLEV: Sözleşme İmzalama + Kira Ödeme Planı + Komisyon Dağıtımı
CREATE OR REPLACE FUNCTION fn_sozlesme_imzala(
    p_ilan_id       INT,
    p_musteri_id    INT,
    p_depozito      NUMERIC DEFAULT NULL,
    p_bitis_tarihi  DATE DEFAULT NULL,
    p_tutar         NUMERIC DEFAULT NULL
)
RETURNS INT
LANGUAGE plpgsql
AS $$
DECLARE
    v_ilan_tipi      VARCHAR(10);
    v_ilan_fiyat     NUMERIC(14,2);
    v_ilan_durum     VARCHAR(10);
    v_danisman_id    INT;
    v_yetki_id       INT;
    v_komisyon_orani NUMERIC(5,2);
    v_prim_orani     NUMERIC(5,2);
    v_sozlesme_tipi  VARCHAR(10);
    v_sozlesme_tutar NUMERIC(14,2);
    v_sozlesme_id    INT;
    v_ay_sayisi      INT;
    v_i              INT;
    v_ofis_komisyon  NUMERIC(14,2);
    v_danisman_payi  NUMERIC(14,2);
BEGIN
    SELECT i.ilan_tipi, i.fiyat, i.durum, i.danisman_id, i.yetki_id,
           y.komisyon_orani, d.prim_orani
    INTO v_ilan_tipi, v_ilan_fiyat, v_ilan_durum, v_danisman_id, v_yetki_id,
         v_komisyon_orani, v_prim_orani
    FROM ilan i
    JOIN yetki_sozlesmesi y ON y.yetki_id = i.yetki_id
    JOIN danisman d ON d.danisman_id = i.danisman_id
    WHERE i.ilan_id = p_ilan_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'İlan (ID: %) bulunamadı.', p_ilan_id;
    END IF;

    IF v_ilan_durum <> 'Aktif' THEN
        RAISE EXCEPTION 'Yalnızca Aktif durumdaki ilanlar için sözleşme imzalanabilir (Mevcut durum: %).', v_ilan_durum;
    END IF;

    v_sozlesme_tipi := CASE WHEN v_ilan_tipi = 'Satilik' THEN 'Satis' ELSE 'Kira' END;
    v_sozlesme_tutar := COALESCE(p_tutar, v_ilan_fiyat);

    IF v_sozlesme_tipi = 'Kira' THEN
        IF p_bitis_tarihi IS NULL OR p_bitis_tarihi <= CURRENT_DATE THEN
            RAISE EXCEPTION 'Kira sözleşmesinde bitiş tarihi bugünden ileri bir tarih olmalıdır.';
        END IF;

        INSERT INTO sozlesme (ilan_id, musteri_id, danisman_id, sozlesme_tipi, tutar, depozito, imza_tarihi, bitis_tarihi, durum)
        VALUES (p_ilan_id, p_musteri_id, v_danisman_id, 'Kira', v_sozlesme_tutar, COALESCE(p_depozito, v_sozlesme_tutar), CURRENT_DATE, p_bitis_tarihi, 'Aktif')
        RETURNING sozlesme_id INTO v_sozlesme_id;

        -- Aylık ödeme planı (İş Kuralı 24)
        v_ay_sayisi := GREATEST(
            1,
            (DATE_PART('year', AGE(p_bitis_tarihi, CURRENT_DATE))::INT * 12) +
            DATE_PART('month', AGE(p_bitis_tarihi, CURRENT_DATE))::INT +
            CASE WHEN DATE_PART('day', AGE(p_bitis_tarihi, CURRENT_DATE)) > 0 THEN 1 ELSE 0 END
        );

        FOR v_i IN 0 .. (v_ay_sayisi - 1) LOOP
            INSERT INTO odeme (sozlesme_id, vade_tarihi, tutar, odendi_mi, gecikme_tutari)
            VALUES (v_sozlesme_id, (CURRENT_DATE + (v_i || ' months')::INTERVAL)::DATE, v_sozlesme_tutar, FALSE, 0);
        END LOOP;

        -- Kira komisyonu: Ev sahibinden 1 aylık kira bedeli (İş Kuralı 27 ve 28)
        v_ofis_komisyon := v_sozlesme_tutar;
        v_danisman_payi := ROUND(v_ofis_komisyon * v_prim_orani / 100.0, 2);

        INSERT INTO komisyon (sozlesme_id, danisman_id, taraf, tutar, danisman_payi, hesap_tarihi)
        VALUES (v_sozlesme_id, v_danisman_id, 'Ev_sahibi', v_ofis_komisyon, v_danisman_payi, CURRENT_DATE);
    ELSE
        -- Satış sözleşmesi (depozito ve bitis_tarihi NULL)
        INSERT INTO sozlesme (ilan_id, musteri_id, danisman_id, sozlesme_tipi, tutar, depozito, imza_tarihi, bitis_tarihi, durum)
        VALUES (p_ilan_id, p_musteri_id, v_danisman_id, 'Satis', v_sozlesme_tutar, NULL, CURRENT_DATE, NULL, 'Aktif')
        RETURNING sozlesme_id INTO v_sozlesme_id;

        -- Satış komisyonu: hem Satıcıdan hem Alıcıdan (İş Kuralı 27 ve 28)
        v_ofis_komisyon := ROUND(v_sozlesme_tutar * v_komisyon_orani / 100.0, 2);
        v_danisman_payi := ROUND(v_ofis_komisyon * v_prim_orani / 100.0, 2);

        INSERT INTO komisyon (sozlesme_id, danisman_id, taraf, tutar, danisman_payi, hesap_tarihi)
        VALUES
            (v_sozlesme_id, v_danisman_id, 'Satici', v_ofis_komisyon, v_danisman_payi, CURRENT_DATE),
            (v_sozlesme_id, v_danisman_id, 'Alici',  v_ofis_komisyon, v_danisman_payi, CURRENT_DATE);
    END IF;

    RETURN v_sozlesme_id;
END;
$$;


-- 4. İŞLEV: Çok Kriterli Gayrimenkul ve İlan Arama
CREATE OR REPLACE FUNCTION fn_gayrimenkul_ara(
    p_sehir_id   INT DEFAULT NULL,
    p_ilce_id    INT DEFAULT NULL,
    p_tur        VARCHAR DEFAULT NULL,
    p_ilan_tipi  VARCHAR DEFAULT NULL,
    p_min_m2     NUMERIC DEFAULT NULL,
    p_max_m2     NUMERIC DEFAULT NULL,
    p_max_fiyat  NUMERIC DEFAULT NULL,
    p_arama      TEXT DEFAULT NULL
)
RETURNS TABLE (
    gayrimenkul_id  INT,
    tur             VARCHAR,
    sehir_adi       VARCHAR,
    ilce_adi        VARCHAR,
    mahalle         VARCHAR,
    adres           VARCHAR,
    metrekare       NUMERIC,
    bina_yasi       INT,
    kayit_tarihi    DATE,
    sahipler        TEXT,
    aktif_ilan_id   INT,
    ilan_tipi       VARCHAR,
    fiyat           NUMERIC,
    alt_tur_ozeti   TEXT
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        g.gayrimenkul_id,
        g.tur,
        s.sehir_adi,
        il.ilce_adi,
        g.mahalle,
        g.adres,
        g.metrekare,
        g.bina_yasi,
        g.kayit_tarihi,
        COALESCE(
            (SELECT STRING_AGG(ms.ad || ' ' || ms.soyad || ' (%' || gs.hisse_orani::TEXT || ')', ', ')
             FROM gayrimenkul_sahiplik gs
             JOIN mulk_sahibi ms ON ms.sahip_id = gs.sahip_id
             WHERE gs.gayrimenkul_id = g.gayrimenkul_id),
            'Tanımsız'
        ) AS sahipler,
        i.ilan_id AS aktif_ilan_id,
        i.ilan_tipi,
        i.fiyat,
        CASE
            WHEN g.tur = 'Daire' THEN
                'Kat ' || d.kat_no || ', ' || d.oda_sayisi ||
                CASE WHEN d.asansor_var_mi THEN ', Asansörlü' ELSE '' END ||
                CASE WHEN d.esyali_mi THEN ', Eşyalı' ELSE '' END
            WHEN g.tur = 'Villa' THEN
                v.kat_sayisi || ' Kat, ' || v.oda_sayisi || ', Bahçe ' || v.bahce_m2 || ' m²' ||
                CASE WHEN v.havuz_var_mi THEN ', Havuzlu' ELSE '' END
            WHEN g.tur = 'Arsa' THEN
                a.imar_durumu || ' (Ada ' || a.ada_no || ' / Parsel ' || a.parsel_no || ')'
            WHEN g.tur = 'Isyeri' THEN
                iy.isyeri_tipi ||
                CASE WHEN iy.vitrin_var_mi THEN ', Vitrinli' ELSE '' END ||
                CASE WHEN iy.depo_var_mi THEN ', Depolu' ELSE '' END
            ELSE ''
        END AS alt_tur_ozeti
    FROM gayrimenkul g
    JOIN ilce il ON il.ilce_id = g.ilce_id
    JOIN sehir s ON s.sehir_id = il.sehir_id
    LEFT JOIN daire d   ON d.gayrimenkul_id = g.gayrimenkul_id
    LEFT JOIN villa v   ON v.gayrimenkul_id = g.gayrimenkul_id
    LEFT JOIN arsa a    ON a.gayrimenkul_id = g.gayrimenkul_id
    LEFT JOIN isyeri iy ON iy.gayrimenkul_id = g.gayrimenkul_id
    LEFT JOIN ilan i    ON i.gayrimenkul_id = g.gayrimenkul_id AND i.durum = 'Aktif'
    WHERE (p_sehir_id IS NULL OR s.sehir_id = p_sehir_id)
      AND (p_ilce_id IS NULL OR il.ilce_id = p_ilce_id)
      AND (p_tur IS NULL OR p_tur = '' OR g.tur = p_tur)
      AND (p_ilan_tipi IS NULL OR p_ilan_tipi = '' OR i.ilan_tipi = p_ilan_tipi)
      AND (p_min_m2 IS NULL OR g.metrekare >= p_min_m2)
      AND (p_max_m2 IS NULL OR g.metrekare <= p_max_m2)
      AND (p_max_fiyat IS NULL OR i.fiyat <= p_max_fiyat)
      AND (
            p_arama IS NULL OR TRIM(p_arama) = '' OR
            g.adres ILIKE '%' || TRIM(p_arama) || '%' OR
            COALESCE(g.mahalle, '') ILIKE '%' || TRIM(p_arama) || '%' OR
            il.ilce_adi ILIKE '%' || TRIM(p_arama) || '%' OR
            s.sehir_adi ILIKE '%' || TRIM(p_arama) || '%'
          )
    ORDER BY g.gayrimenkul_id DESC;
END;
$$;


-- 5. İŞLEV (Ek): Ödeme Tahsilatı ve Gecikme Tutarı Hesaplama
CREATE OR REPLACE FUNCTION fn_odeme_tahsil_et(
    p_odeme_id      INT,
    p_yontem        VARCHAR,
    p_odeme_tarihi  DATE DEFAULT CURRENT_DATE
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_vade_tarihi DATE;
    v_tutar       NUMERIC(14,2);
    v_odendi_mi   BOOLEAN;
    v_gecikme_gun INT;
    v_gecikme     NUMERIC(14,2);
BEGIN
    SELECT vade_tarihi, tutar, odendi_mi
    INTO v_vade_tarihi, v_tutar, v_odendi_mi
    FROM odeme
    WHERE odeme_id = p_odeme_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ödeme kaydı (ID: %) bulunamadı.', p_odeme_id;
    END IF;

    IF v_odendi_mi THEN
        RAISE EXCEPTION 'Bu ödeme kaydı zaten tahsil edilmiş.';
    END IF;

    v_gecikme_gun := GREATEST(0, p_odeme_tarihi - v_vade_tarihi);
    -- Günlük %0.2 gecikme zammı (İş Kuralı 25)
    v_gecikme := ROUND(v_tutar * 0.002 * v_gecikme_gun, 2);

    UPDATE odeme
    SET odendi_mi = TRUE,
        odeme_tarihi = p_odeme_tarihi,
        odeme_yontemi = p_yontem,
        gecikme_tutari = v_gecikme
    WHERE odeme_id = p_odeme_id;

    RETURN v_gecikme;
END;
$$;
-- ============================================================================
-- EMLAK VE GAYRİMENKUL YÖNETİM SİSTEMİ (EGYS)
-- 03_triggers.sql : Tetikleyiciler (Triggers)
-- ============================================================================

-- 1. TETİKLEYİCİ: İlan Fiyat Değişikliği Geçmişi (İş Kuralı 16)
CREATE OR REPLACE FUNCTION fn_trg_ilan_fiyat_gecmisi()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_kullanici_id INT;
BEGIN
    IF OLD.fiyat IS DISTINCT FROM NEW.fiyat THEN
        v_kullanici_id := NULLIF(current_setting('egys.kullanici_id', true), '')::INT;
        INSERT INTO ilan_fiyat_gecmisi (ilan_id, eski_fiyat, yeni_fiyat, degisim_tarihi, degistiren_id)
        VALUES (NEW.ilan_id, OLD.fiyat, NEW.fiyat, CURRENT_TIMESTAMP, v_kullanici_id);
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_ilan_fiyat_gecmisi
AFTER UPDATE OF fiyat ON ilan
FOR EACH ROW
EXECUTE FUNCTION fn_trg_ilan_fiyat_gecmisi();


-- 2. TETİKLEYİCİ: Sözleşme İmzalandığında İlanı Otomatik Kapatma (İş Kuralı 22)
CREATE OR REPLACE FUNCTION fn_trg_sozlesme_ilan_kapat()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE ilan
    SET durum = 'Kapandi'
    WHERE ilan_id = NEW.ilan_id;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_sozlesme_ilan_kapat
AFTER INSERT ON sozlesme
FOR EACH ROW
EXECUTE FUNCTION fn_trg_sozlesme_ilan_kapat();


-- 3. TETİKLEYİCİ: Danışman Randevu Saat Çakışması Kontrolü (İş Kuralı 18 - 1 saatlik aralık)
CREATE OR REPLACE FUNCTION fn_trg_randevu_cakisma_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.durum <> 'Iptal' THEN
        IF EXISTS (
            SELECT 1
            FROM randevu r
            WHERE r.danisman_id = NEW.danisman_id
              AND r.randevu_id <> COALESCE(NEW.randevu_id, -1)
              AND r.durum <> 'Iptal'
              AND r.randevu_zamani < (NEW.randevu_zamani + INTERVAL '1 hour')
              AND (r.randevu_zamani + INTERVAL '1 hour') > NEW.randevu_zamani
        ) THEN
            RAISE EXCEPTION 'Danışmanın (ID: %) seçilen tarih ve saat aralığında (1 saat) çakışan başka bir randevusu bulunmaktadır.', NEW.danisman_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_randevu_cakisma_kontrol
BEFORE INSERT OR UPDATE ON randevu
FOR EACH ROW
EXECUTE FUNCTION fn_trg_randevu_cakisma_kontrol();


-- 4. TETİKLEYİCİ: Kalıtım (Ayrık Genelleme) Üst Tür - Alt Tür Tutarlılık Denetimi
CREATE OR REPLACE FUNCTION fn_trg_alt_tur_dogrula()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_beklenen_tur VARCHAR(10);
    v_gercek_tur   VARCHAR(10);
BEGIN
    v_beklenen_tur := TG_ARGV[0];

    SELECT tur INTO v_gercek_tur
    FROM gayrimenkul
    WHERE gayrimenkul_id = NEW.gayrimenkul_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Gayrimenkul (ID: %) bulunamadı.', NEW.gayrimenkul_id;
    END IF;

    IF v_gercek_tur <> v_beklenen_tur THEN
        RAISE EXCEPTION 'Kalıtım ihlali: Gayrimenkul türü "%" iken "%" alt tablosuna kayıt eklenemez.', v_gercek_tur, v_beklenen_tur;
    END IF;

    -- Ayrıklık (disjoint) kontrolü: başka alt türde kayıt olmamalı
    IF v_beklenen_tur <> 'Daire' AND EXISTS (SELECT 1 FROM daire WHERE gayrimenkul_id = NEW.gayrimenkul_id) THEN
        RAISE EXCEPTION 'Ayrık kalıtım ihlali: Gayrimenkul zaten Daire tablosunda kayıtlı.';
    END IF;
    IF v_beklenen_tur <> 'Villa' AND EXISTS (SELECT 1 FROM villa WHERE gayrimenkul_id = NEW.gayrimenkul_id) THEN
        RAISE EXCEPTION 'Ayrık kalıtım ihlali: Gayrimenkul zaten Villa tablosunda kayıtlı.';
    END IF;
    IF v_beklenen_tur <> 'Arsa' AND EXISTS (SELECT 1 FROM arsa WHERE gayrimenkul_id = NEW.gayrimenkul_id) THEN
        RAISE EXCEPTION 'Ayrık kalıtım ihlali: Gayrimenkul zaten Arsa tablosunda kayıtlı.';
    END IF;
    IF v_beklenen_tur <> 'Isyeri' AND EXISTS (SELECT 1 FROM isyeri WHERE gayrimenkul_id = NEW.gayrimenkul_id) THEN
        RAISE EXCEPTION 'Ayrık kalıtım ihlali: Gayrimenkul zaten İş Yeri tablosunda kayıtlı.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_daire_tur_kontrol
BEFORE INSERT OR UPDATE ON daire
FOR EACH ROW EXECUTE FUNCTION fn_trg_alt_tur_dogrula('Daire');

CREATE TRIGGER trg_villa_tur_kontrol
BEFORE INSERT OR UPDATE ON villa
FOR EACH ROW EXECUTE FUNCTION fn_trg_alt_tur_dogrula('Villa');

CREATE TRIGGER trg_arsa_tur_kontrol
BEFORE INSERT OR UPDATE ON arsa
FOR EACH ROW EXECUTE FUNCTION fn_trg_alt_tur_dogrula('Arsa');

CREATE TRIGGER trg_isyeri_tur_kontrol
BEFORE INSERT OR UPDATE ON isyeri
FOR EACH ROW EXECUTE FUNCTION fn_trg_alt_tur_dogrula('Isyeri');


-- 5. TETİKLEYİCİ (Ek): İlan Açılırken Yetki Sözleşmesi Geçerlilik Kontrolü (İş Kuralı 10)
-- Not: İlanın gayrimenkulü ile yetki sözleşmesinin gayrimenkulü arasındaki tutarlılık, INSERT'e ek olarak UPDATE'te de
-- bileşik yabancı anahtar (fk_ilan_yetki_gayrimenkul) ile garanti edilir. Bu tetikleyici yalnızca ilan AÇILIRKEN
-- yetkinin aktif olmasını ve tarih aralığını denetler (sonradan ilan kapatılırken/güncellenirken yetki bitmiş olabilir).
CREATE OR REPLACE FUNCTION fn_trg_ilan_yetki_dogrula()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_yetki RECORD;
BEGIN
    SELECT gayrimenkul_id, durum, baslangic_tarihi, bitis_tarihi
    INTO v_yetki
    FROM yetki_sozlesmesi
    WHERE yetki_id = NEW.yetki_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Yetki sözleşmesi (ID: %) bulunamadı.', NEW.yetki_id;
    END IF;

    IF v_yetki.gayrimenkul_id <> NEW.gayrimenkul_id THEN
        RAISE EXCEPTION 'Yetki sözleşmesi (ID: %) seçilen gayrimenkule (ID: %) ait değil.', NEW.yetki_id, NEW.gayrimenkul_id;
    END IF;

    IF v_yetki.durum <> 'Aktif' OR NEW.ilan_tarihi < v_yetki.baslangic_tarihi OR NEW.ilan_tarihi > v_yetki.bitis_tarihi THEN
        RAISE EXCEPTION 'Yetki sözleşmesi aktif değil veya tarih aralığı geçersiz.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_ilan_yetki_dogrula
BEFORE INSERT ON ilan
FOR EACH ROW
EXECUTE FUNCTION fn_trg_ilan_yetki_dogrula();


-- 6. TETİKLEYİCİ (Ek): Mali Kayıt Bütünlüğü - Sözleşmenin Fiziksel Silinmesini Engelleme (İş Kuralı 23 ve 26)
CREATE OR REPLACE FUNCTION fn_trg_sozlesme_silme_engelle()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Mali kayıt bütünlüğü (İş Kuralı 23/26): Sözleşmeler fiziksel olarak silinemez. Durumu "Iptal" olarak güncelleyiniz.';
END;
$$;

CREATE TRIGGER trg_sozlesme_silme_engelle
BEFORE DELETE ON sozlesme
FOR EACH ROW
EXECUTE FUNCTION fn_trg_sozlesme_silme_engelle();


-- 7. TETİKLEYİCİ (Ek): Hisse Oranları Toplamı %100 Denetimi (İş Kuralı 4)
-- Hisseler tek tek eklendiği için denetim "ertelenmiş kısıt tetikleyicisi" (DEFERRABLE INITIALLY DEFERRED) ile
-- işlem sonunda (COMMIT) yapılır: bir işlem içinde %60 + %40 eklenebilir, ancak toplam %100 değilse işlem geri alınır.
CREATE OR REPLACE FUNCTION fn_hisse_toplam_kontrol(p_gayrimenkul_id INT)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_toplam NUMERIC;
BEGIN
    -- Gayrimenkul silinmişse (ON DELETE CASCADE) denetlenecek bir şey kalmaz.
    IF NOT EXISTS (SELECT 1 FROM gayrimenkul WHERE gayrimenkul_id = p_gayrimenkul_id) THEN
        RETURN;
    END IF;

    SELECT COALESCE(SUM(hisse_orani), 0) INTO v_toplam
    FROM gayrimenkul_sahiplik
    WHERE gayrimenkul_id = p_gayrimenkul_id;

    IF v_toplam <> 100 THEN
        RAISE EXCEPTION 'İş Kuralı 4 ihlali: Gayrimenkul (ID: %) hisse oranları toplamı %% % olamaz; toplam %%100 olmalıdır.',
            p_gayrimenkul_id, v_toplam
            USING ERRCODE = 'check_violation';
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION fn_trg_hisse_toplam_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_TABLE_NAME = 'gayrimenkul' THEN
        PERFORM fn_hisse_toplam_kontrol(NEW.gayrimenkul_id);
    ELSIF TG_OP = 'DELETE' THEN
        PERFORM fn_hisse_toplam_kontrol(OLD.gayrimenkul_id);
    ELSE
        PERFORM fn_hisse_toplam_kontrol(NEW.gayrimenkul_id);
        IF TG_OP = 'UPDATE' AND OLD.gayrimenkul_id <> NEW.gayrimenkul_id THEN
            PERFORM fn_hisse_toplam_kontrol(OLD.gayrimenkul_id);
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

-- Hisse eklenir / değiştirilir / silinirse ilgili gayrimenkulün toplamı denetlenir.
CREATE CONSTRAINT TRIGGER trg_sahiplik_hisse_toplam
AFTER INSERT OR UPDATE OR DELETE ON gayrimenkul_sahiplik
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION fn_trg_hisse_toplam_kontrol();

-- Hiç sahibi (hissesi) olmayan gayrimenkul kaydedilemez (toplam 0 ≠ 100).
CREATE CONSTRAINT TRIGGER trg_gayrimenkul_hisse_toplam
AFTER INSERT ON gayrimenkul
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION fn_trg_hisse_toplam_kontrol();


-- 8. TETİKLEYİCİ (Ek): Randevu - İlan Tutarlılığı (İş Kuralı 17)
--   a) Randevudaki danışman, ilanın danışmanı olmak zorundadır.
--   b) Kapanmış / iptal edilmiş ilana yeni (Planlandı) randevu verilemez.
-- Geçmiş randevuların durumu (ör. Planlandı -> Tamamlandı) ilan kapandıktan sonra da güncellenebilir.
CREATE OR REPLACE FUNCTION fn_trg_randevu_ilan_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_ilan_danisman INT;
    v_ilan_durum    VARCHAR(10);
BEGIN
    SELECT danisman_id, durum INTO v_ilan_danisman, v_ilan_durum
    FROM ilan
    WHERE ilan_id = NEW.ilan_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'İlan (ID: %) bulunamadı.', NEW.ilan_id;
    END IF;

    IF TG_OP = 'INSERT'
       OR OLD.ilan_id <> NEW.ilan_id
       OR OLD.danisman_id <> NEW.danisman_id THEN
        IF NEW.danisman_id <> v_ilan_danisman THEN
            RAISE EXCEPTION 'Randevudaki danışman (ID: %) ilanın danışmanı (ID: %) ile aynı olmalıdır.', NEW.danisman_id, v_ilan_danisman;
        END IF;
    END IF;

    IF NEW.durum = 'Planlandi'
       AND (TG_OP = 'INSERT'
            OR OLD.ilan_id <> NEW.ilan_id
            OR OLD.durum IS DISTINCT FROM NEW.durum
            OR OLD.randevu_zamani <> NEW.randevu_zamani) THEN
        IF v_ilan_durum <> 'Aktif' THEN
            RAISE EXCEPTION 'İlan (ID: %) "%" durumunda; yalnızca Aktif ilanlar için randevu planlanabilir.', NEW.ilan_id, v_ilan_durum;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_randevu_ilan_kontrol
BEFORE INSERT OR UPDATE ON randevu
FOR EACH ROW
EXECUTE FUNCTION fn_trg_randevu_ilan_kontrol();


-- 9. TETİKLEYİCİ (Ek): Sözleşme İptal Edilince İlanı Yeniden Açma (İş Kuralı 22 tamamlayıcısı)
-- Sözleşme "Iptal" olursa, ilan "Kapandi" durumundaysa tekrar "Aktif" yapılır; ancak yalnızca
--   * aynı gayrimenkul için başka aktif ilan yoksa (uq_ilan_aktif ile çakışmamak için) ve
--   * yetki sözleşmesi hâlâ geçerliyse (İş Kuralı 10) açılır.
-- Koşullar sağlanmıyorsa ilan "Kapandi" kalır (sözleşme iptali yine de gerçekleşir).
CREATE OR REPLACE FUNCTION fn_trg_sozlesme_iptal_ilan_ac()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE ilan i
    SET durum = 'Aktif'
    WHERE i.ilan_id = NEW.ilan_id
      AND i.durum = 'Kapandi'
      AND NOT EXISTS (
            SELECT 1 FROM ilan x
            WHERE x.gayrimenkul_id = i.gayrimenkul_id AND x.durum = 'Aktif')
      AND EXISTS (
            SELECT 1 FROM yetki_sozlesmesi y
            WHERE y.yetki_id = i.yetki_id
              AND y.durum = 'Aktif'
              AND CURRENT_DATE BETWEEN y.baslangic_tarihi AND y.bitis_tarihi);
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_sozlesme_iptal_ilan_ac
AFTER UPDATE OF durum ON sozlesme
FOR EACH ROW
WHEN (OLD.durum <> 'Iptal' AND NEW.durum = 'Iptal')
EXECUTE FUNCTION fn_trg_sozlesme_iptal_ilan_ac();
-- ============================================================================
-- EMLAK VE GAYRİMENKUL YÖNETİM SİSTEMİ (EGYS)
-- 04_seed_data.sql : Örnek Başlangıç Verileri (Tüm 22 Tabloyu Kapsar)
-- ============================================================================

-- 1. ŞEHİRLER
INSERT INTO sehir (sehir_adi) VALUES
('Sakarya'),
('İstanbul'),
('Ankara');

-- 2. İLÇELER
INSERT INTO ilce (ilce_adi, sehir_id) VALUES
('Serdivan',  (SELECT sehir_id FROM sehir WHERE sehir_adi = 'Sakarya')),
('Adapazarı', (SELECT sehir_id FROM sehir WHERE sehir_adi = 'Sakarya')),
('Sapanca',   (SELECT sehir_id FROM sehir WHERE sehir_adi = 'Sakarya')),
('Kadıköy',   (SELECT sehir_id FROM sehir WHERE sehir_adi = 'İstanbul')),
('Beşiktaş',  (SELECT sehir_id FROM sehir WHERE sehir_adi = 'İstanbul')),
('Çankaya',   (SELECT sehir_id FROM sehir WHERE sehir_adi = 'Ankara'));

-- 3. MÜLK SAHİPLERİ
INSERT INTO mulk_sahibi (ad, soyad, tc_no, telefon, email) VALUES
('Ahmet',   'Yılmaz',  '11111111110', '05321112233', 'ahmet.yilmaz@example.com'),
('Fatma',   'Kaya',    '22222222220', '05332223344', 'fatma.kaya@example.com'),
('Mehmet',  'Demir',   '33333333330', '05343334455', 'mehmet.demir@example.com'),
('Zeynep',  'Şahin',   '44444444440', '05354445566', 'zeynep.sahin@example.com'),
('Mustafa', 'Çelik',   '55555555550', '05365556677', 'mustafa.celik@example.com');

-- 4. ÖZELLİKLER
INSERT INTO ozellik (ozellik_adi) VALUES
('Klima'),
('Balkon'),
('Güvenlik'),
('Otopark'),
('Doğalgaz'),
('Akıllı Ev'),
('Deniz / Göl Manzarası'),
('Fiber İnternet');

-- 5. DANIŞMANLAR
INSERT INTO danisman (ad, soyad, telefon, email, prim_orani, ise_giris_tarihi) VALUES
('Elif',   'Arslan', '05411112233', 'elif.arslan@egys.com',   35.00, '2024-03-15'),
('Kerem',  'Öztürk', '05422223344', 'kerem.ozturk@egys.com',  30.00, '2024-09-01'),
('Selin',  'Aydın',  '05433334455', 'selin.aydin@egys.com',   40.00, '2023-11-10');

-- 6. KULLANICILAR (Şifreler tüm demo hesaplar için '123456' -> SHA-256)
INSERT INTO kullanici (kullanici_adi, sifre_hash, rol, danisman_id, aktif_mi) VALUES
('admin',  '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', 'Yonetici', NULL, TRUE),
('elif',   '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', 'Danisman', 1,    TRUE),
('kerem',  '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', 'Danisman', 2,    TRUE),
('selin',  '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', 'Danisman', 3,    TRUE);

-- 7. MÜŞTERİLER
INSERT INTO musteri (ad, soyad, telefon, email, musteri_tipi) VALUES
('Burak',  'Yıldız',  '05511112233', 'burak.yildiz@example.com',  'Alici'),
('Ayşe',   'Koç',     '05522223344', 'ayse.koc@example.com',      'Kiraci'),
('Emre',   'Aksoy',   '05533334455', 'emre.aksoy@example.com',    'Her_ikisi'),
('Deniz',  'Polat',   '05544445566', 'deniz.polat@example.com',   'Alici'),
('Ceren',  'Güneş',   '05555556677', 'ceren.gunes@example.com',   'Kiraci');

-- 8. GAYRİMENKULLER + ALT TÜRLER + SAHİPLİK (fn_gayrimenkul_ekle ile)
-- Gayrimenkul 1: Daire (Serdivan) - Hisseli mülkiyet (%60 Ahmet + %40 Fatma)
-- İş Kuralı 4 (hisse toplamı %100) işlem sonunda denetlendiği için iki hisse aynı işlemde eklenir.
BEGIN;
SELECT fn_gayrimenkul_ekle(
    'Üniversite Cad. No: 42 Daire: 8', 'Kemalpaşa Mah.', 135.00, 4, 'Daire',
    (SELECT ilce_id FROM ilce WHERE ilce_adi = 'Serdivan'),
    1, 60.00,
    p_kat_no := 3, p_oda_sayisi := '3+1', p_asansor_var_mi := TRUE, p_esyali_mi := FALSE
);
INSERT INTO gayrimenkul_sahiplik (gayrimenkul_id, sahip_id, hisse_orani) VALUES (1, 2, 40.00);
COMMIT;

-- Gayrimenkul 2: Villa (Sapanca)
SELECT fn_gayrimenkul_ekle(
    'Göl Kenarı Sok. No: 15', 'Kırkpınar Mah.', 280.00, 2, 'Villa',
    (SELECT ilce_id FROM ilce WHERE ilce_adi = 'Sapanca'),
    3, 100.00,
    p_oda_sayisi := '5+1', p_bahce_m2 := 450.00, p_havuz_var_mi := TRUE, p_kat_sayisi := 2
);

-- Gayrimenkul 3: İş Yeri (Adapazarı)
SELECT fn_gayrimenkul_ekle(
    'Çark Cad. No: 118/A', 'İstiklal Mah.', 190.00, 8, 'Isyeri',
    (SELECT ilce_id FROM ilce WHERE ilce_adi = 'Adapazarı'),
    4, 100.00,
    p_isyeri_tipi := 'Mağaza / Dükkan', p_vitrin_var_mi := TRUE, p_depo_var_mi := TRUE
);

-- Gayrimenkul 4: Arsa (Sapanca) - Henüz ilanı açılmamış örnek
SELECT fn_gayrimenkul_ekle(
    'Yayla Yolu Mevkii 142 Ada 7 Parsel', 'Yanık Mah.', 850.00, 0, 'Arsa',
    (SELECT ilce_id FROM ilce WHERE ilce_adi = 'Sapanca'),
    5, 100.00,
    p_imar_durumu := 'Konut İmarlı (%25)', p_ada_no := '142', p_parsel_no := '7'
);

-- Gayrimenkul 5: Daire (Kadıköy) - Satışı tamamlanacak örnek
SELECT fn_gayrimenkul_ekle(
    'Bağdat Cad. No: 210 Daire: 12', 'Suadiye Mah.', 155.00, 6, 'Daire',
    (SELECT ilce_id FROM ilce WHERE ilce_adi = 'Kadıköy'),
    2, 100.00,
    p_kat_no := 5, p_oda_sayisi := '4+1', p_asansor_var_mi := TRUE, p_esyali_mi := TRUE
);

-- Gayrimenkul 6: Daire (Beşiktaş) - Kiralama sözleşmesi yapılacak örnek
SELECT fn_gayrimenkul_ekle(
    'Barbaros Bulvarı No: 74 Daire: 4', 'Yıldız Mah.', 105.00, 10, 'Daire',
    (SELECT ilce_id FROM ilce WHERE ilce_adi = 'Beşiktaş'),
    1, 100.00,
    p_kat_no := 2, p_oda_sayisi := '2+1', p_asansor_var_mi := TRUE, p_esyali_mi := TRUE
);

-- 9. GAYRİMENKUL ÖZELLİKLERİ
INSERT INTO gayrimenkul_ozellik (gayrimenkul_id, ozellik_id) VALUES
(1, 1), (1, 2), (1, 4), (1, 5), (1, 8),
(2, 1), (2, 3), (2, 4), (2, 6), (2, 7),
(3, 1), (3, 3), (3, 8),
(5, 1), (5, 2), (5, 3), (5, 4), (5, 5),
(6, 1), (6, 5), (6, 8);

-- 10. FOTOĞRAFLAR
INSERT INTO fotograf (gayrimenkul_id, dosya_yolu) VALUES
(1, '/img/properties/daire_serdivan_salon.jpg'),
(1, '/img/properties/daire_serdivan_mutfak.jpg'),
(2, '/img/properties/villa_sapanca_dis.jpg'),
(2, '/img/properties/villa_sapanca_havuz.jpg'),
(3, '/img/properties/isyeri_adapazari_vitrin.jpg'),
(4, '/img/properties/arsa_sapanca_parsel.jpg'),
(5, '/img/properties/daire_kadikoy_salon.jpg'),
(6, '/img/properties/daire_besiktas_oda.jpg');

-- 11. YETKİ SÖZLEŞMELERİ
INSERT INTO yetki_sozlesmesi (gayrimenkul_id, sahip_id, baslangic_tarihi, bitis_tarihi, komisyon_orani, munhasir_mi, durum) VALUES
(1, 1, CURRENT_DATE - INTERVAL '20 days', CURRENT_DATE + INTERVAL '160 days', 2.00, TRUE,  'Aktif'),
(2, 3, CURRENT_DATE - INTERVAL '15 days', CURRENT_DATE + INTERVAL '165 days', 2.50, TRUE,  'Aktif'),
(3, 4, CURRENT_DATE - INTERVAL '10 days', CURRENT_DATE + INTERVAL '170 days', 2.00, FALSE, 'Aktif'),
(4, 5, CURRENT_DATE - INTERVAL '5 days',  CURRENT_DATE + INTERVAL '175 days', 3.00, TRUE,  'Aktif'),
(5, 2, CURRENT_DATE - INTERVAL '40 days', CURRENT_DATE + INTERVAL '140 days', 2.00, TRUE,  'Aktif'),
(6, 1, CURRENT_DATE - INTERVAL '35 days', CURRENT_DATE + INTERVAL '145 days', 2.00, FALSE, 'Aktif');

-- 12. İLANLAR (fn_ilan_yayinla ile)
SELECT fn_ilan_yayinla(1, 1, 'Satilik', 4750000.00); -- İlan 1
SELECT fn_ilan_yayinla(2, 2, 'Kiralik', 65000.00);   -- İlan 2
SELECT fn_ilan_yayinla(3, 3, 'Satilik', 9200000.00); -- İlan 3
SELECT fn_ilan_yayinla(5, 1, 'Satilik', 14500000.00);-- İlan 4 (sözleşmeye dönüşecek)
SELECT fn_ilan_yayinla(6, 2, 'Kiralik', 42000.00);   -- İlan 5 (sözleşmeye dönüşecek)

-- Tetikleyiciyi (trg_ilan_fiyat_gecmisi) çalıştırmak için örnek fiyat güncellemesi
SELECT set_config('egys.kullanici_id', '1', FALSE);
UPDATE ilan SET fiyat = 4600000.00 WHERE ilan_id = 1;
UPDATE ilan SET fiyat = 62000.00   WHERE ilan_id = 2;
SELECT set_config('egys.kullanici_id', '', FALSE);

-- 13. RANDEVULAR
INSERT INTO randevu (ilan_id, musteri_id, danisman_id, randevu_zamani, durum) VALUES
(1, 1, 1, (CURRENT_DATE + INTERVAL '2 days' + TIME '11:00')::TIMESTAMP, 'Planlandi'),
(1, 3, 1, (CURRENT_DATE + INTERVAL '2 days' + TIME '14:00')::TIMESTAMP, 'Planlandi'),
(2, 2, 2, (CURRENT_DATE - INTERVAL '2 days' + TIME '15:00')::TIMESTAMP, 'Tamamlandi'),
(3, 4, 3, (CURRENT_DATE + INTERVAL '3 days' + TIME '10:30')::TIMESTAMP, 'Planlandi'),
(2, 5, 2, (CURRENT_DATE + INTERVAL '4 days' + TIME '16:00')::TIMESTAMP, 'Iptal');

-- 14. SÖZLEŞMELER, ÖDEMELER VE KOMİSYONLAR (fn_sozlesme_imzala ile)
-- Satış Sözleşmesi (İlan 4 -> Kapandi olur, 2 komisyon kaydı oluşur)
SELECT fn_sozlesme_imzala(4, 1, NULL, NULL, 14250000.00);

-- Kira Sözleşmesi (İlan 5 -> Kapandi olur, aylık ödeme planı ve Ev_sahibi komisyonu oluşur)
SELECT fn_sozlesme_imzala(5, 2, 84000.00, (CURRENT_DATE + INTERVAL '6 months')::DATE, 42000.00);

-- İlk kira taksitini tahsil et (fn_odeme_tahsil_et ile)
SELECT fn_odeme_tahsil_et(
    (SELECT MIN(odeme_id) FROM odeme WHERE sozlesme_id = 2),
    'Havale',
    CURRENT_DATE
);
