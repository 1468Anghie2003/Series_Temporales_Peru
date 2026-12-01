# F05 | Anomalías contra referencias estimadas en 2015–2023
fase_05 <- function() {
  iniciar_fase("F05")
  an<-list()
  for(u in unique(S$diario$ubicacion)) {
    z<-copy(S$diario[ubicacion==u]);tr<-z[fecha<=CFG$fecha_calibracion]
    fit<-lm(y~.,data=cbind(y=tr$temperatura,armonicos(tr$fecha)))
    pred<-predict(fit,armonicos(z$fecha));sigma<-mad(residuals(fit),constant=1.4826)
    if(!is.finite(sigma)||sigma==0)sigma<-sd(residuals(fit))
    umbral<-as.numeric(quantile(tr$lluvia,.99,na.rm=TRUE))
    z[,`:=`(referencia_temp=as.numeric(pred),z_robusto=(temperatura-as.numeric(pred))/sigma,umbral_lluvia=umbral)]
    z[,`:=`(anomalia_temp=abs(z_robusto)>3,anomalia_lluvia=lluvia>umbral & lluvia>1,periodo=ifelse(fecha<=CFG$fecha_calibracion,"calibración","posterior"))]
    an[[u]]<-z
  }
  S$anomalias<-rbindlist(an)
  escribir_csv(S$anomalias,file.path(RUN$dir,"anomalias_diarias.csv"))
  registrar("F05","Referencia robusta","Temperatura: residuo/MAD > 3; lluvia: percentil 99 y > 1 mm","Los umbrales se estiman únicamente hasta 2023. Una anomalía es una señal estadística, no un desastre confirmado ni un dato a borrar.")
  generar_figuras("F05");finalizar_fase("F05")
}
