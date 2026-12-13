#!/usr/bin/env python3
"""
EGYS ilişkisel şema (tablo görünümü) diyagramı  ->  report/iliskisel_sema.png / .svg
Şema doğrudan PostgreSQL katalogundan okunur; böylece SQL değiştiğinde diyagram da güncel kalır.

Kullanım:  PGDATABASE=egys python3 build_schema_diagram.py     (psql erişimi gerekir)
Gösterim: Crow's foot. PK birincil anahtar, FK yabancı anahtar, UQ benzersiz (kısmi indeksler * ile).
"""
import os, subprocess
from collections import OrderedDict, defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
FONT = "DejaVu Sans"

def q(sql):
    env = dict(os.environ)
    out = subprocess.run(["psql", "-At", "-F", "|", "-c", sql], capture_output=True, text=True, env=env, check=True).stdout
    return [r.split("|") for r in out.strip().splitlines() if r]

def main():
    cols = q("""SELECT c.relname, a.attname, format_type(a.atttypid,a.atttypmod), a.attnotnull
                FROM pg_attribute a JOIN pg_class c ON c.oid=a.attrelid
                JOIN pg_namespace n ON n.oid=c.relnamespace
                WHERE n.nspname='public' AND c.relkind='r' AND a.attnum>0 AND NOT a.attisdropped
                ORDER BY c.relname, a.attnum""")
    cons = q("""SELECT c.conrelid::regclass, c.contype, c.conname,
                       (SELECT string_agg(a.attname, ',' ORDER BY k.ord) FROM unnest(c.conkey) WITH ORDINALITY k(attnum,ord)
                          JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=k.attnum),
                       COALESCE(c.confrelid::regclass::text,'')
                FROM pg_constraint c JOIN pg_namespace n ON n.oid=c.connamespace
                WHERE n.nspname='public' AND c.contype IN ('p','f','u')""")
    pidx = q("""SELECT tablename, indexname, indexdef FROM pg_indexes WHERE schemaname='public'
                AND indexdef LIKE 'CREATE UNIQUE%' AND indexdef LIKE '%WHERE%'""")

    tables = OrderedDict()
    for t, a, ty, nn in cols:
        ty = (ty.replace("character varying", "VARCHAR").replace("character", "CHAR").replace("integer", "INT")
                .replace("timestamp without time zone", "TIMESTAMP").replace("numeric", "NUMERIC")
                .replace("boolean", "BOOLEAN").replace("date", "DATE"))
        tables.setdefault(t, OrderedDict())[a] = {"type": ty, "nn": nn == "t", "pk": False, "fk": False, "uq": False, "pq": False}
    fks = []
    for t, ctype, name, cs, ref in cons:
        cs = cs.split(",")
        if ctype == "p":
            for c in cs: tables[t][c]["pk"] = True
        elif ctype == "u" and len(cs) == 1:
            tables[t][cs[0]]["uq"] = True
        elif ctype == "f":
            for c in cs: tables[t][c]["fk"] = True
            fks.append((t, cs, ref, name))
    for t, name, d in pidx:               # kısmi benzersiz indeksler (tek sütunlu / ilk sütun)
        inner = d.split("(", 1)[1].split(")", 1)[0].split(",")
        for c in [x.strip() for x in inner][:1]:
            if c in tables[t]: tables[t][c]["pq"] = True

    L = ['digraph S {',
         f'  graph [rankdir=LR, splines=spline, nodesep=0.25, ranksep=0.9, pad=0.3, fontname="{FONT}", bgcolor=white, dpi=170];',
         f'  node [shape=plain, fontname="{FONT}", fontsize=13];',
         f'  edge [dir=both, arrowsize=1.1, penwidth=1.1];']
    for t, cs in tables.items():
        rows = [f'<TR><TD COLSPAN="3" BGCOLOR="#dfe6ee"><B>{t}</B></TD></TR>']
        for c, m in cs.items():
            tag = ",".join(x for x, f in (("PK", m["pk"]), ("FK", m["fk"]), ("UQ", m["uq"]), ("UQ*", m["pq"] and not m["uq"])) if f)
            nm = f"<B>{c}</B>" if m["pk"] else c
            tagcell = f'<FONT POINT-SIZE="9" COLOR="#666666">{tag}</FONT>' if tag else ' '
            rows.append(f'<TR><TD ALIGN="LEFT">{tagcell}</TD>'
                        f'<TD ALIGN="LEFT">{nm}</TD><TD ALIGN="RIGHT"><FONT POINT-SIZE="9" COLOR="#666666">{m["type"].upper()}</FONT></TD></TR>')
        L.append(f'  {t} [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="2">{"".join(rows)}</TABLE>>];')
    for t, cs, ref, name in fks:
        child_null = not all(tables[t][c]["nn"] for c in cs)
        one_to_one = all(tables[t][c]["pk"] for c in cs) and len(cs) == len([c for c in tables[t] if tables[t][c]["pk"]])
        parent = "teeodot" if child_null else "teetee"
        child = "teeodot" if one_to_one else "crowodot"
        L.append(f'  {t} -> {ref} [arrowtail={child}, arrowhead={parent}, tooltip="{name}"];')
    L.append('}')
    dot = "\n".join(L)
    (HERE / "iliskisel_sema.dot").write_text(dot, encoding="utf-8")
    for fmt in ("png", "svg"):
        subprocess.run(["dot", f"-T{fmt}", "-o", str(HERE / f"iliskisel_sema.{fmt}")], input=dot.encode(), check=True)
    print("Üretildi:", HERE / "iliskisel_sema.png")

if __name__ == "__main__":
    main()
