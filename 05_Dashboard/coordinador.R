# Coordinador de módulos. Cada sesión muestra un estado completo, no resultados parciales.
server<-function(input,output,session) {
  state<-reactivePoll(2000,session,checkFunc=function()file.info(file.path(ROOT,"04_Resultados/ultima_ejecucion.json"))$mtime,valueFunc=read_latest)
  dat<-reactive({req(state());state()})
  visit<-function(v){updateTabsetPanel(session,"nav",selected=v);session$sendCustomMessage("navigate",v)}
  observeEvent(input$navigate,{if(input$navigate %in% names(nav_items))visit(input$navigate)})
  dt<-function(x,n=8,selection="none",escape=TRUE)DT::datatable(as.data.frame(x),rownames=FALSE,escape=escape,selection=selection,options=list(pageLength=n,scrollX=TRUE,dom="tip",autoWidth=TRUE,language=list(emptyTable="Sin registros para este filtro.",info="Registros _START_–_END_ de _TOTAL_",infoEmpty="Sin registros",paginate=list(previous="Anterior","next"="Siguiente")),columnDefs=list(list(className="dt-left",targets="_all"))))
  read_log<-function(n){p<-file.path(ROOT,"06_Bitacoras",n);if(file.exists(p))fread(p,encoding="UTF-8",showProgress=FALSE) else data.table()}
  # Cartografía local: siempre se dibuja el territorio aunque no haya internet.
  geography<-fromJSON("www/mapa/region.geojson",simplifyVector=FALSE)
  departamentos<-fromJSON("www/mapa/peru_departamentos.geojson",simplifyVector=FALSE)
  map_base<-function(streets=FALSE) {
    m<-leaflet(options=leafletOptions(minZoom=3,maxZoom=12,preferCanvas=TRUE,worldCopyJump=FALSE)) 
    if(streets)m<-addTiles(m,urlTemplate="https://tile.openstreetmap.org/{z}/{x}/{y}.png",attribution="© OpenStreetMap contributors",group="Calles",options=tileOptions(maxZoom=19))
    for(f in geography$features){peru<-f$properties$ADMIN=="Peru";m<-addGeoJSON(m,toJSON(f,auto_unbox=TRUE,digits=8),weight=if(peru)1.6 else .8,color=if(peru)"#ad839c" else "#c5b9c5",fillColor=if(peru)"#fbf5ee" else "#e6e4e5",fillOpacity=if(streets).22 else .92,group="Territorio local")}
    m<-addGeoJSON(m,toJSON(departamentos,auto_unbox=TRUE,digits=7),color="#b7a0ba",weight=.6,fill=FALSE,group="Límites departamentales")
    m<-addScaleBar(m,position="bottomright",options=scaleBarOptions(imperial=FALSE))
    m<-addLayersControl(m,overlayGroups=c("Límites departamentales"),options=layersControlOptions(collapsed=TRUE))
    m<-addControl(m,html="<strong>PERÚ / ENTORNO</strong><br>Cartografía local · sin clave",position="bottomleft")
    fitBounds(m,-84,-19,-68,1)
  }
  week<-reactive({s<-dat();req(!is.null(s$riesgo));s$riesgo[fecha>hoy_peru() & fecha<=hoy_peru()+7]})
  output$home_metrics<-renderUI({s<-dat();div(class="metrics-grid",kpi("625.536","Horas históricas","2015–2026 · seis referencias","rose"),kpi(nrow(s$figuras),"Figuras con ID","Diez por fase","lilac"),kpi(nrow(s$predicciones),"Predicciones evaluadas","Validación y prueba temporal","teal"),kpi(if(is.null(s$sismos))"—" else format(nrow(s$sismos),big.mark=".",decimal.mark=","),"Sismos reportados","Perú y entorno desde 2015","gold"))})
  output$hero_weather<-renderUI({s<-dat();req(s$semana);u<-input$hero_city;w<-s$semana[ubicacion==u & fecha==hoy_peru()+1][1];req(nrow(w),!is.na(w$codigo_tiempo));tagList(div(class="hero-weather-top",div(span(class="eyebrow",paste("MAÑANA ·",larga(w$fecha))),div(class="hero-temp",fmt(w$tmax,0),tags$small("°C"))),pill("PREVISIÓN","neutral")),weather_icon(w$codigo_tiempo,"large"),div(class="hero-weather-caption",descripcion_tiempo(w$codigo_tiempo)),div(class="hero-weather-bottom",div("Mínima",strong(paste(fmt(w$tmin,0),"°C"))),div("Lluvia",strong(paste(fmt(w$lluvia_mm),"mm"))),div("Probabilidad",strong(paste(fmt(w$prob_lluvia,0),"%")))),div(class="source-line",paste("Open-Meteo · consulta",substr(w$consultado_utc,1,16),"UTC")))})
  output$home_status<-renderUI({s<-dat();card(class="home-version",div(class="two-col",div(span(class="eyebrow","VERSIÓN PUBLICADA"),h3(paste("Análisis hasta",as.character(max(s$diario$fecha)))),p(paste("Código",s$version,"·",s$run_id)),p(class="source-line",paste("Fuentes recientes consultadas:",s$fecha_ejecucion,"UTC"))),div(h3("Organización de los resultados"),p("Usa el mapa para ubicar las señales, el pronóstico para mirar la semana y el laboratorio para explicar cómo se transforman los datos."),go_btn("Ver el tratamiento en vivo","laboratorio"))))})
  for(mod in c("servidor_clima.R","servidor_fases.R","servidor_eventos.R","servidor_resultados.R","laboratorio.R","servidor_bitacora.R"))source(mod,local=TRUE,encoding="UTF-8")
}
