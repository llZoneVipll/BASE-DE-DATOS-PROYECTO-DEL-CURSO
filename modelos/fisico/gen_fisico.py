# -*- coding: utf-8 -*-
"""Genera el Modelo de Datos Fisico a partir del esquema real en MySQL.
Produce .dot (fuente), .svg, .png por area y un PDF con el diccionario fisico."""
import subprocess, html, os, sys

SOCK = "/tmp/mysqltest/run/m.sock"
DB = "agro_trazabilidad"
OUT = os.path.dirname(os.path.abspath(__file__))

AREAS = [
 ("area1", "Área 1: Productores, parcelas, lotes y certificaciones",
  ["productor","parcela","lote_agricola","certificacion","ubigeo","tipo_asociacion","entidad_financiera"]),
 ("area2", "Área 2: Control fitosanitario e inspección pre-cosecha",
  ["lote_agricola","parcela","inspector","inspeccion_pre_cosecha","producto_fitosanitario","tratamiento_fitosanitario"]),
 ("area3", "Área 3: Acopio, control de calidad y liquidación",
  ["lote_agricola","parcela","ticket_acopio","control_calidad","liquidacion","tarifa","calibre","destino_comercial"]),
 ("area4", "Área 4: Empaque, consolidación y embarque",
  ["ticket_acopio","lote_agricola","pallet","ticket_pallet","consolidacion","contenedor_maritimo",
   "embarque_maritimo","naviera","puerto"]),
]

VERDE, VERDE2, CLARO, GRIS = "#1F3B2C", "#2E5339", "#EEF3EE", "#555555"


def q(sql):
    r = subprocess.run(["mysql", "--socket=" + SOCK, "-uroot", "-N", "-B",
                        "--default-character-set=utf8mb4", "-e", sql],
                       capture_output=True, text=True)
    if r.returncode:
        sys.exit("ERROR MySQL: " + r.stderr[:400])
    return [l.split("\t") for l in r.stdout.rstrip("\n").split("\n") if l]


# --- metadatos fisicos ---
cols = {}
for t, c, dt, nul, key, extra, cm in q(f"""
 SELECT table_name, column_name, column_type, is_nullable, column_key, extra,
        IFNULL(column_comment,'')
 FROM information_schema.columns WHERE table_schema='{DB}' ORDER BY table_name, ordinal_position"""):
    cols.setdefault(t, []).append((c, dt, nul, key, extra))

fks, fkcols = [], {}
for t, col, rt, rc, cn in q(f"""
 SELECT table_name, column_name, referenced_table_name, referenced_column_name, constraint_name
 FROM information_schema.key_column_usage
 WHERE table_schema='{DB}' AND referenced_table_name IS NOT NULL ORDER BY table_name"""):
    fks.append((t, rt, cn))
    fkcols.setdefault((t, col), cn)

uq = set()
for t, c in q(f"""SELECT table_name, column_name FROM information_schema.statistics
 WHERE table_schema='{DB}' AND non_unique=0 AND index_name<>'PRIMARY'"""):
    uq.add((t, c))

idxs = {}
for t, i, nu, c in q(f"""SELECT table_name, index_name, non_unique, GROUP_CONCAT(column_name ORDER BY seq_in_index)
 FROM information_schema.statistics WHERE table_schema='{DB}'
 GROUP BY table_name, index_name, non_unique ORDER BY table_name, index_name"""):
    idxs.setdefault(t, []).append((i, "UNIQUE" if nu == "0" else "INDEX", c))

engine = {t: (e, cs) for t, e, cs in
          q(f"SELECT table_name, engine, table_collation FROM information_schema.tables "
            f"WHERE table_schema='{DB}' AND table_type='BASE TABLE'")}

trg = {}
for t, n, tm, ev in q(f"""SELECT event_object_table, trigger_name, action_timing, event_manipulation
 FROM information_schema.triggers WHERE trigger_schema='{DB}' ORDER BY event_object_table, trigger_name"""):
    trg.setdefault(t, []).append(f"{n} ({tm} {ev})")


def e(s):
    return html.escape(str(s), quote=True)


def nodo(t):
    """Tabla con detalle fisico: tipo exacto, nulabilidad, clave y extra."""
    f = [f'<TABLE BORDER="1" CELLBORDER="0" CELLSPACING="0" CELLPADDING="3" COLOR="{VERDE}">',
         f'<TR><TD BGCOLOR="{VERDE}" COLSPAN="4" ALIGN="LEFT">'
         f'<FONT COLOR="white" POINT-SIZE="12"><B> {e(t)} </B></FONT>'
         f'<FONT COLOR="#BBCFC0" POINT-SIZE="8"> {e(engine.get(t,("",""))[0])} </FONT></TD></TR>']
    for c, dt, nul, key, extra in cols.get(t, []):
        marcas = []
        if key == "PRI":
            marcas.append("PK")
        if (t, c) in fkcols:
            marcas.append("FK")
        if (t, c) in uq and key != "PRI":
            marcas.append("UQ")
        if "auto_increment" in extra:
            marcas.append("AI")
        if "GENERATED" in extra.upper():
            marcas.append("GEN")
        nn = "NOT NULL" if nul == "NO" else "NULL"
        nom = f"<B>{e(c)}</B>" if key == "PRI" else e(c)
        f.append(f'<TR><TD ALIGN="LEFT" BGCOLOR="{CLARO}"> {nom} </TD>'
                 f'<TD ALIGN="LEFT" BGCOLOR="{CLARO}"><FONT POINT-SIZE="9" COLOR="{GRIS}"> {e(dt)} </FONT></TD>'
                 f'<TD ALIGN="LEFT" BGCOLOR="{CLARO}"><FONT POINT-SIZE="8" COLOR="{GRIS}"> {nn} </FONT></TD>'
                 f'<TD ALIGN="LEFT" BGCOLOR="{CLARO}"><FONT POINT-SIZE="9" COLOR="{VERDE2}">'
                 f'<B> {" ".join(marcas)} </B></FONT></TD></TR>')
    ix = idxs.get(t, [])
    if ix:
        f.append(f'<TR><TD BGCOLOR="#DCE6DC" COLSPAN="4" ALIGN="LEFT">'
                 f'<FONT POINT-SIZE="8" COLOR="{VERDE}"><B> ÍNDICES </B></FONT></TD></TR>')
        for n, tipo, c in ix:
            f.append(f'<TR><TD BGCOLOR="#F7FAF7" COLSPAN="4" ALIGN="LEFT">'
                     f'<FONT POINT-SIZE="8" COLOR="{GRIS}"> {e(n)} · {tipo} ({e(c)}) </FONT></TD></TR>')
    if trg.get(t):
        f.append(f'<TR><TD BGCOLOR="#DCE6DC" COLSPAN="4" ALIGN="LEFT">'
                 f'<FONT POINT-SIZE="8" COLOR="{VERDE}"><B> TRIGGERS </B></FONT></TD></TR>')
        for d in trg[t]:
            f.append(f'<TR><TD BGCOLOR="#F7FAF7" COLSPAN="4" ALIGN="LEFT">'
                     f'<FONT POINT-SIZE="8" COLOR="{GRIS}"> {e(d)} </FONT></TD></TR>')
    f.append("</TABLE>")
    return f'"{t}" [shape=plain, label=<{"".join(f)}>];'


for nom, titulo, tablas in AREAS:
    L = ["digraph G {",
         'graph [rankdir=TB, bgcolor="white", nodesep=0.4, ranksep=0.8, fontname="DejaVu Sans",'
         ' labelloc=t, fontsize=18, pad=0.3];',
         'node [fontname="DejaVu Sans", fontsize=10];'
         f' edge [color="{VERDE2}", fontname="DejaVu Sans", fontsize=8];',
         f'label=<<B>Modelo de Datos Físico — {e(titulo)}</B><BR/>'
         f'<FONT POINT-SIZE="11">MySQL 8 · InnoDB · utf8mb4</FONT>>;']
    for t in sorted(set(tablas)):
        if t in cols:
            L.append(nodo(t))
    vistos = set()
    for t, rt, cn in fks:
        if t in tablas and rt in tablas and cn not in vistos:
            vistos.add(cn)
            L.append(f'"{t}" -> "{rt}" [dir=both, arrowtail=crowtee, arrowhead=teetee, tooltip="{e(cn)}"];')
    L.append("}")
    p = os.path.join(OUT, nom + ".dot")
    open(p, "w", encoding="utf-8").write("\n".join(L))
    for fmt in ("svg", "png"):
        subprocess.run(["dot", "-T" + fmt, p, "-o", os.path.join(OUT, f"{nom}.{fmt}")], check=True)
    print("OK", nom)
