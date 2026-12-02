// =============================================================================
// Miso â€” 1-Piece Monolithic Fold-Up Gift Box (Tray & Lid Integrated)
// Larger-bed revision: flat footprint 292.6 x 252.8 mm; allow additional brim margin.
// Tray and Lid are joined via living hinges â€” 100% glue-free assembly
// Fits enclosure envelope 66 x 56 x 63.5 mm, ears included; orient 56 along X and 66 along Y.
// =============================================================================

$fn = 32;

// -----------------------------------------------------------------------------
// Parameters
// -----------------------------------------------------------------------------
LAYER_H   = 0.20;             // Stock layer height
HINGE_T   = 2 * LAYER_H;      // 0.40 mm living hinge membrane (2 layers)
PANEL_T   = 6 * LAYER_H;      // 1.20 mm rigid panel thickness (6 layers)
V_GAP     = 1.20;             // Fold groove gap width

// Panel spans, not guaranteed clear internal dimensions.
// Conservative clear envelope after wall/tab allowances: 58.8 x 68.8 x 67.6 mm.
BOX_W     = 66.0;             // Base panel X span; accommodates the 56 mm enclosure depth
BOX_L     = 76.0;             // Base panel Y span; accommodates the 66 mm enclosure width
BOX_H     = 70.0;             // Wall panel height; accommodates 63.5 mm including ears

// Mechanical Flaps & Latches
TAB_H     = 16.0;             // Front/rear roll-over lock tab height
SLOT_W    = 24.0;             // Roll-tab nub width
SLOT_T    = 3.0;             // 2 mm nub plus 0.5 mm clearance at either end
SLOT_CLEAR = 0.5;
assert(BOX_W - 6*PANEL_T >= 56);
assert(BOX_L - 6*PANEL_T >= 66);
assert(BOX_H - 2*PANEL_T >= 63.5);
LID_W     = BOX_W + PANEL_T + 0.6; // Lid span = base span + wall thickness + closure allowance
LATCH_H   = 14.0;             // Front closing latch flap height
LATCH_W   = 30.0;             // Latch width

// -----------------------------------------------------------------------------
// Helper: Chamfered Rigid Panel (Leaves 0.40mm living hinge at perimeter)
// -----------------------------------------------------------------------------
module chamfered_panel(w, l, chamfer_x0=true, chamfer_x1=true, chamfer_y0=true, chamfer_y1=true) {
    ch = PANEL_T - HINGE_T; // 0.80 mm bevel
    difference() {
        translate([0, 0, HINGE_T - 0.02])
            cube([w, l, ch + 0.02]);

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

        // 3. Roll-tab receiving slots in front/rear WALLS, not the floor.
        // Reflect each 2 mm nub about the midpoint of its 180-degree hinge.
        front_hinge_y = TAB_H + V_GAP/2;
        front_nub_y = 2.0;
        front_slot_y = 2*front_hinge_y - front_nub_y;
        rear_hinge_y = y_rear_tab - V_GAP/2;
        rear_nub_y = y_rear_tab + TAB_H - 2.0;
        rear_slot_y = 2*rear_hinge_y - rear_nub_y;
        for (sy = [front_slot_y, rear_slot_y])
            translate([x_base + (BOX_W-SLOT_W)/2-SLOT_CLEAR, sy-SLOT_T/2, -0.5])
                cube([SLOT_W+2*SLOT_CLEAR, SLOT_T, PANEL_T+2.0]);

        // 4. Lid nub sits about 12 mm below the top of the left wall.
        // Include half of the fold gap in the ideal hinge-axis projection.
        latch_slot_x = LATCH_H - 2.0 + V_GAP/2;
        translate([latch_slot_x-SLOT_T/2,
                   y_base+(BOX_L-(LATCH_W-6.0))/2-SLOT_CLEAR, -0.5])
            cube([SLOT_T, LATCH_W-6.0+2*SLOT_CLEAR, PANEL_T+2.0]);

        // 5. Debossed Gift Personalization on Lid Top ("M I S O  â™¥" & "FOR MAISHA")
        translate([x_lid + LID_W / 2, y_base + BOX_L / 2 + 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("M I S O  â™¥", size = 7.5, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");

        translate([x_lid + LID_W / 2, y_base + BOX_L / 2 - 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("FOR MAISHA", size = 4.2, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    }
}

miso_1piece_box();
