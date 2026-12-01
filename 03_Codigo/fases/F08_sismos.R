# F08 | CATÁLOGO SÍSMICO 2015–ACTUALIDAD Y ENTORNO DE PERÚ
# Dominio: latitud -20 a 1; longitud -84 a -68. Incluye mar y países vecinos.
# Se descargan eventos reportados M>=2.5; las comparaciones temporales usan M>=4.
# No se asume catálogo completo a M4 ni igualdad entre tipos de magnitud.
haversine_km <- function(lon1,lat1,lon2,lat2) {
  rad<-pi/180;a<-sin((lat2-lat1)*rad/2)^2+cos(lat1*rad)*cos(lat2*rad)*sin((lon2-lon1)*rad/2)^2
  6371*2*atan2(sqrt(pmin(1,a)),sqrt(pmax(0,1-a)))
}
fase_08 <- function() {
  iniciar_fase("F08")
  archivos<-list.files("01_Datos/Originales/Extension_V2",pattern="^usgs_[0-9]{4}[.]csv$",full.names=TRUE)
  stopifnot(length(archivos)>=3L)
  lista<-lapply(archivos,leer_csv)
  if(file.exists("01_Datos/Preparados/sismos_usgs_2015_actual.csv"))lista[[length(lista)+1]]<-leer_csv("01_Datos/Preparados/sismos_usgs_2015_actual.csv")
  # Ventana reciente, siempre con su consulta y respaldo originales.
  url<-paste0("https://earthquake.usgs.gov/fdsnws/event/1/query?format=csv&starttime=",format(Sys.time()-30*86400,"%Y-%m-%dT%H:%M:%S",tz="UTC"),"&minlatitude=-20&maxlatitude=1&minlongitude=-84&maxlongitude=-68&minmagnitude=2.5&eventtype=earthquake&orderby=time-asc&limit=20000")
  dest<-file.path(RUN$dir,"descargas/sismos_recientes_usgs.csv")
  if(peticion(url,dest,"API_catalogo_sismico_USGS"))lista[[length(lista)+1]]<-leer_csv(dest) else registrar("F08","Consulta reciente no disponible","Se conserva el catálogo local con sus fechas originales","No se fabrican eventos ni se interpreta la falta de respuesta como ausencia de sismos.","ADVERTENCIA")
  q<-rbindlist(lista,fill=TRUE)
  # Descartar columnas derivadas del cache antes de recalcularlas: evita sufijos .x/.y en consultas sucesivas.
  q<-q[,names(lista[[1]]),with=FALSE]
  # Una revisión actualiza el mismo ID, nunca se cuenta como otro sismo.
  setorderv(q,c("id","updated"));q<-unique(q,by="id",fromLast=TRUE);setorder(q,time)
  q[,instante:=as.POSIXct(time,format="%Y-%m-%dT%H:%M:%OSZ",tz="UTC")]
  stopifnot(!anyNA(q$instante),!anyDuplicated(q$id),all(q$latitude>=-20&q$latitude<=1),all(q$longitude>=-84&q$longitude<=-68),all(q$instante<=Sys.time()+60))
  q[,':='(fecha=as.IDate(instante,tz="America/Lima"),fecha_hora_peru=format(instante,"%Y-%m-%dT%H:%M:%S",tz="America/Lima"),dias_desde_hoy=as.numeric(difftime(Sys.time(),instante,units="days")))]
  distancias<-rbindlist(lapply(seq_len(nrow(UBICACIONES)),function(i){u<-UBICACIONES[i];data.table(id=q$id,ubicacion=u$ubicacion,distancia_km=haversine_km(q$longitude,q$latitude,u$lon,u$lat),magnitud=q$mag,profundidad_km=q$depth,fecha=q$fecha,time=q$time,estado=q$status,tipo_magnitud=q$magType)}))
  cercana<-distancias[order(distancia_km),.SD[1],by=id][,.(id,ciudad_cercana=ubicacion,distancia_ciudad_km=distancia_km)]
  q<-merge(q,cercana,by="id",all.x=TRUE);setorder(q,time);q[,instante:=NULL]
  S$sismos<-q;S$sismos_ciudad<-distancias
  calendario<-data.table(fecha=seq(as.IDate("2015-01-01"),as.IDate(hoy_peru()),by="day"))
  c<-merge(calendario,q[mag>=4,.(eventos=.N,max_magnitud=max(mag),mediana_profundidad=median(depth,na.rm=TRUE)),by=fecha],by="fecha",all.x=TRUE)
  c[is.na(eventos),eventos:=0L];c[,conteo_7d:=frollsum(eventos,7,align="right")];S$sismos_diarios<-c
  escribir_csv(q,"01_Datos/Preparados/sismos_usgs_2015_actual.csv");escribir_csv(q,file.path(RUN$dir,"catalogo_sismos.csv"));escribir_csv(distancias,file.path(RUN$dir,"sismos_distancia_ciudades.csv"));escribir_csv(c,file.path(RUN$dir,"sismos_diarios.csv"))
  registrar("F08","Catálogo histórico completo",paste(nrow(q),"eventos únicos;",min(q$fecha),"a",max(q$fecha)),"Se incluyen todos los reportes descargados dentro del recuadro; no se etiqueta el conjunto como exclusivamente peruano.",archivo=file.path(RUN$dir,"catalogo_sismos.csv"))
  registrar("F08","Control de cobertura",paste(sum(q$mag>=4),"eventos M≥4 para comparar series"),"El umbral reduce heterogeneidad de detección; no demuestra completitud. Hay tipos de magnitud distintos y el último año es parcial.")
  registrar("F08","Cercanía geográfica",paste(nrow(distancias),"distancias geodésicas calculadas"),"La distancia epicentral a seis referencias no mide intensidad ni daños. Profundidad, suelo, construcción y exposición son factores distintos.")
  registrar("F08","Alcance físico","Seguimiento sísmico independiente de El Niño","La temperatura oceánica no se utiliza para anunciar lugar, hora o magnitud del próximo terremoto. Fuente: USGS earthquake prediction / earthquake weather.")
  # Diez figuras reales, cada una con una pregunta diferente.
  plots<-list();add<-function(p,t,e)plots[[length(plots)+1]]<<-list(p=p,t=t,e=e)
  z<-c[,.(eventos=sum(eventos)),by=.(mes=as.IDate(format(fecha,"%Y-%m-01")))]
  add(ggplot(z,aes(mes,eventos))+geom_area(fill="#e7a055",alpha=.35)+geom_line(colour="#b45425",linewidth=.7)+labs(x=NULL,y="Eventos M≥4 / mes"),"Actividad sísmica mensual","Perú y entorno: conteos M≥4; el último mes es parcial, no una tendencia confirmada.")
  add(ggplot(c[is.finite(conteo_7d)],aes(fecha,conteo_7d))+geom_line(colour="#764c9b",linewidth=.5)+labs(x=NULL,y="Eventos en siete días"),"Ventanas móviles de actividad","Una concentración temporal de eventos no anuncia un terremoto futuro.")
  add(ggplot(q,aes(mag))+geom_histogram(binwidth=.2,fill="#b45425",colour="#fff7ec")+labs(x="Magnitud reportada",y="Eventos"),"Distribución de magnitudes reportadas","Se conservan magType y estado de revisión; magnitudes no homogeneizadas.")
  z<-q[,.(eventos=.N),by=.(profundidad=cut(depth,c(-Inf,70,300,Inf),labels=c("Superficial <70 km","Intermedia 70–300 km","Profunda >300 km"),right=FALSE))]
  add(ggplot(z,aes(profundidad,eventos,fill=profundidad))+geom_col(show.legend=FALSE)+scale_fill_manual(values=c("#d96649","#9775bb","#369399"))+labs(x=NULL,y="Eventos"),"La profundidad cambia la lectura","Estas categorías describen el foco; por sí solas no estiman el daño en superficie.")
  add(ggplot(q,aes(depth,mag,colour=magType))+geom_point(alpha=.5,size=1.8)+labs(x="Profundidad (km)",y="Magnitud",colour="Tipo"),"Magnitud y profundidad","Dos dimensiones diferentes del evento; se muestra el tipo de magnitud del catálogo.")
  geo<-jsonlite::fromJSON("05_Dashboard/www/mapa/region.geojson",simplifyVector=FALSE)
  pol<-rbindlist(lapply(seq_along(geo$features),function(i){g<-geo$features[[i]];co<-if(g$geometry$type=="Polygon")list(g$geometry$coordinates) else g$geometry$coordinates;rbindlist(lapply(seq_along(co),function(j){xy<-do.call(rbind,lapply(co[[j]][[1]],unlist));data.table(lon=xy[,1],lat=xy[,2],grupo=paste(i,j),pais=g$properties$ADMIN)}))}))
  add(ggplot()+geom_polygon(data=pol,aes(lon,lat,group=grupo),fill="#f2ddcd",colour="#b8a18e",linewidth=.3)+geom_point(data=q,aes(longitude,latitude,size=mag,colour=depth),alpha=.5)+coord_quickmap(xlim=c(-84,-68),ylim=c(-20,1))+scale_colour_gradientn(colours=c("#d05a47","#ad81b6","#1c7e8c"))+labs(x="Longitud",y="Latitud",size="Magnitud",colour="Profundidad km"),"Epicentros y territorio","El recuadro incluye mar y países vecinos. El tamaño representa magnitud y el color profundidad.")
  z<-distancias[magnitud>=4 & distancia_km<=200,.(eventos=.N),by=ubicacion]
  add(ggplot(z,aes(reorder(ubicacion,eventos),eventos,fill=ubicacion))+geom_col(show.legend=FALSE)+coord_flip()+labs(x=NULL,y="Eventos M≥4 a ≤200 km"),"Eventos cercanos a las ciudades","Un mismo sismo puede quedar a 200 km de varias ciudades; estos conteos no se suman como eventos únicos.")
  z<-q[,.(maximo=max(mag),eventos=.N),by=.(anio=format(fecha,"%Y"))]
  add(ggplot(z,aes(anio,maximo,group=1))+geom_line(colour="#734b91")+geom_point(aes(size=eventos),colour="#b45425")+labs(x=NULL,y="Mayor magnitud reportada",size="Eventos"),"Máxima magnitud de cada año","El máximo anual observado no es el máximo que podría ocurrir en el futuro.")
  tiempos<-as.POSIXct(q[mag>=4]$time,format="%Y-%m-%dT%H:%M:%OSZ",tz="UTC");z<-data.table(horas=as.numeric(diff(tiempos),units="hours"));z<-z[horas>0]
  add(ggplot(z,aes(horas))+geom_histogram(bins=40,fill="#3b8c94",colour="#eef8f6")+scale_x_log10()+labs(x="Horas entre eventos M≥4 (escala log)",y="Intervalos"),"Tiempo entre eventos","No hay un reloj regular: el tiempo transcurrido no fija la fecha del próximo sismo.")
  z<-c[,.(eventos=sum(eventos)),by=.(anio=as.integer(format(fecha,"%Y")),mes=as.integer(format(fecha,"%m")))]
  add(ggplot(z,aes(mes,factor(anio),fill=eventos))+geom_tile(colour="#fff7ec")+scale_fill_gradientn(colours=c("#fff3df","#e89e67","#9e3f42","#472744"))+labs(x="Mes",y="Año",fill="Eventos"),"Calendario de actividad reportada","M≥4; comparar cobertura antes de atribuir cambios a procesos físicos.")
  for(i in seq_along(plots))figura(plots[[i]]$p,"F08",i,plots[[i]]$t,plots[[i]]$e)
  finalizar_fase("F08")
}
