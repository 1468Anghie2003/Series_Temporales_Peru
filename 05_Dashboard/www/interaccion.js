/* Local interaction. No trackers, remote icon fonts or tile keys. */
(function(){
'use strict';
var ready=false,figureList=[],figureIndex=0;
function send(name,value){if(window.Shiny)Shiny.setInputValue(name,value,{priority:'event'});}
function readPref(key,fallback){try{return localStorage.getItem(key)||fallback;}catch(e){return fallback;}}
function savePref(key,value){try{localStorage.setItem(key,value);}catch(e){}}
function setTheme(theme){document.body.dataset.theme=theme;var b=document.getElementById('theme-toggle');if(b)b.textContent=theme==='dark'?'Tema claro':'Tema oscuro';savePref('peru-theme-v2_2',theme);window.dispatchEvent(new Event('resize'));}
function setMotion(on){document.body.classList.toggle('motion-off',!on);var b=document.getElementById('motion-toggle');if(b)b.textContent=on?'Animación activa':'Animación pausada';savePref('peru-motion',on?'on':'off');}
function activateNav(value){document.querySelectorAll('.nav-item').forEach(function(b){b.classList.toggle('active',b.dataset.nav===value);});var a=document.querySelector('.nav-item.active');if(a)a.scrollIntoView({block:'nearest',inline:'nearest',behavior:'smooth'});requestAnimationFrame(function(){window.dispatchEvent(new Event('resize'));});setTimeout(function(){['map_climate','map_seismic'].forEach(function(id){try{var w=HTMLWidgets.find('#'+id);if(w&&w.getMap)w.getMap().invalidateSize();}catch(e){}});},180);}
function install(){if(!window.Shiny||ready)return;ready=true;Shiny.addCustomMessageHandler('navigate',function(value){activateNav(value);window.scrollTo({top:0,behavior:document.body.classList.contains('motion-off')?'auto':'smooth'});});Shiny.addCustomMessageHandler('lab-scroll',function(message){var t=document.querySelector('.lab-trace');if(t)t.scrollTop=t.scrollHeight;});}
function figureShow(i){if(!figureList.length)return;figureIndex=(i+figureList.length)%figureList.length;var f=figureList[figureIndex],dlg=document.getElementById('figure-dialog');document.getElementById('dialog-image').src=f.src;document.getElementById('dialog-image').alt=f.title;document.getElementById('dialog-title').textContent=f.title;document.getElementById('dialog-caption').textContent=f.caption;document.getElementById('dialog-count').textContent=(figureIndex+1)+' / '+figureList.length;if(!dlg.open)dlg.showModal();}
document.addEventListener('click',function(e){
var t=e.target.closest('.go-nav');if(t){e.preventDefault();send('navigate',t.dataset.nav);activateNav(t.dataset.nav);return;}
t=e.target.closest('[data-phase]');if(t){send('choose_phase',t.dataset.phase);return;}
t=e.target.closest('[data-section]');if(t){send('code_section',Number(t.dataset.section));return;}
t=e.target.closest('[data-day]');if(t){send('forecast_day',t.dataset.day);return;}
t=e.target.closest('[data-episode-start]');if(t){send('episode_focus',{start:t.dataset.episodeStart,end:t.dataset.episodeEnd,nonce:Date.now()});return;}
t=e.target.closest('[data-figure-src]');if(t){var group=t.closest('.gallery,.evidence-strip')||t.parentElement;var items=Array.from(group.querySelectorAll('[data-figure-src]'));figureList=items.map(function(el){return{src:el.dataset.figureSrc,title:el.dataset.figureTitle||'',caption:el.dataset.figureCaption||''};});figureShow(items.indexOf(t));return;}
t=e.target.closest('[data-copy-source]');if(t){var code=document.querySelector('.source-code');if(code&&navigator.clipboard){var lines=Array.from(code.querySelectorAll('.code-text')).map(function(el){return el.textContent;}).join('\n');navigator.clipboard.writeText(lines).then(function(){t.textContent='Copiado';setTimeout(function(){t.textContent='Copiar código';},1600);});}return;}
if(e.target.closest('.close-dialog')){document.getElementById('figure-dialog').close();return;}
if(e.target.closest('#figure-prev')){figureShow(figureIndex-1);return;}
if(e.target.closest('#figure-next')){figureShow(figureIndex+1);return;}
if(e.target.closest('#theme-toggle')){setTheme(document.body.dataset.theme==='dark'?'light':'dark');return;}
if(e.target.closest('#motion-toggle')){setMotion(document.body.classList.contains('motion-off'));return;}
if(e.target.id==='figure-dialog')e.target.close();
});
document.addEventListener('keydown',function(e){var d=document.getElementById('figure-dialog');if(d&&d.open){if(e.key==='ArrowRight')figureShow(figureIndex+1);if(e.key==='ArrowLeft')figureShow(figureIndex-1);}});
var pointerRAF=0;
document.addEventListener('pointermove',function(e){var t=e.target.closest('.day-card,.metric-card,.editorial-hero,.panel-card,.figure-card');if(!t||pointerRAF||document.body.classList.contains('motion-off'))return;pointerRAF=requestAnimationFrame(function(){var r=t.getBoundingClientRect();t.style.setProperty('--mx',((e.clientX-r.left)/r.width*100)+'%');t.style.setProperty('--my',((e.clientY-r.top)/r.height*100)+'%');pointerRAF=0;});},{passive:true});
function colorCode(){document.querySelectorAll(".source-code:not([data-scrolled])").forEach(function(pre){pre.dataset.scrolled="1";var ln=pre.querySelector(".active-code");if(ln)pre.scrollTop=ln.offsetTop-pre.offsetTop-24;});document.querySelectorAll('.code-text:not([data-highlighted])').forEach(function(el){el.dataset.highlighted='true';var s=el.textContent;if(/^\s*#/.test(s)){el.classList.add('r-comment');return;}var re=/(\"(?:\\.|[^\"\\])*\"|'(?:\\.|[^'\\])*'|\b(?:function|if|else|for|in|TRUE|FALSE|NULL|return|stopifnot|library)\b|\b\d+(?:\.\d+)?\b)/g;var frag=document.createDocumentFragment(),last=0,m;while((m=re.exec(s))!==null){frag.appendChild(document.createTextNode(s.slice(last,m.index)));var sp=document.createElement('span');sp.className=/^[\"']/.test(m[0])?'r-string':/^\d/.test(m[0])?'r-number':'r-keyword';sp.textContent=m[0];frag.appendChild(sp);last=re.lastIndex;}frag.appendChild(document.createTextNode(s.slice(last)));el.replaceChildren(frag);});}
document.addEventListener('DOMContentLoaded',function(){setTheme(readPref('peru-theme-v2_2','light'));setMotion(readPref('peru-motion',window.matchMedia('(prefers-reduced-motion: reduce)').matches?'off':'on')==='on');install();var o=new MutationObserver(function(){colorCode();});o.observe(document.getElementById('main-content'),{childList:true,subtree:true});colorCode();});
if(window.jQuery)jQuery(document).on('shiny:connected',install);
})();
