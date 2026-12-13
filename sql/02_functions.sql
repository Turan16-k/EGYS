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
