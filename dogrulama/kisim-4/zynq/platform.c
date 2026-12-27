/* Vitis'in kendiliğinden ürettiği dosyaların QEMU için yazılmış en küçük karşılığı. */
#include "platform.h"
#include "xdmaps.h"
#include "xil_printf.h"
#include "xparameters.h"

/* Vitis bu tabloyu .xsa'dan üretir (xdmaps_g.c); yanlış sırada başlatma kitapta anlatılıyor. */
XDmaPs_Config XDmaPs_ConfigTable[] = {
    {XPAR_XDMAPS_0_DEVICE_ID, XPAR_XDMAPS_0_BASEADDR},
    {XPAR_XDMAPS_1_DEVICE_ID, XPAR_XDMAPS_1_BASEADDR}};

void init_platform(void)
{
    xil_printf("init_platform\r\n");
}

void cleanup_platform(void) { xil_printf("cleanup_platform (programin sonu)\r\n"); }

/* main döndüğünde QEMU'yu kapat (ARM semihosting, SYS_EXIT). */
void _exit(int kod)
{
    xil_printf("main dondu: %d\r\n", kod);
    register int r0 __asm__("r0") = 0x18;
    register int r1 __asm__("r1") = 0x20026;
    __asm__ volatile("svc 0x123456" : : "r"(r0), "r"(r1));
    for (;;) { }
}

/* main'den önce, C kitaplığı çağırır: UART1'in alıcı ve vericisini açar. Kartta bunu ps7_init yapar. */
void _init(void) { *(volatile unsigned *)0xE0001000 = 0x14; }
void _fini(void) { }
