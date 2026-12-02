#pragma once

#include <Arduino.h>
#include "audio_input.h"

// =============================================================================
// Wake Word Classification Parameters (Locked for "Miso")
// =============================================================================
#define WAKE_WORD_WINDOW_SAMPLES      16000    // 1000 ms at 16 kHz ("Miso")
#define WAKE_WORD_STRIDE_SAMPLES      4000     // 250 ms stride (4 inferences/sec)
#define WAKE_WORD_CONFIDENCE_THRESH   0.40f    // Required confidence score >= 0.40 (sweet-spot sensitivity)
#define WAKE_WORD_DEBOUNCE_FRAMES     1        // Trigger immediately on 1st validated frame
#define WAKE_WORD_COOLDOWN_MS         3000     // 3.0 second cooldown between triggers

typedef void (*WakeWordCallback)(float confidence);

class WakeWordEngine {
public:
    WakeWordEngine();

    // Initialize inference buffers and start FreeRTOS background classifier task
    bool init(WakeWordCallback onTrigger = nullptr);

    // Register callback triggered when "Miso" keyword is validated
    void setCallback(WakeWordCallback cb) { _onTriggerCallback = cb; }

    // Manual trigger for testing / serial demo mode
    void manualTrigger();

    // Memory status accessors
    uint32_t getFreeHeap() const;
    uint32_t getMinFreeHeap() const;

    // Last inference stats
    float getLastConfidence() const { return _lastMisoConfidence; }
    uint32_t getLastInferenceTimeMs() const { return _lastInferenceDurationMs; }

    // Internal FreeRTOS Task loop
    void taskLoop();

    // Static callback for Edge Impulse signal_t
    static int getAudioData(size_t offset, size_t length, float *out_ptr);

private:
    TaskHandle_t     _taskHandle;
    WakeWordCallback _onTriggerCallback;
    bool             _initialized;

    // Sliding audio window buffer (16,000 samples @ 16-bit = 32 KB)
    static int16_t   _windowBuffer[WAKE_WORD_WINDOW_SAMPLES];

    // Debounce & timing state
    int              _consecutiveHits;
    uint32_t         _lastTriggerTime;
    uint32_t         _lastMemoryLogTime;
    float            _lastMisoConfidence;
    uint32_t         _lastInferenceDurationMs;
};

extern WakeWordEngine wakeWord;
