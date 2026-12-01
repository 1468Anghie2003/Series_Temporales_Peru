from pathlib import Path
from PIL import Image
import json,csv,gzip,hashlib,zipfile
r=Path(__file__).resolve().parents[1]
e=json.loads((r/'09_Informe/Recursos/evidencia_informe.json').read_text(encoding='utf-8'))
a=[]
for f in e['figuras']:
 for scope,p in [('dashboard',r/f['archivo']),('informe',r/'09_Informe/Figuras_Impresion/figuras'/f['fase']/(f['figura']+'.png'))]:
  im=Image.open(p).convert('RGB'); small=im.resize((120,80)); levels=len(set(small.getdata()));a.append(dict(id=f['figura'],scope=scope,width=im.width,height=im.height,colors=levels,ok=levels>40,bytes=p.stat().st_size))
assert len(a)==180 and all(x['ok'] for x in a)
# Se corrige la definición temporal compartida sin cambiar los valores del dataset.
p=r/'02_Documentacion/diccionario_datos.csv'
rows=list(csv.DictReader(p.open(encoding='utf-8-sig',newline='')))
for z in rows:
 if z['campo']=='fecha':z['descripcion']='Fecha de validez diaria, del evento o etiqueta del mes según tipo_registro; el índice mensual usa el primer día como etiqueta, no una observación diaria.'
with p.open('w',encoding='utf-8-sig',newline='') as out:
 w=csv.DictWriter(out,fieldnames=rows[0].keys());w.writeheader();w.writerows(rows)
import shutil
shutil.copy2(p,r/'docs/assets/descargas/Diccionario_Dataset_Completo.csv')
# Paquete reproducible sin ejecutables ni corridas redundantes.
files=[r/'01_Datos/Preparados'/x for x in ['peru_clima_horario_2015_2026.csv','nino12_mensual_noaa_1948_2026.csv','peru_clima_reciente_snapshot.csv','sismos_usgs_2015_actual.csv']]
files+=list((r/'01_Datos/Originales/Extension_V2').glob('*.csv'))
files+=list((r/e['meta']['directorio']).glob('*.csv'))
files+=[r/e['meta']['estado'],r/e['modelos_path'],r/'04_Resultados/ultima_ejecucion.json']
files+=list((r/'06_Bitacoras').glob('*.csv'))
files+=[r/'06_Bitacoras/Bitacora_Maestra.xlsx']
with zipfile.ZipFile(r/'docs/assets/descargas/Entradas_Analisis.zip','w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
 for p in dict.fromkeys(files):
  assert p.exists(),p
  z.write(p,p.relative_to(r))
with gzip.open(r/'docs/assets/descargas/Dataset_Completo_Peru.csv.gz','rb') as z:
 gzsha=hashlib.file_digest(z,'sha256').hexdigest()
with (r/'07_Entrega/Dataset_Completo_Peru.csv').open('rb') as z:csvsha=hashlib.file_digest(z,'sha256').hexdigest()
assert gzsha==csvsha
result={'run':e['meta']['run_id'],'png_count':len(a),'blank_images':sum(not x['ok'] for x in a),'csv_sha256':csvsha,'gzip_identico':True,'figures':a}
(r/'08_Pruebas/verificacion_figuras_y_descargas.json').write_text(json.dumps(result,indent=2),encoding='utf-8')
print('VERIFICACION_FINAL_OK',len(a),csvsha)
