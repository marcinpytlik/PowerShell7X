function Resolve-CaPath {
 param([string]$Path,[string]$Extension)
 if(-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or $Path.StartsWith('//') -or [IO.Path]::GetExtension($Path) -ine $Extension -or ($IsWindows -and $Path.Substring(2).Contains(':'))){throw 'Absolute local path with expected extension required.'}
 $full=[IO.Path]::GetFullPath($Path)
 $parent=[IO.DirectoryInfo]::new([IO.Path]::GetDirectoryName($full))
 if(-not $parent.Exists){throw 'Parent directory must exist.'}
 while($null -ne $parent){if($parent.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Reparse paths are not supported.'};$parent=$parent.Parent}
 $full
}
function Get-CaHash {
 param([string]$Text)
 [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($Text)))
}
function Write-CaFile {
 param([string]$Path,[string]$Text,[bool]$Bom=$false)
 $encoding=[Text.UTF8Encoding]::new($Bom)
 $bytes=$encoding.GetBytes($Text);$prefix=$encoding.GetPreamble()
 if($bytes.Length -gt 64MB){throw 'Artifact too large.'}
 $stream=[IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{if($prefix.Length){$stream.Write($prefix,0,$prefix.Length)};$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}
 Get-Item -LiteralPath $Path
}
function ConvertFrom-CaJson {
 param([string]$Text)
 $p=@{InputObject=$Text;Depth=30;ErrorAction='Stop'}
 if((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')){$p.DateKind='String'}
 ConvertFrom-Json @p
}
function Assert-CaInventory {
 param([object[]]$Inventory)
 if($Inventory.Count -lt 1 -or $Inventory.Count -gt 64){throw 'Invalid inventory count.'}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($o in $Inventory){Assert-CaObservation $o;if(-not $seen.Add($o.Target)){throw 'Duplicate target.'}}
}
function Export-SqlManiakSqlConfigurationSnapshot {
 [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
 param([Parameter(Mandatory)][object[]]$Inventory,[Parameter(Mandatory)][string]$Path)
 Assert-CaInventory $Inventory
 $full=Resolve-CaPath $Path '.json'
 if([IO.File]::Exists($full)){throw 'Destination exists.'}
 $payload=ConvertTo-Json -InputObject ([pscustomobject]@{Version=1;Inventory=$Inventory}) -Depth 20 -Compress -WarningAction Stop
 $text=ConvertTo-Json -InputObject ([pscustomobject]@{Format='SQLManiak.SQLServer.ConfigurationAudit.Snapshot';Version=1;Sha256=(Get-CaHash $payload);Payload=$payload}) -Compress
 if($PSCmdlet.ShouldProcess($full,'Create configuration evidence snapshot')){Write-CaFile $full $text}
}
function Import-SqlManiakSqlConfigurationSnapshot {
 [CmdletBinding()]
 param([Parameter(Mandatory)][string]$Path)
 $full=Resolve-CaPath $Path '.json'
 $file=Get-Item -LiteralPath $full -ErrorAction Stop
 if($file.Length -le 0 -or $file.Length -gt 64MB -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid snapshot file.'}
 $stream=[IO.File]::Open($full,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
 try{
  if($stream.Length -gt 64MB){throw 'Invalid snapshot size.'}
  $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$false)
  try{$e=ConvertFrom-CaJson ($reader.ReadToEnd())}finally{$reader.Dispose()}
 }finally{$stream.Dispose()}
 if($e.Format -cne 'SQLManiak.SQLServer.ConfigurationAudit.Snapshot' -or $e.Version -ne 1 -or $e.Payload -isnot [string] -or $e.Sha256 -cne (Get-CaHash $e.Payload)){throw 'Snapshot format or checksum invalid.'}
 $p=ConvertFrom-CaJson $e.Payload
 if($p.Version -ne 1 -or $p.Inventory -isnot [array]){throw 'Invalid payload.'}
 Assert-CaInventory $p.Inventory
 $p
}
function Export-SqlManiakSqlConfigurationReport {
 [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
 param([Parameter(Mandatory)][object[]]$Inventory,[Parameter(Mandatory)][string]$Path,[ValidateSet('HTML','JSON','CSV')][string]$Format='HTML',
 [psobject]$Baseline,[psobject]$CompareBefore,[switch]$AcrossInstances,[datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow)
 Assert-CaInventory $Inventory
 $full=Resolve-CaPath $Path (@{HTML='.html';JSON='.json';CSV='.csv'}[$Format])
 if([IO.File]::Exists($full)){throw 'Destination exists.'}
 if($CompareBefore -and $Inventory.Count -ne 1){throw 'Report comparison requires one explicit pair.'}
 $assess=@(if($Baseline){Test-SqlManiakSqlConfigurationCompliance -Inventory $Inventory -Baseline $Baseline -AsOfUtc $AsOfUtc})
 $delta=@(if($CompareBefore){Compare-SqlManiakSqlConfiguration -Before $CompareBefore -After $Inventory[0] -AcrossInstances:$AcrossInstances})
 $rows=@(
  foreach($o in $Inventory){
   [pscustomobject]@{Kind='Identity';Target=$o.Target;Source='Engine';Scope=$o.ServerName;Key=$o.InstanceName;Status=$o.IdentityStatus;Configured='';Effective=$o.Build;Detail="$($o.PhysicalNode) / $($o.CompletedUtc)"}
   foreach($s in $o.Sources){
    [pscustomobject]@{Kind='Coverage';Target=$o.Target;Source=$s.Name;Scope='';Key='';Status=$s.Status;Configured='';Effective='';Detail=$s.Reason}
    foreach($r in $s.Rows){
     $status=if($null -ne $r.Configured -and $null -ne $r.Effective -and $r.Configured -cne $r.Effective){'ConfiguredEffectiveDifferent'}else{'Observed'}
     [pscustomobject]@{Kind='Evidence';Target=$o.Target;Source=$s.Name;Scope=$r.Scope;Key=$r.Key;Status=$status;Configured=$r.Configured;Effective=$r.Effective;Detail='Visible evidence only'}
    }
   }
  }
  foreach($a in $assess){[pscustomobject]@{Kind='Compliance';Target=$a.Target;Source=$a.Source;Scope=$a.Scope;Key="$($a.Key) / $($a.Field)";Status=$a.ComplianceStatus;Configured=($a.AllowedValues -join ' | ');Effective=$a.ObservedValue;Detail="$($a.BaselineId) / $($a.Reason)"}}
  foreach($d in $delta){[pscustomobject]@{Kind='Delta';Target="$($d.BeforeTarget) => $($d.AfterTarget)";Source=$d.Source;Scope=$d.Scope;Key="$($d.Key) / $($d.Field)";Status=$d.Change;Configured=$d.BeforeValue;Effective=$d.AfterValue;Detail=$d.Reason}}
 )
 $notice='Visible evidence only. Evidence columns: configured/effective; Compliance: allowed/observed; Delta: before/after. Baseline applies only to explicit approved rules. No default-policy recommendation or execution authorization.'
 if($Format -eq 'JSON'){$body=ConvertTo-Json -InputObject ([pscustomobject]@{Notice=$notice;ExecutionAuthorized=$false;EvaluatedUtc=$AsOfUtc.ToString('o');Rows=$rows}) -Depth 8}
 elseif($Format -eq 'CSV'){
  $safe=@(foreach($r in $rows){$h=[ordered]@{};foreach($p in $r.PSObject.Properties){$v=[string]$p.Value;if($v -match '^\s*[=+\-@]' -or $v -match '^[\t\r\n]'){$v="'$v"};$h[$p.Name]=$v};[pscustomobject]$h})
  $body=($safe|ConvertTo-Csv -NoTypeInformation) -join [Environment]::NewLine
 }else{
  $b=[Text.StringBuilder]::new()
  [void]$b.Append('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>SQLManiak SQL Server Configuration Audit</title><style>body{font-family:Segoe UI,Arial,sans-serif;background:#edf2f7;color:#15293e;margin:24px}main{background:white;padding:24px}table{border-collapse:collapse;width:100%;font-size:13px}th,td{border:1px solid #d5dfeb;padding:8px;text-align:left;overflow-wrap:anywhere}th{background:#173b59;color:white}tr:nth-child(even){background:#f1f5f9}.bad{color:#a11623;font-weight:bold}.review{color:#805600;font-weight:bold}</style></head><body><main><h1>SQLManiak SQL Server Configuration Audit</h1>')
  [void]$b.Append('<p>'+[Net.WebUtility]::HtmlEncode($notice)+'</p><p>Evaluation UTC: '+$AsOfUtc.ToString('o')+'</p><table><thead><tr>')
  $cols=@($rows[0].PSObject.Properties.Name)
  foreach($c in $cols){[void]$b.Append('<th>'+[Net.WebUtility]::HtmlEncode($c)+'</th>')}
  [void]$b.Append('</tr></thead><tbody>')
  foreach($r in $rows){
   $class=if($r.Status -eq 'NonCompliant'){'bad'}elseif($r.Status -in 'Unknown','Error','Partial','NotComparable','DifferentObservedValue','ConfiguredEffectiveDifferent'){'review'}else{''}
   [void]$b.Append('<tr class="'+$class+'">')
   foreach($c in $cols){[void]$b.Append('<td>'+[Net.WebUtility]::HtmlEncode([string]$r.$c)+'</td>')}
   [void]$b.Append('</tr>')
  }
  [void]$b.Append('</tbody></table></main></body></html>');$body=$b.ToString()
 }
 if($PSCmdlet.ShouldProcess($full,"Create configuration $Format report")){Write-CaFile $full $body ($Format -eq 'CSV')}
}
