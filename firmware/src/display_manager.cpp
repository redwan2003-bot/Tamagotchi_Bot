#include "display_manager.h"

// Global instance
DisplayManager displayMgr;

// =============================================================================
// LGFX_Miso Constructor - Hardware SPI & ST7735S Panel Configuration
// =============================================================================
LGFX_Miso::LGFX_Miso() {
    {
        auto cfg = _bus_instance.config();
        cfg.spi_host   = SPI2_HOST;          // ESP32-C3 FSPI
        cfg.spi_mode   = 0;
        cfg.freq_write = 27000000;           // 27 MHz write speed for high FPS
        cfg.freq_read  = 16000000;
        cfg.spi_3wire  = false;
        cfg.use_lock   = true;
        cfg.dma_channel = SPI_DMA_CH_AUTO;
        cfg.pin_sclk   = PIN_TFT_SCK;        // GPIO 4
        cfg.pin_mosi   = PIN_TFT_MOSI;       // GPIO 6
        cfg.pin_miso   = -1;                 // Write-only display
        cfg.pin_dc     = PIN_TFT_DC;         // GPIO 5
        _bus_instance.config(cfg);
        _panel_instance.setBus(&_bus_instance);
    }
    {
        auto cfg = _panel_instance.config();
        cfg.pin_cs           = PIN_TFT_CS;   // GPIO 7
        cfg.pin_rst          = PIN_TFT_RST;  // GPIO 10
        cfg.pin_busy         = -1;
        cfg.panel_width      = 128;
        cfg.panel_height     = 160;
        cfg.offset_x         = 0;
        cfg.offset_y         = 0;
        cfg.offset_rotation  = 0;
        cfg.dummy_read_pixel = 8;
        cfg.dummy_read_bits  = 1;
        cfg.readable         = false;
        cfg.invert           = false;
#ifdef TFT_RGB_ORDER_BGR
        cfg.rgb_order        = true;
#else
        cfg.rgb_order        = false;
#endif
        cfg.dlen_16bit       = false;
        cfg.bus_shared       = false;
        _panel_instance.config(cfg);
    }
    setPanel(&_panel_instance);
}

void LGFX_Miso::applyPanelTuning(bool bgrOrder, bool greenTabOffset) {
    auto cfg = _panel_instance.config();
    cfg.rgb_order = bgrOrder;
    cfg.offset_x  = greenTabOffset ? 2 : 0;
    cfg.offset_y  = greenTabOffset ? 1 : 0;
    _panel_instance.config(cfg);
    setRotation(getRotation());
    fillScreen(0x0000);
}

// =============================================================================
// DisplayManager Implementation
// =============================================================================
DisplayManager::DisplayManager()
    : _currentDuty(0)
    , _startDuty(0)
    , _targetDuty(BACKLIGHT_DUTY_AWAKE)
    , _fadeStartTime(0)
    , _fadeDuration(BACKLIGHT_FADE_DURATION)
    , _isFading(false)
    , _mirrorEnabled(true)
#ifdef TFT_RGB_ORDER_BGR
    , _bgrOrder(true)
#else
    , _bgrOrder(false)
#endif
    , _greenTabOffset(false)
{
}

bool DisplayManager::init() {
    // 1. Initialize Backlight PWM on PIN_TFT_BLK (GPIO3) at 0% during display init to prevent flash
#if ESP_ARDUINO_VERSION >= ESP_ARDUINO_VERSION_VAL(3, 0, 0)
    ledcAttach(PIN_TFT_BLK, BACKLIGHT_PWM_FREQ, BACKLIGHT_PWM_RES_BITS);
    ledcWrite(PIN_TFT_BLK, 0);
#else
    ledcSetup(0, BACKLIGHT_PWM_FREQ, BACKLIGHT_PWM_RES_BITS);
    ledcAttachPin(PIN_TFT_BLK, 0);
    ledcWrite(0, 0);
#endif
    _currentDuty = 0;

    // 2. Initialize LovyanGFX display hardware
    if (!_gfx.init()) {
        return false;
    }

    // 3. Configure hardware MADCTL mirroring for 45° Pepper's Ghost
    setHologramMirroring(true);

    // 4. Fill screen with pure #000000 black
    clear(0x0000);

    // 5. Smoothly fade backlight from 0 to 100% awake brightness
    fadeToAwake(BACKLIGHT_FADE_DURATION);

    return true;
}

void DisplayManager::clear(uint16_t color) {
    _gfx.fillScreen(color);
}

void DisplayManager::setHologramMirroring(bool enableMirror) {
    _mirrorEnabled = enableMirror;
    
    // In LovyanGFX:
    // Rotation 1 = Landscape (160x128)
    // Rotation 5 = Landscape with Horizontal Flip (160x128 mirrored via MADCTL)
    // This hardware flip inverts coordinates so reflection in 45° glass appears correct.
    _gfx.setRotation(enableMirror ? 5 : 1);
    _gfx.fillScreen(0x0000);
}

void DisplayManager::setRgbOrder(bool bgr) {
    _bgrOrder = bgr;
    _gfx.applyPanelTuning(_bgrOrder, _greenTabOffset);
}

void DisplayManager::setPanelTabOffset(bool greenTab) {
    _greenTabOffset = greenTab;
    _gfx.applyPanelTuning(_bgrOrder, _greenTabOffset);
}

void DisplayManager::setBacklightDuty(uint8_t duty) {
    _currentDuty = duty;
    _targetDuty = duty;
    _isFading = false;
#if ESP_ARDUINO_VERSION >= ESP_ARDUINO_VERSION_VAL(3, 0, 0)
    ledcWrite(PIN_TFT_BLK, duty);
#else
    ledcWrite(0, duty);
#endif
}

void DisplayManager::fadeBacklight(uint8_t targetDuty, uint32_t durationMs) {
    if (_currentDuty == targetDuty) {
        _isFading = false;
        return;
    }
    _startDuty = _currentDuty;
    _targetDuty = targetDuty;
    _fadeDuration = durationMs;
    _fadeStartTime = millis();
    _isFading = true;
}

void DisplayManager::fadeToSleep(uint32_t durationMs) {
    fadeBacklight(BACKLIGHT_DUTY_SLEEP, durationMs);
}

void DisplayManager::fadeToAwake(uint32_t durationMs) {
    fadeBacklight(BACKLIGHT_DUTY_AWAKE, durationMs);
}

void DisplayManager::updateBacklight() {
    if (!_isFading) return;

    uint32_t elapsed = millis() - _fadeStartTime;
    if (elapsed >= _fadeDuration) {
        setBacklightDuty(_targetDuty);
        _isFading = false;
        return;
    }

    // Linear interpolation from _startDuty to _targetDuty
    float progress = (float)elapsed / (float)_fadeDuration;
    int32_t duty = (int32_t)_startDuty + (int32_t)((float)((int32_t)_targetDuty - (int32_t)_startDuty) * progress);
    
    if (duty < 0) duty = 0;
    if (duty > 255) duty = 255;

    _currentDuty = (uint8_t)duty;
#if ESP_ARDUINO_VERSION >= ESP_ARDUINO_VERSION_VAL(3, 0, 0)
    ledcWrite(PIN_TFT_BLK, _currentDuty);
#else
    ledcWrite(0, _currentDuty);
#endif
}
