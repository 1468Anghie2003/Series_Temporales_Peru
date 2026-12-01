# INICIAR SERVIDOR LOCAL Y ACTUALIZAR | No publica datos en internet
args0<-commandArgs(FALSE);f<-sub("^--file=","",grep("^--file=",args0,value=TRUE)[1]);setwd(normalizePath(file.path(dirname(f),"..")))
# Si ya está abierto, el BAT reutiliza el servidor y abre otra pestaña.
con<-tryCatch(socketConnection("127.0.0.1",port=7463,open="r+",blocking=TRUE,timeout=1),error=function(e)NULL)
if(!is.null(con)){close(con);cat("Dashboard ya está activo.\n");quit(save="no",status=0)}
Sys.setenv(CLI_NO_THREAD="true");.libPaths(c(normalizePath("Herramientas/R_libs",mustWork=FALSE),.libPaths()))
if(!file.exists("04_Resultados/ultima_ejecucion.json"))stop("Ejecutar EJECUTAR_ANALISIS.bat antes de abrir el dashboard.")
writeLines(as.character(Sys.getpid()),"04_Resultados/servidor_pid.txt")
source("03_Codigo/procesos.R")
if(!"--sin-consulta-inicial"%in%commandArgs(TRUE) && !dir.exists("04_Resultados/bloqueo_ejecucion"))lanzar_r_seguro(getwd(),c("--vanilla",shQuote(normalizePath("03_Codigo/ejecutar_proyecto.R")),"--actualizar"),"04_Resultados/apertura_actualizacion.log")
shiny::runApp("05_Dashboard",host="127.0.0.1",port=7463,launch.browser=interactive())
