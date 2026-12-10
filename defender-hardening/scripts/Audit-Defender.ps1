#requires -Version 5.1
<#
.SYNOPSIS
  Audit portable Microsoft Defender Antivirus, sans modification de configuration.
.DESCRIPTION
  Rapports HTML et JSON locaux. Windows 10/11, PowerShell 5.1 (cibles a valider).
  Pas de test malware, pas de scan impose, pas de changement de politique.
  Les exclusions sont comptees, jamais listees. Aucun message brut de journal.
#>
[CmdletBinding()]
param(
    [string]$OutputDirectory,
    [ValidateRange(1,90)][int]$Days = 14,
    [switch]$OpenReport
)
$ErrorActionPreference = 'Stop'
# Resolve the default after parameter binding (Windows PowerShell 5.1 -File).
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path -Path $PSScriptRoot -ChildPath 'reports'
}
$version = '0.1.1'
$rows = New-Object 'System.Collections.Generic.List[object]'
$issues = New-Object 'System.Collections.Generic.List[string]'
function Add-Check {
    param([string]$Id,[string]$Area,[string]$Name,[object]$Value,[string]$State,[string]$Advice)
    $rows.Add([pscustomobject]@{Id=$Id;Area=$Area;Check=$Name;Value=$Value;State=$State;Advice=$Advice})
}
function Read-Property {
    param($Object,[string]$Name)
    if ($null -ne $Object -and $null -ne $Object.PSObject.Properties[$Name]) {
        return $Object.$Name
    }
    return $null
}
function Test-Setting {
    param([string]$Id,[string]$Area,[string]$Name,$Object,[string]$Property,[string[]]$Expected,[string]$Priority,[string]$Advice)
    $value = Read-Property $Object $Property
    if ($null -eq $value) {
        Add-Check $Id $Area $Name $null 'UNKNOWN' 'Parametre absent ou inaccessible ; verifier la plateforme et les politiques.'
    } elseif ($Expected -contains [string]$value) {
        Add-Check $Id $Area $Name ([string]$value) 'OK' 'Valeur attendue pour le profil de reference.'
    } else {
        Add-Check $Id $Area $Name ([string]$value) $Priority $Advice
    }
}
function Get-Count {
    param($Object,[string]$Property)
    if ($null -eq $Object -or $null -eq $Object.PSObject.Properties[$Property]) { return $null }
    return @($Object.$Property | Where-Object { $null -ne $_ -and [string]$_ -ne '' }).Count
}
function Encode-Html($Value) {
    if ($null -eq $Value) { return 'Indisponible' }
    return [System.Net.WebUtility]::HtmlEncode([string]$Value)
}
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { $issues.Add('Execution non elevee : certains resultats peuvent manquer.') }
$os = $null; $status = $null; $pref = $null
try { $os = Get-CimInstance Win32_OperatingSystem } catch { $issues.Add('Inventaire Windows inaccessible.') }
try { $status = Get-MpComputerStatus } catch { $issues.Add('Get-MpComputerStatus inaccessible.') }
try { $pref = Get-MpPreference } catch { $issues.Add('Get-MpPreference inaccessible.') }
$mode = Read-Property $status 'AMRunningMode'
Add-Check 'SYS01' 'Contexte' 'Mode Defender' $mode 'INFO' 'En mode passif ou avec un antivirus tiers, interpreter les ecarts selon la politique du poste.'
Add-Check 'SYS02' 'Contexte' 'Windows' (Read-Property $os 'Caption') 'INFO' 'Verifier le support de cette edition.'
Add-Check 'SYS03' 'Contexte' 'Build Windows' (Read-Property $os 'BuildNumber') 'INFO' 'Verifier les correctifs separement.'
$priority = if ([string]$mode -eq 'Normal') {'P1'} else {'REVIEW'}
foreach ($item in @(
    @('AV01','Antivirus','AntivirusEnabled'),
    @('AV02','Protection temps reel','RealTimeProtectionEnabled'),
    @('AV03','Surveillance comportementale','BehaviorMonitorEnabled'),
    @('AV04','Inspection reseau','NISEnabled'),
    @('AV05','Service antimalware','AMServiceEnabled'),
    @('AV06','Protection fichiers telecharges','IoavProtectionEnabled'),
    @('AV07','Protection acces fichiers','OnAccessProtectionEnabled'),
    @('AV08','Protection contre falsification','IsTamperProtected')
)) {
    Test-Setting $item[0] 'Protection' $item[1] $status $item[2] @('True') $priority 'Verifier antivirus principal, GPO/MDM et etat effectif avant correction.'
}
$age = Read-Property $status 'AntivirusSignatureAge'
if ($null -eq $age -or [string]$age -eq '65535') {
    Add-Check 'AV09' 'Protection' 'Age signatures (jours)' $null 'UNKNOWN' 'Verifier la date des signatures.'
} else {
    $state = if ([double]$age -gt 2) {'P2'} else {'OK'}
    Add-Check 'AV09' 'Protection' 'Age signatures (jours)' $age $state 'Seuil local de surveillance : 2 jours ; verifier la connectivite et les mises a jour.'
}
foreach ($p in @('AMProductVersion','AMEngineVersion','AntivirusSignatureVersion','AntivirusSignatureLastUpdated','QuickScanEndTime','FullScanEndTime')) {
    Add-Check ('VER-'+$p) 'Versions et analyses' $p (Read-Property $status $p) 'INFO' 'Inventaire ; aucune analyse lancee.'
}
Test-Setting 'CL01' 'Cloud et PUA' 'MAPS' $pref 'MAPSReporting' @('2','Advanced') 'P2' 'Evaluer la protection cloud avec les exigences de confidentialite.'
Test-Setting 'CL02' 'Cloud et PUA' 'Soumission echantillons' $pref 'SubmitSamplesConsent' @('1','SendSafeSamples') 'REVIEW' 'Evaluer la politique de soumission et la confidentialite ; ne pas imposer un envoi automatique.'
Test-Setting 'CL03' 'Cloud et PUA' 'Niveau blocage cloud' $pref 'CloudBlockLevel' @('2','High','4','HighPlus','6','ZeroTolerance') 'REVIEW' 'High est un objectif possible ; evaluer les faux positifs et les contraintes metier.'
Test-Setting 'CL04' 'Cloud et PUA' 'Blocage premiere observation' $pref 'DisableBlockAtFirstSeen' @('False','0') 'P2' 'Verifier les prerequis cloud.'
Test-Setting 'CL05' 'Cloud et PUA' 'Applications potentiellement indesirables' $pref 'PUAProtection' @('1','Enabled') 'P2' 'Evaluer le blocage PUA et les exceptions legitimes.'
Test-Setting 'NP01' 'Reduction surface attaque' 'Network Protection' $pref 'EnableNetworkProtection' @('1','Enabled') 'REVIEW' 'Evaluer en mode audit avant blocage selon les applications.'
Test-Setting 'CFA01' 'Reduction surface attaque' 'Controlled Folder Access' $pref 'EnableControlledFolderAccess' @('1','Enabled') 'REVIEW' 'Tester les applications et les dossiers proteges en audit avant blocage.'
$ids = @(Read-Property $pref 'AttackSurfaceReductionRules_Ids' | Where-Object {$_})
$actions = @(Read-Property $pref 'AttackSurfaceReductionRules_Actions')
$modes = @{ '0'='Disabled';'1'='Block';'2'='Audit';'6'='Warn';'Disabled'='Disabled';'Enabled'='Block';'AuditMode'='Audit';'Warn'='Warn' }
if ($null -eq $pref -or $null -eq $pref.PSObject.Properties['AttackSurfaceReductionRules_Ids']) {
    Add-Check 'ASR00' 'ASR' 'Regles configurees' $null 'UNKNOWN' 'Collecte indisponible.'
} else {
    Add-Check 'ASR00' 'ASR' 'Nombre de regles renseignees' $ids.Count 'INFO' 'Une regle absente ne permet pas de conclure a son etat effectif.'
    if ($ids.Count -ne $actions.Count) { $issues.Add('ASR : nombre de GUID et actions different ; association non fiable.') }
    else {
        for ($i=0; $i -lt $ids.Count; $i++) {
            $action = [string]$actions[$i]
            $label = if ($modes.ContainsKey($action)) {$modes[$action]} else {$action}
            Add-Check ('ASR-'+$ids[$i]) 'ASR' ([string]$ids[$i]) $label 'REVIEW' 'Comparer cette regle a la reference Microsoft et aux contraintes du poste.'
        }
    }
}
foreach ($p in @('ExclusionPath','ExclusionExtension','ExclusionProcess','ExclusionIpAddress','AttackSurfaceReductionOnlyExclusions','ControlledFolderAccessAllowedApplications','ControlledFolderAccessProtectedFolders')) {
    $count = Get-Count $pref $p
    $state = if ($null -eq $count) {'UNKNOWN'} elseif ($count -gt 0) {'REVIEW'} else {'INFO'}
    Add-Check ('EX-'+$p) 'Exclusions et exceptions' $p $count $state 'Nombre uniquement ; verifier localement necessite, portee et politique. Les exclusions masquees par politique peuvent ne pas etre visibles.'
}
try {
    $profiles = Get-NetFirewallProfile -PolicyStore ActiveStore
    foreach ($profile in $profiles) {
        $state = if ([string]$profile.Enabled -eq 'True') {'OK'} else {'P1'}
        Add-Check ('FW-'+$profile.Name) 'Pare-feu' $profile.Name ([string]$profile.Enabled) $state 'Verifier le pare-feu effectif et les politiques de domaine.'
        Add-Check ('FW-IN-'+$profile.Name) 'Pare-feu' ('Action entrante '+$profile.Name) ([string]$profile.DefaultInboundAction) 'INFO' 'Verifier la politique effective et les regles.'
    }
} catch { Add-Check 'FW00' 'Pare-feu' 'Profils' $null 'UNKNOWN' 'Collecte inaccessible.' }
$eventIds = @(1000,1001,1002,1116,1117,1118,1119,1121,1122,1123,1124,1125,1126,5001,5007,5013)
$logName = 'Microsoft-Windows-Windows Defender/Operational'
try {
    $log = Get-WinEvent -ListLog $logName
    Add-Check 'LOG01' 'Journaux' 'Journal Defender actif' ([string]$log.IsEnabled) 'INFO' 'Les journaux circulaires peuvent ne pas couvrir toute la periode.'
    Add-Check 'LOG02' 'Journaux' 'Taille maximale (octets)' $log.MaximumSizeInBytes 'INFO' 'Adapter la retention au volume et aux besoins.'
    try {
        $oldest = Get-WinEvent -LogName $logName -Oldest -MaxEvents 1
        Add-Check 'LOG03' 'Journaux' 'Plus ancien evenement disponible' $oldest.TimeCreated 'INFO' 'La retention reelle peut etre inferieure a la fenetre demandee.'
    } catch { $issues.Add('Date du plus ancien evenement indisponible.') }
    if ($log.IsEnabled) {
        $events = @()
        $queryOk = $true
        try {
            $events = @(Get-WinEvent -FilterHashtable @{LogName=$logName;Id=$eventIds;StartTime=(Get-Date).AddDays(-$Days)} -MaxEvents 5001)
        } catch {
            if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { $queryOk = $false; $issues.Add('Lecture des evenements Defender incomplete ou impossible.') }
        }
        if ($queryOk) {
            if ($events.Count -ge 5001) { $issues.Add('Evenements limites aux 5001 plus recents ; les comptes sont des minimums.') }
            foreach ($id in $eventIds) {
                $count = @($events | Where-Object {$_.Id -eq $id}).Count
                Add-Check ('EV-'+$id) 'Evenements Defender' ('ID '+$id+' / '+$Days+' jours') $count 'INFO' 'Compte uniquement ; aucun message ni chemin exporte. Interpretable selon le contexte et la retention.'
            }
        }
    }
} catch { Add-Check 'LOG00' 'Journaux' 'Journal Defender' $null 'UNKNOWN' 'Journal inaccessible.' }
$summary = [ordered]@{}
foreach ($state in @('P1','P2','REVIEW','UNKNOWN','OK','INFO')) { $summary[$state] = @($rows | Where-Object {$_.State -eq $state}).Count }
$report = [ordered]@{SchemaVersion=1;ToolkitVersion=$version;CollectedAt=(Get-Date).ToString('o');Days=$Days;Elevated=$admin;Profile='Reference locale indicative, non certification';Summary=$summary;Limitations=@($issues.ToArray());Checks=@($rows.ToArray())}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$stem = Join-Path $OutputDirectory ('Audit-Defender-'+(Get-Date -Format 'yyyyMMdd-HHmmssfff')+'-'+([guid]::NewGuid().ToString('N').Substring(0,8)))
$json = $stem+'.json'; $html = $stem+'.html'
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $json -Encoding UTF8
$sb = New-Object System.Text.StringBuilder
[void]$sb.Append('<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Audit Defender</title><style>body{font:14px Segoe UI,Arial;margin:24px;color:#203040}table{border-collapse:collapse;width:100%;font-size:12px}th,td{border:1px solid #ccd3da;padding:6px;text-align:left;overflow-wrap:anywhere}th{background:#e8eef4}tr{break-inside:avoid}h2{break-after:avoid}.P1{background:#fce5e5}.P2{background:#fff0d6}.UNKNOWN{background:#eee}.OK{background:#e7f2e8}@page{size:A4 landscape;margin:12mm}@media print{body{margin:0}}</style></head><body>')
[void]$sb.Append('<h1>Audit portable Microsoft Defender</h1><p>Version '+(Encode-Html $version)+' | '+(Encode-Html $report.CollectedAt)+' | Aucun changement de configuration.</p>')
[void]$sb.Append('<p>Reference locale indicative, non certification. P1/P2 = investigation prioritaire ; REVIEW = decision contextuelle ; UNKNOWN = collecte indisponible ; OK = valeur attendue ; INFO = inventaire.</p><h2>Synthese</h2><ul>')
foreach ($key in $summary.Keys) { [void]$sb.Append('<li>'+$key+': '+$summary[$key]+'</li>') }
[void]$sb.Append('</ul><h2>Limites</h2><ul>')
foreach ($issue in $issues) { [void]$sb.Append('<li>'+(Encode-Html $issue)+'</li>') }
[void]$sb.Append('</ul><p>Pas de preuve de detection, pas de verdict de conformite. Les parametres peuvent etre imposes par GPO ou MDM. Verifier le contexte avant intervention.</p><table><thead><tr><th>ID</th><th>Domaine</th><th>Controle</th><th>Valeur</th><th>Etat</th><th>Suite proposee</th></tr></thead><tbody>')
foreach ($row in $rows) {
    [void]$sb.Append('<tr class="'+$row.State+'">')
    foreach ($field in @('Id','Area','Check','Value','State','Advice')) { [void]$sb.Append('<td>'+(Encode-Html $row.$field)+'</td>') }
    [void]$sb.Append('</tr>')
}
[void]$sb.Append('</tbody></table><p>Rapport minimise par defaut : aucun nom de poste, utilisateur, cle, adresse IP ou chemin d exclusion demande. Verifier avant partage.</p></body></html>')
$sb.ToString() | Set-Content -LiteralPath $html -Encoding UTF8
Write-Host "Rapport HTML : $html"
Write-Host "Rapport JSON : $json"
if ($OpenReport) { Start-Process -FilePath $html }
