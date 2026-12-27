"""KLayout ile GDSII'nin resmini alır (OpenLane r23 imajındaki KLayout 0.28.2 ile).

Kullanım: klayout -zz -r cip_resmi.py -rd gds=<dosya.gds> -rd cikti=<dosya.png> [-rd genislik=2400] [-rd kutu=x1,y1,x2,y2 (µm)]
          [-rd katmanlar=met1,met2,…] [-rd derinlik=<hiyerarşi düzeyi>]
Renkler, SKY130 PDK'sinin sky130A.lyp dosyasındandır.
"""
import pya

g = globals()
teknoloji = "/pdk/sky130A/libs.tech/klayout/tech/"
gorunum = pya.LayoutView()
gorunum.load_layout(gds, True)
gorunum.load_layer_props(teknoloji + "sky130A.lyp")
if g.get("derinlik"):
    gorunum.min_hier_levels, gorunum.max_hier_levels = 0, int(derinlik)
else:
    gorunum.max_hier()
gorunum.set_config("background-color", "#ffffff")
gorunum.set_config("grid-visible", "false")
gorunum.set_config("text-visible", "false")
secili = [k for k in g.get("katmanlar", "").split(",") if k]
katman = gorunum.begin_layers()
adlar = []
while not katman.at_end():
    k = katman.current()
    adlar.append(k.name)
    if secili and not k.has_children():
        k.visible = any(k.name.startswith(s + ".drawing") for s in secili)
        gorunum.set_layer_properties(katman, k)
    katman.next()
if g.get("listele"):
    print("\n".join(adlar))
if g.get("kutu"):
    x1, y1, x2, y2 = (float(v) for v in kutu.split(","))
    kutu_ = pya.DBox(x1, y1, x2, y2)
else:
    kutu_ = gorunum.active_cellview().cell.dbbox()
gorunum.zoom_box(kutu_)
w = int(g.get("genislik", "2400"))
h = int(w * kutu_.height() / kutu_.width())
gorunum.save_image_with_options(cikti, w, h, 0, 2, 0, kutu_, False)
print(f"{cikti}: {w}x{h}, {kutu_.width():.1f} x {kutu_.height():.1f} um")
