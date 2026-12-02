// =============================================================================
// Miso — Precision 3D-Printable Fold-Up Gift Box (Base Tray & Slip Lid)
// Tailored for Bambu Lab A1 / P1 / X1 (256 x 256 mm bed)
// Features 0.40 mm living hinges (2 layers @ 0.20 mm) with 45-deg fold grooves
// =============================================================================

PART = "all"; // "all", "tray", "lid"

// -----------------------------------------------------------------------------
// Parameters (Internal dimensions to fit Miso 51.2 x 79.2 x 54.7 mm)
// -----------------------------------------------------------------------------
$fn = 32;

// Layer and Print Settings
LAYER_H   = 0.20;             // Bambu stock layer height
HINGE_T   = 2 * LAYER_H;      // 0.40 mm living hinge membrane (2 layers)
PANEL_T   = 6 * LAYER_H;      // 1.20 mm rigid panel thickness (6 layers)
V_GAP     = 1.20;             // Fold groove gap width

// Base Tray Dimensions
TRAY_W    = 56.0;             // Internal width (X)
TRAY_L    = 84.0;             // Internal length (Y)
TRAY_H    = 56.0;             // Internal height (Z)
TAB_H     = 16.0;             // Roll-over locking tab height
SLOT_W    = 24.0;             // Floor locking slot width
SLOT_T    = PANEL_T + 0.35;   // 1.55 mm slot thickness

// Slip Lid Dimensions (Telescoping fit over Tray)
CLEARANCE = 1.40;             // Total slip clearance
LID_W     = TRAY_W + 2 * PANEL_T + CLEARANCE; // 59.8 mm
LID_L     = TRAY_L + 2 * PANEL_T + CLEARANCE; // 87.8 mm
LID_H     = 24.0;             // Skirt height
LID_TAB_H = 14.0;             // Lid roll-over lock tab height
LID_SLOT_W = 20.0;

// -----------------------------------------------------------------------------
// Helper: Chamfered Rigid Panel (Leaves 0.40mm living hinge at perimeter)
// -----------------------------------------------------------------------------
module chamfered_panel(w, l, chamfer_x0=true, chamfer_x1=true, chamfer_y0=true, chamfer_y1=true) {
    ch = PANEL_T - HINGE_T; // 0.80 mm bevel
    difference() {
        // Full panel body above the 0.40mm hinge sheet
        translate([0, 0, HINGE_T])
            cube([w, l, ch]);

        // 45-degree chamfers along designated fold edges
        if (chamfer_x0) {
            translate([0, -0.1, HINGE_T])
                rotate([0, -45, 0])
                    cube([ch * 1.5, l + 0.2, ch * 2]);
        }
        if (chamfer_x1) {
            translate([w, -0.1, HINGE_T])
                rotate([0, -45, 0])
                    translate([0, 0, -ch * 2])
                        cube([ch * 1.5, l + 0.2, ch * 2]);
        }
        if (chamfer_y0) {
            translate([-0.1, 0, HINGE_T])
                rotate([45, 0, 0])
                    translate([0, -ch * 2, 0])
                        cube([w + 0.2, ch * 1.5, ch * 2]);
        }
        if (chamfer_y1) {
            translate([-0.1, l, HINGE_T])
                rotate([-45, 0, 0])
                    cube([w + 0.2, ch * 1.5, ch * 2]);
        }
    }
}

// -----------------------------------------------------------------------------
// Part 1: Fold-Up Base Tray (Flat Blank fits in 170.4 x 230.4 mm)
// -----------------------------------------------------------------------------
module fold_tray() {
    // Coordinate system:
    // Base center panel sits at [TRAY_H + V_GAP, TAB_H + V_GAP + TRAY_H + V_GAP]
    base_x = TRAY_H + V_GAP;
    base_y = TAB_H + V_GAP + TRAY_H + V_GAP;
    total_w = TRAY_W + 2 * (TRAY_H + V_GAP);
    total_l = TRAY_L + 2 * (TRAY_H + TAB_H + 2 * V_GAP);

    difference() {
        union() {
            // 1. Continuous 0.40 mm living hinge base membrane
            // Center cross footprint
            translate([base_x, 0, 0])
                cube([TRAY_W, total_l, HINGE_T]);
            translate([0, base_y - 20.0, 0])
                cube([total_w, TRAY_L + 40.0, HINGE_T]);

            // 2. Rigid Panels (built up to 1.20 mm)
            // Center Floor (with slots for roll-over locking tabs)
            translate([base_x, base_y, 0])
                chamfered_panel(TRAY_W, TRAY_L, true, true, true, true);

            // Left Wall (folds up 90 deg)
            translate([0, base_y, 0])
                chamfered_panel(TRAY_H, TRAY_L, false, true, false, false);

            // Right Wall (folds up 90 deg)
            translate([base_x + TRAY_W + V_GAP, base_y, 0])
                chamfered_panel(TRAY_H, TRAY_L, true, false, false, false);

            // Corner Support Flaps on Left Wall (tuck inside front and back)
            translate([0, base_y - 18.0 - V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, false, true);
            translate([0, base_y + TRAY_L + V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, true, false);

            // Corner Support Flaps on Right Wall
            translate([base_x + TRAY_W + V_GAP + TRAY_H * 0.25, base_y - 18.0 - V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, false, true);
            translate([base_x + TRAY_W + V_GAP + TRAY_H * 0.25, base_y + TRAY_L + V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, true, false);

            // Front Wall
            translate([base_x, TAB_H + V_GAP, 0])
                chamfered_panel(TRAY_W, TRAY_H, false, false, true, true);

            // Front Roll-Over Locking Tab (folds 180 deg into floor slots)
            translate([base_x + (TRAY_W - SLOT_W) / 2 - 2.0, 0, 0]) {
                chamfered_panel(SLOT_W + 4.0, TAB_H, false, false, false, true);
                // Snap nub locking wedge
                translate([2.0, 1.0, HINGE_T])
                    cube([SLOT_W, 2.0, PANEL_T + 0.3]);
            }

            // Rear Wall
            translate([base_x, base_y + TRAY_L + V_GAP, 0])
                chamfered_panel(TRAY_W, TRAY_H, false, false, true, true);

            // Rear Roll-Over Locking Tab
            translate([base_x + (TRAY_W - SLOT_W) / 2 - 2.0, base_y + TRAY_L + V_GAP + TRAY_H + V_GAP, 0]) {
                chamfered_panel(SLOT_W + 4.0, TAB_H, false, false, true, false);
                // Snap nub locking wedge
                translate([2.0, TAB_H - 3.0, HINGE_T])
                    cube([SLOT_W, 2.0, PANEL_T + 0.3]);
            }
        }

        // 3. Precision Floor Retention Slots (for front and rear lock tabs)
        // Front floor slot
        translate([base_x + (TRAY_W - SLOT_W) / 2, base_y + 1.2, -0.5])
            cube([SLOT_W, SLOT_T, PANEL_T + 2.0]);

        // Rear floor slot
        translate([base_x + (TRAY_W - SLOT_W) / 2, base_y + TRAY_L - SLOT_T - 1.2, -0.5])
            cube([SLOT_W, SLOT_T, PANEL_T + 2.0]);
    }
}

// -----------------------------------------------------------------------------
// Part 2: Fold-Up Slip Lid (Flat Blank fits in 111.4 x 139.4 mm)
// -----------------------------------------------------------------------------
module fold_lid() {
    base_x = LID_H + V_GAP;
    base_y = LID_TAB_H + V_GAP + LID_H + V_GAP;
    total_w = LID_W + 2 * (LID_H + V_GAP);
    total_l = LID_L + 2 * (LID_H + LID_TAB_H + 2 * V_GAP);

    difference() {
        union() {
            // 1. Continuous 0.40 mm living hinge membrane
            translate([base_x, 0, 0])
                cube([LID_W, total_l, HINGE_T]);
            translate([0, base_y - 12.0, 0])
                cube([total_w, LID_L + 24.0, HINGE_T]);

            // 2. Rigid Panels (built up to 1.20 mm)
            // Center Top Panel
            translate([base_x, base_y, 0])
                chamfered_panel(LID_W, LID_L, true, true, true, true);

            // Left Wall
            translate([0, base_y, 0])
                chamfered_panel(LID_H, LID_L, false, true, false, false);

            // Right Wall
            translate([base_x + LID_W + V_GAP, base_y, 0])
                chamfered_panel(LID_H, LID_L, true, false, false, false);

            // Corner Tabs on Left Wall
            translate([0, base_y - 14.0 - V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, false, true);
            translate([0, base_y + LID_L + V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, true, false);

            // Corner Tabs on Right Wall
            translate([base_x + LID_W + V_GAP + LID_H * 0.25, base_y - 14.0 - V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, false, true);
            translate([base_x + LID_W + V_GAP + LID_H * 0.25, base_y + LID_L + V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, true, false);

            // Front Wall
            translate([base_x, LID_TAB_H + V_GAP, 0])
                chamfered_panel(LID_W, LID_H, false, false, true, true);

            // Front Locking Tab
            translate([base_x + (LID_W - LID_SLOT_W) / 2 - 2.0, 0, 0]) {
                chamfered_panel(LID_SLOT_W + 4.0, LID_TAB_H, false, false, false, true);
                translate([2.0, 1.0, HINGE_T])
                    cube([LID_SLOT_W, 2.0, PANEL_T + 0.3]);
            }

            // Rear Wall
            translate([base_x, base_y + LID_L + V_GAP, 0])
                chamfered_panel(LID_W, LID_H, false, false, true, true);

            // Rear Locking Tab
            translate([base_x + (LID_W - LID_SLOT_W) / 2 - 2.0, base_y + LID_L + V_GAP + LID_H + V_GAP, 0]) {
                chamfered_panel(LID_SLOT_W + 4.0, LID_TAB_H, false, false, true, false);
                translate([2.0, LID_TAB_H - 3.0, HINGE_T])
                    cube([LID_SLOT_W, 2.0, PANEL_T + 0.3]);
            }
        }

        // 3. Lid Locking Slots
        translate([base_x + (LID_W - LID_SLOT_W) / 2, base_y + 1.2, -0.5])
            cube([LID_SLOT_W, SLOT_T, PANEL_T + 2.0]);
        translate([base_x + (LID_W - LID_SLOT_W) / 2, base_y + LID_L - SLOT_T - 1.2, -0.5])
            cube([LID_SLOT_W, SLOT_T, PANEL_T + 2.0]);

        // 4. Debossed Aesthetic Gift Text on Top Lid ("MISO ♡" & "FOR MAISHA")
        translate([base_x + LID_W / 2, base_y + LID_L / 2 + 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("M I S O  ♥", size = 7.5, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");

        translate([base_x + LID_W / 2, base_y + LID_L / 2 - 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("FOR MAISHA", size = 4.2, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    }
}

// -----------------------------------------------------------------------------
// Part Selection Dispatcher
// -----------------------------------------------------------------------------
if (PART == "tray" || PART == 1) {
    fold_tray();
} else if (PART == "lid" || PART == 2) {
    fold_lid();
} else {
    // View both side-by-side
    fold_tray();
    translate([TRAY_W + 2 * (TRAY_H + V_GAP) + 20.0, 0, 0])
        fold_lid();
}
