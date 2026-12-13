param([string]$DevEcoHome = 'D:\DevEco Studio')
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
if ($projectRoot -match '[^\x00-\x7F]') { throw 'DevEco 不支持当前含中文的工程路径，请放在英文路径下构建。' }
$env:DEVECO_SDK_HOME = Join-Path $DevEcoHome 'sdk'
$env:JAVA_HOME = Join-Path $DevEcoHome 'jbr'
$env:Path = (Join-Path $DevEcoHome 'tools\node') + ';' + $env:Path
Push-Location -LiteralPath $projectRoot
try {
  & (Join-Path $DevEcoHome 'tools\ohpm\bin\ohpm.bat') install
  if ($LASTEXITCODE -ne 0) { throw 'OHPM Install 失败' }
  & (Join-Path $DevEcoHome 'tools\node\node.exe') (Join-Path $DevEcoHome 'tools\hvigor\bin\hvigorw.js') --mode project -p product=default assembleApp --no-daemon
  if ($LASTEXITCODE -ne 0) { throw 'APP 构建失败' }
} finally { Pop-Location }
