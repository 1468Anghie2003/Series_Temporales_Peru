# EJECUCION PRINCIPAL | Rscript 03_Codigo/ejecutar_proyecto.R [--actualizar]
# Cada ejecución conserva su carpeta y sus originales; nunca fabrica resultados.
args0<-commandArgs(FALSE);filearg<-grep("^--file=",args0,value=TRUE)
if(length(filearg))setwd(normalizePath(file.path(dirname(sub("^--file=","",filearg[1])),".."),winslash="/"))
Sys.setenv(CLI_NO_THREAD="true");.libPaths(c(normalizePath("Herramientas/R_libs",mustWork=FALSE),.libPaths()))
required<-c("data.table","jsonlite","ggplot2","httr2","rvest","xml2","digest","ranger","openxlsx","ragg","systemfonts","png")
missing<-required[!vapply(required,requireNamespace,logical(1),quietly=TRUE)]
if(length(missing))stop("Faltan paquetes: ",paste(missing,collapse=", "),". Ejecutar instalar_dependencias.R")
source("03_Codigo/config.R",encoding="UTF-8");source("03_Codigo/utilidades.R",encoding="UTF-8")
source("03_Codigo/figuras_fases.R",encoding="UTF-8");source("03_Codigo/pronostico_operativo.R",encoding="UTF-8")
for(f in list.files("03_Codigo/fases",pattern="\\.R$",full.names=TRUE))source(f,encoding="UTF-8")
ejecutar <- function() {
  if(!dir.create("04_Resultados/bloqueo_ejecucion",showWarnings=FALSE))stop("Ya hay una ejecución activa. Si hubo una interrupción, revisar el estado y retirar el bloqueo únicamente después de cerrar el proceso anterior.")
  on.exit(unlink("04_Resultados/bloqueo_ejecucion",recursive=TRUE),add=TRUE)
  RUN<<-new.env(parent=emptyenv());RUN$id<-paste0("RUN_",format(Sys.time(),"%Y%m%d_%H%M%S"),"_",Sys.getpid());RUN$inicio_utc<-ahora();RUN$modo<-if("--actualizar"%in%commandArgs(TRUE))"live" else "completo"
  RUN$dir<-file.path("04_Resultados/ejecuciones",RUN$id);dir.create(RUN$dir,recursive=TRUE);RUN$pasos<-data.table();RUN$figuras<-data.table();RUN$fuentes<-data.table()
  codigo_archivos<-c(list.files("03_Codigo",recursive=TRUE,full.names=TRUE),list.files("05_Dashboard",recursive=TRUE,full.names=TRUE));for(cf in codigo_archivos){dest<-file.path(RUN$dir,"codigo_version",cf);dir.create(dirname(dest),recursive=TRUE,showWarnings=FALSE);file.copy(cf,dest,overwrite=FALSE)}
  S<<-new.env(parent=emptyenv())
  error<-tryCatch(withCallingHandlers({
    if(RUN$modo=="live"){
      latest<-jsonlite::read_json("04_Resultados/ultima_ejecucion.json",simplifyVector=TRUE);old<-readRDS(latest$estado);list2env(old,envir=S)
      S$figuras_previas<-S$figuras;S$pasos_previos<-S$pasos;S$horario<-leer_csv(CFG$historico);S$horario[,fecha:=as.IDate(substr(fecha_hora_peru,1,10))];S$horario[,fecha_hora:=as.POSIXct(fecha_hora_peru,format="%Y-%m-%dT%H:%M",tz="America/Lima")];S$modelos<-readRDS(S$modelos_path)
      archivos_version<-c(CFG$historico,CFG$nino,S$modelos_path,list.files("03_Codigo",pattern="[.]R$",recursive=TRUE,full.names=TRUE),list.files("05_Dashboard",recursive=TRUE,full.names=TRUE),list.files("01_Datos/Originales/Extension_V2",full.names=TRUE))
      S$versiones<-rbindlist(lapply(archivos_version,function(f)data.table(archivo=f,bytes=file.info(f)$size,sha256=sha(f),version=CFG$version)))
      escribir_csv(S$versiones,file.path(RUN$dir,"versiones.csv"))
      if("--redisenar"%in%commandArgs(TRUE)){for(ff in sprintf("F%02d",1:6)){iniciar_fase(ff);registrar(ff,"Regeneración editorial",paste("Análisis conservado de",old$run_id),"Se reutilizan resultados científicos verificables; no se afirma haber reentrenado. Se vuelven a generar las diez figuras y sus lecturas.");generar_figuras(ff);finalizar_fase(ff)}}
      fase_07();fase_08();fase_09()
    } else {
      fase_01();fase_02();fase_03();fase_04();fase_05();fase_06();S$modelos_path<-file.path(RUN$dir,"modelos.rds");fase_07();fase_08();fase_09()
    }
    NULL
  },warning=function(w){registrar(RUN$fase %||% "INICIO","Advertencia técnica",conditionMessage(w),"Se conserva la advertencia original para revisión; no se sustituye por éxito silencioso.","ADVERTENCIA");invokeRestart("muffleWarning")}),error=function(e)e)
  if(!is.null(error)){
    registrar(RUN$fase %||% "INICIO","ERROR",conditionMessage(error),"La ejecución se conserva como fallida; no se publica un estado parcial como resultado completo.","ERROR")
    acumular("pasos_historicos.csv",RUN$pasos);if(nrow(RUN$fuentes))acumular("fuentes_historicas.csv",RUN$fuentes)
    acumular("registro_ejecuciones.csv",data.table(run_id=RUN$id,inicio_utc=RUN$inicio_utc,fin_utc=ahora(),modo=RUN$modo,estado="ERROR",version=CFG$version,error=conditionMessage(error)))
    progreso(RUN$fase %||% "INICIO","error",conditionMessage(error));stop(conditionMessage(error))
  }
  cat("PROYECTO_COMPLETADO ",RUN$id,"\n")
}
ejecutar()
