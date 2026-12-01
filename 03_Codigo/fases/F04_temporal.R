# F04 | Estacionalidad y asociación exploratoria con ENSO
fase_04 <- function() {
  iniciar_fase("F04")
  d<-S$diario[fecha<=CFG$fecha_calibracion]
  x<-d[ubicacion=="Piura",temperatura]
  est<-stl(ts(x,frequency=365),s.window="periodic",robust=TRUE)
  S$descomposicion<-data.table(fecha=d[ubicacion=="Piura",fecha],original=x,estacional=est$time.series[,"seasonal"],tendencia=est$time.series[,"trend"],residuo=est$time.series[,"remainder"])
  S$acf<-data.table(rezago=as.numeric(acf(S$descomposicion$residuo,lag.max=60,plot=FALSE)$lag)*365,acf=as.numeric(acf(S$descomposicion$residuo,lag.max=60,plot=FALSE)$acf))
  S$pacf<-data.table(rezago=1:60,pacf=as.numeric(pacf(S$descomposicion$residuo,lag.max=60,plot=FALSE)$acf))
  m<-copy(S$mensual[fecha<=CFG$fecha_calibracion]);m[,temp_anom:=temperatura-mean(temperatura),by=.(ubicacion,mes)];m[,lluvia_anom:=lluvia-mean(lluvia),by=.(ubicacion,mes)]
  S$asociaciones<-rbindlist(lapply(unique(m$ubicacion),function(u){z<-m[ubicacion==u][order(fecha)];rbindlist(lapply(0:6,function(k)data.table(ubicacion=u,rezago_meses=k,temp_cor=cor(z$temp_anom,shift(z$nino12_anomalia_c,k),use="complete.obs"),lluvia_cor=cor(z$lluvia_anom,shift(z$nino12_anomalia_c,k),use="complete.obs"))))}))
  S$mensual_calibracion<-m
  registrar("F04","STL y autocorrelación","Calibración hasta 2023-12-31; Piura","STL describe el pasado; periodo 365 aproxima la estacionalidad anual. Los modelos usan armónicos de 365.25 días.")
  registrar("F04","ENSO exploratorio","Correlaciones con rezagos 0–6 meses por ciudad","Se retira estacionalidad mensual. Son asociaciones descriptivas con autocorrelación y confusión; no prueba causal ni validación predictiva.")
  escribir_csv(S$asociaciones,file.path(RUN$dir,"asociaciones_enso.csv"));generar_figuras("F04");finalizar_fase("F04")
}
