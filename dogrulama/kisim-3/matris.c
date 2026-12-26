/* Bölüm 69.2'deki iki döngü sırası. Kullanım: matris <n> <ijk|ikj> ; süreyi ve sonucun özetini yazar. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

int main(int argc, char **argv) {
  if (argc != 3) return 1;
  int n = atoi(argv[1]), m = n, p = n;
  double (*A)[p] = malloc(sizeof(double[n][p])), (*B)[m] = malloc(sizeof(double[p][m])), (*C)[m] = calloc(n, sizeof(double[m]));
  for (int i = 0; i < n; i++) for (int j = 0; j < n; j++) { A[i][j] = rand() / 7.0; B[i][j] = rand() / 3.0; }
  struct timespec a, b;
  clock_gettime(CLOCK_MONOTONIC, &a);
  if (!strcmp(argv[2], "ijk")) {
    for (int i = 0; i < n; i++)
      for (int j = 0; j < m; j++)
        for (int k = 0; k < p; k++)
          C[i][j] = C[i][j] + A[i][k] * B[k][j];
  } else {
    for (int i = 0; i < n; i++)
      for (int k = 0; k < p; k++)
        for (int j = 0; j < m; j++)
          C[i][j] = C[i][j] + A[i][k] * B[k][j];
  }
  clock_gettime(CLOCK_MONOTONIC, &b);
  unsigned long long h = 0, x;
  for (int i = 0; i < n * m; i++) { memcpy(&x, &C[0][i], 8); h = h * 1000003 + x; }
  printf("%s n=%d: %.2f s, sonucun özeti %016llx\n", argv[2], n, (b.tv_sec - a.tv_sec) + (b.tv_nsec - a.tv_nsec) / 1e9, h);
}
