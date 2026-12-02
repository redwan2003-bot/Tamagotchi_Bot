<div align="center">

  <img src="assets/miso_hero_banner.jpg" alt="Miso Holographic Desktop Tamagotchi" width="100%" />

  # (=^･ω･^=)ﾉ  Meet **Miso** — Your Pocket-Sized Hologram Kitty

  *A tiny floating Pepper's Ghost desktop companion that sleeps on your desk and wakes up with hearts when you call her name.*

</div>

<p align="center">
  <img src="assets/enclosure_iso.png" alt="Miso 3D Enclosure" width="46%" />
  <img src="assets/enclosure_section.png" alt="Miso Cross-Section" width="46%" />
</p>

---

## Features
* **Pepper's Ghost Optical Illusion:** 45° clear acrylic beam splitter reflects the upward-facing horizontal TFT into a floating upright hologram.
* **Boot Loading Animation:** Reveals the holographic cat logo and `"MISO"` progress bar on power-up (`~2.6 s`), then settles into **Lazy Sleepy Mode**.
* **Fast Voice-Burst Trigger (`~128 ms`):** Lightweight DSP sustained-speech detector on the INMP441 I2S stream (`< 1%` CPU, anti-click gated) wakes Miso into a **cheerful `HAPPY` animation** (bouncing, blushing cheeks, floating hearts).
* **Live Voice Indicator:** Bottom-right microphone icon stays off in silence, lights up **cyan** when speaking, and turns **gold** when triggered.
* **Support-Free 4-Part Enclosure:** Designed in parametric OpenSCAD (`cad/miso_enclosure.scad`) with zero supports and zero part-to-part interference.

---

## Hardware & Bill of Materials (BOM)

<p align="center">
  <img src="assets/components_layout.jpg" alt="Miso Components & Wire Layout" width="60%" />
</p>

| Component | Specification | Qty |
| :--- | :--- | :---: |
| **Microcontroller** | ESP32-C3 SuperMini (`ESP32-C3FN4`, 160 MHz, 4 MB Flash) | 1 |
| **Display** | 1.8" ST7735S SPI TFT (`128×160`, RoboticsBD RBD-4457) | 1 |
| **Microphone** | INMP441 I2S Digital MEMS Microphone | 1 |
| **Power Input** | 5V USB-C Breakout / Interface + SPDT Slide Switch (`SS12D00`) | 1 |
| **Optics** | `40.0 × 42.0 × 2.0 mm` Clear Acrylic Sheet (45° beam splitter) | 1 |
| **Fasteners & Wire** | 2× M2 Screws, `24–26 AWG` (power), `28–30 AWG` (signals) | — |

---

## Circuit Diagram & Pinout

```text
          Rear Hatch USB-C Port (5V Regulated Input)
                             │
                             ▼
           +-----------------------------------+
           │  5V USB-C Input Interface / Jack  │  (Use 5V USB-C breakout, NO battery)
           +--------+-----------------+--------+
                    │ 5V (+)          │ GND (-)
                    ▼                 │
           [ SPDT Slide Switch ]      │  <-- Keep OFF while flashing ESP32-C3 USB-C!
                    │ (Switched 5V)   │
                    ▼                 ▼
           +-----------------------------------+
           │        ESP32-C3 SuperMini         │
           │   5V (VIN) <-- Switched 5V        │
           │   GND      <-- Common GND Bus     │
           +-----------------+-----------------+
                             │ 3.3V Regulated Rail
             ┌───────────────┴───────────────────────────┐
             │ (SPI Bundle: Rear-Right Slot)             │ (I2S Bundle: Front Floor)
             ▼                                           ▼
+--------------------------+                 +--------------------------+
| 1.8" ST7735S SPI TFT LCD |                 |   INMP441 MEMS Mic       |
+--------------------------+                 +--------------------------+
| VCC      <── 3V3         |                 | VDD   <── 3V3            |
| GND      <── GND Bus     |                 | GND   <── GND Bus        |
| SCK/SCL  <── GPIO 4      |                 | L/R   <── Local Mic GND  |
| MOSI/SDA <── GPIO 6      |                 | SCK   <── GPIO 0         |
| CS       <── GPIO 7      |                 | WS    <── GPIO 20        |
| DC/A0    <── GPIO 5      |                 | SD    <── GPIO 1         |
| RST/RES  <── GPIO 10     |                 +--------------------------+
| BLK/LED  <── GPIO 3      |
+--------------------------+
```

<p align="center">
  <img src="assets/wiring_closeup.jpg" alt="TFT and INMP441 Wiring" width="45%" />
  <img src="assets/mcu_hatch_assembly.jpg" alt="ESP32-C3 and Rear Hatch" width="45%" />
</p>

> **Safety Note:** Always keep the rear SPDT slide switch **OFF** when plugging a USB-C cable directly into the ESP32-C3 SuperMini for firmware flashing.

---

## 3D Printing (`exports/`)

All 4 STL files in `exports/` are pre-oriented for **zero-support** FDM printing:

1. `outer_shell.stl` — Print face-down on the front bezel.
2. `optical_insert.stl` — Print in **matte black PLA** (prevents stray light).
3. `tft_mask_plate.stl` — Print in **matte black PLA** (`1.0 mm` baffle).
4. `rear_hatch.stl` — Print flat on its outer rear face.

---

## Firmware Build & Flash (`firmware/`)

Built with **PlatformIO** (`espressif32` / Arduino framework):

```bash
# Build and upload to ESP32-C3 SuperMini
pio run -d firmware -t upload

# Open Serial Monitor (115200 baud)
pio device monitor -d firmware -b 115200
```

---

## Repository Structure

```text
├── assets/                 # Photos & CAD renders for documentation
├── cad/                    # Parametric OpenSCAD source (miso_enclosure.scad)
├── docs/                   # Wiring checklist, specs, and User Manual Card
├── exports/                # Ready-to-print STL files & verification renders
├── firmware/               # PlatformIO ESP32-C3 firmware (src/, include/, lib/)
├── .gitignore
└── README.md
```

For end-user operating instructions and exact animation timings, see [docs/USER_MANUAL_CARD.md](docs/USER_MANUAL_CARD.md).
