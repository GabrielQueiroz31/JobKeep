$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $projectRoot '.env'
if (-not (Test-Path -LiteralPath $envFile)) {
  throw "Não encontrei o .env local em $projectRoot."
}

$localEnv = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
  if ($line -match '^\s*([^#=\s]+)\s*=\s*(.*)\s*$') {
    $value = $Matches[2].Trim()
    if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
      $value = $value.Substring(1, $value.Length - 2)
    }
    $localEnv[$Matches[1]] = $value
  }
}

$requiredLocal = @('PGHOST', 'PGPORT', 'PGDATABASE', 'PGUSER', 'PGPASSWORD')
$missingLocal = @($requiredLocal | Where-Object { -not $localEnv.ContainsKey($_) -or [string]::IsNullOrWhiteSpace($localEnv[$_]) })
if ($missingLocal.Count -gt 0) {
  throw "O .env local não define: $($missingLocal -join ', ')."
}

$pgDump = (Get-Command pg_dump -ErrorAction SilentlyContinue).Source
$pgRestore = (Get-Command pg_restore -ErrorAction SilentlyContinue).Source
$psql = (Get-Command psql -ErrorAction SilentlyContinue).Source
if (-not $pgDump -or -not $pgRestore -or -not $psql) {
  throw 'Instale as ferramentas de linha de comando do PostgreSQL (pg_dump, pg_restore e psql) e tente novamente.'
}

$remoteConnectionInput = Read-Host 'Cole a External Database URL do Render (nÃ£o compartilhe a tela enquanto digita)'
$remotePassword = $null
$remoteHost = $null
$remotePort = $null
$remoteDatabase = $null
$remoteUser = $null

try {
  $remoteUri = [Uri]$remoteConnectionInput
  if ($remoteUri.Scheme -notin @('postgres', 'postgresql') -or -not $remoteUri.UserInfo -or -not $remoteUri.Host) {
    throw 'URL invÃ¡lida'
  }
  $remoteUserInfo = $remoteUri.UserInfo.Split(':', 2)
  if ($remoteUserInfo.Count -ne 2) { throw 'UsuÃ¡rio/senha ausente' }
  $remoteUser = [Uri]::UnescapeDataString($remoteUserInfo[0])
  $remotePassword = ConvertTo-SecureString ([Uri]::UnescapeDataString($remoteUserInfo[1])) -AsPlainText -Force
  $remoteHost = $remoteUri.Host
  $remotePort = if ($remoteUri.Port -le 0) { '5432' } else { [string]$remoteUri.Port }
  $remoteDatabase = [Uri]::UnescapeDataString($remoteUri.AbsolutePath.TrimStart('/'))
  $remoteConnectionInput = $null
  $remoteUri = $null
  $remoteUserInfo = $null
} catch {
  $remoteConnectionInput = $null
  throw 'NÃ£o consegui interpretar a URL. Confira a External Database URL e tente novamente.'
}

if ([string]::IsNullOrWhiteSpace($remoteHost) -or
    [string]::IsNullOrWhiteSpace($remotePort) -or
    [string]::IsNullOrWhiteSpace($remoteDatabase) -or
    [string]::IsNullOrWhiteSpace($remoteUser)) {
  throw 'Os dados de conexão do Render não podem ficar vazios.'
}

$passwordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($remotePassword)
$remotePasswordPlain = $null
$dumpPath = Join-Path ([System.IO.Path]::GetTempPath()) ("jobkeep-local-{0}.dump" -f [guid]::NewGuid().ToString('N'))
$localPasswordBefore = $env:PGPASSWORD
$sslModeBefore = $env:PGSSLMODE

try {
  $remotePasswordPlain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
  $env:PGPASSWORD = $remotePasswordPlain
  $env:PGSSLMODE = 'require'

  Write-Host 'Verificando conexÃ£o com o Render (limite de 20 segundos)...'
  $remoteQuery = Start-Job -ArgumentList $psql, $remoteHost, $remotePort, $remoteUser, $remoteDatabase, $remotePasswordPlain -ScriptBlock {
    param($psqlPath, $hostName, $portNumber, $userName, $databaseName, $password)
    $env:PGPASSWORD = $password
    $env:PGSSLMODE = 'require'
    & $psqlPath --no-psqlrc --tuples-only --no-align --set ON_ERROR_STOP=1 --set=connect_timeout=12 --host $hostName --port $portNumber --username $userName --dbname $databaseName --command 'SELECT COUNT(*) FROM users;'
    if ($LASTEXITCODE -ne 0) { throw 'Falha na consulta ao Render.' }
  }
  $remoteQuery | Wait-Job -Timeout 20 | Out-Null
  if ($remoteQuery.State -eq 'Running') {
    Stop-Job $remoteQuery
    Remove-Job $remoteQuery -Force
    throw 'A conexÃ£o excedeu 20 segundos. Verifique host/porta externos, rede e allowlist do banco Render.'
  }
  $remoteCountText = Receive-Job $remoteQuery
  $remoteQueryFailed = $remoteQuery.State -ne 'Completed'
  Remove-Job $remoteQuery -Force
  if ($remoteQueryFailed) { throw 'Falha ao consultar o banco do Render. Verifique host/porta, senha e conectividade.' }
  if ($LASTEXITCODE -ne 0) {
    throw 'Não consegui consultar o banco do Render. Confira os dados externos e a conectividade.'
  }
  $remoteUserCount = [int](($remoteCountText | Out-String).Trim())
  if ($remoteUserCount -ne 0) {
    throw "O Render já tem $remoteUserCount usuário(s). Parei sem importar ou sobrescrever dados. Avise para definirmos como combinar os dois bancos."
  }

  Write-Host 'Render conectado e vazio. Verificando banco local...'
  $env:PGPASSWORD = $localEnv['PGPASSWORD']
  if ($localEnv.ContainsKey('PGSSL') -and $localEnv['PGSSL'] -eq 'true') {
    $env:PGSSLMODE = 'require'
  } else {
    $env:PGSSLMODE = 'prefer'
  }
  $null = & $psql --no-psqlrc --tuples-only --no-align --set ON_ERROR_STOP=1 --host $localEnv['PGHOST'] --port $localEnv['PGPORT'] --username $localEnv['PGUSER'] --dbname $localEnv['PGDATABASE'] --command 'SELECT 1 FROM users LIMIT 0;'
  if ($LASTEXITCODE -ne 0) {
    throw 'Não consegui conectar ao PostgreSQL local definido em .env.'
  }

  Write-Host 'Exportando os dados locais...'
  & $pgDump --format=custom --data-only --no-owner --no-acl --file $dumpPath --host $localEnv['PGHOST'] --port $localEnv['PGPORT'] --username $localEnv['PGUSER'] --dbname $localEnv['PGDATABASE']
  if ($LASTEXITCODE -ne 0) {
    throw 'A exportação do banco local falhou.'
  }

  $env:PGPASSWORD = $remotePasswordPlain
  $env:PGSSLMODE = 'require'
  Write-Host 'Importando para o Render...'
  & $pgRestore --data-only --no-owner --no-acl --single-transaction --exit-on-error --host $remoteHost --port $remotePort --username $remoteUser --dbname $remoteDatabase --verbose $dumpPath
  if ($LASTEXITCODE -ne 0) {
    throw 'A importação não foi concluída. A transação foi revertida; o banco do Render não ficou parcialmente importado.'
  }

  Write-Output 'Migração concluída. Usuários, vagas e registros relacionados foram importados com suas senhas preservadas.'
} finally {
  if (Test-Path -LiteralPath $dumpPath) {
    Remove-Item -LiteralPath $dumpPath -Force
  }
  if ($null -eq $localPasswordBefore) { Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue } else { $env:PGPASSWORD = $localPasswordBefore }
  if ($null -eq $sslModeBefore) { Remove-Item Env:PGSSLMODE -ErrorAction SilentlyContinue } else { $env:PGSSLMODE = $sslModeBefore }
  if ($null -ne $remotePasswordPlain) { $remotePasswordPlain = $null }
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
}
