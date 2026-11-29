$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Feeds.ps1')
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$form=New-Object Windows.Forms.Form
$form.Text='ClearView - Manage calendars'; $form.Width=740; $form.Height=430; $form.StartPosition='CenterScreen'
$grid=New-Object Windows.Forms.DataGridView
$grid.SetBounds(12,12,700,300); $grid.AllowUserToAddRows=$true; $grid.AllowUserToDeleteRows=$true; $grid.AutoSizeColumnsMode='Fill'
[void]$grid.Columns.Add('Name','Calendar name')
$check=New-Object Windows.Forms.DataGridViewCheckBoxColumn; $check.Name='Enabled'; $check.HeaderText='Enabled'; [void]$grid.Columns.Add($check)
[void]$grid.Columns.Add('Url','Google iCal URL (private)')
$grid.Columns['Name'].FillWeight=25; $grid.Columns['Enabled'].FillWeight=15
foreach($feed in @(Get-Feeds)) { [void]$grid.Rows.Add([string]$feed.Name,[bool]$feed.Enabled,[string]$feed.Url) }
$form.Controls.Add($grid)
function Add-ManagerButton($label,$x,$action) { $b=New-Object Windows.Forms.Button; $b.Text=$label; $b.SetBounds($x,325,160,32); $b.Add_Click($action); $form.Controls.Add($b) }
Add-ManagerButton 'Test selected calendar' 12 {
 try { $grid.EndEdit(); if (!$grid.CurrentRow -or $grid.CurrentRow.IsNewRow) {throw 'Select a calendar'}; $null=Read-Feed ([string]$grid.CurrentRow.Cells['Url'].Value); [void][Windows.Forms.MessageBox]::Show('Connection successful.') } catch {[void][Windows.Forms.MessageBox]::Show('Connection failed. Check the iCal URL and network.')}
}
Add-ManagerButton 'Delete selected' 185 { if ($grid.CurrentRow -and !$grid.CurrentRow.IsNewRow) {$grid.Rows.Remove($grid.CurrentRow)} }
Add-ManagerButton 'Save and sync' 358 {
 try {
  $grid.EndEdit(); $feeds=@(foreach($row in $grid.Rows) { if ($row.IsNewRow) {continue}; $url=([string]$row.Cells['Url'].Value).Trim(); $name=([string]$row.Cells['Name'].Value).Trim(); if (!$url -and !$name) {continue}; if (!(Test-FeedUrl $url)) {throw 'Enter a valid Google iCal URL for every calendar.'}; if (!$name) {$name='Calendar'}; [pscustomobject]@{Name=$name;Enabled=[bool]$row.Cells['Enabled'].Value;Url=$url} })
  $json=ConvertTo-Json -InputObject $feeds -Depth 4
  Write-LocalFile (Join-Path $PSScriptRoot 'Calendars.json') @($json)
   $form.Close()
  & (Join-Path $PSScriptRoot 'Fetch.ps1')
 } catch {[void][Windows.Forms.MessageBox]::Show('Unable to save. Check calendar URLs and folder permissions.')}
}
Add-ManagerButton 'Cancel' 531 {$form.Close()}
[void]$form.ShowDialog()
