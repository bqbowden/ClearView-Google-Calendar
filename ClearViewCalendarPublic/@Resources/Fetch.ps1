$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Feeds.ps1')
$out=Join-Path $PSScriptRoot 'Events.tsv'
function Parse-Feed($raw) {
 $raw=$raw -replace '\r?\n[ \t]',''
 $rows=New-Object 'System.Collections.Generic.List[object]'
 function DateValue($line) {
  $parts=$line -split ':',2; $v=$parts[1]; $culture=[Globalization.CultureInfo]::InvariantCulture
  if ($v -match '^\d{8}$') { return [datetime]::ParseExact($v,'yyyyMMdd',$culture) }
  if ($v.EndsWith('Z')) { return [datetime]::ParseExact($v,"yyyyMMdd'T'HHmmss'Z'",$culture,[Globalization.DateTimeStyles]::AssumeUniversal) }
  $d=[datetime]::ParseExact($v,"yyyyMMdd'T'HHmmss",$culture)
  if ($parts[0] -match 'TZID=([^;:]+)') { $tz=$Matches[1].Trim('"'); $map=@{'America/Chicago'='Central Standard Time';'America/New_York'='Eastern Standard Time';'America/Denver'='Mountain Standard Time';'America/Los_Angeles'='Pacific Standard Time';'Etc/UTC'='UTC'}; if ($map.ContainsKey($tz)) {$tz=$map[$tz]}; $d=[TimeZoneInfo]::ConvertTime($d,[TimeZoneInfo]::FindSystemTimeZoneById($tz),[TimeZoneInfo]::Local) }
  return $d
 }
 $limited=$false
 foreach($block in [regex]::Matches($raw,'(?s)BEGIN:VEVENT\r?\n(.*?)\r?\nEND:VEVENT')) {
  $lines=$block.Groups[1].Value -split '\r?\n'
  if ($lines -contains 'STATUS:CANCELLED') {continue}
  $start=$lines | Where-Object {$_ -match '^DTSTART[;:]'} | Select-Object -First 1
  if (!$start) {continue}
  if ($lines -match '^(RRULE|RDATE|EXDATE)[;:]') {$limited=$true}
  try {$d=DateValue $start} catch {$limited=$true; continue}
  $all=$start -match ':\d{8}$'; $title=$lines | Where-Object {$_ -match '^SUMMARY[;:]'} | Select-Object -First 1
  if ($title) {$title=($title -split ':',2)[1] -replace '\\[nN]',' ' -replace '\\([,;\\])','$1' -replace '[\t\r\n]',' '} else {$title='Appointment'}
  $time=if($all){'All day'}else{$d.ToString('HH:mm')}
  $endDay=$d.Date
  $endTime=$time
  $end=$lines | Where-Object {$_ -match '^DTEND[;:]'} | Select-Object -First 1
  if ($end) {
   try {
    $finish=DateValue $end
    if ($finish -gt $d) {
     $endDay=$finish.AddTicks(-1).Date
     if (!$all) { $endTime=if ($finish.Date -gt $endDay) {'24:00'} else {$finish.ToString('HH:mm')} }
    }
   } catch { $limited=$true }
  }
  $rows.Add([pscustomobject]@{EndDay=$endDay.ToString('yyyy-MM-dd');EndTime=$endTime;Day=$d.ToString('yyyy-MM-dd');Time=$time;Title=$title;Sort=$d})
 }
 [pscustomobject]@{Rows=@($rows | ForEach-Object {"$($_.Day)`t$($_.Time)`t$($_.EndDay)`t$($_.EndTime)`t$($_.Title)"});Limited=$limited}
}
$feeds=@(Get-Feeds | Where-Object {$_.Enabled})
$cache=Join-Path $PSScriptRoot 'FeedCache'
[void][IO.Directory]::CreateDirectory($cache)
$allRows=@(); $failed=0; $limited=$false; $ok=0
foreach($feed in $feeds) {
 $sha=[Security.Cryptography.SHA256]::Create()
 try {$id=[BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes([string]$feed.Url))).Replace('-','')} finally {$sha.Dispose()}
 $file=Join-Path $cache ($id+'.tsv')
 try {
  $parsed=Parse-Feed (Read-Feed $feed.Url)
  Write-LocalFile $file (@([string]$parsed.Limited)+@($parsed.Rows))
  $ok++
 } catch {
    $failed++
    Write-Host "Calendar synchronization failed."
    Write-Host "Error type:" $_.Exception.GetType().FullName
    Write-Host "Error ID:" $_.FullyQualifiedErrorId
    Write-Host "Script line:" $_.InvocationInfo.ScriptLineNumber
}
 if (Test-Path -LiteralPath $file) {
  $cached=@(Get-Content -LiteralPath $file -Encoding UTF8)
  if ($cached.Count -gt 0) { $limited=$limited -or ($cached[0] -eq 'True'); $allRows+=@($cached | Select-Object -Skip 1) }
 }
}
if (!$feeds.Count) {$status='No enabled calendars'} elseif ($failed) {$status="Sync: $ok/$($feeds.Count) OK; $failed failed (cached if available)"} else {$status='Synced - '+(Get-Date -Format 'h:mm tt')}
if ($limited) {$status+=' | recurring limited'}
if ($ok) {Write-LocalFile (Join-Path $PSScriptRoot 'LastSync.txt') @((Get-Date -Format 'h:mm tt'))}
Write-LocalFile $out (@($status)+@($allRows | Sort-Object -Unique))
