<#
.SYNOPSIS
    Batch-exports printable STL files from cad/miso_enclosure.scad using OpenSCAD CLI.
.DESCRIPTION
    Exports both 45-degree glass plate and 30mm prism cube front body variants,
    plus the top display bezel, battery isolation floor, and rear hatch into cad/stl/.
#>

$ErrorActionPreference = "Stop"

$CadDir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$ScadFile = Join-Path $CadDir "miso_enclosure.scad"
$StlDir   = Join-Path $CadDir "stl"

# Locate OpenSCAD CLI (prefer openscad.com on Windows for console output/sync wait)
$OpenScadExe = $null
$Cmd = Get-Command "openscad.com" -ErrorAction SilentlyContinue
if (-not $Cmd) {
    $Cmd = Get-Command "openscad" -ErrorAction SilentlyContinue
}
if ($Cmd) {
    $OpenScadExe = $Cmd.Source
} else {
    $Candidates = @(
        (Join-Path $CadDir "openscad_bin\OpenSCAD-2021.01\openscad.com"),
        (Join-Path $CadDir "openscad_bin\openscad.com"),
        (Join-Path $CadDir "openscad_bin\OpenSCAD-2021.01-x86-64\openscad.com"),
        "C:\Program Files\OpenSCAD\openscad.com",
        "C:\Program Files (x86)\OpenSCAD\openscad.com",
        (Join-Path $CadDir "openscad_bin\OpenSCAD-2021.01\openscad.exe"),
        (Join-Path $CadDir "openscad_bin\openscad.exe")
    )
    foreach ($Path in $Candidates) {
        if (Test-Path $Path) {
            $OpenScadExe = $Path
            break
        }
    }
}

if (-not $OpenScadExe) {
    Write-Error "OpenSCAD executable not found. Install OpenSCAD (e.g. winget install --id=OpenSCAD.OpenSCAD -e) and re-run."
    exit 1
}

if (-not (Test-Path $StlDir)) {
    New-Item -ItemType Directory -Force -Path $StlDir | Out-Null
}

$Exports = @(
    @{ Name = "miso_front_body_plate.stl"; Optic = 0; PartId = 1 },
    @{ Name = "miso_front_body_prism.stl"; Optic = 1; PartId = 1 },
    @{ Name = "miso_top_bezel.stl";        Optic = 0; PartId = 2 },
    @{ Name = "miso_display_mask.stl";     Optic = 0; PartId = 3 },
    @{ Name = "miso_battery_floor.stl";    Optic = 0; PartId = 4 },
    @{ Name = "miso_rear_hatch.stl";       Optic = 0; PartId = 5 }
)

Write-Host "Using OpenSCAD: $OpenScadExe"
foreach ($Item in $Exports) {
    $OutFile = Join-Path $StlDir $Item.Name
    Write-Host "Exporting $($Item.Name) (OPTIC_TYPE=$($Item.Optic), PART=$($Item.PartId))..."
    & $OpenScadExe -o $OutFile -D "OPTIC_TYPE=$($Item.Optic)" -D "PART=$($Item.PartId)" $ScadFile
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to export $($Item.Name)"
        exit 1
    }
}

# Also export Miso Gift Box options
$GiftBoxScad = Join-Path $CadDir "miso_gift_box.scad"
if (Test-Path $GiftBoxScad) {
    $BoxExports = @(
        @{ Name = "miso_giftbox_tray.stl"; PartId = 1 },
        @{ Name = "miso_giftbox_lid.stl";  PartId = 2 }
    )
    foreach ($Item in $BoxExports) {
        $OutFile = Join-Path $StlDir $Item.Name
        Write-Host "Exporting $($Item.Name) (PART=$($Item.PartId))..."
        & $OpenScadExe -o $OutFile -D "PART=$($Item.PartId)" $GiftBoxScad
    }
}

$OnePieceScad = Join-Path $CadDir "miso_1piece_box.scad"
if (Test-Path $OnePieceScad) {
    $OutFile = Join-Path $StlDir "miso_1piece_box.stl"
    Write-Host "Exporting miso_1piece_box.stl..."
    & $OpenScadExe -o $OutFile $OnePieceScad
}

Write-Host "All STL exports complete in: $StlDir"
