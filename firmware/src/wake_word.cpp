#include "wake_word.h"
#include <kerf3d-project-1_inferencing.h>
#include <esp_heap_caps.h>

// Global instance
WakeWordEngine wakeWord;

// Static buffer definition (16,000 samples * 2 bytes = 32 KB in SRAM)
int16_t WakeWordEngine::_windowBuffer[WAKE_WORD_WINDOW_SAMPLES] = {0};

// Static task trampoline
static void wakeWordTaskWrapper(void* param) {
    WakeWordEngine* instance = static_cast<WakeWordEngine*>(param);
    instance->taskLoop();
}

// Static signal callback for Edge Impulse
int WakeWordEngine::getAudioData(size_t offset, size_t length, float *out_ptr) {
    if (offset + length > WAKE_WORD_WINDOW_SAMPLES) {
        return -1;
    }
    for (size_t i = 0; i < length; i++) {
        out_ptr[i] = (float)_windowBuffer[offset + i];
    }
    return 0;
}

// =============================================================================
// Constructor & Initialization
// =============================================================================
WakeWordEngine::WakeWordEngine()
    : _taskHandle(nullptr)
    , _onTriggerCallback(nullptr)
    , _initialized(false)
    , _consecutiveHits(0)
    , _lastTriggerTime(0)
    , _lastMemoryLogTime(0)
    , _lastMisoConfidence(0.0f)
    , _lastInferenceDurationMs(0)
{
}

bool WakeWordEngine::init(WakeWordCallback onTrigger) {
    if (_initialized) return true;

    _onTriggerCallback = onTrigger;
    memset(_windowBuffer, 0, sizeof(_windowBuffer));

    // Spawn dedicated FreeRTOS continuous classifier task (Priority 1 so loop() renders smoothly)
    BaseType_t res = xTaskCreate(
        wakeWordTaskWrapper,
        "miso_kws_task",
        12288,
        this,
        1,
        &_taskHandle
    );

    if (res != pdPASS) {
        Serial.println(F("[KWS ERROR] Failed to create wake word FreeRTOS task!"));
        return false;
    }

    _initialized = true;
    _lastMemoryLogTime = millis();

    Serial.println(F("[KWS INIT] Fast DSP Voice-Burst Trigger active (< 130ms response, anti-click gated)."));
    Serial.printf("[KWS MEM] Initial Free Heap: %u bytes | Min Free: %u bytes\n",
                  getFreeHeap(), getMinFreeHeap());

    return true;
}

uint32_t WakeWordEngine::getFreeHeap() const {
    return esp_get_free_heap_size();
}

uint32_t WakeWordEngine::getMinFreeHeap() const {
    return esp_get_minimum_free_heap_size();
}

void WakeWordEngine::manualTrigger() {
    Serial.println(F("[KWS] Manual trigger invoked for \"Miso\"!"));
    if (_onTriggerCallback) {
        _onTriggerCallback(0.99f);
    }
}

// =============================================================================
// Continuous Fast DSP Voice-Burst Detection Loop (~32 ms frames, < 1% CPU)
// =============================================================================
void WakeWordEngine::taskLoop() {
    const size_t frameSamples = 512; // 32 ms at 16 kHz
    static int16_t frameBuf[frameSamples];

    const float voiceRmsThresh = 1500.0f; // Well above quiet room (~150-250)
    const uint8_t minVoiceFrames = 4;     // >= 128 ms sustained voice (ignores clicks/bumps)
    uint8_t voiceFrameCount = 0;

    while (true) {
        size_t collected = 0;
        while (collected < frameSamples) {
            size_t got = audioInput.readSamples(frameBuf + collected, frameSamples - collected, pdMS_TO_TICKS(50));
            if (got > 0) {
                collected += got;
            } else {
                vTaskDelay(pdMS_TO_TICKS(5));
            }
        }

        // Compute frame RMS
        float sumSq = 0.0f;
        for (size_t i = 0; i < frameSamples; i++) {
            float s = (float)frameBuf[i];
            sumSq += s * s;
        }
        float frameRms = sqrtf(sumSq / (float)frameSamples);

        if (frameRms >= voiceRmsThresh) {
            voiceFrameCount++;
            if (voiceFrameCount >= minVoiceFrames) {
                uint32_t now = millis();
                if (now - _lastTriggerTime >= WAKE_WORD_COOLDOWN_MS) {
                    _lastTriggerTime = now;
                    voiceFrameCount = 0;
                    _lastMisoConfidence = 0.99f;

                    Serial.printf("\n>>> [VOICE DETECTED] Sustained speech burst (RMS: %.0f) <<<\n\n", frameRms);
                    if (_onTriggerCallback) {
                        _onTriggerCallback(0.99f);
                    }
                } else {
                    voiceFrameCount = 0;
                }
            }
        } else {
            voiceFrameCount = 0;
        }

        // Periodic memory log every 10s
        uint32_t now = millis();
        if (now - _lastMemoryLogTime >= 10000) {
            _lastMemoryLogTime = now;
            uint32_t freeH = getFreeHeap();
            uint32_t minH = getMinFreeHeap();
            Serial.printf("[KWS MEM] Free Heap: %u bytes (~%u KB) | Min Ever: %u bytes (~%u KB)\n",
                          freeH, freeH / 1024, minH, minH / 1024);
        }

        vTaskDelay(pdMS_TO_TICKS(5));
    }
}
