# GALERIA CIENTIFICA | Diez figuras interpretables por fase, ID estable
# Cada figura tiene título, explicación, fuente y ejecución. Los datos se agregan
# solo para visualizar; el dataset original nunca se reduce para aparentar calidad.
generar_figuras <- function(fase) {
  dd<-S$diario %||% data.table();hh<-S$horario;plots<-list()
  agregar<-function(p,t,e){plots[[length(plots)+1]]<<-list(p=p,t=t,e=e)}
  barras<-function(d,x,y,fill=x)ggplot(d,aes(x=.data[[x]],y=.data[[y]],fill=.data[[fill]]))+geom_col(show.legend=FALSE)+scale_fill_viridis_d(option="plasma",end=.85)+labs(x=NULL,y=y)
  linea<-function(d,x,y,group=NULL){d<-copy(d);if(inherits(d[[y]],"ts"))d[,(y):=as.numeric(get(y))];p<-ggplot(d,aes(x=.data[[x]],y=.data[[y]]));if(!is.null(group))p<-p+aes(colour=.data[[group]]) else p<-p+aes(group=1);p+geom_line(linewidth=.5)+labs(x=NULL,y=y)}
  if(fase=="F01"){
    z<-hh[,.(horas=.N),by=ubicacion];agregar(barras(z,"ubicacion","horas"),"Volumen por ubicación","La unidad de registro es una ubicación y una hora.")
    z<-hh[,.(inicio=min(fecha_hora),fin=max(fecha_hora)),by=ubicacion];agregar(ggplot(z,aes(y=ubicacion,colour=ubicacion))+geom_segment(aes(x=inicio,xend=fin,yend=ubicacion),linewidth=5),"Cobertura temporal","Las seis ubicaciones comparten el periodo histórico.")
    vv<-c("temperature_2m","relative_humidity_2m","precipitation","pressure_msl","wind_speed_10m");z<-data.table(variable=vv,value=vapply(vv,function(v)sum(!is.na(hh[[v]])),numeric(1)));agregar(barras(z,"variable","value"),"Disponibilidad por variable","Conteo de valores presentes antes de la limpieza.")
    z<-data.table(fuente=c("ERA5 horario","Niño mensual","Operativo horario"),registros=c(nrow(hh),nrow(S$nino),nrow(S$recientes)));agregar(barras(z,"fuente","registros"),"Fuentes con frecuencias distintas","Los conteos no representan el mismo soporte temporal.")
    z<-hh[,.(registros=.N),by=.(anio=format(fecha,"%Y"))];agregar(barras(z,"anio","registros"),"Registros por año","El año final es parcial.")
    z<-hh[fecha<=min(fecha)+6,.(n=.N),by=.(dia=format(fecha,"%a"),hora=format(fecha_hora,"%H"))];agregar(ggplot(z,aes(hora,dia,fill=n))+geom_tile()+scale_fill_viridis_c(),"Primera semana de cobertura","Una celda representa disponibilidad, no intensidad de lluvia.")
    geo<-jsonlite::fromJSON("05_Dashboard/www/mapa/region.geojson",simplifyVector=FALSE)
    pol<-rbindlist(lapply(seq_along(geo$features),function(i){g<-geo$features[[i]];co<-if(g$geometry$type=="Polygon")list(g$geometry$coordinates) else g$geometry$coordinates;rbindlist(lapply(seq_along(co),function(j){xy<-do.call(rbind,lapply(co[[j]][[1]],unlist));data.table(lon=xy[,1],lat=xy[,2],grupo=paste(i,j),pais=g$properties$ADMIN)}))}))
    refs<-copy(UBICACIONES);refs[,derecha:=ubicacion %in% c("Cajamarca","Lima")];refs[,lx:=lon+ifelse(derecha,.8,-.8)];refs[,ly:=lat+fifelse(ubicacion=="Chiclayo",.3,fifelse(ubicacion=="Trujillo",-.3,0))]
    agregar(ggplot()+geom_polygon(data=pol,aes(lon,lat,group=grupo),fill="#f7f0e4",colour="#b3a3af",linewidth=.3)+geom_segment(data=refs,aes(x=lon,y=lat,xend=lx,yend=ly),colour="#887c8c",linewidth=.25)+geom_point(data=refs,aes(lon,lat,colour=ubicacion),size=3)+coord_quickmap(xlim=c(-84,-68),ylim=c(-19,0))+labs(x="Longitud",y="Latitud",colour="Referencia"),"Ubicaciones de referencia","Coordenadas solicitadas; no son estaciones SENAMHI.")
    z<-data.table(variable=c("Temperatura","Humedad","Lluvia","Presión","Viento"),campos=1);agregar(barras(z,"variable","campos"),"Contrato de cinco variables","Las unidades están documentadas en el diccionario.")
    agregar(linea(S$nino[is.finite(nino12_anomalia_c)],"fecha","nino12_anomalia_c"),"Índice Niño 1+2 completo","Anomalías mensuales NOAA; los meses no publicados permanecen ausentes.")
    z<-data.table(archivo=c("CSV consolidado","JSON originales"),MB=c(file.info(CFG$historico)$size/1e6,sum(file.info(list.files("01_Datos/Originales/ERA5",full.names=TRUE))$size)/1e6));agregar(barras(z,"archivo","MB"),"Tamaño de las entradas","Conservar originales permite verificar la transformación.")
  }
  if(fase=="F02"){
    agregar(barras(S$calidad,"variable","nulos"),"Valores ausentes originales","Cero significa integridad, no exactitud meteorológica.")
    agregar(barras(S$continuidad,"ubicacion","saltos"),"Saltos de la secuencia horaria","Se exige un intervalo de 3.600 segundos.")
    agregar(barras(S$continuidad,"ubicacion","duplicadas"),"Duplicados por clave","Clave compuesta: ubicación y hora.")
    z<-dd[,.(dias=.N,completos=sum(horas==24)),by=ubicacion];agregar(barras(z,"ubicacion","completos"),"Días completos","La agregación requiere 24 registros horarios.")
    agregar(ggplot(hh,aes(temperature_2m,fill=ubicacion))+geom_histogram(bins=50,show.legend=FALSE)+facet_wrap(~ubicacion,scales="free_y"),"Rango térmico conservado","No se recortan colas por percentiles.")
    agregar(ggplot(hh[precipitation>0],aes(precipitation,fill=ubicacion))+geom_histogram(bins=40,show.legend=FALSE)+scale_x_log10()+facet_wrap(~ubicacion,scales="free_y"),"Lluvia horaria positiva","Escala logarítmica; los ceros se excluyen solo de esta figura.")
    agregar(ggplot(hh,aes(ubicacion,relative_humidity_2m,fill=ubicacion))+geom_boxplot(show.legend=FALSE,outlier.alpha=.15),"Humedad y límites físicos","Valores en porcentaje entre 0 y 100.")
    agregar(ggplot(hh,aes(ubicacion,pressure_msl,fill=ubicacion))+geom_boxplot(show.legend=FALSE,outlier.alpha=.15),"Presión reducida al mar","No equivale a presión local del aeropuerto.")
    agregar(ggplot(hh,aes(ubicacion,wind_speed_10m,fill=ubicacion))+geom_boxplot(show.legend=FALSE,outlier.alpha=.15),"Distribución del viento","Velocidad en km/h, a diez metros.")
    z<-dd[,.(dias_faltantes=sum(is.na(temperatura)|is.na(lluvia))),by=ubicacion];agregar(barras(z,"ubicacion","dias_faltantes"),"Resultado de la agregación","Un día incompleto queda ausente; nunca se convierte en lluvia cero.")
  }
  if(fase=="F03"){
    agregar(linea(dd,"fecha","temperatura","ubicacion")+facet_wrap(~ubicacion,ncol=2),"Temperatura diaria","Media de 24 horas de cada celda ERA5.")
    agregar(linea(dd,"fecha","lluvia","ubicacion")+facet_wrap(~ubicacion,ncol=2,scales="free_y"),"Precipitación diaria","Suma horaria en mm; escalas por ubicación.")
    agregar(ggplot(dd,aes(factor(mes),temperatura,fill=ubicacion))+geom_boxplot(outlier.shape=NA)+facet_wrap(~ubicacion)+labs(x="Mes"),"Temporadas térmicas","La distribución mensual permite comparar el ciclo anual.")
    z<-dd[,.(lluvia=mean(lluvia)),by=.(ubicacion,mes)];agregar(barras(z,"mes","lluvia","ubicacion")+facet_wrap(~ubicacion),"Ciclo mensual de lluvia","Promedio diario dentro de cada mes; incluye años completos y parciales.")
    z<-dd[,.(temperatura=mean(temperatura)),by=.(ubicacion,anio,mes)];agregar(ggplot(z,aes(factor(mes),factor(anio),fill=temperatura))+geom_tile()+facet_wrap(~ubicacion)+scale_fill_viridis_c(name="Temperatura °C")+labs(x="Mes",y="Año"),"Calendario térmico","Cada celda resume un mes y una ubicación; temperatura en °C.")
    agregar(ggplot(dd,aes(ubicacion,lluvia,fill=ubicacion))+geom_boxplot(outlier.alpha=.1,show.legend=FALSE)+scale_y_continuous(trans="log1p"),"Asimetría de la precipitación","Transformación log1p admite días sin lluvia.")
    z<-hh[,.(temperatura=mean(temperature_2m)),by=.(ubicacion,hora=as.integer(format(fecha_hora,"%H")))];agregar(linea(z,"hora","temperatura","ubicacion"),"Ciclo térmico horario","Horas locales de Perú, UTC-05.")
    z<-dd[,.(porcentaje=100*mean(lluvia>=1)),by=ubicacion];agregar(barras(z,"ubicacion","porcentaje"),"Frecuencia de días lluviosos","Umbral descriptivo: al menos 1 mm por día.")
    z<-dd[order(-lluvia)][1:20];agregar(ggplot(z,aes(reorder(paste(fecha,ubicacion),lluvia),lluvia,fill=ubicacion))+geom_col()+coord_flip()+labs(x=NULL),"Veinte días con mayor lluvia","Extremos preservados para análisis y contraste documental.")
    z<-dd[,.(temperatura=mean(temperatura),lluvia=mean(lluvia),humedad=mean(humedad),viento=mean(viento)),by=.(ubicacion,mes)];agregar(ggplot(z,aes(humedad,lluvia,colour=ubicacion,size=viento))+geom_point(alpha=.7),"Clima mensual multivariable","Relación descriptiva; no identifica causalidad.")
  }
  if(fase=="F04"){
    z<-copy(S$descomposicion);for(nn in names(z))if(inherits(z[[nn]],"ts"))set(z,j=nn,value=as.numeric(z[[nn]]))
    for(v in c("original","tendencia","estacional","residuo"))agregar(linea(z,"fecha",v),paste("STL Piura:",v),"Solo datos hasta 2023; descomposición descriptiva del pasado.")
    agregar(ggplot(S$acf,aes(rezago,acf))+geom_col(fill="#087f8c"),"Autocorrelación del residuo","Persistencia residual después de retirar tendencia y ciclo anual.")
    agregar(ggplot(S$pacf,aes(rezago,pacf))+geom_col(fill="#7136a6"),"Autocorrelación parcial","Diagnóstico orientativo; no selecciona modelos con la prueba final.")
    agregar(linea(S$asociaciones,"rezago_meses","temp_cor","ubicacion"),"Temperatura y Niño 1+2 rezagado","Se retiró la media mensual usando el periodo de calibración.")
    agregar(linea(S$asociaciones,"rezago_meses","lluvia_cor","ubicacion"),"Lluvia y Niño 1+2 rezagado","Correlaciones exploratorias, sensibles a extremos y autocorrelación.")
    agregar(ggplot(S$mensual_calibracion,aes(nino12_anomalia_c,lluvia_anom,colour=ubicacion))+geom_point(alpha=.65)+facet_wrap(~ubicacion,scales="free_y"),"Anomalías de lluvia y SST","Asociación contemporánea; no es una prueba de causalidad.")
    agregar(linea(S$mensual_calibracion[ubicacion=="Piura"],"fecha","nino12_anomalia_c"),"Contexto oceánico de calibración","Índice Niño 1+2, distinto del ONI y del ICEN peruano.")
  }
  if(fase=="F05"){
    a<-S$anomalias
    agregar(linea(a[ubicacion=="Piura"],"fecha","z_robusto")+geom_hline(yintercept=c(-3,3),linetype=2,colour="#b51235"),"Temperatura fuera de referencia","Umbral robusto absoluto mayor que tres; referencia hasta 2023.")
    agregar(ggplot(a,aes(z_robusto,fill=periodo))+geom_histogram(bins=60,position="identity",alpha=.5),"Distribución del residuo robusto","Comparación calibración y periodo posterior.")
    z<-a[,.(eventos=sum(anomalia_temp)),by=.(ubicacion,periodo)];agregar(barras(z,"ubicacion","eventos","periodo"),"Anomalías térmicas por ubicación","Una señal estadística no confirma una emergencia.")
    z<-a[,.(eventos=sum(anomalia_lluvia)),by=ubicacion];agregar(barras(z,"ubicacion","eventos"),"Lluvias extremas respecto del pasado","Percentil 99 de 2015–2023 y más de 1 mm.")
    z<-a[,.(eventos=sum(anomalia_temp|anomalia_lluvia)),by=.(ubicacion,anio)];agregar(ggplot(z,aes(anio,ubicacion,fill=eventos))+geom_tile()+scale_fill_viridis_c(),"Calendario de anomalías","Recuento anual; último año parcial.")
    agregar(ggplot(a[ubicacion=="Piura"],aes(fecha,lluvia))+geom_line(colour="#007f8b")+geom_hline(aes(yintercept=umbral_lluvia),linetype=2,colour="#b51235"),"Umbral pluviométrico de Piura","La línea roja se calcula únicamente con el pasado de calibración.")
    agregar(ggplot(a,aes(referencia_temp,temperatura,colour=ubicacion))+geom_point(alpha=.15)+geom_abline(slope=1,intercept=0),"Observado en reanálisis frente a referencia","Desviación respecto de armónicos y tendencia del periodo base.")
    z<-a[,.(simultaneas=sum(anomalia_temp&anomalia_lluvia)),by=ubicacion];agregar(barras(z,"ubicacion","simultaneas"),"Coincidencia de señales","Coincidencia no significa que una variable cause la otra.")
    z<-a[order(-abs(z_robusto))][1:20];agregar(ggplot(z,aes(reorder(paste(fecha,ubicacion),z_robusto),z_robusto,fill=ubicacion))+geom_col()+coord_flip()+labs(x=NULL),"Mayores desviaciones térmicas","Se conservan en el dataset; revisar fuente y contexto.")
    z<-a[,.(porcentaje=100*mean(anomalia_temp)),by=.(ubicacion,mes)];agregar(ggplot(z,aes(mes,ubicacion,fill=porcentaje))+geom_tile()+scale_fill_viridis_c(),"Estacionalidad de las señales térmicas","Porcentaje de días; no una probabilidad validada de desastre.")
  }
  if(fase=="F06"){
    m<-S$metricas;p<-S$predicciones
    z<-m[particion=="validacion",.(MAE=mean(MAE)),by=.(metodo,variable)];agregar(barras(z,"metodo","MAE","variable")+facet_wrap(~variable,scales="free_y")+coord_flip(),"Selección por MAE de validación","Tres orígenes previos; escalas propias de cada variable.")
    z<-m[particion=="prueba",.(MAE=mean(MAE)),by=.(metodo,variable)];agregar(barras(z,"metodo","MAE","variable")+facet_wrap(~variable,scales="free_y")+coord_flip(),"Prueba final reservada","No se usa para seleccionar el ganador.")
    agregar(ggplot(m[particion=="prueba"],aes(metodo,RMSE,fill=metodo))+geom_col()+facet_wrap(~ubicacion+variable,scales="free_y")+theme(axis.text.x=element_blank()),"RMSE por ciudad y variable","Penaliza errores grandes; comparar en la misma unidad.")
    z<-p[,.(MAE=mean(abs(real-predicho))),by=.(horizonte,metodo,variable,particion)];agregar(linea(z[particion=="validacion"],"horizonte","MAE","metodo")+facet_wrap(~variable,scales="free_y"),"Error según horizonte","Pronóstico recursivo a 28 días; no se incorporan valores reales intermedios.")
    z<-p[ubicacion=="Piura" & variable=="temperatura" & particion=="prueba"];agregar(linea(z,"fecha","predicho","metodo")+geom_line(aes(y=real),colour="#111827",linewidth=1),"Piura: temperatura de prueba","La línea negra es el reanálisis de referencia reservado.")
    z<-p[ubicacion=="Piura" & variable=="lluvia" & particion=="prueba"];agregar(linea(z,"fecha","predicho","metodo")+geom_line(aes(y=real),colour="#111827",linewidth=1),"Piura: lluvia de prueba","El modelo puede perder frente a una referencia sencilla.")
    agregar(ggplot(p[particion=="prueba"],aes(real,predicho,colour=metodo))+geom_point(alpha=.35)+geom_abline(slope=1,intercept=0)+facet_wrap(~variable,scales="free"),"Calibración de valores puntuales","Cercanía a la diagonal indica menor error.")
    z<-copy(p[particion=="validacion"]);z[,error:=real-predicho];agregar(ggplot(z,aes(error,fill=metodo))+geom_density(alpha=.3)+facet_wrap(~variable,scales="free"),"Errores de validación","Distribuciones usadas para bandas empíricas, no garantías.")
    agregar(ggplot(m[particion=="prueba"],aes(metodo,sesgo,fill=metodo))+geom_col()+facet_wrap(~variable,scales="free_y")+coord_flip(),"Sesgo en prueba","Positivo: sobreestimación; negativo: subestimación.")
    z<-S$ganadores[,.(selecciones=.N),by=.(metodo,variable)];agregar(barras(z,"metodo","selecciones","variable")+coord_flip(),"Métodos seleccionados","Se elige por ciudad y variable; no se impone machine learning.")
  }
  if(fase=="F07"){
    o<-S$observaciones;r<-S$recientes;f<-S$pronostico
    if(!nrow(o))o<-data.table(ubicacion="Sin acceso HTML",temperature_2m=NA_real_,relative_humidity_2m=NA_real_,edad_horas=NA_real_,vigente=FALSE)
    agregar(barras(o,"ubicacion","temperature_2m"),"Temperatura extraída del HTML","Reporte aeroportuario, distinto de una media diaria y de ERA5.")
    agregar(barras(o,"ubicacion","relative_humidity_2m"),"Humedad del reporte HTML","Solo valores que el portal publica y el parser logra extraer.")
    agregar(barras(o,"ubicacion","edad_horas"),"Antigüedad del reporte","Valores negativos señalan una fecha reportada posterior a la consulta.")
    agregar(linea(r[ubicacion=="Piura"],"fecha_hora_peru","temperature_2m")+theme(axis.text.x=element_blank()),"Snapshot operativo de Piura","Incluye estimaciones archivadas y pronósticos del proveedor.")
    agregar(linea(r[ubicacion=="Piura"],"fecha_hora_peru","precipitation")+theme(axis.text.x=element_blank()),"Lluvia operativa horaria","Es salida de un modelo externo, no observación confirmada.")
    agregar(linea(f[variable=="temperatura"],"fecha","predicho","ubicacion"),"Pronóstico académico de temperatura","El origen es el último día ERA5 disponible; el horizonte total se muestra.")
    agregar(linea(f[variable=="lluvia"],"fecha","predicho","ubicacion"),"Pronóstico académico de lluvia","Valores no negativos; acumulación diaria estimada.")
    agregar(ggplot(f[ubicacion=="Piura" & variable=="temperatura"],aes(fecha,predicho))+geom_ribbon(aes(ymin=inferior,ymax=superior),fill="#9367c9",alpha=.25)+geom_line(colour="#b51235"),"Banda empírica de temperatura","Amplitud basada en errores de validación de 1–28 días; no cobertura garantizada.")
    w<-S$riesgo[fecha>hoy_peru()];agregar(ggplot(w,aes(fecha,lluvia_mm,fill=ubicacion))+geom_col(show.legend=FALSE)+geom_hline(aes(yintercept=p99_lluvia),colour="#b86c68",linetype="dotted")+facet_wrap(~ubicacion,scales="free_y")+labs(x=NULL,y="Lluvia prevista (mm/día)"),"Siete días de lluvia y referencia histórica","Previsión del proveedor; la línea es P99 histórico, no nivel de inundación.")
    z<-RUN$fuentes[,.(consultas=.N),by=.(tipo,estado)];agregar(barras(z,"tipo","consultas","estado"),"Estado real de las extracciones","Los fallos de red o estructura se conservan en la bitácora.")
  }
  if(fase=="F09"){
    z<-RUN$figuras[,.(figuras=.N),by=fase];agregar(barras(z,"fase","figuras"),"Figuras producidas antes del cierre","La fase de cierre añadirá sus diez figuras.")
    z<-RUN$pasos[,.(pasos=.N),by=fase];agregar(barras(z,"fase","pasos"),"Trazabilidad de pasos","Cada registro incluye resultado y justificación.")
    z<-RUN$pasos[,.(eventos=.N),by=estado];agregar(barras(z,"estado","eventos"),"Estados de ejecución","Las advertencias no se esconden como éxitos.")
    z<-RUN$fuentes[,.(consultas=.N),by=tipo];agregar(barras(z,"tipo","consultas"),"Origen de las consultas en línea","Scraping HTML y API aparecen identificados por separado.")
    agregar(ggplot(S$versiones,aes(bytes/1e6))+geom_histogram(bins=25,fill="#6f3fa8"),"Tamaños de archivos versionados","SHA256 permite identificar cambios de entradas y scripts.")
    z<-S$ganadores[,.(modelos=.N),by=variable];agregar(barras(z,"variable","modelos"),"Modelos finales por objetivo","Un modelo elegido por ubicación y variable.")
    z<-data.table(tipo=c("Histórico","Niño mensual","Operativo","METAR","Previsión diaria","Sismos"),filas=c(nrow(hh),nrow(S$nino),nrow(S$recientes),nrow(S$observaciones),nrow(S$semana),nrow(S$sismos)));agregar(barras(z,"tipo","filas"),"Composición del CSV unificado","Las unidades de observación son diferentes; no sumarlas como réplicas.")
    z<-S$metricas[particion=="prueba",.(evaluaciones=.N),by=variable];agregar(barras(z,"variable","evaluaciones"),"Evaluaciones en prueba","Cuatro métodos por ciudad; selección realizada antes.")
    z<-S$anomalias[,.(porcentaje=100*mean(anomalia_temp|anomalia_lluvia)),by=ubicacion];agregar(barras(z,"ubicacion","porcentaje"),"Señales para investigar","Un porcentaje de señales no equivale a una tasa de desastres.")
    z<-data.table(capa=c("Histórico","Diario","Mensual","Modelos","Scraping","Bitácora"),disponible=1);agregar(barras(z,"capa","disponible"),"Cadena de evidencia","Cada capa conserva su significado, archivo y versión.")
  }
  stopifnot(length(plots)==10L)
  for(i in seq_along(plots))figura(plots[[i]]$p,fase,i,plots[[i]]$t,plots[[i]]$e)
}
