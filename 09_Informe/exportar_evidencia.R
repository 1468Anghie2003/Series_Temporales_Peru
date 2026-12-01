# Exportación de evidencia para el informe. No entrena ni modifica los modelos.
setwd("C:/Users/HP/Desktop/SeriesTiempo")
Sys.setenv(CLI_NO_THREAD="true");.libPaths(c("Herramientas/R_libs",.libPaths()))
library(data.table);library(jsonlite)
source("03_Codigo/config.R",encoding="UTF-8")
meta<-fromJSON("04_Resultados/ultima_ejecucion.json");s<-readRDS(meta$estado)
h<-fread(CFG$historico,showProgress=FALSE);d<-s$diario;a<-s$anomalias
tipos<-s$composicion_dataset
regiones<-d[,.(dias=.N,temp_media=mean(temperatura),temp_sd=sd(temperatura),temp_min=min(temperatura),temp_max=max(temperatura),lluvia_media=mean(lluvia),lluvia_sd=sd(lluvia),lluvia_total=sum(lluvia),lluvia_max=max(lluvia),dias_lluvia=sum(lluvia>=1),porcentaje_lluvia=100*mean(lluvia>=1),humedad_media=mean(humedad),viento_medio=mean(viento)),by=ubicacion]
horas<-h[,.(registros=.N,temp_min=min(temperature_2m),temp_max=max(temperature_2m),lluvia_max=max(precipitation),cero_lluvia=sum(precipitation==0)),by=ubicacion]
ciclos<-d[,.(temp_media=mean(temperatura),lluvia_media=mean(lluvia)),by=.(ubicacion,mes)]
anual<-d[,.(dias=.N,temperatura=mean(temperatura),lluvia=sum(lluvia)),by=.(ubicacion,anio)]
anoms<-a[,.(dias=.N,senales_temp=sum(anomalia_temp),senales_lluvia=sum(anomalia_lluvia),calidas=sum(z_robusto>3),frias=sum(z_robusto< -3),umbral=umbral_lluvia[1],max_z=max(z_robusto),min_z=min(z_robusto),max_abs_z=max(abs(z_robusto))),by=.(ubicacion,periodo)]
anoms_anio<-a[,.(temp=sum(anomalia_temp),lluvia=sum(anomalia_lluvia)),by=.(ubicacion,anio)]
m<-merge(s$metricas[particion=="prueba"],s$ganadores[,.(ubicacion,variable,metodo)],by=c("ubicacion","variable","metodo"))
q<-merge(s$predicciones[particion=="prueba"],s$ganadores[,.(ubicacion,variable,metodo)],by=c("ubicacion","variable","metodo"));q<-merge(q,s$calibracion_intervalos,by=c("ubicacion","variable"));cov<-q[,.(cubiertos=sum(abs(real-predicho)<=q90),dias=.N,cobertura=mean(abs(real-predicho)<=q90)*100),by=.(ubicacion,variable)]
models<-readRDS(s$modelos_path);params<-rbindlist(lapply(names(models),function(n){x<-models[[n]];data.table(clave=n,metodo=x$metodo,inicio=as.character(min(x$fecha)),fin=as.character(max(x$fecha)),n_historia=length(x$y),convergencia=if(x$metodo=="Armonicos_AR1")x$modelo$code else NA_integer_,ar1=if(x$metodo=="Armonicos_AR1")unname(x$modelo$coef["ar1"]) else NA_real_,sigma2=if(x$metodo=="Armonicos_AR1")x$modelo$sigma2 else NA_real_,n_bosque=if(x$metodo=="Bosque_recursivo")x$modelo$num.samples else NA_integer_)}))
ss<-s$sismos
seis_anio<-ss[,.(eventos=.N,m4=sum(mag>=4),mmax=max(mag),prof_med=median(depth)),by=.(anio=as.integer(substr(fecha,1,4)))]
seis_tipo<-ss[,.(eventos=.N),by=magType];seis_prof<-ss[,.(superficiales=sum(depth<70),intermedios=sum(depth>=70&depth<300),profundos=sum(depth>=300))]
datos<-list(meta=meta,version=s$version,fecha_consulta=s$fecha_ejecucion,filas_entrega=s$filas_entrega,bytes_entrega=file.info(s$ruta_entrega)$size,modelos_path=s$modelos_path,ubicaciones=UBICACIONES,calidad=s$calidad,continuidad=s$continuidad,regiones=regiones,horas=horas,ciclos=ciclos,anual=anual,nino=s$nino,asociaciones=s$asociaciones,descomposicion=as.data.frame(s$descomposicion),acf=s$acf,pacf=s$pacf,mensual=s$mensual,mensual_calibracion=s$mensual_calibracion,anomalias_resumen=anoms,anomalias_anuales=anoms_anio,anomalias_top_lluvia=head(a[order(-lluvia)],20),anomalias_top_temp=head(a[order(-abs(z_robusto))],20),episodios=s$episodios,metricas=s$metricas,ganadores=s$ganadores,seleccion_prueba=m,predicciones=s$predicciones,intervalos=s$calibracion_intervalos,cobertura=cov,contrastes=s$pruebas_modelos,parametros=params,pronostico=s$pronostico,semana=s$semana,senales=s$riesgo,observaciones=s$observaciones,fuentes=s$fuentes,versiones=s$versiones,figuras=s$figuras,pasos=s$pasos,sismos_anuales=seis_anio,sismos_tipos=seis_tipo,sismos_profundidad=seis_prof,sismos_top=head(ss[order(-mag)],20),sismos_recientes=head(ss[order(time,decreasing=TRUE)],20),sismos_distancia=s$sismos_ciudad[distancia_km<=200 & magnitud>=4,.(eventos=.N),by=ubicacion],diccionario=fread("02_Documentacion/diccionario_datos.csv"),composicion=tipos,historial=fread("06_Bitacoras/registro_ejecuciones.csv",showProgress=FALSE),errores=fread("06_Bitacoras/pasos_historicos.csv",showProgress=FALSE)[estado=="ERROR"],capas=c("Temperatura","Lluvia","Humedad","Presión","Viento"))
jsonlite::write_json(datos,"09_Informe/Recursos/evidencia_informe.json",dataframe="rows",pretty=FALSE,auto_unbox=TRUE,na="null",POSIXt="ISO8601",Date="ISO8601")
fwrite(s$figuras,"09_Informe/Recursos/catalogo_figuras.csv",bom=TRUE)
cat("EVIDENCIA_EXPORTADA",s$run_id,nrow(s$figuras),"\n")
