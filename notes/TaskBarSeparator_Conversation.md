## Conversation Transcript

**User:**
In Windows 11, I have many Edge items on my taskbar. Is there a feature that allows me to insert a vertical bar to visually group the icons?

**Assistant:**
No. Windows 11 does **not have a native taskbar separator/divider feature** that lets you insert a vertical bar between pinned icons.

For example, you cannot natively arrange the taskbar like:

`Edge | Edge | Edge   │   Outlook | Teams`

Windows supports ordering, combining/ungrouping, labels, and other taskbar behaviors, but Microsoft does not expose a separator item in the Windows 11 taskbar configuration.

There are three practical alternatives:

1. **Create a fake separator icon — probably your best option.**
   You can create a tiny executable/shortcut whose icon looks like a vertical line, such as `│`, pin it to the taskbar, and position it between your Edge groups. It doesn't need to actually do anything when clicked.

2. **Use blank/spacer icons.**
   Same idea, but use a transparent or very narrow-looking icon to create visual whitespace rather than a visible line.

3. **Use a third-party taskbar customization tool.**
   Tools such as Windhawk can modify Windows 11 taskbar behavior much more extensively, although Windows updates can occasionally affect these modifications.

Given that you have **many separate Edge items**, I'd use option #1. You could end up with something like:

**Edge-Admin | Edge-BART | Edge-D4C  │  Outlook | Teams | PowerShell**

If you want, I can give you a **very simple PowerShell method that creates a taskbar separator icon** that looks like `│` and can be pinned wherever you want.

---

**User:**
Sure

**Assistant:**
You can create a small **fake taskbar separator** with PowerShell. It will appear as a thin vertical line that you can drag between your Edge icons.

### 1. Run this PowerShell script

```powershell
$SeparatorDir = "$env:LOCALAPPDATA\TaskbarSeparator"
$IconPath     = "$SeparatorDir\Separator.ico"
$ScriptPath   = "$SeparatorDir\DoNothing.vbs"
$ShortcutPath = "$env:USERPROFILE\Desktop\Taskbar Separator.lnk"

New-Item -ItemType Directory -Path $SeparatorDir -Force | Out-Null

# Create a harmless script so clicking the separator does nothing
Set-Content -Path $ScriptPath -Value "'" -Encoding ASCII

# Create the vertical-bar icon
Add-Type -AssemblyName System.Drawing

$Bitmap = New-Object System.Drawing.Bitmap 32,32
$Graphics = [System.Drawing.Graphics]::FromImage($Bitmap)

$Graphics.Clear([System.Drawing.Color]::Transparent)

$Pen = New-Object System.Drawing.Pen(
    [System.Drawing.Color]::FromArgb(150,150,150),
    2
)

$Graphics.DrawLine($Pen, 16, 5, 16, 27)

$Icon = [System.Drawing.Icon]::FromHandle($Bitmap.GetHicon())

$Stream = [System.IO.File]::Create($IconPath)
$Icon.Save($Stream)
$Stream.Close()

$Pen.Dispose()
$Graphics.Dispose()
$Bitmap.Dispose()

# Create shortcut
$Shell = New-Object -ComObject WScript.Shell
$Shortcut = $Shell.CreateShortcut($ShortcutPath)

$Shortcut.TargetPath = "$env:SystemRoot\System32\wscript.exe"
$Shortcut.Arguments = "`"$ScriptPath`""
$Shortcut.IconLocation = "$IconPath,0"
$Shortcut.WorkingDirectory = $SeparatorDir
$Shortcut.Save()

Write-Host "Created: $ShortcutPath"
```

### 2. Pin it to the taskbar

On your desktop, find:

**Taskbar Separator**

Right-click it and choose **Show more options → Pin to taskbar**. Then drag the separator wherever you want it.

You could arrange your taskbar roughly like:

`Edge  Edge  Edge   │   Edge  Edge   │   Outlook  Teams`

### Make the bar lighter or darker

This line controls the separator color:

```powershell
[System.Drawing.Color]::FromArgb(150,150,150)
```

For a darker gray:

```powershell
[System.Drawing.Color]::FromArgb(90,90,90)
```

For a lighter gray:

```powershell
[System.Drawing.Color]::FromArgb(190,190,190)
```

You can also make the line thicker by changing:

```powershell
2
```

to:

```powershell
3
```

One limitation: Windows still allocates a **normal taskbar icon-width slot** to the separator, so the line itself is narrow but there will be some whitespace around it.

---

**User:**
I'm unable to create copies of the icon on the taskbar

**Assistant:**
That is expected with the first approach. All of the shortcuts point to the same `wscript.exe`, so Windows treats them as the same taskbar application and will only allow one pinned instance.

The issue is that Windows identifies taskbar items by their **application identity**, not merely by the `.lnk` file. In the original script, every separator ultimately points to the same `wscript.exe`, so Windows considers them one taskbar application. Microsoft documents that AppUserModelID/application identity controls taskbar grouping and pinning behavior.

A simple workaround is to give each separator a **different executable path**. The following creates five independent separators.

```powershell
$BaseDir     = "$env:LOCALAPPDATA\TaskbarSeparators"
$StartMenu   = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Taskbar Separators"
$SourceExe   = "$env:SystemRoot\System32\wscript.exe"
$IconPath    = "$BaseDir\Separator.ico"
$ScriptPath  = "$BaseDir\DoNothing.vbs"

New-Item -ItemType Directory -Path $BaseDir -Force | Out-Null
New-Item -ItemType Directory -Path $StartMenu -Force | Out-Null

# Harmless script -- separator does nothing when clicked
Set-Content -Path $ScriptPath -Value "'" -Encoding ASCII

# ------------------------------------------------------------
# Create vertical separator icon
# ------------------------------------------------------------

Add-Type -AssemblyName System.Drawing

$Bitmap   = New-Object System.Drawing.Bitmap 32,32
$Graphics = [System.Drawing.Graphics]::FromImage($Bitmap)

$Graphics.Clear([System.Drawing.Color]::Transparent)

$Pen = New-Object System.Drawing.Pen(
    [System.Drawing.Color]::FromArgb(150,150,150),
    2
)

$Graphics.DrawLine($Pen, 16, 5, 16, 27)

$Icon = [System.Drawing.Icon]::FromHandle($Bitmap.GetHicon())

$Stream = [System.IO.File]::Create($IconPath)
$Icon.Save($Stream)
$Stream.Close()

$Pen.Dispose()
$Graphics.Dispose()
$Bitmap.Dispose()

# ------------------------------------------------------------
# Create 5 independent separators
# ------------------------------------------------------------

$Shell = New-Object -ComObject WScript.Shell

1..5 | ForEach-Object {

    $Number       = $_.ToString("00")
    $ExePath      = "$BaseDir\Separator$Number.exe"
    $ShortcutPath = "$StartMenu\Taskbar Separator $Number.lnk"

    # Each separator gets its own executable identity
    Copy-Item $SourceExe $ExePath -Force

    $Shortcut = $Shell.CreateShortcut($ShortcutPath)

    $Shortcut.TargetPath       = $ExePath
    $Shortcut.Arguments        = "`"$ScriptPath`""
    $Shortcut.IconLocation     = "$IconPath,0"
    $Shortcut.WorkingDirectory = $BaseDir

    $Shortcut.Save()

    Write-Host "Created Taskbar Separator $Number"
}

Write-Host
Write-Host "Separators created in:"
Write-Host $StartMenu
```

### Then pin them

Open **Start** and search for:

* `Taskbar Separator 01`
* `Taskbar Separator 02`
* `Taskbar Separator 03`
* etc.

Right-click each and select **Pin to taskbar**.

Because they now point to:

```text
Separator01.exe
Separator02.exe
Separator03.exe
Separator04.exe
Separator05.exe
```

Windows should regard them as separate desktop applications rather than copies of the same `wscript.exe`. Windows falls back to the backing executable when an explicit AppUserModelID isn't supplied, which is why distinct executable identities matter here.

You can then arrange something like:

```text
Edge  Edge  Edge  │  Edge  Edge  │  PowerShell  VS Code  │  Outlook
```

You don't have to use all five; just pin however many separators you need.

---

**User:**
Reproduce this entire conversation
