# Verificación del entorno Windows

Se reprodujo un cierre nativo anómalo de R al descargar el paquete cli: código Windows 3221225477 (0xC0000005). También ocurre en una prueba mínima que solo carga cli, con R 4.5.1 y R 4.5.3 y con versiones cli 3.6.5 y 3.6.6. Una prueba de R base termina con código cero. Reinstalar cli y desactivar su hilo mediante variable de entorno no eliminó el problema en esta laptop.

Las aserciones de pruebas del núcleo y del servidor Shiny terminaron antes de ese cierre. El servidor local respondió HTTP 200 y permaneció activo. Los archivos resultado.json y las bitácoras identifican si el análisis terminó; un código de proceso anómalo al cerrar no debe confundirse con una aserción científica aprobada ni ocultarse.

Referencia del desarrollador con el mismo síntoma de cierre en Windows: https://github.com/r-lib/cli/issues/375 . No se modificaron internamente los paquetes para ocultar el fallo.

El control de navegador de esta sesión no estuvo disponible. Se comprobaron salidas de Shiny con testServer, entrega HTTP y figuras PNG; queda pendiente una inspección visual completa y de animaciones en el navegador de la usuaria.

Se corrigió el aislamiento de temporales entre el servidor y sus procesos de actualización: R_SESSION_TMPDIR no se comparte y los procesos hijos usan 04_Resultados/temporales. La apertura automática se volvió a ejecutar y finalizó con Excel y datos guardados. Los ensayos fallidos permanecen en el historial; el resumen conserva el estado final de cada run_id.
