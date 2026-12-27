# Aynı netlist ve SPEF üzerinde STA'yı iki kez çalıştırır: saat ideal, saat yayılmış (Bölüm 106.6).
# Kullanım (OpenLane imajının içinde): KOSU=<çalıştırma klasörü> TASARIM=<ad> SDC=<kısıtlar> sta -exit sta_saat.tcl
set L /pdk/sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__
set f $::env(KOSU)/results/final
define_corners Slowest Typical Fastest
foreach {kose lib} {Slowest ss_100C_1v60 Typical tt_025C_1v80 Fastest ff_n40C_1v95} { read_liberty -corner $kose $L$lib.lib }
read_verilog $f/verilog/gl/$::env(TASARIM).nl.v
link_design $::env(TASARIM)
read_sdc $::env(SDC)
foreach kose [sta::corners] { read_spef -corner [$kose name] $f/spef/multicorner/$::env(TASARIM).nom.spef }
foreach durum {ideal yayılmış} {
  if {$durum eq "ideal"} { unset_propagated_clock [all_clocks] } else { set_propagated_clock [all_clocks] }
  foreach kose [sta::corners] {
    puts [format "saat %-9s %-8s setup payı %6.3f ns, hold payı %6.3f ns" $durum [$kose name] \
      [sta::format_time [sta::worst_slack_corner $kose max] 4] [sta::format_time [sta::worst_slack_corner $kose min] 4]]
  }
}
