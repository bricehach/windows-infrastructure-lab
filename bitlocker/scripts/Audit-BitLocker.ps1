#requires -Version 5.1
#requires -RunAsAdministrator
[CmdletBinding()]
param([string]$OutputDirectory,[switch]$OpenReport)
$ErrorActionPreference='Stop'
if (-not $OutputDirectory) {$OutputDirectory=Join-Path $PSScriptRoot 'reports'}
$rows=@(foreach($v in @(Get-BitLockerVolume)){
 $p=@($v.KeyProtector | Where-Object {$_})
 $state=if ([string]$v.ProtectionStatus -eq 'On') {'OK'} elseif ([string]$v.ProtectionStatus -eq 'Off') {'REVIEW'} else {'UNKNOWN'}
 [pscustomobject]@{Volume=$v.MountPoint;Type=[string]$v.VolumeType;Protection=[string]$v.ProtectionStatus;Conversion=[string]$v.VolumeStatus;Method=[string]$v.EncryptionMethod;Percent=$v.EncryptionPercentage;Lock=[string]$v.LockStatus;AutoUnlock=$v.AutoUnlockEnabled;ProtectorCount=$p.Count;ProtectorTypes=($p.KeyProtectorType -join ', ');RecoveryCount=@($p | Where-Object {$_.KeyProtectorType -eq 'RecoveryPassword'}).Count;State=$state}
})
$tpm=$null
try {$tpm=Get-Tpm | Select-Object TpmPresent,TpmReady,TpmEnabled,TpmActivated} catch {Write-Warning 'TPM inaccessible.'}
$report=[ordered]@{Version='1.0.0';CollectedAt=(Get-Date).ToString('o');TPM=$tpm;Volumes=$rows;Notice='No recovery secrets. REVIEW: protection off; assess physical access risk. No configuration change.'}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$stem=Join-Path $OutputDirectory ('Audit-BitLocker-'+(Get-Date -Format 'yyyyMMdd-HHmmssfff')+'-'+[guid]::NewGuid().ToString('N').Substring(0,8))
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath ($stem+'.json') -Encoding UTF8
$intro='<h1>Audit BitLocker 1.0.0</h1><p>'+[Net.WebUtility]::HtmlEncode($report.CollectedAt)+'</p><p>Protection OFF : risque de confidentialite. Aucun secret exporte. Aucune modification.</p><h2>TPM</h2>'
$body=@($intro; if($null -eq $tpm){'<p>Indisponible</p>'}else{$tpm | ConvertTo-Html -Fragment}; '<h2>Volumes</h2>'; $rows | ConvertTo-Html -Fragment)
ConvertTo-Html -Title 'Audit BitLocker' -Head '<meta charset="utf-8"><style>body{font:14px Segoe UI,Arial;margin:24px}table{border-collapse:collapse}td,th{border:1px solid #bbb;padding:6px;overflow-wrap:anywhere}th{background:#e8eef4}@page{size:A4 landscape;margin:12mm}</style>' -Body ($body -join [Environment]::NewLine) | Set-Content -LiteralPath ($stem+'.html') -Encoding UTF8
Write-Host "Rapports : $stem.html et $stem.json"
if($OpenReport){Start-Process -FilePath ($stem+'.html')}
