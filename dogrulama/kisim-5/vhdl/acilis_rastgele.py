"""GHDL'in yazdığı Verilog'da "initial x = 3'b000;" değerlerini rastgele yapar: acilis_rastgele.py <giriş.v> <tohum>"""
import random, re, sys

random.seed(int(sys.argv[2]))
print(re.sub(r"(initial\s+\w+ = )(\d+)'b[01]+;", lambda m: f"{m[1]}{m[2]}'d{random.getrandbits(int(m[2]))};", open(sys.argv[1]).read()))
