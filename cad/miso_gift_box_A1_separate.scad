// Miso A1 two-plate fold-up gift box. Dimensions in millimetres.
// Tray flat 208.4 x 244.8 mm; lid flat 129.4 x 169.8 mm.
// Target enclosure 66 x 56 x 63.5 mm including ears.
// Tray panel spans 66 x 76; orient enclosure depth along X, width along Y.
// Lid uses a generous clearance allowance for layered folded corners.
// Actual hinge bend and closure fit require a test print.
// PART="tray" or "lid" exports one separate connected part.






PART = "all";




$fn = 32;


LAYER_H   = 0.20;
HINGE_T   = 2 * LAYER_H;
PANEL_T   = 6 * LAYER_H;
V_GAP     = 1.20;


TRAY_W    = 66.0;
TRAY_L    = 76.0;
TRAY_H    = 70.0;
TAB_H     = 12.0;
SLOT_W    = 24.0;
SLOT_T    = 3.0;


CLEARANCE = 10.60;
LID_W     = TRAY_W + 2 * PANEL_T + CLEARANCE;
LID_L     = TRAY_L + 2 * PANEL_T + CLEARANCE;
LID_H     = 24.0;
LID_TAB_H = 14.0;
LID_SLOT_W = 20.0;




module chamfered_panel(w, l, chamfer_x0=true, chamfer_x1=true, chamfer_y0=true, chamfer_y1=true) {
    ch = PANEL_T - HINGE_T;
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




assert(TRAY_W - 6*PANEL_T >= 56);
assert(TRAY_L - 6*PANEL_T >= 66);
assert(TRAY_H - 2*PANEL_T >= 63.5);
assert(TRAY_W+2*(TRAY_H+V_GAP)+6 <= 256);
assert(TRAY_L+2*(TRAY_H+TAB_H+2*V_GAP)+6 <= 256);
module fold_tray() {


    base_x = TRAY_H + V_GAP;
    base_y = TAB_H + V_GAP + TRAY_H + V_GAP;
    total_w = TRAY_W + 2 * (TRAY_H + V_GAP);
    total_l = TRAY_L + 2 * (TRAY_H + TAB_H + 2 * V_GAP);

    difference() {
        union() {


            translate([base_x, 0, 0])
                cube([TRAY_W, total_l, HINGE_T]);
            translate([0, base_y - 20.0, 0])
                cube([total_w, TRAY_L + 40.0, HINGE_T]);



            translate([base_x, base_y, 0])
                chamfered_panel(TRAY_W, TRAY_L, true, true, true, true);


            translate([0, base_y, 0])
                chamfered_panel(TRAY_H, TRAY_L, false, true, false, false);


            translate([base_x + TRAY_W + V_GAP, base_y, 0])
                chamfered_panel(TRAY_H, TRAY_L, true, false, false, false);


            translate([0, base_y - 18.0 - V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, false, true);
            translate([0, base_y + TRAY_L + V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, true, false);


            translate([base_x + TRAY_W + V_GAP + TRAY_H * 0.25, base_y - 18.0 - V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, false, true);
            translate([base_x + TRAY_W + V_GAP + TRAY_H * 0.25, base_y + TRAY_L + V_GAP, 0])
                chamfered_panel(TRAY_H * 0.75, 18.0, false, false, true, false);


            translate([base_x, TAB_H + V_GAP, 0])
                chamfered_panel(TRAY_W, TRAY_H, false, false, true, true);


            translate([base_x + (TRAY_W - SLOT_W) / 2 - 2.0, 0, 0]) {
                chamfered_panel(SLOT_W + 4.0, TAB_H, false, false, false, true);

                translate([2.0, 1.0, HINGE_T])
                    cube([SLOT_W, 2.0, PANEL_T + 0.3]);
            }


            translate([base_x, base_y + TRAY_L + V_GAP, 0])
                chamfered_panel(TRAY_W, TRAY_H, false, false, true, true);


            translate([base_x + (TRAY_W - SLOT_W) / 2 - 2.0, base_y + TRAY_L + V_GAP + TRAY_H + V_GAP, 0]) {
                chamfered_panel(SLOT_W + 4.0, TAB_H, false, false, true, false);

                translate([2.0, TAB_H - 3.0, HINGE_T])
                    cube([SLOT_W, 2.0, PANEL_T + 0.3]);
            }
        }



        translate([base_x + (TRAY_W - SLOT_W) / 2 - 0.5, 2*(TAB_H+V_GAP/2)-2-SLOT_T/2, -0.5])
            cube([SLOT_W+1.0, SLOT_T, PANEL_T + 2.0]);


        translate([base_x + (TRAY_W - SLOT_W) / 2 - 0.5, base_y+TRAY_L+V_GAP+TRAY_H-TAB_H+2-SLOT_T/2, -0.5])
            cube([SLOT_W+1.0, SLOT_T, PANEL_T + 2.0]);
    }
}




module fold_lid() {
    base_x = LID_H + V_GAP;
    base_y = LID_TAB_H + V_GAP + LID_H + V_GAP;
    total_w = LID_W + 2 * (LID_H + V_GAP);
    total_l = LID_L + 2 * (LID_H + LID_TAB_H + 2 * V_GAP);

    difference() {
        union() {

            translate([base_x, 0, 0])
                cube([LID_W, total_l, HINGE_T]);
            translate([0, base_y - 14.0 - V_GAP, 0])
                cube([total_w, LID_L + 2*(14.0 + V_GAP), HINGE_T]);



            translate([base_x, base_y, 0])
                chamfered_panel(LID_W, LID_L, true, true, true, true);


            translate([0, base_y, 0])
                chamfered_panel(LID_H, LID_L, false, true, false, false);


            translate([base_x + LID_W + V_GAP, base_y, 0])
                chamfered_panel(LID_H, LID_L, true, false, false, false);


            translate([0, base_y - 14.0 - V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, false, true);
            translate([0, base_y + LID_L + V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, true, false);


            translate([base_x + LID_W + V_GAP + LID_H * 0.25, base_y - 14.0 - V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, false, true);
            translate([base_x + LID_W + V_GAP + LID_H * 0.25, base_y + LID_L + V_GAP, 0])
                chamfered_panel(LID_H * 0.75, 14.0, false, false, true, false);


            translate([base_x, LID_TAB_H + V_GAP, 0])
                chamfered_panel(LID_W, LID_H, false, false, true, true);


            translate([base_x + (LID_W - LID_SLOT_W) / 2 - 2.0, 0, 0]) {
                chamfered_panel(LID_SLOT_W + 4.0, LID_TAB_H, false, false, false, true);
                translate([2.0, 1.0, HINGE_T])
                    cube([LID_SLOT_W, 2.0, PANEL_T + 0.3]);
            }


            translate([base_x, base_y + LID_L + V_GAP, 0])
                chamfered_panel(LID_W, LID_H, false, false, true, true);


            translate([base_x + (LID_W - LID_SLOT_W) / 2 - 2.0, base_y + LID_L + V_GAP + LID_H + V_GAP, 0]) {
                chamfered_panel(LID_SLOT_W + 4.0, LID_TAB_H, false, false, true, false);
                translate([2.0, LID_TAB_H - 3.0, HINGE_T])
                    cube([LID_SLOT_W, 2.0, PANEL_T + 0.3]);
            }
        }


        translate([base_x + (LID_W - LID_SLOT_W) / 2 - 0.5, 2*(LID_TAB_H+V_GAP/2)-2-SLOT_T/2, -0.5])
            cube([LID_SLOT_W+1.0, SLOT_T, PANEL_T + 2.0]);
        translate([base_x + (LID_W - LID_SLOT_W) / 2 - 0.5, base_y+LID_L+V_GAP+LID_H-LID_TAB_H+2-SLOT_T/2, -0.5])
            cube([LID_SLOT_W+1.0, SLOT_T, PANEL_T + 2.0]);


        translate([base_x + LID_W / 2, base_y + LID_L / 2 + 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("M I S O  ♥", size = 7.5, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");

        translate([base_x + LID_W / 2, base_y + LID_L / 2 - 8.0, PANEL_T - 0.40])
            linear_extrude(height = 0.60)
                text("FOR MAISHA", size = 4.2, font = "Liberation Sans:style=Bold", halign = "center", valign = "center");
    }
}




if (PART == "tray" || PART == 1) {
    fold_tray();
} else if (PART == "lid" || PART == 2) {
    fold_lid();
} else {

    fold_tray();
    translate([TRAY_W + 2 * (TRAY_H + V_GAP) + 20.0, 0, 0])
        fold_lid();
}