small<-tags$small
em<-tags$em
# Componentes visuales locales: iconos volumétricos, textos y tarjetas.
fmt<-function(x,d=1)ifelse(is.finite(x),format(round(x,d),nsmall=d,big.mark=".",decimal.mark=",",trim=TRUE),"s/d")
fecha_es<-function(x)c("dom","lun","mar","mié","jue","vie","sáb")[as.integer(format(as.Date(x),"%w"))+1]
larga<-function(x)paste(as.integer(format(as.Date(x),"%d")),c("ene","feb","mar","abr","may","jun","jul","ago","sep","oct","nov","dic")[as.integer(format(as.Date(x),"%m"))])
esc<-function(x)as.character(htmltools::htmlEscape(as.character(x)))
descripcion_tiempo<-function(codigo) {
  if(!length(codigo)||is.na(codigo))return("Sin código meteorológico")
  if(codigo==0)return("Cielo despejado")
  if(codigo %in% 1:2)return("Parcialmente nublado")
  if(codigo==3)return("Cielo cubierto")
  if(codigo %in% c(45,48))return("Niebla")
  if(codigo %in% c(51,53,55,56,57))return("Llovizna")
  if(codigo %in% c(61,63,65,66,67))return("Lluvia")
  if(codigo %in% c(71,73,75,77,85,86))return("Nieve")
  if(codigo %in% c(80,81,82))return("Chubascos")
  if(codigo %in% c(95,96,99))return("Tormenta")
  "Condiciones variables"
}
weather_icon<-function(code=3,size="normal") {
  tipo<-if(!length(code)||is.na(code))"cloudy" else if(code==0)"sunny" else if(code %in% c(1,2))"partial" else if(code %in% c(95,96,99))"storm" else if(code>=51)"rainy" else "cloudy"
  div(class=paste("weather-icon",tipo,size),role="img",title=descripcion_tiempo(code),"aria-label"=descripcion_tiempo(code),
    span(class="sun-orb"),div(class="cloud-volume",span(class="puff p1"),span(class="puff p2"),span(class="puff p3"),span(class="cloud-base")),
    div(class="rain-drops",lapply(1:6,function(i)span(class=paste0("drop d",i)))),span(class="lightning"))
}
ico<-function(name="arrow") {
  d<-switch(name,arrow="M4 12h16m-6-6 6 6-6 6",play="m8 5 11 7-11 7Z",pause="M8 5v14M16 5v14",reset="M4 10a8 8 0 1 1 1 8M4 4v6h6",download="M12 3v12m-5-5 5 5 5-5M4 16v5h16v-5",check="m5 12 4 4 10-10",search="M20 20l-5-5m2-5a7 7 0 1 1-14 0 7 7 0 0 1 14 0",layers="m3 8 9-5 9 5-9 5Zm0 5 9 5 9-5m-18 5 9 5 9-5",code="m8 6-6 6 6 6m8-12 6 6-6 6M14 3l-4 18",book="M4 3h13a3 3 0 0 1 3 3v15H7a3 3 0 0 1-3-3Zm0 15a3 3 0 0 1 3-3h13",pin="M12 22s8-8 8-14A8 8 0 0 0 4 8c0 6 8 14 8 14ZM12 5v6",pulse="M2 12h4l3-8 5 16 3-8h5","M4 12h16")
  HTML(paste0('<svg class="line-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="',d,'"/></svg>'))
}
card<-function(...,class="")div(class=paste("panel-card",class),...)
note<-function(...,red=FALSE)div(class=if(red)"insight-note warm" else "insight-note",...)
pill<-function(text,color="")span(class=paste("pill",color),text)
kpi<-function(value,label,detail=NULL,color="rose")div(class=paste("metric-card",color),span(class="metric-label",label),strong(class="metric-value",value),if(!is.null(detail))span(class="metric-detail",detail))
page_title<-function(kicker,title,text=NULL)div(class="section-heading",span(class="eyebrow",kicker),h1(title),if(!is.null(text))p(text))
go_btn<-function(text,to,class="btn-editorial")tags$button(type="button",class=paste("go-nav",class),"data-nav"=to,text,ico("arrow"))
explainer<-function(title,text,type="lectura")div(class=paste("explainer",type),span(class="eyebrow",if(type=="metodo")"CÓMO SE CALCULA" else if(type=="limite")"ALCANCE DEL RESULTADO" else "CÓMO LEER ESTE RESULTADO"),h4(title),p(text))
plot_layout<-function(p,y="",x="Fecha",title=NULL) {
  plotly::config(plotly::layout(p,paper_bgcolor="rgba(0,0,0,0)",plot_bgcolor="rgba(0,0,0,0)",font=list(family="Manrope",color="#66566e",size=12),title=if(is.null(title))NULL else list(text=title,font=list(family="Fraunces",size=19)),xaxis=list(title=x,gridcolor="#ece3eb",zeroline=FALSE),yaxis=list(title=y,gridcolor="#ece3eb",zeroline=FALSE),legend=list(orientation="h",y=-.19,x=0,font=list(size=11)),margin=list(l=65,r=28,t=if(is.null(title))28 else 55,b=70),hovermode="x unified"),displaylogo=FALSE,modeBarButtonsToRemove=c("select2d","lasso2d"),responsive=TRUE)
}
model_label<-function(x)unname(c(Persistencia_7d="Persistencia semanal",Estacional_365d="Referencia anual",Armonicos_AR1="Estacionalidad + AR(1)",Bosque_recursivo="Bosque recursivo")[x])

empty_plot<-function()plotly::plot_ly(x=numeric(),y=numeric(),type="scatter",mode="lines",showlegend=FALSE)
