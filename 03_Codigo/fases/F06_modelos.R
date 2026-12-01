# F06 | Pronóstico diario: validación de origen móvil y prueba final
# 1. Construir predictores estrictamente anteriores al objetivo.
caracteristicas <- function(y,fecha) {
  n<-length(y);x<-armonicos(fecha)
  x$lag1<-shift(y,1);x$lag7<-shift(y,7);x$lag14<-shift(y,14)
  x$media7<-frollmean(shift(y,1),7);x$media14<-frollmean(shift(y,1),14)
  x
}
ajustar <- function(y,fecha,metodo,lluvia=FALSE) {
  stopifnot(length(y)==length(fecha),all(is.finite(y)),length(y)>730)
  m<-list(metodo=metodo,y=y,fecha=as.Date(fecha),lluvia=lluvia)
  if(metodo=="Armonicos_AR1") {
    yy<-if(lluvia)log1p(y) else y
    m$modelo<-stats::arima(yy,order=c(1,0,0),xreg=as.matrix(armonicos(fecha)),method="ML",optim.control=list(maxit=1000));if(m$modelo$code!=0)m$modelo<-stats::arima(yy,order=c(1,0,0),xreg=as.matrix(armonicos(fecha)),method="ML",optim.control=list(maxit=3000));if(m$modelo$code!=0)stop("AR(1) no convergió tras reintento; no se publica como modelo válido");m$modelo$call$xreg<-as.matrix(armonicos(fecha))
  }
  if(metodo=="Bosque_recursivo") {
    # Ventana reciente máxima de cinco años; no contiene etiquetas futuras.
    idx<-seq.int(max(1,length(y)-1825),length(y));yy<-y[idx];ff<-fecha[idx]
    dat<-data.frame(y=if(lluvia)log1p(yy) else yy,caracteristicas(yy,ff));dat<-dat[complete.cases(dat),]
    m$modelo<-ranger::ranger(y~.,dat,num.trees=CFG$arboles,min.node.size=10,mtry=4,seed=CFG$semilla,num.threads=2)
  }
  m
}
predecir <- function(m,h) {
  if(m$metodo=="Bosque_recursivo" && !requireNamespace("ranger",quietly=TRUE))stop("Se requiere ranger para predecir con el bosque")
  fechas<-seq(max(m$fecha)+1,by="day",length.out=h)
  if(m$metodo=="Armonicos_AR1") {
    p<-as.numeric(predict(m$modelo,n.ahead=h,newxreg=as.matrix(armonicos(fechas)))$pred)
    if(m$lluvia)p<-pmax(0,expm1(p));return(p)
  }
  vals<-m$y;res<-numeric(h)
  for(i in seq_len(h)) {
    if(m$metodo=="Persistencia_7d")p<-tail(vals,7)[1]
    if(m$metodo=="Estacional_365d")p<-tail(vals,365)[1]
    if(m$metodo=="Bosque_recursivo") {
      f<-caracteristicas(c(vals,NA_real_),c(m$fecha,fechas[seq_len(i)]));row<-tail(f,1)
      p<-as.numeric(predict(m$modelo,data=row,num.threads=2)$predictions);if(m$lluvia)p<-pmax(0,expm1(p))
    }
    res[i]<-p;vals<-c(vals,p)
  }
  res
}
# 2. Seleccionar con tres cortes previos y reservar últimos 28 días.
fase_06 <- function() {
  iniciar_fase("F06");set.seed(CFG$semilla)
  metodos<-c("Persistencia_7d","Estacional_365d","Armonicos_AR1","Bosque_recursivo")
  metricas<-list();predicciones<-list();ganadores<-list();modelos<-list();contador<-0L
  ultimo<-max(S$diario$fecha);holdout<-as.Date(ultimo)-CFG$horizonte_validacion
  for(u in unique(S$diario$ubicacion)) for(v in c("temperatura","lluvia")) {
    z<-S$diario[ubicacion==u][order(fecha)];stopifnot(!anyNA(z[[v]]))
    for(o in CFG$origenes) {
      origen<-as.Date(o,origin="1970-01-01");tr<-z[fecha<=origen];te<-z[fecha>origen][1:CFG$horizonte_validacion]
      stopifnot(max(tr$fecha)<min(te$fecha),max(te$fecha)<=holdout)
      for(met in metodos) {
        fit<-ajustar(tr[[v]],tr$fecha,met,v=="lluvia");p<-predecir(fit,nrow(te));contador<-contador+1L
        metricas[[contador]]<-data.table(ubicacion=u,variable=v,metodo=met,particion="validacion",origen=origen,t(metrica(te[[v]],p)))
        predicciones[[contador]]<-data.table(ubicacion=u,variable=v,metodo=met,particion="validacion",origen=origen,fecha=te$fecha,real=te[[v]],predicho=p,horizonte=seq_along(p))
      }
    }
    tmp<-rbindlist(metricas)[ubicacion==u & variable==v & particion=="validacion",.(MAE=mean(MAE)),by=metodo][order(MAE)]
    mejor<-tmp$metodo[1];clave<-paste(u,v,sep="__")
    ganadores[[clave]]<-data.table(ubicacion=u,variable=v,metodo=mejor,MAE_validacion=tmp$MAE[1])
    # Prueba final: evaluar TODOS sin modificar la selección.
    for(met in metodos) {
      tr<-z[fecha<=holdout];te<-z[fecha>holdout];fit<-ajustar(tr[[v]],tr$fecha,met,v=="lluvia");p<-predecir(fit,nrow(te));contador<-contador+1L
      metricas[[contador]]<-data.table(ubicacion=u,variable=v,metodo=met,particion="prueba",origen=holdout,t(metrica(te[[v]],p)))
      predicciones[[contador]]<-data.table(ubicacion=u,variable=v,metodo=met,particion="prueba",origen=holdout,fecha=te$fecha,real=te[[v]],predicho=p,horizonte=seq_along(p))
    }
    modelos[[clave]]<-ajustar(z[[v]],z$fecha,mejor,v=="lluvia")
    registrar("F06",paste("Selección",u,v),mejor,"Menor MAE medio en tres bloques de 28 días anteriores a la prueba. Bosque recursivo: ninguna etiqueta futura ni predictor meteorológico futuro.")
    progreso("F06","ejecutando",paste("Modelos completados:",u,v))
  }
  S$metricas<-rbindlist(metricas);S$predicciones<-rbindlist(predicciones);S$ganadores<-rbindlist(ganadores)
  S$modelos<-modelos
  S$calibracion_intervalos<-merge(S$predicciones[particion=="validacion"],S$ganadores[,.(ubicacion,variable,metodo)],by=c("ubicacion","variable","metodo"))[,.(q90=as.numeric(quantile(abs(real-predicho),.90))),by=.(ubicacion,variable)]
  escribir_csv(S$metricas,file.path(RUN$dir,"metricas.csv"));escribir_csv(S$predicciones,file.path(RUN$dir,"predicciones_validacion.csv"));escribir_csv(S$ganadores,file.path(RUN$dir,"modelos_seleccionados.csv"))
  saveRDS(modelos,file.path(RUN$dir,"modelos.rds"),compress=TRUE)
  registrar("F06","Evaluación final",paste(nrow(S$metricas),"combinaciones corte/modelo"),"El bloque final no interviene en selección. sMAPE define 0/0 como cero. Intervalos empíricos usan solo errores de validación; cobertura futura no garantizada.")
  generar_figuras("F06");finalizar_fase("F06")
}
