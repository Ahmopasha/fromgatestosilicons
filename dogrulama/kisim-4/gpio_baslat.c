/* XGpio_Initialize'ın iki akıştaki kimliği: klasik akışta DEVICE_ID, SDT akışında taban adresi (Bölüm 79). */
#include <stdio.h>
#include "xgpio.h"
u32 mock_regs[64], mock_switches, mock_leds;
int trace_on = 1;
#ifndef SDT
XGpio_Config XGpio_ConfigTable[] = {{0, 0x41200000u, 0, 1}};
#define KIMLIK 0
#else
XGpio_Config XGpio_ConfigTable[2] = {{.Name = "gpio", .BaseAddress = 0x41200000u, .IsDual = 1}};
#define KIMLIK 0x41200000u
#endif
int main(void)
{
    XGpio g;
    int durum = XGpio_Initialize(&g, KIMLIK);
    printf("XGpio_Initialize(&g, 0x%X) = %d, taban 0x%08lX, cift kanal %d\n",
           (unsigned)KIMLIK, durum, (unsigned long)g.BaseAddress, (int)g.IsDual);
    return 0;
}
