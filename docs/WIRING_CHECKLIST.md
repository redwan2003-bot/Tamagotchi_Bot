# Miso Holographic Tamagotchi — Pre-Power Wiring Checklist

**Version:** 2.1.0  
**Target Hardware:** ESP32-C3 SuperMini (`ESP32-C3FN4`), ST7735S 1.8" SPI TFT, INMP441 I2S MEMS Mic, TP4056 + DW01A, 3.7V 1000mAh LiPo  
**Safety Status:** MANDATORY PRE-POWER VERIFICATION

---

## ⚠️ Critical Safety Rules (Read Before Applying Power)

> [!CAUTION]
> **RULE 1: ALWAYS KEEP THE SLIDE SWITCH OFF WHILE FLASHING OVER USB-C**  
> Miso contains two USB-C sockets:  
> 1. **TP4056 USB-C port (Rear enclosure):** Dedicated for battery charging.  
> 2. **ESP32-C3 USB-C port (Internal):** Dedicated for firmware flashing and serial debugging.  
> 
> **CRITICAL: Keep the SPDT slide switch in the OFF position whenever flashing or monitoring the ESP32-C3 over its onboard USB-C port, and NEVER connect both USB-C ports at the same time.** Connecting both USB-C ports simultaneously—or leaving the battery switch ON during USB-C flashing—can backfeed voltage rails and permanently damage the ESP32-C3, TP4056, or LiPo cell.

> [!WARNING]
> **RULE 2: STRICT LIPO POLARITY**  
> Always verify LiPo wire colors with a digital multimeter before soldering:  
> * Red wire MUST be **Positive (+)** $\approx 3.7 \text{ V} - 4.2 \text{ V}$. Connects to TP4056 `B+`.  
> * Black wire MUST be **Negative (-)** / GND. Connects to TP4056 `B-`.  
> * Reversing battery polarity directly destroys the DW01A protection IC and can cause catastrophic LiPo thermal runaway.

> [!NOTE]
> **RULE 3: ZERO STRAPPING / ZERO USB PIN CONFLICTS**  
> On the ESP32-C3 SuperMini:  
> * **GPIO 18 (USB D-)** and **GPIO 19 (USB D+)** are reserved for native USB CDC/JTAG.  
> * **GPIO 2**, **GPIO 8**, and **GPIO 9** are boot strapping pins and are NOT wired to any external peripherals (`GPIO 8` is only the onboard active-LOW blue LED).

---

## 1. Electrical Interconnect Schematic (Battery Omitted Build)

```
      Rear USB-C 5V In (From Hatch Port)
              │
              ▼
    +----------------------------------+
    │      TP4056 USB-C Board          │  (B+ and B- pads left UNCONNECTED)
    +--------+----------------+--------+
             │ OUT+ (5V)      │ OUT- (GND)
             ▼                │
     [ SPDT Slide Switch ]    │  <-- Keep OFF while flashing over internal USB-C!
             │ (Switched 5V)  │
             ▼                ▼
    +----------------------------------+
    │       ESP32-C3 SuperMini         │
    │   5V (VIN) <-- OUT+ (Switched)   │
    │   GND      <-- OUT- (Common GND) │
    +----------------+-----------------+
                     │ 3.3V Regulated Out (LDO)
         ┌───────────┴───────────────────────────┐
         │                                       │
         ▼                                       ▼
+----------------------+               +----------------------+
| ST7735S 1.8" TFT LCD |               | INMP441 MEMS Mic     |
| VCC     <-- 3.3V LDO |               | VDD   <-- 3.3V LDO   |
| GND     <-- GND Bus  |               | GND   <-- GND Bus    |
| SCK     <-- GPIO 4   |               | L/R   <-- GND (Left) |
| MOSI    <-- GPIO 6   |               | SCK   <-- GPIO 0     |
| CS      <-- GPIO 7   |               | WS    <-- GPIO 1     |
| DC      <-- GPIO 5   |               | SD    <-- GPIO 20    |
| RST     <-- GPIO 10  |               +----------------------+
| BLK_PWM <-- GPIO 3   |
+----------------------+
```

---

## 2. Step-by-Step Pre-Power Multimeter Checklist

Do **NOT** connect the LiPo battery or turn the power switch ON until all tests below pass.

### Phase A: Cold Continuity & Short-Circuit Verification (Multimeter in Beep/Resistance Mode)

| Step | Test Nodes | Expected Reading | Status | Pass Condition |
| :---: | :--- | :--- | :---: | :--- |
| **A1** | TP4056 `B+` to `B-` | Open Circuit / High Resistance ($> 100 \text{ k}\Omega$) | [ ] | **NO BEEP.** Short circuit here will short out the battery cell! |
| **A2** | TP4056 `OUT+` to `OUT-` | High Resistance ($> 10 \text{ k}\Omega$) | [ ] | **NO BEEP.** Verify switch in both ON and OFF positions. |
| **A3** | ESP32-C3 `5V (VIN)` to `GND` | High Resistance ($> 10 \text{ k}\Omega$) | [ ] | **NO BEEP.** Confirms no solder bridging on main supply rails. |
| **A4** | ESP32-C3 `3V3` to `GND` | High Resistance ($> 5 \text{ k}\Omega$) | [ ] | **NO BEEP.** A short here destroys the ESP32-C3 internal regulator! |
| **A5** | INMP441 `VDD` to `GND` | High Resistance ($> 10 \text{ k}\Omega$) | [ ] | **NO BEEP.** |
| **A6** | ST7735S `VCC` to `GND` | High Resistance ($> 10 \text{ k}\Omega$) | [ ] | **NO BEEP.** |
| **A7** | INMP441 `L/R` to `GND` | Solid Beep ($< 1.0 \Omega$) | [ ] | **BEEP REQUIRED.** Must be tied to GND for Left channel audio. |
| **A8** | Common Ground Bus | Solid Beep ($< 1.0 \Omega$) between all GND pins: TP4056 `OUT-`, ESP32 `GND`, TFT `GND`, Mic `GND`. | [ ] | **BEEP REQUIRED.** All module grounds must share a single reference. |

---

### Phase B: Power Subsystem & Voltage Rail Checks (Multimeter in DC Voltage Mode)

1. **Test B1: LiPo Voltage Check (Unconnected)**
   * Measure bare LiPo leads:
     * Red probe to LiPo Red lead, Black probe to LiPo Black lead.
     * Reading must be between **$3.70 \text{ V}$ and $4.20 \text{ V}$**.
   * [ ] **PASS**

2. **Test B2: TP4056 Solder Connection**
   * Solder LiPo Red to `B+`, LiPo Black to `B-`.
   * Measure TP4056 `OUT+` and `OUT-`:
     * Must read identical LiPo battery voltage ($3.7 \text{ V} - 4.2 \text{ V}$).
   * [ ] **PASS**

3. **Test B3: Switch Operation**
   * Turn SPDT slide switch **OFF**:
     * Measure voltage between ESP32 `5V (VIN)` and `GND`: Must be **$0.00 \text{ V}$**.
   * Turn SPDT slide switch **ON**:
     * Measure voltage between ESP32 `5V (VIN)` and `GND`: Must be **$3.70 \text{ V} - 4.20 \text{ V}$**.
   * [ ] **PASS**

4. **Test B4: 3.3V LDO Rail Verification**
   * With switch **ON**, measure voltage between ESP32 `3V3` pin and `GND`:
     * Voltage MUST be stable between **$3.26 \text{ V}$ and $3.33 \text{ V}$**.
     * **CRITICAL:** If reading is $> 3.40 \text{ V}$ or fluctuates wildly, turn switch OFF immediately.
   * [ ] **PASS**

---

### Phase C: Signal Line Pinout Verification (ESP32-C3 SuperMini)

Ensure every signal wire reaches its designated locked safe-GPIO:

| Peripheral | Board Pin Label | ESP32-C3 Target Pin | Wire Color Code (Suggested) | Continuity Verified |
| :--- | :--- | :--- | :---: | :---: |
| **ST7735S Display** | `SCK` / `SCL` | **GPIO 4** | Yellow | [ ] |
| | `SDA` / `MOSI` | **GPIO 6** | Green | [ ] |
| | `CS` | **GPIO 7** | Orange | [ ] |
| | `DC` / `A0` | **GPIO 5** | Blue | [ ] |
| | `RES` / `RST` | **GPIO 10** | White | [ ] |
| | `BLK` / `LED` (`BLK_PWM`) | **GPIO 3** | Purple | [ ] |
| | `VCC` | **3V3 Rail** | Red | [ ] |
| | `GND` | **GND Bus** | Black | [ ] |
| **INMP441 Microphone** | `SCK` | **GPIO 0** | Yellow | [ ] |
| | `WS` | **GPIO 1** | Green | [ ] |
| | `SD` | **GPIO 20** | White | [ ] |
| | `L/R` | **GND Bus** | Black | [ ] |
| | `VDD` | **3V3 Rail** | Red | [ ] |
| | `GND` | **GND Bus** | Black | [ ] |

---

### Phase D: Charging & Thermal Pre-Flight

1. Turn power switch **OFF**.
2. Connect standard USB-C 5V charger to the rear TP4056 USB-C port:
   * **Red LED** on TP4056 turns ON (indicates active charging).
   * LiPo cell MUST remain completely cool at room temperature.
   * When charging finishes, the **Blue/Green LED** turns ON.
3. [ ] **PASS**
