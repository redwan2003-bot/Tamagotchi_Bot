// Miso rear-hatch switch actuator cover
// Reference switch: SS-12D00G3-style SPDT miniature slide switch.
// Dimensions in millimetres. Print with the broad outer face on the bed.

$fn = 48;
eps = 0.02;

// Actual rear-hatch opening in miso_enclosure.scad.
shell_slot_x = 7.0;       // switch travel direction
shell_slot_y = 3.5;
switch_travel = 3.0;     // conservative SS-12D00G3 throw

// Nominal switch actuator: 1.5 x 1.5 x 3.0 mm.
actuator_x = 1.5;
actuator_y = 1.5;
socket_clearance = 0.25; // overall XY clearance; 1.75 mm finished socket

// Cover geometry. Full swept X envelope = 3.6 + 3.0 = 6.6 mm.
paddle_x = 3.6;
paddle_y = 3.2;
paddle_z = 2.6;
neck_x = 2.9;
neck_y = 2.9;
neck_inset = 1.25;
socket_depth = 3.25;
edge_radius = 0.55;

socket_x = actuator_x + socket_clearance;
socket_y = actuator_y + socket_clearance;

assert(paddle_x + switch_travel <= shell_slot_x - 0.30,
       "Cover collides with switch-slot ends");
assert(paddle_y <= shell_slot_y - 0.20,
       "Cover is too tall for the shell slot");
assert(neck_x + switch_travel <= shell_slot_x - 0.10,
       "Neck collides with switch-slot ends");
assert(neck_y <= shell_slot_y - 0.20,
       "Neck is too tall for the shell slot");
assert((neck_x-socket_x)/2 >= 0.50,
       "Insufficient neck wall around actuator socket");

module rounded_xy_box(size_x, size_y, size_z, radius) {
    hull() {
        for (x = [-size_x/2 + radius, size_x/2 - radius])
            for (y = [-size_y/2 + radius, size_y/2 - radius])
                translate([x, y, 0]) cylinder(r=radius, h=size_z);
    }
}

module switch_cover(socket_size=socket_x) {
    difference() {
        union() {
            // Outer finger paddle; its underside seats against the hatch.
            rounded_xy_box(paddle_x, paddle_y, paddle_z, edge_radius);

            // Neck enters the hatch opening and engages more of the actuator.
            translate([0, 0, -neck_inset])
                rounded_xy_box(neck_x, neck_y, neck_inset + 0.35, 0.38);

        }

        // Square friction-fit socket, open on the switch side.
        translate([-socket_size/2, -socket_size/2, -neck_inset-eps])
            cube([socket_size, socket_size, socket_depth + eps]);
    }
}

// Printable orientation: outside face down, socket opening upward.
module printable_cover(socket_size=socket_x) {
    translate([0, 0, paddle_z])
        rotate([180, 0, 0])
            switch_cover(socket_size);
}

// Optional three-size calibration set for printer/switch variation.
module calibration_set() {
    for (i = [0:2])
        translate([(i-1)*7, 0, 0])
            printable_cover([1.65, 1.75, 1.85][i]);
}

PART = "cover"; // "cover" or "calibration_set"

if (PART == "cover") printable_cover();
else if (PART == "calibration_set") calibration_set();

