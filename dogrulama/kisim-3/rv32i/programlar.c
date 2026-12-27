/* İşlemcide ve bilgisayarda aynı sonucu vermesi beklenen küçük programlar. -DPROGRAM=<n> ile seçilir. */
#define N 64
static int a[N][N];
static unsigned tohum = 1;
static unsigned rastgele(void) { tohum = tohum * 1664525u + 1013904223u; return tohum >> 8; }

static int doldur(void) { for (int i = 0; i < N; i++) for (int j = 0; j < N; j++) a[i][j] = i * N + j; return 0; }
static int satir_satir(void) { int t = 0; for (int k = 0; k < 4; k++) for (int i = 0; i < N; i++) for (int j = 0; j < N; j++) t += a[i][j]; return t; }
static int sutun_sutun(void) { int t = 0; for (int k = 0; k < 4; k++) for (int j = 0; j < N; j++) for (int i = 0; i < N; i++) t += a[i][j]; return t; }

static void sirala(int *d, int n) {              /* hızlı sıralama */
  if (n < 2) return;
  int p = d[n / 2], i = 0, j = n - 1;
  while (i <= j) { while (d[i] < p) i++; while (d[j] > p) j--; if (i <= j) { int t = d[i]; d[i++] = d[j]; d[j--] = t; } }
  sirala(d, j + 1); sirala(d + i, n - i);
}
static int siralama(void) {
  int *d = &a[0][0], n = 1000; unsigned o = 0;
  for (int i = 0; i < n; i++) d[i] = (int)(rastgele() << 8) >> 4;
  sirala(d, n);
  for (int i = 0; i < n; i++) o = (o << 5 | o >> 27) ^ (unsigned)d[i];
  for (int i = 1; i < n; i++) if (d[i - 1] > d[i]) return -1;
  return (int)o;
}
static int crc(void) {                           /* bayt erişimi, kaydırma, dallanma */
  unsigned char *b = (unsigned char *)a; signed char s = 0; unsigned short h = 0; unsigned c = ~0u;
  for (int i = 0; i < 600; i++) b[i] = (unsigned char)rastgele();
  for (int i = 0; i < 600; i++) { c ^= b[i]; s += (signed char)b[i]; h ^= (unsigned short)(b[i] << (i & 7)); for (int k = 0; k < 8; k++) c = (c >> 1) ^ (0xEDB88320u & -(c & 1)); }
  return (int)(~c + (unsigned)(int)s + h);
}
static int bolme(void) {                         /* RV32I'de çarpma ve bölme yazılımla yapılır */
  unsigned t = 0; for (int i = 1; i < 60; i++) { int x = (int)rastgele() - 8000000, y = (int)(rastgele() % 999) - 500; if (!y) y = 7; t = t * 31 + (unsigned)(x / y) + (unsigned)(x % y); }
  return (int)t;
}
static int iki_dizi(void) {                      /* aralarında 8 kB olan iki dizi: küçük direct-mapped önbellekte aynı satıra düşerler */
  int *d = &a[0][0], t = 0; for (int i = 0; i < 4096; i++) d[i] = i;
  for (int k = 0; k < 4; k++) for (int i = 0; i < 1024; i++) t += d[i] ^ d[i + 2048]; return t;
}
int program(void) {
#if PROGRAM == 1
  doldur(); return satir_satir();
#elif PROGRAM == 2
  doldur(); return sutun_sutun();
#elif PROGRAM == 3
  return siralama();
#elif PROGRAM == 4
  return crc();
#elif PROGRAM == 5
  return bolme();
#else
  return iki_dizi();
#endif
}
#ifdef BILGISAYAR
#include <stdio.h>
int main(void) { printf("%d\n", program()); }
#else
__attribute__((naked, section(".text.init"))) void _start(void) { __asm__("li sp, 0xfff0; call program; ecall"); }
#endif
