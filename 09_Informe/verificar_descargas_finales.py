from pathlib import Path
import gzip,hashlib,zipfile,json
r=Path(__file__).resolve().parents[1]
d=r/'docs/assets/descargas'
with gzip.open(d/'Dataset_Completo_Peru.csv.gz','rb') as f:a=hashlib.file_digest(f,'sha256').hexdigest()
with (r/'07_Entrega/Dataset_Completo_Peru.csv').open('rb') as f:b=hashlib.file_digest(f,'sha256').hexdigest()
assert a==b
with zipfile.ZipFile(d/'Entradas_Analisis.zip') as z:
 names=z.namelist();bad=z.testzip();assert bad is None
 for n in ['01_Datos/Preparados/peru_clima_horario_2015_2026.csv','01_Datos/Preparados/nino12_mensual_noaa_1948_2026.csv','04_Resultados/ultima_ejecucion.json']:
  assert n in names,n
 meta=json.loads(z.read('04_Resultados/ultima_ejecucion.json'));assert meta['estado'] in names
with zipfile.ZipFile(d/'HTML_NOAA.zip') as z:assert len([n for n in z.namelist() if n.endswith('.html')])==6
res={'gzip_identico':True,'sha256':a,'zip_crc':True,'archivos_zip':len(names),'seis_html':True}
(r/'08_Pruebas/verificacion_descargas_finales.json').write_text(json.dumps(res,indent=2),encoding='utf-8')
print('DESCARGAS_VALIDADAS',res)
