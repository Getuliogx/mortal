#include <kernel.h>
#include <loadfile.h>
#include <sifrpc.h>
#include <string.h>

#include "ds34usb_client.h"

#define DS34USB_BIND_RPC_ID 0x18E3878E
#define DS34USB_GET_STATUS  2
#define DS34USB_GET_DATA    7
#define DS34USB_REPORT_SIZE 18
#define DS34USB_BIND_TRIES  100
#define DS34USB_BIND_DELAY  1000

extern u8 iop_usbd_irx[];
extern int size_iop_usbd_irx;
extern u8 iop_ds34usb_irx[];
extern int size_iop_ds34usb_irx;

static SifRpcClientData_t ds34usb_rpc;
static u8 ds34usb_rpc_buffer[64] __attribute__((aligned(64)));
static int ds34usb_rpc_ready;

static int loadIopModule(const u8 *module, int size)
{
    int module_result = 0;
    int module_id;

    if (module == NULL || size <= 0)
        return 0;

    module_id = SifExecModuleBuffer((void *)module, size, 0, NULL, &module_result);
    return (module_id >= 0 && module_result == 0);
}

static int bindDs34UsbRpc(void)
{
    int attempt;

    ds34usb_rpc.server = NULL;

    for (attempt = 0; attempt < DS34USB_BIND_TRIES; attempt++) {
        if (SifBindRpc(&ds34usb_rpc, DS34USB_BIND_RPC_ID, 0) >= 0 && ds34usb_rpc.server != NULL) {
            ds34usb_rpc_ready = 1;
            return 1;
        }

        DelayThread(DS34USB_BIND_DELAY);
    }

    ds34usb_rpc_ready = 0;
    return 0;
}

int gsmDs34UsbStart(void)
{
    if (ds34usb_rpc_ready)
        return 1;

    /* OPL uses the PS2SDK mini USB stack before registering its DS3 driver. */
    if (!loadIopModule(iop_usbd_irx, size_iop_usbd_irx))
        return 0;

    /* Let USBD finish registering before the controller driver is started. */
    DelayThread(10000);

    /* No arguments enables both USB controller slots, matching OPL's driver. */
    if (!loadIopModule(iop_ds34usb_irx, size_iop_ds34usb_irx))
        return 0;

    return bindDs34UsbRpc();
}

int gsmDs34UsbGetStatus(int port)
{
    if (!ds34usb_rpc_ready || port < 0 || port > 1)
        return 0;

    ds34usb_rpc_buffer[0] = (u8)port;

    if (SifCallRpc(&ds34usb_rpc, DS34USB_GET_STATUS, 0,
                   ds34usb_rpc_buffer, 1,
                   ds34usb_rpc_buffer, 1, NULL, NULL) == 0)
        return ds34usb_rpc_buffer[0];

    return 0;
}

int gsmDs34UsbGetData(int port, u8 *data)
{
    if (!ds34usb_rpc_ready || data == NULL || port < 0 || port > 1)
        return 0;

    ds34usb_rpc_buffer[0] = (u8)port;

    if (SifCallRpc(&ds34usb_rpc, DS34USB_GET_DATA, 0,
                   ds34usb_rpc_buffer, 1,
                   ds34usb_rpc_buffer, DS34USB_REPORT_SIZE, NULL, NULL) != 0)
        return 0;

    memcpy(data, ds34usb_rpc_buffer, DS34USB_REPORT_SIZE);
    return 1;
}
