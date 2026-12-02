# Miso Holographic Tamagotchi — Physical Assembly Guide

**Version:** 2.1.0  
**Target Hardware:** ESP32-C3 SuperMini (`22.52 × 18.0 mm`), 1.8" ST7735S TFT, 40×42 mm Beam Splitter Glass, INMP441 MEMS Mic, 1000 mAh LiPo  
**Difficulty:** Intermediate (Requires soldering, heat-set insert tool or soldering iron, and careful optical handling)

---

## 1. Bill of Materials & Required Tools

### Hardware Components
* 1× ESP32-C3 SuperMini Microcontroller (`22.52 × 18.0 mm`, `ESP32-C3FN4`)
* 1× 1.8-inch ST7735S SPI TFT LCD Breakout (128×160 px)
* 1× 50/50 Beam Splitter Glass Plate ($40.0 \times 42.0 \times 1.2\text{ mm}$, dielectric or semi-reflective)
* 1× INMP441 I2S MEMS Microphone Breakout ($14 \times 14\text{ mm}$)
* 1× TP4056 USB-C Li-Ion Charger Board with DW01A protection ($29 \times 17.3\text{ mm}$)
* 1× SPDT Miniature Slide Switch (SS12D00G3 or similar)
* 1× 3.7V 1000 mAh LiPo Battery (Model 103450 or 603450, $\le 50 \times 34 \times 6\text{ mm}$)
* 4× M2 × 3.5 mm OD × 4 mm L Brass Threaded Heat-Set Inserts
* 4× M2 × 6 mm Socket Head Cap Screws
* 1× Thin adhesive closed-cell foam ring or silicone gasket ($\approx 1\text{ mm}$ thick, $\varnothing 4\text{ mm}$ with $\varnothing 1.5\text{ mm}$ center hole)
* 1× Self-adhesive black velvet flocking sheet (or ultra-matte black PLA insert)
* 4× Non-slip silicone rubber bumper feet ($\varnothing 6\text{ mm} \times 2\text{ mm}$)

### Tools Required
* Soldering iron (with fine chisel tip for wiring and heat-set insert tip)
* Digital Multimeter (for [WIRING_CHECKLIST.md](file:///e:/Customer%20Projects/docs/WIRING_CHECKLIST.md))
* 1.5 mm Hex Key / Allen wrench (for M2 socket screws)
* Microfiber optical lens cloth & 99% Isopropyl Alcohol (IPA)
* Nitrile / lint-free cotton gloves (essential for handling optical glass)
* Kapton electrical tape & non-conductive double-sided foam tape

---

## 2. Assembly Order of Operations

Follow this exact sequential order to prevent trapped wires, scratched optics, or acoustic leaks:

```
┌────────────────────────────────────────────────────────┐
│  STEP 1: 3D Prints Inspection & Heat-Set Inserts      │
└───────────────────────────┬────────────────────────────┘
                            ▼
┌────────────────────────────────────────────────────────┐
│  STEP 2: Matte-Black Optical Cavity Dry-Fit            │
└───────────────────────────┬────────────────────────────┘
                            ▼
┌────────────────────────────────────────────────────────┐
│  STEP 3: TFT Screen Prep (PEEL FILM!) & Ceiling Mount │
└───────────────────────────┬────────────────────────────┘
                            ▼
┌────────────────────────────────────────────────────────┐
│  STEP 4: 40x42 mm Beam Splitter Glass Installation     │
└───────────────────────────┬────────────────────────────┘
                            ▼
┌────────────────────────────────────────────────────────┐
│  STEP 5: INMP441 Microphone Seating & Foam Gasket      │
└───────────────────────────┬────────────────────────────┘
                            ▼
┌────────────────────────────────────────────────────────┐
│  STEP 6: Power Harness, TP4056 & Slide Switch Mount    │
└───────────────────────────┬────────────────────────────┘
                            ▼
┌────────────────────────────────────────────────────────┐
│  STEP 7: LiPo Battery & Isolation Floor                │
└───────────────────────────┬────────────────────────────┘
                            ▼
┌────────────────────────────────────────────────────────┐
│  STEP 8: Rear Shell Closure & Final Quality Check      │
└────────────────────────────────────────────────────────┘
```

---

### Step 1: 3D Prints Inspection & Heat-Set Inserts

1. Clean any stringing or support burrs from the 3D-printed enclosure parts:
   * **Main Front Chassis** (optical chamber + front viewing window).
   * **Top Display Ceiling Bezel**.
   * **Battery Isolation Floor Plate**.
   * **Rear Electronics Hatch**.
2. Set soldering iron to **$220^\circ\text{C}-240^\circ\text{C}$**.
3. Place an M2 brass threaded insert onto the tip, align perpendicularly over the 4 screw bosses on the main chassis, and gently press until flush with the plastic rim.
4. Allow plastic to cool completely before test-threading M2 screws.

---

### Step 2: Optical Cavity & Matte-Black Insert Dry-Fit

> [!IMPORTANT]
> **Why the chamber must be dead black:**  
> The Pepper's Ghost illusion relies on the viewer seeing *only* the reflected photons from the cat pixels. Any light reflecting off the back wall or floor of the chamber will break the illusion and reveal the interior enclosure walls.

1. Cut a piece of self-adhesive black velvet/flocking to line the inside back wall and floor of the optical cavity:
   * Floor area: $\approx 42\text{ mm} \times 32\text{ mm}$
   * Rear wall: $\approx 42\text{ mm} \times 28\text{ mm}$
2. Smooth down the velvet to eliminate bubbles. If using the printed ultra-matte black insert, slide it into the cavity rebate and ensure it sits flat without warping.
3. Verify that when looking through the front aperture, the entire cavity appears pitch black under room lighting.

---

### Step 3: ST7735S 1.8" TFT Display Preparation & Anti-Reflection Mask Installation

> [!CAUTION]
> **PEEL THE SCREEN FILM NOW!**  
> Every ST7735S module ships with a thin factory protective shipping film (often with a small green or red pull-tab in the corner). If you do not peel this film before sealing the enclosure, the hologram will have severe double-reflection ghosting and optical haze.

1. Gently peel the protective film off the glass active area using the tab.
2. Clean any remaining adhesive residue with a clean microfiber cloth and a dab of isopropyl alcohol.
3. **Install the Anti-Reflection Display Mask (`miso_display_mask.stl`):**
   * Place the thin 0.8 mm matte black mask layer directly over the face of the display before mounting.
   * This critical optical baffle covers the red/blue PCB borders, solder pins, and metal frame so **only the active 160×128 pixel matrix is exposed**, preventing the PCB edge from reflecting onto the 45° acrylic/glass beam splitter.
4. Place the display **face down** into the top ceiling bezel:
   * The display must point **downwards** directly into the optical cavity.
   * Align the display PCB against the registration pins.
5. Route the 8-conductor wiring harness (`SCK, MOSI, RST, DC, CS, BLK, 3V3, GND`) through the designated top wire channel toward the rear electronics bay.
6. Fasten the display bezel securely to the top of the chassis.

---

### Step 4: 40×42 mm Beam Splitter Glass Installation

> [!TIP]
> **Handle with gloves:** Fingerprints on the internal faces of the glass cannot be wiped once the chassis is closed.

1. Put on clean nitrile or lint-free cotton gloves.
2. Inspect the $40.0\text{ mm (W)} \times 42.0\text{ mm (H)} \times 1.2\text{ mm}$ glass plate. Clean both surfaces thoroughly with IPA and a microfiber lens cloth until free of dust and specks.
3. Slide the glass plate gently down the **45.0-degree guide rails** located inside the optical cavity:
   * The plate must slant backward from top-front to bottom-rear at an exact $45.0^\circ$ angle.
   * Slide until it seats firmly on the bottom retaining lip.
4. Install the small top retention clip or apply two tiny drops of UV glue / neutral B-7000 adhesive at the extreme glass corners (outside the viewing viewport) to prevent vibration rattling.

---

### Step 5: INMP441 Microphone Seating & Acoustic Waveguide Gasket

> [!IMPORTANT]
> **Acoustic Isolation is Critical:**  
> The INMP441 MEMS microphone has an acoustic port hole on the bottom of its PCB. If sound leaks into the internal chassis cavity, enclosure resonance and ambient noise will degrade wake word detection accuracy.

1. Locate the $1.5\text{ mm}$ acoustic pinhole on the lower front bezel of the enclosure.
2. Place the thin circular foam gasket ($\approx 1\text{ mm}$ thick with center hole) directly over the acoustic pinhole on the inside face.
3. Press the INMP441 breakout board firmly against the foam gasket:
   * Ensure the small golden MEMS acoustic hole is centered over the gasket hole.
   * Secure the INMP441 board using the internal retention bracket or M2 screw.
4. Confirm that the acoustic channel to the outside world is 100% open and airtight around the perimeter.

---

### Step 6: Power Harness, MCU Cradle, TP4056 & Slide Switch Mount (Battery-Omitted Build)

> **CRITICAL FLASHING SAFETY: Always keep the SPDT slide switch in the OFF position whenever flashing firmware over the ESP32-C3's onboard USB-C port, and never connect external 5V to the TP4056 while the ESP32-C3 is plugged into a PC.**

1. **ESP32-C3 SuperMini:**
   * Seat the ESP32-C3 SuperMini (`22.52 × 18.0 mm`) into the printed **`23.0 × 18.5 mm` standoff cradle** on the rear chamber divider, orienting its onboard USB-C port toward the upper notch.
2. **SPDT Slide Switch (SS12D00 / SS12D00G3 / SS12D10):**
   * Slide the miniature switch down into the internal retention cradle on the right side wall until its body seats against the bottom stop shelf.
   * Its $1.6 \times 1.6\text{ mm}$ actuator knob pokes cleanly through the $6.2 \times 2.6\text{ mm}$ side throw slot, protruding into the ergonomic $12.0 \times 6.0\text{ mm}$ outer relief bezel for effortless flicking.
3. **TP4056 USB-C Board:**
   * Place the TP4056 board face-up into the dedicated floor cradle:
     * The board slides between the 17.8 mm side guide rails and rests on the 1.8 mm standoffs.
     * The front edge of the PCB rests against the solid stop wall (which merges into the main optical divider), ensuring that when a USB-C cable is inserted into the rear port, the insertion force is completely absorbed by the chassis wall without shifting the board.
4. **Wiring Interconnects (Direct USB-C Powered):**
   * Leave TP4056 `B+` and `B-` pads unconnected (battery omitted).
   * Solder a wire from TP4056 `OUT+` (or `VBUS+`) to one terminal of the SPDT slide switch.
   * Solder a wire from the center common terminal of the SPDT switch to ESP32-C3 `5V (VIN)`.
   * Solder a wire from TP4056 `OUT-` (or `GND`) directly to the common ground bus / ESP32-C3 `GND`.

---

### Step 7: Battery Omission Notice & Cable Management

* **Battery Omitted:** Since the customer omitted the LiPo battery from this build, `miso_battery_floor.stl` is **NOT required to print or install**.
* The rear electronics bay provides ample room for clean wire routing and heat dissipation.
* Use a small piece of Kapton tape over the TP4056 solder terminals to keep the bay tidy.

---

### Step 8: Rear Shell Closure & Final Quality Check

1. Tuck all excess wire slack neatly into the bay.
2. Place the **Rear Hatch (`miso_rear_hatch.stl`)** over the electronics bay:
   * The USB-C socket lines up with the $10.0 \times 4.2\text{ mm}$ inner port cutout.
   * The $13.5 \times 7.5\text{ mm}$ outer relief pocket ensures that standard USB-C cable connector heads (such as Anker or Apple cables) fully seat and latch into the socket without colliding with the hatch wall.
   * The $\varnothing 2.2\text{ mm}$ pinhole aligns with the onboard TP4056 status LEDs.
3. Fasten the 4× M2 × 6 mm socket head cap screws into the brass heat-set inserts (screw heads seat flush inside the printed countersinks).
4. Stick 4× silicone non-slip rubber bumper feet onto the bottom four corners of the base.

---

## 3. Optical Alignment & Quality Checklist

Before boxing the gift, perform this final verification:

1. **Power On:** Slide the switch to **ON**.
   * Display backlight illuminates and fades to 15% sleep mode.
   * Miso cat face appears floating upright in the middle of the dark box.
2. **Hologram Transparency Check:**
   * Look directly through the front window: the black background of the screen must be 100% invisible.
   * The cat should appear as a sharp, vibrant virtual 3D hologram hovering in mid-air.
   * If text or facial orientation is backwards, confirm hardware MADCTL mirroring is active (`setHologramMirroring(true)`).
3. **Voice Wake Word Test:**
   * Stand 1 meter away and say: **"Miso!"**
   * The onboard active-LOW blue LED on `GPIO8` pulses, the screen fades to 100% brightness, and Miso winks with sparkle eyes, plays the happy hearts bounce (4s), then idles (20s) before returning to gentle sleep.
4. **Charging Verification:**
   * Plug USB-C into the rear port: Red charging LED glows through the rear light pipe.
