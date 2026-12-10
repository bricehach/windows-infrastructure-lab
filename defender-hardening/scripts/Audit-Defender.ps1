#requires -Version 5.1
<#
.SYNOPSIS
  Audit portable Microsoft Defender Antivirus, sans modification de configuration.
.DESCRIPTION
  Rapports HTML et JSON locaux. Windows 10/11, PowerShell 5.1 (cibles a valider).
  Pas de test malware, pas de scan impose, pas de changement de politique.
  Les exclusions sont comptees par defaut. IncludeLocalDetails ajoute des chemins et noms de menaces.
  Aucun message brut de journal ni cle de recuperation BitLocker.
  Reference : https://learn.microsoft.com/defender-endpoint/attack-surface-reduction-rules-reference
  https://learn.microsoft.com/en-us/defender-endpoint/troubleshoot-microsoft-defender-antivirus
  https://learn.microsoft.com/windows-server/security/credentials-protection-and-management/configuring-additional-lsa-protection
#>
[CmdletBinding()]
param(
    [string]$OutputDirectory,
    [ValidateRange(1,90)][int]$Days = 14,
    [switch]$OpenReport,
    [switch]$IncludeLocalDetails
)
$ErrorActionPreference = 'Stop'
$version = '0.2.0'
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $base = $PSScriptRoot
    if ([string]::IsNullOrWhiteSpace($base)) { $base = (Get-Location).Path }
    $OutputDirectory = Join-Path $base 'reports'
}
$collected = Get-Date
$windowStart = $collected.AddDays(-$Days)
Write-Host 'Audit Defender 0.2.0 : lecture seule de la configuration.' -ForegroundColor Cyan
$rows = New-Object 'System.Collections.Generic.List[object]'
$issues = New-Object 'System.Collections.Generic.List[string]'
function Add-Check {
    param([string]$Id,[string]$Area,[string]$Name,[object]$Value,[string]$State,[string]$Advice)
    if ($Value -is [datetime]) { if ($Value.Kind -eq [DateTimeKind]::Unspecified) { $Value = [datetime]::SpecifyKind($Value,[DateTimeKind]::Local) }; $Value = $Value.ToString('o') }
    if ($Value -is [timespan]) { $Value = $Value.ToString() }
    if ($Value -is [datetimeoffset]) { $Value = $Value.ToString('o') }
    if ($null -eq $Value -and $State -in @('OK','INFO')) { $State = 'UNKNOWN' }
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
try {
    foreach ($policy in @(Get-ExecutionPolicy -List)) { Add-Check ('PS-POLICY-'+$policy.Scope) 'Contexte' ('ExecutionPolicy '+$policy.Scope) ([string]$policy.ExecutionPolicy) 'INFO' 'Lecture seule. Process peut etre temporaire ; respecter les GPO.' }
} catch { Add-Check 'PS-POLICY' 'Contexte' 'ExecutionPolicy' $null 'UNKNOWN' 'Collecte indisponible.' }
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
foreach ($p in @('AMProductVersion','AMEngineVersion','AntivirusSignatureVersion','AntivirusSignatureLastUpdated','QuickScanEndTime','FullScanEndTime','FullScanStartTime','FullScanAge','FullScanRequired','QuickScanStartTime')) {
    Add-Check ('VER-'+$p) 'Versions et analyses' $p (Read-Property $status $p) 'INFO' 'Inventaire ; aucune analyse lancee.'
}
Test-Setting 'CL01' 'Cloud et PUA' 'MAPS' $pref 'MAPSReporting' @('2','Advanced') 'P2' 'Evaluer la protection cloud avec les exigences de confidentialite.'
Test-Setting 'CL02' 'Cloud et PUA' 'Soumission echantillons' $pref 'SubmitSamplesConsent' @('1','SendSafeSamples') 'REVIEW' 'Evaluer la politique de soumission et la confidentialite ; ne pas imposer un envoi automatique.'
Test-Setting 'CL03' 'Cloud et PUA' 'Niveau blocage cloud' $pref 'CloudBlockLevel' @('2','High','4','HighPlus','6','ZeroTolerance') 'REVIEW' 'High est un objectif possible ; evaluer les faux positifs et les contraintes metier.'
Test-Setting 'CL04' 'Cloud et PUA' 'Blocage premiere observation' $pref 'DisableBlockAtFirstSeen' @('False','0') 'P2' 'Verifier les prerequis cloud.'
Test-Setting 'CL05' 'Cloud et PUA' 'Applications potentiellement indesirables' $pref 'PUAProtection' @('1','Enabled') 'P2' 'Evaluer le blocage PUA et les exceptions legitimes.'
Test-Setting 'NP01' 'Reduction surface attaque' 'Network Protection' $pref 'EnableNetworkProtection' @('1','Enabled') 'REVIEW' 'Evaluer en mode audit avant blocage selon les applications.'
Test-Setting 'CFA01' 'Reduction surface attaque' 'Controlled Folder Access' $pref 'EnableControlledFolderAccess' @('1','Enabled') 'REVIEW' 'Tester les applications et les dossiers proteges en audit avant blocage.'
Write-Host 'Protection LSA, VBS et ASR...'
$lsaVerified = $false
try {
    $lsa = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa'
    foreach ($p in @('RunAsPPL','RunAsPPLBoot')) {
        Add-Check ('LSA-'+$p) 'Identites et noyau' $p (Read-Property $lsa $p) 'INFO' 'Configuration declaree, pas une preuve de protection active.'
    }
} catch { Add-Check 'LSA-REG' 'Identites et noyau' 'Registre LSA' $null 'UNKNOWN' 'Lecture impossible.' }
try {
    $boot = Read-Property $os 'LastBootUpTime'
    if ($null -eq $boot) { throw 'Boot inconnu' }
    $lsaEvent = Get-WinEvent -FilterHashtable @{LogName='System';ProviderName='Microsoft-Windows-Wininit';Id=12;StartTime=$boot} -MaxEvents 1
    # Wininit 12 level 4: read structured data first, not an arbitrary historical event.
    $level = $null
    $props = @($lsaEvent.Properties)
    if ($props.Count -eq 1 -and [string]$props[0].Value -match '^\d+$') { $level = [int]$props[0].Value }
    if ($null -eq $level -and $lsaEvent.Message -match '(?i)(?:level|niveau)\s*:?\s*(\d+)') { $level = [int]$Matches[1] }
    $lsaVerified = ($level -eq 4)
    $state = if ($lsaVerified) {'OK'} elseif ($null -eq $level) {'UNKNOWN'} else {'REVIEW'}
    Add-Check 'LSA-EFFECTIVE' 'Identites et noyau' 'Wininit 12 au demarrage courant : niveau' $level $state 'Niveau 4 confirme PPL au demarrage ; absence de preuve ne signifie pas desactivation.'
    Add-Check 'LSA-EVENT-DATE' 'Identites et noyau' 'Date Wininit 12' $lsaEvent.TimeCreated 'INFO' 'Evenement du demarrage courant.'
} catch { Add-Check 'LSA-EFFECTIVE' 'Identites et noyau' 'LSASS PPL au demarrage courant' $null 'UNKNOWN' 'Wininit 12 non retrouve ou inaccessible ; verifier manuellement.' }
try {
    $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard
    $vbs = Read-Property $dg 'VirtualizationBasedSecurityStatus'
    $run = Read-Property $dg 'SecurityServicesRunning'
    $cfg = Read-Property $dg 'SecurityServicesConfigured'
    Add-Check 'DG-VBS' 'Identites et noyau' 'VBS (0=off, 1=configure, 2=actif)' $vbs $(if ($null -eq $vbs) {'UNKNOWN'} elseif ($vbs -eq 2) {'OK'} else {'REVIEW'}) 'Verifier compatibilite materielle, edition et politique.'
    Add-Check 'DG-CONFIG' 'Identites et noyau' 'Services configures (codes)' $(if ($null -ne $cfg) {$cfg -join ','}) 'INFO' 'Configuration declaree.'
    Add-Check 'DG-RUNNING' 'Identites et noyau' 'Services actifs (codes)' $(if ($null -ne $run) {$run -join ','}) 'INFO' 'Etat rapporte par Device Guard.'
    foreach ($svc in @(@(1,'Credential Guard'),@(2,'HVCI / integrite memoire'),@(3,'System Guard Secure Launch'),@(4,'SMM Firmware Measurement'),@(5,'Protection materielle pile noyau'))) {
        $value = if ($null -eq $run) {$null} else {[bool]($run -contains $svc[0])}
        $state = if ($null -eq $value) {'UNKNOWN'} elseif ($value) {'OK'} else {'REVIEW'}
        Add-Check ('DG-'+$svc[0]) 'Identites et noyau' $svc[1] $value $state 'Si non actif, verifier support, licence, pilotes et contexte ; ne pas forcer.'
    }
} catch { Add-Check 'DG-ERROR' 'Identites et noyau' 'Device Guard' $null 'UNKNOWN' 'Collecte indisponible.' }
try {
    $secure = Confirm-SecureBootUEFI
    Add-Check 'BOOT-SECURE' 'Identites et noyau' 'Secure Boot' $secure $(if ($secure) {'OK'} else {'REVIEW'}) 'Verifier le mode de demarrage.'
} catch { Add-Check 'BOOT-SECURE' 'Identites et noyau' 'Secure Boot' $null 'UNKNOWN' 'UEFI ou commande indisponible.' }
try {
    $tpm = Get-Tpm
    foreach ($p in @('TpmPresent','TpmReady')) { Test-Setting ('TPM-'+$p) 'Identites et noyau' $p $tpm $p @('True') 'REVIEW' 'Verifier materiel et provisionnement.' }
} catch { Add-Check 'TPM-ERROR' 'Identites et noyau' 'TPM' $null 'UNKNOWN' 'Collecte indisponible.' }
try {
    $vols = @(Get-BitLockerVolume)
    if ($vols.Count -eq 0) { Add-Check 'BL-NONE' 'Chiffrement' 'Volumes BitLocker' $null 'UNKNOWN' 'Aucun volume retourne.' }
    $i=0
    foreach ($vol in $vols) {
        $i++
        $prot = [string]$vol.ProtectionStatus
        $state = if ($prot -eq 'On') {'OK'} elseif ($prot -eq 'Off' -and $vol.MountPoint -eq $env:SystemDrive) {'P1'} elseif ($prot -eq 'Off') {'P2'} else {'UNKNOWN'}
        $label = if ($vol.MountPoint -eq $env:SystemDrive) {'Volume systeme'} else {'Volume '+$i}
        Add-Check ('BL-'+$i) 'Chiffrement' $label ("Protection=$prot; Etat="+[string]$vol.VolumeStatus+"; Methode="+[string]$vol.EncryptionMethod+"; Chiffre="+[string]$vol.EncryptionPercentage+'%') $state 'Protection Off : verifier suspension, sauvegardes et politique avant intervention. Aucune cle exportee.'
    }
} catch { Add-Check 'BL-ERROR' 'Chiffrement' 'BitLocker' $null 'UNKNOWN' 'Collecte indisponible ou edition non compatible.' }
# SmartScreen : policy declarations only, never infer effective state from an absent key.
try {
    $ss = Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -ErrorAction Stop
    foreach ($p in @('EnableSmartScreen','ShellSmartScreenLevel')) {
        Add-Check ('SS-'+$p) 'Reputation / SmartScreen' $p (Read-Property $ss $p) 'INFO' 'Strategie machine declaree uniquement ; verifier etat effectif dans Securite Windows.'
    }
} catch { Add-Check 'SS-POLICY' 'Reputation / SmartScreen' 'Strategie machine SmartScreen' $null 'UNKNOWN' 'Cle absente ou inaccessible ; ne pas conclure a une desactivation.' }
$asrNames = @{
 '01443614-cd74-433a-b99e-2ecdc07bfc25'='Reputation des executables'
 '26190899-1602-49e8-8b27-eb1d0a1ce869'='Processus enfants des applications de communication Office'
 '33ddedf1-c6e0-47cb-833e-de6133960387'='Redemarrage en mode sans echec'
 '3b576869-a4ec-4529-8536-b80a7769e899'='Creation de contenu executable par Office'
 '56a863a9-875e-4185-98a7-b882c64b5ce5'='Pilotes signes vulnerables exploites'
 '5beb7efe-fd9a-4556-801d-275e5ffc04cc'='Scripts potentiellement obfusques'
 '75668c1f-73b5-4cf0-bb93-3ecf5cb7cc84'='Injection de code par Office'
 '7674ba52-37eb-4a4f-a9a1-f0f9a1619a2c'='Processus enfants Adobe Reader'
 '92e97fa1-2edf-4476-bdd6-9dd0b4dddc7b'='API Win32 dans macros Office'
 '9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2'='Vol identifiants LSASS'
 'b2b3f03d-6a65-4f7b-a9c7-1c7ef74a9ba4'='Executables USB non fiables ou non signes'
 'be9ba2d9-53ea-4cdc-84e5-9b1eeee46550'='Contenu executable email et webmail'
 'c0033c00-d16d-4114-a5a0-dc9b3a7d2ceb'='Outils systeme copies ou imites'
 'c1db55ab-c21a-4637-bb3f-a12568109d35'='Protection avancee ransomware'
 'd1e49aac-8f56-4280-b9ba-993a6d77406c'='Processus issus de PsExec et WMI'
 'd3e037e1-3eb8-44c8-a917-57927947596d'='JS/VBS lancant du contenu executable telecharge'
 'd4f940ab-401b-4efc-aadc-ad5f3c50688a'='Processus enfants Office'
 'e6db77e5-3df2-4cf1-b95a-636979351e5b'='Persistance par abonnement WMI'
 'a8f5898e-1dc8-49a9-9878-85004b8a61e6'='Creation webshell sur serveurs'
}
$ids = @(Read-Property $pref 'AttackSurfaceReductionRules_Ids' | Where-Object {$_})
$actions = @(Read-Property $pref 'AttackSurfaceReductionRules_Actions' | Where-Object { $null -ne $_ })
$modes = @{ '0'='Disabled';'1'='Block';'2'='Audit';'6'='Warn';'5'='NotConfigured';'NotConfigured'='NotConfigured';'Block'='Block';'Audit'='Audit';'Disabled'='Disabled';'Enabled'='Block';'AuditMode'='Audit';'Warn'='Warn' }
if ($null -eq $pref -or $null -eq $pref.PSObject.Properties['AttackSurfaceReductionRules_Ids']) {
    Add-Check 'ASR00' 'ASR' 'Regles configurees' $null 'UNKNOWN' 'Collecte indisponible.'
} else {
    Add-Check 'ASR00' 'ASR' 'Nombre de regles renseignees' $ids.Count 'INFO' 'Une regle absente ne permet pas de conclure a son etat effectif.'
    if ($ids.Count -ne $actions.Count) { $issues.Add('ASR : nombre de GUID et actions different ; association non fiable.') }
    else {
        for ($i=0; $i -lt $ids.Count; $i++) {
            $action = [string]$actions[$i]
            $label = if ($modes.ContainsKey($action)) {$modes[$action]} else {$action}
            $guid = ([string]$ids[$i]).ToLowerInvariant()
            $name = if ($asrNames.ContainsKey($guid)) {$asrNames[$guid]} else {'Regle non referencee'}
            $state = 'REVIEW'; $advice = 'Tester en audit puis evaluer compatibilite avant blocage. Configuration rapportee, pas test effectif.'
            if ($guid -eq '9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2' -and $lsaVerified) {
                $state='INFO'; $advice='LSA PPL confirme au demarrage : regle redondante selon Microsoft.'
            } elseif ($label -eq 'Block' -and $asrNames.ContainsKey($guid) -and [string]$mode -eq 'Normal') {
                $state='OK'; $advice='Blocage configure ; verifier prerequis et exceptions.'
            } elseif ($guid -in @('56a863a9-875e-4185-98a7-b882c64b5ce5','9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2','e6db77e5-3df2-4cf1-b95a-636979351e5b') -and [string]$mode -eq 'Normal') {
                $state='P2'; $advice='Regle de protection standard ; verifier prerequis, protection equivalente et compatibilite avant correction.'
            }
            Add-Check ('ASR-'+$guid) 'ASR' $name $label $state $advice
        }
    }
}
foreach ($p in @('ExclusionPath','ExclusionExtension','ExclusionProcess','ExclusionIpAddress','AttackSurfaceReductionOnlyExclusions','ControlledFolderAccessAllowedApplications','ControlledFolderAccessProtectedFolders')) {
    $count = Get-Count $pref $p
    $state = if ($null -eq $count) {'UNKNOWN'} elseif ($count -gt 0) {'REVIEW'} else {'INFO'}
    Add-Check ('EX-'+$p) 'Exclusions et exceptions' $p $count $state 'Nombre uniquement ; verifier localement necessite, portee et politique. Les exclusions masquees par politique peuvent ne pas etre visibles.'
    if ($IncludeLocalDetails -and $null -ne $count -and $count -gt 0) {
        Add-Check ('LOCAL-'+$p) 'Details locaux sensibles' $p (($pref.$p) -join '; ') 'REVIEW' 'Rapport prive : ne pas publier.'
    }
}
try {
    $profiles = Get-NetFirewallProfile -PolicyStore ActiveStore
    foreach ($profile in $profiles) {
        $state = if ([string]$profile.Enabled -eq 'True') {'OK'} else {'P1'}
        Add-Check ('FW-'+$profile.Name) 'Pare-feu' $profile.Name ([string]$profile.Enabled) $state 'Verifier le pare-feu effectif et les politiques de domaine.'
        Add-Check ('FW-IN-'+$profile.Name) 'Pare-feu' ('Action entrante '+$profile.Name) ([string]$profile.DefaultInboundAction) 'INFO' 'Verifier la politique effective et les regles.'
    }
} catch { Add-Check 'FW00' 'Pare-feu' 'Profils' $null 'UNKNOWN' 'Collecte inaccessible.' }
Write-Host 'Planification, performances et historique des menaces...'
foreach ($p in @('ScanOnlyIfIdleEnabled','EnableLowCpuPriority','ScanAvgCPULoadFactor','ScanParameters','ScanScheduleDay','ScanScheduleTime','ScanScheduleQuickScanTime','DisableCatchupFullScan','DisableCatchupQuickScan','DisableCpuThrottleOnIdleScans','ThrottleForScheduledScanOnly','CheckForSignaturesBeforeRunningScan','DisableArchiveScanning','DisableRemovableDriveScanning','EnableFullScanOnBatteryPower','RandomizeScheduleTaskTimes','SchedulerRandomizationTime')) {
    $v = Read-Property $pref $p
    $advice = 'Inventaire ; adapter aux besoins sans reduire les protections.'
    if ($p -eq 'ScanAvgCPULoadFactor') { $advice='Objectif moyen CPU, pas plafond strict. 40% est un exemple de compromis local.' }
    if ($p -eq 'ScanParameters') { $advice='1=rapide, 2=complete.' }
    if ($p -eq 'ScanScheduleDay') { $advice='0=tous les jours, 1=dimanche a 7=samedi, 8=jamais.' }
    Add-Check ('PERF-'+$p) 'Performances et planification' $p $v 'INFO' $advice
}
if ($null -ne $pref) {
    if ($pref.ScanOnlyIfIdleEnabled -eq $true -and $pref.DisableCpuThrottleOnIdleScans -eq $true) {
        Add-Check 'PERF-IDLE' 'Performances et planification' 'Limitation CPU pendant analyses planifiees a inactivite' 'Desactivee' 'REVIEW' 'La limite moyenne peut etre ignoree pendant ces analyses ; evaluer impact thermique.'
    }
    if ($null -ne $pref.ScanScheduleTime -and $null -ne $pref.ScanScheduleQuickScanTime -and $pref.ScanScheduleTime -eq $pref.ScanScheduleQuickScanTime) {
        Add-Check 'PERF-OVERLAP' 'Performances et planification' 'Horaires identiques' 'Oui' 'REVIEW' 'Chevauchement possible, pas preuve de duplication ; comparer les evenements.'
    }
}
try {
    $tasks = @(Get-ScheduledTask -TaskPath '\Microsoft\Windows\Windows Defender\' | Where-Object { $_.TaskName -in @('Windows Defender Cache Maintenance','Windows Defender Cleanup','Windows Defender Scheduled Scan','Windows Defender Verification') })
    if ($tasks.Count -eq 0) { Add-Check 'TASK-NONE' 'Planificateur' 'Taches Defender' $null 'UNKNOWN' 'Aucune tache retournee.' }
    foreach ($task in $tasks) {
        $tid = 'TASK-'+$task.TaskName
        Add-Check $tid 'Planificateur' $task.TaskName ([string]$task.State) 'INFO' 'Ready ne signifie pas derniere execution reussie.'
        try {
            $ti = Get-ScheduledTaskInfo -TaskName $task.TaskName -TaskPath $task.TaskPath
            Add-Check ($tid+'-LAST') 'Planificateur' 'Derniere execution' $ti.LastRunTime 'INFO' 'Horodatage fourni par le planificateur.'
            Add-Check ($tid+'-RESULT') 'Planificateur' 'Code derniere execution' $ti.LastTaskResult 'INFO' 'Interpreter le code dans son contexte.'
            Add-Check ($tid+'-NEXT') 'Planificateur' 'Prochaine execution' $ti.NextRunTime 'INFO' 'Peut etre non renseignee pour certains declencheurs.'
        } catch { Add-Check ($tid+'-INFO') 'Planificateur' 'Informations execution' $null 'UNKNOWN' 'Collecte indisponible.' }
    }
} catch { Add-Check 'TASK-ERROR' 'Planificateur' 'Taches Defender' $null 'UNKNOWN' 'Collecte indisponible.' }
try {
    $threats = @(Get-MpThreat | Where-Object { $null -ne $_ })
    $active = @($threats | Where-Object { $_.IsActive -eq $true }).Count
    $unknownActive = @($threats | Where-Object { $null -eq $_.IsActive }).Count
    $state = if ($active -gt 0) {'P1'} elseif ($unknownActive -gt 0) {'UNKNOWN'} else {'OK'}
    Add-Check 'TH-ACTIVE' 'Menaces' 'Menaces actives recensees' $active $state 'Zero ne prouve pas absence de compromission.'
    Add-Check 'TH-HISTORY' 'Menaces' 'Entrees historiques recensees' $threats.Count 'INFO' 'Historique disponible, pas limite aux jours demandes.'
    $i=0
    foreach ($t in $threats) {
        $i++
        $state = if ($t.IsActive -eq $true) {'P1'} else {'REVIEW'}
        $name = if ($IncludeLocalDetails) {[string]$t.ThreatName} else {'Menace historique '+$i}
        Add-Check ('TH-'+$i) 'Menaces' $name ("ThreatID="+[string]$t.ThreatID+"; Gravite="+[string]$t.SeverityID+"; Active="+[string]$t.IsActive+"; Execution="+[string]$t.DidThreatExecute) $state 'Examiner historique et origine localement. Pas de restauration ni exclusion automatique.'
    }
} catch { Add-Check 'TH-ACTIVE' 'Menaces' 'Menaces actives recensees' $null 'UNKNOWN' 'Get-MpThreat indisponible.' }
try {
    $det = @(Get-MpThreatDetection | Where-Object { $null -ne $_ })
    $failed = @($det | Where-Object { $_.ActionSuccess -eq $false }).Count
    $unknownActions = @($det | Where-Object { $null -eq $_.ActionSuccess }).Count
    Add-Check 'TH-DET' 'Menaces' 'Detections historiques' $det.Count 'INFO' 'Historique disponible, pas nombre de nouvelles menaces.'
    Add-Check 'TH-FAIL' 'Menaces' 'Actions signalees en echec' $failed $(if ($failed -gt 0) {'P1'} elseif ($unknownActions -gt 0) {'UNKNOWN'} else {'OK'}) 'Verifier etat actuel et erreurs de remediation.'
    $i=0
    foreach ($d in $det) {
        $i++
        $state = if ($d.ActionSuccess -eq $false) {'P1'} elseif ($null -eq $d.ActionSuccess) {'UNKNOWN'} elseif ($d.AdditionalActionsBitMask -gt 0 -or $d.ThreatStatusErrorCode -ne 0 -and $null -ne $d.ThreatStatusErrorCode) {'REVIEW'} else {'INFO'}
        Add-Check ('DET-'+$i) 'Menaces' 'Statut de detection (codes bruts)' ("ThreatID="+[string]$d.ThreatID+"; ActionSuccess="+[string]$d.ActionSuccess+"; StatusID="+[string]$d.ThreatStatusID+"; ErrorCode="+[string]$d.ThreatStatusErrorCode+"; AdditionalActions="+[string]$d.AdditionalActionsBitMask) $state 'Codes bruts ; verifier la remediation, ne pas assimiler a une suppression definitive.'
        Add-Check ('DET-'+$i+'-DATE') 'Menaces' 'Date detection initiale' $d.InitialDetectionTime 'INFO' 'Historique Defender.'
        if ($IncludeLocalDetails) { Add-Check ('DET-'+$i+'-LOCAL') 'Details locaux sensibles' 'Ressources et processus' ((@($d.Resources)+@($d.ProcessName)) -join '; ') 'REVIEW' 'Rapport prive : ne pas partager sans expurgation.' }
    }
} catch { Add-Check 'TH-DET' 'Menaces' 'Detections historiques' $null 'UNKNOWN' 'Get-MpThreatDetection indisponible.' }
Write-Host 'Journaux et correlation des analyses...'
# No raw event messages or file paths are exported. Read XML for Scan ID; fallback only to an explicit Scan ID label.
function Get-ScanId($Event) {
    try {
        [xml]$xml = $Event.ToXml()
        foreach ($node in $xml.Event.EventData.Data) {
            if ($node -is [System.Xml.XmlElement] -and $node.GetAttribute('Name') -match '(?i)^scan[ _-]?(id|identifier)$') {
                $g = [guid]::Empty
                if ([guid]::TryParse([string]$node.InnerText,[ref]$g)) { return $g.ToString() }
            }
        }
    } catch { }
    try {
        if ($Event.Message -match '(?im)(?:Scan\s*ID|ID\s+(?:de\s+l[\u2019\x27]|d[\u2019\x27])analyse)\s*:\s*(\{?[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}?)') { return ([guid]$Matches[1]).ToString() }
    } catch { }
    return $null
}
function Get-ScanKind($Event) {
    try {
        $m = $Event.Message
        if ($m -match '(?im)(?:Scan Parameters|Paramètres (?:de l[\u2019\x27]|d[\u2019\x27])analyse)\s*:\s*(?:Full Scan|Analyse complète)') { return 'Complete' }
        if ($m -match '(?im)(?:Scan Parameters|Paramètres (?:de l[\u2019\x27]|d[\u2019\x27])analyse)\s*:\s*(?:Quick Scan|Analyse rapide)') { return 'Rapide' }
    } catch { }
    return 'Type non determine'
}
$eventIds = @(1000,1001,1002,1116,1117,1118,1119,1121,1122,1123,1124,1125,1126,5001,5007,5013)
$logName = 'Microsoft-Windows-Windows Defender/Operational'
try {
    $log = Get-WinEvent -ListLog $logName
    Add-Check 'LOG01' 'Journaux' 'Journal Defender actif' ([string]$log.IsEnabled) 'INFO' 'Les journaux circulaires peuvent ne pas couvrir toute la periode.'
    Add-Check 'LOG02' 'Journaux' 'Taille maximale (octets)' $log.MaximumSizeInBytes 'INFO' 'Adapter la retention au volume et aux besoins.'
    try {
        $oldest = Get-WinEvent -LogName $logName -Oldest -MaxEvents 1
        Add-Check 'LOG03' 'Journaux' 'Plus ancien evenement disponible' $oldest.TimeCreated 'INFO' 'Anciennete ne garantit pas continuite.'
        $span = [math]::Max(0.0,($collected-$oldest.TimeCreated).TotalDays)
        $coverage = [math]::Round([math]::Min(100.0,100*$span/$Days),1)
        Add-Check 'LOG-COVERAGE' 'Journaux' 'Couverture temporelle maximale (%)' $coverage $(if ($coverage -lt 100) {'REVIEW'} else {'INFO'}) 'Estimation sur date la plus ancienne, sans garantie de continuite ni exhaustivite.'
    } catch { $issues.Add('Date du plus ancien evenement indisponible.') }
    if ($log.IsEnabled) {
        $events = @()
        $queryOk = $true
        try {
            $events = @(Get-WinEvent -FilterHashtable @{LogName=$logName;Id=$eventIds;StartTime=$windowStart} -MaxEvents 5001)
        } catch {
            if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') { $queryOk = $false; $issues.Add('Lecture des evenements Defender incomplete ou impossible.') }
        }
        if ($queryOk) {
            if ($events.Count -ge 5001) { $issues.Add('Evenements limites aux 5001 plus recents ; les comptes sont des minimums.') }
            foreach ($id in $eventIds) {
                $count = @($events | Where-Object {$_.Id -eq $id}).Count
                $state=if ($count -gt 0 -and $id -in @(1118,1119,5001)) {'P2'} elseif ($count -gt 0 -and $id -in @(1116,1123,5013)) {'REVIEW'} else {'INFO'}
                Add-Check ('EV-'+$id) 'Evenements Defender' ('ID '+$id+' / '+$Days+' jours') $count $state 'Compte dans la fenetre disponible ; pas de correspondance automatique avec une menace active.'
            }
            $scans = @{}; $unmatched = 0
            foreach ($ev in @($events | Where-Object {$_.Id -in @(1000,1001,1002)} | Sort-Object TimeCreated)) {
                $sid = Get-ScanId $ev
                if (-not $sid) { $unmatched++; continue }
                if (-not $scans.ContainsKey($sid)) { $scans[$sid] = [pscustomobject]@{Start=$null;End=$null;Result='Sans fin observee';Kind='Type non determine'} }
                $entry = $scans[$sid]
                $kind = Get-ScanKind $ev
                if ($kind -ne 'Type non determine') { $entry.Kind=$kind }
                if ($ev.Id -eq 1000) { $entry.Start=$ev.TimeCreated }
                if ($ev.Id -in @(1001,1002)) {
                    $entry.End=$ev.TimeCreated
                    $entry.Result=if ($ev.Id -eq 1001) {'Terminee'} else {'Interrompue'}
                }
            }
            Add-Check 'SCAN-UNMATCHED' 'Correlation des analyses' 'Evenements sans Scan ID exploitable' $unmatched $(if ($unmatched -gt 0) {'REVIEW'} else {'INFO'}) 'La correlation depend de la retention, des champs XML et de la langue.'
            $pending = @($scans.Values | Where-Object {$null -ne $_.Start -and $null -eq $_.End}).Count
            Add-Check 'SCAN-PENDING' 'Correlation des analyses' 'Demarrages sans fin observee' $pending $(if ($pending -gt 0) {'REVIEW'} else {'INFO'}) 'Ne prouve pas blocage ou interruption : analyse en cours, evenement perdu ou non collecte possible.'
            $j=0
            foreach ($entry in @($scans.Values | Sort-Object -Property @{Expression={if ($_.Start) {$_.Start} else {$_.End}}} -Descending | Select-Object -First 30)) {
                $j++
                $startText = if ($entry.Start) {$entry.Start.ToString('o')} else {'Non observe'}
                $endText = if ($entry.End) {$entry.End.ToString('o')} else {'Non observe'}
                $state = if ($entry.Result -eq 'Sans fin observee' -or $entry.Result -eq 'Interrompue') {'REVIEW'} else {'INFO'}
                Add-Check ('SCAN-'+$j) 'Correlation des analyses' $entry.Kind ("Debut=$startText; Fin=$endText; Etat="+$entry.Result) $state '30 analyses les plus recentes au maximum ; index de snapshot non stable ; aucun Scan ID ou utilisateur exporte.'
            }
        } else { Add-Check 'SCAN-ERROR' 'Correlation des analyses' 'Lecture des evenements' $null 'UNKNOWN' 'Collecte impossible.' }
    } else { Add-Check 'SCAN-ERROR' 'Correlation des analyses' 'Journal Defender' $null 'UNKNOWN' 'Journal desactive.' }
} catch { Add-Check 'LOG00' 'Journaux' 'Journal Defender' $null 'UNKNOWN' 'Journal inaccessible.' }
$summary = [ordered]@{}
foreach ($state in @('P1','P2','REVIEW','UNKNOWN','OK','INFO')) { $summary[$state] = @($rows | Where-Object {$_.State -eq $state}).Count }
$report = [ordered]@{SchemaVersion=1;ToolkitVersion=$version;CollectedAt=$collected.ToString('o');Days=$Days;Elevated=$admin;LocalDetails=[bool]$IncludeLocalDetails;Profile='Reference locale indicative, non certification';Summary=$summary;Limitations=@($issues.ToArray());Checks=@($rows.ToArray())}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$stem = Join-Path $OutputDirectory ('Audit-Defender-'+(Get-Date -Format 'yyyyMMdd-HHmmssfff')+'-'+([guid]::NewGuid().ToString('N').Substring(0,8)))
$json = $stem+'.json'; $html = $stem+'.html'
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $json -Encoding UTF8
$sb = New-Object System.Text.StringBuilder
[void]$sb.Append('<!doctype html><html lang="fr"><head><meta charset="utf-8"><title>Audit Defender</title><style>body{font:14px Segoe UI,Arial;margin:24px;color:#203040}table{border-collapse:collapse;width:100%;font-size:12px}th,td{border:1px solid #ccd3da;padding:6px;text-align:left;overflow-wrap:anywhere}th{background:#e8eef4}tr{break-inside:avoid}h2{break-after:avoid}.P1{background:#fce5e5}.P2{background:#fff0d6}.UNKNOWN{background:#eee}.OK{background:#e7f2e8}.REVIEW{background:#fff7e6}thead{display:table-header-group}@page{size:A4 landscape;margin:12mm}@media print{body{margin:0}}</style></head><body>')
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
[void]$sb.Append('</tbody></table>')
if ($IncludeLocalDetails) { [void]$sb.Append('<p>ATTENTION : details locaux sensibles inclus. Ne pas publier ni transmettre sans expurgation.</p>') }
else { [void]$sb.Append('<p>Rapport minimise par defaut. Verifier le contenu avant partage ; les donnees de configuration restent sensibles.</p>') }
[void]$sb.Append('</body></html>')
$sb.ToString() | Set-Content -LiteralPath $html -Encoding UTF8
Write-Host "Rapport HTML : $html"
Write-Host "Rapport JSON : $json"
if ($OpenReport) { Start-Process -FilePath $html }
