RGBASM ?= rgbasm
RGBLINK ?= rgblink
RGBFIX ?= rgbfix
BUILD ?= build
ROM := $(BUILD)/historica-x.gbc

.PHONY: all
all: $(ROM)

$(BUILD)/main.o: main.asm art.asm
	mkdir -p "$(BUILD)"
	$(RGBASM) -Wall -Wextra -o "$@" main.asm

$(ROM): $(BUILD)/main.o
	$(RGBLINK) -m "$(BUILD)/historica-x.map" -n "$(BUILD)/historica-x.sym" -o "$@.tmp" "$<"
	$(RGBFIX) -v -C -m 0 -r 0 -p 0 -t "HISTORICA X" "$@.tmp"
	mv "$@.tmp" "$@"
