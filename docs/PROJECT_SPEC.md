# Miso — Pepper's Ghost Holographic Desktop Tamagotchi
## Project Specification & Single Source of Truth (SSOT)

**Version:** 2.1.0  
**Status:** LOCKED / PENDING USER CONFIRMATION  
**Target Hardware:** ESP32-C3 SuperMini (ESP32-C3FN4 RISC-V 160 MHz, 400 KB SRAM, 4 MB Flash)

---

## 1. Executive Summary

**Miso** is a minimalist, 3D-printed desktop companion featuring a Pepper's Ghost holographic display. Animated character expressions appear to float mid-air inside a dark presentation chamber. Miso is powered by an **ESP32-C3 SuperMini** microcontroller and features completely offline voice wake word detection (**"Miso"**) using an embedded Edge Impulse int8 quantized keyword spotting model.

This document serves as the absolute single source of truth (SSOT) across all engineering disciplines: mechanical CAD (OpenSCAD), electrical hardware / pinout, firmware (PlatformIO / Arduino), and machine learning pipelines.

---

## 2. Locked Hardware Parameters

### 2.1 Microcontroller Unit (MCU)
* **Model:** ESP32-C3 SuperMini (`ESP32-C3FN4`)
* **Dimensions:** 22.52 mm × 18.0 mm × ~3.5 mm (excluding header pins)
* **Processor:** 32-bit RISC-V single-core processor running at 160 MHz
* **Memory:** 400 KB SRAM (384 KB usable SRAM, 16 KB RTC), 4 MB embedded SPI Flash
* **PlatformIO Target:** `board = esp32-c3-devkitm-1`, `framework = arduino`
* **Memory Constraint (Wireless Disabled):** Wi-Fi and Bluetooth MUST remain completely disabled in firmware (no Wi-Fi/BLE stack initialization) to preserve SRAM and flash headroom for the Edge Impulse int8 wake-word model and double-buffered display sprites.
* **USB Configuration:** Native USB CDC on boot enabled (`ARDUINO_USB_CDC_ON_BOOT=1`, `ARDUINO_USB_MODE=1`), routed to dedicated USB D- (**GPIO18**) and USB D+ (**GPIO19**) pins.

### 2.2 Display Subsystem
* **Model:** 1.8-inch SPI TFT LCD Breakout (ST7735S driver IC)
* **Resolution:** 128 × 160 pixels
* **Active Display Area:** 28.03 mm (W) × 35.04 mm (H)
* **Module Dimensions:** ~34.0 mm × 56.0 mm × 4.0 mm
* **Interface:** 4-wire Hardware SPI + DC + RST + CS + Backlight PWM (`BLK_PWM`)
* **Operating Orientation:** Landscape mode (logical resolution: 160 × 128 px, or cropped 128 × 128 px for cubic beam splitters)
* **Optical Reflection Compensation:** Hardware register inversion (`MADCTL` register configuration) to horizontally mirror the rendered frame so that it appears correctly oriented when viewed through the 45-degree reflection.

### 2.3 Beam Splitter (Optical Glass / Prism)
The optical chamber supports two parametric configurations:
1. **Flat Glass Plate (Default):**
   * **Dimensions:** 40.0 mm (W) × 42.0 mm (H) × 1.2 mm thickness
   * **Material:** 50/50 semi-reflective beam splitter glass (dielectric coating preferred, or neutral semi-transparent acrylic/glass)
   * **Mounting Angle:** Fixed 45.0 degrees relative to horizontal display plane
   * **Viewing Aperture:** 160 × 128 aspect projection
2. **Prism Cube (Parametric Toggle):**
   * **Dimensions:** 30.0 mm × 30.0 mm × 30.0 mm solid cube
   * **Type:** 50/50 non-polarizing beam splitter cube
   * **Display Viewport:** Cropped 128 × 128 pixel square active region centered on the display (`USE_30MM_PRISM_CROP`)

### 2.4 Microphone (Audio Capture Subsystem)
* **Model:** INMP441 I2S Omnidirectional MEMS Microphone Breakout
* **Module Dimensions:** 14.0 mm × 14.0 mm × 1.6 mm
* **Acoustic Port:** Bottom-ported MEMS acoustic hole (requires airtight sound channel / acoustic waveguide to the enclosure exterior)
* **Channel Configuration:** `L/R` pin tied directly to `GND` (Left channel selected)
* **Digital Interface:** I2S standard format (BCLK / SCK, WS / FS, SD / DATA)
* **Audio Stream Parameters:** 16,000 Hz sample rate, 16-bit signed PCM, single channel (mono)

### 2.5 Power & Port Subsystem (Direct USB-C Powered Build — Battery Omitted)
* **Battery Status:** **Omitted / Ignored by Customer.** No LiPo cell is installed in this build.
  * Internal `miso_battery_floor.stl` is optional / not required to print.
  * Rear bay cavity provides extra room for neat wire routing and passive airflow.
* **Rear USB-C Power Board:** TP4056 USB-C Board
  * Module footprint: 28.5 mm (L) × 17.3 mm (W) × 4.2 mm (H with USB-C receptacle)
  * Mounted in a dedicated rigid floor cradle with an integrated front stop wall to absorb USB-C cable insertion force.
  * Input: 5 V via rear USB-C port (cable overmold relief pocket on rear hatch ensures full connector latching).
  * Status LEDs: Aligned with a 2.2 mm rear hatch optical pinhole.
* **Power Switch:** SPDT Miniature Slide Switch (SS12D00 / SS12D00G3 / SS12D10)
  * Body footprint: 8.6 mm (L) × 4.4 mm (W) × 4.0 mm (H)
  * Mounting: Drop-in internal retention cradle on the right side wall with 6.2 mm × 2.6 mm through-wall knob slot and 12.0 × 6.0 mm outer finger relief bezel.
* **Power Path:** `Rear USB-C 5V -> TP4056 5V/OUT+ -> SPDT Slide Switch -> ESP32-C3 5V (VIN) and GND`
* **Battery ADC Divider:** Omitted.

> **CRITICAL SAFETY NOTE: Keep the SPDT slide switch in the OFF position whenever flashing or monitoring the ESP32-C3 over its internal onboard USB-C port, and never connect external 5V to the TP4056 while the internal ESP32-C3 USB-C port is plugged into a PC.**

### 2.6 Wake Word Engine
* **Target Keyword:** **"Miso"** (label: `miso`)
* **Inference Engine:** Edge Impulse int8 quantized EON Compiler engine
* **Input Window:** 1,000 ms (16,000 samples at 16 kHz)
* **Sliding Window Stride:** 250 ms (4 inferences per second)
* **Detection Threshold:** Confidence score $\ge 0.80$
* **Debounce / Smoothing:** 2 consecutive affirmative frames required + 3.0-second cooldown to prevent false triggers
* **Execution Location:** 100% on-device local inference (Wi-Fi and Bluetooth completely disabled)

---

## 3. Locked Safe-GPIO Pinout for ESP32-C3 SuperMini

The ESP32-C3 reserves **GPIO18 (USB D-)** and **GPIO19 (USB D+)** for native USB CDC/JTAG, and uses **GPIO2**, **GPIO8**, and **GPIO9** as boot strapping pins.

This pinout uses **zero strapping pins (GPIO2/8/9)** and **zero USB pins (GPIO18/19)** for external peripherals:

| Peripheral | Signal / Function | ESP32-C3 GPIO | Hardware Functionality / Notes |
| :--- | :--- | :--- | :--- |
| **ST7735S Display** | SPI SCK | **GPIO 4** | Hardware SPI Clock (`FSPI SCK`) |
| | SPI MOSI | **GPIO 6** | Hardware SPI Data Out (`FSPI MOSI`) |
| | Chip Select (CS) | **GPIO 7** | Hardware SPI Chip Select (`FSPI CS0`) |
| | Data / Command (DC) | **GPIO 5** | Mode select (High = Data, Low = Command) |
| | Display Reset (RST) | **GPIO 10** | Active-low hardware reset |
| | Backlight PWM (`BLK_PWM`) | **GPIO 3** | LEDC hardware PWM brightness dimming |
| **INMP441 Mic** | Serial Clock (SCK) | **GPIO 0** | I2S Bit Clock (`I2S_BCLK`) |
| | Word Select (WS) | **GPIO 1** | I2S Frame Clock / L/R Clock (`I2S_WS`) |
| | Serial Data (SD) | **GPIO 20** | I2S Data Input (`I2S_SD`) |
| | Left / Right (L/R) | *GND* | Hardwired to GND for Left Channel |
| **Status LED** | Onboard Blue LED | **GPIO 8** | Onboard **active-LOW** blue LED (`LOW` = ON, `HIGH` = OFF) |
| **Boot / Native USB** | BOOT Button | **GPIO 9** | Left unassigned for native flashing/reset |
| | USB D- | **GPIO 18** | Native USB CDC / JTAG (Hardware dedicated) |
| | USB D+ | **GPIO 19** | Native USB CDC / JTAG (Hardware dedicated) |
| **Spare / Unused** | Strapping / UART TX | **GPIO 2 / GPIO 21** | Left unassigned (GPIO2 strapping kept free) |

---

## 4. Optical Architecture & Pepper's Ghost Geometry

```
                    ┌───────────────────────────┐
                    │  Ceiling: ST7735S Display │  (Mounted horizontally facing DOWN)
                    │  [160 x 128 px Active]    │
                    └─────────────┬─────────────┘
                                  │ Light Ray (Image projected downwards)
                                  ▼
                             \  <---- 45° Beam Splitter Glass Plate (or Prism)
                              \       Reflects 50% towards Viewer
                               \
     Viewer Eyes  <============= \ (Virtual image floats upright behind glass)
     (Front View)                 \
                                   \
                    ┌───────────────────────────┐
                    │  Base Chamber (Dead Black)│  (Matte black velvet / anti-reflective cavity)
                    └───────────────────────────┘
```

---

## 5. Electrical Schematic & Wiring Interconnects

```
                       +-------------------+
                       |  LiPo 3.7V 1000mA |
                       +---------+---------+
                                 │ (+ / -)
                                 ▼
                       +-------------------+
      USB-C 5V In ───► │  TP4056 + DW01A   │
                       +---------+---------+
                                 │ OUT+ / OUT-
                                 ▼
                          [SPDT Switch]  <-- Keep OFF while flashing via USB-C!
                                 │
                                 ▼
                       +-------------------+
                       |  ESP32-C3 SuperM  |
                       |  5V (VIN) / GND   |
                       +---------+---------+
                                 │ 3.3V Regulated Rail
       ┌─────────────────────────┴───────┐
       │ (SPI Bus + Controls)            │ (I2S Bus)
       ▼                                 ▼
+---------------------+        +---------------------+
| ST7735S 1.8" TFT    |        | INMP441 MEMS Mic    |
| SCK     : GPIO 4    |        | SCK : GPIO 0        |
| MOSI    : GPIO 6    |        | WS  : GPIO 1        |
| CS      : GPIO 7    |        | SD  : GPIO 20       |
| DC      : GPIO 5    |        | L/R : GND           |
| RST     : GPIO 10   |        | VDD : 3.3V          |
| BLK_PWM : GPIO 3    |        | GND : GND           |
+---------------------+        +---------------------+
```

---

## 6. Mechanical CAD Specifications

* **Model File:** `cad/miso_enclosure.scad`
* **MCU Standoff Cradle:** **23.0 mm × 18.5 mm** (sized with clearance for the **22.52 × 18.0 mm** ESP32-C3 SuperMini PCB).
* **Anti-Reflection Display Mask:** Dedicated **0.8 mm** thin optical baffle (`miso_display_mask.stl`) placed directly over the 1.8" TFT screen face to conceal colored PCB borders (red/blue), silver metal frames, and solder joints from reflecting on the 45° beam splitter.
* **Optic Mount:** Parametric toggle between 45° flat glass plate (`40.0 × 42.0 × 1.2 mm`, default) and `30.0 × 30.0 × 30.0 mm` prism cube.
* **Export Script:** Windows PowerShell batch exporter `cad/export_stls.ps1` invoking OpenSCAD CLI to generate printable STLs in `cad/stl/`.

---

## 7. Monorepo Folder Structure

```
miso-tamagotchi/ (or project root)
├── docs/
│   ├── PROJECT_SPEC.md              # THIS FILE (Single source of truth)
│   ├── WIRING_CHECKLIST.md          # Pre-power checks & USB-C switch-OFF safety rule
│   ├── ASSEMBLY_GUIDE.md            # Step-by-step 3D assembly and optical alignment
│   └── GIFT_CARD_GUIDE.md           # 1-page printable care guide ("Miso!")
├── cad/
│   ├── miso_enclosure.scad          # Parametric OpenSCAD 3D model (23.0x18.5mm MCU cradle)
│   ├── export_stls.ps1              # Windows PowerShell STL batch export script
│   └── stl/                         # Output printable STL files
├── firmware/
│   ├── platformio.ini               # PlatformIO config (board = esp32-c3-devkitm-1)
│   ├── include/
│   │   ├── pins.h                   # Locked safe GPIO definitions (no GPIO2/8/9/18/19)
│   │   ├── display_manager.h        # ST7735S driver & MADCTL mirror configuration
│   │   ├── audio_input.h            # I2S DMA continuous sampling engine
│   │   ├── wake_word.h              # 1.0s sliding window KWS ("Miso")
│   │   └── pet_state_machine.h      # Lifecycle & active-LOW blue LED controller
│   ├── src/
│   │   ├── main.cpp                 # Main loop (Wi-Fi/BT disabled) & serial console
│   │   ├── display_manager.cpp      # Hardware SPI & LEDC backlight fading (GPIO3)
│   │   ├── pet_renderer.cpp         # 5-state double-buffered cat graphics
│   │   ├── audio_input.cpp          # FreeRTOS I2S capture & RMS meter
│   │   ├── wake_word.cpp            # Continuous inference & debounce
│   │   └── pet_state_machine.cpp    # State transitions & active-LOW blue LED (GPIO8)
│   └── lib/
│       └── miso_wakeword_inferencing/ # Edge Impulse int8 library
└── ml_wakeword/
    ├── record_miso_samples.py       # 1.0s 16kHz WAV capture script
    ├── dataset/                     # Audio sample organization
    └── EDGE_IMPULSE_GUIDE.md        # Edge Impulse KWS training guide
```
