// Empty output means the cover clears the actual rear hatch at both switch limits.
use <miso_enclosure.scad>;
use <miso_switch_cover.scad>;

module installed_cover(x_offset) {
    translate([13.0 + x_offset, 56.0, 8.0])
        rotate([-90, 0, 0])
            switch_cover();
}

union() {
    intersection() {
        rear_hatch_assembled();
        installed_cover(-1.5);
    }
    intersection() {
        rear_hatch_assembled();
        installed_cover(1.5);
    }
}

