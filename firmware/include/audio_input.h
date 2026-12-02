#pragma once

#include <Arduino.h>
#include "pins.h"
#include "driver/i2s_std.h"
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "freertos/ringbuf.h"

// =============================================================================
// Audio Pipeline Specifications (Locked parameters)
// =============================================================================
#define AUDIO_SAMPLE_RATE       16000        // 16 kHz for Edge Impulse KWS
#define AUDIO_BITS_PER_SAMPLE   16           // 16-bit signed PCM
#define AUDIO_CHANNELS          1            // Mono (Left channel)

// FreeRTOS Ring Buffer size: 0.5s of audio (8,000 samples * 2 bytes = 16,000 bytes)
// Provides complete decoupling so display rendering never starves or drops samples.
#define AUDIO_RING_BUFFER_BYTES (16000 * sizeof(int16_t))

// DMA Chunk Size: 256 samples (16 ms) read per DMA cycle
#define AUDIO_DMA_CHUNK_SAMPLES 256
#define AUDIO_DMA_CHUNK_BYTES   (AUDIO_DMA_CHUNK_SAMPLES * sizeof(int16_t))

// =============================================================================
// Audio Input Manager Class
// =============================================================================
class AudioInput {
public:
    AudioInput();
    ~AudioInput();

    // Initialize I2S hardware, DMA, and FreeRTOS capture background task
    bool init();

    // Read audio samples from FreeRTOS ring buffer
    // Returns actual number of samples copied into destBuffer
    size_t readSamples(int16_t* destBuffer, size_t maxSamples, TickType_t waitTicks = 0);

    // Number of audio samples currently available in the ring buffer
    size_t availableSamples();

    // Get current live Root-Mean-Square (RMS) amplitude and peak amplitude
    float getLiveRMS() const { return _liveRMS; }
    int16_t getLivePeak() const { return _livePeak; }

    // Print live ASCII volume bar to Serial (for mic acoustic verification)
    void printRMSBar(Stream& out = Serial);

    // Audio test mode toggle
    void setTestMode(bool enabled) { _testModeEnabled = enabled; }
    bool isTestMode() const { return _testModeEnabled; }

    // Record a 1-second burst (16,000 samples) and stream raw PCM over Serial
    // Used by record_miso_samples.py to capture datasets directly from the INMP441
    void streamRawSampleBurst(Stream& out = Serial);

    // Internal FreeRTOS task entry point
    void captureTaskLoop();

private:
    i2s_chan_handle_t _rxHandle;
    RingbufHandle_t   _ringBuffer;
    TaskHandle_t      _taskHandle;
    bool              _initialized;
    bool              _testModeEnabled;

    // Live acoustic level tracking
    volatile float    _liveRMS;
    volatile int16_t  _livePeak;
    uint32_t          _lastBarPrintTime;
};

extern AudioInput audioInput;
