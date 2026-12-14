.SILENT:

PACKAGE = GSM
EE_BIN = $(PACKAGE).ELF
EE_OBJS := gsm_engine.o gsm_api.o elf.o loader.o
EE_OBJS += iomanx.o filexio.o ps2fs.o fakehost.o
EE_OBJS += timer.o pad.o ds34usb_client.o iop_usbd.o iop_ds34usb.o
	
# Newer PS2SDK (newlib port) refuses fio/fileXio headers unless the code declares it knows the risks.
EE_INCS += -DNEWLIB_PORT_AWARE
EE_INCS +=  -I$(PS2SDK)/ee/include -I$(PS2SDK)/common/include -I$(PS2SDK)/ports/include -I$(GSKIT)/include -I$(GSKIT)/ee/dma/include -I$(GSKIT)/ee/gs/include -I$(GSKIT)/ee/toolkit/include

# Order matters for static libs: users first, their dependencies (gskit -> dmakit -> libc/kernel) after.
EE_LIBS = -lmc -lpad -lfileXio -lpatches -ldebug -L$(GSKIT)/lib -lgskit -ldmakit -lm -lc -lkernel

# No -nostartfiles: the current toolchain links crt0 automatically and the libc needs its init code.
EE_LDFLAGS =  -Tgsm_engine.ld -L$(PS2SDK)/ee/lib -L$(PS2SDK)/sbv/lib -s

#EE_LDFLAGS += -Xlinker -Map -Xlinker 'uncompressed $(PACKAGE).map'

# Current PS2DEV toolchains no longer ship the old 'ee-' aliases (ee-strip, ee-objdump,
# ee-addr2line); the same tools are named mips64r5900el-ps2-elf-*.
EE_TOOL_PREFIX ?= mips64r5900el-ps2-elf-
EE_STRIP ?= $(EE_TOOL_PREFIX)strip
EE_OBJDUMP ?= $(EE_TOOL_PREFIX)objdump
EE_ADDR2LINE ?= $(EE_TOOL_PREFIX)addr2line
PS2_PACKER ?= $(or $(shell command -v ps2-packer 2>/dev/null),$(PS2DEV)/bin/ps2-packer)

# bin2s is no longer shipped with the PS2SDK. Embed binaries with the assembler's
# .incbin instead: $(1)=input file, $(2)=symbol name, $(3)=output .s file.
# Produces the same symbols bin2s did: <symbol> (data) and size_<symbol> (int).
define embed_bin
	printf '.section .data\n.balign 64\n.globl $(2)\n$(2):\n.incbin "$(1)"\n.balign 16\n.globl size_$(2)\nsize_$(2):\n.word %s\n' "`wc -c < '$(1)' | tr -d ' '`" > $(3)
endef

all: $(EE_BIN)
	 rm -f 'uncompressed $(PACKAGE).ELF'
	 mv $(PACKAGE).ELF 'uncompressed $(PACKAGE).ELF'
	 $(EE_STRIP) 'uncompressed $(PACKAGE).ELF'
	 $(PS2_PACKER) 'uncompressed $(PACKAGE).ELF' $(PACKAGE).ELF > /dev/null

dump:
	$(EE_OBJDUMP) -D 'uncompressed $(PACKAGE).ELF' > $(PACKAGE).dump
	ps2client netdump

test:
	ps2client -h $(PS2_IP) reset
	ps2client -h $(PS2_IP) execee host:'uncompressed $(PACKAGE).ELF'

run:
	ps2client -h $(PS2_IP) reset
	ps2client -h $(PS2_IP) execee host:$(PACKAGE).ELF

line:
	$(EE_ADDR2LINE) -e 'uncompressed $(PACKAGE).ELF' $(ADDR)

reset:
	ps2client -h $(PS2_IP) reset

clean:
	rm -f *.ELF *.o *.a *.s *.i *.map
	$(MAKE) -C loader clean
	$(MAKE) -C modules/ds34usb/iop clean

rebuild:clean all

release:rebuild
	rm -f 'uncompressed $(PACKAGE).ELF' *.o *.a *.s *.i *.map
	$(MAKE) -C loader clean
	$(MAKE) -C modules/ds34usb/iop clean

iomanx.s: $(PS2SDK)/iop/irx/iomanX.irx
	$(call embed_bin,$<,iomanx_irx,$@)

filexio.s: $(PS2SDK)/iop/irx/fileXio.irx
	$(call embed_bin,$<,filexio_irx,$@)

ps2fs.s: $(PS2SDK)/iop/irx/ps2fs.irx
	$(call embed_bin,$<,ps2fs_irx,$@)

fakehost.s: $(PS2SDK)/iop/irx/fakehost.irx
	$(call embed_bin,$<,fakehost_irx,$@)

loader/loader.elf: loader/loader.c loader/Makefile
	$(MAKE) -C loader

loader.s: loader/loader.elf
	$(call embed_bin,$<,loader_elf,$@)


# OPL's DS3/DS4 USB controller driver is bundled into GSM. The USB core is
# supplied by PS2SDK; the controller IRX is built from the matching OPL source.
iop_usbd.s: $(PS2SDK)/iop/irx/usbd_mini.irx
	$(call embed_bin,$<,iop_usbd_irx,$@)

iop_ds34usb.s: modules/ds34usb/iop/ds34usb.irx
	$(call embed_bin,$<,iop_ds34usb_irx,$@)

DS34USB_IOP_SRCS = \
	modules/ds34usb/iop/ds34usb.c \
	modules/ds34usb/iop/ds34usb.h \
	modules/ds34usb/iop/imports.lst \
	modules/ds34usb/iop/irx_imports.h \
	modules/ds34usb/iop/smsutils.S \
	modules/ds34usb/iop/Makefile \
	modules/Rules.bin.make \
	include/ds34common.h

modules/ds34usb/iop/ds34usb.irx: $(DS34USB_IOP_SRCS)
	$(MAKE) -C modules/ds34usb/iop all

include $(PS2SDK)/samples/Makefile.pref
include $(PS2SDK)/samples/Makefile.eeglobal
