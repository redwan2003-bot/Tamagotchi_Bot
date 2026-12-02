#pragma once

#include <Arduino.h>
#include "pins.h"
#include "display_manager.h"
#include "pet_renderer.h"

// =============================================================================
// Tamagotchi Lifecycle States
// =============================================================================
enum TamagotchiState {
    TAMA_STATE_SLEEPING,       // 15% backlight, gentle breathing, low power listening
    TAMA_STATE_WAKING,         // 100% backlight, active-LOW blue LED pulse, sparkle eyes
    TAMA_STATE_HAPPY,          // 100% backlight, blushing cheeks, floating hearts (4s)
    TAMA_STATE_IDLE,           // 100% backlight, blinking, ear twitch, gaze shift (20s)
    TAMA_STATE_LOW_BATT_ALERT  // Demo/manual yawning face state
};

// Durations
#define STATE_DURATION_WAKING_MS     800       // 800 ms sparkle wake
#define STATE_DURATION_HAPPY_MS      4000      // 4.0 seconds happy bounce
#define STATE_DURATION_IDLE_MS       20000     // 20.0 seconds idle attention
#define STATE_DURATION_LOW_BATT_MS   3500      // 3.5 seconds yawn alert

class PetStateMachine {
public:
    PetStateMachine();

    // Initialize state machine and active-LOW onboard blue LED (GPIO8)
    void init();

    // Wake word trigger event handler
    void onWakeWordTriggered(float confidence);

    // Non-blocking update called on every loop iteration
    void update();

    // Force state (for testing / serial demo)
    void forceState(TamagotchiState newState);

    // Accessors
    TamagotchiState getState() const { return _currentState; }
    const char* getStateName() const;

private:
    TamagotchiState _currentState;
    TamagotchiState _previousState;
    uint32_t        _stateEnterTime;

    // Onboard active-LOW blue LED pulse animation (GPIO8)
    bool            _ledPulsing;
    uint32_t        _ledPulseStartTime;

    void updateLedPulse();
    void setOnboardBlueLed(bool on);
};

extern PetStateMachine petStateMachine;
