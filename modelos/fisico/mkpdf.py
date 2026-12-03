from reportlab.lib.pagesizes import A3, landscape
from reportlab.pdfgen import canvas
from reportlab.lib.utils import ImageReader
from reportlab.lib.units import cm
W,H = landscape(A3)
c = canvas.Canvas("Modelo_Fisico_Entrega_Final.pdf", pagesize=landscape(A3))
# portada
c.setFillColorRGB(0.12,0.23,0.17); c.rect(0,H-5*cm,W,5*cm,fill=1,stroke=0)
c.setFillColorRGB(1,1,1); c.setFont("Helvetica-Bold",30)
c.drawString(2*cm,H-3.1*cm,"Modelo de Datos Físico")
c.setFont("Helvetica",15); c.drawString(2*cm,H-4.1*cm,"Sistema de Trazabilidad Agroexportadora · Entrega final")
c.setFillColorRGB(0.2,0.2,0.2); c.setFont("Helvetica",12)
y=H-7*cm
for l in ["TrazAndes Consulting S.A.C. · Grupo 07",
          "Curso Base de Datos I · Semestre 2026-2 · Docente: Chávez Soto, Jorge Luis",
          "",
          "Generado directamente desde el esquema implementado en MySQL 8.0.46 (InnoDB, utf8mb4),",
          "rama dev del repositorio del proyecto. Cada tabla muestra el tipo de dato exacto, la",
          "nulabilidad, las claves primarias y foráneas, las columnas con AUTO_INCREMENT (AI) y",
          "generadas (GEN), los índices con su nombre real y los disparadores asociados.",
          "",
          "Convención de marcas:  PK clave primaria · FK clave foránea · UQ restricción única",
          "                       AI auto incremental · GEN columna generada",
          "",
          "Resumen: 24 tablas · 26 llaves foráneas · 67 índices · 12 disparadores",
          "         4 vistas · 3 funciones · 26 procedimientos almacenados"]:
    c.drawString(2*cm,y,l); y-=0.68*cm
c.showPage()
for n,t in [("area1","Área 1: Productores, parcelas, lotes y certificaciones"),
            ("area2","Área 2: Control fitosanitario e inspección pre-cosecha"),
            ("area3","Área 3: Acopio, control de calidad y liquidación"),
            ("area4","Área 4: Empaque, consolidación y embarque")]:
    img=ImageReader(n+".png"); iw,ih=img.getSize()
    m=1.2*cm; aw,ah=W-2*m,H-2*m
    s=min(aw/iw,ah/ih); w,h=iw*s,ih*s
    c.drawImage(img,(W-w)/2,(H-h)/2,w,h,preserveAspectRatio=True,mask='auto')
    c.showPage()
c.save(); print("PDF OK")
