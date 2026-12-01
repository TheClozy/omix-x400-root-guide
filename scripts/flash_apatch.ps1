<#
.SYNOPSIS
    APatch ile yamalanmis boot imajini fastbootd uzerinden sadece boot_<slot> bolumune yazar.
.DESCRIPTION
    Omix X400 (Android 11 / Unisoc T610) uzerinde vbmeta_<slot> bolumune DOKUNMADAN
    yalnizca APatch yamali boot_<slot> imajini yukler ve cihazi yeniden baslatir.
    platform-tools r33.0.3 fastboot.exe ile kullanilmalidir (v35+ surumler Fetching super'da takilir).
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$PatchedBootImg,

    [Parameter(Mandatory = $false)]
    [string]$Fastboot = ".\platform-tools-r33\platform-tools\fastboot.exe",

    [Parameter(Mandatory = $false)]
    [string]$Slot = "a",

    [switch]$SkipReboot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $Fastboot)) {
    throw "fastboot.exe bulunamadi: $Fastboot"
}
if (-not (Test-Path -LiteralPath $PatchedBootImg)) {
    throw "APatch yamali boot imaji bulunamadi: $PatchedBootImg"
}

$FastbootFull = (Resolve-Path -LiteralPath $Fastboot).Path
$BootFull = (Resolve-Path -LiteralPath $PatchedBootImg).Path

$devs = & $FastbootFull devices
if (-not $devs) {
    throw "Fastboot / fastbootd modunda bagli cihaz bulunamadi. Once 'adb reboot fastboot' calistirin."
}

Write-Host "[*] Bagli cihazlar:" -ForegroundColor Cyan
$devs | ForEach-Object { Write-Host "    $_" }

$userspace = (& $FastbootFull getvar is-userspace 2>&1) -join "`n"
if ($userspace -notmatch "is-userspace:\s*yes") {
    Write-Warning "Cihaz userspace fastbootd modunda degil. Sorun yasarsaniz 'adb reboot fastboot' ile fastbootd moduna gecin."
}

Write-Host "[*] Orijinal vbmeta_$Slot korunuyor; sadece boot_$Slot yaziliyor..." -ForegroundColor Yellow
& $FastbootFull flash "boot_$Slot" $BootFull
if ($LASTEXITCODE -ne 0) {
    throw "fastboot flash boot_$Slot basarisiz oldu (ExitCode: $LASTEXITCODE)."
}

if (-not $SkipReboot) {
    Write-Host "[*] Cihaz yeniden baslatiliyor..." -ForegroundColor Cyan
    & $FastbootFull reboot
}

Write-Host "[+] Islem tamamlandi. Telefon acildiginda APatch uygulamasindan AndroidPatch -> Kur adimini uygulayin." -ForegroundColor Green
