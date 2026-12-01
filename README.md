# Series temporales del clima y la actividad sísmica en Perú

Proyecto individual de Angela Luz Mamani Castro para Minería de Datos DAT253, Carrera de Informática, UMSA. Docente: MSc. Menfy Morales Rios. Gestión 2026.

## Enlaces

- Repositorio: https://github.com/1468Anghie2003/Series_Temporales_Peru
- Dashboard web: https://1468Anghie2003.github.io/Series_Temporales_Peru/

El dashboard se publica mediante GitHub Pages y el flujo de GitHub Actions incluido en el repositorio.

## Informe y descargas

- [Informe completo en PDF](09_Informe/Informe_Series_Temporales_Peru_Angela_Mamani.pdf)
- [Informe editable en Word](09_Informe/Informe_Series_Temporales_Peru_Angela_Mamani.docx)
- [Dataset unificado completo, CSV comprimido](docs/assets/descargas/Dataset_Completo_Peru.csv.gz)
- [Entradas y resultados para reproducir el análisis](docs/assets/descargas/Entradas_Analisis.zip)
- [Bitácora maestra Excel](docs/assets/descargas/Bitacora_Maestra.xlsx)

Descomprimir Entradas_Analisis.zip en la raíz del proyecto antes de ejecutar el código R. El archivo conserva las rutas 01_Datos y 04_Resultados. El CSV unificado comprimido contiene todos los registros del dataset de entrega.

## Objetivo

Analizar temperatura y precipitación diarias en seis referencias de Perú, caracterizar temporadas y anomalías, comparar cuatro métodos de pronóstico con separación temporal y mostrar los siguientes siete días junto con un seguimiento sísmico independiente. Las señales estadísticas de lluvia se comparan con un percentil histórico. No son alertas oficiales de inundación, y los sismos no se predicen a partir de El Niño.

## Datos completos

El archivo para la docente es 07_Entrega/Dataset_Completo_Peru.csv. La copia comprimida, idéntica al descomprimirla, está en docs/assets/descargas/Dataset_Completo_Peru.csv.gz. Su diccionario está en la misma carpeta. La versión de análisis documentada integra 633.851 filas y 52 columnas de seis tipos de registro. Filtrar tipo_registro y frecuencia antes de modelar: los datos horarios, mensuales, diarios y sísmicos no son réplicas comparables.

Para entrenar se usa 01_Datos/Preparados/peru_clima_horario_2015_2026.csv (625.536 horas), no toda la unión heterogénea. El paquete Entradas_Analisis.zip de la web conserva entradas y resultados tabulares.

## Ejecución local en R

1. Abrir ABRIR_DASHBOARD.bat en Windows. Se muestra http://127.0.0.1:7463/.
2. EJECUTAR_ANALISIS.bat ejecuta las nueve fases; ACTUALIZAR_EN_VIVO.bat consulta las fuentes recientes y reutiliza los modelos válidos.
3. El botón Actualizar fuentes y pronóstico guarda originales HTML y JSON, consultas, huellas y un nuevo RUN. La bitácora conserva los fallos de conexión con sus fechas.
4. DETENER_DASHBOARD.bat detiene únicamente el servidor identificado del proyecto.

El equipo necesita R y los paquetes enumerados en 02_Documentacion. Los ejecutables portátiles locales se excluyen del repositorio por tamaño. Consulte LEEME_PROYECTO.md y el informe para reproducir la instalación y las fases.

## Versión web en GitHub Pages

La carpeta docs contiene HTML, CSS, JavaScript, fuentes, cartografía, figuras y datos exportados. No necesita servidor de R para visualizar resultados. Reconstruye las predicciones de los doce modelos exportados; la prueba de paridad registra diferencias inferiores a 1e-6 frente a R. Consulta Open-Meteo y USGS desde el navegador y permite descargar la bitácora de esa sesión. El scraping HTML NOAA, el entrenamiento y la bitácora maestra Excel se ejecutan en la versión R local.

ACTUALIZAR_WEB.bat vuelve a exportar los datos y las figuras a docs después de ejecutar R. Luego se debe subir esa actualización al repositorio para cambiar el histórico público. Las consultas meteorológicas en la página actualizan la vista, no el repositorio ni el Excel compartido.

La guía 02_Documentacion/GUIA_GITHUB_PAGES.md explica la primera subida y la activación. El flujo .github/workflows/pages.yml publica exclusivamente docs y conserva rutas relativas válidas bajo Series_Temporales_Peru.

## Estructura

| Carpeta | Contenido |
|---|---|
| 01_Datos | Originales, archivos preparados y manifiestos |
| 02_Documentacion | Diccionario, decisiones, fuentes y guías |
| 03_Codigo | Pipeline en R, nueve fases y exportación web |
| 04_Resultados | Corridas versionadas, estado y modelos |
| 05_Dashboard | Aplicación R Shiny y recursos locales |
| 06_Bitacoras | Registro acumulado y Excel maestro |
| 07_Entrega | Dataset unificado para la docente |
| 08_Pruebas | Pruebas funcionales y comprobaciones |
| 09_Informe | Informe Word, evidencia y generador reproducible |
| docs | Dashboard estático publicable con GitHub Pages |

## Resultados y alcance

Histórico ERA5 2015-01-01 a 2026-11-22: seis ubicaciones, cinco variables y 26.064 días-ubicación. Validación con tres orígenes anteriores, horizonte de 28 días; prueba final 2026-10-26 a 2026-11-22. Se conservan 192 evaluaciones y 5.376 predicciones fuera de muestra. Los modelos seleccionados no siempre mejoran a la persistencia en la prueba final; la cobertura de las bandas empíricas también se informa. No se garantiza una cobertura del 90 %.

El catálogo USGS incluye Perú, mar y países vecinos dentro de latitud [-20,1], longitud [-84,-68]. Una distancia epicentral no equivale a intensidad o daños urbanos. No se estiman fechas ni magnitudes de próximos terremotos.

## Procedencia y atribuciones

Open-Meteo y ERA5, NOAA PSL/NWS, USGS ComCat, Natural Earth y geoBoundaries. Las bibliotecas Plotly y Leaflet conservan sus licencias en docs/assets/vendor. Ver FUENTES_Y_LICENCIAS.md y las referencias del informe. No se transfieren derechos sobre datos o marcas institucionales.
