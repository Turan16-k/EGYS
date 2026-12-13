#!/usr/bin/env python3
"""
EGYS kavramsal Varlık-Bağıntı (VB) diyagramı üreticisi  ->  report/er_diyagram.png

Kavramsal modelde yabancı anahtar sütunları ve ara (bağlantı) tabloları YOKTUR:
  * İlişkilerin adı vardır ve ilişki eşkenar dörtgeni ile gösterilir.
  * Çoka-çok ilişkiler doğrudan gösterilir (gayrimenkul-mülk sahibi: "hissedar", gayrimenkul-özellik: "sahiptir");
    ilişkinin kendi niteliği (hisse_orani) eşkenar dörtgene bağlı not kutusunda yer alır.
  * Kalıtım: ayrık (d) ve zorunlu (çift çizgi) genelleme.
  * Çift çizgi = zorunlu (toplam) katılım, tek çizgi = isteğe bağlı katılım. Çokluk: 1, N.
Gereksinim: graphviz (dot).   Kullanım: python3 build_er.py
"""
import subprocess
from pathlib import Path

OUT = Path(__file__).resolve().parent / "er_diyagram.png"
FONT = "DejaVu Sans"

# varlık: (başlık, [nitelikler]);  nitelik başında '*' = birincil anahtar (altı çizili)
E = {
    "sehir":        ("ŞEHİR", ["*sehir_adi"]),
    "ilce":         ("İLÇE", ["*ilce_adi"]),
    "mulk_sahibi":  ("MÜLK SAHİBİ", ["*tc_no", "ad", "soyad", "telefon", "email"]),
    "gayrimenkul":  ("GAYRİMENKUL", ["*gayrimenkul_no", "adres", "mahalle", "metrekare", "bina_yasi", "tur", "kayit_tarihi"]),
    "daire":        ("DAİRE", ["kat_no", "oda_sayisi", "asansor_var_mi", "esyali_mi"]),
    "villa":        ("VİLLA", ["bahce_m2", "havuz_var_mi", "kat_sayisi", "oda_sayisi"]),
    "arsa":         ("ARSA", ["imar_durumu", "ada_no", "parsel_no"]),
    "isyeri":       ("İŞ YERİ", ["isyeri_tipi", "vitrin_var_mi", "depo_var_mi"]),
    "ozellik":      ("ÖZELLİK", ["*ozellik_adi"]),
    "fotograf":     ("FOTOĞRAF", ["*foto_no", "dosya_yolu", "yuklenme_tarihi"]),
    "yetki":        ("YETKİ SÖZLEŞMESİ", ["*yetki_no", "baslangic_tarihi", "bitis_tarihi", "komisyon_orani", "munhasir_mi", "durum"]),
    "danisman":     ("DANIŞMAN", ["*danisman_no", "ad", "soyad", "telefon", "email", "prim_orani", "ise_giris_tarihi"]),
    "kullanici":    ("KULLANICI", ["*kullanici_adi", "sifre_hash", "rol", "aktif_mi", "son_giris"]),
    "musteri":      ("MÜŞTERİ", ["*musteri_no", "ad", "soyad", "telefon", "email", "musteri_tipi"]),
    "ilan":         ("İLAN", ["*ilan_no", "ilan_tipi", "fiyat", "durum", "ilan_tarihi"]),
    "fiyat_gecmisi":("İLAN FİYAT GEÇMİŞİ", ["*gecmis_no", "eski_fiyat", "yeni_fiyat", "degisim_tarihi"]),
    "randevu":      ("RANDEVU", ["*randevu_no", "randevu_zamani", "durum"]),
    "sozlesme":     ("SÖZLEŞME", ["*sozlesme_no", "sozlesme_tipi", "tutar", "depozito", "imza_tarihi", "bitis_tarihi", "durum"]),
    "odeme":        ("ÖDEME", ["*odeme_no", "vade_tarihi", "tutar", "odendi_mi", "odeme_tarihi", "odeme_yontemi", "gecikme_tutari"]),
    "komisyon":     ("KOMİSYON", ["*komisyon_no", "taraf", "tutar", "danisman_payi", "hesap_tarihi"]),
}

# ilişki: (kimlik, ad, varlık1, çokluk1, zorunlu1, varlık2, çokluk2, zorunlu2, [ilişki nitelikleri])
# zorunluk: True = o varlığın TÜM örnekleri ilişkiye katılır (çift çizgi)
R = [
    ("r_sehir_ilce",   "içerir",        "sehir", "1", False, "ilce", "N", True, []),
    ("r_ilce_gm",      "bulunur",       "ilce", "1", False, "gayrimenkul", "N", True, []),
    ("r_gm_sahip",     "hissedardır",   "gayrimenkul", "N", True, "mulk_sahibi", "M", False, ["hisse_orani (toplam = %100)"]),
    ("r_gm_ozellik",   "sahiptir",      "gayrimenkul", "N", False, "ozellik", "M", False, []),
    ("r_gm_foto",      "görselleri",    "gayrimenkul", "1", False, "fotograf", "N", True, []),
    ("r_gm_yetki",     "konusudur",     "gayrimenkul", "1", False, "yetki", "N", True, []),
    ("r_sahip_yetki",  "imzalar",       "mulk_sahibi", "1", False, "yetki", "N", True, []),
    ("r_yetki_ilan",   "dayanak olur",  "yetki", "1", False, "ilan", "N", True, []),
    ("r_dan_ilan",     "yayınlar",      "danisman", "1", False, "ilan", "N", True, []),
    ("r_ilan_fiyat",   "fiyatı değişir", "ilan", "1", False, "fiyat_gecmisi", "N", True, []),
    ("r_kul_fiyat",    "değiştirir",    "kullanici", "1", False, "fiyat_gecmisi", "N", False, []),
    ("r_dan_kul",      "hesabı vardır", "danisman", "1", False, "kullanici", "1", False, []),
    ("r_ilan_rand",    "gösterilir",    "ilan", "1", False, "randevu", "N", True, []),
    ("r_must_rand",    "talep eder",    "musteri", "1", False, "randevu", "N", True, []),
    ("r_dan_rand",     "yürütür",       "danisman", "1", False, "randevu", "N", True, []),
    ("r_ilan_soz",     "sonuçlanır",    "ilan", "1", False, "sozlesme", "N", True, []),
    ("r_must_soz",     "imzalar ",      "musteri", "1", False, "sozlesme", "N", True, []),
    ("r_dan_soz",      "düzenler",      "danisman", "1", False, "sozlesme", "N", True, []),
    ("r_soz_odeme",    "ödeme planı",   "sozlesme", "1", False, "odeme", "N", True, []),
    ("r_soz_kom",      "komisyon doğurur", "sozlesme", "1", False, "komisyon", "N", True, []),
    ("r_dan_kom",      "kazanır",       "danisman", "1", False, "komisyon", "N", True, []),
]

def ent_label(key):
    title, attrs = E[key]
    rows = [f'<TR><TD BGCOLOR="#dfe6ee"><B>{title}</B></TD></TR>']
    for a in attrs:
        if a.startswith("*"):
            rows.append(f'<TR><TD ALIGN="LEFT"><U><B>{a[1:]}</B></U></TD></TR>')
        else:
            rows.append(f'<TR><TD ALIGN="LEFT">{a}</TD></TR>')
    return '<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="3">' + "".join(rows) + '</TABLE>>'

def build_dot():
    L = []
    L.append('graph ER {')
    L.append(f'  graph [layout=dot, rankdir=LR, splines=spline, nodesep=0.18, ranksep=0.35, newrank=true, pad=0.4, '
             f'fontname="{FONT}", labelloc=t, fontsize=30, bgcolor=white, dpi=170, '
             f'label="Şekil 1 – EGYS Kavramsal Varlık-Bağıntı (VB) Diyagramı\\n"];')
    L.append(f'  node [fontname="{FONT}", fontsize=15];')
    L.append(f'  edge [fontname="{FONT}", fontsize=17, fontcolor="#7a1f1f", labeldistance=1.5, labelangle=0, penwidth=1.1];')
    for k in E:
        L.append(f'  {k} [shape=plain, label={ent_label(k)}];')
    for rid, name, e1, c1, t1, e2, c2, t2, attrs in R:
        L.append(f'  {rid} [shape=diamond, style=filled, fillcolor="#fff4d6", label="{name.strip()}", '
                 f'fontsize=13, width=1.2, height=0.55, margin="0.02,0.01"];')
        col1 = '"black:black"' if t1 else 'black'
        col2 = '"black:black"' if t2 else 'black'
        L.append(f'  {e1} -- {rid} [taillabel="{c1}", color={col1}];')
        L.append(f'  {rid} -- {e2} [headlabel="{c2}", color={col2}];')
        for i, a in enumerate(attrs):
            an = f'{rid}_a{i}'
            L.append(f'  {an} [shape=note, style=filled, fillcolor="#eef7ee", fontsize=13, label="{a}"];')
            L.append(f'  {rid} -- {an} [style=dashed, color="#557755"];')
    # Kalıtım: gayrimenkul -> (d) -> alt türler
    L.append('  isa [shape=circle, style=filled, fillcolor=white, label="d", fontsize=17, width=0.45, fixedsize=true];')
    L.append('  gayrimenkul -- isa [color="black:black"];')
    for sub in ("daire", "villa", "arsa", "isyeri"):
        L.append(f'  isa -- {sub};')
    L.append('}')
    return "\n".join(L)

def main():
    dot = build_dot()
    (OUT.parent / "er_diyagram.dot").write_text(dot, encoding="utf-8")
    subprocess.run(["dot", "-Tpng", "-o", str(OUT)], input=dot.encode("utf-8"), check=True)
    subprocess.run(["dot", "-Tsvg", "-o", str(OUT.with_suffix(".svg"))], input=dot.encode("utf-8"), check=True)
    print("Üretildi:", OUT, "ve", OUT.with_suffix(".svg"))

if __name__ == "__main__":
    main()
