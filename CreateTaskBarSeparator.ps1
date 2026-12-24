<#
.SYNOPSIS
Creates or removes a named, independently pinnable taskbar separator.

.DESCRIPTION
Generates workspace-local taskbar separator assets. Each named separator uses
its own copy of wscript.exe so Windows can treat it as a distinct taskbar item.

.CONTEXT
Windows 11 taskbar organization utility.

.AUTHOR
Greg Tate

.NOTES
Program: CreateTaskBarSeparator.ps1
#>

[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Name,

    [ValidateSet('Create', 'Remove')]
    [string]$Action = 'Create'
)

# Define the workspace-local location for every generated artifact.
$OutputRoot = Join-Path -Path $PSScriptRoot -ChildPath 'output'

# Preserve public parameter values for the scriptblock-based workflow.
$SeparatorName = $Name
$SeparatorAction = $Action

# Define shared support and named separator output directories.
$SupportDirectory = Join-Path -Path $OutputRoot -ChildPath 'support'
$LauncherDirectory = Join-Path -Path $OutputRoot -ChildPath 'launchers'
$ShortcutDirectory = Join-Path -Path $OutputRoot -ChildPath 'shortcuts'
$IconPath = Join-Path -Path $SupportDirectory -ChildPath 'Separator.ico'
$NoOpScriptPath = Join-Path -Path $SupportDirectory -ChildPath 'DoNothing.vbs'

$Main = {
    . $Helpers

    # Reject names that cannot map safely to a deterministic Windows file name.
    Confirm-SeparatorName -Value $SeparatorName

    # Resolve the generated launcher and shortcut paths for the requested name.
    $separatorPath = Get-SeparatorPath -Value $SeparatorName

    # Create or remove the named separator without modifying taskbar pin state.
    if ($SeparatorAction -eq 'Create') {
        New-TaskbarSeparator -Name $SeparatorName -Path $separatorPath
        return
    }

    Remove-TaskbarSeparator -Name $SeparatorName -Path $separatorPath
}

# Define all helper functions after the high-level workflow.
$Helpers = {
    function Confirm-SeparatorName {
        param(
            [Parameter(Mandatory)]
            [string]$Value
        )

        # Reject blank or whitespace-only names before calculating output paths.
        if ([string]::IsNullOrWhiteSpace($Value)) {
            throw 'Name must contain at least one non-whitespace character.'
        }

        # Keep display names and file names stable by rejecting leading or trailing whitespace.
        if ($Value -ne $Value.Trim()) {
            throw 'Name cannot begin or end with whitespace.'
        }

        # Prevent invalid Windows file names from becoming launcher or shortcut paths.
        $invalidCharacters = [System.IO.Path]::GetInvalidFileNameChars()
        if ($Value.IndexOfAny($invalidCharacters) -ge 0) {
            throw 'Name contains a character that is not valid in a Windows file name.'
        }

        # Windows cannot create file names that end with a period or space.
        if ($Value -ne $Value.TrimEnd([char[]]@('.', ' '))) {
            throw 'Name cannot end with a period or space.'
        }
    }

    function Get-SeparatorPath {
        param(
            [Parameter(Mandatory)]
            [string]$Value
        )

        # Return deterministic workspace paths for the named launcher and shortcut.
        [pscustomobject]@{
            LauncherPath = Join-Path -Path $LauncherDirectory -ChildPath (
                "TaskbarSeparator-$Value.exe"
            )
            ShortcutPath = Join-Path -Path $ShortcutDirectory -ChildPath (
                "Taskbar Separator - $Value.lnk"
            )
        }
    }

    function Initialize-SeparatorOutput {
        # Create every generated directory inside the workspace before producing assets.
        New-Item -ItemType Directory -Path $SupportDirectory -Force | Out-Null
        New-Item -ItemType Directory -Path $LauncherDirectory -Force | Out-Null
        New-Item -ItemType Directory -Path $ShortcutDirectory -Force | Out-Null

        # Create the harmless click target shared by every generated launcher.
        if (-not (Test-Path -LiteralPath $NoOpScriptPath -PathType Leaf)) {
            Set-Content -LiteralPath $NoOpScriptPath -Value "'" -Encoding ASCII
        }

        # Create the shared vertical-bar icon only when it is not already present.
        if (-not (Test-Path -LiteralPath $IconPath -PathType Leaf)) {
            New-SeparatorIcon -Path $IconPath
        }
    }

    function New-SeparatorIcon {
        [CmdletBinding(SupportsShouldProcess)]
        param(
            [Parameter(Mandatory)]
            [string]$Path
        )

        # Honor preview and confirmation requests before creating the icon file.
        if (-not $PSCmdlet.ShouldProcess($Path, 'Create vertical separator icon')) {
            return
        }

        # Load the drawing API used to generate the vertical separator icon.
        Add-Type -AssemblyName System.Drawing

        # Allocate drawing resources for a transparent 32 by 32 icon.
        $bitmap = New-Object System.Drawing.Bitmap 32, 32
        $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
        $pen = New-Object System.Drawing.Pen(
            [System.Drawing.Color]::FromArgb(150, 150, 150),
            2
        )
        $icon = $null
        $stream = $null

        try {
            # Draw the centered vertical line and save it as an ICO file.
            $graphics.Clear([System.Drawing.Color]::Transparent)
            $graphics.DrawLine($pen, 16, 5, 16, 27)
            $icon = [System.Drawing.Icon]::FromHandle($bitmap.GetHicon())
            $stream = [System.IO.File]::Create($Path)
            $icon.Save($stream)
        }
        finally {
            # Release file and drawing resources even when icon generation fails.
            if ($null -ne $stream) {
                $stream.Dispose()
            }

            if ($null -ne $icon) {
                $icon.Dispose()
            }

            $pen.Dispose()
            $graphics.Dispose()
            $bitmap.Dispose()
        }
    }

    function New-TaskbarSeparator {
        [CmdletBinding(SupportsShouldProcess)]
        param(
            [Parameter(Mandatory)]
            [string]$Name,

            [Parameter(Mandatory)]
            [pscustomobject]$Path
        )

        # Refuse to overwrite a named separator that may already be pinned.
        if (
            (Test-Path -LiteralPath $Path.LauncherPath -PathType Leaf) -or
            (Test-Path -LiteralPath $Path.ShortcutPath -PathType Leaf)
        ) {
            throw (
                "A separator named '$Name' already exists. " +
                "Remove it before creating it again."
            )
        }

        # Honor preview and confirmation requests before creating workspace output.
        if (
            -not $PSCmdlet.ShouldProcess(
                $Path.ShortcutPath,
                "Create named taskbar separator '$Name'"
            )
        ) {
            return
        }

        # Create common workspace assets only after confirming this name is available.
        Initialize-SeparatorOutput

        # Copy Windows Script Host to provide this separator with a unique application path.
        $sourceExecutable = Join-Path -Path $env:SystemRoot -ChildPath 'System32\wscript.exe'
        if (-not (Test-Path -LiteralPath $sourceExecutable -PathType Leaf)) {
            throw "Windows Script Host was not found at '$sourceExecutable'."
        }

        Copy-Item -LiteralPath $sourceExecutable -Destination $Path.LauncherPath

        # Create the workspace shortcut that the user can pin to the taskbar.
        $shell = New-Object -ComObject WScript.Shell
        $shortcut = $null

        try {
            $shortcut = $shell.CreateShortcut($Path.ShortcutPath)
            $shortcut.TargetPath = $Path.LauncherPath
            $shortcut.Arguments = "`"$NoOpScriptPath`""
            $shortcut.IconLocation = "$IconPath,0"
            $shortcut.WorkingDirectory = $SupportDirectory
            $shortcut.Description = "Taskbar separator for $Name"
            $shortcut.Save()
        }
        finally {
            # Release the shortcut COM objects after saving the link file.
            if ($null -ne $shortcut) {
                [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($shortcut)
            }

            [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($shell)
        }

        # Report the reusable shortcut and the manual taskbar action still required.
        Write-Output "Created: $($Path.ShortcutPath)"
        Write-Output 'Pin this shortcut to the taskbar in File Explorer.'
    }

    function Remove-TaskbarSeparator {
        [CmdletBinding(SupportsShouldProcess)]
        param(
            [Parameter(Mandatory)]
            [string]$Name,

            [Parameter(Mandatory)]
            [pscustomobject]$Path
        )

        # Reject removal requests for names that have no generated artifacts.
        if (
            -not (Test-Path -LiteralPath $Path.LauncherPath -PathType Leaf) -and
            -not (Test-Path -LiteralPath $Path.ShortcutPath -PathType Leaf)
        ) {
            throw "No separator named '$Name' exists in '$OutputRoot'."
        }

        # Honor preview and confirmation requests before deleting workspace output.
        if (
            -not $PSCmdlet.ShouldProcess(
                $Path.LauncherPath,
                "Remove named taskbar separator '$Name'"
            )
        ) {
            return
        }

        # Delete only the named files after the user has manually unpinned the item.
        if (Test-Path -LiteralPath $Path.ShortcutPath -PathType Leaf) {
            Remove-Item -LiteralPath $Path.ShortcutPath
        }

        if (Test-Path -LiteralPath $Path.LauncherPath -PathType Leaf) {
            Remove-Item -LiteralPath $Path.LauncherPath
        }

        # Keep shared support assets so remaining or future separators continue to work.
        Write-Output "Removed workspace files for: $Name"
        Write-Output 'Unpin the separator from the taskbar before removing its files.'
    }
}

try {
    Push-Location -Path $PSScriptRoot
    & $Main
}
finally {
    Pop-Location
}
