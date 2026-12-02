// =============================================================================
// Miso — 1-Piece Monolithic Fold-Up Gift Box (Tray & Lid Integrated)
// Single print for Bambu Lab A1 / P1 / X1 (256 x 256 mm build plate)
// Tray and Lid are joined via living hinges — 100% glue-free assembly
// Fits Miso Holographic Tamagotchi (51.2 x 79.2 x 54.7 mm)
// =============================================================================

$fn = 32;

// -----------------------------------------------------------------------------
// Parameters
// -----------------------------------------------------------------------------
LAYER_H   = 0.20;             // Stock layer height
HINGE_T   = 2 * LAYER_H;      // 0.40 mm living hinge membrane (2 layers)
PANEL_T   = 6 * LAYER_H;      // 1.20 mm rigid panel thickness (6 layers)
V_GAP     = 1.20;             // Fold groove gap width

// Internal Box Dimensions (Miso: 51.2 W x 79.2 L x 54.7 H)
BOX_W     = 56.0;             // Internal Width (+4.8 mm clearance)
BOX_L     = 84.0;             // Internal Length (+4.8 mm clearance)
BOX_H     = 56.0;             // Internal Height (+1.3 mm clearance)

// Mechanical Flaps & Latches
TAB_H     = 16.0;             // Front/rear roll-over lock tab height
SLOT_W    = 24.0;             // Floor locking slot width
SLOT_T    = PANEL_T + 0.35;   // 1.55 mm slot thickness
LID_W     = BOX_W + PANEL_T + 0.6; // 57.8 mm (covers the box width)
LATCH_H   = 14.0;             // Front closing latch flap height
LATCH_W   = 30.0;             // Latch width

// -----------------------------------------------------------------------------
// Helper: Chamfered Rigid Panel (Leaves 0.40mm living hinge at perimeter)
// -----------------------------------------------------------------------------
module chamfered_panel(w, l, chamfer_x0=true, chamfer_x1=true, chamfer_y0=true, chamfer_y1=true) {
    ch = PANEL_T - HINGE_T; // 0.80 mm bevel
    difference() {
        translate([0, 0, HINGE_T])
            cube([w, l, ch]);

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
// Monolithic 1-Piece Fold-Up Box
// Layout along X:
// [Left Wall: BOX_H] | [Base Floor: BOX_W] | [Spine Wall: BOX_H] | [Lid Top: LID_W] | [Latch Flap: LATCH_H]
// Layout along Y:
// [Front Roll Tab: TAB_H] | [Front Wall: BOX_H] | [Base Floor: BOX_L] | [Rear Wall: BOX_H] | [Rear Roll Tab: TAB_H]
// -----------------------------------------------------------------------------
module miso_1piece_box() {
    // Coordinate offsets
    x_left_wall   = 0;
    x_base        = BOX_H + V_GAP;
    x_spine       = x_base + BOX_W + V_GAP;
    x_lid         = x_spine + BOX_H + V_GAP;
    x_latch       = x_lid + LID_W + V_GAP;

    y_front_tab   = 0;
    y_front_wall  = TAB_H + V_GAP;
    y_base        = y_front_wall + BOX_H + V_GAP;
    y_rear_wall   = y_base + BOX_L + V_GAP;
    y_rear_tab    = y_rear_wall + BOX_H + V_GAP;

    total_span_x  = x_latch + LATCH_H;
    total_span_y  = y_rear_tab + TAB_H;

    difference() {
        union() {
            // 1. Continuous 0.40 mm living hinge base membrane
            // Horizontal band across all 5 main panels
            translate([0, y_base, 0])
                cube([total_span_x, BOX_L, HINGE_T]);

            // Vertical band for front/rear walls and lock tabs
            translate([x_base, 0, 0])
                cube([BOX_W, total_span_y, HINGE_T]);

            // Flap membranes for corner tabs
            translate([0, y_base - 18.0 - V_GAP, 0])
                cube([BOX_H, 18.0 + V_GAP, HINGE_T]);
            translate([0, y_base + BOX_L, 0])
                cube([BOX_H, 18.0 + V_GAP, HINGE_T]);
            translate([x_spine, y_base - 18.0 - V_GAP, 0])
                cube([BOX_H, 18.0 + V_GAP, HINGE_T]);
            translate([x_spine, y_base + BOX_L, 0])
                cube([BOX_H, 18.0 + V_GAP, HINGE_T]);

            // 2. Rigid Panels (built up to 1.20 mm)
            // A. Base Floor
            translate([x_base, y_base, 0])
                chamfered_panel(BOX_W, BOX_L, true, true, true, true);

            // B. Left Wall (folds up 90 deg)
            translate([x_left_wall, y_base, 0])
                chamfered_panel(BOX_H, BOX_L, false, true, false, false);

            // Left Wall Corner Tabs (tuck into front & rear walls)
            translate([x_left_wall, y_base - 18.0 - V_GAP, 0])
                chamfered_panel(BOX_H * 0.75, 18.0, false, false, false, true);
            translate([x_left_wall, y_base + BOX_L + V_GAP, 0])
                chamfered_panel(BOX_H * 0.75, 18.0, false, false, true, false);

            // C. Front Wall
            translate([x_base, y_front_wall, 0])
                chamfered_panel(BOX_W, BOX_H, false, false, true, true);

            // Front Roll-Over Locking Tab
            translate([x_base + (BOX_W - SLOT_W) / 2 - 2.0, y_front_tab, 0]) {
                chamfered_panel(SLOT_W + 4.0, TAB_H, false, false, false, true);
                translate([2.0, 1.0, HINGE_T])
                    cube([SLOT_W, 2.0, PANEL_T + 0.3]);
            }

            // D. Rear Wall
            translate([x_base, y_rear_wall, 0])
                chamfered_panel(BOX_W, BOX_H, false, false, true, true);

            // Rear Roll-Over Locking Tab
            translate([x_base + (BOX_W - SLOT_W) / 2 - 2.0, y_rear_tab, 0]) {
                chamfered_panel(SLOT_W + 4.0, TAB_H, false, false, true, false);
                translate([2.0, TAB_H - 3.0, HINGE_T])
                    cube([SLOT_W, 2.0, PANEL_T + 0.3]);
            }

            // E. Spine / Right Wall (connects Base to Lid)
            translate([x_spine, y_base, 0])
                chamfered_panel(BOX_H, BOX_L, true, true, false, false);

            // Spine Corner Tabs (tuck into front & rear walls)
            translate([x_spine + BOX_H * 0.25, y_base - 18.0 - V_GAP, 0])
                chamfered_panel(BOX_H * 0.75, 18.0, false, false, false, true);
            translate([x_spine + BOX_H * 0.25, y_base + BOX_L + V_GAP, 0])
                chamfered_panel(BOX_H * 0.75, 18.0, false, false, true, false);

            // F. Integrated Lid Top (folds 90 deg over Spine to close box)
            translate([x_lid, y_base, 0])
                chamfered_panel(LID_W, BOX_L, true, true, false, false);

            // G. Lid Front Closing Latch (folds 90 deg down over Left Wall)
            translate([x_latch, y_base + (BOX_L - LATCH_W) / 2, 0]) {
                chamfered_panel(LATCH_H, LATCH_W, true, false, false, false);
                // Snap nub wedge to latch securely into Left Wall slot
                translate([LATCH_H - 3.0, 3.0, HINGE_T])
                    cube([2.0, LATCH_W - 6.0, PANEL_T + 0.2]);
            }
        }

        // 3. Precision Floor Retention Slots (for roll-over lock tabs)
        translate([x_base + (BOX_W - SLOT_W) / 2, y_base + 1.2, -0.5])
            cube([SLOT_W, SLOT_T, PANEL_T + 2.0]);
        translate([x_base + (BOX_W - SLOT_W) / 2, y_base + BOX_L - SLOT_T - 1.2, -0.5])
            cube([SLOT_W, SLOT_T, PANEL_T + 2.0]);

        // 4. Left Wall Latch Slot (receives the Lid closing snap wedge)
        translate([x_left_wall + 1.2, y_base + (BOX_L - (LATCH_W - 4.0)) / 2, -0.5])
            cube([SLOT_T, LATCH_W - 4.0, PANEL_T + 2.0]);

        // 5. Debossed Gift Personalization on Lid Top ("M I S O  ♥" & "FOR MAISHA")
        translate([x_lid + LID_W / 2, y_base + BOX_L / 2 + 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("M I S O  ♥", size = 7.5, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");

        translate([x_lid + LID_W / 2, y_base + BOX_L / 2 - 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("FOR MAISHA", size = 4.2, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    }
}

miso_1piece_box();
