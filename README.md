Got it ✅ You want a **README** file that explains everything clearly — how to run the script, what to do if you face issues like before, and all important details.

Here’s a ready-to-use **README.md** you can save alongside your script:

---

# 📌 Track All Installed Apps & Drive Space – PowerShell Script

This script logs all installed applications on your Windows 11 machine (including older and newly installed ones) along with their sizes. It also records **C: drive used/free space** each time it runs.

It outputs to:

* `C:\space_log.txt` → Human-readable log with apps + drive info
* `C:\app_size_history.csv` → History log in CSV format (openable in Excel)

---

## 🚀 How to Save the Script

1. Open **Notepad** (or VS Code).
2. Copy the script contents.
3. Save it as:

   ```
   C:\track_all_apps.ps1
   ```

   * File name: `track_all_apps.ps1`
   * Location: `C:\`
   * Save as type: `All Files (*.*)`
   * Encoding: `UTF-8`

---

## ▶️ How to Run

### Option 1: Normal (after enabling scripts)

1. Open **PowerShell as Administrator** (search → PowerShell → right-click → *Run as Administrator*).
2. Allow running local scripts (first time only):

   ```powershell
   Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

   * When asked → type `Y` and press Enter.
3. Run the script:

   ```powershell
   cd C:\
   .\track_all_apps.ps1
   ```

---

### Option 2: Temporary Bypass (no policy change needed)

If you don’t want to change execution policy, run directly with:

```powershell
powershell -ExecutionPolicy Bypass -File "C:\track_all_apps.ps1"
```

---

## 📝 Output Files

* `C:\space_log.txt` → Snapshot log (apps + drive space).
* `C:\app_size_history.csv` → History of apps & sizes over multiple runs.

---

## ⚠️ Common Issues & Fixes

### ❌ Error: *"Running scripts is disabled on this system"*

* Cause: Windows blocks PowerShell scripts by default.
* Fix: Run once:

  ```powershell
  Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
  ```

  Then re-run the script.

---

### ❌ Mistakenly typed `PS C:\>` in command

* Fix: Only type the **command itself** (don’t copy `PS C:\>` — that’s just PowerShell’s prompt).

---

### ❌ Still blocked after changing Execution Policy

* Fix: Use bypass mode instead:

  ```powershell
  powershell -ExecutionPolicy Bypass -File "C:\track_all_apps.ps1"
  ```

---

## ⏰ Automating with Task Scheduler (Optional)

You can make Windows run this script daily/weekly:

1. Open **Task Scheduler** → *Create Basic Task*.
2. Name it: `Track Installed Apps`.
3. Trigger: *Daily* (or your choice).
4. Action: *Start a Program*.

   * Program/script:

     ```
     powershell.exe
     ```
   * Add arguments:

     ```
     -ExecutionPolicy Bypass -File "C:\track_all_apps.ps1"
     ```
5. Save.

Now it will log automatically. ✅

---

Would you like me to generate this README as a **ready-to-download `README.md` file** so you can keep it next to your script?
