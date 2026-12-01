from pathlib import Path
import json,re,math
import pymupdf as fitz
from PIL import Image,ImageDraw,ImageFont
r=Path(__file__).resolve().parent
q=r/'QA';pdf=q/'Informe_revision.pdf';d=fitz.open(pdf)
out=q/'Paginas';out.mkdir(exist_ok=True)
rows=[];all_text=[]
for i,page in enumerate(d):
 text=page.get_text();all_text.append(text)
 pix=page.get_pixmap(matrix=fitz.Matrix(110/72,110/72),alpha=False);pix.save(out/f'page-{i+1:03d}.png')
 blocks=page.get_text('blocks');bad=[]
 for b in blocks:
  if b[1]>64 and b[3]<740 and (b[0]<65 or b[2]>547):bad.append([round(x,1) for x in b[:4]])
 rows.append({'pagina':i+1,'palabras':len(text.split()),'imagenes':len(page.get_images()),'margen_fuera':bad,'errores_campos':bool(re.search(r'Error!|¡Error!|Marcador no definido|Reference source not found|Error de marcador',text,re.I)),'texto':text})
contact=q/'Contactos';contact.mkdir(exist_ok=True)
font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',16)
for start in range(0,len(rows),12):
 sheet=Image.new('RGB',(1200,1740),'#dddddd');draw=ImageDraw.Draw(sheet)
 for k,ix in enumerate(range(start,min(start+12,len(rows)))):
  im=Image.open(out/f'page-{ix+1:03d}.png');im.thumbnail((380,540));x=(k%3)*400+10;y=(k//3)*435+25
  im.thumbnail((380,400));sheet.paste(im,(x+(380-im.width)//2,y));draw.text((x+10,y-20),f'Página {ix+1}',font=font,fill='black')
 sheet.save(contact/f'contacto-{start+1:03d}.jpg',quality=90)
text='\n'.join(all_text)
result={'paginas':len(d),'paginas_con_errores':[x['pagina'] for x in rows if x['errores_campos']],'paginas_breves':[x['pagina'] for x in rows if x['palabras']<35 and x['pagina']>1],'margenes_revisar':[x['pagina'] for x in rows if x['margen_fuera']],'figuras_F_presentes':len(set(re.findall(r'F0[1-9]-\d{2}',text))),'enlace_repositorio':'https://github.com/1468Anghie2003/Series_Temporales_Peru' in text.replace('\n',''),'enlace_dashboard':'https://1468Anghie2003.github.io/Series_Temporales_Peru/' in text.replace('\n',''),'paginas_detalle':rows}
(q/'auditoria_paginas.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
(q/'texto_renderizado.txt').write_text(text,encoding='utf-8')
print(json.dumps({k:v for k,v in result.items() if k!='paginas_detalle'},ensure_ascii=False))
