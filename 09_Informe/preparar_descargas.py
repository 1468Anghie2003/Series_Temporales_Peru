from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import json
r=Path(__file__).resolve().parents[1]
e=json.loads((r/'09_Informe/Recursos/evidencia_informe.json').read_text(encoding='utf-8'))
d=r/'docs/assets/descargas'
with ZipFile(d/'Entradas_Analisis.zip','w',ZIP_DEFLATED,compresslevel=6) as z:
 for p in [r/'01_Datos/Preparados/peru_clima_horario_2015_2026.csv',r/'01_Datos/Preparados/nino12_mensual_1948_2026.csv',r/'01_Datos/Preparados/sismos_usgs_2015_actual.csv']:
  if p.exists(): z.write(p,'01_Datos/Preparados/'+p.name)
 for p in (r/e['meta']['directorio']).glob('*.csv'): z.write(p,'Resultados/'+p.name)
with ZipFile(d/'HTML_NOAA.zip','w',ZIP_DEFLATED) as z:
 for p in (r/e['meta']['directorio']).rglob('*.html'):z.write(p,p.relative_to(r/e['meta']['directorio']))
print('DESCARGAS_COMPLETAS')
