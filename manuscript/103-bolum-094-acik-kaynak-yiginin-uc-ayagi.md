# Bölüm 94 — Açık kaynak yığının üç ayağı

## 94.1 RTL, EDA, PDK ◐

Bir çipi sıfırdan üretime hazır hale getirmek için üç bağımsız parçaya
ihtiyaç var ve 2020'ye kadar bunların üçü birden açık kaynak olarak mevcut
değildi:

| Ayak | Ne | Açık kaynak karşılığı |
|---|---|---|
| **RTL** | Tasarımın kendisi | OpenCores, RISC-V International, OpenHW Group |
| **EDA** | RTL'i layout'a çeviren araçlar | OpenLane (ve altındaki Yosys, OpenROAD, Magic…) |
| **PDK** | Fabrikanın süreç kuralları ve hücre kütüphanesi | SkyWater SKY130 |

Eksik olan ayak uzun süre PDK'ydı: araçlar bir şekilde bulunsa da,
üretilebilir bir sürecin kuralları ticari sırdı. Google'ın SkyWater ile
birlikte SKY130'u açması bu boşluğu kapattı. Ders 2 bütünüyle bu ayağa
ayrılmış, kitapta Bölüm 95'te işlenecek.

## 94.2 OpenLane tek bir program değil ✔

Bu, serinin en çok yanlış anlaşılan noktalarından biri ve ilerideki hata
ayıklama bölümlerinin temeli: **OpenLane bir EDA aracı değil, bir
sarmalayıcıdır.** Her aşamada başka bir programı çağırır. Bir hata
aldığınızda hatayı OpenLane vermiyor olabilir — altındaki araç veriyordur
ve log dosyası da o aracın adını taşır.

Videonun yayın tarihine (14 Haziran 2022) en yakın OpenLane sürüm etiketi
`2022.06.11_01.51.35`. O etikette `dependencies/tool_metadata.yml`
dosyasının sabitlediği araçlar şunlar:

| Araç | Depo | Sabitlenmiş commit | Akıştaki görevi |
|---|---|---|---|
| `yosys` | YosysHQ/yosys | `cfe940a98b08` | RTL sentezi (Ders 6) |
| `openroad_app` | The-OpenROAD-Project/OpenROAD | `0b8b7ae255f8` | Floorplan, placement, CTS, routing, STA (Ders 7–11) |
| `magic` | rtimothyedwards/magic | `a205a0e9419f` | DRC, layout çıkarımı, GDS (Ders 12–13) |
| `netgen` | rtimothyedwards/netgen | `bfb01e032f66` | LVS (Ders 12) |
| `klayout` | KLayout/klayout | `428d0fe8c941` | GDS görüntüleme ve XOR karşılaştırma (Ders 13) |
| `cvc` | d-m-bailey/cvc | `d172016a791a` | Devre doğrulama (`RUN_CVC`) |
| `padring` | donn/padring | `b2a64abcc856` | Pad halkası üretimi |
| `vlogtoverilog` | RTimothyEdwards/qflow | `a550469b63e9` | Netlist biçim dönüşümü |
| `open_pdks` | efabless/open_pdks | `41c0908b4713` | PDK'yı araçların istediği biçime çeviren katman |
| `sky130` | google/skywater-pdk | `f70d8ca46961` | PDK'nın ham kaynağı |

Kaynak: `dependencies/tool_metadata.yml`, etiket `2022.06.11_01.51.35`.

Bu tablodaki `open_pdks` satırı ayrıca dikkate değer: SKY130'un ham hali
doğrudan kullanılamıyor, araçların okuyabileceği `.lib`, `.lef`, `.mag`
biçimlerine çevrilmesi gerekiyor. Bu çeviriyi `open_pdks` yapıyor. Ders
2'de PDK konusu geldiğinde bu ayrım önemli olacak.

## 94.3 Videoda söylenmeyen ama belirlenebilen: PDK sürümü ✔

Gemini özeti "PDK sürümü videoda yok" diyor. Videoda söylenmemiş olabilir
ama **belirlenebilir**: o tarihteki OpenLane etiketi PDK'yı yukarıdaki iki
commit'e sabitliyor. Yani Ders 1'de kurulan PDK, `google/skywater-pdk`
deposunun `f70d8ca46961` commit'inin `efabless/open_pdks` `41c0908b4713`
ile işlenmiş hali. Kurulumu yapan `make pdk` hedefi bu commit'leri
`dependencies/tool.py` üzerinden okuyor (Bölüm 97.4).

---
