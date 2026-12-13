package com.egys;

import com.sun.net.httpserver.HttpExchange;
import java.io.IOException;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Oturum yonetimi ve rol bazli kimlik dogrulama (Yonetici / Danisman).
 */
public final class AuthHandler {
    public static final class SessionUser {
        public final int kullaniciId;
        public final String kullaniciAdi;
        public final String rol;
        public final Integer danismanId;
        public final String adSoyad;

        public SessionUser(int kullaniciId, String kullaniciAdi, String rol, Integer danismanId, String adSoyad) {
            this.kullaniciId = kullaniciId;
            this.kullaniciAdi = kullaniciAdi;
            this.rol = rol;
            this.danismanId = danismanId;
            this.adSoyad = adSoyad;
        }

        public boolean isYonetici() {
            return "Yonetici".equalsIgnoreCase(rol);
        }

        public Map<String, Object> toMap() {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("kullanici_id", kullaniciId);
            m.put("kullanici_adi", kullaniciAdi);
            m.put("rol", rol);
            m.put("danisman_id", danismanId);
            m.put("ad_soyad", adSoyad);
            return m;
        }
    }

    private static final Map<String, SessionUser> SESSIONS = new ConcurrentHashMap<>();

    private AuthHandler() {}

    public static SessionUser getSessionUser(HttpExchange ex) {
        String cookieHeader = ex.getRequestHeaders().getFirst("Cookie");
        if (cookieHeader == null) return null;
        for (String part : cookieHeader.split(";")) {
            String[] kv = part.trim().split("=", 2);
            if (kv.length == 2 && "EGYS_SID".equals(kv[0])) {
                return SESSIONS.get(kv[1]);
            }
        }
        return null;
    }

    public static void handleLogin(HttpExchange ex) throws IOException {
        if (!"POST".equalsIgnoreCase(ex.getRequestMethod())) {
            Database.sendError(ex, 405, "Yalnızca POST desteklenir.");
            return;
        }
        try {
            Map<String, Object> body = Database.parseJsonObject(Database.readBody(ex));
            String username = Database.str(body, "kullanici_adi");
            String password = Database.str(body, "sifre");
            if (username == null || password == null) {
                Database.sendError(ex, 400, "Kullanıcı adı ve şifre zorunludur.");
                return;
            }
            String hash = Database.sha256(password);
            try (Connection conn = Database.getConnection()) {
                Map<String, Object> row = Database.queryOne(conn,
                    """
                    SELECT k.kullanici_id, k.kullanici_adi, k.sifre_hash, k.rol, k.danisman_id, k.aktif_mi,
                           COALESCE(d.ad || ' ' || d.soyad, 'Sistem Yöneticisi') AS ad_soyad
                    FROM kullanici k
                    LEFT JOIN danisman d ON d.danisman_id = k.danisman_id
                    WHERE k.kullanici_adi = ?
                    """, username);
                if (row == null) {
                    Database.sendError(ex, 401, "Kullanıcı adı veya şifre hatalı.");
                    return;
                }
                if (!Boolean.TRUE.equals(row.get("aktif_mi"))) {
                    Database.sendError(ex, 403, "Bu kullanıcı hesabı pasife alınmıştır.");
                    return;
                }
                String storedHash = String.valueOf(row.get("sifre_hash"));
                if (!storedHash.equalsIgnoreCase(hash) && !storedHash.equals(password)) {
                    Database.sendError(ex, 401, "Kullanıcı adı veya şifre hatalı.");
                    return;
                }
                int kId = ((Number) row.get("kullanici_id")).intValue();
                Database.executeUpdate(conn, "UPDATE kullanici SET son_giris = CURRENT_TIMESTAMP WHERE kullanici_id = ?", kId);
                Integer dId = row.get("danisman_id") == null ? null : ((Number) row.get("danisman_id")).intValue();
                SessionUser user = new SessionUser(
                    kId,
                    String.valueOf(row.get("kullanici_adi")),
                    String.valueOf(row.get("rol")),
                    dId,
                    String.valueOf(row.get("ad_soyad"))
                );
                String sid = UUID.randomUUID().toString();
                SESSIONS.put(sid, user);
                ex.getResponseHeaders().add("Set-Cookie", "EGYS_SID=" + sid + "; Path=/; HttpOnly; SameSite=Lax");
                Database.sendJson(ex, 200, user.toMap());
            }
        } catch (SQLException e) {
            Database.sendError(ex, 500, e.getMessage());
        } catch (Exception e) {
            Database.sendError(ex, 400, e.getMessage());
        }
    }

    public static void handleLogout(HttpExchange ex) throws IOException {
        String cookieHeader = ex.getRequestHeaders().getFirst("Cookie");
        if (cookieHeader != null) {
            for (String part : cookieHeader.split(";")) {
                String[] kv = part.trim().split("=", 2);
                if (kv.length == 2 && "EGYS_SID".equals(kv[0])) {
                    SESSIONS.remove(kv[1]);
                }
            }
        }
        ex.getResponseHeaders().add("Set-Cookie", "EGYS_SID=; Path=/; Max-Age=0");
        Database.sendJson(ex, 200, Map.of("ok", true));
    }

    public static void handleMe(HttpExchange ex) throws IOException {
        SessionUser user = getSessionUser(ex);
        if (user == null) {
            Database.sendError(ex, 401, "Oturum bulunamadı.");
            return;
        }
        Database.sendJson(ex, 200, user.toMap());
    }
}
