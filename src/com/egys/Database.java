package com.egys;

import com.sun.net.httpserver.HttpExchange;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.math.BigDecimal;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Properties;

/**
 * PostgreSQL JDBC baglantisi, JSON donusumleri ve ortak HTTP yanit yardimcilari.
 */
public final class Database {
    private static String dbUrl;
    private static String dbUser;
    private static String dbPassword;
    private static int serverPort = 8080;

    static {
        loadConfig();
    }

    private Database() {}

    public static void loadConfig() {
        Properties props = new Properties();
        try (InputStream in = new FileInputStream("config/db.properties")) {
            props.load(in);
        } catch (IOException ignored) {
        }
        dbUrl = envOrProp("EGYS_DB_URL", props, "db.url", "jdbc:postgresql://localhost:5432/egys");
        dbUser = envOrProp("EGYS_DB_USER", props, "db.user", "postgres");
        dbPassword = envOrProp("EGYS_DB_PASSWORD", props, "db.password", "postgres");
        String portStr = envOrProp("EGYS_PORT", props, "server.port", "8080");
        try {
            serverPort = Integer.parseInt(portStr.trim());
        } catch (NumberFormatException ignored) {
            serverPort = 8080;
        }
    }

    private static String envOrProp(String envKey, Properties props, String propKey, String def) {
        String env = System.getenv(envKey);
        if (env != null && !env.isBlank()) return env;
        String val = props.getProperty(propKey);
        return (val != null && !val.isBlank()) ? val.trim() : def;
    }

    public static int getServerPort() {
        return serverPort;
    }

    public static Connection getConnection() throws SQLException {
        return DriverManager.getConnection(dbUrl, dbUser, dbPassword);
    }

    public static String sha256(String input) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] hash = md.digest(input.getBytes(StandardCharsets.UTF_8));
            StringBuilder hex = new StringBuilder();
            for (byte b : hash) {
                hex.append(String.format("%02x", b));
            }
            return hex.toString();
        } catch (Exception e) {
            throw new RuntimeException(e);
        }
    }

    public static List<Map<String, Object>> queryList(Connection conn, String sql, Object... params) throws SQLException {
        try (PreparedStatement ps = prepare(conn, sql, params);
             ResultSet rs = ps.executeQuery()) {
            return readResultSet(rs);
        }
    }

    public static Map<String, Object> queryOne(Connection conn, String sql, Object... params) throws SQLException {
        List<Map<String, Object>> rows = queryList(conn, sql, params);
        return rows.isEmpty() ? null : rows.get(0);
    }

    public static int executeUpdate(Connection conn, String sql, Object... params) throws SQLException {
        try (PreparedStatement ps = prepare(conn, sql, params)) {
            return ps.executeUpdate();
        }
    }

    public static void setSessionUserId(Connection conn, Integer userId) throws SQLException {
        String val = (userId == null) ? "" : String.valueOf(userId);
        try (PreparedStatement ps = conn.prepareStatement("SELECT set_config('egys.kullanici_id', ?, FALSE)")) {
            ps.setString(1, val);
            ps.execute();
        }
    }

    private static PreparedStatement prepare(Connection conn, String sql, Object... params) throws SQLException {
        PreparedStatement ps = conn.prepareStatement(sql);
        for (int i = 0; i < params.length; i++) {
            ps.setObject(i + 1, params[i]);
        }
        return ps;
    }

    public static List<Map<String, Object>> readResultSet(ResultSet rs) throws SQLException {
        List<Map<String, Object>> list = new ArrayList<>();
        ResultSetMetaData meta = rs.getMetaData();
        int cols = meta.getColumnCount();
        while (rs.next()) {
            Map<String, Object> row = new LinkedHashMap<>();
            for (int i = 1; i <= cols; i++) {
                row.put(meta.getColumnLabel(i), rs.getObject(i));
            }
            list.add(row);
        }
        return list;
    }

    public static String readBody(HttpExchange ex) throws IOException {
        try (InputStream is = ex.getRequestBody()) {
            return new String(is.readAllBytes(), StandardCharsets.UTF_8);
        }
    }

    public static Map<String, String> parseQuery(String rawQuery) {
        Map<String, String> map = new LinkedHashMap<>();
        if (rawQuery == null || rawQuery.isBlank()) return map;
        for (String pair : rawQuery.split("&")) {
            int idx = pair.indexOf('=');
            if (idx > 0) {
                String k = URLDecoder.decode(pair.substring(0, idx), StandardCharsets.UTF_8);
                String v = URLDecoder.decode(pair.substring(idx + 1), StandardCharsets.UTF_8);
                map.put(k, v);
            }
        }
        return map;
    }

    public static void sendJson(HttpExchange ex, int status, Object data) throws IOException {
        byte[] bytes = toJson(data).getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().set("Content-Type", "application/json; charset=UTF-8");
        ex.getResponseHeaders().set("Cache-Control", "no-store");
        ex.sendResponseHeaders(status, bytes.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(bytes);
        }
    }

    public static void sendError(HttpExchange ex, int status, String message) throws IOException {
        Map<String, Object> err = new LinkedHashMap<>();
        err.put("error", cleanPgError(message));
        sendJson(ex, status, err);
    }

    public static String cleanPgError(String msg) {
        if (msg == null) return "Bilinmeyen veritabanı hatası.";
        int whereIdx = msg.indexOf("\n  Where:");
        if (whereIdx > 0) msg = msg.substring(0, whereIdx);
        msg = msg.replace("ERROR: ", "").trim();
        return msg;
    }

    @SuppressWarnings("unchecked")
    public static String toJson(Object val) {
        if (val == null) return "null";
        if (val instanceof Boolean || val instanceof Number) return val.toString();
        if (val instanceof Map<?, ?> map) {
            StringBuilder sb = new StringBuilder("{");
            boolean first = true;
            for (Map.Entry<?, ?> e : map.entrySet()) {
                if (!first) sb.append(',');
                first = false;
                sb.append(jsonString(String.valueOf(e.getKey()))).append(':').append(toJson(e.getValue()));
            }
            return sb.append('}').toString();
        }
        if (val instanceof Iterable<?> list) {
            StringBuilder sb = new StringBuilder("[");
            boolean first = true;
            for (Object item : list) {
                if (!first) sb.append(',');
                first = false;
                sb.append(toJson(item));
            }
            return sb.append(']').toString();
        }
        return jsonString(val.toString());
    }

    private static String jsonString(String s) {
        StringBuilder sb = new StringBuilder("\"");
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '"' -> sb.append("\\\"");
                case '\\' -> sb.append("\\\\");
                case '\b' -> sb.append("\\b");
                case '\f' -> sb.append("\\f");
                case '\n' -> sb.append("\\n");
                case '\r' -> sb.append("\\r");
                case '\t' -> sb.append("\\t");
                default -> {
                    if (c < 0x20) sb.append(String.format("\\u%04x", (int) c));
                    else sb.append(c);
                }
            }
        }
        return sb.append('"').toString();
    }

    /**
     * Duz JSON nesnelerini (String, Sayi, Boolean, null) guvenli bicimde cozumler.
     */
    public static Map<String, Object> parseJsonObject(String json) {
        Map<String, Object> out = new LinkedHashMap<>();
        if (json == null) return out;
        String s = json.trim();
        if (s.isEmpty() || s.equals("{}")) return out;
        if (!s.startsWith("{") || !s.endsWith("}")) {
            throw new IllegalArgumentException("Geçersiz JSON gövdesi.");
        }
        int i = 1;
        int n = s.length() - 1;
        while (i < n) {
            while (i < n && (Character.isWhitespace(s.charAt(i)) || s.charAt(i) == ',')) i++;
            if (i >= n) break;
            if (s.charAt(i) != '"') throw new IllegalArgumentException("JSON anahtarı bekleniyor.");
            int[] keyEnd = new int[1];
            String key = readJsonString(s, i, keyEnd);
            i = keyEnd[0];
            while (i < n && Character.isWhitespace(s.charAt(i))) i++;
            if (i >= n || s.charAt(i) != ':') throw new IllegalArgumentException("':' bekleniyor.");
            i++;
            while (i < n && Character.isWhitespace(s.charAt(i))) i++;
            Object val;
            if (i < n && s.charAt(i) == '"') {
                int[] valEnd = new int[1];
                val = readJsonString(s, i, valEnd);
                i = valEnd[0];
            } else {
                int start = i;
                while (i < n && s.charAt(i) != ',') i++;
                String tok = s.substring(start, i).trim();
                if (tok.equals("null")) val = null;
                else if (tok.equals("true")) val = Boolean.TRUE;
                else if (tok.equals("false")) val = Boolean.FALSE;
                else if (tok.contains(".")) val = new BigDecimal(tok);
                else val = Long.parseLong(tok);
            }
            out.put(key, val);
        }
        return out;
    }

    private static String readJsonString(String s, int start, int[] nextIdx) {
        StringBuilder sb = new StringBuilder();
        int i = start + 1;
        while (i < s.length()) {
            char c = s.charAt(i++);
            if (c == '"') {
                nextIdx[0] = i;
                return sb.toString();
            }
            if (c == '\\' && i < s.length()) {
                char esc = s.charAt(i++);
                switch (esc) {
                    case '"' -> sb.append('"');
                    case '\\' -> sb.append('\\');
                    case '/' -> sb.append('/');
                    case 'b' -> sb.append('\b');
                    case 'f' -> sb.append('\f');
                    case 'n' -> sb.append('\n');
                    case 'r' -> sb.append('\r');
                    case 't' -> sb.append('\t');
                    case 'u' -> {
                        if (i + 4 <= s.length()) {
                            sb.append((char) Integer.parseInt(s.substring(i, i + 4), 16));
                            i += 4;
                        }
                    }
                    default -> sb.append(esc);
                }
            } else {
                sb.append(c);
            }
        }
        throw new IllegalArgumentException("Kapanmamış JSON metni.");
    }

    public static String str(Map<String, Object> m, String k) {
        Object v = m.get(k);
        if (v == null) return null;
        String s = v.toString().trim();
        return s.isEmpty() ? null : s;
    }

    public static Integer intVal(Map<String, Object> m, String k) {
        Object v = m.get(k);
        if (v == null) return null;
        String s = v.toString().trim();
        return s.isEmpty() ? null : Integer.valueOf(s.split("\\.")[0]);
    }

    public static BigDecimal decVal(Map<String, Object> m, String k) {
        Object v = m.get(k);
        if (v == null) return null;
        String s = v.toString().trim();
        return s.isEmpty() ? null : new BigDecimal(s);
    }

    public static Boolean boolVal(Map<String, Object> m, String k, boolean def) {
        Object v = m.get(k);
        if (v == null) return def;
        if (v instanceof Boolean b) return b;
        return Boolean.parseBoolean(v.toString());
    }

    public static java.sql.Date dateVal(Map<String, Object> m, String k) {
        String s = str(m, k);
        return s == null ? null : java.sql.Date.valueOf(s);
    }

    public static java.sql.Timestamp tsVal(Map<String, Object> m, String k) {
        String s = str(m, k);
        if (s == null) return null;
        String norm = s.replace('T', ' ');
        if (norm.length() == 16) norm += ":00";
        return java.sql.Timestamp.valueOf(norm);
    }
}
