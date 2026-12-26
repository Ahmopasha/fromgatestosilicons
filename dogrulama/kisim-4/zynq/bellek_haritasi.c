/* Vitis'in memory_tests için ürettiği memory_config_g.c'nin karşılığı (QEMU'nun Zynq belleği). */
#include "memory_config.h"
struct memory_range_s memory_ranges[] = {
    {"ps7_ddr_0_S_AXI_BASEADDR", "ps7_ddr_0", 0x00100000, 0x1FF00000},
    {"ps7_ram_1_S_AXI_BASEADDR", "ps7_ram_1", 0xFFFF0000, 0x0000FE00}};
int n_memory_ranges = 2;
