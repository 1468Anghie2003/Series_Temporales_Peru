# UTILIDADES | Persistencia, bitácoras, figuras e inventarios
suppressPackageStartupMessages({library(data.table);library(jsonlite);library(ggplot2)})
# Tipografías distribuidas con licencia SIL OFL; registro local para PNG con ragg.
if(requireNamespace("systemfonts",quietly=TRUE)){
  carpeta_fuentes<-if(exists("ROOT",inherits=TRUE))file.path(get("ROOT",inherits=TRUE),"05_Dashboard/www/fuentes") else "05_Dashboard/www/fuentes"
  for(n in c("Fraunces","Manrope","Sora","Lora","DMSans")){
    archivo_fuente<-file.path(carpeta_fuentes,paste0(n,".ttf"));italica<-if(n=="Fraunces")file.path(carpeta_fuentes,"Fraunces-Italic.ttf") else archivo_fuente
    if(file.exists(archivo_fuente))systemfonts::register_font(n,plain=archivo_fuente,bold=archivo_fuente,italic=italica,bolditalic=italica)
  }
}

options(stringsAsFactors=FALSE, scipen=7)
# Fuentes TTF estáticas registradas: evita imágenes vacías por fuentes variables.
for(nm in c("Sora","Manrope","DMSans","Lora","Fraunces")){a<-file.path("05_Dashboard/www/fuentes",paste0(nm,"-Regular.ttf"));b<-file.path("05_Dashboard/www/fuentes",paste0(nm,"-Semibold.ttf"));if(file.exists(a)&&file.exists(b))systemfonts::register_font(paste0(nm,"Local"),plain=a,bold=b)}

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
  fase_id<-fase;cfg<-FASES[fase==fase_id]
  familias<-c("ManropeLocal","LoraLocal","SoraLocal","ManropeLocal","DMSansLocal","SoraLocal","LoraLocal","ManropeLocal","SoraLocal")
  family<-familias[match(fase,FASES$fase)]
  fondos<-c(cfg$fondo,"#fff0df","#dff2f1","#ebe1f4");fondo<-fondos[(id-1)%%length(fondos)+1]
  colores<-c("#bc3455","#277f92","#8a5cb5","#d49a3b","#398777","#c97555")
  options(ggplot2.discrete.colour=colores,ggplot2.discrete.fill=colores)
  fuente<-if(fase=="F08")"USGS ComCat · Perú y entorno" else "ERA5 / NOAA / Open-Meteo · según la figura"
  p<-p+labs(title=paste0(fase,"-",sprintf("%02d",id),"  |  ",titulo),subtitle=paste(strwrap(explicacion,105),collapse="\n"),caption=paste(fuente,"\n",RUN$id," · ",CFG$version))+theme_minimal(base_size=13,base_family=family)+
    theme(plot.background=element_rect(fill=fondo,colour=NA),panel.background=element_rect(fill=fondo,colour=NA),
    plot.title=element_text(family="SoraLocal",face="bold",colour=cfg$color,size=21,margin=margin(b=11)),plot.title.position="plot",
    plot.subtitle=element_text(size=11.5,colour="#5d5666",lineheight=1.2,margin=margin(b=16)),
    plot.caption=element_text(size=8.5,colour="#817789",hjust=0,lineheight=1.3,margin=margin(t=18)),plot.caption.position="plot",
    axis.title=element_text(size=11,colour="#5d5666"),axis.text=element_text(colour="#655b6e",size=10),
    panel.grid.major=element_line(colour="#d9cfdd",linewidth=.25),panel.grid.minor=element_blank(),
    strip.background=element_rect(fill="#ffffff80",colour=NA),strip.text=element_text(face="bold",size=12,colour=cfg$color),
    legend.position="bottom",legend.title=element_text(size=10),legend.key=element_rect(fill=NA,colour=NA),plot.margin=margin(24,28,20,24))
  fn<-sprintf("%s-%02d.png",fase,id);dest<-file.path(RUN$dir,"figuras",fase,fn);dir.create(dirname(dest),recursive=TRUE,showWarnings=FALSE)
  ggsave(dest,p,width=12.5,height=7.2,dpi=145,bg=fondo,device=ragg::agg_png)
  # No publicar un PNG que contiene únicamente el fondo.
  img<-png::readPNG(dest);rr<-unique(round(seq(1,dim(img)[1],length.out=90)));cc<-unique(round(seq(1,dim(img)[2],length.out=120)));niveles<-length(unique(round(as.numeric(img[rr,cc,1:3]),3)));if(niveles<40L)stop("Figura vacía detectada antes de publicar: ",fn)
  lectura<-switch(fase,F01=paste(nrow(S$horario),"horas originales en seis ubicaciones: el histórico íntegro se conserva."),F02=paste(sum(S$calidad$nulos),"nulos originales y",sum(S$continuidad$duplicadas),"duplicados. No se imputa ni se recorta un extremo legítimo."),F03="Las seis ubicaciones representan costa norte, costa central y sierra norte. Comparar unidades y escalas de panel antes de comparar alturas.",F04="El índice Niño 1+2 es una anomalía oceánica mensual. La asociación se calcula hasta 2023, retirando medias mensuales; no es una explicación sísmica ni una prueba causal.",F05=paste(sum(S$anomalias$anomalia_lluvia),"días-ciudad superan el umbral histórico de lluvia;",sum(S$anomalias$anomalia_temp),"señales térmicas. Son extremos meteorológicos, no daños confirmados."),F06="El modelo se elige con tres cortes anteriores. Los últimos 28 días se reservan para evaluar errores fuera de muestra; no intervienen en elegir al ganador.",F07="Se distingue observación HTML aeroportuaria, pronóstico externo y modelo académico. Cada consulta conserva hora, URL y archivo original.",F08=paste(nrow(S$sismos),"eventos en el recuadro de estudio. La cercanía epicentral no equivale a intensidad, daño ni predicción de otro evento."),F09="Los identificadores conectan cada figura con un script, una ejecución y la bitácora. Las versiones anteriores se conservan.")
  RUN$figuras<-rbindlist(list(RUN$figuras,data.table(run_id=RUN$id,fase=fase,figura=sprintf("%s-%02d",fase,id),titulo=titulo,explicacion=explicacion,lectura=lectura,archivo=gsub("\\","/",dest,fixed=TRUE))),fill=TRUE)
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
  hojas$Senales<-S$riesgo %||% data.table();hojas$Sismos<-S$sismos %||% data.table();hojas$Episodios<-S$episodios %||% data.table();hojas$Contrastes<-S$pruebas_modelos %||% data.table();hojas$Semana<-S$semana %||% data.table();hojas$Laboratorios<-leer_csv("06_Bitacoras/demostraciones.csv")
  colores<-rep(c("#b51235","#6f3fa8","#007f8b","#c16e12","#c13468","#2756a3","#15775d","#633a87"),length.out=length(hojas))
  for(i in seq_along(hojas)) {nm<-names(hojas)[i];x<-as.data.frame(hojas[[i]]);for(j in seq_along(x))if(inherits(x[[j]],c("Date","IDate","POSIXt")))x[[j]]<-as.character(x[[j]]);if(!ncol(x)) x<-data.frame(estado="Sin datos registrados");addWorksheet(wb,nm,tabColour=colores[i]);writeDataTable(wb,nm,x,startRow=3,tableStyle="TableStyleMedium2",withFilter=TRUE);writeData(wb,nm,paste("PERÚ TEMPORAL |",nm),startRow=1);addStyle(wb,nm,createStyle(fontSize=18,fontColour=colores[i],textDecoration="bold"),rows=1,cols=1);addStyle(wb,nm,createStyle(fgFill=colores[i],fontColour="#FFFFFF",textDecoration="bold",wrapText=TRUE),rows=3,cols=seq_len(ncol(x)),gridExpand=TRUE);if(nrow(x)){setRowHeights(wb,nm,rows=4:(nrow(x)+3),heights=if(nm %in% c("Pasos","Figuras","Fuentes"))60 else 32);if("fase" %in% names(x))for(k in seq_len(nrow(FASES))){rr<-which(x$fase==FASES$fase[k])+3;if(length(rr))addStyle(wb,nm,createStyle(fgFill=FASES$fondo[k],fontColour=FASES$color[k]),rows=rr,cols=seq_len(ncol(x)),gridExpand=TRUE,stack=TRUE)}};freezePane(wb,nm,firstActiveRow=4,firstActiveCol=2);setColWidths(wb,nm,cols=seq_len(ncol(x)),widths=pmin(60,pmax(16,vapply(x,function(z){v<-nchar(as.character(head(z,200)));if(!any(is.finite(v)))return(16);min(60,max(v,na.rm=TRUE)+3)},numeric(1)))));setRowHeights(wb,nm,rows=1,heights=30);if(nrow(x))addStyle(wb,nm,createStyle(wrapText=TRUE,valign="top"),rows=4:(nrow(x)+3),cols=seq_len(ncol(x)),gridExpand=TRUE,stack=TRUE)}
  for(nm in names(hojas)){x<-as.data.frame(hojas[[nm]]);if(nrow(x)&&"estado" %in% names(x)){for(st in c("ERROR","ADVERTENCIA","COMPLETADO","OK")){rr<-which(x$estado==st)+3;if(length(rr))addStyle(wb,nm,createStyle(fgFill=if(st=="ERROR")"#FDE2E5" else if(st=="ADVERTENCIA")"#FFF0CC" else "#E2F2EB"),rows=rr,cols=seq_len(ncol(x)),gridExpand=TRUE,stack=TRUE)}}}
  saveWorkbook(wb,file.path(RUN$dir,"Bitacora_Maestra.xlsx"),overwrite=TRUE)
  if(!file.copy(file.path(RUN$dir,"Bitacora_Maestra.xlsx"),"06_Bitacoras/Bitacora_Maestra.xlsx",overwrite=TRUE))cat("Excel maestro abierto en otra aplicación; la versión nueva está guardada en la carpeta de ejecución.\n")
}
