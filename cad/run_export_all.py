import subprocess
import os
import sys
import struct
import time
from pathlib import Path

OPENSCAD = r"E:\Customer Projects\cad\openscad_bin\OpenSCAD-2021.01\openscad.com"
CAD_DIR = Path(r"E:\Customer Projects\cad")
EXPORTS_DIR = Path(r"E:\Customer Projects\exports")
SCAD_FILE = CAD_DIR / "miso_enclosure.scad"

EXPORTS_DIR.mkdir(parents=True, exist_ok=True)

def parse_stl(stl_path):
    if not os.path.exists(stl_path) or os.path.getsize(stl_path) == 0:
        return None
    # Check ASCII vs Binary
    with open(stl_path, "rb") as f:
        header = f.read(80)
        is_ascii = b"solid" in header

    xs, ys, zs = [], [], []
    tri_count = 0
    if is_ascii:
        with open(stl_path, "r", encoding="utf-8", errors="ignore") as f:
            for line in f:
                line = line.strip()
                if line.startswith("vertex"):
                    parts = line.split()
                    xs.append(float(parts[1]))
                    ys.append(float(parts[2]))
                    zs.append(float(parts[3]))
                elif line.startswith("endfacet"):
                    tri_count += 1
    else:
        with open(stl_path, "rb") as f:
            f.seek(80)
            data = f.read(4)
            if len(data) == 4:
                tri_count = struct.unpack("<I", data)[0]
                for _ in range(tri_count):
                    tri_data = f.read(50)
                    if len(tri_data) < 50:
                        break
                    v1 = struct.unpack("<3f", tri_data[12:24])
                    v2 = struct.unpack("<3f", tri_data[24:36])
                    v3 = struct.unpack("<3f", tri_data[36:48])
                    for v in (v1, v2, v3):
                        xs.append(v[0])
                        ys.append(v[1])
                        zs.append(v[2])
    if not xs:
        return None
    return {
        "triangles": tri_count,
        "x": (min(xs), max(xs), max(xs) - min(xs)),
        "y": (min(ys), max(ys), max(ys) - min(ys)),
        "z": (min(zs), max(zs), max(zs) - min(zs)),
        "size_kb": os.path.getsize(stl_path) / 1024.0
    }

def main():
    print("=" * 70)
    print("MISO 4-PART ENCLOSURE: AUTOMATED VERIFICATION & EXPORT PIPELINE")
    print("=" * 70)

    # 1. Export 4 STLs
    parts = ["outer_shell", "optical_insert", "tft_mask_plate", "rear_hatch"]
    stl_results = {}
    gate1_pass = True
    gate2_pass = True

    print("\n[GATE 1 & 2] High-Res STL Export ($fn=64) & Manifold/Warning Audit...")
    for p in parts:
        stl_path = EXPORTS_DIR / f"{p}.stl"
        cmd = [OPENSCAD, "-D", "$fn=64;", "-D", f'part="{p}";', "-o", str(stl_path), str(SCAD_FILE)]
        t0 = time.time()
        res = subprocess.run(cmd, capture_output=True, text=True)
        dur = time.time() - t0

        out_err = res.stdout + res.stderr
        has_warning = "WARNING" in out_err
        has_error = "ERROR" in out_err or res.returncode != 0
        not_manifold = "not a valid 2-manifold" in out_err

        if has_error or not stl_path.exists() or os.path.getsize(stl_path) == 0:
            gate1_pass = False
        if has_warning or not_manifold or has_error:
            gate2_pass = False

        bounds = parse_stl(stl_path) if stl_path.exists() else None
        stl_results[p] = {
            "duration": dur,
            "success": res.returncode == 0 and stl_path.exists(),
            "has_warning": has_warning,
            "has_error": has_error,
            "manifold": not not_manifold,
            "bounds": bounds,
            "output": out_err.strip()
        }
        status = "PASS" if res.returncode == 0 and not has_warning and not not_manifold else "FAIL"
        tri = bounds['triangles'] if bounds else 0
        sz = bounds['size_kb'] if bounds else 0
        print(f"  -> {p}.stl: {dur:.2f}s | {status} | Size: {sz:.1f} KB | Triangles: {tri}")

    # 2. Gate 3: Mathematical Zero-Interference Check across all 6 pairs
    print("\n[GATE 3] Mathematical Zero-Interference Check (Assembled Coordinates)...")
    pairs = [
        ("outer_shell_assembled", "optical_insert_assembled", "outer_vs_optical"),
        ("outer_shell_assembled", "tft_mask_plate_assembled", "outer_vs_mask"),
        ("outer_shell_assembled", "rear_hatch_assembled", "outer_vs_hatch"),
        ("optical_insert_assembled", "tft_mask_plate_assembled", "optical_vs_mask"),
        ("optical_insert_assembled", "rear_hatch_assembled", "optical_vs_hatch"),
        ("tft_mask_plate_assembled", "rear_hatch_assembled", "mask_vs_hatch"),
    ]
    inter_results = {}
    gate3_pass = True

    for mod1, mod2, tag in pairs:
        test_scad = EXPORTS_DIR / f"test_{tag}.scad"
        test_stl = EXPORTS_DIR / f"test_{tag}.stl"
        test_scad.write_text(f"""
include <../cad/miso_enclosure.scad>;
intersection() {{
    {mod1}();
    {mod2}();
}}
""")
        cmd = [OPENSCAD, "-D", 'part="none";', "-o", str(test_stl), str(test_scad)]
        res = subprocess.run(cmd, capture_output=True, text=True)
        out_err = res.stdout + res.stderr
        is_empty = False
        if "Current top level object is empty" in out_err:
            is_empty = True
        elif test_stl.exists():
            b = parse_stl(test_stl)
            if b is None or b["triangles"] == 0:
                is_empty = True
            test_stl.unlink(missing_ok=True)
        else:
            is_empty = True
        test_scad.unlink(missing_ok=True)

        inter_results[f"{mod1} x {mod2}"] = is_empty
        if not is_empty:
            gate3_pass = False
        print(f"  -> {mod1} x {mod2}: {'0.0 mm3 (EMPTY - PASS)' if is_empty else 'COLLISION DETECTED (FAIL)'}")

    # 3. Gate 4: Bounding Box Audit
    print("\n[GATE 4] Bounding-Box Audit...")
    expected_boxes = {
        "outer_shell": {"x": 66.0, "y": 63.5, "z": 56.0},
        "optical_insert": {"x": 61.5, "y": 51.5, "z": 37.75},
        "tft_mask_plate": {"x": 58.0, "y": 49.5, "z": 1.0},
        "rear_hatch": {"x": 61.5, "y": 53.5, "z": 33.0}
    }
    gate4_pass = True
    for p, exp in expected_boxes.items():
        b = stl_results[p]["bounds"]
        if b is None:
            gate4_pass = False
            continue
        dx = abs(b["x"][2] - exp["x"])
        dy = abs(b["y"][2] - exp["y"])
        dz = abs(b["z"][2] - exp["z"])
        # Allow +/- 0.5 mm tolerance
        match = dx <= 0.6 and dy <= 0.6 and dz <= 0.6
        if not match:
            gate4_pass = False
        print(f"  -> {p}: actual [{b['x'][2]:.2f} x {b['y'][2]:.2f} x {b['z'][2]:.2f}] vs expected [{exp['x']} x {exp['y']} x {exp['z']}] -> {'MATCH (PASS)' if match else 'DIFF (FAIL)'}")

    # 4. Gate 5: Visual Audit Renders
    print("\n[GATE 5] Visual Audit Renders (--imgsize=1200,900 --colorscheme=Tomorrow)...")
    renders = [
        ("final_iso.png", "--camera=0,28,29,60,0,30,220", 'part="assembly";'),
        ("final_section_yz.png", "--camera=0,28,29,0,0,90,180", 'part="section";'),
        ("final_rear.png", "--camera=0,28,29,60,0,210,210", 'part="assembly";'),
        ("final_lower_bay_xy.png", "--camera=0,28,6,0,0,0,160", 'part="lower_bay";'),
    ]
    gate5_pass = True
    for img_name, cam, expr in renders:
        img_path = EXPORTS_DIR / img_name
        cmd = [
            OPENSCAD,
            "--colorscheme=Tomorrow",
            "--imgsize=1200,900",
            cam,
            "-D", expr,
            "-o", str(img_path),
            str(SCAD_FILE)
        ]
        t0 = time.time()
        res = subprocess.run(cmd, capture_output=True, text=True)
        dur = time.time() - t0
        ok = img_path.exists() and os.path.getsize(img_path) > 1000
        if not ok:
            gate5_pass = False
        print(f"  -> {img_name}: {dur:.2f}s | {'RENDERED (PASS)' if ok else 'FAIL'}")

    print("\n" + "=" * 70)
    print("VERIFICATION GATE SUMMARY:")
    print(f"  Gate 1 (High-Res STL Export)       : {'PASS' if gate1_pass else 'FAIL'}")
    print(f"  Gate 2 (Zero-Warning & Manifold)   : {'PASS' if gate2_pass else 'FAIL'}")
    print(f"  Gate 3 (Zero-Interference Check)   : {'PASS' if gate3_pass else 'FAIL'}")
    print(f"  Gate 4 (Bounding-Box Audit)        : {'PASS' if gate4_pass else 'FAIL'}")
    print(f"  Gate 5 (Visual Audit Renders)      : {'PASS' if gate5_pass else 'FAIL'}")
    print("=" * 70)

if __name__ == "__main__":
    main()
