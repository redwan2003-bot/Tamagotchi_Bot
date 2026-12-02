#include "pet_state_machine.h"

// Global instance
PetStateMachine petStateMachine;

PetStateMachine::PetStateMachine()
    : _currentState(TAMA_STATE_SLEEPING)
    , _previousState(TAMA_STATE_SLEEPING)
    , _stateEnterTime(0)
    , _ledPulsing(false)
    , _ledPulseStartTime(0)
{
}

void PetStateMachine::init() {
    // Initialize onboard active-LOW blue LED (GPIO8) to OFF (HIGH)
    pinMode(PIN_ONBOARD_LED, OUTPUT);
    setOnboardBlueLed(false);

    // Start in SLEEPING (lazy sleepy) state by default after boot splash
    _currentState = TAMA_STATE_SLEEPING;
    _previousState = TAMA_STATE_SLEEPING;
    _stateEnterTime = millis();

    pet.setState(PET_STATE_SLEEPING);
    displayMgr.fadeToSleep();

    Serial.println(F("[STATE MACHINE] Initialized in SLEEPING state (Lazy sleepy mode, listening for \"Miso\")."));
}

const char* PetStateMachine::getStateName() const {
    switch (_currentState) {
        case TAMA_STATE_SLEEPING:       return "SLEEPING";
        case TAMA_STATE_WAKING:         return "WAKING";
        case TAMA_STATE_HAPPY:          return "HAPPY";
        case TAMA_STATE_IDLE:           return "IDLE";
        case TAMA_STATE_LOW_BATT_ALERT: return "LOW_BATTERY_ALERT";
        default:                        return "UNKNOWN";
    }
}

void PetStateMachine::setOnboardBlueLed(bool on) {
    // ESP32-C3 SuperMini onboard blue LED on GPIO8 is active-LOW
    digitalWrite(PIN_ONBOARD_LED, on ? LOW : HIGH);
}

// =============================================================================
// Wake Word Trigger Handler
// =============================================================================
void PetStateMachine::onWakeWordTriggered(float confidence) {
    uint32_t now = millis();
    Serial.printf("[STATE MACHINE] Wake word triggered (conf: %.2f)! Transitioning to WAKING...\n", confidence);

    _currentState = TAMA_STATE_WAKING;
    _stateEnterTime = now;

    // Wake display: fade backlight up to 100% over 600 ms
    displayMgr.fadeToAwake(600);
    pet.setState(PET_STATE_WAKING);

    // Trigger active-LOW blue LED double-pulse on GPIO8
    _ledPulsing = true;
    _ledPulseStartTime = now;
}

// =============================================================================
// Main State Machine Non-Blocking Loop
// =============================================================================
void PetStateMachine::update() {
    uint32_t now = millis();

    // Animate onboard active-LOW blue LED pulse
    updateLedPulse();

    // State lifecycle transitions
    switch (_currentState) {
        case TAMA_STATE_WAKING: {
            // WAKING (sparkle eyes, alert bounce) lasts 800 ms -> transitions to HAPPY
            if (now - _stateEnterTime >= STATE_DURATION_WAKING_MS) {
                _currentState = TAMA_STATE_HAPPY;
                _stateEnterTime = now;
                pet.setState(PET_STATE_HAPPY);
                Serial.println(F("[STATE MACHINE] WAKING -> HAPPY (4.0s cheerful hearts & blush)"));
            }
            break;
        }

        case TAMA_STATE_HAPPY: {
            // HAPPY (hearts + blushing cheeks + bounce) lasts 4.0 seconds -> transitions to IDLE
            if (now - _stateEnterTime >= STATE_DURATION_HAPPY_MS) {
                _currentState = TAMA_STATE_IDLE;
                _stateEnterTime = now;
                pet.setState(PET_STATE_IDLE);
                setOnboardBlueLed(false);
                _ledPulsing = false;
                Serial.println(F("[STATE MACHINE] HAPPY -> IDLE (20.0s attention window)"));
            }
            break;
        }

        case TAMA_STATE_IDLE: {
            // IDLE (blinking, ear twitch, looking around) lasts 20.0 seconds -> auto-fades to SLEEPING
            if (now - _stateEnterTime >= STATE_DURATION_IDLE_MS) {
                _currentState = TAMA_STATE_SLEEPING;
                _stateEnterTime = now;
                pet.setState(PET_STATE_SLEEPING);
                displayMgr.fadeToSleep(600); // Smoothly fade backlight back to 15%
                setOnboardBlueLed(false);
                Serial.println(F("[STATE MACHINE] IDLE -> SLEEPING (Fading backlight to 15% sleep mode)"));
            }
            break;
        }

        case TAMA_STATE_LOW_BATT_ALERT: {
            if (now - _stateEnterTime >= STATE_DURATION_LOW_BATT_MS) {
                _currentState = _previousState;
                _stateEnterTime = now;
                pet.setState((_currentState == TAMA_STATE_SLEEPING) ? PET_STATE_SLEEPING : PET_STATE_IDLE);
                Serial.printf("[STATE MACHINE] Resuming %s after yawn demo.\n", getStateName());
            }
            break;
        }

        case TAMA_STATE_SLEEPING:
        default:
            // Sleep mode: low-power listening, waiting for wake word
            break;
    }
}

// =============================================================================
// Onboard Active-LOW Blue LED Pulse Pattern (GPIO8)
// =============================================================================
void PetStateMachine::updateLedPulse() {
    if (!_ledPulsing) return;

    uint32_t elapsed = millis() - _ledPulseStartTime;

    // Crisp friendly double-blink pattern over 800 ms:
    // ON: 0-180ms, OFF: 180-320ms, ON: 320-500ms, OFF: >=500ms
    if (elapsed < 180 || (elapsed >= 320 && elapsed < 500)) {
        setOnboardBlueLed(true);
    } else if (elapsed < 800) {
        setOnboardBlueLed(false);
    } else {
        setOnboardBlueLed(false);
        _ledPulsing = false;
    }
}

void PetStateMachine::forceState(TamagotchiState newState) {
    _currentState = newState;
    _stateEnterTime = millis();
    switch (newState) {
        case TAMA_STATE_SLEEPING:
            pet.setState(PET_STATE_SLEEPING);
            displayMgr.fadeToSleep();
            setOnboardBlueLed(false);
            _ledPulsing = false;
            break;
        case TAMA_STATE_WAKING:
            pet.setState(PET_STATE_WAKING);
            displayMgr.fadeToAwake();
            _ledPulsing = true;
            _ledPulseStartTime = millis();
            break;
        case TAMA_STATE_HAPPY:
            pet.setState(PET_STATE_HAPPY);
            displayMgr.fadeToAwake();
            break;
        case TAMA_STATE_IDLE:
            pet.setState(PET_STATE_IDLE);
            displayMgr.fadeToAwake();
            break;
        case TAMA_STATE_LOW_BATT_ALERT:
            pet.setState(PET_STATE_LOW_BATTERY);
            displayMgr.fadeToAwake();
            break;
    }
}
