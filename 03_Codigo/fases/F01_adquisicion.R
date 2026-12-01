# F01 | Adquisición, contrato de datos y unificación
# 1. Leer el histórico original preparado sin modificarlo.
fase_01 <- function() {
  iniciar_fase("F01")
  S$horario<-leer_csv(CFG$historico);stopifnot(nrow(S$horario)>0)
  S$nino<-leer_csv(CFG$nino);S$nino[,fecha:=as.IDate(fecha)]
  S$horario[,fecha_hora:=as.POSIXct(fecha_hora_peru,format="%Y-%m-%dT%H:%M",tz="America/Lima")]
  stopifnot(!anyNA(S$horario$fecha_hora));S$horario[,fecha:=as.IDate(fecha_hora,tz="America/Lima")]
  S$horario[,mes_id:=format(fecha,"%Y-%m")]
  registrar("F01","Lectura íntegra",paste(nrow(S$horario),"registros horarios;",uniqueN(S$horario$ubicacion),"ubicaciones"),"Las seis tablas individuales ya están consolidadas: no se vuelven a concatenar.",archivo=CFG$historico)
  S$recientes<-leer_csv("01_Datos/Preparados/peru_clima_reciente_snapshot.csv")
  # 2. Guardar versiones de entradas y de cada script para reproducibilidad.
  files<-c(CFG$historico,CFG$nino,list.files("03_Codigo",pattern="\\.R$",recursive=TRUE,full.names=TRUE),list.files("05_Dashboard",pattern="\\.(R|css|js)$",recursive=TRUE,full.names=TRUE))
  S$versiones<-rbindlist(lapply(files,function(f)data.table(archivo=f,bytes=file.info(f)$size,sha256=sha(f),version=CFG$version)))
  escribir_csv(S$versiones,file.path(RUN$dir,"versiones.csv"))
  unificar_entrega()
  registrar("F01","Dataset único de entrega",S$ruta_entrega,"Un CSV amplio con tipo_registro y frecuencia; conservar fuentes heterogéneas sin fingir una frecuencia común.",archivo=S$ruta_entrega)
  generar_figuras("F01");finalizar_fase("F01")
}
# 3. Unir por columnas comunes: mensual, horario, operativo y observación.
unificar_entrega <- function() {
  h<-copy(S$horario);h[,intersect(c("fecha_hora","fecha","mes_id"),names(h)):=NULL]
  h[,`:=`(tipo_registro="reanálisis_ERA5",frecuencia="horaria",id_registro=paste("ERA5",ubicacion,fecha_hora_peru,sep="_"))]
  n<-copy(S$nino);n[,`:=`(tipo_registro="indice_NOAA_Nino12",frecuencia="mensual",id_registro=paste0("NINO12_",fecha),fecha_hora_peru=paste0(fecha,"T00:00"))]
  r<-copy(S$recientes);if(nrow(r))r[,`:=`(tipo_registro="operativo_OpenMeteo",frecuencia="horaria",fuente="OpenMeteo_operativo",id_registro=paste("OPERATIVO",ubicacion,fecha_hora_peru,sep="_"))]
  o<-copy(S$observaciones %||% data.table());if(nrow(o))o[,`:=`(tipo_registro="observación_METAR",frecuencia="reporte_aeroportuario",fuente="NOAA_NWS_HTML",id_registro=paste("METAR",icao,fecha_observacion_utc,sep="_"))]
  w<-copy(S$semana %||% data.table());if(nrow(w))w[,':='(tipo_registro="pronostico_diario_OpenMeteo",frecuencia="diaria",id_registro=paste("SEMANA",ubicacion,fecha,sep="_"),fecha_hora_peru=paste0(fecha,"T00:00"))]
  s<-copy(S$sismos %||% data.table());if(nrow(s)){s<-s[,.(id,time,latitude,longitude,depth,mag,magType,place,status,updated,fecha,fecha_hora_peru,ciudad_cercana,distancia_ciudad_km)];s[,':='(tipo_registro="evento_sismico_USGS",frecuencia="evento_irregular",fuente="USGS_ComCat",id_registro=paste0("SISMO_",id))]}
  all<-rbindlist(list(h,n,r,o,w,s),fill=TRUE,use.names=TRUE)
  stopifnot(!anyDuplicated(all$id_registro))
  S$ruta_entrega<-file.path(RUN$dir,"Dataset_Completo_Peru.csv");escribir_csv(all,S$ruta_entrega)
  S$filas_entrega<-nrow(all);S$composicion_dataset<-all[,.(filas=.N),by=.(tipo_registro,frecuencia)]
  escribir_json(list(filas=nrow(all),sha256=sha(S$ruta_entrega),version=CFG$version,ejecucion=RUN$id,advertencia="Filtrar tipo_registro y respetar frecuencia antes de modelar. El índice mensual no representa observaciones diarias independientes."),file.path(RUN$dir,"Dataset_Completo_Peru_metadata.json"))
}
