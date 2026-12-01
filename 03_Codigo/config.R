# CONFIGURACION CENTRAL | Proyecto individual de series de tiempo
# Version 3.0.0 | Angela Luz Mamani Castro
CFG <- list(version = "3.0.0", semilla = 20261130L, horizonte = 14L,
  historico = "01_Datos/Preparados/peru_clima_horario_2015_2026.csv",
  nino = "01_Datos/Preparados/nino12_mensual_noaa_1948_2026.csv",
  fecha_calibracion = as.Date("2023-12-31"),
  origenes = as.Date(c("2024-12-31","2025-06-30","2025-12-31")),
  horizonte_validacion = 28L, arboles = 120L)
UBICACIONES <- data.table::data.table(
  ubicacion=c("Tumbes","Piura","Chiclayo","Trujillo","Lima","Cajamarca"),
  lat=c(-3.5669,-5.1945,-6.7714,-8.1116,-12.0464,-7.1617),
  lon=c(-80.4515,-80.6328,-79.8409,-79.0287,-77.0428,-78.5128),
  icao=c("SPME","SPUR","SPHI","SPRU","SPJC","SPJR"))
FASES <- data.table::data.table(
  fase=sprintf("F%02d",1:9),
  titulo=c("Adquisición y unificación","Auditoría y limpieza","Exploración territorial",
           "Estructura temporal y ENSO","Detección de anomalías","Modelos y validación",
           "Scraping y pronóstico actualizado","Monitoreo sísmico regional","Trazabilidad y entrega"),
  proposito=c("Reunir fuentes sin perder su identidad ni frecuencia.",
    "Comprobar integridad y señalar valores físicamente inválidos sin borrar extremos reales.",
    "Comparar lluvia, temperatura y distribución estacional por ubicación.",
    "Separar tendencia y estacionalidad; explorar asociaciones sin atribuir causalidad.",
    "Detectar desviaciones frente a referencias estimadas solo con el pasado.",
    "Comparar cuatro métodos con validación temporal y una prueba final reservada.",
    "Extraer HTML meteorológico, conservar versiones y contrastar con estimaciones operativas.",
    "Comparar eventos sísmicos registrados y distancias a ciudades; no predecir terremotos.",
    "Documentar evidencia, versiones, límites y archivos reutilizables."),
  color=c("#b51235","#6f3fa8","#007f8b","#c16e12","#c13468","#2756a3","#15775d","#b66024","#633a87"),
  fondo=c("#fbe8ee","#ebdcff","#d9f1ec","#ffedc3","#f5d3e4","#dfe9fd","#d8efe9","#f8e4d5","#eadcf3"))
