#requires -Version 5.1
#requires -RunAsAdministrator
[CmdletBinding()]
param([ValidatePattern('^[A-Za-z]:$')][string[]]$MountPoint,[switch]$Export,[string]$Destination)
$ErrorActionPreference='Stop'
if($Export -and -not $MountPoint){throw 'Pour exporter, selectionner explicitement les volumes autorises avec -MountPoint.'}
$volumes=@(if($MountPoint){foreach($m in ($MountPoint | Sort-Object -Unique)){Get-BitLockerVolume -MountPoint $m}}else{Get-BitLockerVolume})
$summary=@(foreach($v in $volumes){
 $p=@($v.KeyProtector | Where-Object {$_})
 [pscustomobject]@{Volume=$v.MountPoint;Protection=$v.ProtectionStatus;Protecteurs=$p.Count;Recuperation=@($p | Where-Object {$_.KeyProtectorType -eq 'RecoveryPassword'}).Count}
})
$summary | Format-Table -AutoSize
if(-not $Export){Write-Host 'Inventaire uniquement. Aucun secret affiche.';return}
if(-not @($summary | Where-Object {$_.Recuperation -gt 0}).Count){Write-Warning 'Aucun mot de passe de recuperation. Aucun fichier cree.';return}
if($Destination -notmatch '^[A-Za-z]:\\'){throw 'Indiquer un dossier local absolu existant sur USB chiffre.'}
$d=Get-Item -LiteralPath $Destination
if(-not $d.PSIsContainer -or $d.PSProvider.Name -ne 'FileSystem'){throw 'Destination invalide.'}
for($a=$d;$null -ne $a;$a=$a.Parent){if(($a.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){throw 'Point de reanalyse refuse.'}}
$root=[IO.Path]::GetPathRoot($d.FullName).TrimEnd('\')
if($root -ieq $env:SystemDrive -or $root -in @($volumes.MountPoint)){throw 'Destination systeme ou volume source refuse.'}
$target=Get-BitLockerVolume -MountPoint $root
if([string]$target.ProtectionStatus -ne 'On' -or [string]$target.VolumeStatus -ne 'FullyEncrypted' -or [string]$target.LockStatus -ne 'Unlocked'){throw 'USB doit etre chiffre, protege et deverrouille.'}
$disk=Get-Partition -DriveLetter $root.Substring(0,1) | Get-Disk
if(@($disk).Count -ne 1 -or [string]$disk.BusType -ne 'USB'){throw 'Bus USB non confirme.'}
foreach($v in $volumes){
 if([string]$v.MountPoint -notmatch '^[A-Za-z]:$'){throw 'Source sans lettre non prise en charge pour export.'}
 $source=Get-Partition -DriveLetter $v.MountPoint.Substring(0,1) | Get-Disk
 if(@($source).Count -ne 1 -or $source.Number -eq $disk.Number){throw 'Disque source et destination doivent etre distincts.'}
}
Write-Warning 'Secrets en clair dans les fichiers sur USB chiffre. Garder hors du PC. Ne jamais partager. Autorisation du proprietaire requise.'
if((Read-Host 'Confirmer autorisation et support securise (OUI)') -cne 'OUI'){return}
$n=0
foreach($v in $volumes){
 foreach($k in @($v.KeyProtector | Where-Object {$_.KeyProtectorType -eq 'RecoveryPassword' -and $_.RecoveryPassword -match '^\d{6}(-\d{6}){7}$'})){
  $path=Join-Path $d.FullName ('BitLocker-Recovery-'+$v.MountPoint.TrimEnd(':')+'-'+[guid]::NewGuid().ToString('N')+'.txt')
  $data=@('CONFIDENTIEL - BitLocker',('Volume: '+$v.MountPoint),('ID: '+$k.KeyProtectorId),('Recovery: '+$k.RecoveryPassword)) -join [Environment]::NewLine
  $bytes=[Text.Encoding]::UTF8.GetBytes($data)
  $stream=[IO.File]::Open($path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
  try {$stream.Write($bytes,0,$bytes.Length)} finally {$stream.Dispose();[Array]::Clear($bytes,0,$bytes.Length)}
  $n++
 }
}
Write-Host "$n fichier(s) de recuperation cree(s). Verifier localement, ejecter et conserver en lieu sur."
