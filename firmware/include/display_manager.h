#pragma once

#include <Arduino.h>
#define LGFX_USE_V1
#include <LovyanGFX.hpp>
#include "pins.h"

// =============================================================================
// Optical Viewport Dimensions & Safe Zone
// =============================================================================
#define SCREEN_PHYSICAL_WIDTH   160
#define SCREEN_PHYSICAL_HEIGHT  128

#ifdef USE_30MM_PRISM_CROP
  // 30x30x30 mm Beam Splitter Prism safe zone: 128x128 centered
  #define VIEWPORT_WIDTH        128
  #define VIEWPORT_HEIGHT       128
  #define VIEWPORT_OFFSET_X     16   // (160 - 128) / 2
  #define VIEWPORT_OFFSET_Y     0
#else
  // 40x42x1.2 mm 45-degree Flat Glass Plate (Full landscape viewport)
  #define VIEWPORT_WIDTH        160
  #define VIEWPORT_HEIGHT       128
  #define VIEWPORT_OFFSET_X     0
  #define VIEWPORT_OFFSET_Y     0
#endif

// =============================================================================
// Backlight PWM Constants
// =============================================================================
#define BACKLIGHT_PWM_FREQ       5000
#define BACKLIGHT_PWM_RES_BITS   8
#define BACKLIGHT_DUTY_MAX       255
#define BACKLIGHT_DUTY_AWAKE     255              // 100% brightness
#define BACKLIGHT_DUTY_SLEEP     38               // 15% brightness (255 * 0.15 = 38.25)
#define BACKLIGHT_FADE_DURATION  600              // 600 ms transition

// =============================================================================
// LovyanGFX Custom Device Class for ST7735S on ESP32-C3
// =============================================================================
class LGFX_Miso : public lgfx::LGFX_Device {
    lgfx::Panel_ST7735S _panel_instance;
    lgfx::Bus_SPI       _bus_instance;

public:
    LGFX_Miso();
    void applyPanelTuning(bool bgrOrder, bool greenTabOffset);
};

// =============================================================================
// Display Manager Class
// =============================================================================
class DisplayManager {
public:
    DisplayManager();

    // Initialize display hardware, SPI bus, MADCTL mirroring, and backlight PWM
    bool init();

    // Clear display to pure black (#000000)
    void clear(uint16_t color = 0x0000);

    // Hardware MADCTL mirroring configuration for Pepper's Ghost
    // Enabled by default (horizontal mirror for overhead 45° reflection)
    void setHologramMirroring(bool enableMirror);

    // ST7735S panel color order (RGB vs BGR) and GRAM edge offset tuning
    void setRgbOrder(bool bgr);
    void setPanelTabOffset(bool greenTab);

    // Backlight control & smooth non-blocking fading
    void setBacklightDuty(uint8_t duty);
    void fadeBacklight(uint8_t targetDuty, uint32_t durationMs = BACKLIGHT_FADE_DURATION);
    void fadeToSleep(uint32_t durationMs = BACKLIGHT_FADE_DURATION);
    void fadeToAwake(uint32_t durationMs = BACKLIGHT_FADE_DURATION);
    void updateBacklight();

    // Accessors
    LGFX_Miso& getDisplay() { return _gfx; }
    uint8_t getCurrentBrightness() const { return _currentDuty; }
    bool isFading() const { return _isFading; }

private:
    LGFX_Miso _gfx;

    // Backlight state machine
    uint8_t  _currentDuty;
    uint8_t  _startDuty;
    uint8_t  _targetDuty;
    uint32_t _fadeStartTime;
    uint32_t _fadeDuration;
    bool     _isFading;
    bool     _mirrorEnabled;
    bool     _bgrOrder;
    bool     _greenTabOffset;
};

extern DisplayManager displayMgr;
