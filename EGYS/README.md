# Emlak ve Gayrimenkul Yönetim Sistemi (EGYS)

**BSM 211 Veritabanı Yönetim Sistemleri — Proje Çalışması**

Database-First yaklaşımıyla **PostgreSQL 18** üzerinde geliştirilmiş ve **OpenJDK 17 + JDBC** tabanlı web arayüzü ile entegre edilmiş emlak yönetim uygulamasıdır.

## Proje Yapısı
- `sql/01_schema.sql` — 22 tablo, kalıtım (disjoint + total), kısmi benzersiz indeksler ve kısıtlar
- `sql/02_functions.sql` — Uygulama tarafından kullanılan 5 işlev (`fn_gayrimenkul_ekle`, `fn_ilan_yayinla`, `fn_sozlesme_imzala`, `fn_gayrimenkul_ara`, `fn_odeme_tahsil_et`)
- `sql/03_triggers.sql` — İş kurallarını ve kalıtım tutarlılığını denetleyen tetikleyiciler
- `sql/04_seed_data.sql` — Tüm 22 tabloyu kapsayan örnek başlangıç verileri
- `sql/egys_full.sql` — Tek seferde çalıştırılabilir birleşik SQL betiği
- `src/com/egys/` — Java 17 HttpServer + JDBC uygulama kaynak kodları
- `web/` — HTML/CSS/JS kullanıcı arayüzü
- `config/db.properties` — PostgreSQL bağlantı ayarları
- `report/` — Rapor (`Rapor.pdf`) ve ekran görüntüleri

## Kurulum ve Çalıştırma

1. PostgreSQL üzerinde `egys` veritabanını oluşturup SQL betiğini çalıştırın:
```bash
createdb -U postgres egys
psql -U postgres -d egys -f sql/egys_full.sql
```
2. `config/db.properties` dosyasındaki `db.password` değerini kendi PostgreSQL `postgres` şifrenizle güncelleyin (veya `EGYS_DB_PASSWORD` ortam değişkenini ayarlayın).
3. Uygulamayı başlatın:
```bash
./run.sh
```
4. Tarayıcıdan `http://localhost:8080` adresini açın.
   - **Yönetici Demo:** `admin` / `123456`
   - **Danışman Demo:** `elif` / `123456`
