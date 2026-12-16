function Resolve-HcPath {
 param([string]$Path,[string]$Extension)
 if(-not [IO.Path]::IsPathFullyQualified($Path) -or $Path.StartsWith('\\') -or $Path.StartsWith('//') -or [IO.Path]::GetExtension($Path) -ine $Extension -or ($IsWindows -and $Path.Substring(2).Contains(':'))){throw 'Absolute local path with expected extension required.'}
 $full=[IO.Path]::GetFullPath($Path)
 $parent=[IO.DirectoryInfo]::new([IO.Path]::GetDirectoryName($full))
 if(-not $parent.Exists){throw 'Parent directory must exist.'}
 while($null -ne $parent){if($parent.Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Reparse paths are not supported.'};$parent=$parent.Parent}
 $full
}
function Get-HcHash {
 param([string]$Text)
 [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($Text)))
}
function Write-HcFile {
 param([string]$Path,[string]$Text,[bool]$Bom=$false)
 $encoding=[Text.UTF8Encoding]::new($Bom)
 $bytes=$encoding.GetBytes($Text);$prefix=$encoding.GetPreamble()
 if($bytes.Length -gt 64MB){throw 'Artifact too large.'}
 $stream=[IO.File]::Open($Path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
 try{if($prefix.Length){$stream.Write($prefix,0,$prefix.Length)};$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}
 Get-Item -LiteralPath $Path
}
function ConvertFrom-HcJson {
 param([string]$Text)
 $p=@{InputObject=$Text;Depth=30;ErrorAction='Stop'}
 if((Get-Command ConvertFrom-Json).Parameters.ContainsKey('DateKind')){$p.DateKind='String'}
 ConvertFrom-Json @p
}
function Assert-HcInventory {
 param([object[]]$Inventory)
 if($Inventory.Count -lt 1 -or $Inventory.Count -gt 64){throw 'Invalid inventory count.'}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($o in $Inventory){Assert-HcObservation $o;if(-not $seen.Add($o.Target)){throw 'Duplicate target.'}}
}
function Export-SqlManiakSqlHealthSnapshot {
 [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
 param([Parameter(Mandatory)][object[]]$Inventory,[Parameter(Mandatory)][string]$Path)
 Assert-HcInventory $Inventory
 $full=Resolve-HcPath $Path '.json'
 if([IO.File]::Exists($full)){throw 'Destination exists.'}
 $payload=ConvertTo-Json -InputObject ([pscustomobject]@{Version=1;Inventory=$Inventory}) -Depth 20 -Compress -WarningAction Stop
 $text=ConvertTo-Json -InputObject ([pscustomobject]@{Format='SQLManiak.SQLServer.HealthCheck.Snapshot';Version=1;Sha256=(Get-HcHash $payload);Payload=$payload}) -Compress
 if($PSCmdlet.ShouldProcess($full,'Create health evidence snapshot')){Write-HcFile $full $text}
}
function Import-SqlManiakSqlHealthSnapshot {
 [CmdletBinding()]
 param([Parameter(Mandatory)][string]$Path)
 $full=Resolve-HcPath $Path '.json'
 $file=Get-Item -LiteralPath $full -ErrorAction Stop
 if($file.Length -le 0 -or $file.Length -gt 64MB -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Invalid snapshot file.'}
 $stream=[IO.File]::Open($full,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
 try{
  if($stream.Length -gt 64MB){throw 'Invalid snapshot size.'}
  $reader=[IO.StreamReader]::new($stream,[Text.UTF8Encoding]::new($false,$true),$false)
  try{$e=ConvertFrom-HcJson ($reader.ReadToEnd())}finally{$reader.Dispose()}
 }finally{$stream.Dispose()}
 if($e.Format -cne 'SQLManiak.SQLServer.HealthCheck.Snapshot' -or $e.Version -ne 1 -or $e.Payload -isnot [string] -or $e.Sha256 -cne (Get-HcHash $e.Payload)){throw 'Snapshot format or checksum invalid.'}
 $p=ConvertFrom-HcJson $e.Payload
 if($p.Version -ne 1 -or $p.Inventory -isnot [array]){throw 'Invalid payload.'}
 Assert-HcInventory $p.Inventory
 $p
}
function Export-SqlManiakSqlHealthReport {
 [CmdletBinding(SupportsShouldProcess,ConfirmImpact='Low')]
 param([Parameter(Mandatory)][object[]]$Inventory,[Parameter(Mandatory)][string]$Path,[ValidateSet('HTML','JSON','CSV')][string]$Format='HTML',
 [object[]]$Before=@(),[datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow)
 Assert-HcInventory $Inventory
 $full=Resolve-HcPath $Path (@{HTML='.html';JSON='.json';CSV='.csv'}[$Format])
 if([IO.File]::Exists($full)){throw 'Destination exists.'}
 $assess=@(Test-SqlManiakSqlHealth -Inventory $Inventory -AsOfUtc $AsOfUtc)
 $delta=@(if($Before.Count){Compare-SqlManiakSqlHealth -Before $Before -After $Inventory})
 $rows=@(
  foreach($a in $assess){[pscustomobject]@{Kind='Assessment';Target=$a.Target;Section=$a.Section;Key='';Status=$a.Assessment;Value=$a.SourceStatus;Reason=$a.Reason}}
  foreach($o in $Inventory){
   [pscustomobject]@{Kind='Identity';Target=$o.Target;Section='Engine';Key=$o.ServerName;Status=$o.IdentityStatus;Value="$($o.PhysicalNode) / $($o.InstanceName)";Reason="$($o.Stage) / $($o.CompletedUtc)"}
   foreach($s in $o.Sections){foreach($r in $s.Rows){[pscustomobject]@{Kind='Evidence';Target=$o.Target;Section=$s.Name;Key=$r.Key;Status=$r.Signal;Value=$r.Value;Reason=$s.Reason}}}
  }
  foreach($d in $delta){[pscustomobject]@{Kind='Delta';Target=$d.Target;Section=$d.Section;Key=$d.Key;Status=$d.Change;Value="$($d.BeforeValue) => $($d.AfterValue)";Reason=$d.Reason}}
 )
 $notice='Read-only visible evidence; no health certification, restore proof or maintenance authorization. Missing sources and manual reviews remain unresolved.'
 if($Format -eq 'JSON'){$body=ConvertTo-Json -InputObject ([pscustomobject]@{Notice=$notice;ExecutionAuthorized=$false;EvaluatedUtc=$AsOfUtc.ToString('o');Rows=$rows}) -Depth 8}
 elseif($Format -eq 'CSV'){
  $safe=@(foreach($r in $rows){$h=[ordered]@{};foreach($p in $r.PSObject.Properties){$v=[string]$p.Value;if($v -match '^\s*[=+\-@]' -or $v -match '^[\t\r\n]'){$v="'$v"};$h[$p.Name]=$v};[pscustomobject]$h})
  $body=($safe|ConvertTo-Csv -NoTypeInformation) -join [Environment]::NewLine
 }else{
  $b=[Text.StringBuilder]::new()
  [void]$b.Append('<!doctype html><html lang="en"><head><meta charset="utf-8"><title>SQLManiak SQL Server Health Check</title><style>body{font-family:Segoe UI,Arial,sans-serif;background:#edf2f7;color:#15293e;margin:24px}main{background:white;padding:24px}table{border-collapse:collapse;width:100%;font-size:13px}th,td{border:1px solid #d5dfeb;padding:8px;text-align:left;overflow-wrap:anywhere}th{background:#173b59;color:white}tr:nth-child(even){background:#f1f5f9}.bad{color:#a11623;font-weight:bold}.review{color:#805600;font-weight:bold}</style></head><body><main><h1>SQLManiak SQL Server Health Check</h1>')
  [void]$b.Append('<p>'+[Net.WebUtility]::HtmlEncode($notice)+'</p><p>Evaluation UTC: '+$AsOfUtc.ToString('o')+'</p><table><thead><tr>')
  $cols=@($rows[0].PSObject.Properties.Name)
  foreach($c in $cols){[void]$b.Append('<th>'+[Net.WebUtility]::HtmlEncode($c)+'</th>')}
  [void]$b.Append('</tr></thead><tbody>')
  foreach($r in $rows){
   $class=if($r.Status -in 'Finding','NewFinding','FindingPersists','Problem'){'bad'}elseif($r.Status -in 'Unknown','Review','Warning','NotComparable','StateChangedReview'){'review'}else{''}
   [void]$b.Append('<tr class="'+$class+'">')
   foreach($c in $cols){[void]$b.Append('<td>'+[Net.WebUtility]::HtmlEncode([string]$r.$c)+'</td>')}
   [void]$b.Append('</tr>')
  }
  [void]$b.Append('</tbody></table></main></body></html>');$body=$b.ToString()
 }
 if($PSCmdlet.ShouldProcess($full,"Create health $Format report")){Write-HcFile $full $body ($Format -eq 'CSV')}
}
