# Laboratorio: operaciones reales sobre un día histórico, reveladas progresivamente.
# Reutiliza modelos entrenados; nunca representa métricas guardadas como un nuevo ajuste.
sim<-reactiveValues(run_id=NULL,tick=0L,running=FALSE,city=NULL,variable="lluvia",rows=NULL,trace=data.table(),features=NULL,pred=NULL,aggregate=NULL,quality=NULL,dir=NULL,finished=FALSE)
lab_names<-c("Leer horas","Comprobar","Agregar día","Crear rezagos","Comparar","Pronosticar","Interpretar","Registrar")
lab_stage<-function(t)if(t<=6)1L else if(t<=10)2L else if(t<=16)3L else if(t<=20)4L else if(t<=24)5L else if(t<=30)6L else if(t<=34)7L else 8L
lab_algo<-new.env(parent=environment())
sys.source(file.path(ROOT,"03_Codigo/config.R"),envir=lab_algo)
sys.source(file.path(ROOT,"03_Codigo/utilidades.R"),envir=lab_algo)
sys.source(file.path(ROOT,"03_Codigo/fases/F06_modelos.R"),envir=lab_algo)
lab_cache<-NULL
lab_counter<-0L
lab_log<-function(action,result,reason) {
  z<-data.table(sim_id=sim$run_id,fecha_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),paso=lab_stage(sim$tick),accion=action,resultado=result,justificacion=reason,origen_resultados=dat()$run_id,version=dat()$version)
  sim$trace<-rbindlist(list(sim$trace,z),fill=TRUE)
  fwrite(sim$trace,file.path(sim$dir,"bitacora_laboratorio.csv"),bom=TRUE)
  session$sendCustomMessage("lab-scroll",TRUE)
}
lab_prepare<-function() {
  if(is.null(lab_cache)){x<-fread(file.path(ROOT,CFG$historico),select=c("ubicacion","fecha_hora_peru","temperature_2m","precipitation","relative_humidity_2m"),showProgress=FALSE);last<-as.character(max(dat()$diario$fecha));lab_cache<<-x[substr(fecha_hora_peru,1,10)==last]}
  u<-input$sim_city;v<-if(is.null(input$sim_var))"lluvia" else input$sim_var
  d<-copy(lab_cache[ubicacion==u][order(fecha_hora_peru)]);stopifnot(nrow(d)==24L)
  lab_counter<<-lab_counter+1L
  sim$run_id<-paste0("SIM_",format(Sys.time(),"%Y%m%d_%H%M%S"),"_",Sys.getpid(),"_",lab_counter)
  sim$dir<-file.path(ROOT,"04_Resultados/demostraciones",sim$run_id);dir.create(sim$dir,recursive=TRUE)
  sim$city<-u;sim$variable<-v;sim$rows<-d;sim$tick<-0L;sim$trace<-data.table();sim$features<-NULL;sim$pred<-NULL;sim$aggregate<-NULL;sim$quality<-NULL;sim$finished<-FALSE
  lab_log("Inicio de demostración",paste("24 horas de",u,"del",substr(d$fecha_hora_peru[1],1,10)),"Se lee un snapshot auténtico para explicar operaciones; no se afirma haber consultado internet ni reentrenado.")
  invisible(TRUE)
}
lab_finish<-function() {
  if(isTRUE(sim$finished))return()
  sim$finished<-TRUE;sim$running<-FALSE
  p<-file.path(ROOT,"06_Bitacoras/demostraciones.csv")
  z<-data.table(sim_id=sim$run_id,fecha_utc=format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),ubicacion=sim$city,variable=sim$variable,fecha_demostrada=substr(sim$rows$fecha_hora_peru[1],1,10),horas=nrow(sim$rows),pasos=nrow(sim$trace),consultas_web=FALSE,modelos_reentrenados=FALSE,predicciones_recalculadas=nrow(sim$pred),origen_resultados=dat()$run_id,version=dat()$version,archivo=gsub(ROOT,"",sim$dir,fixed=TRUE))
  prev<-if(file.exists(p))fread(p,showProgress=FALSE,colClasses="character") else data.table();for(n in names(z))z[,(n):=as.character(get(n))]
  all<-rbindlist(list(prev,z),fill=TRUE);fwrite(all,p,bom=TRUE)
  # Actualizar solo el maestro acumulado, nunca el Excel inmutable de una corrida.
  tryCatch({
    ruta<-file.path(ROOT,"06_Bitacoras/Bitacora_Maestra.xlsx");wb<-openxlsx::loadWorkbook(ruta)
    if("Laboratorios"%in%names(wb))openxlsx::removeWorksheet(wb,"Laboratorios")
    openxlsx::addWorksheet(wb,"Laboratorios",tabColour="#7757a4");openxlsx::writeData(wb,"Laboratorios","PERÚ TEMPORAL | Demostraciones registradas",startRow=1);openxlsx::writeDataTable(wb,"Laboratorios",as.data.frame(all),startRow=3,tableStyle="TableStyleMedium4");openxlsx::freezePane(wb,"Laboratorios",firstActiveRow=4);openxlsx::setColWidths(wb,"Laboratorios",cols=seq_len(ncol(all)),widths=22)
    tmp<-file.path(sim$dir,"Maestro_con_demostraciones.xlsx");openxlsx::saveWorkbook(wb,tmp,overwrite=TRUE);file.copy(tmp,ruta,overwrite=TRUE)
  },error=function(e)showNotification("El CSV del laboratorio se guardó; el Excel maestro está ocupado o no pudo actualizarse.",type="warning"))
}
lab_tick<-function() {
  if(is.null(sim$run_id))lab_prepare()
  if(sim$tick>=36L)return(invisible(NULL))
  before<-lab_stage(sim$tick);sim$tick<-sim$tick+1L;st<-lab_stage(sim$tick);d<-sim$rows
  if(sim$tick==1L)lab_log("Lectura progresiva","Se revelan cuatro filas por paso hasta mostrar las 24 horas","Las filas provienen del archivo completo; se anima su lectura sin inventar valores.")
  if(st==2L&&is.null(sim$quality)){
    sim$quality<-list(horas=nrow(d),nulos=sum(is.na(d$temperature_2m)|is.na(d$precipitation)),duplicados=anyDuplicated(d$fecha_hora_peru),fuera_rango=sum(d$temperature_2m< -35|d$temperature_2m>50|d$precipitation<0))
    lab_log("Auditoría calculada",paste("24 horas;",sim$quality$nulos,"filas incompletas;",sim$quality$duplicados,"duplicados"),"Se conserva un extremo válido y se diferencia de un error físico.")
  }
  if(st==3L){
    n<-min(24L,(sim$tick-10L)*4L);sim$aggregate<-data.table(horas=n,temperatura=mean(d$temperature_2m[1:n]),lluvia=sum(d$precipitation[1:n]),completo=n==24L)
    if(n==24L){ref<-dat()$diario[ubicacion==sim$city & fecha==as.IDate(substr(d$fecha_hora_peru[1],1,10))];stopifnot(abs(sim$aggregate$temperatura-ref$temperatura)<1e-6,abs(sim$aggregate$lluvia-ref$lluvia)<1e-6);lab_log("Agregación verificada",paste(fmt(sim$aggregate$lluvia,2),"mm de lluvia y",fmt(sim$aggregate$temperatura,2),"°C de media"),"Se recalcula desde las 24 horas y se comprueba que coincida con diario.csv. Un parcial no se declara completo.")}
  }
  if(st==4L&&is.null(sim$features)){
    h<-dat()$diario[ubicacion==sim$city][order(fecha)];sim$features<-as.data.table(tail(lab_algo$caracteristicas(c(h[[sim$variable]],NA_real_),c(as.Date(h$fecha),as.Date(max(h$fecha))+1)),1))
    lab_log("Predictores anteriores al objetivo",paste("lag1 =",fmt(sim$features$lag1,3),"; lag7 =",fmt(sim$features$lag7,3),"; media7 =",fmt(sim$features$media7,3)),"Se construyen con datos anteriores al día a estimar; el objetivo futuro se deja ausente.")
  }
  if(st==5L&&before!=st){g<-dat()$ganadores[ubicacion==sim$city & variable==sim$variable];lab_log("Comparación de validación consultada",paste("Modelo elegido:",model_label(g$metodo),"· MAE CV",fmt(g$MAE_validacion,3)),"Se muestran métricas calculadas en F06. No se representa esta consulta como nuevo entrenamiento.")}
  if(st==6L&&is.null(sim$pred)){
    ms<-readRDS(file.path(ROOT,dat()$modelos_path));m<-ms[[paste(sim$city,sim$variable,sep="__")]];h<-as.integer(hoy_peru()+7-max(m$fecha));shiny::validate(need(h<=90,"El modelo está demasiado antiguo. Actualiza el histórico antes de continuar."));res<-lab_algo$predecir(m,h);ff<-seq(max(m$fecha)+1,by="day",length.out=h)
    sim$pred<-data.table(fecha=as.IDate(ff),predicho=res)[fecha>hoy_peru() & fecha<=hoy_peru()+7];stopifnot(nrow(sim$pred)==7L,all(is.finite(sim$pred$predicho)))
    fwrite(sim$pred,file.path(sim$dir,"pronostico_recalculado.csv"),bom=TRUE)
    lab_log("Pronóstico recalculado en esta sesión",paste("Siete días para",sim$city,"· origen del modelo",max(m$fecha)),"Se ejecuta predecir() sobre el modelo ya entrenado. El día demostrado ya estaba en su histórico: no se añade dos veces ni se reentrena.")
  }
  if(st==7L&&before!=st){w<-week()[ubicacion==sim$city];lab_log("Interpretación separada por fuente",paste(sum(w$excede_p99),"días de la previsión externa sobre P99 de lluvia"),"El pronóstico del proveedor se compara con un umbral histórico. Su señal no se convierte en predicción de daños.")}
  if(st==8L&&before!=st)lab_log("Evidencia de demostración guardada","Bitácora local y siete predicciones recalculadas","La demostración tiene su propio ID y no reemplaza el estado científico publicado.")
  if(sim$tick==36L){lab_log("Laboratorio completado","Se conservaron operaciones, resultados y origen de modelos","El maestro acumulado añade la demostración sin modificar archivos de versiones anteriores.");lab_finish()}
}
observeEvent(input$sim_start,{tryCatch({if(is.null(sim$run_id)||sim$tick>=36L)lab_prepare();sim$running<-TRUE},error=function(e)showNotification(conditionMessage(e),type="error"))})
observeEvent(input$sim_pause,{sim$running<-FALSE})
observeEvent(input$sim_reset,{sim$running<-FALSE;sim$run_id<-NULL;sim$tick<-0L;sim$rows<-NULL;sim$trace<-data.table();sim$pred<-NULL;sim$features<-NULL})
observeEvent(input$sim_next,{sim$running<-FALSE;tryCatch(lab_tick(),error=function(e){sim$running<-FALSE;showNotification(conditionMessage(e),type="error")})})
observe({speed<-if(is.null(input$sim_speed))2 else as.numeric(input$sim_speed);invalidateLater(900/speed,session);isolate({if(isTRUE(sim$running))tryCatch(lab_tick(),error=function(e){sim$running<-FALSE;showNotification(conditionMessage(e),type="error")})})})
output$sim_progress<-renderUI({t<-sim$tick;st<-if(t==0)0L else lab_stage(t);div(class="lab-progress",div(class="lab-stops",lapply(seq_along(lab_names),function(i)div(class=paste("lab-stop",if(i<st||t==36)"done" else if(i==st)"current" else ""),span(sprintf("%02d",i)),lab_names[i]))),div(class="progress-track",div(class="progress-fill",style=paste0("width:",t/36*100,"%"))))})
output$sim_stage<-renderUI({t<-sim$tick;st<-if(t==0)1L else lab_stage(t);titles<-c("Las horas comienzan a llegar","Comprobar antes de limpiar","24 horas se convierten en un día","El futuro todavía está vacío","Comparar con evaluación anterior","Calcular siete días de pronóstico","Interpretar sin mezclar fuentes","Guardar una demostración reproducible");div(class="lab-stage-head",div(span(class="eyebrow",if(is.null(sim$run_id))"LISTO PARA COMENZAR" else paste("PASO",st,"·",sim$city,"·",sim$variable)),h3(titles[st])),div(span(class="metric-value",if(st==1)paste0(min(24,t*4),"/24") else paste0(round(t/36*100),"%")),span(class="source-line",if(is.null(sim$rows))"horas históricas" else substr(sim$rows$fecha_hora_peru[1],1,10))))})
output$sim_plot<-renderPlotly({
  if(is.null(sim$rows))return(plot_layout(empty_plot(),"Valor","Hora de Perú"))
  d<-sim$rows;t<-sim$tick;st<-lab_stage(t);v<-sim$variable;unit<-if(v=="lluvia")"mm" else "°C"
  if(st<=2L){n<-if(st==1)max(1,min(24,t*4)) else 24;d<-d[seq_len(n)];hh<-as.integer(substr(d$fecha_hora_peru,12,13));val<-if(v=="lluvia")d$precipitation else d$temperature_2m;p<-if(v=="lluvia")plot_ly(x=hh,y=val,type="bar",name="Horas del snapshot",marker=list(color="#78a2aa")) else plot_ly(x=hh,y=val,type="scatter",mode="lines+markers",name="Horas del snapshot",marker=list(color="#78a2aa"),line=list(color="#ac6689",width=2));p<-plot_layout(p,if(v=="lluvia")"Lluvia de la hora (mm)" else "Temperatura horaria (°C)","Hora local");return(layout(p,xaxis=list(range=c(0,23))))}
  if(st==3L){n<-max(1,min(24,(t-10)*4));yy<-if(v=="lluvia")cumsum(d$precipitation[1:n]) else cumsum(d$temperature_2m[1:n])/seq_len(n);p<-plot_ly(x=seq_len(n),y=yy,type="scatter",mode="lines+markers",line=list(color="#6d9d9b",width=3),marker=list(size=5));return(plot_layout(p,if(v=="lluvia")"Acumulado parcial (mm)" else "Media parcial (°C)","Horas incorporadas · completo al llegar a 24"))}
  if(st==4L){h<-tail(dat()$diario[ubicacion==sim$city][order(fecha)],30);p<-plot_ly(x=as.Date(h$fecha),y=h[[v]],type="scatter",mode="lines+markers",line=list(color="#9d7cb0",width=2),name="Pasado conocido");return(plot_layout(p,paste("Valor diario",unit),"Fechas anteriores al nuevo objetivo"))}
  if(st==5L){m<-dat()$metricas[ubicacion==sim$city & variable==v & particion=="validacion",.(MAE=mean(MAE)),by=metodo][order(MAE)];n<-min(4,max(1,t-20));m<-m[seq_len(n)];p<-plot_ly(x=model_label(m$metodo),y=m$MAE,type="bar",marker=list(color=c("#b36889","#a087b6","#80aaa4","#c6a376")[seq_len(n)]));return(plot_layout(p,paste("MAE de validación",unit),"Métodos ya evaluados en F06"))}
  req(sim$pred);p<-sim$pred;n<-if(st==6L)min(7,max(1,ceiling((t-24)*7/6))) else 7;p<-p[seq_len(n)];z<-plot_ly(p,x=~as.Date(fecha),y=~predicho,type="scatter",mode="lines+markers",name="Académico recalculado",line=list(color="#a85e87",width=3),marker=list(size=8))
  if(st>=7L){w<-week()[ubicacion==sim$city];z<-add_lines(z,x=as.Date(w$fecha),y=if(v=="lluvia")w$lluvia_mm else w$tmedia,name="Proveedor operativo",line=list(color="#61999d",dash="dot",width=2),inherit=FALSE)}
  plot_layout(z,paste("Pronóstico diario",unit),"Próximos siete días · fecha Perú")
})
output$sim_reading<-renderUI({t<-sim$tick;if(is.null(sim$run_id))return(explainer("No se están mostrando datos ficticios.","Al iniciar, R leerá las 24 horas del último día histórico disponible. La demostración revelará los resultados progresivamente y guardará su propia bitácora."));st<-lab_stage(t);texts<-c("Las filas son del snapshot histórico; la animación revela registros ya descargados. La consulta real de internet se ejecuta desde Bitácora.","Se cuentan ausentes, duplicados y rangos físicos. Un cero significa que no se halló ese problema; no se fabrica un error para animar una limpieza.","Mientras faltan horas, el acumulado es parcial. Al completar 24 se calcula el valor diario y se comprueba su igualdad con diario.csv.","Los rezagos toman valores pasados. El objetivo del siguiente día permanece ausente para no filtrar información futura.","Se consultan los MAE de los tres cortes anteriores de F06. Este paso no vuelve a entrenar cuatro modelos.","predecir() se está ejecutando en esta sesión con el modelo guardado; conserva su origen histórico y devuelve siete fechas futuras.","Se comparan pronósticos de distinta procedencia. La previsión externa sobre P99 es una señal meteorológica, no una inundación confirmada.","Se guardan pasos y predicciones en una carpeta SIM independiente. La ejecución científica original conserva su identidad.");explainer(paste("Operación",st,"·",lab_names[st]),texts[st])})
output$sim_trace<-renderUI({x<-sim$trace;if(!nrow(x))return(p("El rastro aparecerá al iniciar el laboratorio."));div(class="lab-trace",lapply(seq_len(nrow(x)),function(i)div(class="trace-line",small(paste(substr(x$fecha_utc[i],12,19),"UTC · paso",x$paso[i])),strong(x$accion[i]),p(x$resultado[i]))))})
output$sim_features<-renderUI({if(is.null(sim$features))return(NULL);f<-sim$features;vals<-c(f$lag1,f$lag7,f$media7,f$media14);labels<-c("Último día (lag1)","Hace 7 días (lag7)","Media de 7 días anteriores","Media de 14 días anteriores");div(class="feature-grid",lapply(seq_along(vals),function(i)div(class="feature-tile",span(labels[i]),strong(fmt(vals[i],3)),small("Calculado sin el valor objetivo futuro"))))})
output$sim_log_info<-renderUI({if(is.null(sim$run_id))return(NULL);card(span(class="eyebrow","REGISTRO DE ESTA DEMOSTRACIÓN"),h4(sim$run_id),p(class="source-line",paste("Carpeta:",gsub(ROOT,"",sim$dir,fixed=TRUE))),p("El laboratorio no reemplaza datos ni modelos. Guarda el rastro de operaciones y, cuando llega al paso de predicción, siete valores recalculados."),downloadButton("download_sim_log","Descargar bitácora del laboratorio",class="btn-secondary"))})
output$download_sim_log<-downloadHandler(filename=function()paste0(sim$run_id,"_bitacora.csv"),content=function(file)file.copy(file.path(sim$dir,"bitacora_laboratorio.csv"),file))
