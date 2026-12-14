/*
 * Extra linker script for GSM. It is passed with a second -T option, which ld
 * ACCUMULATES with the PS2SDK's own linkfile (ee/startup/linkfile), so the
 * resident GSM engine gets its fixed address (0x80000) while everything else
 * (crt0, TLS, ctors, ...) comes from the current SDK script.
 */
SECTIONS {

	.gsm_engine 0x00080000: {
		*(.gsm_engine)
		*(.gsm_engine.*)
		QUAD(0)
	}

	PROVIDE(_egsm_engine = .);
	PROVIDE(egsm_engine = .);

}
