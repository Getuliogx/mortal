# DS34USB IOP driver

This directory contains the DS3/DS4 USB controller driver copied from
`modules/ds34usb/iop` in the supplied Open PS2 Loader source tree. The OPL
module is built as an IRX and embedded in the GSM ELF so the selector can
initialize the same USB controller protocol after its IOP reset.

The driver is loaded after the PS2SDK `usbd_mini.irx` USB core. It retains the
upstream RPC interface ID and the 18-byte controller report format expected by
the OPL DS34USB EE client. Its upstream license is included as
`../LICENSE-OPL`.
