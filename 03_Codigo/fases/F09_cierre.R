# F09 | Cierre reproducible, historial acumulado y Excel maestro
acumular <- function(nombre,actual) {
  ruta<-file.path("06_Bitacoras",nombre);prev<-leer_csv(ruta)
  for(tab in list(prev,actual))for(j in names(tab))if(inherits(tab[[j]],"POSIXt"))set(tab,j=j,value=format(tab[[j]],"%Y-%m-%dT%H:%M:%SZ",tz="UTC")) else if(inherits(tab[[j]],c("Date","IDate")))set(tab,j=j,value=as.character(tab[[j]]))
  todo<-rbindlist(list(prev,actual),fill=TRUE,use.names=TRUE);if(nombre=="registro_ejecuciones.csv")todo<-unique(todo,by="run_id",fromLast=TRUE)
  escribir_csv(todo,ruta)
}
fase_09 <- function() {
  iniciar_fase("F09")
  unificar_entrega()
  file.copy(S$ruta_entrega,"07_Entrega/Dataset_Completo_Peru.csv",overwrite=TRUE);file.copy(file.path(RUN$dir,"Dataset_Completo_Peru_metadata.json"),"07_Entrega/Dataset_Completo_Peru_metadata.json",overwrite=TRUE)
  registrar("F09","Inventario",paste(S$filas_entrega,"filas en el dataset completo"),"Las frecuencias y procedencias se conservan explícitas. Las copias individuales no se concatenan de nuevo.")
  generar_figuras("F09");finalizar_fase("F09")
  acumular("pasos_historicos.csv",RUN$pasos);acumular("figuras_historicas.csv",RUN$figuras);acumular("fuentes_historicas.csv",RUN$fuentes)
  info<-data.table(run_id=RUN$id,inicio_utc=RUN$inicio_utc,fin_utc=ahora(),modo=RUN$modo,estado="COMPLETADO",version=CFG$version,figuras=nrow(RUN$figuras),pasos=nrow(RUN$pasos),horas_historicas=nrow(S$horario),observaciones_html=nrow(S$observaciones),filas_entrega=S$filas_entrega,origen_modelo=as.character(max(S$diario$fecha)))
  acumular("registro_ejecuciones.csv",info)
  for(nom in c("metricas","versiones")){files<-list.files("04_Resultados/ejecuciones",pattern=paste0("^",nom,"[.]csv$"),recursive=TRUE,full.names=TRUE);hist<-rbindlist(lapply(files,function(f){x<-leer_csv(f);x[,run_id:=basename(dirname(f))];x}),fill=TRUE);escribir_csv(hist,file.path("06_Bitacoras",paste0(nom,"_historicas.csv")))}
  exportar_excel()
  S$figuras<-RUN$figuras;S$pasos<-RUN$pasos;S$fuentes<-RUN$fuentes;S$run_id<-RUN$id;S$version<-CFG$version;S$fecha_ejecucion<-ahora();S$modo<-RUN$modo;S$directorio<-RUN$dir
  # En actualización conservar la galería anterior y agregar solo fases nuevas.
  if(RUN$modo=="live"&&!is.null(S$figuras_previas))S$figuras<-rbindlist(list(S$figuras_previas[!fase %in% unique(RUN$figuras$fase)],RUN$figuras),fill=TRUE)
  if(RUN$modo=="live"&&!is.null(S$pasos_previos))S$pasos<-rbindlist(list(S$pasos_previos[!fase %in% c("F07","F09")],RUN$pasos),fill=TRUE)
  state<-as.list(S);state$horario<-NULL;state$limpio<-NULL;state$modelos<-NULL;state$figuras_previas<-NULL;state$pasos_previos<-NULL
  saveRDS(state,file.path(RUN$dir,"estado_dashboard.rds"),compress=TRUE)
  escribir_json(list(run_id=RUN$id,directorio=RUN$dir,estado=file.path(RUN$dir,"estado_dashboard.rds"),fecha_utc=ahora(),modo=RUN$modo),"04_Resultados/ultima_ejecucion.json")
  captura<-capture.output(sessionInfo());writeLines(captura,file.path(RUN$dir,"sessionInfo.txt"))
  progreso("F09","completado",paste(nrow(RUN$figuras),"figuras; bitácora y datos guardados"))
  escribir_json(list(estado="COMPLETADO",run_id=RUN$id,figuras=nrow(RUN$figuras)),file.path(RUN$dir,"resultado.json"))
}
