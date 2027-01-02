<#
.SYNOPSIS
    Reads the facts of a vswhere release that its files tell, for the SBOM.

.DESCRIPTION
    Writes a flat JSON object of SbomMark decoration variables (pack/vswhere.decoration.yaml):
    - from vswhere.exe (the PE headers): the linker version and the DLLs that it imports. The executable must be a
      32-bit x86 program (the package ships it as win-x86) that imports no Visual C++ or Universal C runtime DLL
      (vswhere builds with /MT, so the runtime is linked statically) and not the DLL of the Setup Configuration
      package (vswhere compiles its header only), and that imports no DLL outside a reviewed list of Windows system
      DLLs, because the SBOM says so;
    - from src/vswhere.lib/packages.config at the release tag: the version of
      Microsoft.VisualStudio.Setup.Configuration.Native, whose header vswhere compiles;
    - the commit of the release tag, which must be a full commit hash.
    A file that no longer has the expected form fails the script, so a vswhere update that changes how it is built is
    noticed instead of producing a stale SBOM.

.PARAMETER Executable
    The downloaded vswhere.exe.

.PARAMETER PackagesConfig
    src/vswhere.lib/packages.config of the vswhere source at the release tag.

.PARAMETER TagCommit
    The commit that the release tag names (git ls-remote).

.PARAMETER Output
    The JSON file to write.
#>
param(
    [Parameter(Mandatory)] [string] $Executable,
    [Parameter(Mandatory)] [string] $PackagesConfig,
    [Parameter(Mandatory)] [string] $TagCommit,
    [Parameter(Mandatory)] [string] $Output
)

$ErrorActionPreference = 'Stop'

$bytes = [System.IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Executable))

function Get-UInt16([int] $Offset) { return [BitConverter]::ToUInt16($bytes, $Offset) }
function Get-UInt32([int] $Offset) { return [BitConverter]::ToUInt32($bytes, $Offset) }

# The PE headers: the COFF header follows the 'PE\0\0' signature that e_lfanew (offset 0x3C) points at
if ((Get-UInt16 0) -ne 0x5A4D) { throw "$Executable is not a PE file (no MZ header)" }
$pe = Get-UInt32 0x3C
if ((Get-UInt32 $pe) -ne 0x00004550) { throw "$Executable is not a PE file (no PE signature)" }
$machine = Get-UInt16 ($pe + 4)
if ($machine -ne 0x14C) { throw ("$Executable is not an x86 program (machine 0x{0:X})" -f $machine) }
$sectionCount = Get-UInt16 ($pe + 6)
$optional = $pe + 24
$optionalSize = Get-UInt16 ($pe + 20)
if ((Get-UInt16 $optional) -ne 0x10B) { throw "$Executable has no PE32 optional header" }
$linker = '{0}.{1}' -f $bytes[$optional + 2], $bytes[$optional + 3]

# The file offset of a relative virtual address, from the section table that follows the optional header
$sections = $optional + $optionalSize
function Get-Offset([uint32] $Rva) {
    for ($i = 0; $i -lt $sectionCount; $i++) {
        $section = $sections + 40 * $i
        $address = Get-UInt32 ($section + 12)
        $size = [Math]::Max((Get-UInt32 ($section + 8)), (Get-UInt32 ($section + 16)))
        if ($Rva -ge $address -and $Rva -lt $address + $size) {
            return [int]($Rva - $address + (Get-UInt32 ($section + 20)))
        }
    }
    throw ("RVA 0x{0:X} of $Executable is in no section" -f $Rva)
}

function Get-String([uint32] $Rva) {
    $start = Get-Offset $Rva
    $end = [Array]::IndexOf($bytes, [byte]0, $start)
    return [System.Text.Encoding]::ASCII.GetString($bytes, $start, $end - $start)
}

# The DLL names of an import directory: data directory 1 (imports, 20-byte descriptors with the name at offset 12)
# or 13 (delay imports, 32-byte descriptors with the name at offset 4); a descriptor of zeros ends the list.
function Get-Imports([int] $Directory, [int] $Size, [int] $NameOffset) {
    $rva = Get-UInt32 ($optional + 96 + 8 * $Directory)
    if ($rva -eq 0) { return @() }
    $names = @()
    for ($descriptor = Get-Offset $rva; (Get-UInt32 ($descriptor + $NameOffset)) -ne 0; $descriptor += $Size) {
        $names += Get-String (Get-UInt32 ($descriptor + $NameOffset))
    }
    return $names
}

$imports = @(Get-Imports 1 20 12) + @(Get-Imports 13 32 4)
if ($imports.Count -eq 0) { throw "$Executable imports no DLL: the import table was not read" }
$runtime = @($imports | Where-Object { $_ -match '^(vcruntime|msvcp|msvcr|ucrtbase|concrt|vccorlib)|^api-ms-win-crt-' })
if ($runtime.Count -gt 0) {
    throw "$Executable imports the C runtime ($($runtime -join ', ')): it no longer links the runtime statically"
}
if ($imports -match '^Microsoft\.VisualStudio\.Setup\.Configuration') {
    throw "$Executable imports the Setup Configuration DLL: it no longer only compiles the header of the package"
}

# The SBOM says that vswhere.exe imports only Windows system DLLs, which the package does not ship. Each entry is a
# DLL of Windows itself (in %SystemRoot%\System32, or SysWOW64 for x86, documented in the Windows API reference with
# that DLL as its library). Review a new import before adding it here: a DLL that Windows does not provide must be a
# component of the SBOM instead.
$systemDlls = @(
    'ADVAPI32.dll' # Advanced Windows 32 Base API: the registry (RegOpenKeyExW, RegQueryValueExW)
    'KERNEL32.dll' # Windows base API: processes, files, memory and the console
    'ole32.dll'    # COM runtime: creates the Setup Configuration server (CoInitialize, CoCreateInstance)
    'OLEAUT32.dll' # OLE Automation: BSTR, VARIANT and SAFEARRAY of the COM interfaces (imported by ordinal)
    'USER32.dll'   # Windows user API: the string resources of the messages (LoadStringW)
    'VERSION.dll'  # Version API: the version resources of files (GetFileVersionInfoW, VerQueryValueW)
)
$unknown = @($imports | Where-Object { $_ -notin $systemDlls })
if ($unknown.Count -gt 0) {
    throw "$Executable imports DLLs outside the reviewed Windows system DLLs ($($unknown -join ', ')): review them"
}

# The version of the Setup Configuration package that the vswhere library project restores
[xml] $config = Get-Content -LiteralPath $PackagesConfig -Raw
$setup = $config.packages.package | Where-Object { $_.id -eq 'Microsoft.VisualStudio.Setup.Configuration.Native' }
if (-not $setup) { throw "$PackagesConfig does not list Microsoft.VisualStudio.Setup.Configuration.Native" }

if ($TagCommit -notmatch '^[0-9a-f]{40}$') { throw "'$TagCommit' is not a commit hash" }

$facts = [ordered]@{
    'vswhere-commit'              = $TagCommit
    'vswhere-linker-version'      = $linker
    'vswhere-imports'             = ($imports | Sort-Object -Unique) -join ', '
    'setup-configuration-version' = $setup.version
}

$facts | ConvertTo-Json | Set-Content -LiteralPath $Output -Encoding utf8NoBOM
$facts | Format-Table -AutoSize | Out-String | Write-Host
