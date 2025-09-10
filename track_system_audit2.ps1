# track_system_audit.ps1
# Full system audit: drives, installed apps, and ALL folder+subfolder sizes (best run as Administrator)

$logFile    = "C:\system_audit_log.txt"
$appsCsv    = "C:\app_size_history.csv"
$folderCsv  = "C:\folder_sizes.csv"

# === Drives ===
$drives = Get-PSDrive | Where-Object { $_.Provider -and $_.Provider.Name -eq 'FileSystem' -and $_.Free -ne $null }

# === Apps (from registry) ===
$regPaths = @(
  "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*",
  "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
  "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
)

$apps = foreach ($path in $regPaths) {
  Get-ItemProperty -Path $path -ErrorAction SilentlyContinue | ForEach-Object {
    if ($_.DisplayName) {
      [PSCustomObject]@{
        Date        = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
        DisplayName = $_.DisplayName
        SizeMB      = if ($_.EstimatedSize) { [math]::Round($_.EstimatedSize/1024,2) } else { $null }
      }
    }
  }
}

# Sort after the foreach has finished
$apps = $apps | Sort-Object DisplayName -Unique


# === Function: walk every directory safely and compute sizes ===
function Get-AllFolderSizes {
  param(
    [Parameter(Mandatory=$true)][string]$RootPath
  )

  Write-Output "Scanning $RootPath for folder sizes (may take time)..."

  # normalize root path (no trailing backslash)
  try { $rootNorm = (Resolve-Path -LiteralPath $RootPath -ErrorAction Stop).ProviderPath.TrimEnd('\') }
  catch { 
    Write-Warning "Cannot resolve path $RootPath. Skipping."
    return @()
  }

  $sizes = @{}                    # hashtable folderPath -> sum(bytes)
  $queue  = New-Object System.Collections.Generic.Queue[string]
  $queue.Enqueue($rootNorm)

  while ($queue.Count -gt 0) {
    $current = $queue.Dequeue()

    # Get files in current directory (skip errors)
    try {
      $files = Get-ChildItem -LiteralPath $current -File -Force -ErrorAction SilentlyContinue
      foreach ($f in $files) {
        $len = $f.Length
        $dir = $f.DirectoryName

        # add file size to dir and all parent dirs up to rootNorm
        $curParent = $dir
        while ($curParent) {
          if ($sizes.ContainsKey($curParent)) { $sizes[$curParent] += $len } else { $sizes[$curParent] = $len }
          if ($curParent -eq $rootNorm) { break }
          $curParent = [System.IO.Path]::GetDirectoryName($curParent)
        }
      }
    } catch { 
      # ignore permission errors for files in this directory
    }

    # enqueue subdirectories (safe per-directory)
    try {
      $subdirs = Get-ChildItem -LiteralPath $current -Directory -Force -ErrorAction SilentlyContinue
      foreach ($sd in $subdirs) { $queue.Enqueue($sd.FullName) }
    } catch {
      # ignore permission errors listing subdirs
    }

    # ensure current folder exists in sizes hash (0 if no accessible files)
    if (-not $sizes.ContainsKey($current)) { $sizes[$current] = 0 }
  }

  # convert to PSCustomObject collection
  $sizes.GetEnumerator() | ForEach-Object {
    [PSCustomObject]@{
      Date   = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
      Drive  = $rootNorm
      Folder = $_.Key
      SizeMB = [math]::Round($_.Value / 1MB, 2)
    }
  }
}

# === Run audit ===
Add-Content $logFile ("=== " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss") + " ===`n")

# Drives summary
foreach ($drive in $drives) {
  $used = if ($drive.Used) { [math]::Round(($drive.Used/1GB),2) } else { "N/A" }
  $free = if ($drive.Free) { [math]::Round(($drive.Free/1GB),2) } else { "N/A" }
  Add-Content $logFile ("$($drive.Name) Drive → Used: $used GB | Free: $free GB")
}

# Apps -> log and CSV
Add-Content $logFile "`n--- Installed Applications ---"
if ($apps) {
  $apps | Format-Table -AutoSize | Out-String | Add-Content $logFile
  if (Test-Path $appsCsv) { $apps | Export-Csv $appsCsv -NoTypeInformation -Append } else { $apps | Export-Csv $appsCsv -NoTypeInformation }
} else {
  Add-Content $logFile "No installed applications found (or access denied to registry)."
}

# Folders -> compute for each drive and collect results
Add-Content $logFile "`n--- Folder Sizes (top 100 largest shown here) ---"
$allFolderResults = @()
foreach ($drive in $drives) {
  # use drive.Root (like C:\)
  $root = $drive.Root
  $results = Get-AllFolderSizes -RootPath $root
  if ($results) {
    $allFolderResults += $results
  } else {
    Add-Content $logFile "No folder sizes returned for $root (maybe access denied)."
  }
}

# Write a condensed human-friendly top-N into the text log
if ($allFolderResults.Count -gt 0) {
  $allFolderResults | Sort-Object SizeMB -Descending | Select-Object -First 100 |
    Format-Table @{Label="Drive";Expression={$_.Drive}}, @{Label="Folder";Expression={$_.Folder}}, @{Label="Size(MB)";Expression={$_.SizeMB}} -AutoSize |
    Out-String | Add-Content $logFile

  # Save the FULL folder list to CSV (append if exists)
  if (Test-Path $folderCsv) { $allFolderResults | Export-Csv $folderCsv -NoTypeInformation -Append } else { $allFolderResults | Export-Csv $folderCsv -NoTypeInformation }
} else {
  Add-Content $logFile "No folder size data collected."
}

Add-Content $logFile "`n"  # final newline
Write-Output "Audit complete. Logs: $logFile  Folder CSV: $folderCsv  Apps CSV: $appsCsv"
