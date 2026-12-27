#!/usr/bin/env python3
"""Docker olmadan bir Docker Hub imajını indirip bir klasöre açar.

Kullanım: imaj_indir.py <depo> <etiket> <hedef klasör>
Örnek   : imaj_indir.py efabless/openlane <OpenLane commit'i> /tmp/ol/r23

Katmanlar SHA-256 özetiyle denetlenir. GNU tar, mutlak hedefli simgesel
bağları (ör. /usr/bin/python3) düz dosyaya çevirdiği için bağlar sonda
yeniden kurulur.
"""
import concurrent.futures as cf
import hashlib, json, os, subprocess, sys, tarfile, urllib.request

depo, etiket, hedef = sys.argv[1:4]
hedef = os.path.abspath(hedef)
KAYIT = f"https://registry-1.docker.io/v2/{depo}/"
jeton = json.load(urllib.request.urlopen(
    f"https://auth.docker.io/token?service=registry.docker.io&scope=repository:{depo}:pull"))["token"]
TUR = ",".join(("application/vnd.oci.image.index.v1+json",
                "application/vnd.docker.distribution.manifest.list.v2+json",
                "application/vnd.docker.distribution.manifest.v2+json",
                "application/vnd.oci.image.manifest.v1+json"))


def bildirim(ad):
    ist = urllib.request.Request(KAYIT + "manifests/" + ad,
                                 headers={"Authorization": "Bearer " + jeton, "Accept": TUR})
    return json.load(urllib.request.urlopen(ist))


b = bildirim(etiket)
if "manifests" in b:
    b = bildirim(next(m["digest"] for m in b["manifests"] if m["platform"]["architecture"] == "amd64"))
print(len(b["layers"]), "katman,", round(sum(k["size"] for k in b["layers"]) / 1e6), "MB", flush=True)
ambar = hedef + ".katmanlar"
os.makedirs(ambar, exist_ok=True)
os.makedirs(hedef, exist_ok=True)


def indir(k):
    ozet = k["digest"][7:]
    yol = os.path.join(ambar, ozet)
    if not os.path.exists(yol):
        subprocess.run(["curl", "-sSL", "--fail", "--retry", "3", "-H", "Authorization: Bearer " + jeton,
                        "-o", yol + ".yarim", KAYIT + "blobs/" + k["digest"]], check=True)
        h = hashlib.sha256()
        with open(yol + ".yarim", "rb") as f:
            for parca in iter(lambda: f.read(1 << 20), b""):
                h.update(parca)
        if h.hexdigest() != ozet:
            sys.exit("özet tutmuyor: " + ozet)
        os.rename(yol + ".yarim", yol)
    return yol


with cf.ThreadPoolExecutor(6) as havuz:
    katmanlar = list(havuz.map(indir, b["layers"]))

baglar = {}
for yol in katmanlar:
    subprocess.run(["tar", "--no-same-owner", "--exclude=dev/*", "-xf", yol, "-C", hedef],
                   stderr=subprocess.DEVNULL, check=False)
    with tarfile.open(yol) as t:
        for u in t:
            ad = os.path.normpath(u.name).lstrip("/")
            if u.issym():
                baglar[ad] = u.linkname
            else:
                baglar.pop(ad, None)
say = 0
for ad, h in baglar.items():
    p = os.path.join(hedef, ad)
    if ad.startswith("..") or not os.path.realpath(os.path.dirname(p)).startswith(hedef) or os.path.islink(p):
        continue
    if os.path.isfile(p) and open(p, "rb").read(4096) == h.encode():
        os.unlink(p)
        os.symlink(h, p)
        say += 1
print(say, "simgesel bağ yeniden kuruldu;", hedef)
