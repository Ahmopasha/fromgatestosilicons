-- PDF dizgisi için pandoc süzgeci. Metni değiştirmez, yalnızca yerleşimi düzenler:
--   1. Baştaki başlık bölümünü atar; aynı bilgi zaten kapak sayfasında yazar.
--   2. Kısım başlığının altındaki tanıtım satırlarını kısım sayfasında ortalar.
--   3. Geniş tablolarda sütun genişliklerini içeriğe göre dağıtır.
--   4. Yatay resimleri metin genişliğine, dik olanları üçte ikisine sığdırır.

local METIN_GENISLIGI = 470 -- pt; a4, 2,2 cm kenar boşluğu
local SUTUN_BOSLUGU = 8.5   -- pt; iki sütun arası (2 x tabcolsep)
local EN_AZ = 30            -- pt; bir sütunun inebileceği en küçük genişlik

-- \footnotesize (8 pt) DejaVu için ortalama harf genişlikleri
local HARF, HARF_KALIN, HARF_KOD = 4.75, 5.3, 4.85

-- Satır içi öğelerin toplam genişliğini ve bölünemeyen en uzun parçasını ölçer.
local function olc(satir_ici, harf, d)
  for _, o in ipairs(satir_ici) do
    if o.t == "Space" or o.t == "SoftBreak" then
      d.satir, d.parca = d.satir + harf, 0
    elseif o.t == "LineBreak" then
      d.satir, d.parca = 0, 0
    elseif o.t == "Str" or o.t == "Code" or o.t == "Math" then
      local h = o.t == "Code" and HARF_KOD or harf
      for _, kod in utf8.codes(o.text) do
        d.satir, d.parca = d.satir + h, d.parca + h
        if kod == 32 then d.parca = 0 end
        d.en_uzun_parca = math.max(d.en_uzun_parca, d.parca)
        -- LaTeX tireden, kodda alt çizgiden sonra satır bölebilir.
        if kod == 45 or (o.t == "Code" and kod == 95) then d.parca = 0 end
      end
    elseif o.content then
      olc(o.content, o.t == "Strong" and HARF_KALIN or harf, d)
    end
    d.en_uzun_satir = math.max(d.en_uzun_satir, d.satir)
  end
end

local function hucre_olc(hucre, sutun)
  for _, blok in ipairs(hucre.contents) do
    if blok.t == "Plain" or blok.t == "Para" then
      local d = { satir = 0, parca = 0, en_uzun_satir = 0, en_uzun_parca = 0 }
      olc(blok.content, HARF, d)
      sutun.dogal = math.max(sutun.dogal, d.en_uzun_satir)
      sutun.en_az = math.max(sutun.en_az, d.en_uzun_parca)
      sutun.toplam = sutun.toplam + d.en_uzun_satir
    end
  end
end

function Image(r)
  if not r.attributes.width then
    local _, veri = pandoc.mediabag.fetch(r.src)
    local en, boy = 1, 1
    if veri and veri:sub(2, 4) == "PNG" then en, boy = string.unpack(">I4I4", veri, 17) end
    r.attributes.width = en > boy and "100%" or "66%"
  end
  return r
end

function Table(t)
  local n = #t.colspecs
  local genislikli = false
  for _, c in ipairs(t.colspecs) do
    if type(c[2]) == "number" and c[2] > 0 then genislikli = true end
  end
  if not genislikli or n < 2 then return nil end

  local sutunlar = {}
  for i = 1, n do sutunlar[i] = { dogal = EN_AZ, en_az = EN_AZ, toplam = 1 } end
  local function satirlar(liste)
    for _, satir in ipairs(liste) do
      for i, hucre in ipairs(satir.cells) do
        if hucre.col_span > 1 then return false end
        hucre_olc(hucre, sutunlar[i])
      end
    end
    return true
  end
  if not satirlar(t.head.rows) then return nil end
  for _, govde in ipairs(t.bodies) do
    if not satirlar(govde.body) then return nil end
  end

  -- Metin genişliğine sığan sütun doğal genişliğini alır; kalan yer uzun metinli
  -- sütunlara, metin miktarının karekökü oranında bölünür.
  local kalan = METIN_GENISLIGI - SUTUN_BOSLUGU * (n - 1)
  local toplam_yer = kalan
  local acik = {}
  for i, s in ipairs(sutunlar) do
    s.dogal = s.dogal * 1.06 + 2
    s.en_az = math.min(s.en_az * 1.06 + 2, s.dogal, 0.4 * toplam_yer)
    acik[i] = true
  end
  local degisti = true
  while degisti do
    degisti = false
    local agirlik = 0
    for i, s in ipairs(sutunlar) do
      if acik[i] then agirlik = agirlik + math.sqrt(s.toplam) end
    end
    for i, s in ipairs(sutunlar) do
      if acik[i] then
        local pay = kalan * math.sqrt(s.toplam) / agirlik
        local sabit = (s.dogal <= pay and s.dogal) or (s.en_az > pay and s.en_az) or nil
        if sabit then
          s.genislik, acik[i], degisti = sabit, false, true
          kalan = kalan - sabit
          break
        end
        s.genislik = pay
      end
    end
  end

  local kullanilan = 0
  for _, s in ipairs(sutunlar) do kullanilan = kullanilan + s.genislik end
  local olcek = math.max(1, kullanilan / toplam_yer)
  for i, s in ipairs(sutunlar) do
    t.colspecs[i] = { t.colspecs[i][1], s.genislik / olcek / toplam_yer }
  end
  return t
end

function Pandoc(belge)
  local bloklar, cikti = belge.blocks, pandoc.List()
  local i = 1
  local baslik = belge.meta.title and pandoc.utils.stringify(belge.meta.title)
  if bloklar[1] and bloklar[1].t == "Header" and pandoc.utils.stringify(bloklar[1]) == baslik then
    i = 2
    while bloklar[i] and not (bloklar[i].t == "Header" and bloklar[i].level <= 2) do i = i + 1 end
  end
  while i <= #bloklar do
    local b = bloklar[i]
    cikti:insert(b)
    i = i + 1
    if b.t == "Header" and b.level == 1 and bloklar[i] and bloklar[i].t ~= "Header" then
      cikti:insert(pandoc.RawBlock("latex", "\\begin{center}"))
      while bloklar[i] and bloklar[i].t ~= "Header" do
        cikti:insert(bloklar[i])
        i = i + 1
      end
      cikti:insert(pandoc.RawBlock("latex", "\\end{center}"))
    end
  end
  belge.blocks = cikti
  return belge
end
