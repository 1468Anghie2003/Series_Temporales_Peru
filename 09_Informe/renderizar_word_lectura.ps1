$ErrorActionPreference='Stop'
$w=$null;$d=$null
try {
 $w=New-Object -ComObject Word.Application
 $w.Visible=$false;$w.DisplayAlerts=0;$w.ScreenUpdating=$false
 $prevImpresion=$w.Options.PrintBackground
 $prevCampos=$w.Options.UpdateFieldsAtPrint
 $w.Options.PrintBackground=$false;$w.Options.UpdateFieldsAtPrint=$false
 $d=$w.Documents.Open('C:\Users\HP\Desktop\SeriesTiempo\09_Informe\Informe_Series_Temporales_Peru_Angela_Mamani.docx',$false,$true,$false)
 'COPIA_LECTURA_ABIERTA'
 $d.SaveAs2('C:\Users\HP\Desktop\SeriesTiempo\09_Informe\QA\Informe_revision.pdf',17)
 'PDF_GENERADO'
 @{paginas=$d.ComputeStatistics(2);imagenes=$d.InlineShapes.Count;campos=$d.Fields.Count;tablas=$d.Tables.Count} | ConvertTo-Json | Set-Content -LiteralPath 'C:\Users\HP\Desktop\SeriesTiempo\09_Informe\QA\resultado_word.json' -Encoding UTF8
} finally { if($d){$d.Close(0)};if($w){$w.Options.PrintBackground=$prevImpresion;$w.Options.UpdateFieldsAtPrint=$prevCampos;$w.Quit(0)} }
