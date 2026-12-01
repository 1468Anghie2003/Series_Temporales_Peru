# PERÚ TEMPORAL — presentación lista
Autora: Angela Luz Mamani Castro. Proyecto individual de minería de datos y series de tiempo.

## Abrir y presentar
1. Doble clic en ABRIR_DASHBOARD.bat.
2. Abrir http://127.0.0.1:7463 .
3. Si tenías una versión anterior abierta, presionar Ctrl+F5.
4. Recorrido sugerido: Inicio → Territorio → El Niño → Fases → Laboratorio → Pronóstico → Extremos → Sismos → Resultados → Bitácora.
5. Para demostrar el procesamiento, entrar en Laboratorio, elegir ciudad/variable e iniciar. Se recalculan controles, agregados, rezagos y predicciones; no se finge un nuevo entrenamiento.
6. Para consultar internet de verdad, usar Bitácora → Actualizar fuentes y pronóstico. El panel conserva la versión válida mientras termina otra consulta.

## Objetivo y alcance
Detectar episodios meteorológicos extremos en seis referencias del Perú, explorar su asociación con Niño 1+2, evaluar modelos diarios y presentar los siete días posteriores a hoy. Un módulo complementario analiza sismos registrados, profundidad y cercanía.
No se atribuyen sismos a El Niño ni se anuncia el próximo terremoto. Las señales de lluvia son comparaciones estadísticas, no probabilidades de inundación o de daños urbanos.

## Datos completos para la docente
07_Entrega/Dataset_Completo_Peru.csv conserva seis tipos de registro:
- ERA5 horario: 625.536 filas, del 01/01/2015 al 22/11/2026.
- Niño 1+2 NOAA: serie mensual desde 1948; meses no publicados ausentes.
- Operativo Open-Meteo: estimaciones archivadas y previsiones horarias, diferenciadas.
- METAR NOAA: reportes aeroportuarios extraídos mediante scraping HTML.
- Pronóstico diario Open-Meteo: hoy y siete días posteriores para seis ciudades.
- USGS ComCat: eventos reportados desde 2015 dentro del recuadro de Perú y su entorno.

La ejecución integrada contiene 633.851 filas y 52 campos; una nueva consulta puede cambiar el conteo. El metadata registra el conteo y SHA256 de cada versión.
Filtrar tipo_registro y respetar frecuencia antes de modelar: una unión de fuentes no es una serie de frecuencia homogénea.
CSV UTF-8 con BOM, coma como separador y punto decimal. El diccionario está junto al dataset.

## Nueve fases y 90 figuras
F01 adquisición e integración; F02 calidad y agregación; F03 exploración territorial; F04 estacionalidad y contexto ENSO; F05 anomalías; F06 modelos y validación; F07 scraping y pronóstico; F08 actividad sísmica; F09 cierre y entrega.
Cada fase tiene diez figuras con ID, entradas, tratamiento, salidas, lectura, script principal explicado y bitácora.
En versiones antiguas 1.x, F08 identificaba el cierre; desde 2.0 el cierre es F09. Citar siempre ID y ejecución/versión.

## Cómo se valida
Se comparan persistencia semanal, referencia anual, armónicos + AR(1) y bosque recursivo. Tres orígenes temporales determinan el ganador; los últimos 28 días históricos se reservan para prueba.
El panel muestra MAE, RMSE, sesgo, comparación con persistencia, bootstrap exploratorio de bloques y cobertura empírica de bandas.
El pronóstico operativo externo y el modelo académico propio conservan identidades diferentes: el MAE académico no se atribuye al proveedor.
Las asociaciones con Niño 1+2 son exploratorias; no se usa un índice futuro no publicado.

## Mapa y diseño
El mapa incluye cartografía Natural Earth local y funciona sin claves. Las calles opcionales usan OpenStreetMap con internet. Color, tamaño, fecha y leyenda se explican debajo.
Las nubes, gotas y sol son iconos volumétricos locales. Las fuentes están guardadas en el proyecto y no dependen de Google Fonts al presentar.
Las secciones tienen filtros, gráficos interactivos, galería ampliable, código resaltado y temas claro/oscuro con control de animación.

## Bitácoras y versiones
06_Bitacoras/Bitacora_Maestra.xlsx reúne hojas de pasos, ejecuciones, figuras, modelos, fuentes, versiones, ENSO, anomalías, señales, sismos, episodios, contrastes, semana, calidad, diccionario y laboratorios.
Cada ejecución conserva originales, CSV, código y Excel en 04_Resultados/ejecuciones/RUN_... .
Las demostraciones tienen ID SIM y registran que no descargaron fuentes ni reentrenaron modelos. Sus predicciones sí se recalculan.
La última versión válida se indica en 04_Resultados/ultima_ejecucion.json. Los fallos no reemplazan ese estado.

## Comandos
- ABRIR_DASHBOARD.bat: abre el panel y actualiza fuentes al iniciar un nuevo servidor.
- ACTUALIZAR_EN_VIVO.bat: consulta fuentes y reutiliza modelos; genera F07–F09.
- EJECUTAR_ANALISIS.bat: vuelve a calcular el análisis completo, incluidos modelos.
- DETENER_DASHBOARD.bat: cierra el servidor del proyecto cuando no hay un cálculo activo.

Se verificaron las salidas del servidor, filtros de las nueve fases y el laboratorio completo; los registros están en 08_Pruebas/dashboard_v21.log. Las capturas de revisión están en 08_Pruebas/Capturas.
Los detalles del entorno R/Windows se conservan en 02_Documentacion/NOTAS_ENTORNO.md. No hace falta instalar paquetes para corregir el mapa.
El informe final está en 09_Informe/Informe_Series_Temporales_Peru_Angela_Mamani.pdf. La copia limpia para la docente está en 10_Entrega_Docente.
