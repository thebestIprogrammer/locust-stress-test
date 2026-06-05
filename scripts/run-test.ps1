# Locust - avtomatik (headless) test + vaqt belgili HTML/CSV hisobot.
# Natija reports/ ga tushadi. Standalone rejim (--processes bilan ko'p yadro ishlatadi).
#
# Ishlatish:
#   .\scripts\run-test.ps1                                  # .env parametrlari bilan
#   .\scripts\run-test.ps1 -Users 1000 -SpawnRate 100 -RunTime 10m
#   .\scripts\run-test.ps1 -LocustFile step_load.py         # bosqichli (foydalanuvchi sonini jadval boshqaradi)

param(
    [int]$Users = 200,
    [int]$SpawnRate = 20,
    [string]$RunTime = "5m",
    [string]$LocustFile = "locustfile.py",
    [int]$Processes = 4
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$name = "report-$stamp"

Write-Host "Test: $LocustFile | users=$Users spawn=$SpawnRate time=$RunTime" -ForegroundColor Cyan

$cmd = @(
    "--headless",
    "--processes", "$Processes",
    "--users", "$Users",
    "--spawn-rate", "$SpawnRate",
    "--run-time", "$RunTime",
    "--html", "/mnt/reports/$name.html",
    "--csv", "/mnt/reports/$name"
)

docker compose run --rm `
    -e LOCUST_LOCUSTFILE="/mnt/locust/$LocustFile" `
    master @cmd
$exit = $LASTEXITCODE

# Hisobot xatolardan qat'i nazar yaratiladi.
Write-Host ""
Write-Host "Hisobot: reports/${name}.html" -ForegroundColor Green
if ($exit -eq 0) {
    Write-Host "Natija: muvaffaqiyatli - so'rovlarda xato yo'q." -ForegroundColor Green
} elseif ($exit -eq 1) {
    Write-Host "Natija: test tugadi, lekin so'rovlarda XATOLAR bor." -ForegroundColor Yellow
    Write-Host "  (target yukni ko'tara olmadi yoki ishlamayapti - hisobotdagi failures'ni ko'ring)" -ForegroundColor Yellow
} else {
    Write-Host "Locust ishga tushmadi (exit $exit) - .env va sozlamalarni tekshiring." -ForegroundColor Red
}
# Locust exit kodini uzatamiz (CI uchun: xatolar bo'lsa pipeline ham fail bo'ladi)
exit $exit
