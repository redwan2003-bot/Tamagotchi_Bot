import subprocess
import os
import sys
import struct
from pathlib import Path

OPENSCAD = r"E:\Customer Projects\cad\openscad_bin\OpenSCAD-2021.01\openscad.com"
CAD_DIR = Path(r"E:\Customer Projects\cad")
EXPORTS_DIR = Path(r"E:\Customer Projects\exports")
SCAD_FILE = CAD_DIR / "miso_enclosure.scad"

def get_stl_bounds(stl_path):
    with open(stl_path, "rb") as f:
        f.seek(80)
        num_triangles = struct.unpack("<I", f.read(4))[0]
        if num_triangles == 0:
            return None
        xs, ys, zs = [], [], []
        for _ in range(num_triangles):
            data = f.read(50)
            v1 = struct.unpack("<3f", data[12:24])
            v2 = struct.unpack("<3f", data[24:36])
            v3 = struct.unpack("<3f", data[36:48])
            for v in (v1, v2, v3):
                xs.append(v[0])
                ys.append(v[1])
                zs.append(v[2])
    return {
        "triangles": num_triangles,
        "x": (min(xs), max(xs), max(xs) - min(xs)),
        "y": (min(ys), max(ys), max(ys) - min(ys)),
        "z": (min(zs), max(zs), max(zs) - min(zs)),
        "size_kb": os.path.getsize(stl_path) / 1024.0
    }

def check_intersections():
    pairs = [
        ("outer_shell_assembled", "optical_insert_assembled", "outer_vs_optical"),
        ("outer_shell_assembled", "tft_mask_plate_assembled", "outer_vs_mask"),
        ("outer_shell_assembled", "rear_hatch_assembled", "outer_vs_hatch"),
        ("optical_insert_assembled", "tft_mask_plate_assembled", "optical_vs_mask"),
        ("optical_insert_assembled", "rear_hatch_assembled", "optical_vs_hatch"),
        ("tft_mask_plate_assembled", "rear_hatch_assembled", "mask_vs_hatch"),
    ]
    results = {}
    for mod1, mod2, name in pairs:
        test_scad = EXPORTS_DIR / f"test_{name}.scad"
        test_stl = EXPORTS_DIR / f"test_{name}.stl"
        test_scad.write_text(f"""
include <../cad/miso_enclosure.scad>;
intersection() {{
    {mod1}();
    {mod2}();
}}
""")
        cmd = [OPENSCAD, "-o", str(test_stl), str(test_scad)]
        p = subprocess.run(cmd, capture_output=True, text=True)
        # Check output or stl size
        if test_stl.exists():
            bounds = get_stl_bounds(test_stl)
            test_stl.unlink()
        else:
            bounds = None
        test_scad.unlink(missing_ok=True)
        is_empty = (bounds is None) or ("Current top level object is empty" in p.stdout) or ("Current top level object is empty" in p.stderr)
        results[f"{mod1} x {mod2}"] = is_empty
    return results

if __name__ == "__main__":
    print("Verification module ready.")
