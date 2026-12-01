# Figuras de impresión: mismos datos, métodos e IDs, con tamaño legible en Word.
setwd("C:/Users/HP/Desktop/SeriesTiempo")
Sys.setenv(CLI_NO_THREAD="true");.libPaths(c("Herramientas/R_libs",.libPaths()))
source("03_Codigo/config.R",encoding="UTF-8")
u<-paste(readLines("03_Codigo/utilidades.R",encoding="UTF-8"),collapse="\n")
u<-gsub("width=12.5,height=7.2,dpi=145","width=7.4,height=4.5,dpi=220",u,fixed=TRUE)
u<-gsub('size=21,margin','size=16,margin',u,fixed=TRUE)
u<-gsub('strwrap(explicacion,105)','strwrap(explicacion,76)',u,fixed=TRUE)
u<-gsub('size=11.5,colour','size=10,colour',u,fixed=TRUE)
u<-gsub('size=8.5,colour','size=7,colour',u,fixed=TRUE)
eval(parse(text=u))
source("03_Codigo/figuras_fases.R",encoding="UTF-8");source("03_Codigo/fases/F08_sismos.R",encoding="UTF-8")
meta<-fromJSON("04_Resultados/ultima_ejecucion.json");S<-list2env(readRDS(meta$estado));S$horario<-leer_csv(CFG$historico);S$horario[,fecha:=as.IDate(substr(fecha_hora_peru,1,10))];S$horario[,fecha_hora:=as.POSIXct(fecha_hora_peru,format="%Y-%m-%dT%H:%M",tz="America/Lima")]
RUN<-new.env();RUN$id<-S$run_id;RUN$dir<-"09_Informe/Figuras_Impresion";RUN$figuras<-data.table();RUN$pasos<-S$pasos;RUN$fuentes<-S$fuentes
dir.create(RUN$dir,recursive=TRUE,showWarnings=FALSE)

# Regenerar la fase con la misma evidencia; solo reemplazar la figura geográfica.
original_figura<-figura
figura<-function(p,fase,id,titulo,explicacion,...) {if(id==7L)original_figura(p,fase,id,titulo,explicacion,...)}
generar_figuras("F01")
cat("REFERENCIA_GEOGRAFICA_CORREGIDA\n")
