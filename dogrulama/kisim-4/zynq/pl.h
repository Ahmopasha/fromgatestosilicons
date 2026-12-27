/* ders15 ve ders16'nın derlenebilmesi için, Vitis'in PL'deki IP'lerden üreteceği sabitler.
   Adresler, genişlikler ve kesme bağlantısı derslerin system.tcl dosyalarındandır. */
#define XPAR_AXI_CDMA_0_DEVICE_ID 0
#define XPAR_FABRIC_AXICDMA_0_VEC_ID 61
#define XPAR_XAXICDMA_NUM_INSTANCES 1
#define XPAR_AXICDMA_0_DEVICE_ID 0
#define XPAR_AXICDMA_0_BASEADDR 0x7E200000
#define XPAR_AXICDMA_0_INCLUDE_DRE 0
#define XPAR_AXICDMA_0_USE_DATAMOVER_LITE 0
#define XPAR_AXICDMA_0_M_AXI_DATA_WIDTH 32
#define XPAR_AXICDMA_0_M_AXI_MAX_BURST_LEN 64
#define XPAR_AXICDMA_0_ADDR_WIDTH 32
#define XAXICDMA_MAX_TRANSFER_LEN 0x7FFFFF
#define XPAR_AXI_FIFO_0_DEVICE_ID 0
#define XPAR_FABRIC_LLFIFO_0_VEC_ID 61
#define XPAR_XLLFIFO_NUM_INSTANCES 1
#define XPAR_AXI_FIFO_MM_S_1_DEVICE_ID 0
#define XPAR_AXI_FIFO_MM_S_1_BASEADDR 0x43C00000
#define XPAR_AXI_FIFO_MM_S_1_AXI4_BASEADDR 0
#define XPAR_AXI_FIFO_MM_S_1_DATA_INTERFACE_TYPE 0

/* PL_MODELI tanımlıysa, bu dosyayla derlenen kodun Xil_In/Xil_Out erişimleri pl_modeli.c'ye gider. */
#ifdef PL_MODELI
#include "xil_io.h"
u32 pl_oku32(UINTPTR a);
void pl_yaz32(UINTPTR a, u32 d);
u8 pl_oku8(UINTPTR a);
void pl_yaz8(UINTPTR a, u8 d);
#define Xil_In32 pl_oku32
#define Xil_Out32 pl_yaz32
#define Xil_In8 pl_oku8
#define Xil_Out8 pl_yaz8
#endif
