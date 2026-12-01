# Publicación del proyecto y del dashboard

Repositorio: https://github.com/1468Anghie2003/Series_Temporales_Peru

Página web: https://1468Anghie2003.github.io/Series_Temporales_Peru/

Publicación autorizada por Angela. La fuente de GitHub Pages está configurada como GitHub Actions. Consultar el estado del último despliegue en la pestaña Actions.

## Primera subida con Git Bash

Abrir Git Bash en la carpeta SeriesTiempo. Revisar README.md, informe y .gitignore. No añadir los CSV grandes sin comprimir, las carpetas de herramientas o las corridas completas.

~~~bash
cd /c/Users/HP/Desktop/SeriesTiempo
git init
git branch -M main
git remote add origin https://github.com/1468Anghie2003/Series_Temporales_Peru.git
git add README.md LEEME_DATOS.md LEEME_PROYECTO.md FUENTES_Y_LICENCIAS.md .gitignore .gitattributes .github docs 02_Documentacion 03_Codigo 05_Dashboard 09_Informe *.bat *.Rproj
git status
~~~

Si origin ya existe, comprobarlo con git remote -v y usar git remote set-url origin URL. Si el repositorio ya contiene commits, recuperar y revisar su historia antes de subir; no usar push --force. Los comandos finales, cuando se decida publicar, son git commit -m 'Proyecto de series temporales de Peru' y git push -u origin main. La autenticación se realiza con la cuenta de Angela mediante Git Credential Manager; no incluir tokens en archivos.

## Activar la página

1. Abrir el repositorio en GitHub e ir a Settings → Pages.
2. En Build and deployment → Source elegir GitHub Actions.
3. Ir a Actions, seleccionar Publicar dashboard en GitHub Pages y ejecutar Run workflow sobre main, o subir un commit que active el flujo.
4. Esperar a que build y deploy finalicen correctamente. Abrir el enlace del entorno github-pages.
5. Comprobar Inicio, mapa, Pronóstico, Fases, las tres descargas y los botones de actualización de las APIs.

El archivo .github/workflows/pages.yml publica docs. Las rutas son relativas: funcionan bajo /Series_Temporales_Peru/. No elegir un despliegue del Shiny app.R en Pages; GitHub Pages solo sirve la versión HTML/CSS/JavaScript.

## Actualizaciones posteriores

Primero ejecutar R localmente, revisar calidad y bitácora, luego ACTUALIZAR_WEB.bat. Subir docs actualizado junto con el código que cambió. La página realiza consultas de APIs públicas al abrirse, conserva el snapshot si fallan y marca las fechas reales. Esas consultas no modifican los archivos del repositorio ni reentrenan los modelos.

## Dataset para la docente y límites de GitHub

El CSV completo supera 100 MiB y no se debe subir directamente al Git convencional. docs/assets/descargas/Dataset_Completo_Peru.csv.gz es la copia completa comprimida, no una muestra. Entradas_Analisis.zip incluye el histórico y resultados separados. Al descomprimir, devolver los datos a sus rutas antes de ejecutar R. Para entregar la reproducción íntegra usar la carpeta local o el RAR solicitado por la docente; el repositorio público excluye herramientas y múltiples corridas históricas. Si se desea publicar todos los originales, adjuntarlos después en un Release de GitHub o usar almacenamiento de datos con una licencia adecuada.

Las direcciones anteriores se dejan en el informe como enlaces de publicación prevista. Antes de enviar la versión final del informe se puede actualizar su estado una vez que Actions confirme el despliegue.
