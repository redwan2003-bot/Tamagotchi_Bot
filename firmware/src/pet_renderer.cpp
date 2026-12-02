#include "pet_renderer.h"
#include "audio_input.h"
#include <cmath>

// Global instance
PetRenderer pet;

// =============================================================================
// Color Definitions (Matched to MISO_PALETTE, Pure #000000 Black Background)
// =============================================================================
#define COLOR_BLACK          0x0000   // Pure Black (100% transparent in hologram)
#define COLOR_WHITE          0xFFFF
#define COLOR_LAVENDER       0xB3DF   // RGB(178, 122, 255) "maisha_17001"
#define COLOR_GOLD           0xFF0D   // RGB(255, 225, 110) Sparkle gold
#define COLOR_CYAN           0x07FF
#define COLOR_BATTERY_RED    0xF800
#define COLOR_BATTERY_AMBER  0xFD20

// Eye animation modes for drawCatSprite()
enum EyeAnimMode {
    EYE_OPEN_NORMAL = 0,
    EYE_LOOK_LEFT,
    EYE_LOOK_RIGHT,
    EYE_BLINK_CLOSED,
    EYE_HAPPY_ARC,
    EYE_SLEEPY_DROOP
};

// =============================================================================
// Constructor & Initialization
// =============================================================================
PetRenderer::PetRenderer()
    : _canvas(&displayMgr.getDisplay())
    , _currentState(PET_STATE_IDLE)
    , _stateStartTime(0)
    , _lastFrameTime(0)
{
}

bool PetRenderer::init() {
    _canvas.setColorDepth(16); // 16-bit RGB565
    if (!_canvas.createSprite(VIEWPORT_WIDTH, VIEWPORT_HEIGHT)) {
        return false;
    }
    _stateStartTime = millis();
    _lastFrameTime = millis();
    return true;
}

void PetRenderer::playBootSplash() {
    const uint32_t totalMs = 2600;
    const uint32_t startMs = millis();
    const int cx = VIEWPORT_WIDTH / 2;
    const int cy = VIEWPORT_HEIGHT / 2;

    while (millis() - startMs < totalMs) {
        uint32_t elapsed = millis() - startMs;
        float progress = (float)elapsed / (float)totalMs;
        if (progress > 1.0f) progress = 1.0f;

        displayMgr.updateBacklight();
        _canvas.fillScreen(COLOR_BLACK);

        // 1. Minimalist Holographic Cat Logo (ears + head + glowing eyes)
        int logoY = cy - 28;
        // Cat head outline
        _canvas.drawRoundRect(cx - 18, logoY, 36, 26, 6, COLOR_CYAN);
        // Left & right cat ears
        _canvas.drawTriangle(cx - 16, logoY + 2, cx - 18, logoY - 10, cx - 6, logoY, COLOR_CYAN);
        _canvas.drawTriangle(cx + 16, logoY + 2, cx + 18, logoY - 10, cx + 6, logoY, COLOR_CYAN);

        // Reveal eyes & nose after 20%
        if (progress > 0.20f) {
            _canvas.fillCircle(cx - 7, logoY + 11, 2, COLOR_GOLD);
            _canvas.fillCircle(cx + 7, logoY + 11, 2, COLOR_GOLD);
            // Tiny pink/lavender nose
            _canvas.fillTriangle(cx - 2, logoY + 16, cx + 2, logoY + 16, cx, logoY + 18, COLOR_LAVENDER);
        }

        // 2. Reveal "MISO" title letter by letter
        const char* title = "MISO";
        int charsToShow = (int)(progress * 5.5f);
        if (charsToShow > 4) charsToShow = 4;
        char buf[5] = {0};
        for (int i = 0; i < charsToShow; i++) buf[i] = title[i];

        _canvas.setTextDatum(MC_DATUM);
        _canvas.setTextSize(2);
        _canvas.setTextColor(COLOR_WHITE, COLOR_BLACK);
        _canvas.drawString(buf, cx, cy + 10);

        // 3. Loading progress bar
        int barW = 84;
        int barH = 6;
        int barX = cx - barW / 2;
        int barY = cy + 28;
        _canvas.drawRoundRect(barX, barY, barW, barH, 3, COLOR_LAVENDER);
        int fillW = (int)((barW - 4) * progress);
        if (fillW > 0) {
            _canvas.fillRoundRect(barX + 2, barY + 2, fillW, barH - 4, 1, COLOR_CYAN);
        }

        // Animated sparkle near logo
        if ((elapsed / 250) % 2 == 0) {
            drawSparkle(cx + 24, logoY - 6, 3, COLOR_GOLD);
        } else {
            drawSparkle(cx - 24, logoY - 2, 2, COLOR_LAVENDER);
        }

        _canvas.pushSprite(VIEWPORT_OFFSET_X, VIEWPORT_OFFSET_Y);
        delay(33);
    }
}

void PetRenderer::setState(PetState newState) {
    if (_currentState == newState) return;

    _currentState = newState;
    _stateStartTime = millis();

    // Trigger smooth backlight transitions based on state
    if (_currentState == PET_STATE_SLEEPING) {
        displayMgr.fadeToSleep();
    } else {
        displayMgr.fadeToAwake();
    }
}

const char* PetRenderer::getStateName() const {
    switch (_currentState) {
        case PET_STATE_IDLE:        return "IDLE";
        case PET_STATE_SLEEPING:    return "SLEEPING";
        case PET_STATE_WAKING:      return "WAKING";
        case PET_STATE_HAPPY:       return "HAPPY";
        case PET_STATE_LOW_BATTERY: return "LOW_BATTERY";
        default:                    return "UNKNOWN";
    }
}

// =============================================================================
// Main Update & Render Loop (~30 FPS)
// =============================================================================
void PetRenderer::update() {
    uint32_t now = millis();
    if (now - _lastFrameTime < 33) {
        return;
    }
    _lastFrameTime = now;

    // Pure #000000 black background (100% transparent in Pepper's Ghost reflection)
    _canvas.fillScreen(COLOR_BLACK);

    switch (_currentState) {
        case PET_STATE_SLEEPING:
            drawTuxedoScene(now, true, false);
            break;

        case PET_STATE_LOW_BATTERY:
            drawTuxedoScene(now, false, true);
            break;

        case PET_STATE_WAKING:
            drawGingerReactionScene(now, false);
            break;

        case PET_STATE_HAPPY:
            drawGingerReactionScene(now, true);
            break;

        case PET_STATE_IDLE:
        default:
            drawTuxedoScene(now, false, false);
            break;
    }

    // Draw voice/mic icon in bottom-right corner when mic detects speech or triggers
    if (audioInput.getLiveRMS() > 600.0f || _currentState == PET_STATE_WAKING || _currentState == PET_STATE_HAPPY) {
        int mx = VIEWPORT_WIDTH - 14;
        int my = VIEWPORT_HEIGHT - 15;
        uint16_t iconCol = (_currentState == PET_STATE_WAKING || _currentState == PET_STATE_HAPPY) ? COLOR_GOLD : COLOR_CYAN;
        // Mic capsule
        _canvas.fillRoundRect(mx + 2, my, 5, 7, 2, iconCol);
        // Mic stand arc & base
        _canvas.drawFastVLine(mx, my + 4, 3, iconCol);
        _canvas.drawFastVLine(mx + 8, my + 4, 3, iconCol);
        _canvas.drawFastHLine(mx + 1, my + 7, 7, iconCol);
        _canvas.drawFastVLine(mx + 4, my + 8, 3, iconCol);
        _canvas.drawFastHLine(mx + 2, my + 11, 5, iconCol);
    }

    // Push integer-scaled frame to centered display viewport
    _canvas.pushSprite(VIEWPORT_OFFSET_X, VIEWPORT_OFFSET_Y);
}

// =============================================================================
// Scene 1: Constant Username ("maisha_17001") + Tuxedo Cat (2x Integer Scale)
// =============================================================================
void PetRenderer::drawTuxedoScene(uint32_t now, bool sleeping, bool lowBatt) {
    const int scale = 2; // 29x28 -> 58x56 px (crisp 2x2 square pixel blocks)
    const int catW = 29 * scale;
    int catX = (VIEWPORT_WIDTH - catW) / 2;

    // Gentle 2-pixel integer breathing bob
    int bobY = 0;
    if (sleeping) {
        bobY = ((now / 1200) % 2 == 0) ? 0 : 2;
    } else {
        bobY = ((now / 1500) % 2 == 0) ? 0 : 1;
    }

    int catY = (VIEWPORT_WIDTH >= 140) ? (20 + bobY) : (14 + bobY);

    // Determine eye animation
    int eyeMode = EYE_OPEN_NORMAL;
    if (sleeping) {
        eyeMode = EYE_BLINK_CLOSED;
    } else if (lowBatt) {
        eyeMode = EYE_SLEEPY_DROOP;
    } else {
        uint32_t blinkPhase = now % 3500;
        if (blinkPhase < 180) {
            eyeMode = EYE_BLINK_CLOSED;
        } else {
            uint32_t gaze = (now / 2800) % 4;
            if (gaze == 1) eyeMode = EYE_LOOK_LEFT;
            else if (gaze == 3) eyeMode = EYE_LOOK_RIGHT;
        }
    }

    drawCatSprite(SPRITE_TUXEDO_CAT, catX, catY, scale, eyeMode, 0, false);

    // Constant username displayed cleanly below the cat
    drawUsernameMaisha((VIEWPORT_WIDTH >= 140) ? 92 : 82);

    // Optional overlays
    if (sleeping) {
        for (int i = 0; i < 3; i++) {
            uint32_t t = (now + i * 800) % 2400;
            float p = (float)t / 2400.0f;
            int zx = catX + catW - 2 + (int)(p * 14.0f);
            int zy = catY + 8 - (int)(p * 24.0f);
            if (zy > 4) {
                drawZzz(zx, zy, 4 + i, (i == 2) ? COLOR_WHITE : MISO_PALETTE[9]);
            }
        }
    } else if (lowBatt) {
        drawLowBatteryIcon(VIEWPORT_WIDTH - 22, 6, now);
    }
}

// =============================================================================
// Scene 2: Miso Reaction Cat (Ginger Cat @ 3x Scale + 2 Rising Pink Hearts)
// =============================================================================
void PetRenderer::drawGingerReactionScene(uint32_t now, bool happyMode) {
    const int scale = 3; // 29x28 -> 87x84 px (prominent, razor-sharp 3x3 blocks)
    const int catW = 29 * scale;
    int catX = (VIEWPORT_WIDTH - catW) / 2;

    // Crisp integer pixel bounce (3 px = 1 art pixel)
    int bounceY = 0;
    if (happyMode) {
        bounceY = (((now - _stateStartTime) / 280) % 2 == 1) ? -3 : 0;
    } else {
        uint32_t elapsed = now - _stateStartTime;
        if (elapsed < 400) {
            bounceY = ((elapsed / 100) % 2 == 0) ? -3 : 0;
        }
    }

    int catY = 40 + bounceY;
    int eyeMode = happyMode ? EYE_HAPPY_ARC : EYE_OPEN_NORMAL;

    drawCatSprite(SPRITE_GINGER_CAT, catX, catY, scale, eyeMode, 0, happyMode);

    if (happyMode) {
        // Two staggered crisp pixel-art pink hearts rising & gently swaying (2x = 14x12 px)
        float p1 = (float)((now - _stateStartTime) % 2200) / 2200.0f;
        float p2 = (float)((now - _stateStartTime + 1100) % 2200) / 2200.0f;

        int hx1 = catX + 8 + (int)lroundf(sinf(p1 * 6.28318f) * 3.0f);
        int hy1 = 22 - (int)lroundf(p1 * 18.0f);
        int hx2 = catX + 38 + (int)lroundf(sinf(p2 * 6.28318f) * 3.0f);
        int hy2 = 24 - (int)lroundf(p2 * 18.0f);

        drawHeartSprite(hx1, hy1, 2);
        drawHeartSprite(hx2, hy2, 2);
    } else {
        // Waking sparkles around the Ginger Cat
        const int pts[4][2] = {
            {catX - 10, catY + 8},
            {catX + catW + 8, catY + 10},
            {catX + 12, catY - 12},
            {catX + catW - 14, catY - 10}
        };
        for (int i = 0; i < 4; i++) {
            int sz = 2 + ((now / 120 + i) % 3);
            drawSparkle(pts[i][0], pts[i][1], sz, (i % 2 == 0) ? COLOR_GOLD : COLOR_WHITE);
        }
    }
}

// =============================================================================
// Username Renderer ("maisha_17001" @ Exact 2x Integer Scale)
// =============================================================================
void PetRenderer::drawUsernameMaisha(int y) {
    const int scale = 2;
    if (VIEWPORT_WIDTH >= 70 * scale) {
        // Full 160x128 landscape: single centered line (140x14 px)
        int x0 = (VIEWPORT_WIDTH - 70 * scale) / 2;
        for (int r = 0; r < 7; r++) {
            for (int c = 0; c < 70; c++) {
                if (SPRITE_USERNAME_MAISHA[r][c]) {
                    _canvas.fillRect(x0 + c * scale, y + r * scale, scale, scale, COLOR_LAVENDER);
                }
            }
        }
    } else {
        // 128x128 prism crop: split cleanly into "maisha_" (cols 0..40) and "17001" (cols 43..69)
        int x1 = (VIEWPORT_WIDTH - 41 * scale) / 2;
        int x2 = (VIEWPORT_WIDTH - 27 * scale) / 2;
        for (int r = 0; r < 7; r++) {
            for (int c = 0; c < 41; c++) {
                if (SPRITE_USERNAME_MAISHA[r][c]) {
                    _canvas.fillRect(x1 + c * scale, y + r * scale, scale, scale, COLOR_LAVENDER);
                }
            }
            for (int c = 43; c < 70; c++) {
                if (SPRITE_USERNAME_MAISHA[r][c]) {
                    _canvas.fillRect(x2 + (c - 43) * scale, y + 18 + r * scale, scale, scale, COLOR_LAVENDER);
                }
            }
        }
    }
}

// =============================================================================
// Exact 29x28 Integer-Scaled Cat Sprite Renderer
// =============================================================================
void PetRenderer::drawCatSprite(const uint8_t sprite[28][29], int x0, int y0, int scale,
                                int eyeMode, int gazeX, bool addBlush) {
    (void)gazeX;
    bool isGinger = (sprite == SPRITE_GINGER_CAT);

    for (int r = 0; r < 28; r++) {
        for (int c = 0; c < 29; c++) {
            uint8_t idx = sprite[r][c];
            if (idx == 0) continue;

            // Eye overrides (Left eye cols 8..9, Right eye cols 18..19, rows 10..11)
            bool inEye = ((r == 10 || r == 11) && (c == 8 || c == 9 || c == 18 || c == 19));
            if (inEye && eyeMode != EYE_OPEN_NORMAL) {
                uint8_t furIdx = isGinger ? 2 : 10;
                uint8_t lineIdx = isGinger ? 6 : 13;
                uint8_t irisIdx = isGinger ? 5 : 12;

                if (eyeMode == EYE_HAPPY_ARC) {
                    // Crisp happy curved ^ ^ eyes (/¯ and ¯\)
                    if (r == 10) {
                        idx = lineIdx;
                    } else {
                        idx = furIdx;
                    }
                } else if (eyeMode == EYE_BLINK_CLOSED) {
                    idx = (r == 11) ? lineIdx : furIdx;
                } else if (eyeMode == EYE_SLEEPY_DROOP) {
                    idx = (r == 10) ? furIdx : lineIdx;
                } else if (eyeMode == EYE_LOOK_LEFT) {
                    idx = (r == 10 && (c == 8 || c == 18)) ? lineIdx : irisIdx;
                } else if (eyeMode == EYE_LOOK_RIGHT) {
                    idx = (r == 10 && (c == 9 || c == 19)) ? lineIdx : irisIdx;
                }
            }

            // Happy curved outer corner pixels (row 11, cols 7 & 20)
            if (eyeMode == EYE_HAPPY_ARC && r == 11 && (c == 7 || c == 20)) {
                idx = isGinger ? 6 : 13;
            }

            // Reaction pink blush cheeks (row 12, cols 7..8 and 19..20)
            if (addBlush && r == 12 && (c == 7 || c == 8 || c == 19 || c == 20)) {
                idx = 7;
            }

            _canvas.fillRect(x0 + c * scale, y0 + r * scale, scale, scale, MISO_PALETTE[idx]);
        }
    }
}

// =============================================================================
// Pixel-Art Particle Helpers
// =============================================================================
void PetRenderer::drawHeartSprite(int x0, int y0, int scale) {
    for (int r = 0; r < 6; r++) {
        for (int c = 0; c < 7; c++) {
            uint8_t idx = SPRITE_PIXEL_HEART[r][c];
            if (idx != 0) {
                _canvas.fillRect(x0 + c * scale, y0 + r * scale, scale, scale, MISO_PALETTE[idx]);
            }
        }
    }
}

void PetRenderer::drawSparkle(int x, int y, int size, uint16_t color) {
    _canvas.drawFastVLine(x, y - size, (size * 2) + 1, color);
    _canvas.drawFastHLine(x - size, y, (size * 2) + 1, color);
}

void PetRenderer::drawZzz(int x, int y, int size, uint16_t color) {
    _canvas.drawFastHLine(x - size / 2, y - size / 2, size, color);
    _canvas.drawLine(x + size / 2, y - size / 2, x - size / 2, y + size / 2, color);
    _canvas.drawFastHLine(x - size / 2, y + size / 2, size, color);
}

void PetRenderer::drawLowBatteryIcon(int x, int y, uint32_t now) {
    bool blinkOn = ((now / 500) % 2) == 0;
    uint16_t col = blinkOn ? COLOR_BATTERY_RED : COLOR_BATTERY_AMBER;
    _canvas.drawRect(x, y, 14, 9, col);
    _canvas.drawFastVLine(x + 14, y + 2, 5, col);
    if (blinkOn) {
        _canvas.fillRect(x + 2, y + 2, 3, 5, COLOR_BATTERY_RED);
    }
}
