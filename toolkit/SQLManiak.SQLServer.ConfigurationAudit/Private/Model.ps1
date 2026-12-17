$script:Sources=@('ServerConfiguration','Databases','TempDB','QueryStore','TraceFlags','Listener','Connection','NetworkRegistry','Services')
$script:Physical=@('Listener','Connection','NetworkRegistry','Services','TempDB')
function ConvertTo-CaTime {
 param($Value)
 if($Value -is [datetimeoffset]){return $Value.ToUniversalTime()}
 if($Value -is [datetime] -and $Value.Kind -ne [DateTimeKind]::Unspecified){return ([datetimeoffset]$Value).ToUniversalTime()}
 if($Value -isnot [string] -or $Value -notmatch '(Z|[+-]\d{2}:\d{2})$'){throw 'Timestamp must have offset.'}
 [datetimeoffset]::Parse($Value,[Globalization.CultureInfo]::InvariantCulture).ToUniversalTime()
}
function Assert-CaText {
 param($Value,[int]$Max=512)
 if($Value -isnot [string] -or [string]::IsNullOrWhiteSpace($Value) -or $Value.Length -gt $Max -or $Value -match '[\x00-\x1f]'){throw 'Invalid evidence text.'}
}
function Assert-CaEndpoint {
 param([string]$Endpoint)
 if($Endpoint -notmatch '^(?:tcp:)?[A-Za-z0-9][A-Za-z0-9_.-]{0,252}(?:\\[A-Za-z0-9_]{1,16}|,\d{1,5})?$'){throw 'Explicit SQL endpoint required.'}
 if($Endpoint -match ',(\d+)$' -and ([int]$Matches[1] -lt 1 -or [int]$Matches[1] -gt 65535)){throw 'Invalid port.'}
}
function New-CaSource {
 param([string]$Name,[string]$Status,[object[]]$Rows=@(),[string]$Reason='')
 [pscustomobject]@{Name=$Name;Status=$Status;Reason=$Reason;Rows=$Rows}
}
function Get-CaRowKey($r){$r.Scope+[char]31+$r.Key}
function Assert-CaObservation {
 param($o)
 if($o.SchemaVersion -ne 1 -or $o.Sources -isnot [array] -or $o.Sources.Count -ne $script:Sources.Count -or $o.IdentityStatus -notin 'Observed','Unknown'){throw 'Invalid observation.'}
 Assert-CaEndpoint $o.Target
 if($o.IdentityStatus -eq 'Observed'){Assert-CaText $o.ServerName;Assert-CaText $o.PhysicalNode;Assert-CaText $o.InstanceName;Assert-CaText $o.Build}
 $start=ConvertTo-CaTime $o.StartedUtc;$end=ConvertTo-CaTime $o.CompletedUtc
 if($end -lt $start){throw 'Invalid interval.'}
 $names=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($s in $o.Sources){
  if($s.Name -notin $script:Sources -or -not $names.Add($s.Name) -or $s.Status -notin 'Observed','Partial','Error','Unknown','NotRequested' -or $s.Rows -isnot [array] -or $s.Rows.Count -gt 10000){throw 'Invalid source.'}
  if($s.Status -eq 'Observed' -and ($s.Rows.Count -eq 0 -or $o.IdentityStatus -ne 'Observed')){throw 'Observed source requires identity and rows.'}
  if($s.Status -notin 'Observed','Partial' -and $s.Rows.Count){throw 'Unavailable source has records.'}
  $keys=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
  foreach($r in $s.Rows){
   Assert-CaText $r.Scope;Assert-CaText $r.Key
   if(-not $keys.Add((Get-CaRowKey $r))){throw 'Duplicate exact key.'}
   foreach($v in @($r.Configured,$r.Effective)){if($null -ne $v){Assert-CaText $v 2048}}
   if($null -eq $r.Configured -and $null -eq $r.Effective){throw 'No positive value.'}
  }
 }
}
function New-SqlManiakSqlConfigurationObservation {
 [CmdletBinding()]
 param([Parameter(Mandatory)][string]$Target,[Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Sources,
 [string]$ServerName,[string]$PhysicalNode,[string]$InstanceName,[string]$Build,
 [datetimeoffset]$StartedUtc=[datetimeoffset]::UtcNow,[datetimeoffset]$CompletedUtc=[datetimeoffset]::UtcNow)
 if(@($Sources|Where-Object Name -notin $script:Sources).Count){throw 'Unknown source.'}
 $all=@(foreach($name in $script:Sources){
  $m=@($Sources|Where-Object Name -eq $name)
  if($m.Count -gt 1){throw 'Duplicate source.'}
  if($m.Count){$m[0]}else{New-CaSource -Name $name -Status NotRequested}
 })
 $o=[pscustomobject]@{SchemaVersion=1;Target=$Target;ServerName=$ServerName;PhysicalNode=$PhysicalNode;InstanceName=$InstanceName;Build=$Build;IdentityStatus=$(if($ServerName -and $PhysicalNode -and $InstanceName -and $Build){'Observed'}else{'Unknown'});StartedUtc=$StartedUtc.ToString('o');CompletedUtc=$CompletedUtc.ToString('o');Sources=$all;Coverage='VisibleEvidenceOnly';ExecutionAuthorized=$false}
 Assert-CaObservation $o
 $o
}
function Test-CaFresh($o,[datetimeoffset]$AsOf,[int]$Age){
 $start=ConvertTo-CaTime $o.StartedUtc;$end=ConvertTo-CaTime $o.CompletedUtc
 $o.IdentityStatus -eq 'Observed' -and $end -le $AsOf -and $start -ge $AsOf.AddMinutes(-$Age) -and ($end-$start).TotalMinutes -le 30
}
function Assert-CaBaseline($b){
 if($b.SchemaVersion -ne 1 -or $b.Rules -isnot [array] -or $b.Rules.Count -lt 1 -or $b.Rules.Count -gt 10000){throw 'Invalid baseline.'}
 Assert-CaText $b.BaselineId;Assert-CaText $b.ApprovedBy
 if((ConvertTo-CaTime $b.ValidFromUtc) -ge (ConvertTo-CaTime $b.ValidUntilUtc)){throw 'Invalid baseline window.'}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
 foreach($r in $b.Rules){
  Assert-CaEndpoint $r.Target;Assert-CaText $r.ServerName;Assert-CaText $r.InstanceName;Assert-CaText $r.Scope;Assert-CaText $r.Key
  if($r.Source -notin $script:Sources -or $r.Field -notin 'Configured','Effective' -or $r.AllowedValues -isnot [array] -or $r.AllowedValues.Count -eq 0){throw 'Invalid rule.'}
  if($r.Source -in $script:Physical){Assert-CaText $r.PhysicalNode}
  foreach($v in $r.AllowedValues){Assert-CaText $v 2048}
  $id=@($r.Target.ToUpperInvariant(),$r.Source.ToUpperInvariant(),$r.Scope,$r.Key,$r.Field.ToUpperInvariant()) -join [char]31
  if(-not $seen.Add($id)){throw 'Duplicate rule.'}
 }
}
function Test-SqlManiakSqlConfigurationCompliance {
 [CmdletBinding()]
 param([Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Inventory,[Parameter(Mandatory)][psobject]$Baseline,
 [datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow,[ValidateRange(1,1440)][int]$MaxAgeMinutes=60)
 Assert-CaBaseline $Baseline
 foreach($o in $Inventory){Assert-CaObservation $o}
 $valid=$AsOfUtc -ge (ConvertTo-CaTime $Baseline.ValidFromUtc) -and $AsOfUtc -lt (ConvertTo-CaTime $Baseline.ValidUntilUtc)
 foreach($r in $Baseline.Rules){
  $status='Unknown';$reason='NoUniqueFreshIdentity';$value=$null
  $m=@($Inventory|Where-Object Target -eq $r.Target)
  if(-not $valid){$reason='BaselineNotValid'}
  elseif($m.Count -eq 1 -and (Test-CaFresh $m[0] $AsOfUtc $MaxAgeMinutes) -and $m[0].ServerName -ieq $r.ServerName -and $m[0].InstanceName -ieq $r.InstanceName -and ($r.Source -notin $script:Physical -or $m[0].PhysicalNode -ieq $r.PhysicalNode)){
   $s=@($m[0].Sources|Where-Object Name -eq $r.Source)[0];$reason='IncompleteOrMissingSource'
   if($s.Status -eq 'Observed'){
    $row=@($s.Rows|Where-Object {$_.Scope -ceq $r.Scope -and $_.Key -ceq $r.Key});$reason='ValueNotObserved'
    if($row.Count -eq 1){$value=$row[0].($r.Field);if($null -ne $value){if($value -cin $r.AllowedValues){$status='Compliant';$reason='ExactAllowedValue'}else{$status='NonCompliant';$reason='ValueOutsideAllowlist'}}}
   }
  }
  [pscustomobject]@{Target=$r.Target;Source=$r.Source;Scope=$r.Scope;Key=$r.Key;Field=$r.Field;ObservedValue=$value;AllowedValues=$r.AllowedValues;BaselineId=$Baseline.BaselineId;ComplianceStatus=$status;Reason=$reason;ExecutionAuthorized=$false}
 }
}
function Compare-SqlManiakSqlConfiguration {
 [CmdletBinding()]
 param([Parameter(Mandatory)][psobject]$Before,[Parameter(Mandatory)][psobject]$After,[switch]$AcrossInstances,[ValidateRange(1,168)][int]$MaxIntervalHours=48)
 Assert-CaObservation $Before;Assert-CaObservation $After
 $bs=ConvertTo-CaTime $Before.StartedUtc;$be=ConvertTo-CaTime $Before.CompletedUtc;$as=ConvertTo-CaTime $After.StartedUtc;$ae=ConvertTo-CaTime $After.CompletedUtc
 $valid=$Before.IdentityStatus -eq 'Observed' -and $After.IdentityStatus -eq 'Observed' -and ($be-$bs).TotalMinutes -le 30 -and ($ae-$as).TotalMinutes -le 30
 if($AcrossInstances){$valid=$valid -and $Before.Target -ine $After.Target -and [math]::Abs(($ae-$be).TotalHours) -le $MaxIntervalHours}
 else{$valid=$valid -and $Before.Target -ieq $After.Target -and $Before.ServerName -ieq $After.ServerName -and $Before.InstanceName -ieq $After.InstanceName -and $be -le $as -and ($ae-$bs).TotalHours -le $MaxIntervalHours}
 foreach($name in $script:Sources){
  $a=@($Before.Sources|Where-Object Name -eq $name)[0];$b=@($After.Sources|Where-Object Name -eq $name)[0]
  $reason=if(-not $valid){'IdentityOrTimeMismatch'}elseif($name -in $script:Physical -and ($AcrossInstances -or $Before.PhysicalNode -ine $After.PhysicalNode)){'PhysicalScopeNotComparable'}elseif($a.Status -ne 'Observed' -or $b.Status -ne 'Observed'){'IncompleteSource'}else{''}
  if($reason){[pscustomobject]@{BeforeTarget=$Before.Target;AfterTarget=$After.Target;Source=$name;Scope='';Key='';Field='';BeforeValue=$null;AfterValue=$null;Change='NotComparable';Reason=$reason;ExecutionAuthorized=$false};continue}
  $map=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
  foreach($r in @($a.Rows)+@($b.Rows)){$map[(Get-CaRowKey $r)]=$r}
  $am=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal);$bm=[Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
  foreach($r in $a.Rows){$am.Add((Get-CaRowKey $r),$r)};foreach($r in $b.Rows){$bm.Add((Get-CaRowKey $r),$r)}
  foreach($key in $map.Keys){
   foreach($f in 'Configured','Effective'){
    $x=if($am.ContainsKey($key)){$am[$key].$f}else{$null};$y=if($bm.ContainsKey($key)){$bm[$key].$f}else{$null}
    if($null -eq $x -and $null -eq $y){continue}
    $change=if($null -eq $x -or $null -eq $y){'NotComparable'}elseif($x -ceq $y){'SameObservedValue'}else{'DifferentObservedValue'}
    [pscustomobject]@{BeforeTarget=$Before.Target;AfterTarget=$After.Target;Source=$name;Scope=$map[$key].Scope;Key=$map[$key].Key;Field=$f;BeforeValue=$x;AfterValue=$y;Change=$change;Reason=$(if($change -eq 'NotComparable'){'MissingVisibleValue'}else{'ObservedValuesOnly'});ExecutionAuthorized=$false}
   }
  }
 }
}
