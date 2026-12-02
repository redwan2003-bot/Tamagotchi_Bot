// Miso enclosure: internal component and wire-routing visualization
// Uses the verified production enclosure geometry from miso_enclosure.scad.
// Units: millimetres.

use <miso_enclosure.scad>

$fn = 48;
show_optics = is_undef(show_optics) ? true : show_optics;
show_shell = is_undef(show_shell) ? true : show_shell;

module board(size, pcb_color = [0.05, 0.35, 0.65]) {
    color(pcb_color) cube(size, center = true);
}

module pin_header(count = 6, pitch = 2.54) {
    for (i = [0 : count - 1])
        translate([(i - (count - 1) / 2) * pitch, 0, 0])
            color([0.85, 0.65, 0.12]) cube([0.55, 0.55, 3.0], center = true);
}

module esp32_c3() {
    translate([13.5, 22.0, 4.9]) {
        board([22.52, 18.0, 1.6], [0.05, 0.28, 0.55]);
        translate([0, 7.65, 1.1]) color("Silver") cube([8.8, 2.7, 2.6], center = true);
        translate([0, -1.8, 1.05]) color([0.08, 0.08, 0.08]) cube([7.0, 7.0, 0.9], center = true);
        translate([-10.2, 0, 0.9]) rotate([0, 90, 0]) pin_header(7);
        translate([ 10.2, 0, 0.9]) rotate([0, 90, 0]) pin_header(7);
    }
}

module tft_module() {
    translate([0, 25.0, 20.0]) {
        board([58.0, 34.5, 1.6], [0.08, 0.18, 0.32]);
        translate([0, -0.5, 1.15]) color([0.04, 0.05, 0.06]) cube([38.2, 30.5, 0.9], center = true);
        translate([0, -0.5, 1.66]) color([0.08, 0.72, 0.90]) cube([35.4, 28.4, 0.12], center = true);
        translate([21.5, 14.8, 0.7]) pin_header(8);
    }
}

module inmp441() {
    translate([-20.0, 4.9, 10.0]) rotate([90, 0, 0]) {
        board([14.0, 14.0, 1.2], [0.16, 0.52, 0.30]);
        translate([0, 0, 0.9]) color("Silver") cylinder(r = 2.3, h = 1.1, center = true);
        translate([0, 5.6, 0.8]) rotate([0, 0, 90]) pin_header(6);
    }
}

module five_volt_input() {
    // Fits the existing 29 x 17.8 mm rear-left power-board cradle.
    translate([-11.0, 39.5, 6.0]) {
        board([17.3, 28.5, 1.6], [0.72, 0.12, 0.12]);
        translate([0, 14.0, 1.0]) color("Silver") cube([9.2, 3.0, 3.0], center = true);
        translate([0, -5.0, 1.0]) color([0.06, 0.06, 0.06]) cube([6.5, 6.5, 1.0], center = true);
    }
}

module slide_switch() {
    translate([13.0, 51.8, 8.0]) {
        color([0.10, 0.10, 0.11]) cube([8.0, 4.0, 3.8], center = true);
        translate([0, 2.6, 0]) color("Silver") cube([1.5, 3.0, 1.5], center = true);
        for (x = [-2.54, 0, 2.54])
            translate([x, -2.8, 0]) color([0.85, 0.65, 0.12]) cube([0.55, 3.0, 0.55], center = true);
    }
}

module acrylic_plate() {
    color([0.20, 0.85, 1.0, 0.38])
        translate([0, 10.0, 54.2])
            rotate([45, 0, 0])
                translate([-20.0, -1.0, -42.0])
                    cube([40.0, 2.0, 42.0]);
}

module wire_segment(a, b, diameter = 0.75, wire_color = [0.9, 0.1, 0.1]) {
    color(wire_color)
        hull() {
            translate(a) sphere(d = diameter);
            translate(b) sphere(d = diameter);
        }
}

module wire_path(points, diameter = 0.75, wire_color = [0.9, 0.1, 0.1]) {
    for (i = [0 : len(points) - 2])
        wire_segment(points[i], points[i + 1], diameter, wire_color);
}

module routed_wiring() {
    // TFT harness: exits the dedicated slot at X=12..26, Y=39..43.5.
    tft_route = [[21.5, 39.8, 20.7], [21.5, 41.2, 17.2], [25.8, 37.0, 12.0], [25.8, 31.5, 7.0], [22.0, 29.5, 6.3]];
    for (n = [0 : 7])
        wire_path([for (p = tft_route) [p[0] - n * 0.72, p[1], p[2]]], 0.52,
            n == 0 ? [0.92, 0.15, 0.10] :
            n == 1 ? [0.05, 0.05, 0.05] :
            n == 2 ? [1.00, 0.72, 0.05] :
            n == 3 ? [0.95, 0.45, 0.05] :
            n == 4 ? [0.55, 0.20, 0.85] :
            n == 5 ? [0.10, 0.65, 0.95] :
            n == 6 ? [0.25, 0.80, 0.25] : [0.95, 0.95, 0.95]);

    // Microphone I2S harness follows the front floor edge, away from TFT SPI.
    mic_route = [[-14.0, 5.8, 9.8], [-14.0, 8.0, 5.2], [-4.0, 8.0, 5.2], [3.0, 12.0, 5.2], [5.0, 17.0, 5.2]];
    for (n = [0 : 4])
        wire_path([for (p = mic_route) [p[0], p[1] + n * 0.65, p[2]]], 0.50,
            n == 0 ? [0.92, 0.15, 0.10] :
            n == 1 ? [0.05, 0.05, 0.05] :
            n == 2 ? [1.00, 0.72, 0.05] :
            n == 3 ? [0.10, 0.65, 0.95] : [0.55, 0.20, 0.85]);

    // Power input to switch, switched 5 V to ESP32, and direct ground return.
    wire_path([[-2.0, 48.0, 6.5], [4.0, 48.0, 6.5], [8.0, 50.0, 8.0]], 0.90, [0.92, 0.15, 0.10]);
    wire_path([[13.0, 49.0, 8.0], [22.0, 43.0, 7.0], [24.0, 32.0, 6.5], [22.0, 29.0, 6.0]], 0.90, [0.92, 0.15, 0.10]);
    wire_path([[-2.0, 46.8, 6.0], [0.0, 42.0, 5.2], [4.0, 33.0, 5.2], [5.0, 26.0, 5.2]], 0.90, [0.05, 0.05, 0.05]);
}

// Ghosted production shell and insert. Rear hatch is intentionally omitted to
// make the installed parts visible from the service side.
if (show_shell)
    color([0.90, 0.94, 1.00, 0.055]) outer_shell_assembled();
// The solid optical insert body is hidden in this service view because its
// many translucent faces would obscure the electronics. The real acrylic,
// TFT mask and all production-shell mounting coordinates remain unchanged.
if (show_shell)
    color([0.15, 0.17, 0.20, 0.13]) tft_mask_plate_assembled();

if (show_optics) {
    acrylic_plate();
    tft_module();
}
esp32_c3();
inmp441();
five_volt_input();
slide_switch();
routed_wiring();

