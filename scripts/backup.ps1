<#
.SYNOPSIS
    Omix X400 (Unisoc T610 / ums512) kritik bolumlerinin salt-okunur (read-only) guvenlik yedegini alir.
.DESCRIPTION
    Cihazda herhangi bir degisiklik yapmadan once Download/BROM modunda (VID_1782&PID_4D00)
    partitions.xml, splloader, uboot_a, uboot_b, vbmeta_a, miscdata ve boot_a bolumlerini yedekler.
#>
param(
    [Parameter(Mandatory = $false)]
    [string]$SpdDump = ".\spd_dump64\spd_dump.exe",

    [Parameter(Mandatory = $false)]
    [string]$Fdl1 = ".\pac_extract\fdl1-sign.bin",

    [Parameter(Mandatory = $false)]
    [string]$Fdl2 = ".\pac_extract\fdl2-sign.bin",

    [Parameter(Mandatory = $false)]
    [string]$OutDir = ".\backup",

    [Parameter(Mandatory = $false)]
    [string]$Slot = "a",

    [Parameter(Mandatory = $false)]
    [int]$WaitSeconds = 120,

    [switch]$ResetAfterBackup
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

foreach ($path in @($SpdDump, $Fdl1, $Fdl2)) {
    if (-not (Test-Path -LiteralPath $path)) {
        throw "Gerekli dosya bulunamadi: $path"
    }
}

$SpdDumpFull = (Resolve-Path -LiteralPath $SpdDump).Path
$Fdl1Full = (Resolve-Path -LiteralPath $Fdl1).Path
$Fdl2Full = (Resolve-Path -LiteralPath $Fdl2).Path

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$OutDirFull = (Resolve-Path -LiteralPath $OutDir).Path

Write-Host "[*] Yedek klasoru: $OutDirFull" -ForegroundColor Cyan
Write-Host "[*] Cihaz Download/BROM modunda bekleniyor ($WaitSeconds sn)..." -ForegroundColor Yellow
Write-Host "    (Kablo takiliyken veya takarken sadece Ses Kisma (-) tusuna basili tutun)" -ForegroundColor Gray

Push-Location $OutDirFull
try {
    $argsList = @(
        "--wait", $WaitSeconds,
        "timeout", "5000",
        "keep_charge", "1",
        "fdl", $Fdl1Full, "0x5500",
        "fdl", $Fdl2Full, "0x9efffe00",
        "disable_transcode",
        "blk_size", "0x3000",
        "partition_list", "partitions.xml",
        "read_part", "splloader", "0", "512K", "splloader.bin",
        "read_part", "uboot_a", "0", "1M", "uboot_a.bin",
        "read_part", "uboot_b", "0", "1M", "uboot_b.bin",
        "read_part", "vbmeta_$Slot", "0", "1M", "vbmeta_$Slot.bin",
        "read_part", "miscdata", "0", "1M", "miscdata.bin",
        "read_part", "boot_$Slot", "0", "64M", "boot_$Slot.bin"
    )
    if ($ResetAfterBackup) {
        $argsList += "reset"
    }

    & $SpdDumpFull @argsList
    if ($LASTEXITCODE -ne 0) {
        throw "spd_dump yedekleme basarisiz oldu (ExitCode: $LASTEXITCODE)."
    }

    Write-Host "[+] Yedekleme basariyla tamamlandi:" -ForegroundColor Green
    Get-ChildItem -LiteralPath $OutDirFull | Select-Object Name, Length | Format-Table -AutoSize
}
finally {
    Pop-Location
}
