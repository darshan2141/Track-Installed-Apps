# track_system_audit.ps1
# Logs drive usage, installed apps, and folder sizes (all subfolders)

$logFile = "C:\system_audit_log.txt"
$csvFile = "C:\system_audit_history.csv"

# === Collect Drive Info ===
$drives = Get-PSDrive | Where-Object { $_.Provider.Name -eq "FileSystem" -and $_.Free -ne $null }

# === Collect Installed Apps ===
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

# === Collect Folder Sizes for Each Drive ===
function Get-FolderSizes($driveLetter) {
    Write-Output "Scanning $driveLetter drive for folder sizes..."
    Get-ChildItem $driveLetter -Directory -Force -ErrorAction SilentlyContinue | ForEach-Object {
        try {
            $size = (Get-ChildItem $_.FullName -Recurse -Force -ErrorAction SilentlyContinue | 
                     Measure-Object Length -Sum).Sum
            [PSCustomObject]@{
                Date        = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
                Drive       = $driveLetter
                Folder      = $_.FullName
                SizeMB      = if ($size) { [math]::Round(($size/1MB),2) } else { 0 }
            }
        } catch {
            # Skip folders that can't be accessed
        }
    }
}

$allFolders = foreach ($drive in $drives) {
    Get-FolderSizes ($drive.Name + "\")
}

# === Write to Log (Text File) ===
Add-Content $logFile ("=== " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss") + " ===")

# Drives
foreach ($drive in $drives) {
  $used = [math]::Round(($drive.Used/1GB),2)
  $free = [math]::Round(($drive.Free/1GB),2)
  Add-Content $logFile ("$($drive.Name) Drive → Used: $used GB | Free: $free GB")
}

# Apps
Add-Content $logFile "`n--- Installed Applications ---"
$apps | Format-Table -AutoSize | Out-String | Add-Content $logFile

# Folders
Add-Content $logFile "`n--- Folder Sizes ---"
$allFolders | Sort-Object SizeMB -Descending | Format-Table -AutoSize | Out-String | Add-Content $logFile

