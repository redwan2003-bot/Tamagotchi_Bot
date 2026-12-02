#pragma once

#include <Arduino.h>
#include "display_manager.h"
#include "miso_sprites.h"

// =============================================================================
// Pet Animation States
// =============================================================================
enum PetState {
    PET_STATE_IDLE,         // Constant "maisha_17001" + Tuxedo Cat (blinking/gaze)
    PET_STATE_SLEEPING,     // Constant "maisha_17001" + Tuxedo Cat (closed eyes + Zzz)
    PET_STATE_WAKING,       // Ginger Cat (amber eyes + sparkles)
    PET_STATE_HAPPY,        // Ginger Cat Reaction (happy ^ ^ eyes + blush + 2 hearts)
    PET_STATE_LOW_BATTERY   // Sleepy Tuxedo Cat + low battery icon (demo)
};

// =============================================================================
// Pet Renderer Class (Integer-Scaled Pixel-Art Sprite Engine)
// =============================================================================
class PetRenderer {
public:
    PetRenderer();

    // Initialize offscreen sprite buffer matching optical viewport
    bool init();

    // Play animated boot splash revealing Miso & logo
    void playBootSplash();

    // Set animation state (triggers appropriate backlight transitions)
    void setState(PetState newState);
    PetState getState() const { return _currentState; }

    // Update animations and push frame to display (call in main loop)
    void update();

    // Convenience state names for debugging
    const char* getStateName() const;

private:
    LGFX_Sprite _canvas;
    PetState    _currentState;
    uint32_t    _stateStartTime;
    uint32_t    _lastFrameTime;

    // Integer-scaled pixel-art rendering helpers (zero blur, 1:1 square pixels)
    void drawTuxedoScene(uint32_t now, bool sleeping, bool lowBatt);
    void drawGingerReactionScene(uint32_t now, bool happyMode);
    void drawUsernameMaisha(int y);

    void drawCatSprite(const uint8_t sprite[28][29], int x0, int y0, int scale,
                       int eyeMode, int gazeX, bool addBlush);
    void drawHeartSprite(int x0, int y0, int scale);
    void drawSparkle(int x, int y, int size, uint16_t color);
    void drawZzz(int x, int y, int size, uint16_t color);
    void drawLowBatteryIcon(int x, int y, uint32_t now);
};

extern PetRenderer pet;
