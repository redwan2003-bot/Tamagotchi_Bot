# =============================================================================
# Miso Enclosure — Automated 5-Gate Verification & STL Export Pipeline
# =============================================================================

$python = "E:\necessary_soft\Python311\python.exe"
$script = "$PSScriptRoot\run_export_all.py"

if (Test-Path $python) {
    & $python $script
} else {
    python $script
}
