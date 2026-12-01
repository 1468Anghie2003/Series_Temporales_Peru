# Exportación para GitHub Pages. Datos R publicados, modelos entrenados y procedencia.
# El programa invocador establece la raíz; también puede ejecutarse desde el proyecto.
Sys.setenv(CLI_NO_THREAD="true");.libPaths(c("Herramientas/R_libs",.libPaths()))
library(data.table);library(jsonlite);library(ranger)
source("03_Codigo/config.R",encoding="UTF-8");source("03_Codigo/utilidades.R",encoding="UTF-8");source("03_Codigo/fases/F06_modelos.R",encoding="UTF-8")
s<-readRDS(fromJSON("04_Resultados/ultima_ejecucion.json")$estado)
models<-readRDS(s$modelos_path)
wm<-lapply(names(models),function(k){m<-models[[k]];u<-strsplit(k,"__",fixed=TRUE)[[1]]
 o<-list(clave=k,ubicacion=u[1],variable=u[2],metodo=m$metodo,lluvia=m$lluvia,origen=as.character(max(m$fecha)),historia=tail(m$y,365),q90=s$calibracion_intervalos[ubicacion==u[1]&variable==u[2],q90][1])
 if(m$metodo=="Armonicos_AR1"){cf<-m$modelo$coef;newdate<-max(m$fecha)+1;xx<-as.matrix(armonicos(newdate));pred1<-as.numeric(predict(m$modelo,n.ahead=1,newxreg=xx)$pred);base<-unname(cf["intercept"])+sum(as.numeric(xx)*cf[colnames(xx)]);o$coef<-as.list(cf);phi<-unname(cf["ar1"]);o$residuo_estado<-if(abs(phi)>1e-12)(pred1-base)/phi else 0}
 if(m$metodo=="Bosque_recursivo"){f<-m$modelo$forest;o$forest<-list(names=f$independent.variable.names,num_trees=m$modelo$num.trees,children=f$child.nodeIDs,splitvars=f$split.varIDs,splits=f$split.values)}
 o$prueba_h15<-predecir(m,15);o
})
names(wm)<-names(models)
daily<-merge(s$diario,s$anomalias[,.(ubicacion,fecha,referencia_temp,z_robusto,umbral_lluvia,anomalia_temp,anomalia_lluvia)],by=c("ubicacion","fecha"))
daily<-daily[,.(ubicacion,fecha,temperatura,lluvia,humedad,viento,referencia_temp,z_robusto,umbral_lluvia,anomalia_temp,anomalia_lluvia)]
hh<-fread(CFG$historico,select=c("ubicacion","fecha_hora_peru","temperature_2m","precipitation","relative_humidity_2m"),showProgress=FALSE);hh<-hh[substr(fecha_hora_peru,1,10)==as.character(max(s$diario$fecha))]
g<-copy(s$figuras);g[,archivo:=paste0("figuras/",figura,".png")]
codes<-lapply(list.files("03_Codigo",pattern="[.]R$",recursive=TRUE,full.names=TRUE),function(f)list(archivo=f,lineas=readLines(f,encoding="UTF-8",warn=FALSE)));names(codes)<-vapply(codes,function(x)x$archivo,character(1))
logs<-fread("06_Bitacoras/pasos_historicos.csv",showProgress=FALSE)
runs<-fread("06_Bitacoras/registro_ejecuciones.csv",showProgress=FALSE)
data<-list(predicciones=s$predicciones[particion=="prueba"],logs=logs,ejecuciones=runs,version=s$version,run_id=s$run_id,consulta=s$fecha_ejecucion,origen_historico=as.character(max(s$diario$fecha)),filas=s$filas_entrega,ubicaciones=UBICACIONES,diario=daily,nino=s$nino,mensual=s$mensual,asociaciones=s$asociaciones,metricas=s$metricas,ganadores=s$ganadores,contrastes=s$pruebas_modelos,semana=s$semana,horas=s$horas_semana,observaciones=s$observaciones,sismos=s$sismos[,.(id,time,fecha,latitude,longitude,depth,mag,magType,place,status)],episodios=s$episodios,figuras=g,pasos=s$pasos,fuentes=s$fuentes,versiones=s$versiones,calidad=s$calidad,intervalos=s$calibracion_intervalos,ultimas_horas=hh,codigo=codes,fases=fromJSON("05_Dashboard/fases.json",simplifyVector=FALSE),modelos=wm,diccionario=fread("02_Documentacion/diccionario_datos.csv"),composicion=s$composicion_dataset)
dir.create("docs/assets",recursive=TRUE,showWarnings=FALSE)
write_json(data,"docs/assets/datos.json",dataframe="rows",auto_unbox=TRUE,digits=16,na="null",Date="ISO8601",POSIXt="ISO8601")
json_raw <- readBin("docs/assets/datos.json", "raw", n = file.info("docs/assets/datos.json")$size)
conexion_gz <- gzfile("docs/assets/datos.json.gz", open = "wb", compression = 9)
tryCatch(writeBin(json_raw, conexion_gz), finally = close(conexion_gz))
cat("EXPORTACION_WEB_OK",s$run_id,"\n")
