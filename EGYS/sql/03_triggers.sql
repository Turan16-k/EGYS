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
