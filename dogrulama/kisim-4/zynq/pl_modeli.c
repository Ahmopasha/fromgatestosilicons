/* PL'deki iki IP'nin yazılım modeli: AXI CDMA (ders15) ve AXI4-Stream FIFO (ders16).
 *
 * QEMU'nun Zynq modelinde PL yoktur. Sürücü ve program IP'ye yalnızca Xil_In32/Xil_Out32 ile erişir; pl.h bu erişimleri
 * buraya yönlendirir. Yazmaçların adresi ve bitleri sürücülerin xaxicdma_hw.h ve xllfifo_hw.h dosyalarındandır, davranışları
 * AMD'nin PG034 ve PG080 belgelerine göre yazıldı. Aktarım hemen bitmez: Cortex-A9'un özel zamanlayıcısı, bir çevrimde (10 ns)
 * bir word taşınacak kadar sayar; dolduğunda model veriyi kopyalar ve 61 numaralı PL kesmesini GIC'te bekler duruma getirir.
 * Kesmenin geri kalan yolu (GIC, sürücünün işleyicisi, programın geri çağırma fonksiyonu) gerçektir.
 */
#include "xparameters.h"
#include "xil_io.h"
#include "xil_printf.h"
#include "xscugic.h"

#define GIC_DAGITICI  XPAR_SCUGIC_0_DIST_BASEADDR
#define ZAMANLAYICI   0xF8F00600u      /* SCU özel zamanlayıcısı, 29 numaralı kesme */
#define PL_KESMESI    61
#ifndef ALIM_GECIKMESI
#define ALIM_GECIKMESI 0               /* FIFO'da gönderim bittikten kaç çevrim sonra alım tamamlanır */
#endif

static void (*olay)(void);

static void zaman_doldu(void *bos)
{
    void (*o)(void) = olay;
    (void)bos;
    Xil_Out32(ZAMANLAYICI + 0xC, 1);
    olay = 0;
    if (o) o();
}

static void sonra(u32 cevrim, void (*ne)(void))
{
    olay = ne;
    XScuGic_RegisterHandler(XPAR_SCUGIC_0_CPU_BASEADDR, 29, zaman_doldu, 0);
    Xil_Out32(GIC_DAGITICI + 0x100, 1u << 29);
    Xil_Out32(ZAMANLAYICI + 0x8, 0);
    Xil_Out32(ZAMANLAYICI + 0x0, cevrim);
    Xil_Out32(ZAMANLAYICI + 0x8, 5);   /* bir kez say, bitince kesme iste */
}

static void pl_kesmesi(void) { Xil_Out32(GIC_DAGITICI + 0x204, 1u << (PL_KESMESI - 32)); }

/* ---- AXI CDMA: basit kip, 32 bit ---- */
static u8 bram[0x8000];                /* işlemci 0x4000_0000'da, CDMA 0xC000_0000'da görür */
static u32 cr = 0x10002, sr = 2, kaynak, hedef, btt;

/* CDMA'nın gördüğü adresler, ders15/system.tcl'deki assign_bd_address satırlarındandır. 0 geçerli bir adrestir (alçak OCM). */
static int cdma_gorur(u32 a, u32 n, volatile u8 **yer)
{
    if (a < 0x20000000u && n <= 0x20000000u - a) { *yer = (u8 *)a; return 1; }
    if (a - 0xC0000000u < 0x8000u && n <= 0x8000u - (a - 0xC0000000u)) { *yer = bram + (a - 0xC0000000u); return 1; }
    return 0;
}

static void cdma_bitti(void)
{
    volatile u8 *k, *h;
    int gecerli = cdma_gorur(kaynak, btt, &k) && cdma_gorur(hedef, btt, &h);
    u32 i;
    if (gecerli) {
        for (i = 0; i < btt; i++) h[i] = k[i];
        sr |= 0x1000;                  /* IOC */
    } else {
        sr |= 0x4040;                  /* adres çözülemedi: DMADecErr ve Err_Irq */
    }
    sr |= 2;                           /* boşta */
    xil_printf("  [CDMA] 0x%08x -> 0x%08x, %d bayt%s\r\n", kaynak, hedef, btt, gecerli ? "" : ": adres hatasi");
    if (sr & cr & 0x7000) pl_kesmesi();
}

static u32 cdma_oku(u32 y)
{
    return y == 0x00 ? cr : y == 0x04 ? sr : y == 0x18 ? kaynak : y == 0x20 ? hedef : y == 0x28 ? btt : 0;
}

static void cdma_yaz(u32 y, u32 d)
{
    if (y == 0x00) {
        if (d & 4) { cr = 0x10002; sr = 2; } else cr = d;
    } else if (y == 0x04) sr &= ~(d & 0x7000);
    else if (y == 0x18) kaynak = d;
    else if (y == 0x20) hedef = d;
    else if (y == 0x28 && (sr & 2)) { btt = d & 0x7FFFFF; sr &= ~2u; sonra(btt / 4, cdma_bitti); }
}

/* ---- AXI4-Stream FIFO: AXI_STR_TXD, tasarımdaki gibi AXI_STR_RXD'ye bağlı ---- */
#define DERINLIK 512
static u32 isr = 0x01D00000, ier, giden[DERINLIK], gelen[DERINLIK], n_giden, n_gelen, okunan, uzunluk, n_paket;

static void fifo_kesmesi(void) { if (isr & ier) pl_kesmesi(); }

static void alim_bitti(void)
{
    n_gelen = n_giden; okunan = 0; n_paket = 1; n_giden = 0;
    isr |= 0x04000000;                 /* RC */
    xil_printf("  [FIFO] %d word'luk paket alindi\r\n", n_gelen);
    fifo_kesmesi();
}

static void gonderim_bitti(void)
{
    u32 i;
    if (uzunluk != n_giden * 4) isr |= 0x02000000;   /* TSE: uzunluk, yazılan veriyle uyuşmuyor */
    for (i = 0; i < n_giden; i++) gelen[i] = giden[i];
    isr |= 0x08000000;                 /* TC */
    if (ALIM_GECIKMESI) sonra(ALIM_GECIKMESI, alim_bitti); else alim_bitti();
    fifo_kesmesi();
}

static u32 fifo_oku(u32 y)
{
    switch (y) {
    case 0x00: return isr;
    case 0x04: return ier;
    case 0x0C: return DERINLIK - 4 - n_giden;
    case 0x1C: return n_gelen - okunan;
    case 0x20:
        if (okunan < n_gelen) return gelen[okunan++];
        isr |= 0x20000000; fifo_kesmesi(); return 0;       /* RPUE: boş FIFO'dan okuma */
    case 0x24:
        if (n_paket) { n_paket = 0; return n_gelen * 4; }
        isr |= 0x80000000; fifo_kesmesi(); return 0;       /* RPURE: uzunluk yokken okuma */
    }
    return 0;
}

static void fifo_yaz(u32 y, u32 d)
{
    switch (y) {
    case 0x00: isr &= ~d; break;
    case 0x04: ier = d; fifo_kesmesi(); break;
    case 0x08: if (d == 0xA5) { n_giden = 0; isr |= 0x01000000; } break;
    case 0x18: if (d == 0xA5) { n_gelen = okunan = n_paket = 0; isr |= 0x00800000; } break;
    case 0x28: if (d == 0xA5) { n_giden = n_gelen = okunan = n_paket = 0; isr |= 0x01800000; } break;
    case 0x10:
        if (n_giden < DERINLIK - 4) giden[n_giden++] = d;
        else { isr |= 0x10000000; fifo_kesmesi(); }        /* TPOE: dolu FIFO'ya yazma */
        break;
    case 0x14: uzunluk = d; sonra(d / 4, gonderim_bitti); break;
    }
}

/* ---- erişimlerin dağıtılması ---- */
u32 pl_oku32(UINTPTR a)
{
    if (a - 0x7E200000u < 0x10000u) return cdma_oku(a & 0xFFFF);
    if (a - 0x43C00000u < 0x10000u) return fifo_oku(a & 0xFFFF);
    return Xil_In32(a);
}

void pl_yaz32(UINTPTR a, u32 d)
{
    if (a - 0x7E200000u < 0x10000u) cdma_yaz(a & 0xFFFF, d);
    else if (a - 0x43C00000u < 0x10000u) fifo_yaz(a & 0xFFFF, d);
    else Xil_Out32(a, d);
}

u8 pl_oku8(UINTPTR a) { return a - 0x40000000u < 0x8000u ? bram[a - 0x40000000u] : Xil_In8(a); }

void pl_yaz8(UINTPTR a, u8 d)
{
    if (a - 0x40000000u < 0x8000u) bram[a - 0x40000000u] = d;
    else Xil_Out8(a, d);
}
