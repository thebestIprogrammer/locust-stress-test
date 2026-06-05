# Locust production - boshlang'ich sozlash.
#   - .env yaratadi (.env.example dan, agar yo'q bo'lsa)
#   - certs/ ichida self-signed TLS sertifikat yaratadi
#   - .env dagi WEB_USER/WEB_PASSWORD dan certs/.htpasswd yaratadi
# Hammasi Docker orqali bajariladi - host'da openssl/htpasswd kerak emas.
#
# Ishlatish:   .\scripts\setup.ps1            (CN=localhost)
#              .\scripts\setup.ps1 -CommonName 10.255.8.20

param(
    [string]$CommonName = "localhost"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

function Read-DotEnv($path) {
    $h = @{}
    foreach ($line in Get-Content $path) {
        $t = $line.Trim()
        if ($t -eq "" -or $t.StartsWith("#")) { continue }
        $i = $t.IndexOf("=")
        if ($i -lt 1) { continue }
        $h[$t.Substring(0, $i).Trim()] = $t.Substring($i + 1).Trim()
    }
    return $h
}

# 1) .env
if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "[+] .env yaratildi (.env.example dan). Parollarni o'zgartiring!" -ForegroundColor Yellow
} else {
    Write-Host "[=] .env allaqachon mavjud." -ForegroundColor DarkGray
}
$envVars = Read-DotEnv ".env"
$webUser = $envVars["WEB_USER"]
$webPass = $envVars["WEB_PASSWORD"]
if ([string]::IsNullOrWhiteSpace($webUser) -or [string]::IsNullOrWhiteSpace($webPass)) {
    throw ".env da WEB_USER va WEB_PASSWORD belgilangan bo'lishi kerak."
}
if ($webPass -like "*ozgartiring*") {
    Write-Host "[!] OGOHLANTIRISH: WEB_PASSWORD hali namuna qiymatda - .env da o'zgartiring." -ForegroundColor Red
}

New-Item -ItemType Directory -Force -Path "certs" | Out-Null

# 2) TLS sertifikat (self-signed)
if (Test-Path "certs/locust.crt") {
    Write-Host "[=] certs/locust.crt allaqachon mavjud." -ForegroundColor DarkGray
} else {
    Write-Host "[+] TLS sertifikat yaratilmoqda (CN=$CommonName)..." -ForegroundColor Cyan
    docker run --rm -v "${root}/certs:/certs" alpine/openssl req -x509 -nodes `
        -newkey rsa:2048 -days 825 `
        -keyout /certs/locust.key -out /certs/locust.crt `
        -subj "/CN=$CommonName" -addext "subjectAltName=DNS:$CommonName,DNS:localhost"
    if ($LASTEXITCODE -ne 0) { throw "Sertifikat yaratilmadi." }
}

# 3) Web parol -> certs/.htpasswd (apr1 hash, nginx mos)
Write-Host "[+] certs/.htpasswd yaratilmoqda (user=$webUser)..." -ForegroundColor Cyan
$hash = (docker run --rm alpine/openssl passwd -apr1 "$webPass").Trim()
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($hash)) { throw "htpasswd hash yaratilmadi." }
Set-Content -Path "certs/.htpasswd" -Value "${webUser}:${hash}" -Encoding ascii -NoNewline

Write-Host ""
Write-Host "Tayyor. Endi ko'tarish:" -ForegroundColor Green
Write-Host "  docker compose up -d                     # master + worker + nginx"
Write-Host "  docker compose --profile metrics up -d   # + Prometheus + Grafana"
Write-Host "  https://localhost:$($envVars['HTTPS_PORT']) (login: $webUser)"
