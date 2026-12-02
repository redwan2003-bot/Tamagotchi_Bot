#pragma once

/**
 * @file pins.h
 * @brief Locked Safe-GPIO Pinout for Miso Holographic Tamagotchi
 * @details Target MCU: ESP32-C3 SuperMini (ESP32-C3FN4, 22.52 x 18.0 mm, RISC-V 160MHz)
 * 
 * Hardware Safety Guarantees:
 * - Zero strapping pins (GPIO 2, 8, 9) used for external peripherals.
 * - Zero native USB pins (GPIO 18 USB_D-, GPIO 19 USB_D+) used for peripherals.
 * - Onboard status LED on GPIO 8 is active-LOW blue LED.
 */

// =============================================================================
// ST7735S 1.8" SPI TFT LCD (128x160 px) - Hardware FSPI + PWM
// =============================================================================
#define PIN_TFT_SCK        4   // Hardware SPI Clock (FSPI SCK)
#define PIN_TFT_MOSI       6   // Hardware SPI Data Out (FSPI MOSI)
#define PIN_TFT_CS         7   // Hardware SPI Chip Select (FSPI CS0)
#define PIN_TFT_DC         5   // Data/Command Control (High = Data, Low = Cmd)
#define PIN_TFT_RST       10   // Hardware Display Reset (Active LOW)
#define PIN_TFT_BLK        3   // Backlight LED PWM control (LEDC BLK_PWM)

// =============================================================================
// INMP441 I2S Digital MEMS Microphone (16 kHz 16-bit mono)
// =============================================================================
#define PIN_I2S_SCK        0   // I2S Bit Clock (BCLK)
#define PIN_I2S_WS        20   // I2S Word Select / Frame Sync (LRCK)
#define PIN_I2S_SD         1   // I2S Serial Data In (DIN)
// Note: INMP441 L/R pin is hardwired to GND for Left channel.

// =============================================================================
// Onboard Status Indicator & Boot Hardware
// =============================================================================
#define PIN_ONBOARD_LED    8   // Onboard Blue LED on ESP32-C3 SuperMini (Active-LOW)
#define PIN_BOOT_BUTTON    9   // Active-LOW Boot strapping button (Do not drive)

// =============================================================================
// Reserved / Unused Pins (Do NOT reassign to peripherals)
// =============================================================================
// GPIO 2:  Boot strapping pin (kept free)
// GPIO 18: USB_D- (Native USB JTAG / CDC)
// GPIO 19: USB_D+ (Native USB JTAG / CDC)
// GPIO 21: Free / Optional UART0 TX
