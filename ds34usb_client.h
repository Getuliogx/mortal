#ifndef GSM_DS34USB_CLIENT_H
#define GSM_DS34USB_CLIENT_H

#include <tamtypes.h>

#define GSM_DS34USB_STATE_RUNNING 0x08

/* Loads OPL's USB core and DS34USB IOP driver, then binds its RPC service. */
int gsmDs34UsbStart(void);

/* Returns the OPL DS34USB state for a USB controller slot (0 or 1). */
int gsmDs34UsbGetStatus(int port);

/* Copies the OPL 18-byte DS2-compatible controller report. */
int gsmDs34UsbGetData(int port, u8 *data);

#endif
