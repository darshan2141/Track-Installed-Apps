# track_all_apps.ps1
# Logs installed apps + drive usage for ALL drives

$logFile = "C:\space_log.txt"
$csvFile = "C:\app_size_history.csv"

# === Collect Drive Info ===
$drives = Get-PSDrive | Where-Object { $_.Provider.Name -eq "FileSystem" -and $_.Free -ne $null }

# Collect apps from registry (all locations)
$regPaths = @(
  "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
  "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
  "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
)

$apps = foreach ($path in $regPaths) {
  Get-ItemProperty $path -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.DisplayName) {
      [PSCustomObject]@{
        Date        = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        DisplayName = $_.DisplayName
        SizeMB      = if ($_.EstimatedSize) { [math]::Round($_.EstimatedSize/1024,2) } else { $null }
      }
    }
  }
}

# === Write to Log (Text File) ===
Add-Content $logFile ("=== " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss") + " ===")

foreach ($drive in $drives) {
  $used = [math]::Round(($drive.Used/1GB),2)
  $free = [math]::Round(($drive.Free/1GB),2)
  Add-Content $logFile ("$($drive.Name) Drive → Used: $used GB | Free: $free GB")
}

$apps | Format-Table -AutoSize | Out-String | Add-Content $logFile
Add-Content $logFile "`n"

# === Write to CSV (Append Mode) ===
if (Test-Path $csvFile) {
  $apps | Export-Csv $csvFile -NoTypeInformation -Append
} else {
  $apps | Export-Csv $csvFile -NoTypeInformation
}
