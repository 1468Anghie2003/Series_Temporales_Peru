# INSTALACION | Ejecutar solo cuando falten dependencias
Sys.setenv(CLI_NO_THREAD="true")
dir.create("Herramientas/R_libs",recursive=TRUE,showWarnings=FALSE)
.libPaths(c(normalizePath("Herramientas/R_libs"),.libPaths()))
p<-c("data.table","jsonlite","httr2","xml2","rvest","ggplot2","ranger","digest","openxlsx","shiny","plotly","leaflet","DT","htmltools")
falta<-p[!vapply(p,requireNamespace,logical(1),quietly=TRUE)]
if(length(falta))install.packages(falta,lib=.libPaths()[1],repos="https://cloud.r-project.org")
cat("Dependencias disponibles.\n")
