package com.egys;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.io.OutputStream;
import java.net.InetSocketAddress;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.concurrent.Executors;

/**
 * EGYS Java Web Uygulamasi giris noktasi (JDK 17 HttpServer + PostgreSQL JDBC).
 */
public final class Main {
    private static final Path WEB_ROOT = Path.of("web").toAbsolutePath().normalize();

    public static void main(String[] args) throws IOException {
        int port = Database.getServerPort();
        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", port), 0);
        server.setExecutor(Executors.newFixedThreadPool(8));

        server.createContext("/api/login", AuthHandler::handleLogin);
        server.createContext("/api/logout", AuthHandler::handleLogout);
        server.createContext("/api/me", AuthHandler::handleMe);

        server.createContext("/api/", ex -> {
            AuthHandler.SessionUser user = AuthHandler.getSessionUser(ex);
            if (user == null) {
                Database.sendError(ex, 401, "Devam etmek için giriş yapmalısınız.");
                return;
            }
            ApiHandler.handle(ex, user);
        });

        server.createContext("/", Main::serveStatic);
        server.start();
        System.out.println("EGYS Web Uygulaması çalışıyor: http://localhost:" + port);
    }

    private static void serveStatic(HttpExchange ex) throws IOException {
        String reqPath = ex.getRequestURI().getPath();
        if (reqPath.equals("/")) reqPath = "/index.html";
        Path target = WEB_ROOT.resolve(reqPath.substring(1)).normalize();
        if (!target.startsWith(WEB_ROOT) || !Files.exists(target) || Files.isDirectory(target)) {
            target = WEB_ROOT.resolve("index.html");
        }
        byte[] bytes = Files.readAllBytes(target);
        ex.getResponseHeaders().set("Content-Type", contentType(target.toString()));
        ex.sendResponseHeaders(200, bytes.length);
        try (OutputStream os = ex.getResponseBody()) {
            os.write(bytes);
        }
    }

    private static String contentType(String name) {
        if (name.endsWith(".html")) return "text/html; charset=UTF-8";
        if (name.endsWith(".css")) return "text/css; charset=UTF-8";
        if (name.endsWith(".js")) return "application/javascript; charset=UTF-8";
        if (name.endsWith(".svg")) return "image/svg+xml";
        if (name.endsWith(".png")) return "image/png";
        return "application/octet-stream";
    }
}
