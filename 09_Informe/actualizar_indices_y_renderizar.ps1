$ErrorActionPreference = 'Stop'
$baseInforme = 'C:\Users\HP\Desktop\SeriesTiempo\09_Informe'
$archivoInforme = Join-Path $baseInforme 'Informe_Series_Temporales_Peru_Angela_Mamani.docx'
$pdfRevision = Join-Path $baseInforme 'QA\Informe_revision.pdf'
$wordInforme = $null
$documentoInforme = $null
try {
 $wordInforme = New-Object -ComObject Word.Application
 $wordInforme.Visible = $false
 $wordInforme.DisplayAlerts = 0
 $wordInforme.AutomationSecurity = 3
 $wordInforme.Options.UpdateLinksAtOpen = $false
 $documentoInforme = $wordInforme.Documents.Open($archivoInforme, $false, $false, $false)
 Write-Output 'WORD_ABIERTO'
 for ($vueltaInforme=0; $vueltaInforme -lt 1; $vueltaInforme++) {
  [void]$documentoInforme.Fields.Update()
  foreach ($indiceInforme in $documentoInforme.TablesOfContents) { $indiceInforme.Update() }
  foreach ($indiceFigurasInforme in $documentoInforme.TablesOfFigures) { $indiceFigurasInforme.Update() }
  $documentoInforme.Repaginate()
  Write-Output ('INDICES_ACTUALIZADOS_' + $vueltaInforme)
 }
 Write-Output 'GUARDANDO_WORD'
 $documentoInforme.Save()
 Write-Output 'WORD_GUARDADO'
 $paginasInforme = $documentoInforme.ComputeStatistics(2)
 $palabrasInforme = $documentoInforme.ComputeStatistics(0)
 Write-Output 'EXPORTANDO_PDF'
 $documentoInforme.ExportAsFixedFormat($pdfRevision,17)
 Write-Output 'PDF_EXPORTADO'
 @{paginas=$paginasInforme;palabras=$palabrasInforme;campos=$documentoInforme.Fields.Count;tablas=$documentoInforme.Tables.Count;imagenes=$documentoInforme.InlineShapes.Count;hipervinculos=$documentoInforme.Hyperlinks.Count;indices_generales=$documentoInforme.TablesOfContents.Count;indices_figuras_tablas=$documentoInforme.TablesOfFigures.Count;pdf=$pdfRevision;docx=$archivoInforme} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $baseInforme 'QA\resultado_word.json') -Encoding UTF8
 Write-Output ('WORD_RENDERIZADO_PAGINAS_' + $paginasInforme)
} finally {
 if ($null -ne $documentoInforme) { $documentoInforme.Close(0);[void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($documentoInforme) }
 if ($null -ne $wordInforme) { $wordInforme.Quit(0);[void][Runtime.InteropServices.Marshal]::FinalReleaseComObject($wordInforme) }
 [GC]::Collect();[GC]::WaitForPendingFinalizers()
}
