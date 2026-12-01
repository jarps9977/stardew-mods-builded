<#
.SYNOPSIS
    Install or update Stardew Valley mods from github.com/jarps9977/stardew-mods-builded.

.DESCRIPTION
    1. Installs or updates SMAPI to the latest release.
    2. Syncs every mod folder of the repo into the Mods folder and lists each mod with its status.
       Only files that differ from the installed ones are downloaded (GitHub file list + raw files);
       the full repo archive is used instead on a first install, a very large change or any error.
       Repo is the source of truth: all files, including config.json, are overwritten.
       A local config.json is kept when the repo has none for that mod.
       Mods installed by an earlier sync and later removed from the repo, and stale files
       inside repo mods, are deleted. Other mods in the Mods folder (installed by the user)
       are never touched. Old <game>\Mods_backup is deleted.
    3. Saves this script to the game folder.
    4. Steam only: sets the game launch options to run this script with -Launch
       (auto-update on every Play, then SMAPI) if not set yet,
       then asks Steam to verify the game files.

.PARAMETER ModsPath
    Target Mods folder. If omitted, the game folder is auto-detected
    (Steam libraries, GOG, common paths), then a folder picker is shown.

.PARAMETER Branch
    Git branch to download. Default: main.

.PARAMETER SkipSmapi
    Do not install or update SMAPI.

.PARAMETER SkipValidate
    Do not ask Steam to verify the game files.

.PARAMETER NoPause
    Skip the final "Press Enter" prompt (for automation).

.PARAMETER Launch
    Steam launch mode: update SMAPI, sync mods only when the repo has a new commit,
    then start SMAPI with the arguments Steam passes in %command%.
    Never closes Steam, never verifies files, never asks for admin, and always starts
    the game even when the update fails (e.g. offline).

.PARAMETER GameArgs
    Remaining arguments (Steam %command%), forwarded to StardewModdingAPI.exe in -Launch mode.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\pull-mods-lasted.ps1

.EXAMPLE
    # No file on disk (paste into Win+R):
    powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/jarps9977/stardew-mods-builded/main/pull-mods-lasted.ps1 | iex"

.EXAMPLE
    # Steam launch option set automatically by a normal run:
    powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Program Files (x86)\Steam\steamapps\common\Stardew Valley\pull-mods-lasted.ps1" -Launch %command%
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [string]$ModsPath = '',
    [string]$Branch = 'main',
    [switch]$SkipSmapi,
    [switch]$SkipValidate,
    [switch]$NoPause,
    [switch]$Launch,
    # Internal: elevated child of -Launch; applies the update and does not start the game.
    [switch]$UpdateOnly,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$GameArgs = @()
)

if ($Launch) {
    # Runs from Steam on every Play; never block the game start.
    $NoPause = $true
    $SkipValidate = $true
}

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$RepoZipUrl = "https://github.com/jarps9977/stardew-mods-builded/archive/refs/heads/$Branch.zip"
$RepoApi = 'https://api.github.com/repos/jarps9977/stardew-mods-builded'
$RepoRaw = 'https://raw.githubusercontent.com/jarps9977/stardew-mods-builded'
$RepoCommitApi = "$RepoApi/commits/$Branch"
# Above this many changed files one zip download is faster than per-file downloads (first install).
$MaxPerFileDownloads = 300
$SmapiReleaseApi = 'https://api.github.com/repos/Pathoschild/SMAPI/releases/latest'
$ShaFileName = '.pull-mods-sha'
# Mod folders installed by the last sync; only these may be deleted later.
$ListFileName = '.pull-mods-list'
$ScriptName = 'pull-mods-lasted.ps1'
$SteamAppId = '413150'
$RootFiles = @('README.md', 'pull-mods-lasted.ps1', 'pull-mods-lasted.bat', '.gitignore', '.gitattributes')
# Installed by SMAPI itself; never move these.
$ProtectedMods = @('ConsoleCommands', 'SaveBackup')
# Runtime data folders inside a mod; not treated as stale files.
$KeepSubdirs = @('cache', 'data', 'saves', 'logs')

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Test-Writable([string]$Path) {
    try {
        $probe = Join-Path $Path ".write_test_$([guid]::NewGuid().ToString('N'))"
        [IO.File]::WriteAllText($probe, '')
        Remove-Item -LiteralPath $probe -Force
        return $true
    } catch { return $false }
}

function Start-Game {
    if ($UpdateOnly) { return 0 }
    # Same as the plain '"StardewModdingAPI.exe" %command%' launch option: Steam's %command% is forwarded to SMAPI.
    $exe = $null
    $forward = @($GameArgs)
    if ($gameDir) {
        $smapi = Join-Path $gameDir 'StardewModdingAPI.exe'
        if (Test-Path -LiteralPath $smapi) { $exe = $smapi }
    }
    if (-not $exe) {
        if (-not $GameArgs -or -not (Test-Path -LiteralPath $GameArgs[0] -PathType Leaf)) {
            Write-Host 'FAILED: Cannot find StardewModdingAPI.exe or the game to start.' -ForegroundColor Red
            Read-Host 'Press Enter to close' | Out-Null
            return 1
        }
        Write-Host 'StardewModdingAPI.exe not found. Starting the game without SMAPI.' -ForegroundColor Yellow
        $exe = $GameArgs[0]
        $forward = @($GameArgs | Select-Object -Skip 1)
    }

    Write-Host ''
    Write-Host "Starting $exe ..." -ForegroundColor Green
    $startArgs = @{ FilePath = $exe; WorkingDirectory = (Split-Path -Parent $exe); PassThru = $true; Wait = $true }
    $argLine = ($forward | Where-Object { $_ } | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) -join ' '
    if ($argLine) { $startArgs.ArgumentList = $argLine }
    # Wait so Steam keeps the game marked as running.
    $p = Start-Process @startArgs
    return $p.ExitCode
}

# Invoke-WebRequest and Expand-Archive are slow in PowerShell 5.1; use .NET directly.
function Save-Url([string]$Url, [string]$Path) {
    $wc = New-Object System.Net.WebClient
    $wc.Headers['User-Agent'] = 'pull-mods-lasted'
    try { $wc.DownloadFile($Url, $Path) } finally { $wc.Dispose() }
}

function Expand-Zip([string]$Zip, [string]$Dir) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($Zip, $Dir)
}

function Stop-WithError([string]$Message) {
    Write-Host "FAILED: $Message" -ForegroundColor Red
    if ($Launch) { exit (Start-Game) }
    if (-not $NoPause) { Read-Host 'Press Enter to close' | Out-Null }
    exit 1
}

function Write-Step([string]$Message) {
    Write-Host ''
    Write-Host "== $Message" -ForegroundColor White
}

function Test-GameDir([string]$Dir) {
    if (-not $Dir -or -not (Test-Path -LiteralPath $Dir -PathType Container)) { return $false }
    foreach ($f in @('Stardew Valley.dll', 'Stardew Valley.exe', 'StardewModdingAPI.exe')) {
        if (Test-Path -LiteralPath (Join-Path $Dir $f)) { return $true }
    }
    return $false
}

function Get-RegValue([string]$Key, [string]$Name) {
    try { (Get-ItemProperty -LiteralPath $Key -Name $Name -ErrorAction Stop).$Name } catch { $null }
}

function Get-SteamRoot {
    $p = Get-RegValue 'HKCU:\Software\Valve\Steam' 'SteamPath'
    if (-not $p) { $p = Get-RegValue 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' 'InstallPath' }
    if ($p) { return ($p -replace '/', '\') }
    return $null
}

function Find-GameDir {
    $candidates = New-Object System.Collections.Generic.List[string]

    # Steam: every library listed in libraryfolders.vdf.
    $steamRoots = @(
        (Get-RegValue 'HKCU:\Software\Valve\Steam' 'SteamPath'),
        (Get-RegValue 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' 'InstallPath'),
        (Get-RegValue 'HKLM:\SOFTWARE\Valve\Steam' 'InstallPath'),
        'C:\Program Files (x86)\Steam'
    ) | Where-Object { $_ } | ForEach-Object { $_ -replace '/', '\' } | Select-Object -Unique

    foreach ($root in $steamRoots) {
        $candidates.Add(([IO.Path]::Combine($root, 'steamapps\common\Stardew Valley')))
        $vdf = [IO.Path]::Combine($root, 'steamapps\libraryfolders.vdf')
        if (Test-Path -LiteralPath $vdf) {
            foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"')) {
                $lib = $m.Groups[1].Value -replace '\\\\', '\'
                $candidates.Add(([IO.Path]::Combine($lib, 'steamapps\common\Stardew Valley')))
            }
        }
    }

    # GOG Galaxy registry entry for Stardew Valley.
    $gog = Get-RegValue 'HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games\1453375253' 'path'
    if ($gog) { $candidates.Add($gog) }

    # Common default locations on every fixed drive.
    foreach ($drive in [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }) {
        $d = $drive.RootDirectory.FullName
        $candidates.Add(([IO.Path]::Combine($d, 'SteamLibrary\steamapps\common\Stardew Valley')))
        $candidates.Add(([IO.Path]::Combine($d, 'Steam\steamapps\common\Stardew Valley')))
        $candidates.Add(([IO.Path]::Combine($d, 'GOG Games\Stardew Valley')))
        $candidates.Add(([IO.Path]::Combine($d, 'Program Files (x86)\GOG Galaxy\Games\Stardew Valley')))
        $candidates.Add(([IO.Path]::Combine($d, 'Games\Stardew Valley')))
    }

    foreach ($c in $candidates | Select-Object -Unique) {
        if (Test-GameDir $c) { return $c }
    }
    return $null
}

function Select-GameDir {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        $dlg.Description = 'Stardew Valley folder not found. Select the game folder (the one containing "Stardew Valley.exe") or its Mods folder.'
        $dlg.ShowNewFolderButton = $false
        if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return $null }
        $sel = $dlg.SelectedPath
    } catch {
        $sel = (Read-Host 'Stardew Valley folder not found. Paste the game folder path').Trim('"', ' ')
    }
    if (-not $sel) { return $null }
    if (Test-GameDir $sel) { return $sel }
    $parent = Split-Path -Parent $sel
    if ((Split-Path -Leaf $sel) -ieq 'Mods' -and (Test-GameDir $parent)) { return $parent }
    return $null
}

# ---------- SMAPI ----------

function Get-InstalledSmapiVersion([string]$GameDir) {
    $dll = Join-Path $GameDir 'StardewModdingAPI.dll'
    if (-not (Test-Path -LiteralPath $dll)) { return $null }
    try {
        $v = (Get-Item -LiteralPath $dll).VersionInfo.ProductVersion
        return [version](($v -split '[+\- ]')[0])
    } catch { return $null }
}

function Install-Smapi([string]$GameDir, [string]$TempRoot) {
    Write-Step 'SMAPI'
    $release = Invoke-RestMethod -Uri $SmapiReleaseApi -UseBasicParsing -TimeoutSec 15
    $latest = [version](($release.tag_name -replace '^v', '' -split '[+\- ]')[0])
    $installed = Get-InstalledSmapiVersion $GameDir

    if ($installed -and $installed -ge $latest) {
        Write-Host "SMAPI $installed is up to date." -ForegroundColor Cyan
        return
    }

    $asset = $release.assets | Where-Object { $_.name -match '^SMAPI-[\d.]+-installer\.zip$' } | Select-Object -First 1
    if (-not $asset) { throw "SMAPI installer not found in release $($release.tag_name)." }

    if ($installed) { Write-Host "Updating SMAPI $installed -> $latest ..." }
    else            { Write-Host "Installing SMAPI $latest ..." }

    $zip = Join-Path $TempRoot $asset.name
    Save-Url $asset.browser_download_url $zip
    $dir = Join-Path $TempRoot 'smapi'
    Expand-Zip $zip $dir

    $exe = Get-ChildItem -LiteralPath $dir -Recurse -File -Filter 'SMAPI.Installer.exe' |
        Where-Object { $_.DirectoryName -match '\\windows$' } | Select-Object -First 1
    if (-not $exe) { throw 'SMAPI.Installer.exe not found in the SMAPI package.' }

    $installerArgs = @('--install', '--game-path', "`"$GameDir`"", '--no-prompt')
    $p = Start-Process -FilePath $exe.FullName -ArgumentList $installerArgs -WorkingDirectory $exe.DirectoryName -NoNewWindow -Wait -PassThru
    if ($p.ExitCode -ne 0) { throw "SMAPI installer exited with code $($p.ExitCode)." }

    $now = Get-InstalledSmapiVersion $GameDir
    if (-not $now) { throw 'SMAPI installer finished but StardewModdingAPI.dll was not found.' }
    Write-Host "SMAPI $now installed." -ForegroundColor Green
}

# ---------- Mods ----------

function Get-RemoteSha {
    try {
        $sha = Invoke-RestMethod -Uri $RepoCommitApi -Headers @{ Accept = 'application/vnd.github.sha' } -UseBasicParsing -TimeoutSec 10
        $sha = "$sha".Trim()
        # Used in a URL and a file; accept only a full commit SHA.
        if ($sha -match '^[0-9a-f]{40}$') { return $sha }
        Write-Host 'Unexpected commit SHA response.' -ForegroundColor Yellow
    } catch {
        Write-Host "Cannot check latest commit: $($_.Exception.Message)" -ForegroundColor Yellow
    }
    return $null
}

function Get-LocalSha([string]$GameDir) {
    $f = Join-Path $GameDir $ShaFileName
    if (-not (Test-Path -LiteralPath $f)) { return $null }
    try { return ([IO.File]::ReadAllText($f)).Trim() } catch { return $null }
}

function Remove-ModPath([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        # Delete only the link; Remove-Item -Recurse in PowerShell 5.1 would follow it and wipe the target.
        if ($item.PSIsContainer) { [IO.Directory]::Delete($Path, $false) } else { [IO.File]::Delete($Path) }
        return
    }
    Remove-Item -LiteralPath $Path -Recurse -Force
}

function Get-FileHashBytes([string]$Path) {
    $s = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite')
    try { return [BitConverter]::ToString($script:Hasher.ComputeHash($s)) } finally { $s.Dispose() }
}

# Skips rewriting unchanged files; writes under Program Files are slow (antivirus scan per file).
function Test-SameFile([string]$Src, [string]$Dst) {
    $d = New-Object IO.FileInfo $Dst
    if (-not $d.Exists -or $d.Length -ne (New-Object IO.FileInfo $Src).Length) { return $false }
    return (Get-FileHashBytes $Src) -eq (Get-FileHashBytes $Dst)
}

# Field from the mod's manifest.json (root first, else the first nested one). Regex: manifests may have comments.
function Get-ManifestField([string]$Dir, [string]$Field, [string]$ValuePattern) {
    try {
        $m = [IO.Path]::Combine($Dir, 'manifest.json')
        if (-not [IO.File]::Exists($m)) {
            $m = [IO.Directory]::GetFiles($Dir, 'manifest.json', [IO.SearchOption]::AllDirectories) | Select-Object -First 1
            if (-not $m) { return $null }
        }
        $hit = [regex]::Match([IO.File]::ReadAllText($m), '"' + $Field + '"\s*:\s*"(' + $ValuePattern + ')"', 'IgnoreCase')
        if ($hit.Success) { return $hit.Groups[1].Value }
    } catch { }
    return $null
}

function Get-ModVersion([string]$Dir) { Get-ManifestField $Dir 'Version' '[0-9A-Za-z.+\-]{1,40}' }

# Display name from the manifest, folder name as fallback; control characters stripped before console output.
function Get-ModName([string]$Dir, [string]$Fallback) {
    $n = Get-ManifestField $Dir 'Name' '[^"\r\n]{1,80}'
    if ($n) { $n = ($n -replace '[\x00-\x1F\x7F]', '').Trim() }
    if ($n) { return $n }
    return $Fallback
}

# Every repo mod with its status; only new or changed mods had files copied.
function Write-ModList {
    Write-Step 'Mods'
    if ($script:ModList.Count -eq 0) {
        Write-Host 'No mods in the repo.' -ForegroundColor Yellow
        return
    }
    $i = 0
    foreach ($m in $script:ModList) {
        $i++
        Write-Host ("{0,3}. {1} [{2}]" -f $i, $m.Name, $m.Status) -ForegroundColor $m.Color
    }
}

# Fills $script:ModList; call once per sync before any status is added.
function Initialize-ModList {
    $script:ModList = New-Object System.Collections.Generic.List[object]
    $script:ModsChanged = $false
}

# Deletes the old Mods_backup and mods an earlier sync installed that the repo no longer has.
# User-installed mods are never touched. Returns the removed entries for the mod list.
function Remove-OldMods($RepoNames, [string]$ModsPath) {
    $removedList = New-Object System.Collections.Generic.List[object]
    $oldBackup = Join-Path (Split-Path -Parent $ModsPath) 'Mods_backup'
    if (Test-Path -LiteralPath $oldBackup) {
        try { Remove-ModPath $oldBackup }
        catch { Write-Host "Cannot delete ${oldBackup}: $($_.Exception.Message)" -ForegroundColor Yellow }
    }

    $listFile = Join-Path (Split-Path -Parent $ModsPath) $ListFileName
    if (-not (Test-Path -LiteralPath $listFile)) { return , $removedList }
    foreach ($name in [IO.File]::ReadAllLines($listFile)) {
        $name = $name.Trim()
        # List file is on disk and editable; reject anything that is not a plain folder name.
        if (-not $name -or $name.StartsWith('.') -or $name -match '[\\/:*?"<>|]') { continue }
        if ($ProtectedMods -contains $name -or $RepoNames.Contains($name)) { continue }
        $dir = Join-Path $ModsPath $name
        if (-not [IO.Directory]::Exists($dir)) { continue }
        $oldName = Get-ModName $dir $name
        try {
            Remove-ModPath $dir
            $script:ModsChanged = $true
            $removedList.Add([pscustomobject]@{ Name = $oldName; Status = 'removed (no longer in repo)'; Color = 'Red' })
        }
        catch { Write-Host "Cannot delete ${dir}: $($_.Exception.Message)" -ForegroundColor Yellow }
    }
    return , $removedList
}

function Save-ModNames([string]$ModsPath, [string[]]$Names) {
    [IO.File]::WriteAllLines((Join-Path (Split-Path -Parent $ModsPath) $ListFileName), $Names)
}

# Repo already matches: list the mods the last sync installed from their local manifests only (no network, no hashing).
function Add-InstalledModList([string]$ModsPath) {
    Initialize-ModList
    $listFile = Join-Path (Split-Path -Parent $ModsPath) $ListFileName
    if (-not (Test-Path -LiteralPath $listFile)) { return }
    foreach ($name in [IO.File]::ReadAllLines($listFile)) {
        $name = $name.Trim()
        # List file is on disk and editable; reject anything that is not a plain folder name.
        if (-not $name -or $name.StartsWith('.') -or $name -match '[\\/:*?"<>|]') { continue }
        $dir = Join-Path $ModsPath $name
        if (-not [IO.Directory]::Exists($dir)) { continue }
        Add-ModStatus $dir $name $false (Get-ModVersion $dir) 0
    }
}

# Installed files the repo no longer ships; runtime data folders and the player's config.json are kept.
function Get-StaleFiles([string]$Dest, $RepoFiles) {
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($file in [IO.Directory]::GetFiles($Dest, '*', [IO.SearchOption]::AllDirectories)) {
        $rel = $file.Substring($Dest.Length).TrimStart('\', '/')
        if ($RepoFiles.Contains($rel)) { continue }
        $first = ($rel -split '[\\/]')[0]
        if ($rel -match '[\\/]' -and $KeepSubdirs -contains $first) { continue }
        # SMAPI creates config.json on first run; keep player settings unless the repo ships one.
        if ($rel -ieq 'config.json') { continue }
        $list.Add($file)
    }
    return , $list
}

# Reads the synced folder, so it works the same for the zip and the per-file sync.
function Add-ModStatus([string]$Dest, [string]$Folder, [bool]$IsNew, $OldVersion, [int]$Changes) {
    $newVersion = Get-ModVersion $Dest
    $name = Get-ModName $Dest $Folder
    if ($IsNew) {
        $status = if ($newVersion) { "new mod $newVersion" } else { 'new mod' }
        $color = 'Green'
    } elseif ($newVersion -and $OldVersion -ne $newVersion) {
        $from = if ($OldVersion) { $OldVersion } else { '?' }
        $status = "update version $from -> $newVersion"
        $color = 'Cyan'
    } elseif ($Changes) {
        $status = "files updated, same version $newVersion".TrimEnd()
        $color = 'Cyan'
    } else {
        $status = 'no update (skip download)'
        $color = 'DarkGray'
        if ($newVersion) { $name = "$name $newVersion" }
    }
    if ($IsNew -or $Changes) { $script:ModsChanged = $true }
    $script:ModList.Add([pscustomobject]@{ Name = $name; Status = $status; Color = $color })
}

# Fallback: full repo zip. Quiet: only problems are printed; the caller prints the mod list.
function Sync-Mods([string]$SrcRoot, [string]$ModsPath) {
    $repoMods = @(Get-ChildItem -LiteralPath $SrcRoot -Directory |
        Where-Object { -not $_.Name.StartsWith('.') -and $RootFiles -notcontains $_.Name })
    $repoNames = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($m in $repoMods) { [void]$repoNames.Add($m.Name) }

    Initialize-ModList
    $removedList = Remove-OldMods $repoNames $ModsPath
    $script:Hasher = [Security.Cryptography.SHA256]::Create()
    try {
        foreach ($mod in $repoMods) {
            $dest = Join-Path $ModsPath $mod.Name
            $isNew = -not [IO.Directory]::Exists($dest)
            $oldVersion = if ($isNew) { $null } else { Get-ModVersion $dest }
            if ($isNew) { [void][IO.Directory]::CreateDirectory($dest) }
            $changes = 0

            $repoFiles = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
            foreach ($src in [IO.Directory]::GetFiles($mod.FullName, '*', [IO.SearchOption]::AllDirectories)) {
                $rel = $src.Substring($mod.FullName.Length).TrimStart('\', '/')
                [void]$repoFiles.Add($rel)
                $target = [IO.Path]::Combine($dest, $rel)
                if (-not $isNew -and (Test-SameFile $src $target)) { continue }
                Copy-ModFile $src $target
                $changes++
            }
            if (-not $isNew) {
                foreach ($file in (Get-StaleFiles $dest $repoFiles)) { Remove-ModPath $file; $changes++ }
            }
            Add-ModStatus $dest $mod.Name $isNew $oldVersion $changes
        }
    } finally { $script:Hasher.Dispose() }
    foreach ($r in $removedList) { $script:ModList.Add($r) }
    Save-ModNames $ModsPath ([string[]]@($repoMods | ForEach-Object { $_.Name }))
}

function Copy-ModFile([string]$Src, [string]$Target) {
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Target))
    # Clear read-only so the overwrite does not fail (Copy-Item -Force did this).
    if ([IO.File]::Exists($Target)) { [IO.File]::SetAttributes($Target, [IO.FileAttributes]::Normal) }
    [IO.File]::Copy($Src, $Target, $true)
}

# ---------- Per-file sync (only changed files are downloaded) ----------

# Repo paths come from the network; only plain relative paths are accepted.
function Test-SafeRepoPath([string]$Path) {
    if (-not $Path -or $Path.Length -gt 400) { return $false }
    foreach ($seg in $Path.Split('/')) {
        if (-not $seg -or $seg -eq '.' -or $seg -eq '..' -or $seg -match '[\\:*?"<>|\x00-\x1F]' -or $seg.EndsWith('.') -or $seg.EndsWith(' ')) { return $false }
    }
    return $true
}

function Get-RemoteTree([string]$Sha) {
    $t = Invoke-RestMethod -Uri "$RepoApi/git/trees/$($Sha)?recursive=1" -UseBasicParsing -TimeoutSec 20
    if ($t.truncated) { throw 'Repo file list is truncated.' }
    return , @($t.tree)
}

function Get-RawUrl([string]$Sha, [string]$Path) {
    $enc = ($Path.Split('/') | ForEach-Object { [Uri]::EscapeDataString($_) }) -join '/'
    return "$RepoRaw/$Sha/$enc"
}

function Add-HashBytes($Algo, [byte[]]$Bytes, [int]$Count) {
    [void]$Algo.TransformBlock($Bytes, 0, $Count, $null, 0)
}

# Git blob id: SHA1 of "blob <size>\0" + content, same as the ids in the repo tree.
function Get-GitBlobSha([string]$Path, [switch]$CrlfToLf) {
    $sha1 = $script:Sha1
    $sha1.Initialize()
    if ($CrlfToLf) {
        # Git working trees with autocrlf hold CRLF text; the blob was stored with LF.
        # Latin-1 maps every byte to one char and back, so the replace is byte exact.
        $latin1 = [Text.Encoding]::GetEncoding(28591)
        $body = $latin1.GetBytes($latin1.GetString([IO.File]::ReadAllBytes($Path)).Replace("`r`n", "`n"))
        $head = [Text.Encoding]::ASCII.GetBytes("blob $($body.Length)`0")
        Add-HashBytes $sha1 $head $head.Length
        [void]$sha1.TransformFinalBlock($body, 0, $body.Length)
    } else {
        $len = (New-Object IO.FileInfo $Path).Length
        $head = [Text.Encoding]::ASCII.GetBytes("blob $len`0")
        Add-HashBytes $sha1 $head $head.Length
        $s = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite')
        try {
            $chunk = New-Object byte[] 81920
            while (($n = $s.Read($chunk, 0, $chunk.Length)) -gt 0) { Add-HashBytes $sha1 $chunk $n }
        } finally { $s.Dispose() }
        [void]$sha1.TransformFinalBlock((New-Object byte[] 0), 0, 0)
    }
    return ([BitConverter]::ToString($sha1.Hash) -replace '-', '').ToLowerInvariant()
}

function Test-SameBlob([string]$Path, $Entry) {
    $f = New-Object IO.FileInfo $Path
    if (-not $f.Exists) { return $false }
    if ($f.Length -eq [long]$Entry.size -and (Get-GitBlobSha $Path) -eq $Entry.sha) { return $true }
    # Small text file with CRLF line ends (developer's own git checkout).
    if ($f.Length -gt [long]$Entry.size -and $f.Length -le 4MB) {
        return (Get-GitBlobSha $Path -CrlfToLf) -eq $Entry.sha
    }
    return $false
}

# Downloads one blob to a temp file, checks its git id, then moves it into place.
function Get-RepoFile($Wc, [string]$Sha, $Entry, [string]$Target, [string]$TempRoot) {
    $tmp = Join-Path $TempRoot ([guid]::NewGuid().ToString('N'))
    try {
        $Wc.DownloadFile((Get-RawUrl $Sha $Entry.path), $tmp)
        if ((Get-GitBlobSha $tmp) -ne $Entry.sha) { throw "Downloaded file does not match the repo: $($Entry.path)" }
        Copy-ModFile $tmp $Target
    } finally {
        if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
    }
}

# Returns $false (nothing changed on disk) when the zip download should be used instead.
function Sync-ModsIncremental([string]$Sha, [string]$ModsPath, [string]$GameDir, [string]$TempRoot) {
    $tree = Get-RemoteTree $Sha

    $byMod = New-Object 'System.Collections.Generic.Dictionary[string, System.Collections.Generic.List[object]]' ([StringComparer]::OrdinalIgnoreCase)
    $scriptEntry = $null
    foreach ($e in $tree) {
        # Plain files only: no folders, symlinks (120000) or submodules.
        if ($e.type -ne 'blob' -or $e.mode -eq '120000') { continue }
        $p = [string]$e.path
        if ([string]$e.sha -notmatch '^[0-9a-f]{40}$') { continue }
        if (-not (Test-SafeRepoPath $p)) { Write-Host "Skipped unsafe repo path: $p" -ForegroundColor Yellow; continue }
        $slash = $p.IndexOf('/')
        if ($slash -lt 0) {
            if ($p -eq $ScriptName) { $scriptEntry = $e }
            continue
        }
        $mod = $p.Substring(0, $slash)
        if ($mod.StartsWith('.') -or $RootFiles -contains $mod) { continue }
        if (-not $byMod.ContainsKey($mod)) { $byMod[$mod] = New-Object System.Collections.Generic.List[object] }
        $byMod[$mod].Add($e)
    }
    if ($byMod.Count -eq 0) { throw 'Repo file list has no mods.' }
    $modNames = [string[]]@($byMod.Keys | Sort-Object)

    $script:Sha1 = [Security.Cryptography.SHA1]::Create()
    try {
        # Plan first; nothing is written until we know the per-file route is worth it.
        $plans = New-Object System.Collections.Generic.List[object]
        $fileCount = 0; $bytes = [long]0
        foreach ($name in $modNames) {
            $dest = Join-Path $ModsPath $name
            $destFull = [IO.Path]::GetFullPath($dest).TrimEnd('\') + '\'
            $isNew = -not [IO.Directory]::Exists($dest)
            $get = New-Object System.Collections.Generic.List[object]
            $repoFiles = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
            foreach ($e in $byMod[$name]) {
                $rel = $e.path.Substring($name.Length + 1).Replace('/', '\')
                [void]$repoFiles.Add($rel)
                $target = [IO.Path]::Combine($dest, $rel)
                if (-not [IO.Path]::GetFullPath($target).StartsWith($destFull, [StringComparison]::OrdinalIgnoreCase)) { continue }
                if (-not $isNew -and (Test-SameBlob $target $e)) { continue }
                $get.Add([pscustomobject]@{ Entry = $e; Target = $target })
                $bytes += [long]$e.size
            }
            $staleFiles = if ($isNew) { , (New-Object System.Collections.Generic.List[string]) } else { Get-StaleFiles $dest $repoFiles }
            $oldVersion = if ($isNew) { $null } else { Get-ModVersion $dest }
            $plans.Add([pscustomobject]@{ Name = $name; Dest = $dest; IsNew = $isNew; Get = $get; Stale = $staleFiles; OldVersion = $oldVersion })
            $fileCount += $get.Count
        }
        if ($fileCount -gt $MaxPerFileDownloads) {
            Write-Host "$fileCount files changed; using the full download." -ForegroundColor Yellow
            return $false
        }

        $repoNames = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($n in $modNames) { [void]$repoNames.Add($n) }
        Initialize-ModList
        $removedList = Remove-OldMods $repoNames $ModsPath

        if ($fileCount) { Write-Host ("Downloading {0} changed files ({1:N1} MB) ..." -f $fileCount, ($bytes / 1MB)) }
        else { Write-Host 'No changed files to download.' -ForegroundColor Cyan }

        $wc = New-Object System.Net.WebClient
        $wc.Headers['User-Agent'] = 'pull-mods-lasted'
        try {
            foreach ($plan in $plans) {
                if ($plan.IsNew) { [void][IO.Directory]::CreateDirectory($plan.Dest) }
                foreach ($g in $plan.Get) { Get-RepoFile $wc $Sha $g.Entry $g.Target $TempRoot }
                foreach ($file in $plan.Stale) { Remove-ModPath $file }
                Add-ModStatus $plan.Dest $plan.Name $plan.IsNew $plan.OldVersion ($plan.Get.Count + $plan.Stale.Count)
            }

            # Keep a local copy for the Steam launch option; same commit and trust level as the mod DLLs.
            if ($scriptEntry) {
                $localScript = Join-Path $GameDir $ScriptName
                try { if (-not (Test-SameBlob $localScript $scriptEntry)) { Get-RepoFile $wc $Sha $scriptEntry $localScript $TempRoot } }
                catch { Write-Host "Cannot save $ScriptName to game folder: $($_.Exception.Message)" -ForegroundColor Yellow }
            }
        } finally { $wc.Dispose() }
    } finally { $script:Sha1.Dispose() }

    foreach ($r in $removedList) { $script:ModList.Add($r) }
    Save-ModNames $ModsPath $modNames
    return $true
}

# ---------- Steam launch options ----------

function ConvertFrom-Vdf([string]$Text) {
    # Node = ArrayList of @{Key; Value}; Value is a raw (escaped) string or a child node.
    $root = New-Object System.Collections.ArrayList
    $stack = New-Object System.Collections.Stack
    $cur = $root
    $key = $null
    foreach ($m in [regex]::Matches($Text, '"((?:[^"\\]|\\.)*)"|([{}])')) {
        if ($m.Groups[2].Success) {
            if ($m.Value -eq '{') {
                if ($null -eq $key) { throw 'Invalid VDF: block without key.' }
                $child = New-Object System.Collections.ArrayList
                [void]$cur.Add([pscustomobject]@{ Key = $key; Value = $child })
                $stack.Push($cur); $cur = $child; $key = $null
            } else {
                if ($stack.Count -eq 0) { throw 'Invalid VDF: unbalanced braces.' }
                $cur = $stack.Pop()
            }
        } elseif ($null -eq $key) {
            $key = $m.Groups[1].Value
        } else {
            [void]$cur.Add([pscustomobject]@{ Key = $key; Value = $m.Groups[1].Value })
            $key = $null
        }
    }
    if ($stack.Count -ne 0) { throw 'Invalid VDF: unbalanced braces.' }
    return , $root
}

function ConvertTo-Vdf($Node) {
    $sb = New-Object System.Text.StringBuilder
    Write-VdfNode $sb $Node 0
    return $sb.ToString()
}

function Write-VdfNode($Sb, $Node, [int]$Depth) {
    $ind = "`t" * $Depth
    foreach ($e in $Node) {
        if ($e.Value -is [System.Collections.ArrayList]) {
            [void]$Sb.Append("$ind`"$($e.Key)`"`n$ind{`n")
            Write-VdfNode $Sb $e.Value ($Depth + 1)
            [void]$Sb.Append("$ind}`n")
        } else {
            [void]$Sb.Append("$ind`"$($e.Key)`"`t`t`"$($e.Value)`"`n")
        }
    }
}

function Get-VdfNode($Node, [string]$Key, [switch]$Create) {
    foreach ($e in $Node) {
        if ($e.Key -ieq $Key -and $e.Value -is [System.Collections.ArrayList]) { return , $e.Value }
    }
    if (-not $Create) { return $null }
    $child = New-Object System.Collections.ArrayList
    [void]$Node.Add([pscustomobject]@{ Key = $Key; Value = $child })
    return , $child
}

function Get-SteamAppNode($Vdf, [switch]$Create) {
    $n = $Vdf
    foreach ($k in @('UserLocalConfigStore', 'Software', 'Valve', 'Steam')) {
        $n = Get-VdfNode $n $k
        if ($null -eq $n) { return $null }
    }
    $apps = Get-VdfNode $n 'apps' -Create:$Create
    if ($null -eq $apps) { return $null }
    $app = Get-VdfNode $apps $SteamAppId -Create:$Create
    if ($null -eq $app) { return $null }
    return , $app
}

function Test-LaunchOptionsSet($AppNode, [string]$Pattern) {
    if ($null -eq $AppNode) { return $false }
    foreach ($e in $AppNode) {
        if ($e.Key -ieq 'LaunchOptions' -and $e.Value -is [string] -and $e.Value -match $Pattern) { return $true }
    }
    return $false
}

function Wait-SteamExit([int]$Seconds) {
    for ($i = 0; $i -lt $Seconds; $i++) {
        if (-not (Get-Process -Name 'steam' -ErrorAction SilentlyContinue)) { return $true }
        Start-Sleep -Seconds 1
    }
    return $false
}

function Set-SteamLaunchOptions([string]$GameDir) {
    Write-Step 'Steam launch options'
    $steamRoot = Get-SteamRoot
    $smapiExe = Join-Path $GameDir 'StardewModdingAPI.exe'
    if (-not $steamRoot -or $GameDir -notmatch '\\steamapps\\common\\') { Write-Host 'Not a Steam install. Skipped.'; return $false }
    if (-not (Test-Path -LiteralPath $smapiExe)) { Write-Host 'StardewModdingAPI.exe not found. Skipped.' -ForegroundColor Yellow; return $false }

    # Prefer the -Launch wrapper (auto-update on Play); fall back to plain SMAPI if the local script is missing.
    $localScript = Join-Path $GameDir $ScriptName
    if (Test-Path -LiteralPath $localScript) {
        $wantRaw = 'powershell -NoProfile -ExecutionPolicy Bypass -File "' + $localScript + '" -Launch %command%'
        # Exact match on the escaped VDF value; any other existing option is replaced.
        $setPattern = '^' + [regex]::Escape($wantRaw.Replace('\', '\\').Replace('"', '\"')) + '$'
    } else {
        $wantRaw = '"' + $smapiExe + '" %command%'
        $setPattern = 'StardewModdingAPI\.exe|pull-mods-lasted\.ps1'
    }

    $configs = @(Get-ChildItem -Path (Join-Path $steamRoot 'userdata\*\config\localconfig.vdf') -File -ErrorAction SilentlyContinue)
    if (-not $configs) { Write-Host 'No Steam user config found. Skipped.' -ForegroundColor Yellow; return $false }

    $pending = @()
    foreach ($cfg in $configs) {
        try {
            $app = Get-SteamAppNode (ConvertFrom-Vdf ([IO.File]::ReadAllText($cfg.FullName)))
            if (-not (Test-LaunchOptionsSet $app $setPattern)) { $pending += $cfg }
        } catch { Write-Host "Cannot read $($cfg.FullName): $($_.Exception.Message)" -ForegroundColor Yellow }
    }
    if (-not $pending) { Write-Host 'Launch options already set.' -ForegroundColor Cyan; return $false }

    # Steam rewrites localconfig.vdf on exit, so it must be closed before editing.
    $restartSteam = $false
    if (Get-Process -Name 'steam' -ErrorAction SilentlyContinue) {
        Write-Host 'Closing Steam to update launch options...' -ForegroundColor Yellow
        $steamExe = Join-Path $steamRoot 'steam.exe'
        Start-Process -FilePath $steamExe -ArgumentList '-shutdown'
        if (-not (Wait-SteamExit 30)) {
            # Graceful shutdown stuck (e.g. dialog open); force close Steam and its helpers.
            Write-Host 'Steam did not close in time. Forcing it to close...' -ForegroundColor Yellow
            Get-Process -Name 'steam', 'steamwebhelper', 'steamservice' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
            if (-not (Wait-SteamExit 15)) { Write-Host 'Cannot close Steam. Launch options not changed.' -ForegroundColor Yellow; return $false }
        }
        Start-Sleep -Seconds 2
        $restartSteam = $true
    }

    $want = $wantRaw.Replace('\', '\\').Replace('"', '\"')
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    foreach ($cfg in $pending) {
        try {
            $vdf = ConvertFrom-Vdf ([IO.File]::ReadAllText($cfg.FullName))
            $app = Get-SteamAppNode $vdf -Create
            if ($null -eq $app) { Write-Host "Unexpected format in $($cfg.FullName). Skipped." -ForegroundColor Yellow; continue }
            if (Test-LaunchOptionsSet $app $setPattern) { continue }

            $entry = $app | Where-Object { $_.Key -ieq 'LaunchOptions' } | Select-Object -First 1
            if ($entry) { $entry.Value = $want }
            else { [void]$app.Add([pscustomobject]@{ Key = 'LaunchOptions'; Value = $want }) }

            Copy-Item -LiteralPath $cfg.FullName -Destination "$($cfg.FullName).bak-$stamp" -Force
            [IO.File]::WriteAllText($cfg.FullName, (ConvertTo-Vdf $vdf), (New-Object System.Text.UTF8Encoding $false))
            Write-Host "Launch options set: $wantRaw" -ForegroundColor Green
        } catch { Write-Host "Cannot update $($cfg.FullName): $($_.Exception.Message)" -ForegroundColor Yellow }
    }
    return $restartSteam
}

function Open-SteamUrl([string]$Url) {
    # explorer.exe launches Steam as the normal user even when this script is elevated.
    Start-Process -FilePath 'explorer.exe' -ArgumentList $Url
}

# ---------- Main ----------

$exitCode = 0
$gameDir = $null
if (-not $ModsPath -and $Launch -and $GameArgs -and (Test-Path -LiteralPath $GameArgs[0] -PathType Leaf) -and
    (Test-GameDir (Split-Path -Parent $GameArgs[0]))) {
    # Steam %command% starts with the game exe path.
    $gameDir = Split-Path -Parent $GameArgs[0]
    $ModsPath = Join-Path $gameDir 'Mods'
} elseif ($ModsPath) {
    $gameDir = Split-Path -Parent $ModsPath
    if (-not (Test-Path -LiteralPath $gameDir)) {
        Stop-WithError "Stardew Valley folder not found: $gameDir"
    }
} else {
    Write-Host 'Looking for Stardew Valley...'
    $gameDir = Find-GameDir
    if (-not $gameDir) { $gameDir = Select-GameDir }
    if (-not $gameDir) { Stop-WithError 'Stardew Valley folder not found or invalid folder selected.' }
    $ModsPath = Join-Path $gameDir 'Mods'
}
Write-Host "Game folder: $gameDir"

$gameProcs = @(Get-Process -Name 'Stardew Valley', 'StardewModdingAPI' -ErrorAction SilentlyContinue)
if ($gameProcs -and $Launch) {
    Write-Host 'Stardew Valley is already running. Update skipped.' -ForegroundColor Yellow
    exit (Start-Game)
}
if ($gameProcs) {
    Write-Host 'Stardew Valley is running and will be closed in 5 seconds (unsaved progress is lost). Press Ctrl+C to cancel.' -ForegroundColor Yellow
    Start-Sleep -Seconds 5
    $gameProcs | Stop-Process -Force -ErrorAction SilentlyContinue
    $gameProcs | Wait-Process -Timeout 30 -ErrorAction SilentlyContinue
    if (Get-Process -Name 'Stardew Valley', 'StardewModdingAPI' -ErrorAction SilentlyContinue) {
        Stop-WithError 'Cannot close Stardew Valley. Close the game and run again.'
    }
    Write-Host 'Game closed.'
}

if (-not (Test-Path -LiteralPath $ModsPath)) {
    try { New-Item -ItemType Directory -Path $ModsPath | Out-Null } catch { }
}

# Program Files may need elevation; relaunch as admin when the folders are not writable.
if (-not ((Test-Path -LiteralPath $ModsPath) -and (Test-Writable $ModsPath) -and (Test-Writable $gameDir))) {
    if ($Launch) {
        # Ask for admin only when the repo has a new commit, not on every Play.
        $newSha = if ($UpdateOnly -or -not $PSCommandPath) { $null } else { Get-RemoteSha }
        if (-not $newSha -or $newSha -eq (Get-LocalSha $gameDir)) {
            Write-Host "No write access to $gameDir. Update skipped." -ForegroundColor Yellow
            exit (Start-Game)
        }
        Write-Host 'New mods update needs write access. Requesting Administrator...' -ForegroundColor Yellow
        $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-ModsPath', "`"$ModsPath`"", '-Branch', $Branch, '-Launch', '-UpdateOnly')
        if ($SkipSmapi) { $argList += '-SkipSmapi' }
        try { Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs -Wait }
        catch { Write-Host "Update skipped: $($_.Exception.Message)" -ForegroundColor Yellow }
        exit (Start-Game)
    }
    if (Test-IsAdmin) { Stop-WithError "Cannot write to $gameDir." }
    Write-Host 'No write access to game folder. Relaunching as Administrator...' -ForegroundColor Yellow
    $extra = @()
    if ($SkipSmapi) { $extra += '-SkipSmapi' }
    if ($SkipValidate) { $extra += '-SkipValidate' }
    $scriptFile = $PSCommandPath
    $selfTemp = $null
    if (-not $scriptFile) {
        # Running from memory (irm | iex): save a temp copy and relaunch with -File.
        # -EncodedCommand is avoided because antivirus heuristics flag it.
        $selfUrl = "https://raw.githubusercontent.com/jarps9977/stardew-mods-builded/$Branch/$ScriptName"
        $selfTemp = Join-Path ([IO.Path]::GetTempPath()) "stardew-mods-$([guid]::NewGuid().ToString('N'))"
        try {
            New-Item -ItemType Directory -Path $selfTemp | Out-Null
            $scriptFile = Join-Path $selfTemp $ScriptName
            Invoke-WebRequest -Uri $selfUrl -OutFile $scriptFile -UseBasicParsing
        } catch {
            Remove-Item -LiteralPath $selfTemp -Recurse -Force -ErrorAction SilentlyContinue
            Stop-WithError "Cannot download $selfUrl : $($_.Exception.Message)"
        }
    }
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$scriptFile`"", '-ModsPath', "`"$ModsPath`"", '-Branch', $Branch) + $extra
    try { Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -Verb RunAs -Wait }
    finally { if ($selfTemp) { Remove-Item -LiteralPath $selfTemp -Recurse -Force -ErrorAction SilentlyContinue } }
    return
}

$tempRoot = Join-Path ([IO.Path]::GetTempPath()) "stardew-mods-$([guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Path $tempRoot | Out-Null

try {
    if (-not $SkipSmapi) {
        try { Install-Smapi $gameDir $tempRoot }
        catch {
            Write-Host "SMAPI step failed: $($_.Exception.Message)" -ForegroundColor Red
            $exitCode = 1
        }
    }

    Write-Step 'Download'
    $remoteSha = Get-RemoteSha
    $doSync = $true
    if ($Launch) {
        if (-not $remoteSha) {
            Write-Host 'Mods update skipped.' -ForegroundColor Yellow
            $doSync = $false
            $exitCode = 1
        } elseif ($remoteSha -eq (Get-LocalSha $gameDir)) {
            Write-Host "Mods are up to date ($($remoteSha.Substring(0, 7)))." -ForegroundColor Cyan
            $doSync = $false
            try { Add-InstalledModList $ModsPath; Write-ModList }
            catch { Write-Host "Cannot list mods: $($_.Exception.Message)" -ForegroundColor Yellow }
        }
    }

    if ($doSync) {
        # Per-file first: only changed files are downloaded. Any failure falls back to the full zip,
        # which also repairs a half-finished per-file update.
        $synced = $false
        if ($remoteSha) {
            Write-Host "Checking mods ($($remoteSha.Substring(0, 7))) ..."
            try { $synced = Sync-ModsIncremental $remoteSha $ModsPath $gameDir $tempRoot }
            catch { Write-Host "Per-file update failed: $($_.Exception.Message) Using the full download." -ForegroundColor Yellow }
        }

        if (-not $synced) {
            # Download the exact commit that was checked so the saved SHA matches the files.
            $zipUrl = if ($remoteSha) { "https://github.com/jarps9977/stardew-mods-builded/archive/$remoteSha.zip" } else { $RepoZipUrl }
            Write-Host $(if ($remoteSha) { "Downloading all mods ($($remoteSha.Substring(0, 7))) ..." } else { 'Downloading all mods ...' })
            $zipPath = Join-Path $tempRoot 'repo.zip'
            Save-Url $zipUrl $zipPath
            $extractDir = Join-Path $tempRoot 'extract'
            Expand-Zip $zipPath $extractDir
            $srcRoot = Get-ChildItem -LiteralPath $extractDir -Directory | Select-Object -First 1
            if (-not $srcRoot) { throw 'Downloaded archive is empty.' }

            Sync-Mods $srcRoot.FullName $ModsPath

            # Keep a local copy for the Steam launch option; same commit and trust level as the mod DLLs.
            $srcScript = Join-Path $srcRoot.FullName $ScriptName
            if (Test-Path -LiteralPath $srcScript) {
                try { Copy-Item -LiteralPath $srcScript -Destination (Join-Path $gameDir $ScriptName) -Force }
                catch { Write-Host "Cannot save $ScriptName to game folder: $($_.Exception.Message)" -ForegroundColor Yellow }
            }
        }

        Write-ModList
        # Elevated child window closes right after; keep the list readable for a moment.
        if ($UpdateOnly -and $script:ModsChanged) { Start-Sleep -Seconds 5 }

        $shaFile = Join-Path $gameDir $ShaFileName
        if ($remoteSha) { [IO.File]::WriteAllText($shaFile, $remoteSha) }
        elseif (Test-Path -LiteralPath $shaFile) { Remove-Item -LiteralPath $shaFile -Force }
    }

    $restartSteam = $false
    if (-not $Launch) {
        try { $restartSteam = Set-SteamLaunchOptions $gameDir }
        catch { Write-Host "Launch options step failed: $($_.Exception.Message)" -ForegroundColor Yellow }
    }

    if ($gameDir -match '\\steamapps\\common\\') {
        if (-not $SkipValidate) {
            Write-Step 'Steam verify'
            Write-Host 'Asking Steam to verify game files (see Steam window)...'
            Open-SteamUrl "steam://validate/$SteamAppId"
        } elseif ($restartSteam) {
            Open-SteamUrl 'steam://open/main'
        }
    }

    Write-Host ''
    if ($exitCode) { Write-Host 'Done with warnings.' -ForegroundColor Yellow }
    else           { Write-Host 'Done.' -ForegroundColor Green }
}
catch {
    Write-Host "FAILED: $($_.Exception.Message)" -ForegroundColor Red
    $exitCode = 1
}
finally {
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

if ($Launch) { exit (Start-Game) }
if (-not $NoPause) { Read-Host 'Press Enter to close' | Out-Null }
if ($exitCode) { exit $exitCode }
