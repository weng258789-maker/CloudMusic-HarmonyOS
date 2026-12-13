param([string]$DevEcoHome = 'D:\DevEco Studio')
$ErrorActionPreference = 'Stop'
$env:CLOUD_TS_PATH = Join-Path $DevEcoHome 'tools\hvigor\hvigor\node_modules\typescript'
$nodeExecutable = Join-Path $DevEcoHome 'tools\node\node.exe'
foreach ($scriptName in @('test_core.cjs', 'test_services.cjs', 'benchmark.cjs')) {
  & $nodeExecutable (Join-Path $PSScriptRoot $scriptName)
  if ($LASTEXITCODE -ne 0) { throw "验证失败：$scriptName" }
}
