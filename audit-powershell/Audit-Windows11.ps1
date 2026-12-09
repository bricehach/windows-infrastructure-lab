# Audit Windows 11 - diagnostic uniquement. Compatible Windows PowerShell 5.1.
# Exécuter en administrateur. Ne collecte pas les clés BitLocker.
param([switch]$Deep)
$ErrorActionPreference = 'Stop'
$desktop = [Environment]::GetFolderPath('Desktop')
$path = Join-Path $desktop ('Audit-Windows11-{0}.html' -f (Get-Date -Format 'yyyy-MM-dd_HHmmss'))
$sections = New-Object 'System.Collections.Generic.List[string]'
function Add-Section {
    param([string]$Title, [scriptblock]$Command)
    Write-Host "Collecte : $Title" -ForegroundColor Cyan
    try {
        $result = & $Command 2>&1 | Out-String -Width 180
        if ([string]::IsNullOrWhiteSpace($result)) { $result = 'Aucun résultat retourné.' }
    } catch { $result = 'Collecte indisponible : ' + $_.Exception.Message }
    $safeTitle = [System.Net.WebUtility]::HtmlEncode($Title)
    $safeResult = [System.Net.WebUtility]::HtmlEncode($result.Trim())
    $sections.Add("<section><h2>$safeTitle</h2><pre>$safeResult</pre></section>")
}
function Native-Result {
    param([string]$Exe, [string[]]$Arguments)
    & $Exe @Arguments 2>&1 | ForEach-Object { "$_" }
    "Code de sortie : $LASTEXITCODE"
}
Add-Section '01 - Système et version Windows' {
    Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber, OSArchitecture, LastBootUpTime | Format-List
    Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' | Select-Object DisplayVersion, CurrentBuild, UBR, BuildLabEx | Format-List
    Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\WindowsSelfHost\Applicability' -ErrorAction SilentlyContinue | Select-Object BranchName, Ring, ContentType | Format-List
}
Add-Section '02 - Matériel, BIOS et mémoire' {
    Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer, Model, TotalPhysicalMemory, HypervisorPresent | Format-List
    Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors | Format-List
    Get-CimInstance Win32_BIOS | Select-Object SMBIOSBIOSVersion, ReleaseDate | Format-List
    Get-CimInstance Win32_PhysicalMemory | Select-Object BankLabel, Capacity, Speed, ConfiguredClockSpeed | Format-Table -AutoSize
}
Add-Section '03 - Périphériques en erreur (PnP)' { Native-Result 'pnputil.exe' @('/enum-devices','/problem') }
Add-Section '04 - Contrôleurs de stockage et état WMI' {
    Get-PnpDevice -Class SCSIAdapter | Select-Object Status, FriendlyName, InstanceId | Format-List
    Get-CimInstance Win32_SCSIController | Select-Object Name, Status, Availability, ConfigManagerErrorCode, StatusInfo | Format-Table -AutoSize
}
Add-Section '05 - Pilotes Intel RST, VMD, graphiques et réseau' {
    Get-CimInstance Win32_PnPSignedDriver | Where-Object { $_.DeviceName -match 'RST|VMD|Iris|AX201|Realtek|Chipset' } | Select-Object DeviceName, DriverVersion, DriverDate, InfName, Manufacturer, IsSigned | Format-List
}
Add-Section '06 - Disques et volumes' {
    Get-PhysicalDisk | Select-Object FriendlyName, MediaType, HealthStatus, OperationalStatus, Size | Format-Table -AutoSize
    Get-Volume | Select-Object DriveLetter, FileSystem, HealthStatus, Size, SizeRemaining | Format-Table -AutoSize
}
Add-Section '07 - SMART et compteurs de fiabilité' {
    foreach ($disk in Get-PhysicalDisk) {
        "Disque : $($disk.FriendlyName)"
        try { $disk | Get-StorageReliabilityCounter | Select-Object Temperature, TemperatureMax, Wear, PowerOnHours, ReadErrorsTotal, WriteErrorsTotal | Format-List }
        catch { 'Compteurs indisponibles : ' + $_.Exception.Message }
    }
}
Add-Section '08 - TRIM' { Native-Result 'fsutil.exe' @('behavior','query','DisableDeleteNotify') }
Add-Section '09 - Événements de stockage (14 jours, 100 maximum)' {
    Get-WinEvent -FilterHashtable @{LogName='System'; Id=7,11,51,55,129,153,157; StartTime=(Get-Date).AddDays(-14)} -MaxEvents 100 -ErrorAction SilentlyContinue | Select-Object TimeCreated, Id, ProviderName, Message | Format-List
}
Add-Section '10 - Services arrêtés anormalement' {
    Get-CimInstance Win32_Service | Where-Object { $_.State -eq 'Stopped' -and $_.ExitCode -notin 0,1077 } | Select-Object Name, DisplayName, State, StartMode, ExitCode, ServiceSpecificExitCode | Format-List
    Get-CimInstance Win32_Service -Filter "Name='MapsBroker'" | Select-Object Name, State, StartMode, ExitCode, ServiceSpecificExitCode | Format-List
}
Add-Section '11 - Événements Service Control Manager (7 jours, 50 maximum)' {
    Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Service Control Manager'; Level=1,2,3; StartTime=(Get-Date).AddDays(-7)} -MaxEvents 50 -ErrorAction SilentlyContinue | Select-Object TimeCreated, Id, Message | Format-List
}
Add-Section '12 - Sessions ETW et journaux' {
    Native-Result 'logman.exe' @('query','-ets')
    Native-Result 'logman.exe' @('query')
    Get-WinEvent -ListLog System,Application,Security | Select-Object LogName, RecordCount, MaximumSizeInBytes, LogMode, IsEnabled | Format-Table -AutoSize
}
Add-Section '13 - Mémoire et processus' {
    Get-CimInstance Win32_OperatingSystem | Select-Object TotalVisibleMemorySize, FreePhysicalMemory, FreeVirtualMemory | Format-List
    Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 25 ProcessName, Id, @{N='RAM_Mio';E={[math]::Round($_.WorkingSet64/1MB,1)}}, @{N='CPU_cumule_secondes';E={$_.CPU}} | Format-Table -AutoSize
}
Add-Section '14 - Interfaces réseau et compteurs' {
    Get-NetAdapter | Select-Object Name, InterfaceDescription, Status, LinkSpeed | Format-Table -AutoSize
    Get-NetAdapterStatistics | Select-Object Name, ReceivedDiscardedPackets, ReceivedPacketErrors, OutboundDiscardedPackets, OutboundPacketErrors | Format-Table -AutoSize
    Native-Result 'netstat.exe' @('-s')
}
Add-Section '15 - Connexions TCP (sans adresses distantes)' {
    Get-NetTCPConnection | Group-Object State | Sort-Object Count -Descending | Format-Table Count, Name
    Get-NetTCPConnection | Group-Object OwningProcess | Sort-Object Count -Descending | Select-Object -First 15 | ForEach-Object {
        $proc = Get-Process -Id ([int]$_.Name) -ErrorAction SilentlyContinue
        [pscustomobject]@{PID=$_.Name; Processus=$proc.ProcessName; Connexions=$_.Count}
    } | Format-Table -AutoSize
}
Add-Section '16 - Microsoft Defender' {
    Get-MpComputerStatus | Select-Object AMRunningMode, AntivirusEnabled, RealTimeProtectionEnabled, BehaviorMonitorEnabled, AntivirusSignatureLastUpdated, IsTamperProtected | Format-List
}
Add-Section '17 - Pare-feu Windows' { Get-NetFirewallProfile | Select-Object Name, Enabled, DefaultInboundAction, DefaultOutboundAction | Format-Table -AutoSize }
Add-Section '18 - Secure Boot' { Confirm-SecureBootUEFI }
Add-Section '19 - TPM' { Get-Tpm | Select-Object TpmPresent, TpmReady, TpmEnabled, TpmActivated, ManufacturerVersion | Format-List }
Add-Section '20 - BitLocker (sans clés de récupération)' { Get-BitLockerVolume | Select-Object MountPoint, VolumeStatus, ProtectionStatus, EncryptionMethod, EncryptionPercentage | Format-Table -AutoSize }
Add-Section '21 - VBS et HVCI' { Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard | Select-Object VirtualizationBasedSecurityStatus, SecurityServicesConfigured, SecurityServicesRunning, CodeIntegrityPolicyEnforcementStatus | Format-List }
Add-Section '22 - Applications au démarrage (noms uniquement)' { Get-CimInstance Win32_StartupCommand | Select-Object Name, Location | Format-Table -AutoSize }
Add-Section '23 - WinGet' {
    Native-Result 'winget.exe' @('--version')
    Native-Result 'winget.exe' @('source','list')
}
Add-Section '24 - Événements de fiabilité (14 jours, 50 maximum)' {
    Get-CimInstance Win32_ReliabilityRecords -Filter "TimeGenerated >= '$((Get-Date).AddDays(-14).ToUniversalTime().ToString('yyyyMMddHHmmss.000000+000'))'" | Sort-Object TimeGenerated -Descending | Select-Object -First 50 TimeGenerated, SourceName, ProductName, EventIdentifier | Format-Table -AutoSize
}
Add-Section '25 - Capteurs thermiques ACPI (si disponibles)' {
    Get-CimInstance -Namespace root\wmi -ClassName MSAcpi_ThermalZoneTemperature | Select-Object InstanceName, @{N='Temperature_C';E={[math]::Round($_.CurrentTemperature/10-273.15,1)}} | Format-Table -AutoSize
}
if ($Deep) {
    Add-Section '26 - DISM ScanHealth (sans réparation)' { Native-Result 'dism.exe' @('/Online','/Cleanup-Image','/ScanHealth') }
    Add-Section '27 - SFC VerifyOnly (sans réparation)' { Native-Result 'sfc.exe' @('/verifyonly') }
} else {
    Add-Section '26 - Intégrité système' { 'Analyses DISM ScanHealth et SFC VerifyOnly non exécutées. Relancer avec -Deep pour les inclure.' }
}
$stamp = Get-Date -Format 'dd/MM/yyyy HH:mm:ss'
$header = @"
<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><title>Audit Windows 11</title>
<style>
@page {size:A4; margin:13mm;} body{font-family:Segoe UI,Arial,sans-serif;color:#17263a;margin:22px;line-height:1.35;} h1{font-size:23px;} h2{font-size:14px;color:#23486c;border-bottom:1px solid #aeb9c4;padding-bottom:5px;break-after:avoid;} pre{font:9px Consolas,monospace;white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.35;background:#f4f6f8;padding:8px;} section{margin-bottom:20px;} @media print{body{margin:0;} pre{background:white;padding:0;}}
</style></head><body><h1>Audit technique Windows 11</h1><p>Collecte terminée : $stamp. Diagnostic uniquement, aucune réparation ni modification de pilote.</p><p>Les journaux peuvent contenir des informations personnelles. Les résultats indisponibles et les sections sans résultat nécessitent une interprétation.</p>
"@
($header + ($sections -join "`n") + '</body></html>') | Set-Content -LiteralPath $path -Encoding UTF8
Write-Host "Rapport créé : $path" -ForegroundColor Green
Start-Process -FilePath $path
