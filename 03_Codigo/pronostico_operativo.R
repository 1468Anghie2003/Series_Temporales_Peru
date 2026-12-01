# PRONOSTICO OPERATIVO | Datos completos, procedencia y señales estadísticas
# Open-Meteo es un proveedor externo; no es el modelo académico propio.
consultar_semana <- function() {
  url<-paste0("https://api.open-meteo.com/v1/forecast?latitude=",paste(UBICACIONES$lat,collapse=","),"&longitude=",paste(UBICACIONES$lon,collapse=","),"&daily=weather_code,temperature_2m_max,temperature_2m_min,temperature_2m_mean,precipitation_sum,precipitation_probability_max,wind_speed_10m_max&hourly=temperature_2m,precipitation,precipitation_probability,weather_code&current=temperature_2m,relative_humidity_2m,weather_code,is_day,wind_speed_10m&forecast_days=8&timezone=America%2FLima")
  dest<-file.path(RUN$dir,"descargas/pronostico_7_dias.json")
  ok<-peticion(url,dest,"API_pronostico_diario_OpenMeteo")
  if(!ok) {
    if(!is.null(S$semana)&&nrow(S$semana)) {registrar("F07","Pronóstico conservado","Fallo de red; se retiene versión previa con su antigüedad","No se desplazan fechas ni se inventan datos actuales.","ADVERTENCIA");return(invisible(FALSE))}
    dest<-"01_Datos/Originales/Extension_V2/pronostico_7_dias.json"
    if(!file.exists(dest))return(invisible(FALSE))
    stamp<-jsonlite::fromJSON("01_Datos/Originales/Extension_V2/manifest.json");consulta<-stamp$consultado_utc[grepl("pronostico_7_dias",stamp$archivo)][1]
  } else consulta<-ahora()
  a<-jsonlite::fromJSON(dest,simplifyVector=FALSE)
  stopifnot(length(a)==nrow(UBICACIONES))
  convertir<-function(z)as.data.table(lapply(z,function(v)unlist(lapply(v,function(x)if(is.null(x))NA else x),use.names=FALSE)))
  S$semana<-rbindlist(lapply(seq_along(a),function(i){d<-convertir(a[[i]]$daily);setnames(d,c("time","weather_code","temperature_2m_max","temperature_2m_min","temperature_2m_mean","precipitation_sum","precipitation_probability_max","wind_speed_10m_max"),c("fecha","codigo_tiempo","tmax","tmin","tmedia","lluvia_mm","prob_lluvia","viento_max"));d[,fecha:=as.IDate(fecha)];d[,.(ubicacion=UBICACIONES$ubicacion[i],fecha,codigo_tiempo,tmax,tmin,tmedia,lluvia_mm,prob_lluvia,viento_max,consultado_utc=consulta,fuente="Open-Meteo Forecast",url=url,sha256=sha(dest))]}))
  S$tiempo_actual<-rbindlist(lapply(seq_along(a),function(i){d<-convertir(a[[i]]$current);d[,':='(ubicacion=UBICACIONES$ubicacion[i],consultado_utc=consulta)];d}))
  S$horas_semana<-rbindlist(lapply(seq_along(a),function(i){d<-convertir(a[[i]]$hourly);setnames(d,"time","fecha_hora_peru");d[,':='(ubicacion=UBICACIONES$ubicacion[i],consultado_utc=consulta)];d}))
  stopifnot(!anyDuplicated(S$semana[,.(ubicacion,fecha)]),nrow(S$semana)==48L,all(S$semana$tmin<=S$semana$tmax),all(S$semana$lluvia_mm>=0))
  # Comparación orientativa con percentiles históricos; no hay modelo de daños.
  base<-S$diario[fecha<=CFG$fecha_calibracion]
  umbral<-base[,.(p95_lluvia=as.numeric(quantile(lluvia,.95)),p99_lluvia=max(1,as.numeric(quantile(lluvia,.99)))),by=ubicacion]
  termico<-base[,.(t_p95=as.numeric(quantile(temperatura,.95)),t_p99=as.numeric(quantile(temperatura,.99))),by=.(ubicacion,mes)]
  w<-copy(S$semana);w[,mes:=as.integer(format(fecha,"%m"))];w<-merge(w,umbral,by="ubicacion");w<-merge(w,termico,by=c("ubicacion","mes"),all.x=TRUE)
  w[,':='(excede_p99=lluvia_mm>p99_lluvia,calor_p95=tmedia>t_p95,ratio_p99=lluvia_mm/p99_lluvia)]
  w[,senal:=fifelse(excede_p99,"Excede P99 histórico",fifelse(lluvia_mm>=1,"Lluvia prevista","Sin exceso de lluvia"))]
  w[,criterio:="Previsión y ERA5 son modelos distintos; comparación no calibrada como probabilidad de inundación."]
  S$riesgo<-w[order(ubicacion,fecha)]
  escribir_csv(S$semana,file.path(RUN$dir,"pronostico_operativo_7_dias.csv"));escribir_csv(S$riesgo,file.path(RUN$dir,"senales_meteorologicas.csv"));escribir_csv(S$horas_semana,file.path(RUN$dir,"horas_pronostico.csv"))
  registrar("F07","Semana meteorológica completa",paste(nrow(S$semana),"días-ciudad;",min(S$semana$fecha),"a",max(S$semana$fecha)),"Máximas, mínimas, media, lluvia, probabilidad, viento y código WMO del proveedor: hoy y siete días posteriores.",archivo=file.path(RUN$dir,"pronostico_operativo_7_dias.csv"))
  registrar("F07","Señales de exceso",paste(sum(w[fecha>hoy_peru()]$excede_p99),"días-ciudad previstos sobre P99 de lluvia"),"P99 se calcula con 2015–2023. Señal estadística: no predicción de daños, crecidas o inundación.")
  invisible(TRUE)
}

# Contraste con persistencia: bootstrap de bloques de 7 días, prueba final de 28 días.
# Exploratorio: pocos bloques, no establece superioridad universal.
resumir_evidencia <- function() {
  p<-copy(S$predicciones[particion=="prueba"]);g<-S$ganadores
  eleg<-merge(p,g[,.(ubicacion,variable,metodo)],by=c("ubicacion","variable","metodo"))
  ref<-p[metodo=="Persistencia_7d",.(ubicacion,variable,fecha,error_base=abs(real-predicho))]
  q<-merge(eleg,ref,by=c("ubicacion","variable","fecha"));q[,diferencia:=error_base-abs(real-predicho)]
  set.seed(CFG$semilla)
  S$pruebas_modelos<-q[order(fecha),{delta<-diferencia;n<-length(delta);bloques<-split(seq_len(n),ceiling(seq_len(n)/7));b<-replicate(1000,mean(delta[unlist(bloques[sample(seq_along(bloques),length(bloques),replace=TRUE)])]));.(metodo=metodo[1],n_dias=n,MAE_elegido=mean(abs(real-predicho)),MAE_base=mean(error_base),reduccion_porcentaje=100*(1-mean(abs(real-predicho))/mean(error_base)),ventaja_MAE=mean(delta),LI_95=as.numeric(quantile(b,.025)),LS_95=as.numeric(quantile(b,.975)))},by=.(ubicacion,variable)]
  escribir_csv(S$pruebas_modelos,file.path(RUN$dir,"pruebas_comparativas.csv"))
  aa<-copy(S$anomalias[order(ubicacion,fecha)]);aa[,grupo_temp:=rleid(anomalia_temp),by=ubicacion];aa[,grupo_lluvia:=rleid(anomalia_lluvia),by=ubicacion]
  S$episodios<-rbindlist(list(aa[anomalia_temp==TRUE,.(inicio=min(fecha),fin=max(fecha),dias=.N,pico=max(abs(z_robusto)),unidad="desviaciones robustas"),by=.(ubicacion,grupo=grupo_temp)][,tipo:="Temperatura"],aa[anomalia_lluvia==TRUE,.(inicio=min(fecha),fin=max(fecha),dias=.N,pico=max(lluvia),unidad="mm/día"),by=.(ubicacion,grupo=grupo_lluvia)][,tipo:="Lluvia"]),fill=TRUE)
  escribir_csv(S$episodios,file.path(RUN$dir,"episodios_extremos.csv"))
}
