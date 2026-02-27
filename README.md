# TangPrimer20K_sample

LED blink + UART TX demo for the **Sipeed Tang Primer 20K** with the **Dock** extension board.

- 6 dock LEDs blink in a binary counter pattern
- UART TX sends `Hello from Tang Primer 20K!` at 115200 baud every ~2 seconds
- Button S0 (pin T10) acts as active-low reset

## Comprehensive Constraint File

`src/top.cst` is a complete pin reference for the Tang Primer 20K Dock board, cross-verified against all official Sipeed example projects with conflicts resolved:

| Section | Status | Pins |
|---------|--------|------|
| Clock (27 MHz) | Active | H11 |
| Button S0 (reset) | Active | T10 |
| LEDs (6x) | Active | L16, L14, N14, N16, A13, C13 |
| UART TX/RX | Active | M11, T13 |
| Buttons S1-S4 | Commented | T3, T2, D7, C7 |
| HDMI TMDS | Commented | G16/H15, H14/H16, J15/K16, K14/K15 |
| OV5640 Camera | Commented | F14, F16, G15, G14, F13, G12, + data bus |
| RGB LCD | Commented | R9, A15, D14, E15, E10, + R/G/B bus |
| SPI LCD (1.14") | Commented | F12, L15, J13, C16, G13, P12 |
| Ethernet RMII | Commented | F10, D16, E14, E16, F14, F16, + rx |
| USB ULPI | Commented | T15, K12, K13, K11, F10, + data bus |
| Audio DAC (PT8211) | Commented | N15, P16, P15, R16 |
| DDR3 (16-bit) | Commented | Full address/data/control bus |
| SD Card / SDIO | Commented | N10, R14, M8, M7, M10, N11, D15 |
| WS2812 / SK9822 | Commented | T9, P9 |

Uncomment any section to use that peripheral. Bank voltages are correct:
- **Bank 0 (1.5V)**: DDR3, buttons S1-S4 use `IO_TYPE=LVCMOS15`
- **Bank 5 (3.3V)**: Everything else uses `IO_TYPE=LVCMOS33`

### Shared pins

Some dock board pins serve dual functions — these cannot be used simultaneously:

| Pin | Function A | Function B |
|-----|-----------|-----------|
| F10 | Ethernet PHY reset | USB PHY reset |
| F14 | Ethernet MDC | Camera I2C SCL |
| F16 | Ethernet MDIO | Camera I2C SDA |

### Known issues in Sipeed examples (fixed here)

- **Pin C7**: Cam2HDMI examples incorrectly use `LVCMOS33`. C7 is on Bank 0 (1.5V) — must be `LVCMOS15`.
- **Pin T5**: UART example uses T5 for reset. T5 is not a button on this board — likely a typo.
- **PT8211, SPI LCD, RGB LCD 5"**: Missing `IO_TYPE` on all `IO_PORT` entries. Fixed here.
- **Lite-bottom test**: `led_o[31]` has `IO_PORT` but no `IO_LOC`. Orphaned entry.

## Dual-Purpose Pin Configuration

Pins **T10**, **A13**, and **C13** are dedicated FPGA pins (SSPI, READY, DONE). To use them as GPIO, you must release them in Gowin IDE:

**Project → Configuration → Dual-Purpose Pin**, then enable:

| Setting | Pin | Used for |
|---------|-----|----------|
| **Use SSPI as GPIO** | T10 | Button S0 / reset |
| **Use READY as GPIO** | A13 | LED 4 |
| **Use DONE as GPIO** | C13 | LED 5 |

This writes to `impl/<project_name>_process_config.json`. The relevant keys are:

```json
"SSPI" : true,
"READY" : true,
"DONE" : true
```

> **Note**: The config file name must match your project name (e.g. `impl/TangPrimer20K_sample_process_config.json`). A generic `project_process_config.json` in `impl/` is ignored by Gowin IDE — always use the IDE dialog or ensure the filename matches.

## Building

1. Open `TangPrimer20K_sample.gprj` in Gowin IDE
2. Set dual-purpose pins as described above
3. Synthesize → Place & Route → Program
4. Connect a serial terminal at **115200 8N1** to see UART output

## Hardware

- **FPGA**: GW2A-LV18PG256C8/I7 (GW2A-18C)
- **Board**: Sipeed Tang Primer 20K + Dock Extension Board
- **Clock**: 27 MHz onboard oscillator
