# Preparar la carpeta docs para GitHub Pages después de ejecutar el análisis en R.
a<-grep("^--file=",commandArgs(FALSE),value=TRUE);if(length(a))setwd(normalizePath(file.path(dirname(sub("^--file=","",a[1])),".."),winslash="/"))
source("03_Codigo/exportar_web.R",encoding="UTF-8")
dir.create("docs/assets/descargas",recursive=TRUE,showWarnings=FALSE);dir.create("docs/figuras",recursive=TRUE,showWarnings=FALSE)
texto<-paste(readLines("docs/assets/datos.json",encoding="UTF-8",warn=FALSE),collapse="\n")
writeLines(paste0("window.PERU_DATA=",texto,";\n"),"docs/assets/datos.js",useBytes=TRUE)
r<-jsonlite::fromJSON("04_Resultados/ultima_ejecucion.json");e<-readRDS(r$estado)
for(i in seq_len(nrow(e$figuras)))file.copy(e$figuras$archivo[i],file.path("docs/figuras",paste0(e$figuras$figura[i],".png")),overwrite=TRUE)
file.copy("02_Documentacion/diccionario_datos.csv","docs/assets/descargas/Diccionario_Dataset_Completo.csv",overwrite=TRUE)
file.copy(file.path(r$directorio,"Bitacora_Maestra.xlsx"),"docs/assets/descargas/Bitacora_Maestra.xlsx",overwrite=TRUE)
# CSV íntegro comprimido, sin reducir registros ni variables.
entrada<-file(e$ruta_entrega,"rb");salida<-gzfile("docs/assets/descargas/Dataset_Completo_Peru.csv.gz","wb",compression=6)
repeat {b<-readBin(entrada,"raw",n=1024*1024);if(!length(b))break;writeBin(b,salida)}
close(entrada);close(salida)
# Paquetes con rutas relativas para reconstruir la instalación analítica.
if(!requireNamespace("zip",quietly=TRUE))stop("Se necesita el paquete zip para las descargas web")
entradas<-c(CFG$historico,CFG$nino,"01_Datos/Preparados/peru_clima_reciente_snapshot.csv","01_Datos/Preparados/sismos_usgs_2015_actual.csv",list.files("01_Datos/Originales/Extension_V2",pattern="[.]csv$",full.names=TRUE),list.files(r$directorio,pattern="[.]csv$",full.names=TRUE),r$estado,e$modelos_path,"04_Resultados/ultima_ejecucion.json",list.files("06_Bitacoras",pattern="[.]csv$",full.names=TRUE),"06_Bitacoras/Bitacora_Maestra.xlsx")
stopifnot(all(file.exists(entradas)))
zip::zipr("docs/assets/descargas/Entradas_Analisis.zip",unique(entradas),root=".",mode="mirror")
html<-list.files(file.path(r$directorio,"descargas"),pattern="[.]html$",full.names=TRUE)
if(length(html))zip::zipr("docs/assets/descargas/HTML_NOAA.zip",html,root=".",mode="mirror")
cat("WEB_PREPARADA. Subir docs y activar GitHub Pages con GitHub Actions.\n")
