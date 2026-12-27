#!/usr/bin/env bash
# Hocanın I2C makrosunu Caravel'in user_project_wrapper'ına yerleştirir (Bölüm 110–112).
# Kullanım: caravel.sh <komut> <OpenLane klasörü> <iş klasörü> [...]
#   hazirla  … <proje> <caravel-test klonu>       projeyi kurar: şablon + I2C örneklemesi + GPIO ayarları
#   makro    … <proje> [DEĞİŞKEN=değer …]         i2c_master_top'u sertleştirir, sonuçları projeye kaydeder
#            BASE_SDC_FILE=dir::dis_gecikme.sdc verilirse makro, Caravel'in dış gecikmelerini bilerek üretilir
#   kopyala  … <proje> <kaynak proje>             makronun sonuçlarını başka bir projeden alır
#   sarmala  … <proje> <şablon|hoca> [D=d …]      user_project_wrapper akışı
#            şablon: caravel_user_project'in ayarları (1. yöntem); hoca: caravel-test'teki ayarlar (3. yöntem)
#   onkur    … - <mpw_precheck klonu>             ön denetim aracını kurar (imaj ve onun istediği PDK sürümü, ~4 GB)
#   denetle  … <proje> [denetim …]                mpw_precheck; ad verilmezse bütün denetimler
# Önce ../openlane_kur.sh r23c ile Caravel'in sabitlediği OpenLane kurulmalıdır.
set -euo pipefail; [ $# -ge 4 ] || { sed -n 2,12p "$0"; exit 1; }
B=$(dirname "$(realpath "$0")") IS_=$1; export OLKLASOR=$(realpath "$2") ISKLASOR=$(realpath -m "$3"); P=$4; shift 4
K=$ISKLASOR/caravel/$P; mkdir -p "$ISKLASOR/gunluk"
# JSON yapılandırmaya DEĞİŞKEN=değer ekler, OpenLane'i çalıştırır
akis() { local d=$1 kaynak=$2; shift 2
  python3 - "$kaynak" "$K/openlane/$d/ek.json" "$@" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
for e in sys.argv[3:]:
    ad, _, deger = e.partition("=")
    a[ad] = deger
json.dump(a, open(sys.argv[2], "w"), indent=2)
PY
  L=$ISKLASOR/gunluk/caravel-$P-$d.log
  "$B/../kap.sh" r23c "./flow.tcl -design /is/caravel/$P/openlane/$d -config_file /is/caravel/$P/openlane/$d/ek.json \
    -save_path /is/caravel/$P -save -tag son -overwrite -ignore_mismatches" < /dev/null 2>&1 |
    sed -u 's/\x1b\[[0-9;]*m//g;s/\x1b(B//g' > "$L" || true
  echo "$P $d: $(grep -E 'SUCCESS|ERROR' "$L" | tail -1 | cut -c1-160)"; }
case $IS_ in
hazirla)
  [ ! -e "$K" ] || { echo "$K zaten var" >&2; exit 1; }
  mkdir -p "$K"; tar -C "$1" --exclude=.git --exclude='*user_proj_example*' --exclude=./gds --exclude=./def --exclude=./mag \
    --exclude=./maglef --exclude=./spef --exclude=./signoff --exclude=./spi --exclude=./lib --exclude=./lef --exclude=./sdc -cf - . | tar -C "$K" -xf -
  python3 -I - "$K" "$B/i2c_ornekleme.v" <<'PY'
import pathlib, re, sys
k = pathlib.Path(sys.argv[1]); parca = open(sys.argv[2]).read()
f = k / "verilog/rtl/user_project_wrapper.v"; s = f.read_text()
s, n = re.subn(r"user_proj_example mprj \(.*?\n\);\n", lambda _: parca, s, flags=re.S); assert n == 1
f.write_text(s)
f = k / "verilog/rtl/user_defines.v"; s = f.read_text()
for i in range(5, 38):
    m = {8: "USER_STD_BIDIRECTIONAL", 9: "USER_STD_BIDIRECTIONAL"}.get(i, "MGMT_STD_INPUT_NOPULL")
    s, n = re.subn(rf"(`define USER_CONFIG_GPIO_{i}_INIT\s+)`\w+", rf"\1`GPIO_MODE_{m}", s); assert n == 1, i
f.write_text(s)
f = k / "lvs/user_project_wrapper/lvs_config.json"
f.write_text(f.read_text().replace("user_proj_example", "i2c_master_top"))
# Makro için dış gecikmeli kısıt dosyası: sarmalayıcınınkinden, port adları çevrilerek (Bölüm 112.5)
s = (k / "openlane/user_project_wrapper/base_user_project_wrapper.sdc").read_text()
ad = {"wbs_stb_i": "wb_stb_i", "wbs_cyc_i": "wb_cyc_i", "wbs_we_i": "wb_we_i", "wbs_ack_o": "wb_ack_o",
      "wbs_adr_i[*]": "wb_adr_i[*]", "wbs_dat_i[*]": "wb_dat_i[*]", "wbs_dat_o[*]": "wb_dat_o[*]",
      "user_irq[*]": "wb_inta_o", "la_data_in[*]": "arst_i", "wb_rst_i": "wb_rst_i"}
yok = ("wbs_sel_i[*]", "la_oenb[*]", "la_data_out[*]", "io_in[*]", "io_out[*]", "io_oeb[*]")
s = re.sub(r"\nif \{ \$::env\(IO_SYNC\) \} \{.*?\n\}", "", s, flags=re.S)   # GPIO'ya ait bölüm makroda yok
satir = [z for z in s.splitlines() if not any("{" + y + "}" in z for y in yok)]
s = re.sub(r"get_ports \{(.*?)\}", lambda m: "get_ports {" + ad[m[1]] + "}", "\n".join(satir))
(k / "openlane/i2c_master_top/dis_gecikme.sdc").write_text(s + "\n")
(k / "README.md").write_text("# I2C denetleyicisi\n\nWishbone arayuzlu I2C master, Caravel kullanici alaninda.\n")
PY
  ;;
makro) akis i2c_master_top "$K/openlane/i2c_master_top/config.json" "$@" ;;
kopyala)
  for d in gds lef lib spef sdf sdc def mag maglef spi verilog/gl; do
    (cd "$ISKLASOR/caravel/$1" && find "$d" -name 'i2c_master_top*') ; done | tar -C "$ISKLASOR/caravel/$1" -cf - -T - | tar -C "$K" -xf - ;;
sarmala)
  S=$1; shift; W=$K/openlane/user_project_wrapper
  if [ "$S" = şablon ]; then   # hocanın dosyası, eniyileme bayrakları şablondaki değerlerine çevrilerek
    python3 -I - "$W/config.json" "$W/sablon.json" <<'PY'
import json, sys
a = json.load(open(sys.argv[1]))
a.update(SYNTH_ELABORATE_ONLY=1, PL_RESIZER_DESIGN_OPTIMIZATIONS=0, PL_RESIZER_TIMING_OPTIMIZATIONS=0,
         GLB_RESIZER_DESIGN_OPTIMIZATIONS=0, GLB_RESIZER_TIMING_OPTIMIZATIONS=0, PL_RESIZER_BUFFER_INPUT_PORTS=0,
         FP_PDN_ENABLE_RAILS=0, GRT_REPAIR_ANTENNAS=0, RUN_FILL_INSERTION=0, RUN_TAP_DECAP_INSERTION=0, RUN_CTS=0)
json.dump(a, open(sys.argv[2], "w"), indent=2)
PY
    akis user_project_wrapper "$W/sablon.json" "$@"
  else akis user_project_wrapper "$W/config.json" SYNTH_DEFINES=STANDART_HUCRE "$@"; fi ;;
onkur)
  python3 "$B/../imaj_indir.py" efabless/mpw_precheck latest "$OLKLASOR/precheck"
  # PDK sürümü: caravel_user_project Makefile'ındaki OPEN_PDKS_COMMIT_LVS
  mkdir -p "$OLKLASOR/precheck/pdk"
  for p in common sky130_fd_sc_hd sky130_fd_io sky130_fd_pr; do
    curl -sSL --fail --retry 3 "https://github.com/efabless/volare/releases/download/sky130-6d4d11780c40b20ee63cc98e645307a9bf2b2ab8/$p.tar.zst" |
      tar --zstd --no-same-owner -xf - -C "$OLKLASOR/precheck/pdk"; done
  cp -r "$1" "$OLKLASOR/precheck/opt/mpw_precheck" ;;
denetle)
  R=$OLKLASOR/precheck; mkdir -p "$R/is"; L=$ISKLASOR/gunluk/caravel-$P-precheck.log
  # Araç, Docker dışında çalıştığını görünce sorumluluk uyarısı verip "continue" yazılmasını ister
  unshare -m -p -f bash -c 'R=$1 I=$2 P=$3; shift 3
    mount --bind /dev "$R/dev"; mount -t proc proc "$R/proc"; mount --bind "$I" "$R/is"
    echo continue | chroot "$R" /usr/bin/env -i HOME=/root TERM=xterm LANG=C.UTF-8 GOLDEN_CARAVEL=/opt/caravel PRECHECKER_ROOT=/opt/ \
      PDK_ROOT=/pdk PDK=sky130A PDKPATH=/pdk/sky130A PDK_PATH=/pdk/sky130A INPUT_DIRECTORY=/is/caravel/$P UPRJ_ROOT=/is/caravel/$P \
      LD_LIBRARY_PATH=/usr/local/lib:/build/lib:/build/lib/Linux-x86_64 PATH=/build/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin \
      bash -c "cd /opt/mpw_precheck; python3 mpw_precheck.py --input_directory /is/caravel/$P --pdk_path /pdk/sky130A -o /is/caravel/$P/precheck_results/son $*"' \
    _ "$R" "$ISKLASOR" "$P" "$@" 2>&1 | sed -u 's/\x1b\[[0-9;]*m//g' > "$L" || true
  grep -E "PASSED|FAILED|SUCCESS|FAILURE" "$L" | sed 's/.*{{/{{/' ;;
*) sed -n 2,12p "$0"; exit 1 ;;
esac
