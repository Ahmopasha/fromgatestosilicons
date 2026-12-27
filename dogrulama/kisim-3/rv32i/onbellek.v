// Bölüm 70–71'de anlatılan önbellek. SATIR set, YOL yol (1: direct-mapped), KELIME word'lük blok.
// POLITIKA 0: write-through, 1: write-through + TAMPON girişli yazma tamponu, 2: write-back (dirty bitiyle).
// Write-through'da ıskalayan store önbelleğe alınmaz (no-write-allocate), write-back'te alınır (write-allocate).
// İsabet aynı çevrimde cevaplanır. Çıkarılacak yol LRU ile seçilir. Alt bellekle blok blok konuşur.
module onbellek #(parameter SATIR = 64, YOL = 1, KELIME = 4, POLITIKA = 2, TAMPON = 4) (
  input clk, rst, ilerle, oku, yaz, temizle, input [31:0] adr, veri_i, input [3:0] sec,
  output [31:0] veri_o, output hazir,
  output reg m_oku, m_yaz, output reg [31:0] m_adr, output reg [32*KELIME-1:0] m_veri_o, output reg [4*KELIME-1:0] m_sec,
  input [32*KELIME-1:0] m_veri_i, input m_hazir,
  output reg [31:0] erisim, iskalama, geri_yazma);

  localparam O = $clog2(KELIME) + 2, I = $clog2(SATIR), T = 32 - O - I, B = 32 * KELIME;
  localparam BOS = 0, GERI = 1, GETIR = 2, YAZIYOR = 3, TARA = 4;
  localparam YW = YOL > 1 ? $clog2(YOL) : 1;
  wire [T-1:0] etiket = adr[31 -: T];
  wire [(I ? I : 1)-1:0] satir = SATIR > 1 ? adr >> O : 0;
  wire [(KELIME > 1 ? $clog2(KELIME) : 1)-1:0] kelime = KELIME > 1 ? adr[31:2] : 0;

  reg [B-1:0] veri [0:SATIR*YOL-1]; reg [T-1:0] tag [0:SATIR*YOL-1]; reg [SATIR*YOL-1:0] gecerli, kirli;
  reg [YW-1:0] yas [0:SATIR*YOL-1];              // LRU: 0 en son kullanılan
  reg [2:0] d; reg yapildi, temizlendi; reg [31:0] sayac; integer i, j, k;

  // setteki bütün yollar aynı anda karşılaştırılır (71.3)
  reg isabet; reg [YW-1:0] yol, kurban;
  always @* begin
    isabet = 0; yol = 0; kurban = 0;
    for (i = 0; i < YOL; i = i + 1) begin
      if (gecerli[satir*YOL+i] && tag[satir*YOL+i] == etiket) begin isabet = 1; yol = i; end
      if (yas[satir*YOL+i] == YOL - 1) kurban = i;
    end
    for (i = 0; i < YOL; i = i + 1) if (!gecerli[satir*YOL+i]) kurban = i;     // boş yol varsa o
  end
  wire [31:0] yer = satir * YOL + yol, kyer = satir * YOL + kurban;
  assign veri_o = veri[yer] >> (32 * kelime);

  // yazma tamponu (71.2)
  reg [31:0] t_adr [0:TAMPON-1]; reg [31:0] t_veri [0:TAMPON-1]; reg [3:0] t_sec [0:TAMPON-1];
  reg [$clog2(TAMPON):0] t_say; reg [$clog2(TAMPON)-1:0] t_bas, t_son;
  wire t_ek = POLITIKA == 1 && yaz && ilerle, t_cik = POLITIKA == 1 && m_yaz && m_hazir;

  assign hazir = temizle ? temizlendi :
                 oku     ? d == BOS && isabet :
                 yaz     ? (POLITIKA == 2 ? d == BOS && isabet : POLITIKA == 1 ? t_say < TAMPON : yapildi) : 1'b1;

  // tek yazma kapısı: getirilen bloğun tamamı ya da store'un baytları
  wire dol = d == GETIR && m_hazir, store = ilerle && yaz && isabet; wire [31:0] wyer = dol ? kyer : yer;
  wire [4*KELIME-1:0] wsec = dol ? ~0 : store ? ({4*KELIME{1'b0}} | sec) << (4 * kelime) : 0; wire [B-1:0] wveri = dol ? m_veri_i : {KELIME{veri_i}};
  always @(posedge clk) begin
    for (k = 0; k < 4 * KELIME; k = k + 1) if (wsec[k]) veri[wyer][8*k +: 8] <= wveri[8*k +: 8];
    if (dol) tag[kyer] <= etiket;
  end
  task yaz_bellege(input [31:0] a, input [B-1:0] v, input [4*KELIME-1:0] s); begin m_yaz <= 1; m_adr <= {a[31:O], {O{1'b0}}}; m_veri_o <= v; m_sec <= s; end endtask

  always @(posedge clk) if (rst) begin
    d <= BOS; gecerli <= 0; kirli <= 0; m_oku <= 0; m_yaz <= 0; yapildi <= 0; temizlendi <= 0; t_say <= 0; t_bas <= 0; t_son <= 0;
    erisim <= 0; iskalama <= 0; geri_yazma <= 0; for (j = 0; j < SATIR * YOL; j = j + 1) yas[j] <= j % YOL;
  end else begin
    if (ilerle) begin yapildi <= 0; temizlendi <= 0; end
    if (m_hazir) begin m_oku <= 0; m_yaz <= 0; end
    // isabet: store satıra yazılır, LRU yaşları güncellenir
    if (ilerle && (oku || yaz)) begin
      erisim <= erisim + 1;
      if (isabet) begin
        if (yaz && POLITIKA == 2) kirli[yer] <= 1;
        for (j = 0; j < YOL; j = j + 1) if (yas[satir*YOL+j] < yas[yer]) yas[satir*YOL+j] <= yas[satir*YOL+j] + 1;
        yas[yer] <= 0;
      end
    end
    if (ilerle && yaz && !isabet && POLITIKA != 2) iskalama <= iskalama + 1;
    if (t_ek) begin t_adr[t_son] <= adr; t_veri[t_son] <= veri_i; t_sec[t_son] <= sec; t_son <= t_son + 1; end
    if (t_cik) t_bas <= t_bas + 1;
    t_say <= t_say + t_ek - t_cik;

    case (d)
      BOS: if (temizle && !temizlendi) begin sayac <= 0; d <= TARA; end
        else if (POLITIKA == 0 && yaz && !yapildi) begin yaz_bellege(adr, {KELIME{veri_i}}, ({4*KELIME{1'b0}} | sec) << (4 * kelime)); d <= YAZIYOR; end
        else if ((oku || (yaz && POLITIKA == 2)) && !isabet && t_say == 0) begin              // ıskalama
          iskalama <= iskalama + 1;
          if (gecerli[kyer] && kirli[kyer]) begin yaz_bellege({tag[kyer], adr[O+I-1:0]}, veri[kyer], ~0); geri_yazma <= geri_yazma + 1; d <= GERI; end
          else begin m_oku <= 1; m_adr <= {adr[31:O], {O{1'b0}}}; d <= GETIR; end
        end
        else if (t_say != 0 && !m_yaz) yaz_bellege(t_adr[t_bas], {KELIME{t_veri[t_bas]}}, ({4*KELIME{1'b0}} | t_sec[t_bas]) << (4 * (KELIME > 1 ? t_adr[t_bas][31:2] % KELIME : 0)));
      GERI: if (m_hazir) begin kirli[kyer] <= 0; m_oku <= 1; m_adr <= {adr[31:O], {O{1'b0}}}; d <= GETIR; end
      GETIR: if (m_hazir) begin gecerli[kyer] <= 1; kirli[kyer] <= 0; d <= BOS; end
      YAZIYOR: if (m_hazir) begin yapildi <= 1; d <= BOS; end
      TARA:                                      // fence.i: dirty satırlar yazılır, hepsi geçersiz kılınır
        if (t_say != 0) begin if (!m_yaz) yaz_bellege(t_adr[t_bas], {KELIME{t_veri[t_bas]}}, ({4*KELIME{1'b0}} | t_sec[t_bas]) << (4 * (KELIME > 1 ? t_adr[t_bas][31:2] % KELIME : 0))); end
        else if (sayac == SATIR * YOL) begin temizlendi <= 1; d <= BOS; end
        else if (kirli[sayac]) begin
          if (!m_yaz) yaz_bellege((tag[sayac] << (O + I)) | ((sayac / YOL) << O), veri[sayac], ~0);
          else if (m_hazir) begin kirli[sayac] <= 0; geri_yazma <= geri_yazma + 1; end
        end else begin gecerli[sayac] <= 0; sayac <= sayac + 1; end
    endcase
  end
endmodule
