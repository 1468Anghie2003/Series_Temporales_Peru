# Lanzamiento aislado: un R hijo no debe compartir el directorio temporal del servidor.
lanzar_r_seguro <- function(root,args,log) {
  temporal<-file.path(root,"04_Resultados/temporales");dir.create(temporal,recursive=TRUE,showWarnings=FALSE)
  keys<-c("R_SESSION_TMPDIR","TMPDIR");old<-Sys.getenv(keys,unset=NA_character_)
  on.exit({for(k in keys)if(is.na(old[[k]]))Sys.unsetenv(k) else do.call(Sys.setenv,setNames(list(old[[k]]),k))},add=TRUE)
  Sys.unsetenv("R_SESSION_TMPDIR");Sys.setenv(TMPDIR=normalizePath(temporal,winslash="/"))
  exe<-file.path(root,"Herramientas/R-4.5.3/bin/Rscript.exe");if(!file.exists(exe))exe<-file.path(R.home("bin"),"Rscript.exe")
  system2(exe,args,stdout=file.path(root,log),stderr=file.path(root,log),wait=FALSE,invisible=TRUE)
}
