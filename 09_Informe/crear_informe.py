from pathlib import Path
import json, csv, re, math, statistics, hashlib
from datetime import datetime, timezone
from collections import defaultdict, Counter
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.enum.style import WD_STYLE_TYPE
from docx.opc.constants import RELATIONSHIP_TYPE as RT

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'09_Informe/Informe_Series_Temporales_Peru_Angela_Mamani.docx'
E=json.loads((ROOT/'09_Informe/Recursos/evidencia_informe.json').read_text(encoding='utf-8'))
N=json.loads((ROOT/'09_Informe/Recursos/narrativa_figuras.json').read_text(encoding='utf-8'))
C=json.loads((ROOT/'09_Informe/Recursos/capturas.json').read_text(encoding='utf-8'))
PH=json.loads((ROOT/'05_Dashboard/fases.json').read_text(encoding='utf-8'))
D=Document()
sec=D.sections[0]
sec.page_width=Inches(8.5);sec.page_height=Inches(11)
sec.top_margin=sec.bottom_margin=sec.left_margin=sec.right_margin=Inches(1)
sec.header_distance=Inches(.42);sec.footer_distance=Inches(.45)
for nm in ['Normal','Body Text']:
 st=D.styles[nm];st.font.name='Arial';st.font.size=Pt(11);st.font.color.rgb=RGBColor.from_string('20202B')
 st.paragraph_format.line_spacing=2;st.paragraph_format.first_line_indent=Inches(.5)
 st.paragraph_format.space_after=Pt(0);st.paragraph_format.widow_control=True
for nm,sz,color in [('Title',23,'000000'),('Subtitle',13,'60425B'),('Heading 1',15,'8B214E'),('Heading 2',12.5,'34466D'),('Heading 3',11.5,'266D73')]:
 st=D.styles[nm];st.font.name='Cambria';st.font.size=Pt(sz);st.font.color.rgb=RGBColor.from_string(color)
 st.paragraph_format.first_line_indent=Inches(0);st.paragraph_format.space_before=Pt(14);st.paragraph_format.space_after=Pt(7);st.paragraph_format.line_spacing=1.35;st.paragraph_format.keep_with_next=True
D.styles['Heading 1'].paragraph_format.page_break_before=True
for nm in ['Caption','Note','Code','Reference','Figure text','Small text']:
 if nm not in D.styles:D.styles.add_style(nm,WD_STYLE_TYPE.PARAGRAPH)
 st=D.styles[nm];st.font.name='Arial';st.font.size=Pt(10);st.paragraph_format.first_line_indent=Inches(0);st.paragraph_format.space_after=Pt(6);st.paragraph_format.line_spacing=1.15;st.paragraph_format.widow_control=True
D.styles['Caption'].font.size=Pt(11);D.styles['Caption'].paragraph_format.keep_with_next=True
D.styles['Note'].font.size=Pt(9);D.styles['Note'].font.color.rgb=RGBColor.from_string('52525F')
D.styles['Code'].font.name='Consolas';D.styles['Code'].font.size=Pt(8.7);D.styles['Code'].paragraph_format.line_spacing=1.05;D.styles['Code'].paragraph_format.space_before=Pt(5);D.styles['Code'].paragraph_format.space_after=Pt(8)
D.styles['Reference'].font.size=Pt(11);D.styles['Reference'].paragraph_format.line_spacing=2;D.styles['Reference'].paragraph_format.left_indent=Inches(.5);D.styles['Reference'].paragraph_format.first_line_indent=Inches(-.5)
D.styles['Figure text'].font.size=Pt(11);D.styles['Figure text'].paragraph_format.line_spacing=2;D.styles['Figure text'].paragraph_format.first_line_indent=Inches(.5);D.styles['Figure text'].paragraph_format.space_after=Pt(0)
for k in range(1,4):
 nm=r'TOC '+str(k)
 if nm not in D.styles:D.styles.add_style(nm,WD_STYLE_TYPE.PARAGRAPH)
 D.styles[nm].font.name='Arial';D.styles[nm].font.size=Pt(10);D.styles[nm].paragraph_format.line_spacing=1.15;D.styles[nm].paragraph_format.space_after=Pt(4)
settings=D.settings.element
u=OxmlElement('w:updateFields');u.set(qn('w:val'),'true');settings.append(u)
lang=OxmlElement('w:themeFontLang');lang.set(qn('w:val'),'es-BO');settings.append(lang)
D.core_properties.title='Series temporales del clima y la actividad sísmica en Perú'
D.core_properties.subject='Series de tiempo · Minería de Datos DAT253 · UMSA'
D.core_properties.author='Angela Luz Mamani Castro'
D.core_properties.keywords='series de tiempo, Perú, R, ERA5, Niño 1+2, USGS, pronóstico, web scraping'
D.core_properties.comments='Informe académico editable con índices y leyendas actualizables.'
figures=[];tables=[];bookmark_id=0

def field(p,instr,text=''):
 f=OxmlElement('w:fldSimple');f.set(qn('w:instr'),instr)
 r=OxmlElement('w:r');t=OxmlElement('w:t');t.text=str(text);r.append(t);f.append(r);p._p.append(f);return f

def mark(p,name):
 global bookmark_id
 bookmark_id+=1;a=OxmlElement('w:bookmarkStart');a.set(qn('w:id'),str(bookmark_id));a.set(qn('w:name'),name)
 b=OxmlElement('w:bookmarkEnd');b.set(qn('w:id'),str(bookmark_id));p._p.insert(0,a);p._p.append(b)

def p(text='',style=None,boldlead=None):
 q=D.add_paragraph(style=style)
 if boldlead and text.startswith(boldlead):q.add_run(boldlead).bold=True;q.add_run(text[len(boldlead):])
 else:q.add_run(text)
 return q

def h(text,level=1):return D.add_heading(text,level)
def note(text):return p('Nota. '+text,'Note')
def link(par,text,url):
 rel=par.part.relate_to(url,RT.HYPERLINK,is_external=True)
 el=OxmlElement('w:hyperlink');el.set(qn('r:id'),rel)
 r=OxmlElement('w:r');pr=OxmlElement('w:rPr');c=OxmlElement('w:color');c.set(qn('w:val'),'225A8D');pr.append(c);u=OxmlElement('w:u');u.set(qn('w:val'),'single');pr.append(u);r.append(pr);t=OxmlElement('w:t');t.text=text;r.append(t);el.append(r);par._p.append(el)

def fmt(x,d=3):
 if x is None:return '—'
 if isinstance(x,bool):return 'Sí' if x else 'No'
 if isinstance(x,(int,float)):
  if isinstance(x,int) or d==0:return f'{x:,.0f}'.replace(',','.')
  return f'{x:,.{d}f}'.replace(',','X').replace('.',',').replace('X','.')
 return str(x)

def caption(kind,title,ident=None,newpage=False):
 collection=figures if kind=='Figura' else tables
 num=len(collection)+1;q=p(style='Caption');q.paragraph_format.page_break_before=newpage
 q.add_run(kind+' ').bold=True;field(q,'SEQ '+kind+' \* ARABIC',str(num));q.add_run('\n')
 q.add_run((ident+'  ' if ident else '')+title).italic=True
 b='fig_'+re.sub('[^A-Za-z0-9_]','_',ident or str(num)) if kind=='Figura' else 'tab_'+str(num)
 mark(q,b);collection.append(dict(numero=num,id=ident or str(num),titulo=title,marcador=b));return q

def image(path,width=6.0,alt=''):
 q=p();q.paragraph_format.first_line_indent=Inches(0);q.paragraph_format.line_spacing=1;q.paragraph_format.space_after=Pt(5);q.alignment=WD_ALIGN_PARAGRAPH.CENTER
 run=q.add_run();im=run.add_picture(str(path),width=Inches(width));im._inline.docPr.set('descr',alt or Path(path).stem);return q

def tbl(title,headers,rows,widths=None,source='Elaboración propia con los archivos de la ejecución documentada.',digits=3):
 caption('Tabla',title)
 t=D.add_table(rows=1, cols=len(headers));t.alignment=WD_TABLE_ALIGNMENT.CENTER;t.autofit=False
 widths=widths or [6.5/len(headers)]*len(headers)
 for i,w in enumerate(widths):t.columns[i].width=Inches(w)
 pr=t._tbl.tblPr;b=OxmlElement('w:tblBorders')
 for side in ['top','left','bottom','right','insideH','insideV']:
  z=OxmlElement('w:'+side);z.set(qn('w:val'),'single');z.set(qn('w:sz'),'5');z.set(qn('w:color'),'D9D9D9');b.append(z)
 pr.append(b)
 margins=OxmlElement('w:tblCellMar')
 for side in ['top','left','bottom','right']:
  z=OxmlElement('w:'+side);z.set(qn('w:w'),'85' if side in ['top','bottom'] else '100');z.set(qn('w:type'),'dxa');margins.append(z)
 pr.append(margins)
 repeat=OxmlElement('w:tblHeader');t.rows[0]._tr.get_or_add_trPr().append(repeat)
 for j,x in enumerate(headers):t.rows[0].cells[j].text=str(x)
 for row in rows:
  cells=t.add_row().cells
  for j,v in enumerate(row):
   cells[j].text=fmt(v,digits)
   if isinstance(v,tuple) and v[0]=='PAGEREF':
    cells[j].text='';field(cells[j].paragraphs[0],'PAGEREF '+v[1]+' \h','')
 for i,row in enumerate(t.rows):
  no=OxmlElement('w:cantSplit');row._tr.get_or_add_trPr().append(no)
  for j,cell in enumerate(row.cells):
   cell.width=Inches(widths[j]);cell.vertical_alignment=WD_CELL_VERTICAL_ALIGNMENT.CENTER
   sh=OxmlElement('w:shd');sh.set(qn('w:fill'),'253B5C' if i==0 else ('EDF2F7' if i%2==0 else 'FFFFFF'));cell._tc.get_or_add_tcPr().append(sh)
   for q in cell.paragraphs:
    q.paragraph_format.first_line_indent=Inches(0);q.paragraph_format.line_spacing=1.1;q.paragraph_format.space_before=Pt(2);q.paragraph_format.space_after=Pt(2)
    q.alignment=WD_ALIGN_PARAGRAPH.LEFT if j==0 or (i>0 and len(cell.text)>25) else WD_ALIGN_PARAGRAPH.CENTER
    for run in q.runs:run.font.name='Arial';run.font.size=Pt(9);run.bold=i==0;run.font.color.rgb=RGBColor.from_string('FFFFFF' if i==0 else '20202B')
 note(source);return t

def code(path,anchor=None,count=8):
 lines=(ROOT/path).read_text(encoding='utf-8-sig').splitlines();start=0
 if anchor:
  hits=[i for i,s in enumerate(lines) if anchor in s]
  if hits:start=max(0,hits[0]-1)
 selected=lines[start:start+count]
 q=p(f'{path} · líneas {start+1} a {start+len(selected)}','Small text');q.paragraph_format.keep_with_next=True
 p('\n'.join(f'{start+i+1:>3}  {s}' for i,s in enumerate(selected)),'Code')

def screenshot(cap,explanations=None,newpage=True):
 caption('Figura',cap['title'],cap['id'],newpage)
 image(ROOT/cap['archivo'],6.0,cap['title']);note(cap['note'])
 for text in explanations or []:p(text,'Figure text')

# Numeración APA en esquina superior derecha, incluida la portada.
hp=sec.header.paragraphs[0];hp.alignment=WD_ALIGN_PARAGRAPH.RIGHT;hp.paragraph_format.first_line_indent=Inches(0);field(hp,'PAGE','1')
# Carátula
for text,sz in [('UNIVERSIDAD MAYOR DE SAN ANDRÉS',15),('FACULTAD DE CIENCIAS PURAS Y NATURALES',12),('CARRERA DE INFORMÁTICA',12)]:
 q=p(text);q.alignment=WD_ALIGN_PARAGRAPH.CENTER;q.paragraph_format.first_line_indent=Inches(0);q.paragraph_format.line_spacing=1.2;q.paragraph_format.space_after=Pt(6)
 for r in q.runs:r.bold=True;r.font.size=Pt(sz)
image(ROOT/'09_Informe/Recursos/logo_umsa_oficial_hd.png',.8,'Escudo oficial de la Universidad Mayor de San Andrés')
q=p('TRABAJO FINAL INDIVIDUAL','Subtitle');q.alignment=WD_ALIGN_PARAGRAPH.CENTER
q=p('Series de tiempo','Subtitle');q.alignment=WD_ALIGN_PARAGRAPH.CENTER
q=p('Series temporales del clima y la actividad sísmica en Perú','Title');q.alignment=WD_ALIGN_PARAGRAPH.CENTER
q=p('Análisis regional de temperatura y precipitación\ncon pronóstico diario y seguimiento de sismos','Subtitle');q.alignment=WD_ALIGN_PARAGRAPH.CENTER
for text in ['Materia: Minería de Datos · DAT253','Docente: MSc. Menfy Morales Rios','Autora: Angela Luz Mamani Castro','Gestión 2026 · La Paz, Bolivia']:
 q=p(text);q.paragraph_format.first_line_indent=Inches(0);q.alignment=WD_ALIGN_PARAGRAPH.CENTER;q.paragraph_format.line_spacing=1.45;q.paragraph_format.space_after=Pt(5)

h('Índice general')
p('Los índices y números de página son campos editables de Word. Después de modificar el documento, seleccionar todo con Ctrl+A y presionar F9; en cada índice elegir actualizar toda la tabla.','Note')
field(p(),r'TOC \o "1-3" \h \z \u','Actualizar índice en Word')
h('Índice de figuras');field(p(),r'TOC \h \z \c "Figura"','Actualizar índice de figuras en Word')
h('Índice de tablas');field(p(),r'TOC \h \z \c "Tabla"','Actualizar índice de tablas en Word')

h('Resumen')
p('Se desarrolló un proyecto individual de series de tiempo para analizar temperatura y precipitación de seis referencias de Perú, explorar su asociación con el índice oceánico Niño 1+2 y comparar pronósticos diarios mediante validación temporal. El histórico principal contiene 625.536 registros horarios ERA5 desde enero de 2015 hasta el 22 de noviembre de 2026. La auditoría verificó cero ausentes, duplicados y saltos en ese corte, y produjo 26.064 días-ubicación completos. La integración para entrega conserva 633.851 filas y 52 columnas de seis tipos de registro sin confundir sus frecuencias.')
p('El análisis incluye exploración regional, descomposición STL, autocorrelación, referencias armónicas y detección de anomalías mediante MAD y percentiles. Se compararon persistencia semanal, estacional anual, regresión armónica con errores AR(1) y bosque aleatorio recursivo. Tres orígenes anteriores determinaron la selección; los últimos veintiocho días se reservaron para prueba. Se conservaron 192 evaluaciones y 5.376 predicciones fuera de muestra. Once series seleccionaron armónicos AR(1) y una, temperatura de Cajamarca, seleccionó bosque recursivo. En prueba, el MAE medio de los elegidos fue 2,509 °C para temperatura y 3,544 mm/día para lluvia. La selección no superó siempre a la persistencia, y algunas bandas empíricas mostraron cobertura insuficiente.')
p('El sistema añade scraping HTML real de seis reportes NOAA, consultas meteorológicas operativas y un catálogo USGS de 4.289 eventos únicos en Perú y su entorno. El seguimiento sísmico es descriptivo e independiente del análisis de El Niño. Un dashboard en R/Shiny y una versión estática preparada para GitHub Pages exponen resultados, modelos, mapas, bitácoras y evidencias. Las señales de lluvia son comparaciones estadísticas; no estiman daños urbanos ni reemplazan avisos oficiales.')
p('Palabras clave: series de tiempo, Perú, ERA5, Niño 1+2, pronóstico, web scraping, anomalías, R.','Small text')

h('1 Introducción')
p('Las lluvias intensas, los cambios persistentes de temperatura y la actividad sísmica forman parte de problemas reales que afectan a poblaciones e infraestructura del Perú. Estudiarlos en un mismo entorno de información puede ayudar a ordenar evidencia, localizar eventos y distinguir condiciones habituales de desviaciones que requieren revisión. Sin embargo, sus mecanismos físicos y posibilidades de pronóstico son diferentes. Este trabajo utiliza las series meteorológicas para estimar valores diarios y el catálogo sísmico para describir actividad reportada y cercanía a seis referencias, sin convertir la coexistencia territorial de peligros en una relación causal.')
p('La pregunta principal es si métodos de series de tiempo, evaluados con fechas que no participaron en su ajuste, permiten anticipar temperatura media y precipitación diaria con mejor desempeño que referencias sencillas. La respuesta se construye desde la calidad del histórico, la estacionalidad regional, la selección previa de modelos y la prueba reservada. El proyecto conserva resultados desfavorables porque la validez de una evaluación depende de informar el error real, no de elegir retrospectivamente la curva que mejor se parece al bloque final.')
p('La materia Minería de Datos aporta el enfoque de preprocesamiento, extracción web y detección de anomalías. El eje del trabajo es temporal: cada dato tiene una unidad de observación, una fecha de validez, una procedencia y, cuando corresponde, una hora de consulta. La actualización en línea muestra datos recientes, pero mantiene separados reanálisis, observaciones aeroportuarias, previsiones de un proveedor y predicciones académicas. Esa separación es necesaria para que una interfaz atractiva no lleve a interpretar como observado algo que todavía es una estimación.')
p('El documento explica el proceso desde la estructura de carpetas y el contrato de datos hasta las nueve fases en R, las noventa figuras identificadas, el laboratorio y las doce secciones del dashboard. Sus resultados se documentan con tablas y capturas para que la docente pueda revisar la evidencia sin ejecutar un entrenamiento pesado. El código, el dataset y la bitácora permiten comprobar los pasos en una reproducción posterior.')

h('2 Problema objetivos y alcance')
h('2.1 Formulación del problema',2)
p('Los reportes climáticos actuales son útiles para observar una situación, pero un valor aislado no revela si es habitual para su ciudad y mes. A la vez, una gran colección histórica carece de utilidad operativa si no se puede actualizar, auditar y explicar. El problema abordado es construir un flujo reproducible que transforme registros horarios extensos en series diarias comparables, detecte desviaciones respecto del pasado y evalúe pronósticos con separación temporal, incorporando datos recientes sin perder su origen.')
h('2.2 Objetivo general',2)
p('Analizar y comparar las series diarias de temperatura y precipitación de Tumbes, Piura, Chiclayo, Trujillo, Lima y Cajamarca mediante un pipeline reproducible en R, evaluar cuatro métodos de pronóstico temporal y presentar los próximos siete días con sus limitaciones, junto con un seguimiento independiente de la actividad sísmica reportada en Perú y su entorno.')
h('2.3 Objetivos específicos',2)
for text in ['Integrar el histórico completo y las fuentes complementarias en un dataset de entrega con identificadores, frecuencias y procedencia explícitos.','Auditar ausentes, duplicados, continuidad y rangos físicos, conservando extremos plausibles y agregando únicamente días completos.','Describir ciclos, distribuciones y episodios regionales; explorar asociaciones mensuales con Niño 1+2 sin atribuir causalidad.','Detectar señales térmicas y de lluvia con referencias estimadas en 2015–2023 y agrupar días consecutivos en episodios.','Seleccionar modelos mediante tres orígenes temporales anteriores y evaluar una única prueba final, informando sesgo, incertidumbre y comparación con persistencia.','Aplicar scraping HTML real de NOAA, consultas de APIs y registro versionado de cada actualización, con degradación visible si falta internet.','Exponer fases, scripts, resultados y bitácoras en un dashboard interactivo; preparar una versión web compatible con GitHub Pages.']:
 q=p(text);q.style='List Number';q.paragraph_format.line_spacing=2
h('2.4 Preguntas de investigación',2)
p('¿Cómo cambia el régimen de lluvia y temperatura entre costa y sierra? ¿Qué proporción de días supera referencias robustas del pasado? ¿Las asociaciones con Niño 1+2 son iguales en las seis ubicaciones? ¿Qué métodos reducen el error respecto de la persistencia cuando se exige una evaluación temporal? ¿Qué información aporta una observación reciente sin convertirla en un reemplazo del histórico? Estas preguntas determinan las figuras y las pruebas, en lugar de añadir técnicas solo por su disponibilidad.')
h('2.5 Alcance y criterios de éxito',2)
tbl('Productos y criterios de verificación',['Producto','Criterio verificable'],[
 ['Dataset','Unión íntegra con 633.851 filas en el corte documentado; clave id_registro única y diccionario de 52 campos.'],['Preprocesamiento','625.536 horas, cero saltos y 26.064 días completos; no borrar extremos por percentiles.'],['Evaluación','Tres orígenes previos, 28 días por bloque y prueba final reservada; conservar todos los métodos.'],['Actualización','Seis HTML NOAA y respuestas de APIs con URL, fecha y SHA256; fallos visibles.'],['Evidencia','Diez figuras por fase, bitácoras, código y capturas verificables.'],['Publicación','Carpeta docs autónoma con rutas relativas y flujo de Pages; subida y activación pendientes.']], [1.25,5.25])
p('El éxito documental y funcional no exige que un método complejo venza en todas las series. Sí exige medir de forma válida si lo hace. El proyecto no pronostica sismos individuales, no estima pérdidas urbanas y no presenta la comparación con P99 como alerta oficial de inundación. Según USGS, anunciar fecha, lugar y magnitud de un próximo terremoto no es una capacidad disponible de este tipo de análisis (U.S. Geological Survey, s.f.-a, s.f.-b).')

h('3 Materiales fuentes y dataset')
h('3.1 Referencias geográficas',2)
tbl('Ubicaciones de consulta y aeropuertos asociados',['Referencia','Latitud','Longitud','ICAO'],[[x['ubicacion'],x['lat'],x['lon'],x['icao']] for x in E['ubicaciones']],[2.1,1.4,1.4,1.6],digits=4)
p('Las coordenadas son referencias de consulta. El proveedor devuelve la celda de reanálisis correspondiente, cuyas coordenadas se conservan en columnas separadas. Los códigos ICAO identifican reportes aeroportuarios usados en la extracción reciente. No se asume que la referencia urbana, el centro de celda y el aeropuerto sean el mismo punto; este desfase limita comparaciones de valores instantáneos.')
h('3.2 Productos y frecuencias',2)
tbl('Composición del dataset completo',['Tipo de registro','Frecuencia','Filas'],[[x['tipo_registro'],x['frecuencia'],x['filas']] for x in E['composicion']],[3.3,2.0,1.2],source='Inventario final del RUN documentado. Los registros pertenecen a unidades distintas y no son réplicas intercambiables.',digits=0)
p('ERA5 es un reanálisis: combina información y un modelo físico para reconstruir estados atmosféricos en una grilla. Se solicitó explícitamente el modelo era5 mediante Open-Meteo para mantener un producto consistente, con resolución indicada por su documentación. Las cinco variables se obtuvieron a frecuencia horaria; el histórico no se reduce a una muestra de entrenamiento. Los modelos diarios usan toda la secuencia disponible en su corte, excepto la ventana reciente de cinco años definida para limitar el costo del bosque (Open-Meteo, s.f.-a).')
p('El índice mensual NOAA se conserva desde 1948. El archivo consultado declara ERSST V6 y referencia 1981–2010; el código original −99,99 se trata como ausencia. La base de 948 meses incluye 946 valores publicados, con último dato de octubre de 2026. El mes no publicado no se completa usando la media ni el último valor. Niño 1+2 no se renombra como ONI o ICEN (NOAA Physical Sciences Laboratory, s.f.).')
p('Los snapshots operativos son productos diferentes del reanálisis histórico. El corte horario contiene 3.024 filas y distingue horas de estimación archivada de horas futuras del proveedor. La consulta diaria guarda hoy más siete días y produce 48 filas entre las seis ubicaciones. La consulta horaria complementaria de esos ocho días se conserva en archivos auxiliares; no todos los productos de salida del proyecto se vuelcan en la unión de seis clases.')
h('3.3 Archivo que puede reutilizar la docente',2)
p('El dataset principal de entrega se encuentra en 07_Entrega/Dataset_Completo_Peru.csv. En el corte documentado ocupa '+fmt(E['bytes_entrega'],0)+' bytes, aproximadamente '+fmt(E['bytes_entrega']/1024**2,2)+' MiB. La docente puede abrirlo con R, Python u otra herramienta que maneje CSV y filtrar tipo_registro antes de analizar. La copia comprimida docs/assets/descargas/Dataset_Completo_Peru.csv.gz contiene el mismo CSV completo: no es un subconjunto ni una muestra. La auditoría verifica igualdad SHA256 después de descomprimir.')
p('Para repetir el análisis climático se usa 01_Datos/Preparados/peru_clima_horario_2015_2026.csv. Este archivo tiene una fila por ubicación y hora, con las cinco variables de modelo. El dataset unificado sirve para recolectar y distribuir todas las fuentes, pero no debe convertirse directamente en una matriz de entrenamiento sin distinguir frecuencia y significado. Los campos NA de una clase que no mide otra variable son ausencias estructurales; imputarlos por una media global inventaría observaciones.')
code('03_Codigo/fases/F01_adquisicion.R','rbindlist(list(h,n,r,o,w,s)',5)
p('La unión rbindlist utiliza nombres de columnas y fill=TRUE para acomodar esquemas heterogéneos. El stopifnot sobre id_registro impide publicar una unión con claves repetidas. El registro tipo_registro determina qué representan el tiempo y las columnas en cada fila, mientras frecuencia explicita si se trata de una hora, un mes, un día o un evento irregular.')
h('3.4 Diccionario completo de las variables',2)
# La definición corregida de fecha se lee de la documentación final.
with (ROOT/'02_Documentacion/diccionario_datos.csv').open(encoding='utf-8-sig',newline='') as f:dictionary=list(csv.DictReader(f))
tbl('Diccionario de los 52 campos del dataset unificado',['Campo','Unidad','Definición'],[[x['campo'],x['unidad'],x['descripcion']] for x in dictionary],[1.85,1.1,3.55],source='Diccionario final del proyecto. La aplicabilidad de cada campo depende de tipo_registro; un campo vacío en otro tipo no significa fallo de captura.')
h('3.5 Fechas unidades y reglas de integración',2)
p('fecha_hora_peru representa hora local UTC−05 cuando la fuente es horaria; para el índice mensual se usa el primer día como etiqueta del mes, sin afirmar una medición horaria. Las fuentes sísmicas conservan time y updated en UTC, además de fecha local para agregación. consultado_utc registra cuándo se recuperó la respuesta y nunca sustituye la fecha de validez del dato. Este contrato evita que una consulta reciente haga parecer reciente a una medición antigua.')
p('La precipitación horaria está en milímetros de la hora precedente y su suma diaria requiere una ventana completa. La temperatura media diaria usa veinticuatro horas; máxima y mínima del proveedor se identifican aparte. El viento METAR se convierte de nudos a km/h con el factor 1,852. La presión altimétrica del reporte no rellena pressure_msl: su definición no es idéntica a la presión reducida al mar del modelo.')


h('4 Diseño metodológico y reproducibilidad')
h('4.1 Enfoque del estudio',2)
p('El estudio es aplicado, cuantitativo y reproducible. Su componente descriptivo examina series históricas y su componente predictivo compara errores sobre fechas posteriores al ajuste. El diseño conserva los extremos plausibles, documenta reglas antes de observar los resultados de prueba y distingue tres tareas: describir el pasado, detectar desviaciones respecto de una base y pronosticar valores futuros. La extracción actual y el seguimiento sísmico amplían el contexto operativo sin convertir todas las fuentes en un único objetivo de predicción.')
p('Las seis referencias fueron elegidas para contrastar costa norte, costa central y sierra norte con una cobertura temporal común. No constituyen una muestra probabilística de todo el territorio peruano. Por tanto, los resultados se refieren a esas coordenadas y al producto descargado. Una conclusión sobre temperatura en una referencia de grilla no se extiende sin validación a toda su población o infraestructura.')
h('4.2 Fases del flujo de trabajo',2)
tbl('Fases del pipeline y artefactos de control',['Fase','Tarea','Salida verificable'],[[x['fase'],x['titulo'],x['salida']] for x in PH],[.55,2.25,3.7],source='Metadatos de 05_Dashboard/fases.json y scripts de 03_Codigo/fases. Los identificadores de fase son estables dentro de esta versión.')
p('El programa ejecutar_proyecto.R carga la configuración y las funciones, verifica dependencias y crea una carpeta RUN con identificador temporal y PID. Una carpeta de bloqueo impide iniciar dos procesos que escriban simultáneamente el estado global. Antes del cálculo se copia el código utilizado. Si aparece un error, se registran la fase y su mensaje, se conserva la corrida fallida y no se publica un estado parcial como si fuera una ejecución completa.')
code('03_Codigo/ejecutar_proyecto.R','dir.create("04_Resultados/bloqueo_ejecucion"',8)
p('La publicación de ultima_ejecucion.json se realiza al final de F09. La aplicación consulta ese puntero y lee un estado RDS completo. En las capturas del informe se fijó el estado documentado para que consultas posteriores no cambiaran las tablas mientras se revisaban. En uso normal el dashboard vuelve a leer la última ejecución completa.')
h('4.3 Auditoría y agregación temporal',2)
tbl('Reglas de dominio y tratamiento',['Variable o regla','Condición','Acción'],[
 ['Temperatura','−90 a 65 °C','Marcar NA únicamente si se viola el rango.'],['Humedad','0 a 100 %','Marcar NA fuera de intervalo.'],['Precipitación','Mayor o igual a cero','Preservar extremos positivos; no borrar por percentiles.'],['Presión al mar','800 a 1.100 hPa','Marcar NA fuera de intervalo.'],['Viento','0 a 400 km/h','Marcar NA fuera de intervalo.'],['Clave horaria','Ubicación y hora únicas','Excluir duplicado exacto del análisis si existe; conservar original.'],['Secuencia','Diferencia de 3.600 s','Detener si aparecen saltos.'],['Día utilizable','24 horas y variable sin NA','Temperatura media o lluvia sumada; incompleto permanece NA.']],[1.5,1.9,3.1])
p('Estas reglas son amplias y transparentes. No se usa una desviación estándar para eliminar lluvias fuertes, porque ese procedimiento borraría los episodios de interés. En el corte descargado las reglas no requieren imputar valores. Que el resultado de un control sea cero también se registra: permite demostrar qué se comprobó y evita describir una limpieza que no ocurrió.')
p('La temperatura diaria de una ciudad u y fecha d se obtiene como la suma de sus veinticuatro temperaturas horarias dividida entre veinticuatro. La lluvia diaria se obtiene como la suma de las precipitaciones de esas mismas horas. Media y acumulado son operaciones diferentes; invertirlas produciría un objetivo sin interpretación física. Para humedad y viento se conservan resúmenes descriptivos, sin usarlos como covariables futuras no conocidas.')
p('Temperatura diaria = (T₁ + T₂ + … + T₂₄) / 24\nPrecipitación diaria = P₁ + P₂ + … + P₂₄','Small text')
h('4.4 Exploración y descomposición',2)
p('Las visualizaciones describen distribución, ciclo mensual, ciclo horario, días lluviosos y máximos por ubicación. El mes final parcial se identifica mediante su número de días. Se utiliza STL robusto para Piura hasta diciembre de 2023, con frecuencia 365 y estacionalidad periódica. Los componentes original, tendencia, estacional y residuo se presentan por separado. Esta descomposición es retrospectiva: no se presenta el residuo como un error de predicción ni se ajusta STL sobre la prueba final (Cleveland et al., 1990; R Core Team, 2026).')
p('La ACF y la PACF del residuo exploran dependencia hasta sesenta días. La autocorrelación cercana a un día motiva evaluar errores AR(1), pero la decisión final no se toma solo por la forma de esos gráficos. El modelo se contrasta con referencias sencillas y un método de aprendizaje automático mediante la misma partición temporal.')
h('4.5 Asociación con Niño 1+2',2)
p('Para compatibilizar frecuencias se agregan temperatura y lluvia al mes. Se usa únicamente 2015–2023, con 648 meses-ubicación. A cada temperatura mensual se resta la media de su mismo mes del calendario en esa base; a la lluvia mensual se aplica el mismo centrado. Después se calcula correlación de Pearson con el índice oceánico contemporáneo y rezagado de cero a seis meses. Un rezago positivo significa que el índice corresponde a meses anteriores al valor climático.')
p('Retirar el promedio mensual reduce estacionalidad, pero no elimina automáticamente tendencia, autocorrelación ni confusores. Buscar el máximo entre varios rezagos tampoco produce por sí solo significancia estadística. El análisis se declara exploratorio; no se utilizan correlaciones como prueba causal ni se incorporan al pronóstico valores futuros no publicados de NOAA. La actividad sísmica permanece en una rama independiente del proyecto.')
h('4.6 Detección de anomalías y episodios',2)
p('La referencia térmica utiliza una regresión con tendencia y tres pares de armónicos anuales. Su residuo de calibración se escala con MAD multiplicado por 1,4826; si esa escala no fuera positiva se usaría la desviación estándar como respaldo. Se marca abs(z_robusto)>3. La referencia se estima hasta 2023 y luego se evalúa también en el período posterior, para que el futuro no redefina qué se consideraba habitual.')
p('La lluvia se marca si supera el percentil 99 de su ciudad estimado en la base 2015–2023 y además supera 1 mm. El percentil conserva la unidad mm/día y no es un umbral hidráulico de inundación. Días consecutivos con señal se agrupan en episodios con inicio, fin, duración y pico, conservando la diferencia entre señal térmica y pluviométrica. Los extremos permanecen en los datos de análisis.')
tbl('Umbrales pluviométricos y señales por referencia',['Referencia','P99 mm/día','Temp total','Lluvia total'],[[u, next(x['umbral'] for x in E['anomalias_resumen'] if x['ubicacion']==u),sum(x['senales_temp'] for x in E['anomalias_resumen'] if x['ubicacion']==u),sum(x['senales_lluvia'] for x in E['anomalias_resumen'] if x['ubicacion']==u)] for u in sorted(x['ubicacion'] for x in E['ubicaciones'])],[1.9,1.6,1.5,1.5],source='Umbrales estimados solo en 2015–2023. Conteos sobre todo el histórico; un día puede cumplir más de un criterio.')
h('4.7 Métodos de pronóstico',2)
tbl('Métodos comparados y datos que utilizan',['Método','Mecanismo','Decisión temporal'],[
 ['Persistencia 7 días','Repite recursivamente la última semana disponible.','Sin etiquetas futuras; es la referencia de comparación.'],['Estacional 365 días','Repite el valor situado 365 días antes.','Representa una referencia anual sencilla.'],['Armónicos AR1','Tendencia y tres pares seno/coseno de período 365,25; error AR(1).','Ajuste por máxima verosimilitud con convergencia controlada.'],['Bosque recursivo','120 árboles; rezagos 1, 7 y 14, medias previas 7/14 y calendario armónico.','Ventana reciente máxima de 1.826 días; 14 filas iniciales sin rezagos completos.']],[1.35,2.65,2.5])
p('Los armónicos generan senos y cosenos para k=1,2,3 junto con una tendencia del calendario. Para temperatura se ajusta la escala original; para lluvia se usa log1p para moderar asimetría y se invierte con expm1, limitando a cero resultados negativos. La inversión implementada no incluye una corrección de sesgo de media lognormal. Por ello una trayectoria suave puede subestimar acumulados altos, lo que se comprueba en la prueba y no se oculta tras el valor transformado.')
p('El bosque usa ranger con 120 árboles, tamaño mínimo de nodo diez, mtry cuatro, semilla 20261130 y dos hilos. Se limita a cinco años recientes para contener el costo en una laptop de memoria limitada. Los modelos armónicos utilizan el histórico disponible completo de cada corte. La diferencia de ventana es una decisión explícita y limita atribuir toda diferencia de error exclusivamente a la familia del algoritmo (Wright & Ziegler, 2017).')
p('La función caracteristicas desplaza primero la respuesta y luego calcula medias móviles. Así, el objetivo del día t no forma parte de lag1 ni de media7. En una predicción recursiva se añade la predicción del día anterior al historial disponible; no se introduce el valor real futuro. Una prueba de integridad modifica deliberadamente y[t] y comprueba que la fila de predictores de t no cambia.')
code('03_Codigo/fases/F06_modelos.R','caracteristicas <-',7)
h('4.8 Separación temporal y selección',2)
tbl('Ventanas de validación y prueba',['Uso','Origen disponible','Fechas objetivo','Días'],[
 ['Validación 1','2024-12-31','2025-01-01 a 2025-01-28',28],['Validación 2','2025-06-30','2025-07-01 a 2025-07-28',28],['Validación 3','2025-12-31','2026-01-01 a 2026-01-28',28],['Prueba final','2026-10-25','2026-10-26 a 2026-11-22',28]],[1.3,1.4,2.9,.9],source='Configuración CFG y último día histórico. Cada ajuste utiliza únicamente fechas anteriores o iguales a su origen.',digits=0)
p('Por cada ubicación y variable se promedia el MAE de los tres orígenes de validación y se elige el método con menor valor. Después se evalúan los cuatro métodos en la prueba final para comparar su desempeño, manteniendo la selección previa. Este enfoque respeta la dirección del tiempo y evita un reparto aleatorio que mezcle vecinos temporales entre ajuste y evaluación. La validación con origen móvil permite observar errores de pronóstico en cortes anteriores, aunque tres ventanas no cubren todos los regímenes posibles (Hyndman & Athanasopoulos, 2021).')
p('Existen doce objetivos, cuatro métodos y cuatro cortes: 12 × 4 × 4 = 192 filas de métricas. Cada corte produce veintiocho predicciones: 192 × 28 = 5.376 filas fuera de muestra. El modelo finalmente guardado para uso operativo se reajusta con la historia completa hasta el 22 de noviembre; no se atribuyen a ese reajuste métricas obtenidas por otros orígenes como si fueran una prueba futura nueva.')
h('4.9 Métricas bandas y contraste con persistencia',2)
p('MAE es el promedio de abs(predicho−real) y conserva la unidad del objetivo. RMSE es la raíz del promedio de errores al cuadrado, por lo que penaliza picos. El sesgo es el promedio de predicho−real: un valor negativo indica subestimación. sMAPE utiliza 200 × abs(real−predicho)/(abs(real)+abs(predicho)), definiendo el caso 0/0 como cero. En lluvia cercana a cero, sMAPE puede ser grande aunque el error absoluto sea pequeño; por eso MAE es el criterio principal y las otras métricas complementan la lectura.')
p('La banda empírica suma y resta q90, percentil 90 de errores absolutos de validación del método elegido en cada serie. En lluvia su límite inferior se trunca en cero. La banda utiliza residuos de horizontes de uno a veintiocho días y no cambia su ancho según horizonte. La cobertura real se calcula luego sobre los veintiocho días reservados. Una mala cobertura evidencia que los errores posteriores cambiaron; no se mantiene una promesa de 90 % cuando los datos no la respaldan.')
p('El contraste exploratorio define ventaja_MAE = MAE_persistencia − MAE_elegido. Se remuestrean mil veces cuatro bloques no superpuestos de siete días de la prueba para obtener un intervalo percentil del 95 % de esa ventaja. El uso de bloques conserva parte de la dependencia dentro de la semana, pero cuatro bloques son muy pocos para una inferencia estable. Los intervalos son diagnósticos exploratorios y no una prueba universal de superioridad.')
h('4.10 Actualización web y separación de productos',2)
p('El scraping HTML descarga páginas NOAA/NWS con httr2, las conserva en descargas y las interpreta con xml2 y rvest. Busca filas tr con dos celdas, identifica claves concretas y extrae temperatura, humedad, viento, ajuste altimétrico y reporte METAR. La fecha UTC se obtiene del texto publicado. Las expresiones regulares se aplican a campos específicos y sus ausencias provocan advertencias, no valores fabricados.')
p('Las peticiones Open-Meteo y USGS son APIs, y se registran como tales. Se conservan URL completa, estado HTTP, tipo de extracción, segundos, hora de consulta, archivo y SHA256. La actualización reutiliza modelos válidos y guarda un nuevo RUN. Si no hay internet se conserva el snapshot anterior con su fecha original; el proyecto puede mostrar resultados históricos sin afirmar que recibió información reciente.')
p('El archivo de pronóstico guarda además un ajuste experimental de temperatura calculado con diferencia METAR menos operativo, limitado a ±5 °C y con decaimiento 0,7. Se identifica como heurístico y no se usa para atribuir mejoras a los modelos evaluados. Un reporte instantáneo no sustituye una media diaria ni corrige automáticamente todo el desfase espacial entre productos.')
h('4.11 Catálogo sísmico',2)
p('Los originales USGS se integran con la ventana reciente de treinta días. Se ordena por id y updated y se conserva la revisión más nueva de cada ID, evitando contar una revisión como evento adicional. El recuadro comprende latitud −20 a 1 y longitud −84 a −68; incluye océano y países vecinos. Se descargan magnitudes reportadas desde 2,5 y se usan M≥4 para comparaciones temporales, sin asumir completitud perfecta ni homogeneidad entre magType.')
p('Se construye un calendario diario regular para contar eventos que cumplen el filtro. Los días sin reportes se llenan con cero en el conteo, mientras máxima magnitud y profundidad permanecen ausentes cuando no hay evento. Se calcula distancia epicentral de Haversine a las seis referencias y se conservan todos los atributos. Estas distancias no estiman intensidad o daño. El proyecto no utiliza El Niño como predictor sísmico (U.S. Geological Survey, s.f.-a, s.f.-b, s.f.-c).')
h('4.12 Bitácoras y procedencia de versiones',2)
p('Cada paso registra qué se hizo, resultado, justificación, estado, archivo, versión y run_id. El maestro Excel conserva hojas de pasos, figuras, fuentes, métricas, modelos, versiones, datos y otros resultados. Las actualizaciones acumuladas mantienen los IDs originales de etapas reutilizadas. El RUN '+E['meta']['run_id']+' es la versión de presentación y consultas usada en este informe; sus modelos se leen de '+E['modelos_path']+'. No se declara que el rediseño volvió a entrenar esos modelos.')
p('Las demostraciones del laboratorio reciben un identificador SIM distinto. Recalculan operaciones y predicciones sobre un modelo guardado, registran que no hubo nueva consulta web ni entrenamiento y añaden su rastro a una hoja Laboratorios del maestro acumulado. El Excel de una corrida cerrada no se modifica retrospectivamente. Así se diferencia evidencia científica, actualización operativa y demostración docente.')

h('5 Desarrollo del código y resultados por fase')
p('Esta sección recorre las nueve fases en el orden del programa. Para cada una se documentan propósito, entradas, transformaciones, salidas, extractos literales del script y sus diez figuras. El ID Fxx-nn identifica la figura en R y en los archivos PNG; la numeración Figura del documento es una secuencia editorial actualizable. Las capturas Pxx muestran el panel interactivo de cada fase y no reemplazan las figuras analíticas.')
phase_extra={
'F01':[
'La lectura se realiza sobre el consolidado horario ya preparado. Concatenar otra vez los seis archivos individuales con ese consolidado duplicaría el histórico; por eso se declara explícitamente cuál es la entrada analítica. Las coordenadas solicitadas y de celda, fuente y frecuencia se conservan. El identificador único combina producto, ubicación y tiempo, o usa el ID original del evento.',
'La primera integración de la ejecución completa puede preceder a las consultas actuales. Por ello F09 repite la unión después de actualizar y copia a 07_Entrega el dataset final de seis clases. Las figuras iniciales de inventario no deben interpretarse como el inventario final si todavía no se consultaron METAR, previsión diaria y sismos de esa corrida.'],
'F02':[
'La calidad se evalúa sobre el histórico horario y no sobre la unión heterogénea. Un campo sísmico vacío en ERA5 no es un dato meteorológico perdido. Los límites físicos amplios se distinguen de los umbrales estadísticos de F05, que detectan rareza pero no autorizan eliminar una observación plausible.',
'La conversión de fecha usa un formato explícito y America/Lima. La agregación exige 24 horas y ausencia de NA por variable objetivo. En el corte del informe no se eliminan duplicados ni se imputan ausentes porque sus conteos son cero; el resultado principal es demostrar integridad temporal y preservar una cadena de transformación verificable.'],
'F03':[
'Los resúmenes territoriales separan nivel térmico, acumulado de lluvia, máxima diaria y días de al menos 1 mm. La tabla mensual agrega al mismo calendario del índice oceánico y conserva dias, necesario para reconocer el último mes parcial. El día lluvioso y el día extremo son definiciones diferentes.',
'Las visualizaciones permiten proponer modelos con estación anual y una transformación para lluvia asimétrica. No se selecciona el modelo por el aspecto de una curva; esas decisiones se contrastan en F06. Los mayores acumulados se mantienen disponibles para revisar episodios y boletines oficiales.'],
'F04':[
'La calibración termina en 2023 para separar referencias del período posterior. STL se usa como herramienta descriptiva sobre Piura; ACF y PACF del residuo caracterizan dependencia. Los armónicos del modelo y la descomposición STL son construcciones distintas, aunque ambas representen estacionalidad.',
'La asociación con Niño 1+2 se calcula a frecuencia mensual después de retirar medias por mes. Los rezagos positivos usan SST de meses anteriores al clima. Se conserva el carácter exploratorio por autocorrelación, tendencias, confusores y búsqueda de varios rezagos; la rama sísmica no recibe esos valores como predictores.'],
'F05':[
'La referencia térmica combina tendencia y armónicos ajustados solo en 2015–2023. El cociente residuo/MAD expresa desviación en una escala robusta; las etiquetas cálida y fría conservan el signo. Las lluvias se contrastan con el P99 propio de cada referencia y una condición adicional de más de 1 mm.',
'Las señales se preservan en anomalias_diarias.csv. El dashboard permite revisar fechas y agrupar secuencias consecutivas en episodios. La mayor cantidad de señales posteriores puede reflejar un régimen distinto o una base desactualizada; no se interpreta automáticamente como aumento verificado de desastres.'],
'F06':[
'La función ajustar construye un objeto por método con historia y fechas. predecir devuelve una trayectoria posterior a su último día. La recursión conserva sus propias salidas como pasado disponible y evita incorporar etiquetas reales entre pasos. Los datos transformados de lluvia se invierten al finalizar cada predicción.',
'El resultado de selección es una tabla de doce filas. Se guardan los cuatro métodos en las predicciones de validación y prueba, aunque solo el ganador de cada objetivo se conserva para operación. Las métricas finales muestran deterioro en varias temperaturas costeras; esa evidencia es parte del resultado y guía las recomendaciones.'],
'F07':[
'El scraping recupera observaciones recientes con fecha del reporte y fecha de consulta independientes. El código distingue los campos del METAR de la grilla ERA5. Las respuestas externas se guardan antes del parseo para que un cambio de estructura pueda investigarse desde el HTML original.',
'El pronóstico académico se extiende desde el último día histórico, incluyendo la brecha hasta el presente. Open-Meteo proporciona una previsión operativa separada. El usuario puede contrastarlas sin atribuir a una el desempeño de la otra; los iconos meteorológicos representan códigos del proveedor, no una validación nueva de las predicciones académicas.'],
'F08':[
'Los archivos anuales y el catálogo ya preparado se combinan solo después de descartar columnas derivadas del caché. Esto evita sufijos de uniones anteriores al recalcular cercanía. Una revisión del mismo ID reemplaza atributos y no incrementa artificialmente el conteo.',
'Las series de conteo usan un calendario completo y M≥4. La magnitud máxima diaria permanece ausente si no hay reporte que cumpla el filtro. El mapa y el radio de consulta describen el entorno de una referencia; no identifican zonas seguras ni población afectada.'],
'F09':[
'El cierre reconstruye el dataset final, copia la entrega y acumula bitácoras por identificador. Guarda figuras, métricas, código, fuentes y sessionInfo. Solo entonces actualiza el puntero de último estado. La repetición de una consulta no reescribe los originales de corridas anteriores.',
'El maestro acumulado es una vista del proceso completo y el Excel de cada RUN es una evidencia congelada. Para publicación se genera un paquete web con copias comprimidas y modelos exportados. La preparación de Pages no ejecuta entrenamiento remoto ni hace pública la carpeta antes de la subida autorizada.']}
for k,ph in enumerate(PH,1):
 f=ph['fase'];h('5.'+str(k)+' '+f+' '+ph['titulo'],2)
 p(ph['objetivo']+' La pregunta que guía la fase es: '+ph['pregunta'])
 p('Entrada. '+ph['entrada'],boldlead='Entrada.')
 p('Proceso. '+ph['proceso'],boldlead='Proceso.')
 p('Salida. '+ph['salida'],boldlead='Salida.')
 for text in phase_extra[f]:p(text)
 h('Lectura del script principal de '+f,3)
 for section in ph['sections']:
  h(section[0],3);code(ph['script'],section[1],6)
  p(section[2]+' '+section[3]+' '+section[4])
 p('Verificación de fase. Se esperan diez imágenes con IDs '+f+'-01 a '+f+'-10. La existencia del archivo se complementa con una auditoría de píxeles para detectar salidas de fondo uniforme. Los resultados y decisiones se consultan en la bitácora de la fase y en el maestro acumulado.',boldlead='Verificación de fase.')
 pc=next(x for x in C if x['id']=='P'+str(k).zfill(2))
 screenshot(pc,[ph['teoria']+' El panel permite conectar la entrada con su transformación y su salida antes de revisar imágenes o código.',
  'Al seleccionar la fase se actualizan su galería, resultado interactivo, script y bitácora. El número de figuras y el RUN permiten distinguir la evidencia de una ejecución concreta de los pasos reutilizados de un análisis previo.'])
 for fg in [x for x in E['figuras'] if x['fase']==f]:
  ident=fg['figura'];caption('Figura',fg['titulo'],ident,True)
  image(ROOT/'09_Informe/Figuras_Impresion/figuras'/f/(ident+'.png'),6.0,ident+' '+fg['titulo'])
  note('Mismos datos, método e ID que la salida R; versión de impresión para legibilidad. '+fg['explicacion'])
  n=N[ident]
  for key in ['metodo','lectura','alcance']:p(n[key],'Figure text')



h('6 Resultados integrados e interpretación')
h('6.1 Integridad y contraste territorial',2)
tbl('Auditoría de disponibilidad y rangos del histórico',['Variable','Ausentes','Mínimo','Máximo'],[[x['variable'],x['nulos'],x['minimo'],x['maximo']] for x in E['calidad']],[2.6,1.0,1.45,1.45],source='625.536 filas horarias originales. Cada variable conserva su unidad del diccionario; los extremos no fueron borrados por rareza.')
tbl('Continuidad del histórico por ubicación',['Referencia','Horas','Duplicadas','Saltos'],[[x['ubicacion'],x['horas'],x['duplicadas'],x['saltos']] for x in E['continuidad']],[2.1,1.5,1.4,1.5],digits=0)
tbl('Resumen diario territorial',['Referencia','T media °C','Lluvia media mm','Máxima mm','Días ≥1 mm %'],[[x['ubicacion'],x['temp_media'],x['lluvia_media'],x['lluvia_max'],x['porcentaje_lluvia']] for x in E['regiones']],[1.45,1.15,1.4,1.1,1.4])
p('La cobertura igual permite comparar regímenes sin que una ciudad parezca más lluviosa por tener más días descargados. Cajamarca combina el menor nivel térmico medio con la mayor frecuencia de días lluviosos. Tumbes muestra una temperatura media alta y el máximo diario más grande del conjunto. Lima presenta lluvia media baja y una frecuencia reducida de días de al menos 1 mm. Estas diferencias justifican modelos y umbrales regionales: una misma cifra en milímetros no expresa la misma rareza en cada referencia.')
p('El registro horario tiene cero ausentes y cero saltos, pero sigue siendo un producto de reanálisis con representatividad espacial limitada. La auditoría demuestra integridad del archivo, no exactitud perfecta contra estaciones. La limpieza no elimina el error inherente al producto ni garantiza que una celda describa una inundación de barrio.')
h('6.2 Asociaciones oceánicas y contexto de episodios',2)
tbl('Correlación contemporánea y máximo exploratorio por rezago',['Referencia','T r0','Mayor T r','Rezago T','Lluvia r0'],[[u,next(x['temp_cor'] for x in E['asociaciones'] if x['ubicacion']==u and x['rezago_meses']==0),max(x['temp_cor'] for x in E['asociaciones'] if x['ubicacion']==u),max([x for x in E['asociaciones'] if x['ubicacion']==u],key=lambda x:x['temp_cor'])['rezago_meses'],next(x['lluvia_cor'] for x in E['asociaciones'] if x['ubicacion']==u and x['rezago_meses']==0)] for u in sorted(x['ubicacion'] for x in E['ubicaciones'])],[1.65,1.15,1.25,1.15,1.3],source='Correlaciones exploratorias 2015–2023 tras retirar medias mensuales. El máximo se buscó entre rezagos 0–6 y no es una selección validada de covariable predictiva.')
p('La temperatura muestra asociaciones más altas que la lluvia en las seis referencias. La lluvia de Cajamarca casi no se relaciona linealmente con Niño 1+2 bajo este procedimiento, mientras Tumbes tiene una asociación positiva moderada. El patrón es compatible con respuestas regionales diferentes, pero no identifica por sí solo mecanismos ni descarta otros factores. La autocorrelación de ambas series y las múltiples comparaciones impiden interpretar los valores como una prueba causal simple.')
p('El máximo de precipitación de Tumbes se ubica el 2 de abril de 2023. Para contextualizar episodios de ese año se consultó el Boletín climático nacional de marzo de 2023 de SENAMHI, que documenta condiciones meteorológicas de la temporada. El boletín permite contrastar calendario y región, no verificar automáticamente el acumulado exacto de una celda ni atribuir cada lluvia únicamente a El Niño. El dashboard incluye una exploración de marzo de 2023 para realizar esa lectura con fechas (Servicio Nacional de Meteorología e Hidrología del Perú, 2023).')
h('6.3 Señales y episodios de anomalía',2)
tbl('Señales de calibración y período posterior',['Referencia','Período','Días','Térmicas','Lluvia'],[[x['ubicacion'],x['periodo'],x['dias'],x['senales_temp'],x['senales_lluvia']] for x in E['anomalias_resumen']],[1.35,1.5,1.15,1.25,1.25],source='Reglas fijas estimadas hasta 2023. No se suman señales térmicas y de lluvia como eventos independientes si ocurren el mismo día.',digits=0)
p('La base contiene 3.287 días por referencia y el período posterior, 1.057. Se observan 121 señales térmicas de calibración y 858 posteriores, mientras la lluvia aporta 198 señales de base y 52 posteriores. Esta asimetría térmica posterior señala un desplazamiento respecto de la referencia fija y coincide con sesgos de los pronósticos en varias referencias costeras. No permite separar, sin estudios adicionales, variación climática real, limitaciones del modelo de referencia y representatividad del reanálisis.')
tbl('Diez mayores acumulados diarios para revisión de episodios',['Fecha','Referencia','Lluvia mm','P99 mm','z térmico'],[[x['fecha'],x['ubicacion'],x['lluvia'],x['umbral_lluvia'],x['z_robusto']] for x in E['anomalias_top_lluvia'][:10]],[1.3,1.55,1.2,1.2,1.25])
p('La agrupación en episodios conserva inicio, fin, duración y pico, y evita presentar una secuencia persistente como muchos eventos independientes. El archivo episodios reúne 330 registros de episodios térmicos o de lluvia según las reglas del proyecto. La existencia de una señal no autoriza a borrar el valor ni a asignarle una etiqueta de desastre. Para comprobar impactos se necesita un registro independiente de daños y su correspondencia espacial.')
h('6.4 Selección y desempeño predictivo',2)
tbl('Método seleccionado por objetivo y MAE de validación',['Referencia','Objetivo','Método','MAE CV'],[[x['ubicacion'],x['variable'],x['metodo'],x['MAE_validacion']] for x in E['ganadores']],[1.3,1.15,2.5,1.55],source='Promedio de tres orígenes de 28 días. La selección precede a la prueba final y no se cambia después de observarla.')
tbl('Prueba final de los doce métodos seleccionados',['Referencia','Objetivo','MAE','RMSE','Sesgo'],[[x['ubicacion'],x['variable'],x['MAE'],x['RMSE'],x['sesgo']] for x in E['seleccion_prueba']],[1.35,1.25,1.3,1.3,1.3])
p('La prueba muestra un resultado relevante para defender el trabajo: una buena selección en tres bloques anteriores no garantiza generalización en otro régimen o temporada. En Piura temperatura, el MAE pasa de 0,562 °C en validación a 3,854 °C en prueba. En Tumbes lluvia pasa de 1,182 a 9,821 mm/día. El modelo suaviza y subestima el bloque final; no se oculta esa falla ni se toma la validación como si fuera exactitud actual.')
p('Los orígenes de validación disponibles representan enero dos veces y julio una vez. La prueba se ubica a finales de octubre y noviembre. Esta cobertura estacional limitada y el cambio de distribución son explicaciones plausibles del deterioro, pero el análisis actual no identifica cuánto corresponde a cada causa. Una evaluación más amplia debería incorporar cortes mensuales y episodios diversos antes de usar el modelo para decisiones operativas.')
tbl('Ventaja frente a persistencia e intervalo exploratorio',['Referencia','Objetivo','Δ MAE','LI 95 %','LS 95 %','Reducción %'],[[x['ubicacion'],x['variable'],x['ventaja_MAE'],x['LI_95'],x['LS_95'],x['reduccion_porcentaje']] for x in E['contrastes']],[1.25,1.0,1.05,1.05,1.05,1.1],source='Δ = MAE persistencia − MAE seleccionado. Positivo favorece al seleccionado. Bootstrap de 1.000 remuestreos de cuatro bloques semanales; evidencia exploratoria limitada.')
p('Piura lluvia mejora aproximadamente 41,606 % respecto de persistencia: ventaja de 0,6895 mm/día, con intervalo exploratorio de 0,3177 a 1,0508. Las temperaturas costeras presentan ventajas negativas en varias referencias. Por tanto, no se concluye que el método más complejo sea superior de forma universal. La persistencia sigue siendo una referencia que debe mantenerse visible y que en condiciones específicas puede ser preferible.')
h('6.5 Cobertura de las bandas',2)
tbl('Ancho empírico y cobertura observada en la prueba',['Referencia','Objetivo','q90','Cubiertos /28','Cobertura %'],[[x['ubicacion'],x['variable'],next(z['q90'] for z in E['intervalos'] if z['ubicacion']==x['ubicacion'] and z['variable']==x['variable']),str(x['cubiertos'])+'/28',x['cobertura']] for x in E['cobertura']],[1.35,1.25,1.3,1.3,1.3],source='Se comprueba abs(real−predicho)≤q90 en prueba. El q90 se estima en validación, por lo que su nombre no garantiza 90 % de cobertura posterior.')
p('Las bandas muestran una falla de calibración importante en temperatura de costa. Piura y Lima cubren solo dos de veintiocho días, es decir, 7,143 %. Chiclayo cubre tres y Trujillo cuatro. En lluvia la cobertura puede ser alta en algunas ciudades y baja en Tumbes, donde cubre cuatro de veintiocho. Este resultado impide presentar el sombreado como un intervalo operativo fiable al 90 % y refuerza la necesidad de recalibrar con un período reciente independiente.')
h('6.6 Pronóstico de los próximos siete días',2)
p('La tabla siguiente conserva el snapshot operativo usado en las capturas: consultas del 30 de noviembre de 2026. Presenta del 1 al 7 de diciembre, por ciudad. Son salidas del proveedor Open-Meteo, no los valores académicos de F06 ni observaciones confirmadas. Cuando la página se actualiza, las cifras pueden cambiar: la versión y el momento de consulta permiten explicar esa diferencia.')
week=[x for x in E['semana'] if '2026-12-01'<=x['fecha']<='2026-12-07']
tbl('Previsión operativa diaria de las seis referencias',['Referencia','Fecha','T mín °C','T máx °C','Lluvia mm','P lluvia %'],[[x['ubicacion'],x['fecha'],x['tmin'],x['tmax'],x['lluvia_mm'],x['prob_lluvia']] for x in sorted(week,key=lambda x:(x['ubicacion'],x['fecha']))],[1.25,1.25,1.0,1.0,1.0,1.0],source='Open-Meteo Forecast; hora exacta y URL guardadas en semana.csv y en el RUN. P lluvia es probabilidad publicada de precipitación, no de inundación.',digits=1)
p('En este corte ninguno de los 42 días-ubicación futuros supera P99 histórico. Ese resultado no elimina riesgo: un umbral puntual anual no incorpora acumulación previa, cuenca, drenaje, exposición o vulnerabilidad. En una actualización anterior sí aparecieron señales, lo que justifica conservar snapshots en lugar de sobreescribir silenciosamente la evidencia. La docente puede revisar cómo cambian las previsiones sin confundir esa actualización con un nuevo entrenamiento.')
p('El pronóstico académico conserva origen 22 de noviembre. Para el 1 de diciembre su horizonte total es nueve días y para el 7 de diciembre, quince. La interfaz permite contrastar media diaria académica con media diaria del proveedor; las tarjetas de máxima y mínima se leen como variables diferentes. Los resultados de prueba pertenecen a los modelos académicos, mientras el proveedor necesita su propia evaluación prospectiva posterior.')
h('6.7 Actividad sísmica reportada',2)
tbl('Inventario anual del catálogo regional',['Año','Eventos','M≥4','Máxima M','Profundidad mediana km'],[[x['anio'],x['eventos'],x['m4'],x['mmax'],x['prof_med']] for x in E['sismos_anuales']],[.7,1.0,1.0,1.1,2.7],source='USGS dentro del recuadro latitud −20 a 1 y longitud −84 a −68. 2026 es parcial; magType no está homogeneizado.')
tbl('Eventos de mayor magnitud del catálogo',['Fecha UTC','ID','M y tipo','Prof. km','Referencia USGS'],[[x['time'][:10],x['id'],str(x['mag'])+' '+x['magType'],x['depth'],x['place']] for x in E['sismos_top'][:10]],[1.0,1.15,1.0,.8,2.55],source='Catálogo versionado con revisiones por ID. El cuadro incluye eventos de países vecinos y mar adyacente.')
p('La cifra de 4.289 eventos describe un catálogo regional, no un número de desastres peruanos. El evento mayor es M8,0 de mayo de 2019, y hay eventos fuertes de países vecinos como Ecuador dentro del recuadro. La cercanía a las seis referencias facilita consultas del dashboard, pero no sustituye la distancia a todas las ciudades ni el análisis de intensidad. El proyecto conserva magnitud, tipo, profundidad, estado de revisión e instante porque cada atributo responde una pregunta diferente.')

h('7 Dashboard interactivo y guía de lectura')
p('Las capturas se tomaron sobre la aplicación local con los resultados completos cargados. Cada ID Ixx-nn corresponde a una sección principal y un tramo de desplazamiento vertical; Pxx identifica paneles de fase, Lxx etapas del laboratorio y Wxx la versión preparada para web. Las imágenes muestran controles, leyendas y explicaciones para que el informe sea legible sin ejecutar el sistema. Las curvas interactivas siguen disponibles en la aplicación y en la carpeta docs.')
manual={
'inicio':[
'El encabezado identifica el proyecto y permite recorrer doce secciones. El título expresa el tema académico y el bloque de objetivo explica qué se pretende analizar y predecir. Las tarjetas cuantifican horas, figuras, predicciones evaluadas y eventos del catálogo; no representan nuevos datos recibidos en cada animación.',
'La tarjeta meteorológica presenta una previsión del proveedor para la ciudad elegida y la fecha siguiente. El icono de nube, sol o lluvia se construye con recursos locales y sombras, y su animación es visual. Temperatura máxima, mínima, lluvia y probabilidad tienen etiquetas propias. El dato de consulta evita interpretar la tarjeta como un sensor en tiempo real.'],
 'territorio':[
'Los controles eligen capa, día previsto y referencia urbana. Los círculos corresponden a las seis ubicaciones; su tamaño y color se explican debajo del mapa. La capa local muestra Perú, entorno y departamentos sin necesitar una clave de teselas. El anillo destaca la referencia seleccionada y el botón de centrado recupera la extensión inicial.',
'Las calles son una capa opcional que necesita internet. Seleccionar una ciudad actualiza la ficha y permite acercarse al entorno; la escala en kilómetros ayuda a interpretar distancias. El explorador histórico inferior cambia variable y rango temporal. No se presentan los límites departamentales como contornos de lluvia o áreas de daño.'],
 'enso':[
'La sección separa contexto oceánico y clima regional. Los selectores cambian referencia, variable y período de visualización. El último mes de NOAA publicado se informa con su fecha; los meses ausentes no se rellenan como cero. Los gráficos de rezagos se calculan sobre la base 2015–2023.',
'Una curva con correlación alta resume covariación y no demuestra que un episodio concreto tenga una causa única. El botón de marzo de 2023 permite revisar un contexto documentado por SENAMHI. Las leyendas distinguen índice, temperatura y lluvia, y el informe conserva las restricciones por autocorrelación y multiplicidad.'],
 'proceso':[
'La línea de fases permite seleccionar un nodo y revisar la pregunta, objetivo, teoría, métodos, entradas y salidas. La galería presenta diez PNG con IDs estables; al abrir uno se amplía y permite recorrer el conjunto. Esta navegación documental no se anuncia como una nueva corrida de entrenamiento.',
'Las pestañas internas alternan figuras, resultado interactivo, script y bitácora. El visor numera líneas y resalta secciones del código, explicando qué hacen y por qué se usan. Las capturas P01 a P09 del capítulo anterior documentan cada panel; sus figuras analíticas ya fueron interpretadas individualmente.'],
 'laboratorio':[
'El laboratorio demuestra operaciones reales sobre las veinticuatro horas del último día histórico. Permite ciudad, objetivo, velocidad, pausa y avance manual. La animación revela datos ya descargados y transforma una acumulación parcial en un día completo; no finge que cada fila llegó de internet.',
'El rastro lateral anota auditoría, agregación, rezagos y cálculo de siete predicciones con el modelo guardado. Las métricas de comparación se consultan de F06 y se identifican como evaluación previa. Al terminar se guarda un SIM con CSV y se actualiza el maestro acumulado, sin alterar el Excel cerrado del RUN científico.'],
 'pronostico':[
'La sección permite elegir ciudad, objetivo y contraste entre fuentes. Las tarjetas recorren siete fechas y muestran iconos asociados al código meteorológico externo. Al seleccionar un día cambian su detalle y la evolución horaria prevista. La fecha de consulta y el origen del modelo mantienen visible la antigüedad de cada producto.',
'Las líneas y la banda del pronóstico académico se acompañan de métricas reales de prueba. La temperatura media diaria no se compara con la máxima como si fueran el mismo objetivo. El sombreado es una banda empírica cuya cobertura se informa; la interfaz no garantiza una precisión que la prueba no respalda.'],
 'anomalias':[
'Los controles filtran referencia, variable y período de calibración o posterior. Las señales térmicas usan abs(z robusto)>3 y las de lluvia un P99 propio; el texto bajo la gráfica identifica qué se detectó. La tabla de episodios permite localizar inicio, duración y pico.',
'Un episodio se puede enfocar para revisar su curva y referencia. La visualización conserva los extremos plausibles, los distingue de errores físicos y explica por qué se marcaron. No se deduce una emergencia solo por el color o por superar una línea estadística.'],
 'sismos':[
'Los filtros de referencia, radio, magnitud mínima y ventana temporal delimitan el catálogo mostrado. El mapa expone epicentros con magnitud y profundidad; la lista de eventos conserva ID, hora y estado para verificar la procedencia. Un filtro vacío significa que no hay reportes que lo cumplen, no que la zona sea segura.',
'El radio es una distancia epicentral a una de las seis referencias y no representa intensidad. La serie de conteo y el gráfico magnitud-profundidad complementan el mapa. Los textos explican que este módulo sigue actividad reportada y que El Niño no se utiliza para anunciar terremotos.'],
 'resultados':[
'La selección de referencia y variable actualiza método elegido, errores de todos los métodos y comparación observado-pronosticado. La decisión de selección procede de validación; la prueba reservada muestra si esa decisión generalizó. Las escalas y unidades acompañan cada gráfico.',
'El panel de ventaja frente a persistencia y las bandas de cobertura permiten defender resultados favorables y desfavorables. Los intervalos bootstrap se califican como exploratorios. La sección incluye hechos verificables y evidencia visual, evitando reducir el trabajo a una etiqueta automática de mejor modelo.'],
 'bitacora':[
'Los indicadores resumen registros, figuras y archivos. La búsqueda y filtros permiten revisar fase, estado y texto de decisiones. Las tablas distinguen pasos de la corrida, historial, fuentes y versiones; conservar advertencias y errores impide que un corte completo borre incidencias del desarrollo.',
'Actualizar fuentes y pronóstico realiza peticiones reales y crea un nuevo RUN. Recalcular análisis completo ejecuta también el modelado y puede tardar más. Se evita superponer procesos mediante un bloqueo. Las descargas del Excel y los reportes conservan evidencia fuera del navegador.'],
 'datos':[
'Esta es la sección destinada al dataset completo. Presenta composición, selección del tipo de registro, vista de filas, fuentes y diccionario. Se evita repetir la tabla grande en otras secciones, para que los paneles analíticos mantengan su propósito.',
'La descarga del dataset y su metadata permite a la docente reutilizarlo. La tabla se filtra por tipo para no mezclar frecuencias. Los NA estructurales se explican según fuente y no se rellenan con una imputación global. La vista paginada es una herramienta de consulta; el archivo descargado conserva todas las filas.'],
 'conclusiones':[
'Las conclusiones vinculan hallazgos con figuras y métricas, incluyendo limitaciones del pronóstico. Las evidencias F04-08, F05-02 y F08-06 se cargan con contenido gráfico verificado; se puede abrir cada imagen y relacionarla con su fase.',
'La sección explica qué información falta para modelar impactos urbanos: caudales y cuencas, exposición, vulnerabilidad y daños comprobados. Ese apartado delimita mejoras futuras y no afirma que el proyecto actual ya mida devastación de ciudades.']}
for idx,route in enumerate(['inicio','territorio','enso','proceso','laboratorio','pronostico','anomalias','sismos','resultados','bitacora','datos','conclusiones'],1):
 h('7.'+str(idx)+' '+['Inicio','Territorio','El Niño','Fases','Laboratorio','Pronóstico','Extremos','Sismos','Resultados','Bitácora','Datos','Conclusiones'][idx-1],2)
 for text in manual[route]:p(text)
 for cap in [x for x in C if re.match(r'^I'+str(idx).zfill(2)+r'-',x['id'])]:
  part=int(cap['id'].split('-')[1]);texts=[manual[route][0 if part==1 else 1]]
  if part>1:texts.append('Esta continuación conserva la misma selección de datos y permite revisar los elementos inferiores de la sección. Las explicaciones, escalas y fechas forman parte de la lectura del resultado; no deben omitirse al interpretar una captura aislada.')
  screenshot(cap,texts)

h('8 Laboratorio de procesamiento paso a paso')
p('Se ejecutó el laboratorio con temperatura de Cajamarca para comprobar también el caso cuyo modelo final es un bosque recursivo. La demostración utiliza las horas del 22 de noviembre de 2026 y conserva un identificador SIM propio. El día ya forma parte del histórico del modelo: no se vuelve a añadir a la base ni se afirma que hubo un entrenamiento nuevo. El cálculo de predecir se realiza en esta sesión sobre el objeto guardado.')
lab_explanations=[
['La etapa revela de forma progresiva las veinticuatro horas auténticas del archivo horario. El gráfico permite comprobar la forma intradiaria antes de resumirla. La última etiqueta de fecha identifica qué día se está demostrando; no corresponde a una consulta nueva de internet.', 'Mostrar filas progresivamente mejora la exposición en aula sin introducir valores simulados. El mismo conjunto se utilizará para verificar que el promedio y la suma coinciden con diario.csv.'],
['Se calculan cantidad de horas, filas incompletas, duplicados y valores fuera de rangos. El resultado observado es 24 horas, cero filas incompletas y cero duplicados. Se informa el cero como resultado real; no se fabrica un error para hacer más visible la animación.', 'El control de la demostración es una comprobación ilustrativa sobre un día. La auditoría completa del histórico y sus límites amplios se documentan en F02.'],
['La curva transforma horas en acumulado de lluvia o media parcial de temperatura. Antes de completar veinticuatro horas el resultado se identifica como parcial. Al completarlas se obtiene 16,892 °C de media y 9,50 mm de lluvia para Cajamarca en el día demostrado.', 'El programa verifica que esos dos valores coincidan con diario.csv dentro de una tolerancia numérica. Esa igualdad conecta la figura animada con la transformación utilizada en el análisis completo.'],
['Se crean predictores del día siguiente usando únicamente pasado conocido. En el caso mostrado lag1 es 16,892 °C, lag7 aproximadamente 15,083 °C y media7 aproximadamente 16,199 °C. La fila del objetivo futuro permanece ausente.', 'El desplazamiento previo a la media móvil evita que la temperatura que se intenta predecir entre en su propio predictor. Es una condición de validez, no solo una elección de visualización.'],
['La comparación consulta métricas ya calculadas por F06. Para temperatura de Cajamarca aparece bosque recursivo con MAE de validación de 0,713 °C. El panel no representa la lectura de esa tabla como un nuevo entrenamiento de cuatro modelos.', 'Separar cálculo guardado de operación actual evita confundir una animación docente con una corrida científica. El rastro indica expresamente la procedencia de esos resultados.'],
['La función predecir se ejecuta sobre el bosque guardado y devuelve siete fechas posteriores al presente local, del 1 al 7 de diciembre de 2026. El gráfico revela los valores conforme avanza la etapa y conserva el origen 22 de noviembre del modelo.', 'El sistema carga ranger cuando necesita su método de predicción. Esta comprobación cubre la serie distinta de los once modelos armónicos y verifica que las siete salidas son finitas.'],
['Se superpone la previsión externa como un producto de distinta procedencia y se interpreta el contraste. Para temperatura se usa media diaria, conservando la diferencia frente a máxima y mínima de las tarjetas.', 'El texto de señales informa cero días del proveedor sobre P99 en el corte documentado. Ese cero no se convierte en una garantía de ausencia de riesgo; la referencia no incorpora vulnerabilidad ni cuencas.'],
['Al llegar a cien por ciento se guardan el rastro CSV y las siete predicciones recalculadas en una carpeta SIM. El maestro acumulado añade la demostración y se conserva el origen del RUN científico.', 'Los campos consultas_web=FALSE y modelos_reentrenados=FALSE describen con precisión lo ejecutado. La demostración completa acredita transformación y cálculo sobre un modelo existente; la consulta real de fuentes se ejecuta desde Bitácora.']]
for i in range(1,9):
 cap=next(x for x in C if x['id']=='L'+str(i).zfill(2));screenshot(cap,lab_explanations[i-1])
h('8.1 Pruebas adicionales de interacción',2)
for cap in [x for x in C if x['id'].startswith('X')]:
 screenshot(cap,[cap['note'], 'El cambio de selección se verificó con los componentes cargados. Su objetivo es comprobar que los controles modifican una vista real y que el código y las fuentes mantienen una explicación coherente con el resultado, en lugar de limitarse a pasar entre imágenes preexistentes.'])


h('9 Publicación en GitHub y acceso web')
h('9.1 Enlaces del proyecto',2)
q=p('Repositorio: ');link(q,'1468Anghie2003 / Series_Temporales_Peru','https://github.com/1468Anghie2003/Series_Temporales_Peru')
q=p('Dashboard web previsto: ');link(q,'https://1468Anghie2003.github.io/Series_Temporales_Peru/','https://1468Anghie2003.github.io/Series_Temporales_Peru/')
p('Estado de publicación. La carpeta y el flujo se dejaron preparados localmente. Los archivos todavía deben subirse y GitHub Pages debe activarse después de la revisión de la autora. La dirección anterior es la dirección prevista del proyecto; este informe no afirma que el sitio ya esté publicado. Cuando el flujo termine correctamente se podrá abrir el mismo enlace y actualizar este estado.',boldlead='Estado de publicación.')
h('9.2 Arquitectura compatible con GitHub Pages',2)
p('GitHub Pages sirve archivos estáticos HTML, CSS y JavaScript. No ejecuta app.R ni un proceso Shiny. Para mantener acceso desde GitHub se preparó una segunda interfaz en docs con datos, cartografía, fuentes, bibliotecas y figuras exportadas. Reproduce las doce secciones y reconstruye las predicciones de los doce modelos guardados, incluyendo los árboles del bosque de Cajamarca. La versión R conserva el entrenamiento, el scraping HTML y la escritura del maestro Excel (GitHub, s.f.-a, s.f.-b; Posit, s.f.).')
tbl('Capacidades de las dos versiones del dashboard',['Función','R local','Web estática Pages'],[
 ['Ver histórico y 90 figuras','Sí','Sí, snapshot exportado.'],['Mapas y gráficos interactivos','Sí','Sí, cartografía y bibliotecas locales.'],['Predecir con modelos guardados','Sí, predecir en R','Sí, parámetros y árboles exportados.'],['Consultar clima y USGS actuales','Sí, registra respuestas en RUN','Sí, APIs desde el navegador y registro WEB.'],['Scraping HTML NOAA','Sí, rvest/xml2 y originales','Se muestra el último resultado exportado.'],['Entrenar nuevos modelos','Sí, proceso completo','Requiere ejecutar R y volver a exportar.'],['Bitácora Excel maestra','Acumulada en carpeta del proyecto','Descarga de snapshot; registro nuevo del navegador en CSV.'],['Cambiar histórico publicado','Ejecutar análisis y exportar','Subir docs actualizado al repositorio.']],[2.15,2.15,2.2],source='Diseño implementado. Un navegador público no tiene acceso de escritura al repositorio ni al Excel de la laptop.')
p('La exportación incluye coeficientes y estado AR(1), así como estructura completa de 120 árboles del bosque seleccionado. La implementación JavaScript recorre los árboles y reproduce la recursión y los predictores anteriores al objetivo. La prueba de paridad calcula quince horizontes para las doce series: la mayor diferencia fue del orden de 3,55 × 10⁻¹⁵, inferior a la tolerancia 10⁻⁶. Esa paridad acredita equivalencia de implementación; no mejora la calidad del modelo ni cambia su origen temporal.')
p('Al abrir la versión web se consultan las APIs públicas de meteorología y sismos. Las consultas de prueba desde el navegador devolvieron 48 previsiones diarias y treinta eventos recientes en la ventana de treinta días, y sus registros incluyen fecha y SHA256. La cantidad de eventos puede cambiar con el momento de consulta. Si una API falla se conserva el snapshot exportado con su fecha original. Los registros WEB pertenecen al navegador de cada visitante y no forman un repositorio central de observaciones.')
for cap in [x for x in C if x['id'].startswith('W')]:
 screenshot(cap,[cap['note'],'La prueba local usa el prefijo /Series_Temporales_Peru/ para verificar que las rutas relativas de estilos, datos, imágenes y descargas no dependan de abrir el sitio en la raíz del dominio. La publicación remota se completará cuando el repositorio reciba los archivos y GitHub Actions confirme el despliegue.'])
h('9.3 Subida posterior con Git Bash',2)
p('La guía 02_Documentacion/GUIA_GITHUB_PAGES.md contiene el procedimiento completo. Antes de publicar se revisan README.md, el informe y .gitignore para excluir ejecutables, cachés y CSV grandes sin comprimir. El dataset completo se distribuye comprimido en docs/assets/descargas, junto con su diccionario y un paquete de entradas analíticas. GitHub bloquea archivos mayores a 100 MiB en Git convencional; por ello el CSV de '+fmt(E['bytes_entrega']/1024**2,2)+' MiB no se añade directamente (GitHub, s.f.-c).')
p('Los comandos de preparación son los siguientes. Si origin ya existe, se comprueba con git remote -v y se cambia solo su URL si corresponde. Si el repositorio remoto ya tiene commits, se revisa su historia antes de sincronizar; no se utiliza push --force.')
p('cd /c/Users/HP/Desktop/SeriesTiempo\ngit init\ngit branch -M main\ngit remote add origin https://github.com/1468Anghie2003/Series_Temporales_Peru.git\ngit add README.md .gitignore .gitattributes .github docs 02_Documentacion 03_Codigo 05_Dashboard 09_Informe *.bat *.Rproj\ngit status','Code')
p('Cuando la autora decida publicar, se crea el commit y se ejecuta git push -u origin main mediante su autenticación habitual. No se incluyen contraseñas ni tokens en archivos del trabajo. Esta preparación no ejecuta esos pasos remotos ni hace públicos los datos antes de su revisión.')
h('9.4 Activación y mantenimiento de Pages',2)
p('En el repositorio, abrir Settings, luego Pages. En Build and deployment seleccionar Source = GitHub Actions. Después abrir Actions y ejecutar el flujo de publicación en main, o subir un commit que lo active. El archivo .github/workflows/pages.yml usa checkout, configure-pages, upload-pages-artifact y deploy-pages, y publica únicamente docs. La pestaña Actions debe mostrar la finalización correcta y el entorno github-pages proporciona la dirección pública.')
p('Después de un despliegue se comprueban Inicio, mapa, Pronóstico, Fases y las descargas. Para actualizar histórico o modelos se ejecuta R, se revisan los resultados y luego ACTUALIZAR_WEB.bat; finalmente se sube docs actualizado. Las consultas recientes de la página no reescriben los archivos de GitHub. Esta distinción permite demostrar actualidad meteorológica sin prometer entrenamiento o scraping HTML ejecutado en un alojamiento estático.')

h('10 Validación técnica y control de calidad')
h('10.1 Pruebas del análisis y de la aplicación',2)
tbl('Comprobaciones realizadas y evidencia',['Comprobación','Resultado','Archivo de evidencia'],[
 ['Integridad del histórico','625.536 horas y 26.064 días completos.','calidad.csv y diario.csv del RUN.'],['Ausencia de fuga en rezagos','Modificar y[t] no modifica predictores de t.','08_Pruebas/pruebas_nucleo.R'],['Integración R/Shiny','65 componentes, nueve fases y filtros alternativos.','08_Pruebas/dashboard_informe.log'],['Laboratorio R','Siete predicciones finitas y agregación coincidente; caso Cajamarca capturado.','CSV SIM y laboratorio_cajamarca_capturado.json'],['Contenido de PNG','180 imágenes revisadas; cero fondos uniformes.','verificacion_figuras_y_descargas.json'],['CSV comprimido','SHA256 idéntico al CSV completo al descomprimir.','verificacion_figuras_y_descargas.json'],['Doce rutas web','Sin panel de error en la navegación comprobada.','08_Pruebas/web_rutas.json'],['Paridad R y JavaScript','Doce modelos; error máximo menor a 1e−6.','08_Pruebas/web_paridad_modelos.json'],['APIs desde navegador','Respuestas meteorológica y sísmica con estado OK.','08_Pruebas/web_consultas_navegador.json']],[1.55,2.25,2.7],source='Pruebas sobre artefactos y consultas reales. Una prueba de interfaz no equivale a validación de riesgo urbano.')
p('La comprobación de imágenes no se limita a que exista un PNG o a que un servidor devuelva HTTP 200. Se leen píxeles y se exige variedad de color suficiente para detectar salidas de fondo uniforme. Este control permitió corregir figuras que existían en disco pero no mostraban sus gráficos. Las fuentes estáticas locales y el dispositivo ragg se usan de forma consistente para evitar que una familia tipográfica no compatible deje una salida vacía.')
p('Las pruebas de servidor revisan salidas, selección de fases, filtros y ejecución del laboratorio. Las capturas se toman después de que la pestaña correcta esté activa y sus componentes dejen de recalcularse; una navegación resaltada antes de que el servidor termine no sería evidencia suficiente. En la versión web se usa además el prefijo de repositorio y se comprueban las descargas locales.')
h('10.2 Entorno de ejecución',2)
p('El trabajo se preparó en Windows con R 4.5.3 y un equipo Intel Core i3-10110U con aproximadamente 7,8 GB de memoria. El histórico consolidado ocupa alrededor de 65,76 MB decimales; las copias por RUN y la exportación gráfica pueden consumir bastante más disco que el archivo de entrada. La frecuencia diaria reduce el costo de modelos sin muestrear años. El bosque limita su ventana y usa dos hilos para mantener una ejecución razonable.')
p('La interfaz local requiere R y paquetes de análisis y visualización. Los paquetes se comprueban antes de ejecutar. sessionInfo.txt de cada RUN registra versiones y plataforma; esto es más preciso que asumir que cualquier instalación futura produce resultados idénticos. Las rutas se calculan desde la raíz del proyecto y los procesos hijos usan un directorio temporal independiente.')
p('Se documentó una incidencia de cierre nativo de R en este entorno al finalizar algunos procesos con dependencias de cli. Las salidas deben contrastarse con los marcadores PROYECTO_COMPLETADO, resultado.json y los controles de integridad; no se convierte cualquier retorno anómalo en éxito. Un proceso que falla antes del cierre conserva su error y no publica estado completo. Las notas técnicas del entorno se incluyen para revisión y reproducción.')
h('10.3 Identidad del dataset de entrega',2)
audit=json.loads((ROOT/'08_Pruebas/verificacion_figuras_y_descargas.json').read_text(encoding='utf-8'))
p('SHA256 del CSV íntegro: '+audit['csv_sha256'],'Code')
p('La huella anterior corresponde al corte documentado. Una nueva consulta puede modificar el dataset y debe producir nueva metadata, no reutilizar esta huella como si el contenido no hubiera cambiado. La copia .gz se verificó contra esta misma secuencia de bytes. El número de filas, el diccionario y la huella permiten a la docente identificar qué versión está reutilizando.')

h('11 Discusión y limitaciones')
h('11.1 Qué demuestra el proyecto',2)
p('El proyecto demuestra un flujo completo de series de tiempo: integra un histórico extenso, valida su estructura, construye agregaciones físicamente interpretables, identifica ciclos, detecta señales, compara modelos con fechas posteriores y presenta evidencia reproducible. También demuestra adquisición actual mediante HTML y APIs, registro de versiones y una interfaz que permite explicar el tratamiento paso a paso. Esas capacidades responden a la materia incluso cuando una evaluación revela que el modelo elegido falla en un período posterior.')
p('La asociación de Niño 1+2 con temperatura es más marcada que con lluvia bajo el procedimiento usado. La heterogeneidad de lluvia y los errores de prueba muestran por qué no basta con añadir un índice oceánico o un algoritmo de aprendizaje para resolver un problema regional. El análisis debe respetar unidades, frecuencia, disponibilidad del predictor y mecanismos físicos. La rama sísmica aporta seguimiento y contexto territorial, no evidencia de causalidad oceánica.')
h('11.2 Limitaciones de datos y representatividad',2)
p('ERA5 es un producto de grilla y las seis referencias no cubren todas las cuencas o ciudades. La comparación con METAR tiene diferencias de ubicación, elevación y escala temporal. La ausencia de huecos en el archivo no elimina errores del reanálisis. El último año y el último mes son parciales. El índice oceánico se publica a frecuencia mensual y no debe actualizarse artificialmente a cada hora. El catálogo sísmico tiene tipos de magnitud y revisiones distintas; usar M≥4 reduce heterogeneidad, pero no certifica completitud.')
h('11.3 Limitaciones del pronóstico y las bandas',2)
p('La validación utiliza tres orígenes y no representa todas las temporadas; el bloque final es de solo veintiocho días. El bosque y el modelo armónico emplean ventanas diferentes por una decisión de recursos. La lluvia se modela sin una estructura explícita de ocurrencia e intensidad, y la inversión logarítmica no aplica corrección de sesgo. Las bandas tienen ancho fijo por objetivo y mezclan horizontes. Su cobertura baja en algunas referencias es una limitación observada, no una posibilidad hipotética.')
p('La actualidad de una observación METAR no actualiza por sí sola el entrenamiento ERA5. El pronóstico académico puede comenzar varios días antes del presente, por lo que su horizonte real es mayor que el número de tarjetas futuras. Las consultas del proveedor son útiles para operación, pero no han sido evaluadas aquí con el mismo diseño retrospectivo de los cuatro métodos. El ajuste experimental de temperatura no posee validación independiente y no se usa como conclusión de mejora.')
h('11.4 Límites para anticipar daños y sismos',2)
p('Para pronosticar afectación de una ciudad se necesitarían etiquetas de daños, ubicación de población y viviendas, cuencas, caudal o nivel, drenaje y vulnerabilidad. El dataset actual no contiene esos objetivos. Por tanto, el observatorio identifica condiciones y señales meteorológicas, pero no estima cuántas viviendas serán afectadas ni dónde ocurrirá un desborde. Una lluvia inferior a P99 puede ser importante en una ciudad vulnerable o tras varios días de acumulación.')
p('El catálogo USGS permite describir actividad y cercanía; no entrega un método científicamente validado para predecir el próximo terremoto a partir de clima o El Niño. La presencia de dos peligros en una misma interfaz no los vuelve causalmente dependientes. Las decisiones de protección civil requieren contrastar información con SENAMHI, IGP, ENFEN e INDECI y sus comunicados vigentes.')
h('11.5 Límites de funcionamiento y publicación',2)
p('El scraping depende de la estructura de las tablas de NOAA y puede requerir mantenimiento si cambian etiquetas o formatos. Las APIs pueden fallar, limitar consultas o modificar productos; el sistema conserva errores y snapshots. La versión Pages depende de JavaScript y de acceso a APIs para datos nuevos; la navegación histórica, cartografía y figuras se entregan como recursos locales. La publicación remota todavía requiere una subida y activación posteriores.')

h('12 Conclusiones')
conclusions=[
'La integración conserva una base meteorológica de más de once años sin muestreo y un dataset unificado de 633.851 filas con 52 campos. El principal resultado de calidad es la verificación de regularidad y completitud del corte horario; no fue necesario imputar ni eliminar observaciones plausibles. La unión heterogénea conserva procedencia y frecuencia para que la docente pueda reutilizarla con criterios claros.',
'Las seis referencias muestran diferencias territoriales suficientes para justificar modelos y umbrales propios. Cajamarca registra lluvia frecuente y un nivel térmico menor; el norte costero combina estacionalidad con episodios intensos. El máximo de 162,3 mm/día en Tumbes se preserva y se documenta con fecha, sin convertir automáticamente un extremo de reanálisis en una afirmación de daño urbano.',
'La exploración mensual muestra asociaciones de Niño 1+2 con temperatura más fuertes que con lluvia y respuestas regionales heterogéneas. El centrado mensual mejora la comparación de temporadas, pero no elimina autocorrelación, tendencias o confusión. Los resultados sostienen un análisis exploratorio y no una atribución causal de cada episodio.',
'Los métodos elegidos por validación fueron once armónicos AR(1) y un bosque recursivo para temperatura de Cajamarca. En la prueba final varias temperaturas costeras presentaron subestimación importante y no superaron la persistencia. Piura lluvia mejoró en esa ventana, pero el resultado no se generaliza a todos los objetivos. Conservar las 192 evaluaciones permite defender la decisión y sus límites.',
'Las bandas empíricas deben interpretarse con cautela: la cobertura de temperatura en Piura y Lima fue de 7,143 %, pese a construirse con un cuantil 90 de validación. El resultado demuestra que el ancho histórico no garantizó incertidumbre bien calibrada en el bloque posterior. La calibración debe evaluarse y actualizarse con un período independiente antes de un uso operativo.',
'El scraping HTML y las APIs permiten mostrar información reciente con evidencia de consulta, archivo original y SHA256. La actualización registra versiones y conserva snapshots si hay fallos. El laboratorio recalcula operaciones y siete predicciones sobre un modelo existente, mientras distingue consulta, entrenamiento y demostración.',
'El seguimiento de 4.289 sismos regionales complementa el contexto territorial con magnitud, profundidad y cercanía, pero no pronostica terremotos ni establece una relación causal con El Niño. El objetivo de anticipar daños urbanos queda delimitado como una línea futura que necesita datos de exposición, vulnerabilidad y daños observados.',
'El dashboard local y la carpeta web preparada hacen accesibles fases, resultados, código, dataset y bitácoras. La versión JavaScript reproduce los doce modelos exportados dentro de tolerancia numérica y consulta APIs recientes. El repositorio y la dirección Pages se dejan definidos; su disponibilidad pública dependerá de la subida y activación posterior por la autora.'
]
for text in conclusions:p(text)

h('13 Recomendaciones')
for text in [
'Ampliar la validación a orígenes mensuales que cubran estaciones húmedas, secas y episodios de transición. Reservar un nuevo bloque final después de definir cualquier cambio de modelo; no corregir con el bloque actual y volver a presentarlo como independiente.',
'Comparar ventanas de entrenamiento equivalentes y evaluar referencias de persistencia en cada actualización. Incorporar diagnósticos de cambio de distribución, calibración reciente y reglas de abstención cuando el modelo esté demasiado antiguo o el error observado aumente.',
'Evaluar modelos de lluvia que separen ocurrencia e intensidad y métricas de excedencias o eventos, además de MAE y RMSE. Estudiar corrección de sesgo de la transformación y bandas por horizonte, comprobando su cobertura sobre períodos nuevos.',
'Agregar observaciones de estaciones con metadatos y control de calidad cuando exista acceso sostenible. Mantener su producto separado del reanálisis hasta validar la correspondencia espacial y temporal; un METAR no debe agregarse sin más a una celda ERA5.',
'Para estudiar inundaciones, incorporar cuencas, caudales, humedad antecedente, pendientes, drenaje y un inventario georreferenciado de impactos. Definir un objetivo verificable de afectación y evaluar falsos positivos y omisiones antes de presentar una alerta de riesgo.',
'Conservar los originales, manifiestos y corridas relevantes, y distribuir copias comprimidas verificadas. Evitar duplicar grandes CSV en cada paquete público sin necesidad. Mantener las atribuciones y revisar condiciones de uso de las fuentes antes de una redistribución posterior.',
'Publicar la carpeta docs con el flujo preparado y comprobar los enlaces después del despliegue. Ejecutar el scraping y entrenamiento en R local o en un servicio capaz de alojar Shiny si se necesita trabajo de servidor compartido. Las bitácoras del navegador no reemplazan un almacenamiento central.',
'En la defensa, comenzar con objetivo y unidad del dataset, mostrar una transformación verificable del laboratorio y luego una evaluación favorable y una desfavorable. Explicar el origen de cada previsión y cerrar con qué información falta para modelar impactos reales.'
]:p(text)

h('Referencias')
refs=[
'American Psychological Association. (2025). Student paper setup guide. https://apastyle.apa.org/instructional-aids/student-paper-setup-guide.pdf',
'Cleveland, R. B., Cleveland, W. S., McRae, J. E., & Terpenning, I. (1990). STL: A seasonal-trend decomposition procedure based on loess. Journal of Official Statistics, 6(1), 3–73. https://stat.ethz.ch/R-manual/R-devel/library/stats/html/stl.html',
'geoBoundaries. (s.f.). gbOpen Peru administrative boundaries ADM1 [Conjunto de datos]. https://www.geoboundaries.org/api/current/gbOpen/PER/ADM1/',
'GitHub. (s.f.-a). What is GitHub Pages? GitHub Docs. https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages',
'GitHub. (s.f.-b). Using custom workflows with GitHub Pages. GitHub Docs. https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages',
'GitHub. (s.f.-c). About large files on GitHub. GitHub Docs. https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github',
'Hyndman, R. J., & Athanasopoulos, G. (2021). Forecasting: Principles and practice (3.ª ed.). OTexts. https://otexts.com/fpp3/',
'Leaflet. (s.f.). Leaflet documentation. https://leafletjs.com/reference.html',
'Natural Earth. (s.f.). Terms of use. https://www.naturalearthdata.com/about/terms-of-use/',
'NOAA National Weather Service. (s.f.). Current weather observations [Reportes HTML aeroportuarios]. Recuperado el 30 de noviembre de 2026, de https://tgftp.nws.noaa.gov/weather/current/',
'NOAA Physical Sciences Laboratory. (s.f.). Niño 1+2 SST anomalies [Conjunto de datos mensual]. Recuperado el 30 de noviembre de 2026, de https://psl.noaa.gov/data/correlation/nina1.anom.data',
'Open-Meteo. (s.f.-a). Historical weather API [Documentación y datos ERA5]. https://open-meteo.com/en/docs/historical-weather-api',
'Open-Meteo. (s.f.-b). Weather forecast API. https://open-meteo.com/en/docs',
'Plotly Technologies Inc. (s.f.). Plotly JavaScript open source graphing library. https://plotly.com/javascript/',
'Posit. (s.f.). Deploying Shiny applications. https://shiny.posit.co/r/deploy.html',
'R Core Team. (2026). R: A language and environment for statistical computing (Versión 4.5.3) [Software]. R Foundation for Statistical Computing. https://www.r-project.org/',
'Servicio Nacional de Meteorología e Hidrología del Perú. (2023). Boletín climático nacional marzo 2023. https://www.gob.pe/institucion/senamhi/informes-publicaciones/4112500-boletin-climatico-nacional-marzo-2023',
'Universidad Mayor de San Andrés. (s.f.). Escudo institucional [Imagen]. https://umsa.bo/documents/20142/16162541/ESCUDO+AZUL.png',
'U.S. Geological Survey. (s.f.-a). Can you predict earthquakes? https://www.usgs.gov/faqs/can-you-predict-earthquakes',
'U.S. Geological Survey. (s.f.-b). Is there earthquake weather? https://www.usgs.gov/faqs/there-earthquake-weather',
'U.S. Geological Survey. (s.f.-c). FDSN event web service [Documentación del catálogo]. https://earthquake.usgs.gov/fdsnws/event/1/',
'Wright, M. N., & Ziegler, A. (2017). ranger: A fast implementation of random forests for high dimensional data in C++ and R. Journal of Statistical Software, 77(1), 1–17. https://doi.org/10.18637/jss.v077.i01'
]
for ref in refs:p(ref,'Reference')

h('Anexo A Estructura de carpetas y archivos de entrega')
tbl('Ubicación y uso de los componentes del proyecto',['Ruta','Contenido y función'],[
 ['01_Datos/Originales','Descargas originales, manifiestos y extensiones anuales USGS.'],['01_Datos/Preparados','Histórico horario consolidado, índice mensual y catálogos preparados.'],['02_Documentacion','Diccionario, fuentes, decisiones, notas de entorno y guía GitHub Pages.'],['03_Codigo','Configuración, utilidades, ejecución, nueve fases y exportación de datos web.'],['04_Resultados/ejecuciones','Una carpeta por RUN con originales consultados, métricas, imágenes, estado y código de esa versión.'],['04_Resultados/demostraciones','Una carpeta SIM por laboratorio, con rastro y pronósticos recalculados.'],['05_Dashboard','app.R, vistas, coordinador, módulos y recursos visuales locales.'],['06_Bitacoras','Maestro acumulado y registros históricos CSV.'],['07_Entrega','Dataset_Completo_Peru.csv y metadata para la docente.'],['08_Pruebas','Pruebas significativas, comprobaciones de imágenes, paridad y consultas web.'],['09_Informe','Documento Word, generador, capturas, recursos y figuras de impresión.'],['docs','Página HTML/CSS/JavaScript y recursos para GitHub Pages.'],['Herramientas','R portátil y utilidades locales; no se incluyen en Git convencional.'],['Archivos .bat','Inicio, detención, ejecución, actualización reciente y exportación web.']],[2.25,4.25])
p('Para entregar el trabajo se conserva la estructura relativa desde SeriesTiempo. La carpeta completa contiene datos y resultados locales que .gitignore excluye de Git por tamaño o por ser artefactos de ejecución. El repositorio incluye código, documentación, informe y docs; el paquete de descarga de entradas permite recuperar datos y estado necesarios. No se eliminan modelos referenciados por el último estado, aunque pertenezcan a un RUN anterior.')
h('A.1 Archivos prioritarios para la docente',2)
p('Para revisar sin ejecutar: comenzar por este Word, el dataset completo de 07_Entrega, el diccionario y 06_Bitacoras/Bitacora_Maestra.xlsx. Para ver la interfaz: ABRIR_DASHBOARD.bat en una copia completa local o la dirección Pages después de publicarse. Para seguir el análisis: ejecutar_proyecto.R, config.R, los nueve scripts de fases y las imágenes cuyos IDs aparecen en cada leyenda.')
p('El archivo Dataset_Completo_Peru_metadata.json conserva filas, huella, versión y advertencia de frecuencias. El CSV comprimido es útil para transportar el conjunto sin reducirlo. Entradas_Analisis.zip mantiene rutas relativas de entradas y resultados y puede extraerse desde la raíz de una copia del repositorio para recuperar el estado local. Las fuentes originales adicionales permanecen en la entrega completa.')

h('Anexo B Reproducción local y actualización')
h('B.1 Apertura sin recalcular modelos',2)
p('Mantener la carpeta en una ruta con permisos de escritura. Si se utiliza la entrega completa con R portátil, abrir ABRIR_DASHBOARD.bat y esperar el inicio de http://127.0.0.1:7463/. El servidor lee el último estado completo. El archivo de apertura puede iniciar una consulta reciente automática; la navegación histórica sigue disponible mientras esa consulta conserva un RUN distinto. Si ya existe el servidor del proyecto se reutiliza el puerto.')
p('En otra instalación se requiere R compatible y ejecutar 03_Codigo/instalar_dependencias.R desde la raíz. También puede abrirse PeruTemporal.Rproj en RStudio, revisar el directorio de trabajo y ejecutar shiny::runApp("05_Dashboard", host="127.0.0.1", port=7463). Los .bat buscan el R portátil y una ruta de respaldo; si la versión instalada está en otra ruta, ajustar R_EXEC o utilizar RStudio. Los datos y las rutas relativas no deben separarse del código.')
h('B.2 Análisis completo',2)
p('EJECUTAR_ANALISIS.bat llama a ejecutar_proyecto.R sin --actualizar. El programa comprueba paquetes y crea un bloqueo. Lee todas las horas, audita, agrega, explora, calibra referencias y ajusta modelos en los cortes temporales. Después consulta fuentes, actualiza sismos y cierra con dataset y Excel. No abrir varios entrenamientos simultáneos. Para saber si terminó se revisan resultado.json, progreso y el marcador PROYECTO_COMPLETADO, además de los errores registrados.')
h('B.3 Actualización reciente',2)
p('ACTUALIZAR_EN_VIVO.bat o el botón de Bitácora ejecutan --actualizar. Reutilizan los modelos existentes, consultan HTML y APIs, recalculan pronósticos desde su origen y crean un nuevo dataset final. No hacen crecer ERA5 con lecturas instantáneas de aeropuerto. El acumulador conserva reportes por ICAO y fecha de observación; una nueva consulta del mismo reporte no crea observaciones duplicadas en ese historial.')
h('B.4 Exportación web',2)
p('Tras revisar una nueva ejecución, ACTUALIZAR_WEB.bat utiliza preparar_web.R. Exporta datos y parámetros, copia las noventa figuras y actualiza descargas. Los archivos HTML, CSS, JavaScript, fuentes y cartografía ya están dentro de docs. La actualización de histórico público requiere subir los cambios de esa carpeta; las consultas del navegador solo cambian su vista y su bitácora local.')
h('B.5 Revisión de problemas frecuentes',2)
tbl('Diagnóstico de incidencias y acción',['Síntoma','Comprobación','Acción'],[
 ['La página local no abre','Puerto y servidor.log / servidor_error.log.','Esperar el inicio; revisar R_EXEC y dependencias antes de iniciar otro servidor.'],['No hay datos recientes','Fechas y estado de fuentes.','Comprobar internet; conservar el snapshot sin cambiar su fecha.'],['Un gráfico parece vacío','Archivo PNG y auditoría de píxeles.','Revisar fuente estática, ragg y estructura del objeto; no aceptar solo HTTP 200.'],['La figura interactiva tarda','Pestaña activa y estado de cálculo.','Esperar a que termine; no confundir el resaltado de navegación con el componente cargado.'],['Excel no se actualiza','Libro abierto por otro programa.','Cerrar el archivo y repetir la exportación; el CSV de evidencia permanece.'],['Hay bloqueo de ejecución','Proceso de análisis activo.','No retirar el bloqueo mientras el proceso exista; revisar una interrupción antes de limpiar.'],['Pages da 404','Estado de Actions y Settings → Pages.','Subir docs y activar Source GitHub Actions; revisar nombre exacto del repositorio.'],['Git rechaza un archivo','Tamaño y .gitignore.','Usar la copia comprimida o un Release; no forzar la subida del CSV de más de 100 MiB.']],[1.6,2.0,2.9])

h('Anexo C Bitácoras fuentes y versiones')
tbl('Consultas preservadas del corte documentado',['Tipo','Estado','HTTP','Segundos','Recurso'],[[x['tipo'],x['estado'],x['http'],x['segundos'],Path(x['archivo']).name] for x in E['fuentes']],[2.05,.65,.55,.9,2.35],source='Las URLs completas y SHA256 se conservan en fuentes.csv y el maestro; no se pierden parámetros al resumir esta tabla.')
tbl('Historial de ejecuciones de análisis',['RUN','Modo','Estado','Versión'],[[x['run_id'],x.get('modo',''),x['estado'],x['version']] for x in E['historial']],[3.2,.9,1.45,.95],source='Historial disponible al congelar la evidencia del informe. Las pruebas y laboratorios posteriores tienen sus propios registros.')
p('El historial conserva errores de desarrollo, incluido un control de continuidad que detuvo una primera corrida y problemas de convergencia o de integración documentados en sus versiones. Esas incidencias no se presentan como análisis completos. La versión visible combina resultados válidos anteriores y consultas actuales; cada fila mantiene su identidad original para que la reproducibilidad no dependa de una narración retrospectiva.')
# Inventario del Excel maestro directamente desde su paquete XML.
from zipfile import ZipFile
from xml.etree import ElementTree as ET
with ZipFile(ROOT/'06_Bitacoras/Bitacora_Maestra.xlsx') as z:
 wb=ET.fromstring(z.read('xl/workbook.xml'));ns={'m':'http://schemas.openxmlformats.org/spreadsheetml/2006/main'}
 sheet_names=[x.attrib['name'] for x in wb.findall('m:sheets/m:sheet',ns)]
tbl('Hojas presentes en la bitácora maestra',['N.º','Hoja'],[[i+1,x] for i,x in enumerate(sheet_names)],[.8,5.7],source='Lectura del archivo 06_Bitacoras/Bitacora_Maestra.xlsx tras registrar los laboratorios de comprobación.',digits=0)
p('Las hojas emplean colores de pestaña, encabezados, filtros y paneles inmovilizados. El color ayuda a localizar fases y tipos de evidencia, pero el significado depende de columnas y estados explícitos. La hoja de laboratorios diferencia consultas_web, modelos_reentrenados y predicciones_recalculadas para que una demostración no se confunda con una actualización o un nuevo ajuste.')

h('Anexo D Registro íntegro de métricas')
p('La tabla siguiente contiene las 192 evaluaciones de validación y prueba. La variable T corresponde a temperatura en °C y P a precipitación en mm/día. Los métodos abreviados son P7 = Persistencia_7d, E365 = Estacional_365d, HAR1 = Armonicos_AR1 y BR = Bosque_recursivo. V designa validación y Pr prueba. El origen es el último día disponible para el ajuste, no la primera fecha predicha. sMAPE está en porcentaje y sesgo = predicho−real.')
short={'Persistencia_7d':'P7','Estacional_365d':'E365','Armonicos_AR1':'HAR1','Bosque_recursivo':'BR'}
tbl('Las 192 evaluaciones temporales',['Referencia','Obj.','Método uso','Origen','MAE','RMSE','sMAPE','Sesgo'],[[x['ubicacion'],'T' if x['variable']=='temperatura' else 'P',short[x['metodo']]+' '+('V' if x['particion']=='validacion' else 'Pr'),x['origen'],x['MAE'],x['RMSE'],x['sMAPE'],x['sesgo']] for x in E['metricas']],[1.0,.4,.85,1.0,.75,.8,.85,.85],source='metricas.csv. Las predicciones individuales de los 5.376 objetivos se conservan en predicciones_validacion.csv, con fecha y horizonte.')

h('Anexo E Correspondencia de figuras código y páginas')
p('La columna editorial identifica la figura dentro de este informe y el ID conecta el documento con la interfaz y el código. Los IDs F01–F09 remiten a PNG analíticos; P, I, L, X y W son capturas documentales. Las páginas se calculan mediante campos PAGEREF de Word y deben actualizarse junto con los índices tras cualquier edición.')
# Se copia la lista antes de generar la tabla para no alterar los IDs.
fig_rows=[]
for f in figures:
 ident=f['id']
 if ident.startswith('F'):
  ph=next(x for x in PH if x['fase']==ident[:3]);resource=Path(ph['script']).name
 else:resource='Capturas/'+ident+'.png'
 fig_rows.append([f['numero'],ident,resource,('PAGEREF',f['marcador'])])
tbl('Trazabilidad de todas las figuras del informe',['Figura','ID','Código o captura','Página'],fig_rows,[.7,.85,4.15,.8],source='Los números editoriales y referencias de página son campos actualizables; los IDs de archivo permanecen estables.',digits=0)

h('Anexo F Parámetros y procedencia de los modelos')
tbl('Parámetros observados en modelos guardados',['Objetivo','Método','AR1','Var. residual','N bosque'],[[x['clave'],short[x['metodo']],x['ar1'],x['sigma2'],x['n_bosque']] for x in E['parametros']],[2.2,1.0,1.0,1.3,1.0],source='Lectura de modelos.rds indicado por el último estado. Los doce objetos tienen historia hasta el 22 de noviembre de 2026; N bosque es número de filas completas tras rezagos.')
p('Los objetos finales conservan 4.344 días de historia por objetivo para reconstruir fechas y predictores. El bosque ajustado utiliza 1.812 filas completas de su ventana máxima de 1.826 días; pierde las primeras catorce por rezagos. Los once modelos armónicos guardados reportan convergencia cero. La exportación web conserva parámetros, nodos y comprobación de quince horizontes para mantener equivalencia numérica.')
p('RUN de presentación y consultas: '+E['meta']['run_id']+'\nEstado: '+E['meta']['estado']+'\nModelos: '+E['modelos_path']+'\nVersión de código declarada en el estado: '+E['version'],'Small text')

h('Anexo G Guía para lectura y defensa del trabajo')
p('Para una revisión únicamente documental se recomienda comenzar por el objetivo general, la composición del dataset y la auditoría. Después, las figuras F03 explican el régimen regional; F04 y F05 conectan estacionalidad con referencia y anomalía; F06 muestra el diseño de evaluación y sus errores. F07 documenta adquisición actual, F08 delimita seguimiento sísmico y F09 cierra la trazabilidad. Los resultados integrados reúnen los valores que sostienen las conclusiones.')
p('Para una demostración breve en aula: abrir Inicio y explicar el objetivo; usar el mapa con leyenda para ubicar la referencia; ejecutar el laboratorio hasta la agregación y verificar sus valores; mostrar el método seleccionado y una curva de prueba; abrir Pronóstico para distinguir proveedor y modelo académico; terminar en Bitácora y Datos. Una segunda demostración puede cambiar a Cajamarca para enseñar el bosque recursivo. La animación se puede pausar o desactivar si el equipo necesita reducir carga.')
p('Las preguntas centrales de la defensa deben responderse con evidencia: qué representa una fila, por qué se usa media o suma, qué fechas entrenaron el modelo, cuándo se eligió el ganador, cuánto error tuvo después, qué significa una anomalía y por qué no se predicen terremotos con El Niño. El dataset completo, las tablas y los IDs permiten responder sin depender de que internet funcione durante la exposición.')
p('El documento es editable y conserva índices, leyendas y páginas automáticas. Después de modificar títulos, imágenes o tablas, actualizar todos los campos y revisar los saltos de página. Los enlaces de repositorio y dashboard se encuentran en el capítulo 9; el estado de publicación se debe cambiar solo después de confirmar el despliegue de GitHub Pages.')

# Integridad estructural antes de guardar.
assert len(N)==90 and len(E['figuras'])==90
assert all((ROOT/'09_Informe/Figuras_Impresion/figuras'/x['fase']/(x['figura']+'.png')).exists() for x in E['figuras'])
assert len([x for x in figures if x['id'].startswith('F')])==90
D.save(OUT)
manifest={'documento':str(OUT),'run':E['meta']['run_id'],'figuras_analiticas':90,'capturas':len(C),'figuras_totales':len(figures),'tablas':len(tables),'figuras':figures,'registro_tablas':tables,'palabras_aproximadas':sum(len(x.text.split()) for x in D.paragraphs)}
(ROOT/'09_Informe/Recursos/manifiesto_documento.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf-8')
print('INFORME_CREADO',OUT,'FIGURAS',len(figures),'TABLAS',len(tables),'PALABRAS',manifest['palabras_aproximadas'])
