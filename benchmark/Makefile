NASM ?= nasm
LD ?= ld

BUILD_DIR := build
TARGET := benchmark

ASMFLAGS := -f elf64 -g -F dwarf -I.
LDFLAGS :=

ASM_SOURCES := src/benchmark.asm src/algorithms.asm
OBJECTS := $(ASM_SOURCES:src/%.asm=$(BUILD_DIR)/%.o)

.PHONY: all run clean debug

all: $(TARGET)

$(TARGET): $(OBJECTS)
	$(LD) $(LDFLAGS) -o $@ $^

$(BUILD_DIR)/%.o: src/%.asm include/macros.inc | $(BUILD_DIR)
	$(NASM) $(ASMFLAGS) -o $@ $<

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

run: $(TARGET)
	./$(TARGET)

debug: $(TARGET)
	gdb ./$(TARGET)

clean:
	rm -rf $(BUILD_DIR) $(TARGET)
