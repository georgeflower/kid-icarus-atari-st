# Kid Icarus for the Atari ST: assets -> as -> ld -> objcopy -> PRG -> disk image (build/ICARUS.ST).
# Same toolchain as the Zelda 1 port: GNU binutils for m68k, python3.
# From PowerShell or cmd.exe make hands these commands to cmd.exe, which cannot run them.
ifeq ($(OS),Windows_NT)
$(error This Makefile needs a Linux shell. On Windows build inside WSL: type wsl, cd to the repository under /mnt/<drive>/..., then make -C atari_st)
endif
BUILD_DIR := build
# The machine: st512 (the 520 STFM, what `make` makes), st1m (an ST with 1 MB), st1mb (1 MB and a
# blitter, as a Mega ST), ste (an STE with 1 MB: blitter and fine scroll). Each is its own program and
# disk; the 1 MB ones keep all their data in the program (EMBED). The test build takes TARGET too.
TARGET ?= st512
ifeq ($(filter $(TARGET),st512 st1m st1mb ste),)
$(error TARGET must be st512, st1m, st1mb or ste)
endif
ifneq ($(TARGET),st512)
EMBED ?= 1
endif
TARGET_FLAGS := $(if $(filter $(TARGET),st1m st1mb ste),--defsym MEM1M=1) $(if $(filter $(TARGET),st1mb ste),--defsym BLIT=1) $(if $(filter $(TARGET),ste),--defsym STE=1)
TSUF := $(if $(filter $(TARGET),st512),,-$(TARGET))
SRC_DIR := src
TOOLS_DIR := tools
PYTHON ?= python3
ifneq ($(START_SKY),)
ifneq ($(START_DOOR),)
$(error START_SKY cannot be combined with START_DOOR)
endif
ifneq ($(START_STAGE),)
ifneq ($(START_STAGE),4)
$(error START_SKY needs START_STAGE=4)
endif
endif
endif
# Debian/Ubuntu: m68k-linux-gnu-*, Arch (AUR m68k-elf-binutils): m68k-elf-*. TOOLCHAIN_PREFIX=... picks another.
TOOLCHAIN_PREFIX ?= $(or $(if $(shell command -v m68k-linux-gnu-as 2>/dev/null),m68k-linux-gnu-),$(if $(shell command -v m68k-elf-as 2>/dev/null),m68k-elf-),m68k-linux-gnu-)
AS := $(TOOLCHAIN_PREFIX)as
LD := $(TOOLCHAIN_PREFIX)ld
OBJCOPY := $(TOOLCHAIN_PREFIX)objcopy
NM := $(TOOLCHAIN_PREFIX)nm

ASFLAGS := -m68000 -I $(BUILD_DIR)/generated -I $(SRC_DIR) $(TARGET_FLAGS) $(if $(STEDGE),--defsym STEDGE=1) $(if $(W2FINE),--defsym W2FINE=1) $(if $(NOBEAM),--defsym NOBEAM=1) $(if $(NOSND),--defsym NOSND=1) $(if $(NOBH),--defsym NOBH=1) $(if $(PROF),--defsym PROF$(PROF)=1) $(if $(START_STAGE),--defsym START_STAGE=$(START_STAGE),$(if $(START_SKY),--defsym START_STAGE=4)) $(if $(START_SKY),--defsym START_SKY=1) $(if $(START_EXIT),--defsym START_EXIT=1) $(if $(START_ROOM),--defsym TEST_ROOM=$(START_ROOM)) $(if $(START_FNUM),--defsym TEST_FNUM=$(START_FNUM)) $(if $(START_W3),--defsym TEST_W3=1) $(if $(PAUSESHOT),--defsym PAUSESHOT=1) $(if $(BOSSHP),--defsym BOSSHP=$(BOSSHP)) $(if $(START_DOOR),--defsym START_DOOR=$(START_DOOR) $(if $(START_STAGE),,--defsym START_STAGE=0)) $(if $(START_HEALTH),--defsym START_HEALTH=$(START_HEALTH)) $(if $(START_END),--defsym START_END=1)
LDFLAGS := -T link.ld -nostdlib -e _start

# `make` makes one thing: the disk image. Everything on the way to it stays in build/obj.
OBJ_DIR := $(BUILD_DIR)/obj$(TSUF)
OBJ := $(OBJ_DIR)/icarus.o
ELF := $(OBJ_DIR)/icarus.elf
BIN := $(OBJ_DIR)/icarus.bin
PRG := $(OBJ_DIR)/ICARUS.PRG
LISTING := $(OBJ_DIR)/icarus.lst
SOURCES := $(wildcard $(SRC_DIR)/*.s)
DISK := $(BUILD_DIR)/ICARUS$(subst -,_,$(shell echo $(TSUF) | tr a-z A-Z)).ST
# The stages', the fortress's and the title's packed data are files in the disk's folder DATA
# (tools/make_w1.py writes them into build/data, the program reads them: src/disk.s). The program and
# README or CONTROLS files and save files (.SAV) go in the disk's root, everything else into DATA (tools/make_disk.py).
# `make EMBED=1` keeps the data inside the program instead (it then needs about 25 KB more memory).
DATA_DIR := $(BUILD_DIR)/data
PACK_FILES := STAGE11.DAT STAGE12.DAT STAGE13.DAT FORT1.DAT STAGE21.DAT STAGE22.DAT STAGE23.DAT TITLE.DAT ROOMS2.DAT FORT2.DAT PICS1.DAT PICS2.DAT STAGE31.DAT STAGE32.DAT STAGE33.DAT PICS3.DAT ROOMS3.DAT FORT3.DAT ENTRY.DAT SKY.DAT SKYPICS.DAT PAUSE.DAT ENDING.DAT CREDITS.DAT
DISK_FILES ?= $(if $(EMBED),,$(addprefix $(DATA_DIR)/,$(PACK_FILES)) $(OVL_FILES))
PLAYFLAGS := $(if $(EMBED),,--defsym DISKDATA=1)

.PHONY: all disk clean check test
all: $(DISK)
disk: $(DISK)

ROM ?= ../ext/KidIcarus.nes
GENERATED := $(BUILD_DIR)/generated/w1.s

$(GENERATED): ../tools/make_w1.py ../tools/world1.py ../tools/world2.py ../tools/world3.py ../tools/sky.py ../tools/fortress.py tools/lzpack.py ../tools/nesrun.py $(ROM)
	@mkdir -p $(BUILD_DIR)/generated
	$(PYTHON) ../tools/make_w1.py $(ROM) $(BUILD_DIR)/generated

$(OBJ): $(SOURCES) $(GENERATED)
	@mkdir -p $(OBJ_DIR)
	$(AS) $(ASFLAGS) $(PLAYFLAGS) -al=$(LISTING) -o $@ $(SRC_DIR)/main.s

# The play build links the overlays (src/main.s: .text.ovlf, .text.ovls; w2enemy.s: .text.ovlw) to run in a hole in the code
# (link_ovl.ld) and puts each into a file of DATA; the hole's size is the largest overlay's, found by a
# first link with none. `make EMBED=1` links them in the program as link.ld does for the test builds.
OVL_FILES := $(if $(EMBED),,$(DATA_DIR)/OVLF.DAT $(DATA_DIR)/OVLS.DAT $(DATA_DIR)/OVLW.DAT)
OVL_SIZE = $$($(TOOLCHAIN_PREFIX)objdump -h $(OBJ_DIR)/pass1.elf | $(PYTHON) -c "import sys; print(max([int(l.split()[2], 16) for l in sys.stdin if l.split()[1:2] in (['.ovlf'], ['.ovls'], ['.ovlw'])] + [0]) + 1 & -2)")

$(ELF): $(OBJ) link.ld link_ovl.ld
ifeq ($(EMBED),)
	$(LD) -T link_ovl.ld -nostdlib -e _start --no-check-sections --defsym OVL_SIZE=0 -o $(OBJ_DIR)/pass1.elf $(OBJ)
	$(LD) -T link_ovl.ld -nostdlib -e _start --no-check-sections --defsym OVL_SIZE=$(OVL_SIZE) -o $@ $(OBJ)
else
	$(LD) $(LDFLAGS) -o $@ $(OBJ)
endif
	$(PYTHON) $(TOOLS_DIR)/check_reach.py --nm $(NM) --listing $(LISTING) $@ $(SOURCES)

$(BIN): $(ELF)
	$(OBJCOPY) -O binary -j .text $< $@

$(DATA_DIR)/OVLF.DAT: $(ELF) $(TOOLS_DIR)/lzpack.py
	$(OBJCOPY) -O binary -j .ovlf $< $(OBJ_DIR)/ovlf.bin
	$(PYTHON) $(TOOLS_DIR)/lzpack.py $(OBJ_DIR)/ovlf.bin $@

$(DATA_DIR)/OVLS.DAT: $(ELF) $(TOOLS_DIR)/lzpack.py
	$(OBJCOPY) -O binary -j .ovls $< $(OBJ_DIR)/ovls.bin
	$(PYTHON) $(TOOLS_DIR)/lzpack.py $(OBJ_DIR)/ovls.bin $@

$(DATA_DIR)/OVLW.DAT: $(ELF) $(TOOLS_DIR)/lzpack.py
	$(OBJCOPY) -O binary -j .ovlw $< $(OBJ_DIR)/ovlw.bin
	$(PYTHON) $(TOOLS_DIR)/lzpack.py $(OBJ_DIR)/ovlw.bin $@

$(PRG): $(BIN) $(TOOLS_DIR)/make_prg.py
	$(PYTHON) $(TOOLS_DIR)/make_prg.py $< $@

$(addprefix $(DATA_DIR)/,$(PACK_FILES)): $(GENERATED)

$(DISK): $(PRG) $(DISK_FILES) $(TOOLS_DIR)/make_disk.py
	$(PYTHON) $(TOOLS_DIR)/make_disk.py $@ $(PRG) $(DISK_FILES)

check: $(PRG)
	$(PYTHON) $(TOOLS_DIR)/make_prg.py --check $(PRG)

clean:
	rm -rf $(BUILD_DIR)

# Test build: Pit driven by a script, compared with the NES (tools/pit_test.py runs this).
test: $(GENERATED)
	@mkdir -p $(BUILD_DIR)/test
	$(AS) $(ASFLAGS) -I $(BUILD_DIR)/test --defsym TEST=1 -al=$(BUILD_DIR)/test/t.lst -o $(BUILD_DIR)/test/t.o $(SRC_DIR)/main.s
	$(LD) $(LDFLAGS) -o $(BUILD_DIR)/test/t.elf $(BUILD_DIR)/test/t.o
	$(PYTHON) $(TOOLS_DIR)/check_reach.py --nm $(NM) --listing $(BUILD_DIR)/test/t.lst $(BUILD_DIR)/test/t.elf $(SOURCES) > /dev/null
	$(OBJCOPY) -O binary $(BUILD_DIR)/test/t.elf $(BUILD_DIR)/test/t.bin
	$(PYTHON) $(TOOLS_DIR)/make_prg.py $(BUILD_DIR)/test/t.bin $(BUILD_DIR)/test/TEST.PRG
