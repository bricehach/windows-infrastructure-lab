#requires -Version 5.1
<#
.SYNOPSIS
  Compare deux rapports JSON Audit-Defender, sans modifier Windows.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Before,
    [Parameter(Mandatory=$true)][string]$After,
    [string]$OutputPath
)
$ErrorActionPreference = 'Stop'
$a = Get-Content -LiteralPath $Before -Raw | ConvertFrom-Json
$b = Get-Content -LiteralPath $After -Raw | ConvertFrom-Json
if ($a.SchemaVersion -ne 1 -or $b.SchemaVersion -ne 1 -or $null -eq $a.Checks -or $null -eq $b.Checks) { throw 'Schema de rapport non pris en charge.' }
if ($a.ToolkitVersion -ne $b.ToolkitVersion) { Write-Warning 'Versions differentes : les controles peuvent avoir change.' }
if ($a.Days -ne $b.Days) { Write-Warning 'Periodes differentes : les comptes de journaux ne sont pas directement comparables.' }
$left=@{}; $right=@{}
foreach ($r in $a.Checks) { if ($left.ContainsKey([string]$r.Id)) {throw 'ID duplique dans le premier rapport.'}; $left[[string]$r.Id]=$r }
foreach ($r in $b.Checks) { if ($right.ContainsKey([string]$r.Id)) {throw 'ID duplique dans le second rapport.'}; $right[[string]$r.Id]=$r }
$all = @(@($left.Keys)+@($right.Keys) | Sort-Object -Unique)
$changes = @(foreach ($id in $all) {
    $old=$left[$id]; $new=$right[$id]
    $ov=if ($null -ne $old) {$old.Value} else {$null}
    $nv=if ($null -ne $new) {$new.Value} else {$null}
    if ($null -eq $old -or $null -eq $new -or ($ov | ConvertTo-Json -Compress) -cne ($nv | ConvertTo-Json -Compress) -or $old.State -ne $new.State) {
        [pscustomobject]@{
            Id=$id
            Control=if ($null -ne $new) {$new.Check} else {$old.Check}
            Change=if ($null -eq $old) {'Added'} elseif ($null -eq $new) {'Removed'} else {'Changed'}
            Before=$ov; After=$nv
            StateBefore=$old.State; StateAfter=$new.State
        }
    }
})
Write-Host "Differences : $($changes.Count). Confirmer que les rapports concernent le meme poste."
$changes | Format-Table -AutoSize -Wrap
if ($OutputPath) {
    $changes | Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8
    Write-Host "CSV : $OutputPath"
}
