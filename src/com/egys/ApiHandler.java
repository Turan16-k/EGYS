package com.egys;

import com.sun.net.httpserver.HttpExchange;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * EGYS modullerinin (Gayrimenkul, Yetki, Ilan, Musteri, Randevu, Sozlesme/Odeme, Kullanici)
 * Arama, Ekleme, Silme ve Guncelleme isteklerini PostgreSQL JDBC uzerinden yonetir.
 */
public final class ApiHandler {
    private ApiHandler() {}

    public static void handle(HttpExchange ex, AuthHandler.SessionUser user) throws IOException {
        String path = ex.getRequestURI().getPath();
        String method = ex.getRequestMethod().toUpperCase();
        Map<String, String> query = Database.parseQuery(ex.getRequestURI().getRawQuery());

        try (Connection conn = Database.getConnection()) {
            Database.setSessionUserId(conn, user.kullaniciId);

            if (path.equals("/api/dashboard") && method.equals("GET")) {
                handleDashboard(ex, conn, user);
            } else if (path.equals("/api/lookups") && method.equals("GET")) {
                handleLookups(ex, conn, user);
            } else if (path.startsWith("/api/properties")) {
                handleProperties(ex, conn, path, method, query);
            } else if (path.startsWith("/api/authorities")) {
                handleAuthorities(ex, conn, path, method, query);
            } else if (path.startsWith("/api/listings")) {
                handleListings(ex, conn, user, path, method, query);
            } else if (path.startsWith("/api/customers")) {
                handleCustomers(ex, conn, path, method, query);
            } else if (path.startsWith("/api/appointments")) {
                handleAppointments(ex, conn, user, path, method, query);
            } else if (path.startsWith("/api/contracts")) {
                handleContracts(ex, conn, user, path, method, query);
            } else if (path.startsWith("/api/payments")) {
                handlePayments(ex, conn, user, path, method, query);
            } else if (path.equals("/api/commissions") && method.equals("GET")) {
                handleCommissions(ex, conn, user, query);
            } else if (path.startsWith("/api/users")) {
                if (!user.isYonetici()) {
                    Database.sendError(ex, 403, "Kullanıcı yönetimi yalnızca Yönetici rolü içindir.");
                    return;
                }
                handleUsers(ex, conn, path, method, query);
            } else if (path.startsWith("/api/advisors")) {
                handleAdvisors(ex, conn, user, path, method);
            } else {
                Database.sendError(ex, 404, "API uç noktası bulunamadı: " + path);
            }
        } catch (SQLException e) {
            Database.sendError(ex, 400, e.getMessage());
        } catch (Exception e) {
            Database.sendError(ex, 400, e.getMessage());
        }
    }

    private static Integer extractId(String path, String prefix) {
        if (path.equals(prefix)) return null;
        String rest = path.substring(prefix.length());
        if (rest.startsWith("/")) rest = rest.substring(1);
        int slash = rest.indexOf('/');
        String num = slash >= 0 ? rest.substring(0, slash) : rest;
        return num.isEmpty() ? null : Integer.valueOf(num);
    }

    private static void handleDashboard(HttpExchange ex, Connection conn, AuthHandler.SessionUser user) throws SQLException, IOException {
        Map<String, Object> stats = Database.queryOne(conn,
            """
            SELECT
                (SELECT COUNT(*) FROM gayrimenkul) AS toplam_gayrimenkul,
                (SELECT COUNT(*) FROM ilan WHERE durum = 'Aktif') AS aktif_ilan,
                (SELECT COUNT(*) FROM randevu WHERE durum = 'Planlandi') AS bekleyen_randevu,
                (SELECT COUNT(*) FROM sozlesme WHERE durum = 'Aktif') AS aktif_sozlesme,
                (SELECT COALESCE(SUM(tutar), 0) FROM komisyon) AS toplam_komisyon,
                (SELECT COUNT(*) FROM odeme WHERE odendi_mi = FALSE) AS bekleyen_odeme
            """);
        List<Map<String, Object>> sonIlanlar = Database.queryList(conn,
            """
            SELECT i.ilan_id, g.tur, s.sehir_adi, il.ilce_adi, g.mahalle, i.ilan_tipi, i.fiyat, i.durum,
                   d.ad || ' ' || d.soyad AS danisman
            FROM ilan i
            JOIN gayrimenkul g ON g.gayrimenkul_id = i.gayrimenkul_id
            JOIN ilce il ON il.ilce_id = g.ilce_id
            JOIN sehir s ON s.sehir_id = il.sehir_id
            JOIN danisman d ON d.danisman_id = i.danisman_id
            WHERE (? = TRUE OR i.danisman_id = ?)
            ORDER BY i.ilan_id DESC
            LIMIT 6
            """, user.isYonetici(), user.danismanId);
        List<Map<String, Object>> fiyatGecmisi = Database.queryList(conn,
            """
            SELECT fg.gecmis_id, fg.ilan_id, g.tur, il.ilce_adi, fg.eski_fiyat, fg.yeni_fiyat,
                   TO_CHAR(fg.degisim_tarihi, 'YYYY-MM-DD HH24:MI') AS degisim_tarihi,
                   COALESCE(k.kullanici_adi, 'Sistem') AS degistiren
            FROM ilan_fiyat_gecmisi fg
            JOIN ilan i ON i.ilan_id = fg.ilan_id
            JOIN gayrimenkul g ON g.gayrimenkul_id = i.gayrimenkul_id
            JOIN ilce il ON il.ilce_id = g.ilce_id
            LEFT JOIN kullanici k ON k.kullanici_id = fg.degistiren_id
            ORDER BY fg.gecmis_id DESC
            LIMIT 6
            """);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("stats", stats);
        out.put("son_ilanlar", sonIlanlar);
        out.put("fiyat_gecmisi", fiyatGecmisi);
        Database.sendJson(ex, 200, out);
    }

    private static void handleLookups(HttpExchange ex, Connection conn, AuthHandler.SessionUser user) throws SQLException, IOException {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("sehirler", Database.queryList(conn, "SELECT sehir_id, sehir_adi FROM sehir ORDER BY sehir_adi"));
        out.put("ilceler", Database.queryList(conn, "SELECT ilce_id, ilce_adi, sehir_id FROM ilce ORDER BY ilce_adi"));
        out.put("sahipler", Database.queryList(conn, "SELECT sahip_id, ad || ' ' || soyad AS ad_soyad, tc_no, telefon FROM mulk_sahibi ORDER BY ad, soyad"));
        out.put("danismanlar", Database.queryList(conn, "SELECT danisman_id, ad || ' ' || soyad AS ad_soyad, prim_orani FROM danisman ORDER BY ad, soyad"));
        out.put("musteriler", Database.queryList(conn, "SELECT musteri_id, ad || ' ' || soyad AS ad_soyad, musteri_tipi, telefon FROM musteri ORDER BY ad, soyad"));
        out.put("ozellikler", Database.queryList(conn, "SELECT ozellik_id, ozellik_adi FROM ozellik ORDER BY ozellik_adi"));
        out.put("gayrimenkuller", Database.queryList(conn,
            """
            SELECT g.gayrimenkul_id, g.tur || ' - ' || il.ilce_adi || ' / ' || COALESCE(g.mahalle, '') || ' (' || g.metrekare || ' m²)' AS etiket, g.tur
            FROM gayrimenkul g
            JOIN ilce il ON il.ilce_id = g.ilce_id
            ORDER BY g.gayrimenkul_id DESC
            """));
        out.put("aktif_ilanlar", Database.queryList(conn,
            """
            SELECT i.ilan_id, i.ilan_tipi, i.fiyat, i.danisman_id,
                   '#' || i.ilan_id || ' ' || g.tur || ' (' || i.ilan_tipi || ' - ' || il.ilce_adi || ')' AS etiket
            FROM ilan i
            JOIN gayrimenkul g ON g.gayrimenkul_id = i.gayrimenkul_id
            JOIN ilce il ON il.ilce_id = g.ilce_id
            WHERE i.durum = 'Aktif' AND (? = TRUE OR i.danisman_id = ?)
            ORDER BY i.ilan_id DESC
            """, user.isYonetici(), user.danismanId));
        Database.sendJson(ex, 200, out);
    }

    // --- 1. GAYRİMENKUL MODÜLÜ (fn_gayrimenkul_ara & fn_gayrimenkul_ekle kullanır) ---
    private static void handleProperties(HttpExchange ex, Connection conn, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        Integer id = extractId(path, "/api/properties");
        if (method.equals("GET") && id == null) {
            Integer sehirId = parseIntOrNull(query.get("sehir_id"));
            Integer ilceId = parseIntOrNull(query.get("ilce_id"));
            String tur = emptyToNull(query.get("tur"));
            String ilanTipi = emptyToNull(query.get("ilan_tipi"));
            java.math.BigDecimal minM2 = parseDecOrNull(query.get("min_m2"));
            java.math.BigDecimal maxFiyat = parseDecOrNull(query.get("max_fiyat"));
            String q = emptyToNull(query.get("q"));

            List<Map<String, Object>> rows = Database.queryList(conn,
                "SELECT * FROM fn_gayrimenkul_ara(?, ?, ?, ?, ?, NULL, ?, ?)",
                sehirId, ilceId, tur, ilanTipi, minM2, maxFiyat, q);
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("GET") && id != null) {
            Map<String, Object> prop = Database.queryOne(conn,
                """
                SELECT g.*, il.ilce_adi, il.sehir_id, s.sehir_adi,
                       d.kat_no, d.oda_sayisi AS d_oda_sayisi, d.asansor_var_mi, d.esyali_mi,
                       v.bahce_m2, v.havuz_var_mi, v.kat_sayisi, v.oda_sayisi AS v_oda_sayisi,
                       a.imar_durumu, a.ada_no, a.parsel_no,
                       iy.isyeri_tipi, iy.vitrin_var_mi, iy.depo_var_mi,
                       (SELECT gs.sahip_id FROM gayrimenkul_sahiplik gs WHERE gs.gayrimenkul_id = g.gayrimenkul_id LIMIT 1) AS sahip_id,
                       (SELECT gs.hisse_orani FROM gayrimenkul_sahiplik gs WHERE gs.gayrimenkul_id = g.gayrimenkul_id LIMIT 1) AS hisse_orani
                FROM gayrimenkul g
                JOIN ilce il ON il.ilce_id = g.ilce_id
                JOIN sehir s ON s.sehir_id = il.sehir_id
                LEFT JOIN daire d ON d.gayrimenkul_id = g.gayrimenkul_id
                LEFT JOIN villa v ON v.gayrimenkul_id = g.gayrimenkul_id
                LEFT JOIN arsa a ON a.gayrimenkul_id = g.gayrimenkul_id
                LEFT JOIN isyeri iy ON iy.gayrimenkul_id = g.gayrimenkul_id
                WHERE g.gayrimenkul_id = ?
                """, id);
            if (prop == null) {
                Database.sendError(ex, 404, "Gayrimenkul bulunamadı.");
                return;
            }
            Database.sendJson(ex, 200, prop);
        } else if (method.equals("POST") && id == null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            String sql = """
                SELECT fn_gayrimenkul_ekle(
                    ?, ?, ?, ?, ?, ?, ?, ?,
                    ?, ?, ?, ?,
                    ?, ?, ?,
                    ?, ?, ?,
                    ?, ?, ?
                ) AS gayrimenkul_id
                """;
            Map<String, Object> res = Database.queryOne(conn, sql,
                Database.str(b, "adres"),
                Database.str(b, "mahalle"),
                Database.decVal(b, "metrekare"),
                Database.intVal(b, "bina_yasi"),
                Database.str(b, "tur"),
                Database.intVal(b, "ilce_id"),
                Database.intVal(b, "sahip_id"),
                Database.decVal(b, "hisse_orani") != null ? Database.decVal(b, "hisse_orani") : new java.math.BigDecimal("100.00"),
                Database.intVal(b, "kat_no"),
                Database.str(b, "oda_sayisi"),
                Database.boolVal(b, "asansor_var_mi", false),
                Database.boolVal(b, "esyali_mi", false),
                Database.decVal(b, "bahce_m2") != null ? Database.decVal(b, "bahce_m2") : java.math.BigDecimal.ZERO,
                Database.boolVal(b, "havuz_var_mi", false),
                Database.intVal(b, "kat_sayisi"),
                Database.str(b, "imar_durumu"),
                Database.str(b, "ada_no"),
                Database.str(b, "parsel_no"),
                Database.str(b, "isyeri_tipi"),
                Database.boolVal(b, "vitrin_var_mi", false),
                Database.boolVal(b, "depo_var_mi", false)
            );
            Database.sendJson(ex, 201, res);
        } else if (method.equals("PUT") && id != null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            conn.setAutoCommit(false);
            try {
                Map<String, Object> existing = Database.queryOne(conn, "SELECT tur FROM gayrimenkul WHERE gayrimenkul_id = ?", id);
                if (existing == null) {
                    conn.rollback();
                    Database.sendError(ex, 404, "Gayrimenkul bulunamadı.");
                    return;
                }
                String tur = String.valueOf(existing.get("tur"));
                Database.executeUpdate(conn,
                    "UPDATE gayrimenkul SET adres = ?, mahalle = ?, metrekare = ?, bina_yasi = ?, ilce_id = ? WHERE gayrimenkul_id = ?",
                    Database.str(b, "adres"), Database.str(b, "mahalle"), Database.decVal(b, "metrekare"),
                    Database.intVal(b, "bina_yasi"), Database.intVal(b, "ilce_id"), id);
                switch (tur) {
                    case "Daire" -> Database.executeUpdate(conn,
                        "UPDATE daire SET kat_no = ?, oda_sayisi = ?, asansor_var_mi = ?, esyali_mi = ? WHERE gayrimenkul_id = ?",
                        Database.intVal(b, "kat_no"), Database.str(b, "oda_sayisi"),
                        Database.boolVal(b, "asansor_var_mi", false), Database.boolVal(b, "esyali_mi", false), id);
                    case "Villa" -> Database.executeUpdate(conn,
                        "UPDATE villa SET bahce_m2 = ?, havuz_var_mi = ?, kat_sayisi = ?, oda_sayisi = ? WHERE gayrimenkul_id = ?",
                        Database.decVal(b, "bahce_m2"), Database.boolVal(b, "havuz_var_mi", false),
                        Database.intVal(b, "kat_sayisi"), Database.str(b, "oda_sayisi"), id);
                    case "Arsa" -> Database.executeUpdate(conn,
                        "UPDATE arsa SET imar_durumu = ?, ada_no = ?, parsel_no = ? WHERE gayrimenkul_id = ?",
                        Database.str(b, "imar_durumu"), Database.str(b, "ada_no"), Database.str(b, "parsel_no"), id);
                    case "Isyeri" -> Database.executeUpdate(conn,
                        "UPDATE isyeri SET isyeri_tipi = ?, vitrin_var_mi = ?, depo_var_mi = ? WHERE gayrimenkul_id = ?",
                        Database.str(b, "isyeri_tipi"), Database.boolVal(b, "vitrin_var_mi", false),
                        Database.boolVal(b, "depo_var_mi", false), id);
                }
                conn.commit();
                Database.sendJson(ex, 200, Map.of("ok", true));
            } catch (SQLException err) {
                conn.rollback();
                throw err;
            } finally {
                conn.setAutoCommit(true);
            }
        } else if (method.equals("DELETE") && id != null) {
            int n = Database.executeUpdate(conn, "DELETE FROM gayrimenkul WHERE gayrimenkul_id = ?", id);
            if (n == 0) Database.sendError(ex, 404, "Gayrimenkul bulunamadı.");
            else Database.sendJson(ex, 200, Map.of("ok", true));
        } else {
            Database.sendError(ex, 405, "Desteklenmeyen yöntem.");
        }
    }

    // --- 2. YETKİ SÖZLEŞMELERİ MODÜLÜ ---
    private static void handleAuthorities(HttpExchange ex, Connection conn, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        Integer id = extractId(path, "/api/authorities");
        if (method.equals("GET")) {
            String q = emptyToNull(query.get("q"));
            String durum = emptyToNull(query.get("durum"));
            List<Map<String, Object>> rows = Database.queryList(conn,
                """
                SELECT y.*, g.tur || ' - ' || il.ilce_adi || ' / ' || COALESCE(g.mahalle,'') AS gayrimenkul_ozet,
                       ms.ad || ' ' || ms.soyad AS sahip_ad_soyad
                FROM yetki_sozlesmesi y
                JOIN gayrimenkul g ON g.gayrimenkul_id = y.gayrimenkul_id
                JOIN ilce il ON il.ilce_id = g.ilce_id
                JOIN mulk_sahibi ms ON ms.sahip_id = y.sahip_id
                WHERE (?::VARCHAR IS NULL OR y.durum = ?)
                  AND (?::VARCHAR IS NULL OR g.adres ILIKE '%' || ? || '%' OR ms.ad ILIKE '%' || ? || '%' OR ms.soyad ILIKE '%' || ? || '%')
                ORDER BY y.yetki_id DESC
                """, durum, durum, q, q, q, q);
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("POST")) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Map<String, Object> row = Database.queryOne(conn,
                """
                INSERT INTO yetki_sozlesmesi (gayrimenkul_id, sahip_id, baslangic_tarihi, bitis_tarihi, komisyon_orani, munhasir_mi, durum)
                VALUES (?, ?, ?, ?, ?, ?, COALESCE(?, 'Aktif'))
                RETURNING yetki_id
                """,
                Database.intVal(b, "gayrimenkul_id"), Database.intVal(b, "sahip_id"),
                Database.dateVal(b, "baslangic_tarihi"), Database.dateVal(b, "bitis_tarihi"),
                Database.decVal(b, "komisyon_orani"), Database.boolVal(b, "munhasir_mi", false),
                Database.str(b, "durum"));
            Database.sendJson(ex, 201, row);
        } else if (method.equals("PUT") && id != null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Database.executeUpdate(conn,
                """
                UPDATE yetki_sozlesmesi
                SET baslangic_tarihi = ?, bitis_tarihi = ?, komisyon_orani = ?, munhasir_mi = ?, durum = ?
                WHERE yetki_id = ?
                """,
                Database.dateVal(b, "baslangic_tarihi"), Database.dateVal(b, "bitis_tarihi"),
                Database.decVal(b, "komisyon_orani"), Database.boolVal(b, "munhasir_mi", false),
                Database.str(b, "durum"), id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        } else if (method.equals("DELETE") && id != null) {
            Database.executeUpdate(conn, "UPDATE yetki_sozlesmesi SET durum = 'Iptal' WHERE yetki_id = ?", id);
            Database.sendJson(ex, 200, Map.of("ok", true, "message", "Yetki sözleşmesi iptal edildi."));
        }
    }

    // --- 3. İLANLAR MODÜLÜ (fn_ilan_yayinla & trg_ilan_fiyat_gecmisi) ---
    private static void handleListings(HttpExchange ex, Connection conn, AuthHandler.SessionUser user, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        if (path.matches("/api/listings/\\d+/history") && method.equals("GET")) {
            Integer id = extractId(path, "/api/listings");
            List<Map<String, Object>> hist = Database.queryList(conn,
                """
                SELECT fg.gecmis_id, fg.eski_fiyat, fg.yeni_fiyat,
                       TO_CHAR(fg.degisim_tarihi, 'YYYY-MM-DD HH24:MI:SS') AS degisim_tarihi,
                       COALESCE(k.kullanici_adi, 'Sistem') AS degistiren
                FROM ilan_fiyat_gecmisi fg
                LEFT JOIN kullanici k ON k.kullanici_id = fg.degistiren_id
                WHERE fg.ilan_id = ?
                ORDER BY fg.gecmis_id DESC
                """, id);
            Database.sendJson(ex, 200, hist);
            return;
        }
        Integer id = extractId(path, "/api/listings");
        if (method.equals("GET")) {
            String q = emptyToNull(query.get("q"));
            String durum = emptyToNull(query.get("durum"));
            String tip = emptyToNull(query.get("ilan_tipi"));
            List<Map<String, Object>> rows = Database.queryList(conn,
                """
                SELECT i.*, g.tur, g.metrekare, g.adres, g.mahalle, il.ilce_adi, s.sehir_adi,
                       d.ad || ' ' || d.soyad AS danisman_ad_soyad
                FROM ilan i
                JOIN gayrimenkul g ON g.gayrimenkul_id = i.gayrimenkul_id
                JOIN ilce il ON il.ilce_id = g.ilce_id
                JOIN sehir s ON s.sehir_id = il.sehir_id
                JOIN danisman d ON d.danisman_id = i.danisman_id
                WHERE (? = TRUE OR i.danisman_id = ?)
                  AND (?::VARCHAR IS NULL OR i.durum = ?)
                  AND (?::VARCHAR IS NULL OR i.ilan_tipi = ?)
                  AND (?::VARCHAR IS NULL OR g.adres ILIKE '%' || ? || '%' OR il.ilce_adi ILIKE '%' || ? || '%' OR g.tur ILIKE '%' || ? || '%')
                ORDER BY i.ilan_id DESC
                """, user.isYonetici(), user.danismanId, durum, durum, tip, tip, q, q, q, q);
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("POST")) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Integer danismanId = user.isYonetici() ? Database.intVal(b, "danisman_id") : user.danismanId;
            Map<String, Object> res = Database.queryOne(conn,
                "SELECT fn_ilan_yayinla(?, ?, ?, ?) AS ilan_id",
                Database.intVal(b, "gayrimenkul_id"), danismanId,
                Database.str(b, "ilan_tipi"), Database.decVal(b, "fiyat"));
            Database.sendJson(ex, 201, res);
        } else if (method.equals("PUT") && id != null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Database.executeUpdate(conn,
                "UPDATE ilan SET fiyat = ?, durum = COALESCE(?, durum), ilan_tipi = COALESCE(?, ilan_tipi) WHERE ilan_id = ?",
                Database.decVal(b, "fiyat"), Database.str(b, "durum"), Database.str(b, "ilan_tipi"), id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        } else if (method.equals("DELETE") && id != null) {
            Database.executeUpdate(conn, "UPDATE ilan SET durum = 'Iptal' WHERE ilan_id = ?", id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        }
    }

    // --- 4. MÜŞTERİLER MODÜLÜ ---
    private static void handleCustomers(HttpExchange ex, Connection conn, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        Integer id = extractId(path, "/api/customers");
        if (method.equals("GET")) {
            String q = emptyToNull(query.get("q"));
            String tip = emptyToNull(query.get("musteri_tipi"));
            List<Map<String, Object>> rows = Database.queryList(conn,
                """
                SELECT * FROM musteri
                WHERE (?::VARCHAR IS NULL OR musteri_tipi = ?)
                  AND (?::VARCHAR IS NULL OR ad ILIKE '%' || ? || '%' OR soyad ILIKE '%' || ? || '%' OR telefon ILIKE '%' || ? || '%')
                ORDER BY musteri_id DESC
                """, tip, tip, q, q, q, q);
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("POST")) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Map<String, Object> row = Database.queryOne(conn,
                "INSERT INTO musteri (ad, soyad, telefon, email, musteri_tipi) VALUES (?, ?, ?, ?, ?) RETURNING musteri_id",
                Database.str(b, "ad"), Database.str(b, "soyad"), Database.str(b, "telefon"),
                Database.str(b, "email"), Database.str(b, "musteri_tipi"));
            Database.sendJson(ex, 201, row);
        } else if (method.equals("PUT") && id != null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Database.executeUpdate(conn,
                "UPDATE musteri SET ad = ?, soyad = ?, telefon = ?, email = ?, musteri_tipi = ? WHERE musteri_id = ?",
                Database.str(b, "ad"), Database.str(b, "soyad"), Database.str(b, "telefon"),
                Database.str(b, "email"), Database.str(b, "musteri_tipi"), id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        } else if (method.equals("DELETE") && id != null) {
            Database.executeUpdate(conn, "DELETE FROM musteri WHERE musteri_id = ?", id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        }
    }

    // --- 5. RANDEVULAR MODÜLÜ (trg_randevu_cakisma_kontrol) ---
    private static void handleAppointments(HttpExchange ex, Connection conn, AuthHandler.SessionUser user, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        Integer id = extractId(path, "/api/appointments");
        if (method.equals("GET")) {
            String q = emptyToNull(query.get("q"));
            String durum = emptyToNull(query.get("durum"));
            List<Map<String, Object>> rows = Database.queryList(conn,
                """
                SELECT r.randevu_id, r.ilan_id, r.musteri_id, r.danisman_id,
                       TO_CHAR(r.randevu_zamani, 'YYYY-MM-DD"T"HH24:MI') AS randevu_zamani_iso,
                       TO_CHAR(r.randevu_zamani, 'YYYY-MM-DD HH24:MI') AS randevu_zamani,
                       r.durum,
                       m.ad || ' ' || m.soyad AS musteri_ad_soyad,
                       d.ad || ' ' || d.soyad AS danisman_ad_soyad,
                       g.tur || ' - ' || il.ilce_adi AS ilan_ozet
                FROM randevu r
                JOIN musteri m ON m.musteri_id = r.musteri_id
                JOIN danisman d ON d.danisman_id = r.danisman_id
                JOIN ilan i ON i.ilan_id = r.ilan_id
                JOIN gayrimenkul g ON g.gayrimenkul_id = i.gayrimenkul_id
                JOIN ilce il ON il.ilce_id = g.ilce_id
                WHERE (? = TRUE OR r.danisman_id = ?)
                  AND (?::VARCHAR IS NULL OR r.durum = ?)
                  AND (?::VARCHAR IS NULL OR m.ad ILIKE '%' || ? || '%' OR m.soyad ILIKE '%' || ? || '%' OR il.ilce_adi ILIKE '%' || ? || '%')
                ORDER BY r.randevu_zamani DESC
                """, user.isYonetici(), user.danismanId, durum, durum, q, q, q, q);
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("POST")) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            // Randevudaki danışman her zaman ilanın danışmanıdır (trg_randevu_ilan_kontrol bunu veritabanında da zorlar);
            // bu nedenle istemciden gelen danisman_id kullanılmaz, ilandan türetilir.
            Map<String, Object> row = Database.queryOne(conn,
                """
                INSERT INTO randevu (ilan_id, musteri_id, danisman_id, randevu_zamani, durum)
                SELECT i.ilan_id, ?, i.danisman_id, ?, 'Planlandi'
                FROM ilan i
                WHERE i.ilan_id = ? AND (? = TRUE OR i.danisman_id = ?)
                RETURNING randevu_id
                """,
                Database.intVal(b, "musteri_id"), Database.tsVal(b, "randevu_zamani"),
                Database.intVal(b, "ilan_id"), user.isYonetici(), user.danismanId);
            if (row == null) {
                Database.sendError(ex, 404, "İlan bulunamadı veya bu ilan için randevu oluşturma yetkiniz yok.");
                return;
            }
            Database.sendJson(ex, 201, row);
        } else if (method.equals("PUT") && id != null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Database.executeUpdate(conn,
                "UPDATE randevu SET randevu_zamani = COALESCE(?::TIMESTAMP, randevu_zamani), durum = ? WHERE randevu_id = ?",
                Database.tsVal(b, "randevu_zamani"), Database.str(b, "durum"), id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        } else if (method.equals("DELETE") && id != null) {
            Database.executeUpdate(conn, "DELETE FROM randevu WHERE randevu_id = ?", id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        }
    }

    // --- 6. SÖZLEŞMELER, ÖDEMELER & KOMİSYONLAR (fn_sozlesme_imzala & fn_odeme_tahsil_et) ---
    private static void handleContracts(HttpExchange ex, Connection conn, AuthHandler.SessionUser user, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        Integer id = extractId(path, "/api/contracts");
        if (method.equals("GET")) {
            String q = emptyToNull(query.get("q"));
            String tip = emptyToNull(query.get("sozlesme_tipi"));
            List<Map<String, Object>> rows = Database.queryList(conn,
                """
                SELECT sz.*, m.ad || ' ' || m.soyad AS musteri_ad_soyad,
                       d.ad || ' ' || d.soyad AS danisman_ad_soyad,
                       g.tur || ' - ' || il.ilce_adi || ' / ' || COALESCE(g.mahalle,'') AS gayrimenkul_ozet
                FROM sozlesme sz
                JOIN musteri m ON m.musteri_id = sz.musteri_id
                JOIN danisman d ON d.danisman_id = sz.danisman_id
                JOIN ilan i ON i.ilan_id = sz.ilan_id
                JOIN gayrimenkul g ON g.gayrimenkul_id = i.gayrimenkul_id
                JOIN ilce il ON il.ilce_id = g.ilce_id
                WHERE (? = TRUE OR sz.danisman_id = ?)
                  AND (?::VARCHAR IS NULL OR sz.sozlesme_tipi = ?)
                  AND (?::VARCHAR IS NULL OR m.ad ILIKE '%' || ? || '%' OR m.soyad ILIKE '%' || ? || '%' OR il.ilce_adi ILIKE '%' || ? || '%')
                ORDER BY sz.sozlesme_id DESC
                """, user.isYonetici(), user.danismanId, tip, tip, q, q, q, q);
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("POST")) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Map<String, Object> res = Database.queryOne(conn,
                "SELECT fn_sozlesme_imzala(?, ?, ?, ?, ?) AS sozlesme_id",
                Database.intVal(b, "ilan_id"), Database.intVal(b, "musteri_id"),
                Database.decVal(b, "depozito"), Database.dateVal(b, "bitis_tarihi"),
                Database.decVal(b, "tutar"));
            Database.sendJson(ex, 201, res);
        } else if (method.equals("PUT") && id != null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Database.executeUpdate(conn, "UPDATE sozlesme SET durum = ? WHERE sozlesme_id = ?", Database.str(b, "durum"), id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        } else if (method.equals("DELETE") && id != null) {
            // Fiziksel silme tetikleyici (trg_sozlesme_silme_engelle) tarafindan engellenir;
            // eger ?iptal=true gelirse durumu 'Iptal' yapar.
            if ("true".equals(query.get("iptal"))) {
                Database.executeUpdate(conn, "UPDATE sozlesme SET durum = 'Iptal' WHERE sozlesme_id = ?", id);
                Database.sendJson(ex, 200, Map.of("ok", true));
            } else {
                Database.executeUpdate(conn, "DELETE FROM sozlesme WHERE sozlesme_id = ?", id);
                Database.sendJson(ex, 200, Map.of("ok", true));
            }
        }
    }

    private static void handlePayments(HttpExchange ex, Connection conn, AuthHandler.SessionUser user, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        if (path.matches("/api/payments/\\d+/collect") && method.equals("POST")) {
            Integer id = extractId(path, "/api/payments");
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            java.sql.Date odemeTarihi = Database.dateVal(b, "odeme_tarihi");
            Map<String, Object> res = Database.queryOne(conn,
                "SELECT fn_odeme_tahsil_et(?, ?, COALESCE(?::DATE, CURRENT_DATE)) AS gecikme_tutari",
                id, Database.str(b, "odeme_yontemi"), odemeTarihi);
            Database.sendJson(ex, 200, res);
            return;
        }
        if (method.equals("GET")) {
            String durum = emptyToNull(query.get("durum"));
            List<Map<String, Object>> rows = Database.queryList(conn,
                """
                SELECT o.*, sz.sozlesme_tipi, m.ad || ' ' || m.soyad AS musteri_ad_soyad
                FROM odeme o
                JOIN sozlesme sz ON sz.sozlesme_id = o.sozlesme_id
                JOIN musteri m ON m.musteri_id = sz.musteri_id
                WHERE (? = TRUE OR sz.danisman_id = ?)
                  AND (?::VARCHAR IS NULL OR (?::VARCHAR = 'Odendi' AND o.odendi_mi = TRUE) OR (?::VARCHAR = 'Bekliyor' AND o.odendi_mi = FALSE))
                ORDER BY o.odendi_mi ASC, o.vade_tarihi ASC
                """, user.isYonetici(), user.danismanId, durum, durum, durum);
            Database.sendJson(ex, 200, rows);
        }
    }

    private static void handleCommissions(HttpExchange ex, Connection conn, AuthHandler.SessionUser user, Map<String, String> query)
            throws SQLException, IOException {
        List<Map<String, Object>> rows = Database.queryList(conn,
            """
            SELECT k.*, d.ad || ' ' || d.soyad AS danisman_ad_soyad, sz.sozlesme_tipi
            FROM komisyon k
            JOIN danisman d ON d.danisman_id = k.danisman_id
            JOIN sozlesme sz ON sz.sozlesme_id = k.sozlesme_id
            WHERE (? = TRUE OR k.danisman_id = ?)
            ORDER BY k.komisyon_id DESC
            """, user.isYonetici(), user.danismanId);
        Database.sendJson(ex, 200, rows);
    }

    // --- 7. KULLANICILAR & DANIŞMANLAR ---
    private static void handleUsers(HttpExchange ex, Connection conn, String path, String method, Map<String, String> query)
            throws SQLException, IOException {
        Integer id = extractId(path, "/api/users");
        if (method.equals("GET")) {
            String q = emptyToNull(query.get("q"));
            List<Map<String, Object>> rows = Database.queryList(conn,
                """
                SELECT k.kullanici_id, k.kullanici_adi, k.rol, k.danisman_id, k.aktif_mi,
                       TO_CHAR(k.son_giris, 'YYYY-MM-DD HH24:MI') AS son_giris,
                       COALESCE(d.ad || ' ' || d.soyad, '-') AS danisman_ad_soyad
                FROM kullanici k
                LEFT JOIN danisman d ON d.danisman_id = k.danisman_id
                WHERE (?::VARCHAR IS NULL OR k.kullanici_adi ILIKE '%' || ? || '%' OR COALESCE(d.ad, '') ILIKE '%' || ? || '%')
                ORDER BY k.kullanici_id ASC
                """, q, q, q);
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("POST")) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            String sifre = Database.str(b, "sifre");
            if (sifre == null) sifre = "123456";
            Map<String, Object> row = Database.queryOne(conn,
                """
                INSERT INTO kullanici (kullanici_adi, sifre_hash, rol, danisman_id, aktif_mi)
                VALUES (?, ?, ?, ?, TRUE) RETURNING kullanici_id
                """,
                Database.str(b, "kullanici_adi"), Database.sha256(sifre),
                Database.str(b, "rol"), Database.intVal(b, "danisman_id"));
            Database.sendJson(ex, 201, row);
        } else if (method.equals("PUT") && id != null) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            String yeniSifre = Database.str(b, "sifre");
            if (yeniSifre != null) {
                Database.executeUpdate(conn,
                    "UPDATE kullanici SET rol = ?, danisman_id = ?, aktif_mi = ?, sifre_hash = ? WHERE kullanici_id = ?",
                    Database.str(b, "rol"), Database.intVal(b, "danisman_id"),
                    Database.boolVal(b, "aktif_mi", true), Database.sha256(yeniSifre), id);
            } else {
                Database.executeUpdate(conn,
                    "UPDATE kullanici SET rol = ?, danisman_id = ?, aktif_mi = ? WHERE kullanici_id = ?",
                    Database.str(b, "rol"), Database.intVal(b, "danisman_id"),
                    Database.boolVal(b, "aktif_mi", true), id);
            }
            Database.sendJson(ex, 200, Map.of("ok", true));
        } else if (method.equals("DELETE") && id != null) {
            // İş Kuralı 30: Kullanıcılar silinmez, pasife alınır
            Database.executeUpdate(conn, "UPDATE kullanici SET aktif_mi = FALSE WHERE kullanici_id = ?", id);
            Database.sendJson(ex, 200, Map.of("ok", true));
        }
    }

    private static void handleAdvisors(HttpExchange ex, Connection conn, AuthHandler.SessionUser user, String path, String method)
            throws SQLException, IOException {
        if (method.equals("GET")) {
            List<Map<String, Object>> rows = Database.queryList(conn,
                "SELECT * FROM danisman ORDER BY danisman_id ASC");
            Database.sendJson(ex, 200, rows);
        } else if (method.equals("POST") && user.isYonetici()) {
            Map<String, Object> b = Database.parseJsonObject(Database.readBody(ex));
            Map<String, Object> row = Database.queryOne(conn,
                "INSERT INTO danisman (ad, soyad, telefon, email, prim_orani, ise_giris_tarihi) VALUES (?, ?, ?, ?, ?, ?) RETURNING danisman_id",
                Database.str(b, "ad"), Database.str(b, "soyad"), Database.str(b, "telefon"),
                Database.str(b, "email"), Database.decVal(b, "prim_orani"), Database.dateVal(b, "ise_giris_tarihi"));
            Database.sendJson(ex, 201, row);
        } else {
            Database.sendError(ex, 403, "Yetkiniz yok.");
        }
    }

    private static Integer parseIntOrNull(String s) {
        if (s == null || s.isBlank()) return null;
        return Integer.valueOf(s.trim());
    }

    private static java.math.BigDecimal parseDecOrNull(String s) {
        if (s == null || s.isBlank()) return null;
        return new java.math.BigDecimal(s.trim());
    }

    private static String emptyToNull(String s) {
        return (s == null || s.isBlank()) ? null : s.trim();
    }
}
