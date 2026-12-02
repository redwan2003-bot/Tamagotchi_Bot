#include "audio_input.h"
#include <cmath>

// Global instance
AudioInput audioInput;

// FreeRTOS Task wrapper
static void audioTaskWrapper(void* param) {
    AudioInput* instance = static_cast<AudioInput*>(param);
    instance->captureTaskLoop();
}

// =============================================================================
// Constructor & Destructor
// =============================================================================
AudioInput::AudioInput()
    : _rxHandle(nullptr)
    , _ringBuffer(nullptr)
    , _taskHandle(nullptr)
    , _initialized(false)
#ifdef AUDIO_TEST_MODE
    , _testModeEnabled(true)
#else
    , _testModeEnabled(false)
#endif
    , _liveRMS(0.0f)
    , _livePeak(0)
    , _lastBarPrintTime(0)
{
}

AudioInput::~AudioInput() {
    if (_taskHandle) {
        vTaskDelete(_taskHandle);
        _taskHandle = nullptr;
    }
    if (_rxHandle) {
        i2s_channel_disable(_rxHandle);
        i2s_del_channel(_rxHandle);
        _rxHandle = nullptr;
    }
    if (_ringBuffer) {
        vRingbufferDelete(_ringBuffer);
        _ringBuffer = nullptr;
    }
}

// =============================================================================
// Hardware & Task Initialization
// =============================================================================
bool AudioInput::init() {
    if (_initialized) return true;

    // 1. Create FreeRTOS Byte Ring Buffer (16,000 samples = 32,000 bytes = 1.0s DMA cushion)
    _ringBuffer = xRingbufferCreate(AUDIO_RING_BUFFER_BYTES, RINGBUF_TYPE_BYTEBUF);
    if (!_ringBuffer) {
        Serial.println(F("[AUDIO] Failed to allocate FreeRTOS Ring Buffer!"));
        return false;
    }

    // 2. Configure I2S Channel (Master RX on I2S_NUM_0)
    i2s_chan_config_t chan_cfg = I2S_CHANNEL_DEFAULT_CONFIG(I2S_NUM_0, I2S_ROLE_MASTER);
    chan_cfg.dma_desc_num = 6;
    chan_cfg.dma_frame_num = AUDIO_DMA_CHUNK_SAMPLES;
    chan_cfg.auto_clear = false;

    esp_err_t err = i2s_new_channel(&chan_cfg, NULL, &_rxHandle);
    if (err != ESP_OK) {
        Serial.printf("[AUDIO] i2s_new_channel failed: 0x%x\n", err);
        return false;
    }

    // 3. Configure Standard Philips Mode for INMP441 (16 kHz, 32-bit slot Mono Left Channel)
    i2s_std_config_t std_cfg = {
        .clk_cfg = I2S_STD_CLK_DEFAULT_CONFIG(AUDIO_SAMPLE_RATE),
        .slot_cfg = I2S_STD_PHILIPS_SLOT_DEFAULT_CONFIG(I2S_DATA_BIT_WIDTH_32BIT, I2S_SLOT_MODE_MONO),
        .gpio_cfg = {
            .mclk = I2S_GPIO_UNUSED,
            .bclk = (gpio_num_t)PIN_I2S_SCK,
            .ws   = (gpio_num_t)PIN_I2S_WS,
            .dout = I2S_GPIO_UNUSED,
            .din  = (gpio_num_t)PIN_I2S_SD,
            .invert_flags = {
                .mclk_inv = false,
                .bclk_inv = false,
                .ws_inv   = false,
            },
        },
    };
    std_cfg.slot_cfg.slot_mask = I2S_STD_SLOT_LEFT;

    err = i2s_channel_init_std_mode(_rxHandle, &std_cfg);
    if (err != ESP_OK) {
        Serial.printf("[AUDIO] i2s_channel_init_std_mode failed: 0x%x\n", err);
        return false;
    }

    // 4. Enable I2S Receiver Channel
    err = i2s_channel_enable(_rxHandle);
    if (err != ESP_OK) {
        Serial.printf("[AUDIO] i2s_channel_enable failed: 0x%x\n", err);
        return false;
    }

    // 5. Spawn FreeRTOS Audio Background Task (Priority 5, above main loop)
    BaseType_t taskCreated = xTaskCreate(
        audioTaskWrapper,
        "miso_audio_rx",
        4096,
        this,
        5,
        &_taskHandle
    );

    if (taskCreated != pdPASS) {
        Serial.println(F("[AUDIO] Failed to create FreeRTOS audio acquisition task!"));
        return false;
    }

    _initialized = true;
    _lastBarPrintTime = millis();
    Serial.println(F("[AUDIO] INMP441 I2S DMA pipeline and FreeRTOS Ring Buffer initialized (16 kHz Mono)."));
    return true;
}

// =============================================================================
// FreeRTOS Continuous Audio Acquisition Task
// =============================================================================
void AudioInput::captureTaskLoop() {
    int32_t rawChunk[AUDIO_DMA_CHUNK_SAMPLES];
    int16_t dmaChunk[AUDIO_DMA_CHUNK_SAMPLES];
    size_t bytesRead = 0;
    float dcPrevX = 0.0f;
    float dcPrevY = 0.0f;

    while (true) {
        // Read directly from I2S DMA receiver (32-bit slots from INMP441)
        esp_err_t res = i2s_channel_read(_rxHandle, rawChunk, sizeof(rawChunk), &bytesRead, portMAX_DELAY);
        if (res == ESP_OK && bytesRead > 0) {
            size_t numSamples = bytesRead / sizeof(int32_t);
            size_t outBytes = numSamples * sizeof(int16_t);

            // Convert 24-bit left-justified 32-bit I2S samples to 16-bit PCM + DC-blocking filter
            float sumSq = 0.0f;
            int16_t peak = 0;
            for (size_t i = 0; i < numSamples; i++) {
                float x = (float)(rawChunk[i] >> 15);
                float y = x - dcPrevX + 0.995f * dcPrevY;
                dcPrevX = x;
                dcPrevY = y;

                int32_t s = (int32_t)y;
                if (s > 32767) s = 32767;
                if (s < -32768) s = -32768;
                int16_t val = (int16_t)s;
                dmaChunk[i] = val;
                sumSq += (float)val * (float)val;
                int16_t absVal = (val < 0) ? -val : val;
                if (absVal > peak) peak = absVal;
            }

            float chunkRMS = sqrtf(sumSq / (float)numSamples);
            // Exponential moving average filter for smooth RMS display
            _liveRMS = (_liveRMS * 0.7f) + (chunkRMS * 0.3f);
            _livePeak = peak;

            // Push into FreeRTOS Ring Buffer (non-blocking if full)
            BaseType_t sent = xRingbufferSend(_ringBuffer, dmaChunk, outBytes, 0);
            if (sent != pdTRUE) {
                // If ring buffer is full, consumer is running late. Discard oldest chunk to keep live sync.
                size_t discardedSize = 0;
                void* oldItem = xRingbufferReceiveUpTo(_ringBuffer, &discardedSize, 0, outBytes);
                if (oldItem) {
                    vRingbufferReturnItem(_ringBuffer, oldItem);
                    xRingbufferSend(_ringBuffer, dmaChunk, outBytes, 0);
                }
            }
        }
    }
}

// =============================================================================
// Audio Consumer Methods (Read from Ring Buffer)
// =============================================================================
size_t AudioInput::readSamples(int16_t* destBuffer, size_t maxSamples, TickType_t waitTicks) {
    if (!_ringBuffer || !destBuffer || maxSamples == 0) return 0;

    size_t bytesToRead = maxSamples * sizeof(int16_t);
    size_t bytesReceived = 0;

    void* item = xRingbufferReceiveUpTo(_ringBuffer, &bytesReceived, waitTicks, bytesToRead);
    if (!item || bytesReceived == 0) {
        return 0;
    }

    size_t samplesCopied = bytesReceived / sizeof(int16_t);
    memcpy(destBuffer, item, samplesCopied * sizeof(int16_t));
    vRingbufferReturnItem(_ringBuffer, item);

    return samplesCopied;
}

// =============================================================================
// Live Acoustic Verification: RMS Volume Bar
// =============================================================================
void AudioInput::printRMSBar(Stream& out) {
    uint32_t now = millis();
    if (now - _lastBarPrintTime < 100) {
        // Limit output to 10 FPS to avoid spamming USB Serial
        return;
    }
    _lastBarPrintTime = now;

    int rmsInt = (int)_liveRMS;
    int peakInt = (int)_livePeak;

    // Scale RMS to a 28-character visual meter
    // Nominal voice ranges from ~300 to 8000
    int barLen = (rmsInt * 28) / 6000;
    if (barLen < 0) barLen = 0;
    if (barLen > 28) barLen = 28;

    char barStr[32];
    for (int i = 0; i < 28; i++) {
        barStr[i] = (i < barLen) ? '=' : ' ';
    }
    barStr[28] = '\0';

    out.printf("[MIC VU] RMS: %5d [%s] Peak: %5d\n", rmsInt, barStr, peakInt);
}

// =============================================================================
// 1.0-Second Audio Burst Capture for ML Training ("Miso")
// =============================================================================
void AudioInput::streamRawSampleBurst(Stream& out) {
    out.println(F("\n--MISO_SAMPLE_START--"));
    
    // Total 16,000 samples @ 16 kHz = exactly 1.000s of audio for "Miso"
    const size_t totalTargetSamples = 16000;
    size_t collectedSamples = 0;
    int16_t readChunk[AUDIO_DMA_CHUNK_SAMPLES];

    while (collectedSamples < totalTargetSamples) {
        size_t needed = totalTargetSamples - collectedSamples;
        size_t batch = (needed > AUDIO_DMA_CHUNK_SAMPLES) ? AUDIO_DMA_CHUNK_SAMPLES : needed;

        size_t got = readSamples(readChunk, batch, pdMS_TO_TICKS(50));
        if (got > 0) {
            out.write((const uint8_t*)readChunk, got * sizeof(int16_t));
            collectedSamples += got;
        } else {
            delay(5);
        }
    }

    out.println(F("\n--MISO_SAMPLE_END--"));
}
