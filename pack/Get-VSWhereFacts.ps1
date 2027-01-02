<#
.SYNOPSIS
    Reads the facts that a vswhere release states in its files, for the SBOM.

.DESCRIPTION
    Writes a flat JSON object of SbomMark decoration variables (pack/vswhere.decoration.yaml):
    - from vswhere.exe (its PE import table): the DLLs that it imports. The executable must be a 32-bit x86 program
      (the package ships it as win-x86) that imports no DLL outside a reviewed list of Windows system DLLs, because
      the SBOM says so;
    - the commit of the release tag, which must be a full commit hash.
    Only what the release states is read; what it does not state (what vswhere links or compiles in) is not deduced,
    and the SBOM records it as a gap. A file that no longer has the expected form fails the script, so a vswhere
    update that changes what it imports is noticed instead of producing a stale SBOM.

.PARAMETER Executable
    The downloaded vswhere.exe.

.PARAMETER TagCommit
    The commit that the release tag names (git ls-remote).

.PARAMETER Output
    The JSON file to write.
#>
param(
    [Parameter(Mandatory)] [string] $Executable,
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

# The SBOM says that vswhere.exe imports only Windows system DLLs, which the package does not ship. Each entry is a
# DLL of Windows itself (in %SystemRoot%\System32, or SysWOW64 for x86, documented in the Windows API reference with
# that DLL as its library). Review a new import before adding it here: a DLL that Windows does not provide must be a
# component of the SBOM instead. The comments name the functions that vswhere 3.1.7 imports from each DLL.
$systemDlls = @(
    'ADVAPI32.dll' # Advanced Windows 32 Base API (RegOpenKeyExW, RegQueryValueExW)
    'KERNEL32.dll' # Windows base API
    'ole32.dll'    # COM and OLE API (CoInitialize, CoCreateInstance, OleRun, CoUninitialize)
    'OLEAUT32.dll' # OLE Automation API (imported by ordinal)
    'USER32.dll'   # Windows user API (LoadStringW)
    'VERSION.dll'  # Version information API (GetFileVersionInfoSizeW, GetFileVersionInfoW, VerQueryValueW)
)
$unknown = @($imports | Where-Object { $_ -notin $systemDlls })
if ($unknown.Count -gt 0) {
    throw "$Executable imports DLLs outside the reviewed Windows system DLLs ($($unknown -join ', ')): review them"
}


if ($TagCommit -notmatch '^[0-9a-f]{40}$') { throw "'$TagCommit' is not a commit hash" }

$facts = [ordered]@{
    'vswhere-commit'  = $TagCommit
    'vswhere-imports' = ($imports | Sort-Object -Unique) -join ', '
}

$facts | ConvertTo-Json | Set-Content -LiteralPath $Output -Encoding utf8NoBOM
$facts | Format-Table -AutoSize | Out-String | Write-Host
