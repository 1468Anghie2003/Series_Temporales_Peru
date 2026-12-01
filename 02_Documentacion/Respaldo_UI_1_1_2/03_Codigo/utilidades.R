# UTILIDADES | Persistencia, bitácoras, figuras e inventarios
suppressPackageStartupMessages({library(data.table);library(jsonlite);library(ggplot2)})
options(stringsAsFactors=FALSE, scipen=7)
data.table::setDTthreads(2)
`%||%` <- function(a,b) if(is.null(a)||length(a)==0) b else a
hoy_peru <- function() as.Date(format(Sys.time(),"%Y-%m-%d",tz="America/Lima"))
ahora <- function() format(Sys.time(),"%Y-%m-%dT%H:%M:%SZ",tz="UTC")
escribir_json <- function(x,p) {dir.create(dirname(p),recursive=TRUE,showWarnings=FALSE);jsonlite::write_json(x,p,pretty=TRUE,auto_unbox=TRUE,na="null",null="null",dataframe="rows")}
escribir_csv <- function(x,p) {dir.create(dirname(p),recursive=TRUE,showWarnings=FALSE);data.table::fwrite(x,p,bom=TRUE,na="")}
leer_csv <- function(p) if(file.exists(p)) data.table::fread(p,encoding="UTF-8",showProgress=FALSE) else data.table()
sha <- function(p) if(file.exists(p)) digest::digest(file=p,algo="sha256") else NA_character_
registrar <- function(fase,accion,resultado,justificacion,estado="OK",archivo="") {
  row <- data.table(run_id=RUN$id,fecha_utc=ahora(),fase=fase,accion=accion,resultado=as.character(resultado),
    justificacion=justificacion,estado=estado,archivo=archivo,version=CFG$version)
  RUN$pasos <- rbindlist(list(RUN$pasos,row),fill=TRUE)
  escribir_csv(RUN$pasos,file.path(RUN$dir,"bitacora.csv"))
  cat(sprintf("[%s] %s | %s\n",fase,accion,resultado));flush.console()
}
progreso <- function(fase,estado,mensaje) {
  escribir_json(list(run_id=RUN$id,fase=fase,estado=estado,mensaje=mensaje,fecha_utc=ahora()),"04_Resultados/progreso.json")
}
iniciar_fase <- function(fase) {RUN$fase<-fase;RUN$inicio<-Sys.time();progreso(fase,"ejecutando",FASES[fase==RUN$fase,titulo]);registrar(fase,"Inicio",FASES[fase==RUN$fase,titulo],FASES[fase==RUN$fase,proposito])}
finalizar_fase <- function(fase) {
  n<-if(nrow(RUN$figuras)) sum(RUN$figuras$fase==fase) else 0
  if(n<10L) stop("La fase ",fase," no alcanzó las diez figuras requeridas")
  registrar(fase,"Cierre",sprintf("%d figuras; %.1f segundos",n,as.numeric(difftime(Sys.time(),RUN$inicio,units="secs"))),"Se registran resultados de la ejecución real.")
}
figura <- function(p,fase,id,titulo,explicacion) {
  fase_id<-fase;cfg<-FASES[fase==fase_id];family<-c("sans","serif","mono")[(as.integer(sub("F","",fase))-1)%%3+1]
  p<-p+labs(title=titulo,subtitle=explicacion,caption=paste(fase,id,"|",RUN$id,"| Fuente: datos del proyecto"))+theme_minimal(base_size=12,base_family=family)+
    theme(plot.background=element_rect(fill=cfg$fondo,colour=NA),panel.background=element_rect(fill=cfg$fondo,colour=NA),
    plot.title=element_text(face="bold",colour=cfg$color,size=18),plot.subtitle=element_text(size=10,colour="#4b4b60"),
    plot.caption=element_text(size=8),panel.grid.minor=element_blank(),legend.position="bottom")
  fn<-sprintf("%s-%02d.png",fase,id);dest<-file.path(RUN$dir,"figuras",fase,fn);dir.create(dirname(dest),recursive=TRUE,showWarnings=FALSE)
  ggsave(dest,p,width=11,height=6.4,dpi=140,bg=cfg$fondo)
  RUN$figuras<-rbindlist(list(RUN$figuras,data.table(run_id=RUN$id,fase=fase,figura=sprintf("%s-%02d",fase,id),titulo=titulo,explicacion=explicacion,archivo=gsub("\\","/",dest,fixed=TRUE))),fill=TRUE)
  escribir_csv(RUN$figuras,file.path(RUN$dir,"figuras.csv"))
}
peticion <- function(url,dest,tipo) {
  t<-Sys.time();dir.create(dirname(dest),recursive=TRUE,showWarnings=FALSE)
  res<-tryCatch({req<-httr2::request(url)|>httr2::req_user_agent("PeruTemporal/1.0 (proyecto academico)")|>httr2::req_timeout(30)|>httr2::req_retry(max_tries=2);r<-httr2::req_perform(req);writeBin(httr2::resp_body_raw(r),dest);list(ok=TRUE,status=httr2::resp_status(r),error="")},error=function(e)list(ok=FALSE,status=NA_integer_,error=conditionMessage(e)))
  RUN$fuentes<-rbindlist(list(RUN$fuentes,data.table(run_id=RUN$id,fecha_utc=ahora(),tipo=tipo,url=url,estado=if(res$ok)"OK" else "ERROR",http=res$status,archivo=if(res$ok)dest else "",sha256=if(res$ok)sha(dest) else "",error=res$error,segundos=as.numeric(difftime(Sys.time(),t,units="secs")))),fill=TRUE)
  escribir_csv(RUN$fuentes,file.path(RUN$dir,"fuentes.csv"));res$ok
}
armonicos <- function(fecha) {d<-as.numeric(as.Date(fecha)-as.Date("2015-01-01"));data.frame(tendencia=d/365.25,sin1=sin(2*pi*d/365.25),cos1=cos(2*pi*d/365.25),sin2=sin(4*pi*d/365.25),cos2=cos(4*pi*d/365.25),sin3=sin(6*pi*d/365.25),cos3=cos(6*pi*d/365.25))}
metrica <- function(y,p) c(MAE=mean(abs(y-p),na.rm=TRUE),RMSE=sqrt(mean((y-p)^2,na.rm=TRUE)),sMAPE=mean(ifelse(abs(y)+abs(p)==0,0,200*abs(y-p)/(abs(y)+abs(p))),na.rm=TRUE),sesgo=mean(p-y,na.rm=TRUE))
exportar_excel <- function() {
  dir.create(tempdir(),recursive=TRUE,showWarnings=FALSE)
  library(openxlsx)
  wb<-createWorkbook(creator="Angela Luz Mamani Castro")
  historial<-leer_csv("06_Bitacoras/registro_ejecuciones.csv")
  resumen<-data.table(indicador=c("Proyecto","Versión de código","Última ejecución","Horas históricas","Filas diarias","Figuras de esta corrida","Nota"),valor=c("Perú Temporal",CFG$version,RUN$id,nrow(S$horario),nrow(S$diario),nrow(RUN$figuras),"Mediciones aeroportuarias, reanálisis y pronósticos mantienen su identidad."))
  hojas<-list(Resumen=resumen,Ejecuciones=historial,Pasos=leer_csv("06_Bitacoras/pasos_historicos.csv"),Figuras=leer_csv("06_Bitacoras/figuras_historicas.csv"),Modelos=leer_csv("06_Bitacoras/metricas_historicas.csv"),Scraping=S$observaciones %||% data.table(),Fuentes=leer_csv("06_Bitacoras/fuentes_historicas.csv"),Versiones=leer_csv("06_Bitacoras/versiones_historicas.csv"),Territorio=S$resumen,ENSO=S$asociaciones,Anomalias=S$anomalias[,.(dias=.N,anomalias_termicas=sum(anomalia_temp),anomalias_lluvia=sum(anomalia_lluvia),maximo_z=max(abs(z_robusto)),umbral_lluvia_mm=umbral_lluvia[1]),by=.(ubicacion,periodo)],Pronosticos=S$pronostico,Calidad=S$calidad,Diccionario=leer_csv("02_Documentacion/diccionario_datos.csv"))
  colores<-rep(c("#b51235","#6f3fa8","#007f8b","#c16e12","#c13468","#2756a3","#15775d","#633a87"),length.out=length(hojas))
  for(i in seq_along(hojas)) {nm<-names(hojas)[i];x<-as.data.frame(hojas[[i]]);for(j in seq_along(x))if(inherits(x[[j]],c("Date","IDate","POSIXt")))x[[j]]<-as.character(x[[j]]);if(!ncol(x)) x<-data.frame(estado="Sin datos registrados");addWorksheet(wb,nm,tabColour=colores[i]);writeDataTable(wb,nm,x,startRow=3,tableStyle="TableStyleMedium2",withFilter=TRUE);writeData(wb,nm,paste("PERÚ TEMPORAL |",nm),startRow=1);addStyle(wb,nm,createStyle(fontSize=18,fontColour=colores[i],textDecoration="bold"),rows=1,cols=1);addStyle(wb,nm,createStyle(fgFill=colores[i],fontColour="#FFFFFF",textDecoration="bold",wrapText=TRUE),rows=3,cols=seq_len(ncol(x)),gridExpand=TRUE);if(nrow(x)){setRowHeights(wb,nm,rows=4:(nrow(x)+3),heights=if(nm %in% c("Pasos","Figuras","Fuentes"))60 else 32);if("fase" %in% names(x))for(k in seq_len(nrow(FASES))){rr<-which(x$fase==FASES$fase[k])+3;if(length(rr))addStyle(wb,nm,createStyle(fgFill=FASES$fondo[k],fontColour=FASES$color[k]),rows=rr,cols=seq_len(ncol(x)),gridExpand=TRUE,stack=TRUE)}};freezePane(wb,nm,firstActiveRow=4,firstActiveCol=2);setColWidths(wb,nm,cols=seq_len(ncol(x)),widths=pmin(60,pmax(16,vapply(x,function(z){v<-nchar(as.character(head(z,200)));if(!any(is.finite(v)))return(16);min(60,max(v,na.rm=TRUE)+3)},numeric(1)))));setRowHeights(wb,nm,rows=1,heights=30);if(nrow(x))addStyle(wb,nm,createStyle(wrapText=TRUE,valign="top"),rows=4:(nrow(x)+3),cols=seq_len(ncol(x)),gridExpand=TRUE,stack=TRUE)}
  for(nm in names(hojas)){x<-as.data.frame(hojas[[nm]]);if(nrow(x)&&"estado" %in% names(x)){for(st in c("ERROR","ADVERTENCIA","COMPLETADO","OK")){rr<-which(x$estado==st)+3;if(length(rr))addStyle(wb,nm,createStyle(fgFill=if(st=="ERROR")"#FDE2E5" else if(st=="ADVERTENCIA")"#FFF0CC" else "#E2F2EB"),rows=rr,cols=seq_len(ncol(x)),gridExpand=TRUE,stack=TRUE)}}}
  saveWorkbook(wb,file.path(RUN$dir,"Bitacora_Maestra.xlsx"),overwrite=TRUE)
  if(!file.copy(file.path(RUN$dir,"Bitacora_Maestra.xlsx"),"06_Bitacoras/Bitacora_Maestra.xlsx",overwrite=TRUE))cat("Excel maestro abierto en otra aplicación; la versión nueva está guardada en la carpeta de ejecución.\n")
}
