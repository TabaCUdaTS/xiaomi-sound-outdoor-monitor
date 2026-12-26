$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$script = Join-Path $root 'XiaomiMonitor.ps1'
if (-not (Test-Path -LiteralPath $script -PathType Leaf)) {
    throw 'Extraia os arquivos do pacote na mesma pasta de XiaomiMonitor.ps1.'
}
$csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $csc -PathType Leaf)) {
    throw 'Compilador do .NET Framework 64 bits nao localizado.'
}
$source = Join-Path $root 'XiaomiMonitorLauncher.cs'
$target = Join-Path $root 'XiaomiMonitor-GUI.exe'
$ico = Join-Path $root 'XiaomiMonitor.ico'
if (-not (Test-Path -LiteralPath $ico -PathType Leaf)) {
    $ico = Join-Path $root 'Launcher-Xiaomi.ico'
}
$compilerArgs = @('/nologo', '/target:winexe', '/platform:x64', '/optimize+', '/reference:System.Windows.Forms.dll', ('/out:' + $target))
if (Test-Path -LiteralPath $ico -PathType Leaf) {
    $compilerArgs += ('/win32icon:' + $ico)
}
$compilerArgs += $source
& $csc @compilerArgs
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $target -PathType Leaf)) {
    throw 'A compilacao do launcher falhou.'
}
Write-Host ('Pronto: ' + $target) -ForegroundColor Green
