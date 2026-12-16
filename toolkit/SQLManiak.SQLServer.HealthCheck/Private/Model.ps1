$script:Sections=@('Engine','Connectivity','Databases','Services','Jobs','Backups','Storage','AG','Configuration','WSFC','SSAS','SPN','ErrorLog','DNS')
$script:Manual=@('WSFC','SSAS','SPN','ErrorLog','DNS')
$script:Stable=@('Databases','Services','Jobs','AG','Configuration')
function ConvertTo-HcTime {
 param($Value)
 if ($Value -is [datetimeoffset]) {return $Value.ToUniversalTime()}
 if ($Value -is [datetime] -and $Value.Kind -ne [DateTimeKind]::Unspecified) {return ([datetimeoffset]$Value).ToUniversalTime()}
 if ($Value -isnot [string] -or $Value -notmatch '(Z|[+-]\d{2}:\d{2})$') {throw 'Timestamp must have offset.'}
 [datetimeoffset]::Parse($Value,[Globalization.CultureInfo]::InvariantCulture).ToUniversalTime()
}
function Assert-HcEndpoint {
 param([string]$Endpoint)
 if ($Endpoint -notmatch '^(?:tcp:)?[A-Za-z0-9][A-Za-z0-9_.-]{0,252}(?:\\[A-Za-z0-9_]{1,16}|,\d{1,5})?$') {throw 'Explicit SQL endpoint required.'}
 if ($Endpoint -match ',(\d+)$' -and ([int]$Matches[1] -lt 1 -or [int]$Matches[1] -gt 65535)) {throw 'Invalid port.'}
}
function Assert-HcText {
 param($Value,[int]$Max=512)
 if ($Value -isnot [string] -or [string]::IsNullOrWhiteSpace($Value) -or $Value.Length -gt $Max -or $Value -match '[\x00-\x1f]') {throw 'Invalid evidence text.'}
}
function New-HcSection {
 param([string]$Name,[string]$Status,[object[]]$Rows=@(),[string]$Reason='')
 [pscustomobject]@{Name=$Name;Status=$Status;Reason=$Reason;Rows=$Rows}
}
function Assert-HcObservation {
 param($Observation)
 if ($Observation.SchemaVersion -ne 1 -or $Observation.Stage -notin 'Before','After' -or $Observation.Sections -isnot [array] -or $Observation.Sections.Count -ne $script:Sections.Count) {throw 'Invalid observation.'}
 Assert-HcEndpoint $Observation.Target
 Assert-HcText $Observation.RunId 128
 if ($Observation.IdentityStatus -notin 'Observed','Unknown') {throw 'Invalid identity status.'}
 if ($Observation.IdentityStatus -eq 'Observed') {Assert-HcText $Observation.ServerName;Assert-HcText $Observation.PhysicalNode;Assert-HcText $Observation.InstanceName}
 $start=ConvertTo-HcTime $Observation.StartedUtc;$end=ConvertTo-HcTime $Observation.CompletedUtc
 if ($end -lt $start) {throw 'Invalid observation interval.'}
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach ($s in $Observation.Sections) {
  if ($s.Name -notin $script:Sections -or -not $seen.Add($s.Name) -or $s.Status -notin 'Observed','Partial','Error','NotRequested','Unknown','ManualReview' -or $s.Rows -isnot [array] -or $s.Rows.Count -gt 10000) {throw 'Invalid source envelope.'}
  if ($s.Status -eq 'Observed' -and $s.Rows.Count -eq 0) {throw 'Empty source cannot be observed.'}
  if ($s.Status -notin 'Observed','Partial','ManualReview' -and $s.Rows.Count -gt 0) {throw 'Unavailable source has records.'}
  if ($s.Name -in $script:Manual -and $s.Status -notin 'ManualReview','NotRequested','Unknown') {throw 'External evidence is manual review only.'}
  $keys=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
  foreach ($r in $s.Rows) {
   Assert-HcText $r.Key;Assert-HcText $r.Value 2048
   if (-not $keys.Add($r.Key) -or $r.Signal -notin 'OK','Problem','Warning','Info','Unknown') {throw 'Invalid or duplicate evidence row.'}
   if ($s.Status -eq 'ManualReview' -and $r.Signal -ne 'Info') {throw 'Manual evidence cannot assert health.'}
  }
 }
}
function New-SqlManiakSqlHealthObservation {
 [CmdletBinding()]
 param([Parameter(Mandatory)][string]$Target,[Parameter(Mandatory)][string]$RunId,[Parameter(Mandatory)][ValidateSet('Before','After')][string]$Stage,
 [Parameter(Mandatory)][AllowEmptyCollection()][object[]]$Sections,[string]$ServerName,[string]$PhysicalNode,[string]$InstanceName,
 [datetimeoffset]$StartedUtc=[datetimeoffset]::UtcNow,[datetimeoffset]$CompletedUtc=[datetimeoffset]::UtcNow)
 $all=@(foreach($name in $script:Sections){
  $m=@($Sections | Where-Object Name -eq $name)
  if($m.Count -gt 1){throw 'Duplicate source.'}
  if($m.Count -eq 1){$m[0]} else {New-HcSection -Name $name -Status NotRequested}
 })
 if (@($Sections | Where-Object Name -notin $script:Sections).Count -gt 0){throw 'Unknown source.'}
 $o=[pscustomobject]@{SchemaVersion=1;Target=$Target;RunId=$RunId;Stage=$Stage;ServerName=$ServerName;PhysicalNode=$PhysicalNode;InstanceName=$InstanceName;IdentityStatus=$(if($ServerName -and $PhysicalNode -and $InstanceName){'Observed'}else{'Unknown'});StartedUtc=$StartedUtc.ToString('o');CompletedUtc=$CompletedUtc.ToString('o');Sections=$all;Coverage='VisibleEvidenceOnly';ExecutionAuthorized=$false}
 Assert-HcObservation $o
 $o
}
function Test-SqlManiakSqlHealth {
 [CmdletBinding()]
 param([Parameter(Mandatory)][object[]]$Inventory,[datetimeoffset]$AsOfUtc=[datetimeoffset]::UtcNow,
 [ValidateRange(1,1440)][int]$MaxAgeMinutes=60,[ValidateRange(1,120)][int]$MaxSpanMinutes=15)
 $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
 foreach($o in $Inventory){
  Assert-HcObservation $o
  if(-not $seen.Add($o.Target)){throw 'Duplicate target.'}
  $start=ConvertTo-HcTime $o.StartedUtc;$end=ConvertTo-HcTime $o.CompletedUtc
  $fresh=$end -le $AsOfUtc -and $start -ge $AsOfUtc.AddMinutes(-$MaxAgeMinutes) -and ($end-$start).TotalMinutes -le $MaxSpanMinutes
  foreach($s in $o.Sections){
   $status='Unknown';$reason='IncompleteEvidence'
   if(-not $fresh){$reason='StaleFutureOrLongCollection'}
   elseif($o.IdentityStatus -ne 'Observed'){$reason='IdentityUnconfirmed'}
   elseif($s.Status -eq 'ManualReview'){$status='Review';$reason='ManualEvidenceOnly'}
   elseif($s.Status -in 'Observed','Partial'){
    $signals=@($s.Rows | ForEach-Object Signal)
    if('Problem' -in $signals){$status='Finding';$reason='PositiveProblemEvidence'}
    elseif($s.Status -eq 'Partial' -or 'Unknown' -in $signals){$reason='PartialOrUnknownEvidence'}
    elseif('Warning' -in $signals){$status='Review';$reason='PositiveWarningEvidence'}
    else{$status='NoFindingInVisibleRows';$reason='NotHealthCertification'}
   }
   [pscustomobject]@{Target=$o.Target;Stage=$o.Stage;Section=$s.Name;Assessment=$status;Reason=$reason;SourceStatus=$s.Status;ExecutionAuthorized=$false}
  }
 }
}
function Compare-SqlManiakSqlHealth {
 [CmdletBinding()]
 param([Parameter(Mandatory)][object[]]$Before,[Parameter(Mandatory)][object[]]$After,[ValidateRange(1,168)][int]$MaxIntervalHours=48,[ValidateRange(1,120)][int]$MaxSpanMinutes=15)
 foreach($set in @([pscustomobject]@{Rows=$Before;Stage='Before'},[pscustomobject]@{Rows=$After;Stage='After'})){
  $seen=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
  foreach($o in $set.Rows){Assert-HcObservation $o;if($o.Stage -ne $set.Stage -or -not $seen.Add($o.Target)){throw 'Invalid stage or duplicate target.'}}
 }
 foreach($target in @(@($Before.Target)+@($After.Target)|Sort-Object -Unique)){
  $a=@($Before|Where-Object Target -eq $target);$b=@($After|Where-Object Target -eq $target)
  $same=$false
  if($a.Count -eq 1 -and $b.Count -eq 1){
   $as=ConvertTo-HcTime $a[0].StartedUtc;$ae=ConvertTo-HcTime $a[0].CompletedUtc;$bs=ConvertTo-HcTime $b[0].StartedUtc;$be=ConvertTo-HcTime $b[0].CompletedUtc
   $same=$a[0].IdentityStatus -eq 'Observed' -and $b[0].IdentityStatus -eq 'Observed' -and $a[0].RunId -ceq $b[0].RunId -and $a[0].ServerName -ieq $b[0].ServerName -and $a[0].InstanceName -ieq $b[0].InstanceName -and $ae -le $bs -and ($be-$as).TotalHours -le $MaxIntervalHours -and ($ae-$as).TotalMinutes -le $MaxSpanMinutes -and ($be-$bs).TotalMinutes -le $MaxSpanMinutes
  }
  foreach($name in $script:Sections){
   $base=[ordered]@{Target=$target;Section=$name;Key='';BeforeValue='';AfterValue='';Change='NotComparable';Reason='MissingIdentityScopeOrTime';ExecutionAuthorized=$false}
   if(-not $same){[pscustomobject]$base;continue}
   $x=@($a[0].Sections|Where-Object Name -eq $name)[0];$y=@($b[0].Sections|Where-Object Name -eq $name)[0]
   if($x.Status -ne 'Observed' -or $y.Status -ne 'Observed'){$base.Reason='IncompleteSource';[pscustomobject]$base;continue}
   if($a[0].PhysicalNode -ine $b[0].PhysicalNode -and $name -in 'Storage','Services'){$base.Reason='PhysicalNodeChanged';[pscustomobject]$base;continue}
   foreach($key in @(@($x.Rows.Key)+@($y.Rows.Key)|Sort-Object -Unique)){
    $r1=@($x.Rows|Where-Object Key -eq $key);$r2=@($y.Rows|Where-Object Key -eq $key)
    $row=[ordered]@{};foreach($p in $base.Keys){$row[$p]=$base[$p]};$row.Key=$key
    if($r1.Count -eq 1){$row.BeforeValue=$r1[0].Value};if($r2.Count -eq 1){$row.AfterValue=$r2[0].Value}
    if($r1.Count -ne 1 -or $r2.Count -ne 1){$row.Reason='VisibleKeyMissingOrNew'}
    elseif('Unknown' -in @($r1[0].Signal,$r2[0].Signal)){$row.Reason='UnknownRow'}
    elseif($r2[0].Signal -eq 'Problem' -and $r1[0].Signal -ne 'Problem'){$row.Change='NewFinding';$row.Reason='PositiveProblemAfter'}
    elseif($r2[0].Signal -eq 'Problem'){$row.Change='FindingPersists';$row.Reason='PositiveProblemAfter'}
    elseif($r1[0].Signal -eq 'Problem'){$row.Change='FindingNotReobserved';$row.Reason='ReviewRequired'}
    elseif($r1[0].Signal -ne $r2[0].Signal -or $r1[0].Value -cne $r2[0].Value){$row.Change=if($name -in $script:Stable){'StateChangedReview'}else{'ObservedDifference'};$row.Reason='NotProofOfCause'}
    else{$row.Change='SameObservedValue';$row.Reason='VisibleRowsOnly'}
    [pscustomobject]$row
   }
  }
 }
}
