# ============================================================
#  Project Configuration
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
#  Auto-discover ALL .c files in the project
# ============================================================
SRCS    = $(shell find . -name "*.c")

# Auto-generate object file list
OBJS    = $(SRCS:.c=.o)

# ============================================================
#  Auto-discover ALL folders that contain .h files
# ============================================================
INC_DIRS = $(shell find . -name "*.h" -exec dirname {} \; | sort -u)
INCLUDES = $(addprefix -I, $(INC_DIRS))

# ============================================================
#  Flags
# ============================================================
CFLAGS  = -mmcu=$(MCU) -DF_CPU=$(F_CPU) -Os -Wall -Wextra \
          $(INCLUDES)

# ============================================================
#  USBASP Programmer
# ============================================================
PROGRAMMER       = usbasp
PROGRAMMER_FLAGS = -B 10

# ============================================================
#  Default Target
# ============================================================
all: $(TARGET).hex size
	@echo ""
	@echo "========================================"
	@echo "  Build SUCCESS: $(TARGET).hex is ready"
	@echo "========================================"

# ============================================================
#  Compile: .c → .o
# ============================================================
%.o: %.c
	@echo "[CC] Compiling $<"
	$(CC) $(CFLAGS) -c $< -o $@

# ============================================================
#  Link: .o → .elf
# ============================================================
$(TARGET).elf: $(OBJS)
	@echo "[LD] Linking → $@"
	$(CC) -mmcu=$(MCU) -o $@ $(OBJS)

# ============================================================
#  Convert: .elf → .hex
# ============================================================
$(TARGET).hex: $(TARGET).elf
	@echo "[HEX] Generating → $@"
	$(OBJCOPY) -O ihex -R .eeprom $(TARGET).elf $(TARGET).hex

# ============================================================
#  Show binary size
# ============================================================
size: $(TARGET).elf
	@echo ""
	@echo "[SIZE] Memory usage:"
	$(SIZE) --format=avr --mcu=$(MCU) $(TARGET).elf

# ============================================================
#  Flash to ATmega32 via USBASP
# ============================================================
flash: $(TARGET).hex
	@echo ""
	@echo "[FLASH] Burning $(TARGET).hex to $(MCU) ..."
	$(AVRDUDE) -c $(PROGRAMMER) -p $(PART) $(PROGRAMMER_FLAGS) \
	           -U flash:w:$(TARGET).hex:i
	@echo "[FLASH] Done!"

# ============================================================
#  Read fuse bits from chip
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
	@echo "[FUSE] Done!"

# ============================================================
#  Disassemble for inspection
# ============================================================
disasm: $(TARGET).elf
	$(OBJDUMP) -d $(TARGET).elf > $(TARGET).lst
	@echo "[DISASM] $(TARGET).lst generated"

# ============================================================
#  Clean ALL build artifacts
# ============================================================
clean:
	@echo "[CLEAN] Removing build files ..."
	$(shell find . -name "*.o" -delete)
	rm -f $(TARGET).elf $(TARGET).hex $(TARGET).lst
	@echo "[CLEAN] Done!"

# ============================================================
#  Help
# ============================================================
help:
	@echo ""
	@echo "  Available commands:"
	@echo ""
	@echo "  make              → Compile and build HEX"
	@echo "  make flash        → Build and flash to ATmega32"
	@echo "  make clean        → Remove all build files"
	@echo "  make size         → Show memory usage"
	@echo "  make disasm       → Generate disassembly .lst file"
	@echo "  make read-fuses   → Read fuse bits from chip"
	@echo "  make write-fuses  → Write fuses for 8MHz crystal"
	@echo "  make help         → Show all commands"
	@echo ""

.PHONY: all flash clean size disasm read-fuses write-fuses help