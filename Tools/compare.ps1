param([string]$Device,[string]$Adb="adb",[string]$Label="draft")
$ErrorActionPreference="Stop"
$devices=@(& $Adb devices | ForEach-Object { if ($_ -match '^(\S+)\s+device$') { $Matches[1] } })
if (!$Device -and $devices.Count -eq 1) { $Device=$devices[0] }
if (!$Device -or $Device -notin $devices) { throw "Choose one connected test device using -Device. Run adb devices locally." }
if ($Label -notmatch '^[A-Za-z0-9_-]+$') { throw "Use a simple scenario name." }
$pkg='com.slesdrafts.slengine'
$version=& $Adb -s $Device shell dumpsys package $pkg | Select-String 'versionName=1\.1\.113$'
if (!$version) { throw "Expected Slengine 1.1.113." }
& $Adb -s $Device shell am start -n "$pkg/.MainActivity" | Out-Null
Read-Host "Open the test scenario in Slengine, then press Enter"
# Obtain UI nodes only, never a device screenshot. Discard other packages and free text.
$focus=(& $Adb -s $Device shell dumpsys window | Select-String 'mCurrentFocus=' | Select-Object -First 1)
if ("$focus" -notmatch 'com\.slesdrafts\.slengine/') { throw "Slengine must be foreground." }
$xml=(& $Adb -s $Device exec-out uiautomator dump /dev/tty) -join ''
if ($xml -notmatch '(<hierarchy.*</hierarchy>)') { throw "No UI hierarchy available." }
[xml]$doc=$Matches[1]
$doc.SelectNodes("//node[@package='$pkg']") | ForEach-Object {
 [pscustomobject]@{Class=$_.'class';Bounds=$_.bounds;Clickable=$_.clickable;Selected=$_.selected}
} | Export-Csv -Path "$Label.csv" -NoTypeInformation
