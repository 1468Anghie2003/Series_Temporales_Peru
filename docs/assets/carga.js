/* Carga comprimida del dataset completo; no elimina registros. */
(async function(){'use strict';
const app=document.getElementById('app');
const show=t=>{if(app)app.textContent=t;};
try{
show('Cargando las series de tiempo y sus resultados…');
let data;
if(typeof DecompressionStream==='function'){
const controller=new AbortController();const timeout=setTimeout(()=>controller.abort(),90000);
try{const response=await fetch('assets/datos.json.gz',{signal:controller.signal});if(!response.ok)throw new Error('Datos: HTTP '+response.status);const packed=await response.blob();show('Preparando gráficos, mapas y pronósticos…');const magic=new Uint8Array(await packed.slice(0,2).arrayBuffer());const text=magic[0]===31&&magic[1]===139?await new Response(packed.stream().pipeThrough(new DecompressionStream('gzip'))).text():await packed.text();data=JSON.parse(text);}finally{clearTimeout(timeout);}
}else{const response=await fetch('assets/datos.json');if(!response.ok)throw new Error('Datos: HTTP '+response.status);data=await response.json();}
window.PERU_DATA=data;
await new Promise((resolve,reject)=>{const script=document.createElement('script');script.src='assets/app.js?v=2';script.onload=resolve;script.onerror=()=>reject(new Error('No se pudo descargar la aplicación'));document.head.appendChild(script);});
}catch(error){if(app){app.innerHTML='<section class="panel-card"><h2>No se completó la carga</h2><p>Revisa tu conexión y vuelve a intentarlo. El dataset y el informe también se pueden descargar desde el repositorio.</p><button id="retry-load" class="utility-btn">Volver a cargar</button><p><a href="https://github.com/1468Anghie2003/Series_Temporales_Peru">Abrir repositorio</a></p></section>';document.getElementById('retry-load').onclick=()=>location.reload();}console.error('Carga del dashboard:',error);}
})();
