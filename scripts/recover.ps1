<#
.SYNOPSIS
    Bootloop veya siyah ekran (silinmis splloader) durumunda Omix X400 cihazini kurtarir.
.DESCRIPTION
    Download/BROM modunda (VID_1782&PID_4D00) cihaz yakalanana kadar bekler; orijinal
    vbmeta_a ve boot_a (ve istenirse -RestoreSpl ile splloader) bolumlerini geri yukleyip
    cihazi normal Android'e yeniden baslatir.
#>
param(
    [Parameter(Mandatory = $false)]
    [string]$SpdDump = ".\spd_dump64\spd_dump.exe",

    [Parameter(Mandatory = $false)]
    [string]$Fdl1 = ".\pac_extract\fdl1-sign.bin",

    [Parameter(Mandatory = $false)]
    [string]$Fdl2 = ".\pac_extract\fdl2-sign.bin",

    [Parameter(Mandatory = $false)]
    [string]$VbmetaImg = ".\backup\vbmeta_a.bin",

    [Parameter(Mandatory = $false)]
    [string]$BootImg = ".\backup\boot_a.bin",

    [Parameter(Mandatory = $false)]
    [string]$SplImg = ".\pac_extract\u-boot-spl-16k-sign.bin",

    [Parameter(Mandatory = $false)]
    [string]$Slot = "a",

    [Parameter(Mandatory = $false)]
    [int]$WaitSeconds = 120,

    [switch]$RestoreSpl,
    [switch]$SkipBoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

foreach ($path in @($SpdDump, $Fdl1, $Fdl2, $VbmetaImg)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Gerekli dosya bulunamadi: $path"
    }
}
if (-not $SkipBoot -and -not (Test-Path -LiteralPath $BootImg)) {
    throw "Orijinal boot imaji bulunamadi: $BootImg"
}
if ($RestoreSpl -and -not (Test-Path -LiteralPath $SplImg)) {
    throw "SPL imaji bulunamadi: $SplImg"
}

$SpdDumpFull = (Resolve-Path -LiteralPath $SpdDump).Path
$Fdl1Full = (Resolve-Path -LiteralPath $Fdl1).Path
$Fdl2Full = (Resolve-Path -LiteralPath $Fdl2).Path
$VbmetaFull = (Resolve-Path -LiteralPath $VbmetaImg).Path

$argsList = @(
    "--wait", $WaitSeconds,
    "timeout", "5000",
    "keep_charge", "1",
    "fdl", $Fdl1Full, "0x5500",
    "fdl", $Fdl2Full, "0x9efffe00",
    "disable_transcode",
    "blk_size", "0x3000"
)

$confirmCount = 0

if ($RestoreSpl) {
    $SplFull = (Resolve-Path -LiteralPath $SplImg).Path
    $argsList += @("write_part", "splloader", $SplFull)
    $confirmCount++
}

$argsList += @("write_part", "vbmeta_$Slot", $VbmetaFull)
$confirmCount++

if (-not $SkipBoot) {
    $BootFull = (Resolve-Path -LiteralPath $BootImg).Path
    $argsList += @("write_part", "boot_$Slot", $BootFull)
    $confirmCount++
}

$argsList += "reset"

$confirmInput = ((1..$confirmCount) | ForEach-Object { "yes" }) -join "`n"

Write-Host "[*] Kurtarma araci $WaitSeconds saniye boyunca dinlemede..." -ForegroundColor Yellow
Write-Host "    Cihaz bootloop veya kapaliyken USB takili halde SADECE Ses Kisma (-) tusuna BASILI TUTUN." -ForegroundColor Cyan

$confirmInput | & $SpdDumpFull @argsList
if ($LASTEXITCODE -ne 0) {
    throw "Kurtarma islemi basarisiz oldu (ExitCode: $LASTEXITCODE). RECOVERY.md sorun giderme bolumune bakin."
}

Write-Host "[+] Kurtarma tamamlandi ve cihaza reset gonderildi!" -ForegroundColor Green
