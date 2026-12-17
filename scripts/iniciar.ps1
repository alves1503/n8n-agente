# Cria o .env com senhas aleatórias, se ainda não existir, e sobe tudo.
# Chamado pelo iniciar.cmd, na raiz do projeto.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location (Split-Path $PSScriptRoot -Parent)

cmd /c 'docker info >nul 2>&1'
if ($LASTEXITCODE -ne 0) { Write-Host 'ERRO: o Docker não está rodando. Abra o Docker Desktop e tente de novo.'; exit 1 }

if (-not (Test-Path .env)) {
  $gerador = [Security.Cryptography.RandomNumberGenerator]::Create()
  $modelo = [IO.File]::ReadAllText("$PWD\.env.example") -replace "`r`n", "`n"
  $linhas = $modelo.Substring($modelo.IndexOf("`n# n8n`n") + 1).Split("`n") | ForEach-Object {
    if ($_ -match '^([A-Z0-9_]+)=gerar\s*$') {
      $bytes = New-Object byte[] 20
      $gerador.GetBytes($bytes)
      $Matches[1] + '=' + ([BitConverter]::ToString($bytes) -replace '-', '').ToLower()
    } else { $_ }
  }
  $texto = "# Senhas reais. Não compartilhe nem envie ao GitHub.`n`n" + ($linhas -join "`n")
  [IO.File]::WriteAllText("$PWD\.env", $texto, (New-Object Text.UTF8Encoding $false))
  Write-Host '.env criado com senhas aleatórias.'
}

docker compose up -d
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
docker compose logs --no-log-prefix --tail 8 n8n-init
Write-Host 'Usuários e senhas do chat e do envio de documentos: arquivo .env'
