$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $projectRoot

$secureUrl = Read-Host -Prompt 'Cole a External Database URL do Render' -AsSecureString
$urlPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureUrl)
try {
  $databaseUrl = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($urlPointer)
} finally {
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($urlPointer)
  $secureUrl = $null
}

if ([string]::IsNullOrWhiteSpace($databaseUrl)) {
  throw 'A URL do banco não pode ficar vazia.'
}

$previousUrl = $env:DATABASE_URL
$previousSsl = $env:PGSSL
try {
  $env:DATABASE_URL = $databaseUrl
  $env:PGSSL = 'true'
  Write-Host 'Inserindo as contas e vagas de demonstração no Render. Nenhum dado existente será removido.'
  npm run db:seed
  if ($LASTEXITCODE -ne 0) {
    throw 'A carga de demonstração falhou. Confira a mensagem do banco acima.'
  }
} finally {
  $databaseUrl = $null
  if ($null -eq $previousUrl) { Remove-Item Env:DATABASE_URL -ErrorAction SilentlyContinue } else { $env:DATABASE_URL = $previousUrl }
  if ($null -eq $previousSsl) { Remove-Item Env:PGSSL -ErrorAction SilentlyContinue } else { $env:PGSSL = $previousSsl }
}
