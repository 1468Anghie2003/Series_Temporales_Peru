# F03 | Exploración descriptiva por ubicación y calendario
fase_03 <- function() {
  iniciar_fase("F03")
  d<-S$diario
  S$resumen<-d[,.(dias=.N,temp_media=mean(temperatura),lluvia_total=sum(lluvia),lluvia_max=max(lluvia),dias_lluvia=sum(lluvia>=1),temp_max=max(temperatura),temp_min=min(temperatura)),by=ubicacion]
  S$mensual<-d[,.(fecha=as.IDate(paste0(format(fecha[1],"%Y-%m"),"-01")),temperatura=mean(temperatura),lluvia=sum(lluvia),humedad=mean(humedad),dias=.N),by=.(ubicacion,anio,mes)]
  S$mensual<-merge(S$mensual,S$nino[,.(fecha,nino12_anomalia_c)],by="fecha",all.x=TRUE)
  escribir_csv(S$resumen,file.path(RUN$dir,"resumen_territorial.csv"));escribir_csv(S$mensual,file.path(RUN$dir,"mensual_enso.csv"))
  registrar("F03","Resumen territorial",paste(nrow(S$mensual),"meses-ubicación"),"El último mes está incompleto y se identifica por su número de días; no comparar sumas parciales como meses completos.")
  generar_figuras("F03");finalizar_fase("F03")
}
