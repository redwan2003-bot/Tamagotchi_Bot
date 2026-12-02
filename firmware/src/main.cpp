#include <Arduino.h>
#include <esp_bt.h>
#include "pins.h"
#include "display_manager.h"
#include "pet_renderer.h"
#include "audio_input.h"
#include "wake_word.h"
#include "pet_state_machine.h"

// =============================================================================
// Helper Functions & Banner
// =============================================================================
void printBanner() {
    Serial.println();
    Serial.println(F("======================================================"));
    Serial.println(F("   MISO - Autonomous Holographic Tamagotchi (ESP32-C3) "));
    Serial.println(F("======================================================"));
    Serial.println(F("MCU: ESP32-C3FN4 SuperMini (Wi-Fi & Bluetooth DISABLED)"));
    Serial.println(F("Display: 1.8\" ST7735S (128x160) with MADCTL Mirroring"));
#ifdef USE_30MM_PRISM_CROP
    Serial.println(F("Optic Mode: 30mm Prism Cube (128x128 Safe Zone Active)"));
#else
    Serial.println(F("Optic Mode: 45° Flat Glass Plate (160x128 Full View)"));
#endif
    Serial.println(F("Backlight: GPIO3 LEDC PWM (Smooth 600ms Fading)"));
    Serial.println(F("Microphone: INMP441 I2S DMA on GPIO0/1/20 (16 kHz Mono)"));
    Serial.println(F("Wake Word Engine: Edge Impulse int8 KWS (\"Miso\")"));
    Serial.println(F("Status LED: Onboard Blue LED on GPIO8 (Active-LOW)"));
    Serial.println();
    Serial.println(F(">>> INTERACTION & SERIAL COMMANDS <<<"));
    Serial.println(F("  [VOICE] Say \"Miso!\" -> Wakes up with sparkle eyes & blue LED!"));
    Serial.println(F("  'w' -> Simulate \"Miso\" Voice Wake Trigger"));
    Serial.println(F("  's' -> Force SLEEPING (15% light, listening mode)"));
    Serial.println(F("  'h' -> Force HAPPY (Cheeks blush, hearts, bounce)"));
    Serial.println(F("  'i' -> Force IDLE (Blinking, ear twitch, eye shift)"));
    Serial.println(F("  'b' -> Demo SLEEPY YAWN face"));
    Serial.println(F("  'v' -> Toggle Live Mic RMS Volume Bar (VU meter)"));
    Serial.println(F("  'r' -> Stream 1-sec (16k) Audio Burst (Dataset capture)"));
    Serial.println(F("  'm' -> Toggle MADCTL Hologram Mirroring"));
    Serial.println(F("  'c' -> Toggle ST7735S Color Order (RGB vs BGR)"));
    Serial.println(F("  'o' -> Toggle ST7735S Edge Offset (0,0 vs 2,1 Green-tab)"));
    Serial.println(F("  '?' -> Show this help menu"));
    Serial.println(F("======================================================"));
    Serial.printf("Current State: %s | Backlight: %d/255\n",
                  petStateMachine.getStateName(), displayMgr.getCurrentBrightness());
    Serial.printf("Memory Status: Free Heap %u bytes (SRAM %u KB / 400 KB)\n",
                  esp_get_free_heap_size(), esp_get_free_heap_size() / 1024);
    Serial.println();
}

static bool g_mirrorEnabled = true;
static bool g_bgrOrder = false;
static bool g_greenTabOffset = false;

void handleSerialCommands() {
    while (Serial.available() > 0) {
        char cmd = (char)Serial.read();

        // Ignore whitespace
        if (cmd == '\r' || cmd == '\n' || cmd == ' ') continue;

        switch (cmd) {
            case 'w':
            case 'W':
                Serial.println(F("\n[SERIAL] Simulating \"Miso\" voice wake trigger..."));
                wakeWord.manualTrigger();
                break;

            case 's':
            case 'S':
                Serial.println(F("[STATE] Forcing SLEEPING mode."));
                petStateMachine.forceState(TAMA_STATE_SLEEPING);
                break;

            case 'h':
            case 'H':
                Serial.println(F("[STATE] Forcing HAPPY mode."));
                petStateMachine.forceState(TAMA_STATE_HAPPY);
                break;

            case 'i':
            case 'I':
                Serial.println(F("[STATE] Forcing IDLE mode."));
                petStateMachine.forceState(TAMA_STATE_IDLE);
                break;

            case 'b':
            case 'B':
                Serial.println(F("[STATE] Demoing SLEEPY YAWN state."));
                petStateMachine.forceState(TAMA_STATE_LOW_BATT_ALERT);
                break;

            case 'v':
            case 'V':
                audioInput.setTestMode(!audioInput.isTestMode());
                Serial.printf("[AUDIO] Live RMS Volume Bar: %s\n",
                              audioInput.isTestMode() ? "ENABLED" : "DISABLED");
                break;

            case 'r':
            case 'R':
                Serial.println(F("[AUDIO] Capturing 1.0s audio burst (16,000 samples @ 16kHz)..."));
                audioInput.streamRawSampleBurst(Serial);
                break;

            case 'm':
            case 'M':
                g_mirrorEnabled = !g_mirrorEnabled;
                displayMgr.setHologramMirroring(g_mirrorEnabled);
                Serial.printf("[OPTIC] Hardware MADCTL Mirroring: %s\n",
                              g_mirrorEnabled ? "ENABLED (45° Pepper's Ghost)" : "DISABLED (Direct view)");
                break;

            case 'c':
            case 'C':
                g_bgrOrder = !g_bgrOrder;
                displayMgr.setRgbOrder(g_bgrOrder);
                Serial.printf("[OPTIC] ST7735S Color Order: %s\n", g_bgrOrder ? "BGR" : "RGB");
                break;

            case 'o':
            case 'O':
                g_greenTabOffset = !g_greenTabOffset;
                displayMgr.setPanelTabOffset(g_greenTabOffset);
                Serial.printf("[OPTIC] ST7735S Edge Offset: %s\n", g_greenTabOffset ? "(2,1) Green-Tab" : "(0,0) Standard");
                break;

            case '?':
                printBanner();
                break;

            default:
                Serial.printf("[WARN] Unknown command '%c'. Type '?' for help.\n", cmd);
                break;
        }
    }
}

// Callback invoked when Wake Word is verified
void onMisoWakeWord(float confidence) {
    petStateMachine.onWakeWordTriggered(confidence);
}

// =============================================================================
// Arduino Setup
// =============================================================================
void setup() {
    // Keep Bluetooth controller memory released and Wi-Fi uninitialized to preserve SRAM
    esp_bt_controller_mem_release(ESP_BT_MODE_BTDM);

    // Initialize USB CDC Serial
    Serial.begin(115200);

    // Short grace period for USB CDC enumeration
    uint32_t startWait = millis();
    while (!Serial && (millis() - startWait < 1500)) {
        delay(10);
    }

    Serial.println(F("\n[INIT] Booting Miso Firmware (ESP32-C3 SuperMini)..."));

    // 1. Initialize Display Manager (ST7735S SPI + LEDC Backlight on GPIO3)
    Serial.println(F("[INIT] Initializing ST7735S Display Manager..."));
    if (!displayMgr.init()) {
        Serial.println(F("[ERROR] Failed to initialize display hardware!"));
    }

    // 2. Initialize Pet Renderer (Double-buffered sprite)
    Serial.println(F("[INIT] Initializing Pet Renderer & Sprite Canvas..."));
    if (!pet.init()) {
        Serial.println(F("[ERROR] Failed to allocate sprite canvas!"));
    } else {
        pet.playBootSplash();
    }

    // 3. Initialize INMP441 I2S DMA Microphone & FreeRTOS Ring Buffer
    Serial.println(F("[INIT] Initializing INMP441 I2S Audio Pipeline..."));
    if (!audioInput.init()) {
        Serial.println(F("[ERROR] Failed to initialize I2S pipeline!"));
    }

    // 4. Initialize Pet State Machine & Active-LOW Blue LED
    Serial.println(F("[INIT] Initializing Pet State Machine & Blue LED..."));
    petStateMachine.init();

    // 5. Initialize Continuous Edge Impulse Wake Word Engine
    Serial.println(F("[INIT] Starting Edge Impulse KWS Background Engine..."));
    if (!wakeWord.init(onMisoWakeWord)) {
        Serial.println(F("[ERROR] Failed to initialize Wake Word engine!"));
    }

    // 6. Print command menu and status banner
    printBanner();
}

// =============================================================================
// Arduino Main Loop (Completely Non-Blocking: Zero delay() calls!)
// =============================================================================
void loop() {
    // 1. Process non-blocking incoming serial test commands
    handleSerialCommands();

    // 2. Update non-blocking smooth backlight PWM fading
    displayMgr.updateBacklight();

    // 3. Update autonomous Tamagotchi state machine (timers, transitions, blue LED)
    petStateMachine.update();

    // 4. Render pet animation frame to screen (~30 fps)
    pet.update();

    // 5. If audio test mode is active, print live RMS volume bar
    if (audioInput.isTestMode()) {
        audioInput.printRMSBar(Serial);
    }

    // 6. Yield briefly to allow background RTOS tasks (I2S DMA and KWS inference) to run smoothly
    yield();
}
