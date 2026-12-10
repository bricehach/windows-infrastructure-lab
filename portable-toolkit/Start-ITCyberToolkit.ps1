#requires -Version 5.1
#requires -RunAsAdministrator
[CmdletBinding()]
param([string]$OutputDirectory)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
if(-not $OutputDirectory){$OutputDirectory=Join-Path $PSScriptRoot 'reports'}
do{
 Write-Host '1 Audit Windows (Bureau) | 2 Defender | 3 BitLocker | 4 Inventaire recuperation | 0 Quitter'
 $choice=Read-Host 'Choix'
 try{
 switch($choice){
 '1' {& (Join-Path $root 'audit-powershell\Audit-Windows11.ps1')}
 '2' {& (Join-Path $root 'defender-hardening\scripts\Audit-Defender.ps1') -OutputDirectory $OutputDirectory -Days 30 -OpenReport}
 '3' {& (Join-Path $root 'bitlocker\scripts\Audit-BitLocker.ps1') -OutputDirectory $OutputDirectory -OpenReport}
 '4' {& (Join-Path $root 'bitlocker\scripts\Backup-BitLockerRecovery.ps1')}
 '0' {}
 default {Write-Warning 'Choix invalide.'}
 }
 } catch {Write-Warning $_.Exception.Message}
}while($choice -ne '0')
