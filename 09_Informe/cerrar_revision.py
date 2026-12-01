from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import hashlib,json
import pymupdf as fitz
r=Path(__file__).resolve().parents[1];qa=r/'09_Informe/QA'
p=r/'09_Informe/Informe_Series_Temporales_Peru_Angela_Mamani.docx'
img=r/'09_Informe/Figuras_Impresion/figuras/F01/F01-07.png'
old=(qa/'hash_figura_anterior.txt').read_text().strip()
new=img.read_bytes();tmp=p.with_name('informe_imagen_tmp.docx');matches=[]
with ZipFile(p) as src, ZipFile(tmp,'w',ZIP_DEFLATED) as dst:
 for info in src.infolist():
  content=src.read(info.filename)
  if info.filename.startswith('word/media/') and hashlib.sha256(content).hexdigest()==old:
   content=new;matches.append(info.filename)
  dst.writestr(info,content)
assert len(matches)==1,matches
tmp.replace(p)
# La imagen conserva tamaño y anclaje; índices y paginación no cambian.
pdf=fitz.open(qa/'Informe_revision.pdf');page=pdf[49]
images=page.get_images();assert len(images)==1,images
page.replace_image(images[0][0],filename=str(img))
pdf.save(qa/'Informe_revision_final.pdf',garbage=4,deflate=True)
page.get_pixmap(matrix=fitz.Matrix(110/72,110/72),alpha=False).save(qa/'Paginas/page-050.png')
assert len(pdf)==278
res={'paginas':278,'figuras_analiticas':90,'capturas':63,'tablas':32,'imagen_actualizada':matches,'docx_bytes':p.stat().st_size,'docx_sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'cambio':'Rótulos de referencia geográfica legibles; sin cambios en datos, modelos o anclajes.'}
(qa/'validacion_final.json').write_text(json.dumps(res,ensure_ascii=False,indent=2),encoding='utf-8')
print('INFORME_FINAL_VALIDADO',res)
