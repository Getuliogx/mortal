.SILENT:

PACKAGE = GSM
EE_BIN = $(PACKAGE).ELF
EE_OBJS := gsm_engine.o gsm_api.o elf.o loader.o
EE_OBJS += iomanx.o filexio.o ps2fs.o fakehost.o
EE_OBJS += timer.o pad.o ds34usb_client.o iop_usbd.o iop_ds34usb.o
	
# Newer PS2SDK (newlib port) refuses fio/fileXio headers unless the code declares it knows the risks.
EE_INCS += -DNEWLIB_PORT_AWARE
EE_INCS +=  -I$(PS2SDK)/ee/include -I$(PS2SDK)/common/include -I$(PS2SDK)/ports/include -I$(GSKIT)/include -I$(GSKIT)/ee/dma/include -I$(GSKIT)/ee/gs/include -I$(GSKIT)/ee/toolkit/include

EE_LIBS = -lmc -lpad -lfileXio -lpatches -ldebug -lc -lkernel -L$(GSKIT)/lib -lgskit -ldmakit

EE_LDFLAGS =  -nostartfiles -Tlinkfile -L$(PS2SDK)/ee/lib -L$(PS2SDK)/sbv/lib -s

#EE_LDFLAGS += -Xlinker -Map -Xlinker 'uncompressed $(PACKAGE).map'

all: $(EE_BIN)
	 rm -f 'uncompressed $(PACKAGE).ELF'
	 mv $(PACKAGE).ELF 'uncompressed $(PACKAGE).ELF'
	 ee-strip 'uncompressed $(PACKAGE).ELF'
	 ps2-packer 'uncompressed $(PACKAGE).ELF' $(PACKAGE).ELF > /dev/null

dump:
	ee-objdump -D 'uncompressed $(PACKAGE).ELF' > $(PACKAGE).dump
	ps2client netdump

test:
	ps2client -h $(PS2_IP) reset
	ps2client -h $(PS2_IP) execee host:'uncompressed $(PACKAGE).ELF'

run:
	ps2client -h $(PS2_IP) reset
	ps2client -h $(PS2_IP) execee host:$(PACKAGE).ELF

line:
	ee-addr2line -e 'uncompressed $(PACKAGE).ELF' $(ADDR)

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

iomanx.s:
	bin2s $(PS2SDK)/iop/irx/iomanX.irx iomanx.s iomanx_irx
        
filexio.s:
	bin2s $(PS2SDK)/iop/irx/fileXio.irx filexio.s filexio_irx
            
ps2fs.s:
	bin2s $(PS2SDK)/iop/irx/ps2fs.irx ps2fs.s ps2fs_irx

fakehost.s:
	bin2s $(PS2SDK)/iop/irx/fakehost.irx fakehost.s fakehost_irx
	
loader.s:
	$(MAKE) -C loader
	bin2s loader/loader.elf loader.s loader_elf


# OPL's DS3/DS4 USB controller driver is bundled into GSM. The USB core is
# supplied by PS2SDK; the controller IRX is built from the matching OPL source.
iop_usbd.s: $(PS2SDK)/iop/irx/usbd_mini.irx
	bin2s $< $@ iop_usbd_irx

iop_ds34usb.s: modules/ds34usb/iop/ds34usb.irx
	bin2s $< $@ iop_ds34usb_irx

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
