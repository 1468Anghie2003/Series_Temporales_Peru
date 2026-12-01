# F07 | Scraping HTML real, versiones y pronósticos separados por origen
# 1. Extraer observaciones actuales de las tablas HTML de NOAA/NWS.
scraping_noaa <- function() {
  observadas<-list()
  for(i in seq_len(nrow(UBICACIONES))) {
    u<-UBICACIONES[i];url<-paste0("https://tgftp.nws.noaa.gov/weather/current/",u$icao,".html")
    dest<-file.path(RUN$dir,"descargas",paste0(u$icao,".html"))
    ok<-peticion(url,dest,"scraping_HTML_NOAA")
    if(!ok){registrar("F07",paste("Scraping",u$icao),"ERROR de red; no se inventa observación","Se conserva el error y se mantienen disponibles los resultados previos.","ADVERTENCIA");next}
    resultado<-tryCatch({doc<-xml2::read_html(dest);trs<-rvest::html_elements(doc,"tr");kv<-list()
      for(tr in trs){td<-xml2::xml_find_all(tr,"./td");if(length(td)==2){k<-trimws(rvest::html_text2(td[[1]]));val<-trimws(rvest::html_text2(td[[2]]));if(k %in% c("Temperature","Relative Humidity","Pressure (altimeter)","Wind","ob"))kv[[k]]<-val}}
      texto<-rvest::html_text2(doc);pat<-regmatches(texto,regexpr("[0-9]{4}\\.[0-9]{2}\\.[0-9]{2} [0-9]{4} UTC",texto))
      if(!length(pat)||!length(kv$Temperature))stop("No se encontraron fecha UTC y temperatura en la tabla HTML")
      obs<-as.POSIXct(pat,format="%Y.%m.%d %H%M UTC",tz="UTC")
      extraer<-function(t,p){if(is.null(t))return(NA_real_);x<-regmatches(t,regexec(p,t))[[1]];if(length(x)<2)return(NA_real_);as.numeric(x[2])}
      edad<-as.numeric(difftime(Sys.time(),obs,units="hours"))
      data.table(ubicacion=u$ubicacion,icao=u$icao,latitud=u$lat,longitud=u$lon,fecha_observacion_utc=format(obs,"%Y-%m-%dT%H:%M:%SZ",tz="UTC"),fecha_hora_peru=format(obs,"%Y-%m-%dT%H:%M",tz="America/Lima"),temperature_2m=extraer(kv$Temperature,"\\((-?[0-9.]+) C\\)"),relative_humidity_2m=extraer(kv$`Relative Humidity`,"([0-9.]+)%"),pressure_msl=NA_real_,presion_altimetro_hpa=extraer(kv$`Pressure (altimeter)`,"\\(([0-9.]+) hPa\\)"),wind_speed_10m=extraer(kv$Wind,"\\(([0-9.]+) KT\\)")*1.852,metar=kv$ob %||% "",consultado_utc=ahora(),edad_horas=edad,vigente=is.finite(edad)&&edad>=(-1)&&edad<=6,url=url,sha256=sha(dest))
    },error=function(e){registrar("F07",paste("Parseo HTML",u$icao),conditionMessage(e),"Un cambio de estructura debe ser visible y no sustituirse por valores ficticios.","ADVERTENCIA");NULL})
    if(!is.null(resultado)){observadas[[u$icao]]<-resultado;registrar("F07",paste("HTML extraído",u$icao),paste(resultado$temperature_2m,"°C; observación",resultado$fecha_observacion_utc),"Temperatura observada en aeropuerto; se mantiene separada de la celda ERA5. Revisar antigüedad y desfase espacial.")}
  }
  if(length(observadas))rbindlist(observadas,fill=TRUE) else data.table(ubicacion=character(),icao=character(),fecha_observacion_utc=character(),fecha_hora_peru=character(),temperature_2m=numeric(),relative_humidity_2m=numeric(),edad_horas=numeric(),vigente=logical())
}
# 2. API meteorológica: constituye otra extracción; no se etiqueta como scraping.
actualizar_operativo <- function() {
  url<-paste0("https://api.open-meteo.com/v1/forecast?latitude=",paste(UBICACIONES$lat,collapse=","),"&longitude=",paste(UBICACIONES$lon,collapse=","),"&hourly=temperature_2m,relative_humidity_2m,precipitation,pressure_msl,wind_speed_10m&past_days=14&forecast_days=7&timezone=America%2FLima")
  dest<-file.path(RUN$dir,"descargas","operativo.json")
  if(!peticion(url,dest,"API_operativa_OpenMeteo"))return(FALSE)
  a<-jsonlite::fromJSON(dest,simplifyVector=FALSE)
  if(length(a)!=nrow(UBICACIONES))return(FALSE)
  r<-rbindlist(lapply(seq_along(a),function(i){d<-as.data.table(lapply(a[[i]]$hourly,function(v)vapply(v,function(x)if(is.null(x))NA else x,FUN.VALUE=if(is.character(v[[1]]))character(1) else numeric(1))))
    setnames(d,"time","fecha_hora_peru");d[,`:=`(ubicacion=UBICACIONES$ubicacion[i],consultado_utc=ahora())];d}))
  r[,tipo_dato:=ifelse(as.POSIXct(fecha_hora_peru,format="%Y-%m-%dT%H:%M",tz="America/Lima")>Sys.time(),"pronostico_proveedor","estimacion_operativa_archivada")]
  S$recientes<-r;escribir_csv(r,file.path(RUN$dir,"recientes.csv"));TRUE
}
# 3. Pronóstico académico y ajuste experimental visible.
pronosticar_actual <- function() {
  res<-list();ultimo<-max(S$diario$fecha);h<-as.integer(hoy_peru()-as.Date(ultimo))+CFG$horizonte
  h<-max(CFG$horizonte,min(h,90L))
  for(u in unique(S$diario$ubicacion))for(v in c("temperatura","lluvia")){
    clave<-paste(u,v,sep="__");m<-S$modelos[[clave]];p<-predecir(m,h);fechas<-seq(as.Date(ultimo)+1,by="day",length.out=h)
    q<-S$calibracion_intervalos[ubicacion==u & variable==v,q90][1]
    if(!is.finite(q))q<-0
    res[[clave]]<-data.table(ubicacion=u,variable=v,fecha=as.IDate(fechas),predicho=p,inferior=if(v=="lluvia")pmax(0,p-q) else p-q,superior=p+q,metodo=m$metodo,origen=as.Date(ultimo),pasos_desde_origen=seq_len(h),tipo="modelo_academico")
  }
  S$pronostico<-rbindlist(res)
  # Un METAR aislado no puede sustituir una media diaria: ajuste heurístico opcional.
  S$ajustes<-data.table(ubicacion=UBICACIONES$ubicacion,delta=0,estado="sin_observación_vigente")
  if(nrow(S$observaciones)&&nrow(S$recientes))for(u in S$observaciones[vigente==TRUE,ubicacion]){
    ob<-S$observaciones[ubicacion==u][1];r<-S$recientes[ubicacion==u];idx<-which.min(abs(as.numeric(difftime(as.POSIXct(r$fecha_hora_peru,format="%Y-%m-%dT%H:%M",tz="America/Lima"),as.POSIXct(ob$fecha_hora_peru,format="%Y-%m-%dT%H:%M",tz="America/Lima"),units="hours"))))
    ajuste_val<-max(-5,min(5,ob$temperature_2m-r$temperature_2m[idx]));if(is.finite(ajuste_val))S$ajustes[ubicacion==u,`:=`(delta=ajuste_val,estado="contraste_METAR_operativo")]
  }
  S$pronostico<-merge(S$pronostico,S$ajustes,by="ubicacion",all.x=TRUE)
  S$pronostico[,ajustado_experimental:=predicho+ifelse(variable=="temperatura",delta*.7^pmax(0,as.integer(fecha-hoy_peru())),0)]
  escribir_csv(S$pronostico,file.path(RUN$dir,"pronostico_academico.csv"))
}
fase_07 <- function() {
  iniciar_fase("F07");S$observaciones<-scraping_noaa();ok<-tryCatch(actualizar_operativo(),error=function(e){registrar("F07","Parseo API",conditionMessage(e),"Se mantiene el snapshot previo.","ADVERTENCIA");FALSE})
  if(!ok)registrar("F07","API reciente","No disponible; se utiliza snapshot previo con su fecha original","La degradación por falta de internet debe ser explícita.","ADVERTENCIA")
  escribir_csv(S$observaciones,file.path(RUN$dir,"observaciones_html.csv"))
  historial<-leer_csv("06_Bitacoras/observaciones_acumuladas.csv")
  if(nrow(S$observaciones)){historial<-unique(rbindlist(list(historial,S$observaciones),fill=TRUE),by=c("icao","fecha_observacion_utc"));escribir_csv(historial,"06_Bitacoras/observaciones_acumuladas.csv")}
  pronosticar_actual();consultar_semana();resumir_evidencia()
  registrar("F07","Actualización con versiones",paste(nrow(S$observaciones),"reportes HTML;",nrow(S$recientes),"horas operativas"),"Se conservan HTML originales, URL, fecha de consulta y SHA256 por corrida. El pronóstico académico se mantiene separado del proveedor y del ajuste experimental.")
  generar_figuras("F07");finalizar_fase("F07")
}
