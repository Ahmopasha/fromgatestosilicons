/* Derleyicinin ürettiği koda bakılan küçük örnekler (Bölüm 81, 85, 88). */
#ifdef YAZ
#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
int main(void)
{
    init_platform();
    YAZ("sayi: %d\r\n", 42);
    cleanup_platform();
    return 0;
}
#elif defined(YERLESIM)
unsigned char Dst_OCM[32768] __attribute__((section(".mba_ocm_section")));
unsigned char Dst_BRAM[32768] __attribute__((section(".mba_bram_section")));
int main(void) { return 0; }
#else
#include "xil_io.h"
void kitaptaki(void)
{
    while (1) { unsigned char v = Xil_In8(0x43C00000); Xil_Out8(0x43C00004, v); }
}
void volatile_yok(void)
{
    while (1) { unsigned char v = *(unsigned char *)0x43C00000; *(unsigned char *)0x43C00004 = v; }
}
int volatile_yok_bekleme(void)
{
    while (*(unsigned char *)0x43C00000 == 0) { }
    return 1;
}
#endif
