#!/usr/bin/env bash
# OpenLane imajının içinde bir komut çalıştırır (Docker yerine chroot; root yetkisi ister).
# Kullanım: OLKLASOR=<klasör> ISKLASOR=<tasarımlar> kap.sh <r22|r23|r24> '<komut>'
# ISKLASOR imajın içinde /is olarak görünür.
R=$(realpath "$OLKLASOR")/$1 I=$(realpath "$ISKLASOR"); shift
mkdir -p "$R/is"
exec unshare -m -p -f bash -c 'R=$1 I=$2; shift 2
  mount --bind /dev "$R/dev"; mount -t proc proc "$R/proc"; mount --bind "$I" "$R/is"
  exec chroot "$R" /usr/bin/env -i HOME=/root TERM=xterm LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 \
    PATH=/openlane:/openlane/scripts:/build/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    LD_LIBRARY_PATH=/build/lib:/build/lib/Linux-x86_64: OPENLANE_ROOT=/openlane \
    OPENROAD=/build/ OPENROAD_BIN=openroad PDK_ROOT=/pdk PDK=sky130A \
    bash -c "cd /openlane; $*"' _ "$R" "$I" "$@"
