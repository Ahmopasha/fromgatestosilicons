"""Bir modülü yazmaçlar arasına koyar: sar.py <yosys json> <modül> > sarili.v

nextpnr G/Ç tamponlarının gecikmesini hesaba katmaz ve pinden pine yol raporlamaz. Bu yüzden girişler bir kaydırma
yazmacından gelir, çıkışlar bir yazmaca yazılır ve rapor yazmaçtan yazmaca yolu verir. Sonuçlar ayrı bir kaydırma
yazmacıyla dışarı alınır; böylece ölçülen yola fazladan mantık girmez ve dört pin yeter. "clk" adlı giriş, saate bağlanır.
"""
import json, sys

ust = sys.argv[2]
portlar = json.load(open(sys.argv[1]))["modules"][ust]["ports"]
bagla, boy = [], {"input": 0, "output": 0}
for ad, p in portlar.items():
    if ad == "clk":
        bagla.append(".clk(clk)")
        continue
    y, n = p["direction"], len(p["bits"])
    bagla.append(f".{ad}({'g' if y == 'input' else 'y'}[{boy[y]} +: {n}])")
    boy[y] += n
G, C = boy["input"], boy["output"]
print(f"""module sarili (input clk, input si, input al, output so);
  reg [{G-1}:0] g; reg [{C-1}:0] c, k; wire [{C-1}:0] y;
  always @(posedge clk) begin
    g <= {{g[{G-2}:0], si}};
    c <= y;
    k <= al ? c : {{k[{C-2}:0], 1'b0}};
  end
  assign so = k[{C-1}];
  {ust} dut ({', '.join(bagla)});
endmodule""")
