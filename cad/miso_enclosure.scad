// =============================================================================
// Miso — Cute Minimalist Pepper's Ghost Holographic Desktop Tamagotchi
// 4-Part Support-Free 3D-Printable Enclosure (USB-C Powered, No Battery)
// Single Source of Truth — OpenSCAD Parametric Master Model
// =============================================================================

// -----------------------------------------------------------------------------
// STRICT DESIGN RULES:
// 1. WATER-TIGHT CSG:
//    - eps = 0.05 mm defined. Every difference() cut extends by eps past faces.
//    - Every union() feature overlaps its parent wall by at least 0.20 mm.
// 2. FAST SMOOTH GEOMETRY:
//    - Never use 3D minkowski(). Build rounded boxes via hull() of cylinders.
//    - Default $fn = 48 (overridable via CLI: -D "$fn=64").
// 3. LOCKED COORDINATE SYSTEM (mm):
//    - X = Width  : Centered at X=0 (-outer_w/2 on Left, +outer_w/2 on Right)
//    - Y = Depth  : Y=0.0 outer Front face -> Y=56.0 outer Rear face
//    - Z = Height : Z=0.0 outer Bottom face -> Z=58.0 outer Top face
// -----------------------------------------------------------------------------

$fn = 48;
eps = 0.05; // Guard against non-manifold coincident faces in CSG difference()

// =============================================================================
// PART SELECTOR
// =============================================================================
// "assembly", "section", "outer_shell", "optical_insert", "tft_mask_plate", "rear_hatch"
part = "assembly";

// =============================================================================
// LOCKED PARAMETERS (mm)
// =============================================================================

// Enclosure Envelope & General Tolerances
outer_w         = 66.0;   // Outer width (X: -33.0 to +33.0)
outer_d         = 56.0;   // Outer depth (Y: 0.0 to 56.0)
outer_h         = 58.0;   // Outer height (Z: 0.0 to 58.0)
wall_t          = 2.0;    // Nominal structural wall thickness
fdm_clear       = 0.25;   // Standard FDM mating clearance

// Display Subsystem: 1.8" ST7735S SPI TFT (RoboticsBD RBD-4457)
tft_pcb_w       = 58.5;   // PCB width (58.0 mm nominal + clearance)
tft_pcb_d       = 35.5;   // PCB depth (34.5 mm nominal + clearance)
aa_w            = 35.4;   // Active display aperture width
aa_d            = 28.4;   // Active display aperture depth
aa_offset_x     = 2.0;    // Active area X offset from center
aa_offset_y     = 0.0;    // Active area Y offset

// Optics Subsystem: 45° Pepper's Ghost Acrylic Beam Splitter
acrylic_w       = 40.0;   // Acrylic plate width
acrylic_l       = 42.0;   // Acrylic plate length
acrylic_t       = 2.0;    // Acrylic plate thickness
acrylic_slot    = 2.35;   // Retention slot width (2.0 mm + 0.35 mm clearance)

// Compute & Power Subsystem (USB-C Powered, NO Battery)
mcu_w           = 23.0;   // ESP32-C3 SuperMini cradle width (22.52 mm + clearance)
mcu_d           = 18.5;   // ESP32-C3 SuperMini cradle depth (18.00 mm + clearance)
tp4056_w        = 29.0;   // TP4056 cradle length (28.5 mm + clearance)
tp4056_d        = 17.8;   // TP4056 cradle width (17.3 mm + clearance)

// Audio Subsystem: INMP441 MEMS Omnidirectional Microphone
mic_size        = 14.6;   // INMP441 breakout pocket (14.0 mm + clearance)

// User Interface: SPDT Slide Switch (SS12D00 / SS12D10)
sw_cut_w        = 7.0;    // Knob travel cutout width
sw_cut_h        = 3.5;    // Knob travel cutout height
sw_body_w       = 10.5;   // Switch internal body pocket width
sw_body_h       = 5.5;    // Switch internal body pocket height

// =============================================================================
// HELPER MODULES
// =============================================================================

// High-speed, support-free rounded box using hull() of corner cylinders
// Instant F5 preview and sub-second F6 CGAL export
module rounded_box(w, d, h, r_xy = 0, r_z = 0, center_x = true) {
    x_shift = center_x ? 0 : w / 2;
    eff_r_xy = max(0, min(r_xy, w / 2 - eps, d / 2 - eps));
    eff_r_z  = max(0, min(r_z, h / 2 - eps));

    translate([x_shift, 0, 0]) {
        if (eff_r_xy <= 0 && eff_r_z <= 0) {
            translate([-w / 2, 0, 0])
                cube([w, d, h]);
        } else if (eff_r_z <= 0) {
            // 2D rounded corners in XY, flat top/bottom
            hull() {
                for (x = [-w / 2 + eff_r_xy, w / 2 - eff_r_xy]) {
                    for (y = [eff_r_xy, d - eff_r_xy]) {
                        translate([x, y, 0])
                            cylinder(r = eff_r_xy, h = h);
                    }
                }
            }
        } else {
            // Full 3D rounded box:
            // Front edge (y = eff_r_xy): 45-deg filleted top and bottom for smooth rounded front bezel
            // Rear edge (y = d - eff_r_xy): full height cylinder so rear rim reaches exactly Y=d to seat rear hatch
            hull() {
                for (x = [-w / 2 + eff_r_xy, w / 2 - eff_r_xy]) {
                    // Front filleted edge
                    translate([x, eff_r_xy, eff_r_z])
                        cylinder(r = eff_r_xy, h = max(eps, h - 2 * eff_r_z));
                    translate([x, eff_r_xy, 0])
                        cylinder(r = max(0.5, eff_r_xy - eff_r_z), h = eps);
                    translate([x, eff_r_xy, h - eps])
                        cylinder(r = max(0.5, eff_r_xy - eff_r_z), h = eps);

                    // Rear flush edge (reaches Y = d, Z = 0..h)
                    translate([x, d - eff_r_xy, 0])
                        cylinder(r = eff_r_xy, h = h);
                }
            }
        }
    }
}

// =============================================================================
// PART 1: OUTER SHELL SUB-MODULES
// =============================================================================

// Support-free rounded kitty ears on top face (Z=58.0, embedded 0.5 mm into top wall)
// Symmetrical at X = ±19.0, Y = 0.0..4.5 (front face flush at Y=0.0 for face-down print)
module kitty_ear(ear_x) {
    tip_r = 1.25; // 2.5 mm rounded crest
    hull() {
        // Base at Z=57.5 (embedded 0.5 mm into top wall Z=58.0)
        translate([ear_x - 4.5, 0, 57.5])
            cube([9.0, 4.5, 0.5]);

        // Rounded tip crest at Z=63.5 (5.5 mm tall above Z=58.0), flat at Y=0.0
        translate([ear_x, 0, 63.5 - tip_r])
            rotate([-90, 0, 0])
                cylinder(r = tip_r, h = 4.5);
    }
}

// Hollow interior cavity (open at Rear Y=56.0)
module interior_cavity_cut() {
    hull() {
        for (x = [-31.0 + 3.5, 31.0 - 3.5]) {
            translate([x, 2.0 + 3.5, 2.0])
                cylinder(r = 3.5, h = 54.0);
        }
        translate([-31.0, 56.0 - eps, 2.0])
            cube([62.0, eps * 2, 54.0]);
    }
}

// Front viewing window (38.0 x 30.0 mm) with 1.0 mm 45-degree outer chamfer
module front_window_cut() {
    hull() {
        for (x = [-17.0, 17.0]) {
            for (z = [26.0, 52.0]) {
                translate([x, 1.0 - eps, z])
                    rotate([-90, 0, 0])
                        cylinder(r = 2.0, h = 1.0 + 2 * eps + 0.1);
            }
        }
    }
    // 1.0 mm 45-degree outer bezel chamfer on Y=0..1.0
    hull() {
        for (x = [-17.0, 17.0]) {
            for (z = [26.0, 52.0]) {
                translate([x, -eps, z])
                    rotate([-90, 0, 0])
                        cylinder(r = 3.0 + eps, h = eps);
            }
        }
        for (x = [-17.0, 17.0]) {
            for (z = [26.0, 52.0]) {
                translate([x, 1.0, z])
                    rotate([-90, 0, 0])
                        cylinder(r = 2.0, h = eps);
            }
        }
    }
}

// Front mic through-hole (2.5 mm dia) with 0.5 mm 45-degree outer chamfer
module mic_hole_cut() {
    translate([-20.0, 0, 10.0]) {
        rotate([-90, 0, 0]) {
            translate([0, 0, -eps])
                cylinder(r1 = 1.25 + 0.5 + eps, r2 = 1.25, h = 0.5 + eps);
            translate([0, 0, 0.5])
                cylinder(r = 1.25, h = 1.5 + eps + 1.0);
        }
    }
}

// Internal U-shaped INMP441 MEMS microphone retaining pocket behind front wall
module mic_pocket() {
    pocket_w = 14.6;
    pocket_h = 14.6;
    rail_t   = 1.4;
    lip_t    = 1.2;

    difference() {
        // Outer U-bracket block (Y = 1.8..7.0, Z = 1.8..17.5)
        translate([-20.0 - pocket_w / 2 - rail_t, 1.8, 1.8])
            cube([pocket_w + 2 * rail_t, 5.2, 15.7]);

        // Inner slide-in slot for 14.6 x 14.6 mm PCB (open at top Z > 17.3)
        translate([-20.0 - pocket_w / 2, 1.8 - eps, 2.7])
            cube([pocket_w, 2.2 + eps, 16.0]);

        // Rear wire clearance opening (Y = 3.8..7.0 + eps)
        translate([-20.0 - pocket_w / 2 + lip_t, 3.8, 3.8])
            cube([pocket_w - 2 * lip_t, 3.2 + 2 * eps, 14.0]);
    }
}

// ESP32-C3 SuperMini cradle (no battery, mounted on floor Z=2.0)
// Centered at X = +13.5, Y = 22.0 (X = +2.0..+25.0, Y = 12.75..31.25)
module c3_cradle() {
    c_w      = 23.0; // In X (+2.0 to +25.0)
    c_d      = 18.5; // In Y (12.75 to 31.25)
    rail_t   = 1.4;
    stand_h  = 2.2;  // From Z=1.8 to Z=4.0 (2.0 mm above floor Z=2.0)
    rail_h   = 4.2;  // From Z=1.8 to Z=6.0 (2.0 mm retention lip above PCB)

    difference() {
        union() {
            // Outer retaining rail perimeter
            difference() {
                translate([2.0 - rail_t, 12.75 - rail_t, 1.8])
                    cube([c_w + 2 * rail_t, c_d + 2 * rail_t, rail_h]);
                translate([2.0, 12.75, 1.8 - eps])
                    cube([c_w, c_d, rail_h + 2 * eps]);
            }
            // Four corner standoff pads at Z = 1.8..4.0
            for (sx = [2.0, 2.0 + c_w - 2.5]) {
                for (sy = [12.75, 12.75 + c_d - 2.5]) {
                    translate([sx, sy, 1.8])
                        cube([2.5, 2.5, stand_h]);
                }
            }
        }
        // Rear USB-C flashing access notch facing open rear (+Y)
        translate([13.5 - 5.5, 12.75 + c_d - 0.5, 3.5])
            cube([11.0, rail_t + 1.0, 3.0]);

        // Front wire pass-through notch facing front (-Y)
        translate([13.5 - 4.0, 12.75 - rail_t - 0.5, 3.5])
            cube([8.0, rail_t + 1.0, 3.0]);
    }
}

// Rear M2 corner bosses (X = -31..-25.5 and +25.5..+31, Y = 48.0..53.95, Z = 2..7.5)
module rear_bosses() {
    difference() {
        union() {
            translate([-31.0 - 0.2, 48.0, 1.8])
                cube([5.5 + 0.2, 5.95, 5.7]);
            translate([25.5, 48.0, 1.8])
                cube([5.5 + 0.2, 5.95, 5.7]);
        }
        // 1.8 mm dia x 6.0 mm deep pilot holes centered at X = ±28.25, Z = 4.75, opening toward +Y
        for (bx = [-28.25, 28.25]) {
            translate([bx, 48.0 - eps, 4.75])
                rotate([-90, 0, 0])
                    cylinder(r = 0.9, h = 6.0 + 2 * eps);
        }
    }
}

// =============================================================================
// PART 1: MAIN OUTER SHELL (Assembled Coordinates)
// =============================================================================
module outer_shell_assembled() {
    difference() {
        union() {
            // 1. Hollow outer shell with kitty ears
            difference() {
                union() {
                    rounded_box(outer_w, outer_d, outer_h, r_xy = 6.0, r_z = 2.5, center_x = true);
                    kitty_ear(-19.0);
                    kitty_ear(19.0);
                }
                interior_cavity_cut();
            }
            mic_pocket();
            c3_cradle();
            rear_bosses();
        }
        front_window_cut();
        mic_hole_cut();
    }
}

// Outer Shell in Print Orientation: Face-down on front bezel & ears at Z=0
module outer_shell() {
    // Rotate +90 deg around X so front face Y=0 lies flat on Z=0
    translate([0, outer_h + 5.5, 0])
        rotate([90, 0, 0])
            outer_shell_assembled();
}

// =============================================================================
// PART 2: OPTICAL INSERT SUB-MODULES
// =============================================================================

// Outer solid envelope of optical insert (X = -30.75..+30.75, Y = 2.25..53.75, Z = 18.0..55.75)
module optical_insert_outer() {
    r_front = 3.25; // Matching cavity front rounded corners minus 0.25 mm clearance
    hull() {
        for (x = [-30.75 + r_front, 30.75 - r_front]) {
            translate([x, 2.25 + r_front, 18.0])
                cylinder(r = r_front, h = 37.75);
        }
        translate([-30.75, 53.75 - eps, 18.0])
            cube([61.5, eps, 37.75]);
    }
}

// 45-degree acrylic sheet guide rails with integrated 2.35 mm retention slots
module optical_insert_rails() {
    difference() {
        union() {
            // Left rail rib with 45-deg slot
            difference() {
                translate([0, 10.0, 54.2])
                    rotate([45, 0, 0])
                        translate([-29.25 - 0.2, -4.0, -42.0])
                            cube([11.15 + 0.2, 8.0, 42.0]);
                // Left slot (depth 2.2 mm: from X = -18.1 out to X = -20.3)
                translate([0, 10.0, 54.2])
                    rotate([45, 0, 0])
                        translate([-20.3, -acrylic_slot / 2, -42.0])
                            cube([2.2 + eps, acrylic_slot, 42.0 + 8.0]);
            }

            // Right rail rib with 45-deg slot
            difference() {
                translate([0, 10.0, 54.2])
                    rotate([45, 0, 0])
                        translate([18.1, -4.0, -42.0])
                            cube([11.15 + 0.2, 8.0, 42.0]);
                // Right slot (depth 2.2 mm: from X = +18.1 out to X = +20.3)
                translate([0, 10.0, 54.2])
                    rotate([45, 0, 0])
                        translate([18.1 - eps, -acrylic_slot / 2, -42.0])
                            cube([2.2 + eps, acrylic_slot, 42.0 + 8.0]);
            }
        }
        // Clip below mid-deck (Z < 24.5)
        translate([-40, 0, 0])
            cube([80, 60, 24.5]);
        // Clip above outer top (Z > 55.75)
        translate([-40, 0, 55.75])
            cube([80, 60, 20.0]);
    }
}

// =============================================================================
// PART 2: OPTICAL INSERT (Assembled Coordinates)
// =============================================================================
module optical_insert_assembled() {
    union() {
        // Main chamber body with interior cavities and cutouts
        difference() {
            optical_insert_outer();

            // 1. Hollow upper viewing chamber cavity (1.5 mm walls: X = -29.25..+29.25, Y = 3.75..52.25, Z = 23.0..54.25)
            translate([-29.25, 3.75, 23.0])
                cube([58.5, 48.5, 31.25 + eps]);

            // 2. 1.0 mm perimeter seating step at Z = 23.0..24.1 for tft_mask_plate (58.0 x 49.5 mm, Y = 2.5..52.0)
            translate([-29.25, 2.25 - eps, 23.0 - eps])
                cube([58.5, 50.0 + 2 * eps, 1.1 + eps]);

            // 3. Front viewing aperture through 1.5 mm front wall (Y = 2.25 - eps .. 3.75 + eps)
            hull() {
                for (x = [-17.0, 17.0]) {
                    for (z = [26.0, 52.0]) {
                        translate([x, 2.25 - eps, z])
                            rotate([-90, 0, 0])
                                cylinder(r = 2.0, h = 1.5 + 2 * eps);
                    }
                }
            }

            // 4. Recessed 1.8" ST7735S TFT PCB pocket (58.5 x 35.5 mm, floor at Z = 19.0, glass flush at Z = 23.0)
            translate([-29.25, 7.25, 19.0])
                cube([58.5, 35.5, 4.0 + eps]);

            // 5. Critical MicroSD card relief window (30.0 x 26.0 mm, Z = 18.0 - eps .. 19.0 + eps)
            translate([-15.0, 12.0, 18.0 - eps])
                cube([30.0, 26.0, 1.0 + 2 * eps]);

            // 6. Wire pass-through slot into lower electronics bay (14.0 x 4.5 mm, Z = 18.0 - eps .. 19.0 + eps)
            translate([12.0, 39.0, 18.0 - eps])
                cube([14.0, 4.5, 1.0 + 2 * eps]);
        }

        // 6. Integrated 45-degree acrylic guide rails
        optical_insert_rails();
    }
}

// Optical Insert in Print Orientation: Base at Z=0
module optical_insert() {
    translate([0, 0, -18.0])
        optical_insert_assembled();
}

// =============================================================================
// PART 3: TFT OPTICAL MASK PLATE (Assembled Coordinates)
// =============================================================================
// Flat plate seated cleanly above Z=23.0 mid-deck rim at Z=23.05..24.05
// X = -29.0..+29.0 (58.0 W), Y = 2.5..52.0 (49.5 D), 1.0 mm thick
module tft_mask_plate_assembled() {
    plate_w = 58.0;  // 0.25 mm inside optical_insert walls (X = ±29.25)
    plate_d = 49.5;  // Y = 2.5..52.0 (0.25 mm inside front/rear walls)
    plate_h = 1.0;   // Z = 23.05..24.05

    difference() {
        // Outer rectangular plate
        translate([-plate_w / 2, 2.5, 23.05])
            cube([plate_w, plate_d, plate_h]);

        // Active display window aperture (35.4 x 28.4 mm with 0.6 mm 45-deg top chamfer)
        hull() {
            // Bottom aperture at Z=23.05-eps (nominal active area 35.4 x 28.4 mm)
            translate([aa_offset_x - aa_w / 2, 25.0 - aa_d / 2, 23.05 - eps])
                cube([aa_w, aa_d, 0.4]);
            // Top aperture chamfer at Z=24.05+eps (expanded by 0.6 mm)
            translate([aa_offset_x - (aa_w + 1.2) / 2, 25.0 - (aa_d + 1.2) / 2, 24.05])
                cube([aa_w + 1.2, aa_d + 1.2, eps]);
        }
    }
}

// TFT Mask Plate in Print Orientation: Flat on Z=0
module tft_mask_plate() {
    translate([0, 0, -23.05])
        tft_mask_plate_assembled();
}

// =============================================================================
// PART 4: REAR HATCH (Assembled Coordinates)
// =============================================================================
// Cover plate: X = -30.75..+30.75 (61.5 W), Y = 54.05..56.0 (1.95 mm thick), Z = 2.25..55.75
module rear_hatch_assembled() {
    hatch_t = 1.95; // Y = 54.05 to Y = 56.0 (0.10 mm clear of bosses at Y=53.95)

    difference() {
        union() {
            // Main cover plate: X = -30.75..+30.75 (61.5 W), Y = 54.05..56.0 (1.95 T), Z = 2.25..55.75 (53.5 H)
            translate([-30.75, 54.05, 2.25])
                cube([61.5, hatch_t, 53.5]);

            // TP4056 Anti-push retaining cradle
            // Shelf at Z=4.0, X = -19.9..-2.1 (17.8 W), Y = 25.0..54.05
            difference() {
                union() {
                    // Left and right side retention rails (1.5 mm thick, 4.0 mm tall: Z=4.0..8.0)
                    translate([-21.4, 25.0, 4.0])
                        cube([1.5, 29.05, 4.0]);
                    translate([-2.1, 25.0, 4.0])
                        cube([1.5, 29.05, 4.0]);
                    // Solid 2.0 mm mechanical backstop wall at Y = 23.0..25.0
                    translate([-21.4, 23.0, 4.0])
                        cube([20.8, 2.0, 4.0]);
                    // Under-board support shelf at Z=4.0..5.2
                    translate([-19.9, 25.0, 4.0])
                        cube([17.8, 4.0, 1.2]);
                    translate([-19.9, 48.0, 4.0])
                        cube([17.8, 6.05, 1.2]);
                }
            }

            // SPDT switch internal backing pocket (10.5 x 5.5 mm body, Y = 50.0..54.05)
            translate([13.0 - (sw_body_w + 2.4) / 2, 50.0, 8.0 - (sw_body_h + 2.4) / 2])
                cube([sw_body_w + 2.4, 4.05, sw_body_h + 2.4]);
        }

        // 1. TP4056 USB-C port cutout (10.5 x 4.6 mm stadium opening centered at X=-11.0, Z=6.8)
        hull() {
            for (cx = [-11.0 - 5.25 + 2.3, -11.0 + 5.25 - 2.3]) {
                translate([cx, 54.05 - eps, 6.8])
                    rotate([-90, 0, 0])
                        cylinder(r = 2.3, h = hatch_t + 2 * eps);
            }
        }
        // Outer cable-boot recess 13.5 x 7.5 x 0.8 mm on Y=55.2..56.0+eps
        translate([-11.0 - 13.5 / 2, 56.0 - 0.8, 6.8 - 7.5 / 2])
            cube([13.5, 0.8 + eps, 7.5]);

        // 2. SPDT slide switch cutout (7.0 x 3.5 mm centered at X=+13.0, Z=8.0)
        translate([13.0 - sw_cut_w / 2, 54.05 - eps, 8.0 - sw_cut_h / 2])
            cube([sw_cut_w, hatch_t + 2 * eps, sw_cut_h]);

        // Internal switch body cavity (10.5 x 5.5 mm at Y = 50.0 - eps..54.05)
        translate([13.0 - sw_body_w / 2, 50.0 - eps, 8.0 - sw_body_h / 2])
            cube([sw_body_w, 4.05 + eps, sw_body_h]);

        // 3. Two countersunk M2 screw holes matching rear corner bosses (X = ±28.25, Z = 4.75)
        for (hx = [-28.25, 28.25]) {
            // M2 through hole (2.4 mm dia)
            translate([hx, 54.05 - eps, 4.75])
                rotate([-90, 0, 0])
                    cylinder(r = 1.2, h = hatch_t + 2 * eps);
            // 4.4 mm dia countersink on Y=56.0
            translate([hx, 56.0 - 1.2, 4.75])
                rotate([-90, 0, 0])
                    cylinder(r1 = 1.2, r2 = 2.2, h = 1.2 + eps);
        }
    }
}

// Rear Hatch in Print Orientation: Outer rear face flat on Z=0
module rear_hatch() {
    // Rotate so outer face Y=56.0 lies flat on Z=0
    translate([0, -2.25, 56.0])
        rotate([-90, 0, 0])
            rear_hatch_assembled();
}

// =============================================================================
// TOP-LEVEL DISPATCHER
// =============================================================================
if (part == "assembly") {
    // Full color-coded assembled view
    color("GhostWhite", 0.6)    outer_shell_assembled();
    color("Black", 1.0)         optical_insert_assembled();
    color("DarkSlateGray", 0.9) tft_mask_plate_assembled();
    color("DimGray", 0.8)       rear_hatch_assembled();
} else if (part == "section") {
    // YZ mid-plane cross section at X = 0 (cutting X > 0)
    difference() {
        union() {
            color("GhostWhite", 0.6)    outer_shell_assembled();
            color("Black", 1.0)         optical_insert_assembled();
            color("DarkSlateGray", 0.9) tft_mask_plate_assembled();
            color("DimGray", 0.8)       rear_hatch_assembled();
        }
        translate([0, -10, -10])
            cube([100, 100, 100]);
    }
} else if (part == "lower_bay") {
    // Cut away top half to inspect lower electronics bay
    difference() {
        union() {
            color("GhostWhite", 0.6)    outer_shell_assembled();
            color("Black", 1.0)         optical_insert_assembled();
            color("DarkSlateGray", 0.9) tft_mask_plate_assembled();
            color("DimGray", 0.8)       rear_hatch_assembled();
        }
        translate([-50, -10, 7.0])
            cube([100, 100, 70]);
    }
} else if (part == "outer_shell") {
    outer_shell();
} else if (part == "optical_insert") {
    optical_insert();
} else if (part == "tft_mask_plate") {
    tft_mask_plate();
} else if (part == "rear_hatch") {
    rear_hatch();
} else if (part == "none") {
    // No-op for headless includes and automated verification tests
}
