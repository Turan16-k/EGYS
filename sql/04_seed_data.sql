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
