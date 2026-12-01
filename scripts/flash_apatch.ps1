<#
.SYNOPSIS
    APatch ile yamalanmis boot imajini fastbootd uzerinden sadece boot_<slot> bolumune yazar.
.DESCRIPTION
    Omix X400 (Android 11 / Unisoc T610) uzerinde vbmeta_<slot> bolumune DOKUNMADAN
    yalnizca APatch yamali boot_<slot> imajini yukler ve cihazi yeniden baslatir.
    platform-tools r33.0.3 fastboot.exe ile kullanilmalidir (v35+ surumler Fetching super'da takilir).

    Not: fastboot bilgi ve ilerleme cikti satirlarini stderr'e yazar. Windows PowerShell 5.1'de
    $ErrorActionPreference = "Stop" iken stderr yakalanirsa script yanlislikla hata ile durur.
    Bu yuzden native komutlar "Continue" modunda calistirilir ve sonuc $LASTEXITCODE ile kontrol edilir.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$PatchedBootImg,

    [Parameter(Mandatory = $false)]
    [string]$Fastboot = ".\platform-tools-r33\platform-tools\fastboot.exe",

    [Parameter(Mandatory = $false)]
    [ValidateSet("a", "b")]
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

function Invoke-Native {
    param([string[]]$Arguments)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        $out = & $FastbootFull @Arguments 2>&1 | ForEach-Object { "$_" }
        return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = ($out -join "`n") }
    }
    finally {
        $ErrorActionPreference = $prev
    }
}

$devs = Invoke-Native -Arguments @("devices")
if (-not $devs.Output.Trim()) {
    throw "Fastboot / fastbootd modunda bagli cihaz bulunamadi. Once 'adb reboot fastboot' calistirin."
}

Write-Host "[*] Bagli cihazlar:" -ForegroundColor Cyan
$devs.Output -split "`n" | ForEach-Object { Write-Host "    $_" }

$userspace = Invoke-Native -Arguments @("getvar", "is-userspace")
if ($userspace.Output -notmatch "is-userspace:\s*yes") {
    Write-Warning "Cihaz userspace fastbootd modunda degil. Sorun yasarsaniz 'adb reboot fastboot' ile fastbootd moduna gecin."
}

$current = Invoke-Native -Arguments @("getvar", "current-slot")
if ($current.Output -match "current-slot:\s*([ab])" -and $Matches[1] -ne $Slot) {
    Write-Warning "Aktif slot '$($Matches[1])' ama '$Slot' slotuna yaziliyor. Slot parametresini kontrol edin."
}

Write-Host "[*] Orijinal vbmeta_$Slot korunuyor; sadece boot_$Slot yaziliyor..." -ForegroundColor Yellow
$flash = Invoke-Native -Arguments @("flash", "boot_$Slot", $BootFull)
Write-Host $flash.Output
if ($flash.ExitCode -ne 0) {
    throw "fastboot flash boot_$Slot basarisiz oldu (ExitCode: $($flash.ExitCode))."
}

if (-not $SkipReboot) {
    Write-Host "[*] Cihaz yeniden baslatiliyor..." -ForegroundColor Cyan
    [void](Invoke-Native -Arguments @("reboot"))
}

Write-Host "[+] Islem tamamlandi. Telefon acildiginda APatch uygulamasindan AndroidPatch -> Kur adimini uygulayin." -ForegroundColor Green
