# F02 | Auditoría explícita; no eliminar lluvias extremas legítimas
fase_02 <- function() {
  iniciar_fase("F02");d<-copy(S$horario)
  claves<-c("ubicacion","fecha_hora_peru");dup<-duplicated(d,by=claves)
  registrar("F02","Duplicados",sum(dup),"La clave es ubicación y hora; un duplicado exacto se conserva en originales y se excluye del análisis.")
  if(any(dup))d<-unique(d,by=claves)
  vars<-c("temperature_2m","relative_humidity_2m","precipitation","pressure_msl","wind_speed_10m")
  S$calidad<-rbindlist(lapply(vars,function(v)data.table(variable=v,nulos=sum(is.na(d[[v]])),minimo=min(d[[v]],na.rm=TRUE),maximo=max(d[[v]],na.rm=TRUE))))
  # Rangos físicos amplios. No usar percentiles para borrar eventos extremos.
  invalidos<-list(temperature_2m=d$temperature_2m < -90 | d$temperature_2m > 65,
    relative_humidity_2m=d$relative_humidity_2m<0 | d$relative_humidity_2m>100,
    precipitation=d$precipitation<0,pressure_msl=d$pressure_msl<800 | d$pressure_msl>1100,
    wind_speed_10m=d$wind_speed_10m<0 | d$wind_speed_10m>400)
  for(v in vars){idx<-which(invalidos[[v]]);if(length(idx))set(d,i=idx,j=v,value=NA_real_);registrar("F02",paste("Rango físico",v),length(idx),"Solo se marca NA si viola un rango físico documentado; los extremos plausibles se preservan.")}
  setorder(d,ubicacion,fecha_hora)
  S$continuidad<-d[,.(horas=.N,duplicadas=anyDuplicated(fecha_hora_peru),saltos=sum(diff(as.numeric(fecha_hora))!=3600)),by=ubicacion]
  stopifnot(all(S$continuidad$saltos==0));S$limpio<-d
  # Días válidos: requieren las 24 horas completas de la variable.
  S$diario<-d[,.(horas=.N,temperatura=if(.N==24&&!anyNA(temperature_2m))mean(temperature_2m) else NA_real_,
    lluvia=if(.N==24&&!anyNA(precipitation))sum(precipitation) else NA_real_,humedad=mean(relative_humidity_2m),viento=mean(wind_speed_10m)),by=.(ubicacion,zona,fecha)]
  setorder(S$diario,ubicacion,fecha);S$diario[,`:=`(anio=as.integer(format(fecha,"%Y")),mes=as.integer(format(fecha,"%m")),dia_anual=as.integer(format(fecha,"%j")))]
  registrar("F02","Agregación diaria",nrow(S$diario),"Temperatura: promedio de 24 horas; lluvia: suma. No se imputa ni se rellena con cero un día incompleto.")
  escribir_csv(S$calidad,file.path(RUN$dir,"calidad.csv"));escribir_csv(S$diario,file.path(RUN$dir,"diario.csv"));
  generar_figuras("F02");finalizar_fase("F02")
}
