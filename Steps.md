# AVR ATmega32 Development on Linux
### A Complete Professional Guide — From Source Code to Hardware

> **Target MCU:** ATmega32 | **Programmer:** USBASP | **OS:** Linux (Ubuntu/Debian)

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [Install the Toolchain](#2-install-the-toolchain)
3. [Project Structure](#3-project-structure)
4. [Writing Your Code](#4-writing-your-code)
5. [Build Process Explained](#5-build-process-explained)
6. [Setting Up the Makefile](#6-setting-up-the-makefile)
7. [USBASP Hardware Wiring](#7-usbasp-hardware-wiring)
8. [Configure USBASP USB Permissions](#8-configure-usbasp-usb-permissions)
9. [Fuse Bits Configuration](#9-fuse-bits-configuration)
10. [Build and Flash Workflow](#10-build-and-flash-workflow)
11. [Verify the Flash](#11-verify-the-flash)
12. [Troubleshooting](#12-troubleshooting)
13. [Quick Reference Cheat Sheet](#13-quick-reference-cheat-sheet)

---

## 1. Prerequisites

Before starting, make sure you have the following:

- A Linux machine (Ubuntu 20.04+ / Debian-based recommended)
- ATmega32 microcontroller on a development board or custom PCB
- USBASP programmer
- 10-pin ISP ribbon cable
- USB cable for USBASP
- A code editor (VS Code recommended)

---

## 2. Install the Toolchain

All required tools are available in the official Linux repositories.

```bash
sudo apt update && sudo apt upgrade -y
```

```bash
sudo apt install -y \
    gcc-avr \
    avr-libc \
    binutils-avr \
    avrdude \
    make
```

### Tool Descriptions

| Tool | Purpose |
|---|---|
| `gcc-avr` | AVR C/C++ compiler |
| `avr-libc` | Standard C library for AVR |
| `binutils-avr` | Linker, objcopy, objdump, size tools |
| `avrdude` | Programmer utility — flashes HEX to MCU |
| `make` | Build automation tool |

### Verify Installation

```bash
avr-gcc --version
avrdude --version
make --version
```

Expected output example:
```
avr-gcc (GCC) 9.3.0
avrdude version 6.3
GNU Make 4.2.1
```

---

## 3. Project Structure

A well-organized AVR project using a **Layered Architecture**:

```
AVR_COTS/
│
├── main.c                        ← Application entry point
├── Makefile                      ← Build automation
│
├── _1_MCAL/                      ← Microcontroller Abstraction Layer
│   ├── DIO/
│   │   ├── DIO_Interface.h       ← Public API
│   │   ├── DIO_Private.h         ← Internal definitions
│   │   ├── DIO_Config.h          ← User configuration
│   │   ├── DIO_Register.h        ← Register definitions
│   │   └── DIO_Progrma.c         ← Implementation
│   ├── PORT/
│   │   ├── PORT_Interface.h
│   │   ├── PORT_Private.h
│   │   ├── PORT_Config.h
│   │   ├── PORT_Register.h
│   │   └── PORT_Progrma.c
│   ├── TIMER/
│   ├── UART/
│   └── ...
│
├── _2_HAL/                       ← Hardware Abstraction Layer
│   ├── LCD/
│   ├── KEYPAD/
│   └── ...
│
├── _3_APP/                       ← Application Layer
│   └── App.c
│
└── _4_LIB/                       ← Shared Libraries
    ├── STD_TYPES.h               ← Typedefs (u8, u16, u32 ...)
    └── BIT_MATH.h                ← Bit manipulation macros
```

### Layer Responsibilities

| Layer | Role |
|---|---|
| `_4_LIB` | Common types and macros shared across all layers |
| `_1_MCAL` | Direct hardware register access — GPIO, UART, SPI, etc. |
| `_2_HAL` | Higher-level drivers built on top of MCAL |
| `_3_APP` | Business logic, uses HAL and MCAL |
| `main.c` | Entry point, initializes and runs the application |

---

## 4. Writing Your Code

### STD_TYPES.h — Type Definitions

```c
#ifndef STD_TYPES_H
#define STD_TYPES_H

typedef unsigned char       u8;
typedef unsigned short int  u16;
typedef unsigned long int   u32;
typedef signed char         s8;
typedef signed short int    s16;
typedef signed long int     s32;
typedef float               f32;

#define NULL_PTR  ((void*)0)

#endif
```

### BIT_MATH.h — Bit Manipulation Macros

```c
#ifndef BIT_MATH_H
#define BIT_MATH_H

#define SET_BIT(REG, BIT)       (REG |=  (1 << BIT))
#define CLR_BIT(REG, BIT)       (REG &= ~(1 << BIT))
#define TOG_BIT(REG, BIT)       (REG ^=  (1 << BIT))
#define GET_BIT(REG, BIT)       ((REG >> BIT) & 1)

#endif
```

### main.c — Entry Point

```c
#include "_4_LIB/STD_TYPES.h"
#include "_4_LIB/BIT_MATH.h"

#include "_1_MCAL/DIO/DIO_Interface.h"
#include "_1_MCAL/PORT/PORT_Interface.h"

int main(void)
{
    u8 Local_u8ButtonValue = 0;

    /* Initialize all PORT directions from PORT_Config.h */
    PORT_voidInit();

    while(1)
    {
        /* Read button state on PORTB PIN0 */
        DIO_u8GetPinValue(DIO_u8PORTB, DIO_u8PIN0, &Local_u8ButtonValue);

        if(Local_u8ButtonValue == DIO_u8PIN_HIGH)
        {
            /* Button pressed → LED ON */
            DIO_SetPinValue(DIO_u8PORTA, DIO_u8PIN0, DIO_u8PIN_HIGH);
        }
        else
        {
            /* Button released → LED OFF */
            DIO_SetPinValue(DIO_u8PORTA, DIO_u8PIN0, DIO_u8PIN_LOW);
        }
    }

    return 0;
}
```

> **Important:** Always use `int main(void)` not `void main(void)` — the C standard requires `main` to return `int`.

---

## 5. Build Process Explained

The AVR build process has four distinct stages:

```
Source Files (.c)
      │
      ▼
┌─────────────┐
│  COMPILE    │  avr-gcc -c       → produces .o (object files)
└─────────────┘
      │
      ▼
┌─────────────┐
│    LINK     │  avr-gcc          → produces .elf (executable)
└─────────────┘
      │
      ▼
┌─────────────┐
│   CONVERT   │  avr-objcopy      → produces .hex (Intel HEX format)
└─────────────┘
      │
      ▼
┌─────────────┐
│    FLASH    │  avrdude          → burns .hex to ATmega32 flash memory
└─────────────┘
```

### Manual Build Commands (Step by Step)

**Step 1 — Compile each source file:**
```bash
avr-gcc -mmcu=atmega32 -DF_CPU=8000000UL -Os -Wall -I. -I_4_LIB \
        -I_1_MCAL/DIO -I_1_MCAL/PORT \
        -c main.c -o main.o

avr-gcc -mmcu=atmega32 -DF_CPU=8000000UL -Os -Wall -I. -I_4_LIB \
        -I_1_MCAL/DIO -I_1_MCAL/PORT \
        -c _1_MCAL/DIO/DIO_Progrma.c -o _1_MCAL/DIO/DIO_Progrma.o

avr-gcc -mmcu=atmega32 -DF_CPU=8000000UL -Os -Wall -I. -I_4_LIB \
        -I_1_MCAL/DIO -I_1_MCAL/PORT \
        -c _1_MCAL/PORT/PORT_Progrma.c -o _1_MCAL/PORT/PORT_Progrma.o
```

**Step 2 — Link all object files:**
```bash
avr-gcc -mmcu=atmega32 -o main.elf \
        main.o \
        _1_MCAL/DIO/DIO_Progrma.o \
        _1_MCAL/PORT/PORT_Progrma.o
```

**Step 3 — Convert ELF to HEX:**
```bash
avr-objcopy -O ihex -R .eeprom main.elf main.hex
```

**Step 4 — Check binary size:**
```bash
avr-size --format=avr --mcu=atmega32 main.elf
```

**Step 5 — Flash to ATmega32:**
```bash
avrdude -c usbasp -p m32 -B 10 -U flash:w:main.hex:i
```

### Compiler Flags Explained

| Flag | Meaning |
|---|---|
| `-mmcu=atmega32` | Target MCU — tells compiler which AVR chip |
| `-DF_CPU=8000000UL` | Defines CPU clock frequency (8 MHz) |
| `-Os` | Optimize for size — important for limited flash memory |
| `-Wall` | Enable all warnings |
| `-Wextra` | Enable extra warnings |
| `-I<path>` | Add a directory to the header search path |
| `-c` | Compile only, do not link |
| `-o <file>` | Specify output file name |

---

## 6. Setting Up the Makefile

Create a file named `Makefile` in the root of your project (`AVR_COTS/`):

```makefile
# ============================================================
#  Project Configuration — Edit these values for your project
# ============================================================
MCU     = atmega32
F_CPU   = 8000000UL
TARGET  = main
PART    = m32

# ============================================================
#  Toolchain
# ============================================================
CC      = avr-gcc
OBJCOPY = avr-objcopy
OBJDUMP = avr-objdump
SIZE    = avr-size
AVRDUDE = avrdude

# ============================================================
#  Auto-discover ALL .c files in the entire project tree
# ============================================================
SRCS    = $(shell find . -name "*.c")
OBJS    = $(SRCS:.c=.o)

# ============================================================
#  Auto-discover ALL folders containing .h header files
# ============================================================
INC_DIRS = $(shell find . -name "*.h" -exec dirname {} \; | sort -u)
INCLUDES = $(addprefix -I, $(INC_DIRS))

# ============================================================
#  Compiler and Linker Flags
# ============================================================
CFLAGS  = -mmcu=$(MCU) -DF_CPU=$(F_CPU) -Os -Wall -Wextra $(INCLUDES)

# ============================================================
#  USBASP Programmer Settings
# ============================================================
PROGRAMMER       = usbasp
PROGRAMMER_FLAGS = -B 10

# ============================================================
#  Default Target — runs when you type: make
# ============================================================
all: $(TARGET).hex size
	@echo ""
	@echo "========================================"
	@echo "  Build SUCCESS: $(TARGET).hex is ready"
	@echo "========================================"

# ============================================================
#  Compile: each .c file → .o object file
# ============================================================
%.o: %.c
	@echo "[CC]  Compiling $<"
	$(CC) $(CFLAGS) -c $< -o $@

# ============================================================
#  Link: all .o files → .elf executable
# ============================================================
$(TARGET).elf: $(OBJS)
	@echo "[LD]  Linking → $@"
	$(CC) -mmcu=$(MCU) -o $@ $(OBJS)

# ============================================================
#  Convert: .elf → .hex (Intel HEX format for flashing)
# ============================================================
$(TARGET).hex: $(TARGET).elf
	@echo "[HEX] Generating → $@"
	$(OBJCOPY) -O ihex -R .eeprom $(TARGET).elf $(TARGET).hex

# ============================================================
#  Display memory usage after build
# ============================================================
size: $(TARGET).elf
	@echo ""
	@echo "[SIZE] Memory usage:"
	$(SIZE) --format=avr --mcu=$(MCU) $(TARGET).elf

# ============================================================
#  Build + Flash to ATmega32 via USBASP
# ============================================================
flash: $(TARGET).hex
	@echo ""
	@echo "[FLASH] Burning $(TARGET).hex to $(MCU) via USBASP ..."
	$(AVRDUDE) -c $(PROGRAMMER) -p $(PART) $(PROGRAMMER_FLAGS) \
	           -U flash:w:$(TARGET).hex:i
	@echo "[FLASH] Done!"

# ============================================================
#  Read current fuse bits from the chip
# ============================================================
read-fuses:
	@echo "[FUSE] Reading fuses from $(MCU) ..."
	$(AVRDUDE) -c $(PROGRAMMER) -p $(PART) $(PROGRAMMER_FLAGS) \
	           -U lfuse:r:-:h \
	           -U hfuse:r:-:h

# ============================================================
#  Write fuses for 8MHz external crystal
# ============================================================
write-fuses:
	@echo "[FUSE] Writing fuses for 8MHz external crystal ..."
	$(AVRDUDE) -c $(PROGRAMMER) -p $(PART) $(PROGRAMMER_FLAGS) \
	           -U lfuse:w:0xFF:m \
	           -U hfuse:w:0xC9:m
	@echo "[FUSE] Fuses written successfully!"

# ============================================================
#  Generate disassembly listing for inspection
# ============================================================
disasm: $(TARGET).elf
	$(OBJDUMP) -d $(TARGET).elf > $(TARGET).lst
	@echo "[DISASM] $(TARGET).lst generated"

# ============================================================
#  Remove all generated build files
# ============================================================
clean:
	@echo "[CLEAN] Removing build files ..."
	$(shell find . -name "*.o" -delete)
	rm -f $(TARGET).elf $(TARGET).hex $(TARGET).lst
	@echo "[CLEAN] Done!"

# ============================================================
#  Help — list all available commands
# ============================================================
help:
	@echo ""
	@echo "  AVR ATmega32 Build System"
	@echo "  ========================="
	@echo ""
	@echo "  make              → Compile everything and generate HEX"
	@echo "  make flash        → Build and flash firmware to ATmega32"
	@echo "  make clean        → Remove all build artifacts"
	@echo "  make size         → Display flash and RAM usage"
	@echo "  make disasm       → Generate assembly listing file"
	@echo "  make read-fuses   → Read current fuse bits from chip"
	@echo "  make write-fuses  → Write fuses for 8MHz external crystal"
	@echo "  make help         → Show this help message"
	@echo ""

.PHONY: all flash clean size disasm read-fuses write-fuses help
```

> **Note:** Makefile indentation **must use TAB characters**, not spaces. If you get `*** missing separator` errors, check your indentation.

---

## 7. USBASP Hardware Wiring

### ATmega32 ISP Pinout

```
USBASP 10-Pin Header          ATmega32 (DIP-40)
──────────────────            ─────────────────
Pin 1  → MOSI          ───→   PB5  (Pin 6)
Pin 2  → VCC           ───→   VCC  (Pin 10 or 30)
Pin 3  → (not used)
Pin 4  → GND           ───→   GND  (Pin 11 or 31)
Pin 5  → RST           ───→   RESET (Pin 9)
Pin 6  → GND           ───→   GND
Pin 7  → SCK           ───→   PB7  (Pin 8)
Pin 8  → (not used)
Pin 9  → MISO          ───→   PB6  (Pin 7)
Pin 10 → (not used)
```

### Wiring Diagram (Text)

```
  USBASP                    ATmega32
┌────────┐                ┌──────────┐
│  MOSI  │───────────────▶│  PB5 (6) │
│  MISO  │◀───────────────│  PB6 (7) │
│  SCK   │───────────────▶│  PB7 (8) │
│  RESET │───────────────▶│  RST (9) │
│  VCC   │───────────────▶│  VCC     │
│  GND   │───────────────▶│  GND     │
└────────┘                └──────────┘
```

> ⚠️ **Warning:** The ISP pins PB5, PB6, PB7 are **shared with the SPI peripheral**. Do not configure them as outputs in your code while the USBASP is connected.

> ⚠️ **Power:** You can power the ATmega32 from the USBASP VCC (3.3V or 5V jumper on USBASP) or from an external supply. Never connect both simultaneously.

---

## 8. Configure USBASP USB Permissions

By default, accessing USB devices requires root privileges. Set up a udev rule so you can flash without `sudo`.

**Step 1 — Create the udev rules file:**
```bash
sudo nano /etc/udev/rules.d/99-usbasp.rules
```

**Step 2 — Add this line:**
```
SUBSYSTEM=="usb", ATTR{idVendor}=="16c0", ATTR{idProduct}=="05dc", MODE="0666", GROUP="plugdev"
```

**Step 3 — Add your user to the plugdev group:**
```bash
sudo usermod -aG plugdev $USER
```

**Step 4 — Reload udev rules:**
```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

**Step 5 — Unplug and replug the USBASP**

**Step 6 — Verify the USBASP is detected:**
```bash
lsusb | grep "16c0"
```

Expected output:
```
Bus 001 Device 005: ID 16c0:05dc Van Ooijen Technische Informatica shared ID for use without registration
```

---

## 9. Fuse Bits Configuration

The ATmega32 ships from the factory configured to use its **internal 1 MHz RC oscillator**. To use an **external 8 MHz crystal**, you must update the fuse bits.

> ⚠️ **CRITICAL WARNING:** Wrong fuse bits can lock your MCU and make it unresponsive to the programmer. Always verify your fuse values at **[engbedded.com/fusecalc](https://www.engbedded.com/fusecalc)** before writing.

### Step 1 — Read Current Fuses First

```bash
make read-fuses
```

Or manually:
```bash
avrdude -c usbasp -p m32 -B 10 -U lfuse:r:-:h -U hfuse:r:-:h
```

### Step 2 — Verify Target Fuse Values

For **8 MHz external crystal, full swing oscillator:**

| Fuse | Value | Description |
|---|---|---|
| `lfuse` | `0xFF` | External crystal, full swing, no startup delay |
| `hfuse` | `0xC9` | JTAG disabled, SPI programming enabled, no bootloader |

### Step 3 — Write Fuses

```bash
make write-fuses
```

Or manually:
```bash
avrdude -c usbasp -p m32 -B 10 -U lfuse:w:0xFF:m -U hfuse:w:0xC9:m
```

### Default vs Custom Fuse Values

| Configuration | lfuse | hfuse |
|---|---|---|
| Factory default (1MHz internal RC) | `0xE1` | `0x99` |
| 8 MHz external crystal | `0xFF` | `0xC9` |
| 8 MHz internal RC (no crystal needed) | `0xE4` | `0xC9` |

---

## 10. Build and Flash Workflow

### Full Workflow — Every Time You Change Code

```
  Edit code
      │
      ▼
  make flash
      │
      ├── Compiles all .c files → .o
      ├── Links all .o files → .elf
      ├── Converts .elf → .hex
      └── Flashes .hex to ATmega32 via USBASP
```

### Step-by-Step Commands

**Navigate to your project folder:**
```bash
cd ~/AVR_COTS
```

**Confirm your files are in place:**
```bash
ls
# Should show: Makefile  main.c  _1_MCAL/  _2_HAL/  _3_APP/  _4_LIB/
```

**Build only (no flash):**
```bash
make
```

Expected output:
```
[CC]  Compiling main.c
[CC]  Compiling _1_MCAL/DIO/DIO_Progrma.c
[CC]  Compiling _1_MCAL/PORT/PORT_Progrma.c
[LD]  Linking → main.elf
[HEX] Generating → main.hex

[SIZE] Memory usage:
AVR Memory Usage
----------------
Device: atmega32
Program:    312 bytes (1.0% Full)
(.text + .data + .bootloader)
Data:         2 bytes (0.1% Full)
(.data + .bss + .noinit)

========================================
  Build SUCCESS: main.hex is ready
========================================
```

**Build and Flash in one command:**
```bash
make flash
```

Expected output:
```
[CC]  Compiling main.c
[CC]  Compiling _1_MCAL/DIO/DIO_Progrma.c
[CC]  Compiling _1_MCAL/PORT/PORT_Progrma.c
[LD]  Linking → main.elf
[HEX] Generating → main.hex

[FLASH] Burning main.hex to atmega32 via USBASP ...

avrdude: AVR device initialized and ready to accept instructions
avrdude: Device signature = 0x1e9502 (probably m32)
avrdude: NOTE: "flash" memory has been specified

avrdude: writing flash (312 bytes):
Writing | ################################################## | 100% 0.53s

avrdude: 312 bytes of flash written
avrdude: verifying flash memory against main.hex:

avrdude: 312 bytes of flash verified

avrdude done.  Thank you.
[FLASH] Done!
```

**Clean build artifacts:**
```bash
make clean
```

---

## 11. Verify the Flash

### Check Device Signature

The ATmega32 has a unique device signature. When avrdude connects, it reports:

```
avrdude: Device signature = 0x1e9502 (probably m32)
```

| Byte | Value | Meaning |
|---|---|---|
| Byte 1 | `0x1E` | Manufactured by Atmel/Microchip |
| Byte 2 | `0x95` | 32KB Flash device |
| Byte 3 | `0x02` | ATmega32 specific ID |

### Read Back Flash Memory

To read the current flash content from the chip:
```bash
avrdude -c usbasp -p m32 -B 10 -U flash:r:readback.hex:i
```

Compare with your original HEX:
```bash
diff main.hex readback.hex
```

If no output → files are identical → flash was successful.

---

## 12. Troubleshooting

### Common Errors and Fixes

| Error Message | Cause | Fix |
|---|---|---|
| `avrdude: error: could not find USB device` | USBASP not detected | Check USB connection, run `lsusb`, apply udev rules |
| `avrdude: Device signature = 0x000000` | No power to MCU or bad MISO/MOSI | Check VCC and GND wiring |
| `avrdude: Device signature = 0xffffff` | MISO line not connected | Check PB6 → MISO wiring |
| `avrdude: Expected signature for ATmega32` | Wrong `-p` flag | Use `-p m32` for ATmega32 |
| `warning: cannot set sck period` | Clock speed too high | Add `-B 10` or `-B 20` to slow down |
| `Permission denied on /dev/bus/usb` | udev rules not applied | Reapply udev rules and replug USBASP |
| `make: *** missing separator` | Spaces instead of TAB in Makefile | Replace spaces with TAB in Makefile indentation |
| `undefined reference to 'function_name'` | Missing `.c` file in build | Ensure all source files are found by `find . -name "*.c"` |
| `fatal error: header.h: No such file` | Missing `-I` include path | Ensure all header folders are found by `find . -name "*.h"` |
| `Delays are wrong / too fast / too slow` | `F_CPU` doesn't match actual clock | Match `F_CPU` in Makefile to your crystal or fuse setting |

### Debug Commands

**Check if USBASP is visible to the system:**
```bash
lsusb | grep "16c0"
```

**Check USB device permissions:**
```bash
ls -la /dev/bus/usb/$(lsusb | grep "16c0" | awk '{print $2}' | head -1)/
```

**Test USBASP connection without flashing:**
```bash
avrdude -c usbasp -p m32 -B 10
```

**Check what .c files the Makefile will compile:**
```bash
find . -name "*.c"
```

**Check what include paths the Makefile will use:**
```bash
find . -name "*.h" -exec dirname {} \; | sort -u
```

---

## 13. Quick Reference Cheat Sheet

```
┌─────────────────────────────────────────────────────────────┐
│              AVR ATmega32 Linux Quick Reference              │
├──────────────────────┬──────────────────────────────────────┤
│ Install tools        │ sudo apt install gcc-avr avr-libc    │
│                      │ binutils-avr avrdude make            │
├──────────────────────┼──────────────────────────────────────┤
│ Build project        │ make                                 │
├──────────────────────┼──────────────────────────────────────┤
│ Build + Flash        │ make flash                           │
├──────────────────────┼──────────────────────────────────────┤
│ Clean build files    │ make clean                           │
├──────────────────────┼──────────────────────────────────────┤
│ Show memory usage    │ make size                            │
├──────────────────────┼──────────────────────────────────────┤
│ Read fuse bits       │ make read-fuses                      │
├──────────────────────┼──────────────────────────────────────┤
│ Write fuses 8MHz     │ make write-fuses                     │
├──────────────────────┼──────────────────────────────────────┤
│ Disassemble          │ make disasm                          │
├──────────────────────┼──────────────────────────────────────┤
│ MCU signature        │ 0x1e9502                             │
├──────────────────────┼──────────────────────────────────────┤
│ avrdude part flag    │ -p m32                               │
├──────────────────────┼──────────────────────────────────────┤
│ USBASP slow clock    │ -B 10                                │
├──────────────────────┼──────────────────────────────────────┤
│ F_CPU 8MHz crystal   │ 8000000UL                            │
├──────────────────────┼──────────────────────────────────────┤
│ lfuse 8MHz crystal   │ 0xFF                                 │
├──────────────────────┼──────────────────────────────────────┤
│ hfuse default        │ 0xC9                                 │
└──────────────────────┴──────────────────────────────────────┘
```

---

## Additional Resources

- [AVR-GCC Documentation](https://gcc.gnu.org/wiki/avr-gcc)
- [AVRDUDE Manual](https://www.nongnu.org/avrdude/user-manual/avrdude.html)
- [ATmega32 Datasheet](https://ww1.microchip.com/downloads/en/DeviceDoc/doc2503.pdf)
- [Fuse Bit Calculator](https://www.engbedded.com/fusecalc) — Always verify before writing fuses
- [AVR Libc Reference](https://www.nongnu.org/avr-libc/user-manual/index.html)

---

*Guide written for ATmega32 with USBASP on Linux (Ubuntu/Debian). All commands tested on Ubuntu 22.04 LTS.*