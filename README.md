# Taskbar Separator

Creates named vertical-line shortcuts that can be pinned between Windows 11
taskbar icons. Every generated file stays in this workspace under `output/`.

## Create a separator

Run PowerShell from the workspace:

```powershell
.\CreateTaskBarSeparator.ps1 -Name 'Work'
```

Preview a command without writing files by appending `-WhatIf`.

The script creates these workspace-local artifacts:

- `output\support\Separator.ico` and `output\support\DoNothing.vbs` are shared
  assets.
- `output\launchers\TaskbarSeparator-Work.exe` is this separator's unique
  application identity.
- `output\shortcuts\Taskbar Separator - Work.lnk` is the shortcut to pin.

In File Explorer, right-click the generated shortcut and choose **Pin to
taskbar**. Windows creates and manages the actual taskbar pin; the script does
not write to the taskbar, Desktop, Start Menu, `LOCALAPPDATA`, or other
user-profile output folders.

Use a different name for each separator, such as `Personal`, `Admin`, or
`Microsoft 365`. Reusing an existing name is intentionally rejected to avoid
replacing files for a pinned separator.

## Remove a separator

First unpin the separator from the taskbar. Then remove its generated launcher
and shortcut:

```powershell
.\CreateTaskBarSeparator.ps1 -Action Remove -Name 'Work'
```

Shared support files remain in `output\support` for other separators and later
creation commands. All generated output is ignored by Git.
