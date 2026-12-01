> Este archivo describe la adquisición inicial. El estado actual del proyecto y sus lanzadores están en LEEME_PROYECTO.md.

# Datos preparados: clima de Peru y Nino 1+2

Estado: adquisicion de datos completada; analisis, codigo R y dashboard pendientes de las siguientes indicaciones de la usuaria.

## Proyecto propuesto
Analisis temporal de lluvia y temperatura en la costa peruana, comparacion territorial y relacion estadistica con Nino 1+2. Tumbes, Piura, Chiclayo y Trujillo representan costa norte; Lima es contraste de costa central; Cajamarca es contraste de sierra norte. Las coordenadas son referencias geograficas; NO son estaciones SENAMHI.

## Archivo principal
01_Datos/Preparados/peru_clima_horario_2015_2026.csv
625.536 filas de datos: 104.256 horas por ubicacion, seis ubicaciones.
Periodo: 2015-01-01 00:00 a 2026-11-22 23:00, America/Lima (UTC-05).
Cinco variables meteorologicas: temperatura, humedad, precipitacion, presion al nivel del mar y viento.
Modelo fijado explicitamente: ERA5 mediante Open-Meteo. Estimaciones de reanalisis, no observaciones directas de sensores. ERA5 tiene resolucion nominal aproximada de 0,25 grados; las coordenadas devueltas se preservan, no se interpretan como estaciones.
Los seis CSV individuales tambien se conservan. No sumarlos al consolidado: contienen los mismos registros.

## Originales
Se conservan intactas las seis respuestas JSON de la API y el archivo de texto NOAA. Cada solicitud tiene URL, fecha UTC, unidades, coordenadas devueltas, tamano y SHA256 en los inventarios. El CSV consolidado se obtuvo sin imputar, filtrar extremos ni eliminar registros.

## Indice Nino 1+2
01_Datos/Preparados/nino12_mensual_noaa_1948_2026.csv
948 meses calendario, 946 publicados; ultimo publicado: octubre de 2026. Noviembre y diciembre aparecen vacios y etiquetados, segun -99.99 de la fuente consultada.
Anomalias mensuales en grados Celsius, fuente NOAA PSL; archivo identificado como ERSST V6, referencia 1981-2010. No confundir este indice con ICEN oficial peruano ni con Nino 3.4. No declarar categorias de El Nino a partir de un unico valor.
Para unir con el clima se requiere agregar las variables meteorologicas a escala mensual o justificar otro tratamiento. No convertir los valores mensuales repetidos en observaciones independientes. En pronostico solo se usaran valores conocidos al momento de emitirlo: hay retraso de publicacion.

## Datos recientes separados
01_Datos/Preparados/peru_clima_reciente_snapshot.csv
2.016 filas, seis ubicaciones, del 2026-11-22 al 2026-12-05 (336 horas por ubicacion).
Es una captura puntual de la API operativa: mezcla estimaciones archivadas y pronosticos del proveedor. NO es una fuente de observaciones confirmadas ni una continuacion homogenea de ERA5. La columna tipo_dato distingue pasado/futuro respecto del momento de consulta. No se guardo una fecha de emision de corrida porque la respuesta no la identifica.
Se conserva JSON original y URL. La actualizacion automatica aun NO esta implementada.

## Verificaciones realizadas
Lectura JSON valida, columnas presentes, 104.256 horas por ubicacion, continuidad de una hora, fechas inicial/final, longitudes de columnas, cero nulos en las cinco variables y cero precipitaciones negativas. Es una auditoria de descarga, no una validacion meteorologica contra estaciones. Falta analizar extremos, sesgos y homogeneidad antes del modelado.

## Informacion geogra fica
01_Datos/Preparados/ubicaciones_peru.geojson contiene seis puntos de referencia para un futuro mapa. No incluye fronteras administrativas ni estaciones observadas.

## Pendiente y limites
- No se escribio codigo del proyecto R, no se entrenaron modelos y no se generaron figuras.
- No se implemento scraping ni se descargaron series SENAMHI. Consultas API no son scraping HTML.
- Fuentes oficiales candidatas para scraping y contexto: SENAMHI y ENFEN. Se verificaran acceso, estructura y fechas antes de implementarlo.
- Lluvia/temperatura no bastan para predecir inundaciones fluviales: faltan caudales, cuenca, exposicion y etiquetas de impacto. El objetivo inicial son variables meteorologicas y anomalias.
- Oleaje, lluvia y sismicidad son fenomenos distintos; no atribuir automaticamente Costa Verde a lluvia ni relacionar sismos con El Nino.
- 2015-2026 sirve para modelado, pero no constituye una normal climatologica de 30 anos. Las comparaciones estacionales deben describir su periodo de referencia.
- Para evaluar: cortes cronologicos, modelos base y validacion temporal, sin usar datos futuros ni reanalisis futuros como predictores conocidos.
- Las predicciones del modelo academico seran distintas de las del proveedor. Los pronosticos descargados no son resultados de nuestro modelo.

## Requisitos conservados para la etapa siguiente
Trabajo individual en R por fases; bitacoras con justificacion, version y resultado de cada ejecucion real; al menos diez figuras con ID por fase; Excel maestro al finalizar; dashboard con mapa, hilo del proyecto, codigo explicado, resultados, bitacora y seccion reciente; informe PDF y entrega con codigo y dataset en archivo RAR con el nombre solicitado por la docente.
No se ha declarado completado ninguno de esos entregables finales.

## Uso y atribucion
Documentacion: https://open-meteo.com/en/docs/historical-weather-api
Servicio reciente: https://open-meteo.com/en/docs
Indice: https://psl.noaa.gov/data/correlation/nina1.anom.data
Licencias y atribuciones deben citarse en el informe: Open-Meteo y proveedor original ERA5 (Copernicus/ECMWF), NOAA PSL para el indice. Consultar sus condiciones vigentes antes de publicar una aplicacion.

La documentacion tecnica de los datos y la auditoria se encuentran en 02_Documentacion. Abrir el CSV con UTF-8, separador coma y punto decimal; los encabezados de unidad estan en diccionario_datos.csv.
