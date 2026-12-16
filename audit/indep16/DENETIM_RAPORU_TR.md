# CENG471 ID17: Bağımsız teknik denetim ve kök neden analizi

16 Aralık 2026. İncelenen sürüm: `main` / `23b0f2e` (algoritma `df2f615` ile dondurulmuş; sonraki değişiklikler yalnız belge ve denetim dosyalarında).

**Kapsam.** Yalnız development (dev) kümesi kullanıldı. Held-out görüntü ve maskelerini açmadım. `results/final/` yok, yani final testi bugüne kadar koşulmamış. Üretim kodu değişmedi, commit yapılmadı. Deneylerin tamamı `audit/indep16/` içinde.

**Terimler.**
- **Alarm:** maskede en az bir piksel var.
- **Temas:** alarm gerçek kusura en az 1 piksel değiyor. Zayıf bir ölçüttür.
- **IoU:** tahmin ile gerçek maskenin kesişimi bölü birleşimi.
- **3 katlı normal sınama:** 84 sağlam karenin her biri, kendisinin katılmadığı bir kalibrasyonla bir kez sınanır. 63 kusurlu kare üç katta da koşulduğu için sayılar /189 verilir. Bunlar 189 bağımsız kusur değildir.

---

## 1. Projenin gerçek durumu

Sistem gerçekten kusur arıyor ve **sağlam/kusurlu ayrımında işe yarıyor**. Kusurun **yerini çoğunlukla buluyor, alanını ise güvenilir ölçmüyor**.

| Soru | Dev sonucu (63 kusurlu, 28 normal) | Yorum |
|---|---|---|
| Kusurlu karede alarm | 48/63 (%76) | Orta |
| Sağlam karede alarm yok | 26/28 (%93) | İyi. 84 normalde 77/84 (%92) |
| Alarm kusura değiyor | 45/63 (%71, %95 GA yaklaşık %59–81) | Orta |
| Anlamlı örtüşme, IoU ≥ 0,30 | 27/63 (%43) | Zayıf |
| İyi örtüşme, IoU ≥ 0,50 | 16/63 (%25) | Zayıf |
| Alan hatası ±%25 içinde | 10/63 (%16) | Alan amacı karşılanmıyor |
| Tipik karenin IoU'su (medyan) | 0,196 | Zayıf |

Öne çıkarılan **mikro F1 = 0,6387 doğru hesaplanmış ama sistemi temsil etmiyor**. Doğru piksellerin %82'si (39.652 / 48.432) beş görüntüden, tek kumaştan (03), tek kusur kodundan (010) ve bu görüntülere bakılarak yazılmış tek daldan geliyor.

### Vaat edilenle karşılaştırma

Kaynaklar: konu listesindeki ID17 satırı ve ders kılavuzu.

| Beklenti | Durum |
|---|---|
| MATLAB, klasik yöntem, açık veri | Karşılandı |
| Gabor ve GLCM içeren doku analizi | Var, fakat kalibrasyonları zayıf (bkz. 2.4) |
| Eşikleme + morfoloji ile maske | Karşılandı |
| Precision/Recall/F1/IoU | Karşılandı, formüller doğru |
| Dokulara ve kusur tiplerine göre güçlü/zayıf yönler | Veri hazır, rapor hâlâ eski yöntemi anlatıyor |
| "Alan analizi" (yalnız başlıkta geçiyor) | Alan hesaplanıyor, doğruluğu düşük |
| Gürültü/bulanıklık/ışık testi (kılavuz, mümkünse) | Teslim raporunda yok. Bu denetimde ölçüldü (bkz. 7) |
| En az 15 sayfa rapor, sunum, canlı demo | Taslaklar var, final tabloları boş |

- Konu metninde **hedef F1 veya alan doğruluğu yok**. Zorunlu olan çalışan, ölçülmüş ve savunulabilen bir sistem.
- Fourier, RMS birleştirme, periyot dalı ve iki ölçekli DoG ekibin kendi seçimi. Gabor ve GLCM yalnız karşılaştırma için gerekli; nihai yöntem olmaları gerekmiyor.
- Kapsam yanlış anlaşılmamış, fakat emek tek sayıya (mikro F1) yönelmiş. Küçük kusurlar ve alan ikinci planda kalmış.
- Konu metnindeki rol dağılımı ile gerçek dağılım farklı. Raporun katkı bölümünde açık yazılmalı.

---

## 2. En önemli beş teknik problem

### 2.1 Alan ölçümü güvenilir değil
**Sınıf: doğrulanmış algoritmik tasarım problemi + veri seti sınırlılığı**

- Medyan göreli alan hatası %80. 31 kare yarıdan az, 14 kare 1,5 kattan fazla ölçülüyor.
- MAE 419 px, medyan mutlak hata 72 px. Ortalamayı birkaç büyük kusur belirliyor.
- Skor haritaları kusurun tamamını değil parlaklık geçişlerini yakalıyor. Her görüntüye **etikete bakarak en iyi eşik** verilse bile ortalama IoU yalnız 0,41'e çıkıyor (gerçekte 0,27) ve en fazla 25/63 kare 0,50'yi geçiyor.
- Etiketin kendisi de belirsiz. Gerçek maskenin sınırı 1 piksel oynarsa alan, 20 pikselden küçük kusurlarda +%119/−%81, en büyük kusurlarda bile yaklaşık ±%36 değişiyor. **±%25 hedefi bu etiketlerle hiçbir boyut sınıfında sağlam ölçülemiyor.**

Kanıt: `a5_summary.csv`, `a4_stages.csv`, `a8_gtlimit.csv`.

### 2.2 Görülen kusurların çoğu eşik ve eleme kurallarında kayboluyor
**Sınıf: doğrulanmış algoritmik tasarım problemi**

- 3/12 DoG skorunun görüntüdeki **en yüksek noktası 63 karenin 50'sinde gerçek kusurun üzerinde**. Sistem ise 45'ine temas ediyor.
- Tamamen kaçan 18 kusurun 7'si aday oluyor, sonra son güç filtresinde siliniyor: `v≥1.1 | (v≥.9 & z≥1.6)` ve 50 px sınırı ([detect14.m:16-17](../../experiments/dev14/detect14.m)).
- 8'i eşiği az sayıda pikselle geçip bileşen/boyut kurallarında eleniyor. 3'ü eşiği hiç geçmiyor.

**Kendi hipotezimi sınırlayan sonuç.** Eşik, sekiz normalin **tek en büyük değeri** ([fit14.m:15](../../experiments/dev14/fit14.m)). Bu değer ROI kenarında ve görüntü sınırında oluşan uç değerlerden etkileniyor. Örneğin kumaş 03'te eşik 11,29; maksimum kenardan 16 piksel içeride, görüntünün alt sınırında. Diğer 03 normalleri 8,1'i geçmiyor. Bunu başta ana neden sandım. Aynı alarm düzeyinde karşılaştırınca etkisi küçük çıktı:

| Eşik | Yanlış alarm /84 | Temas /189 | Ortalama IoU |
|---|---:|---:|---:|
| Mevcut (maksimum) | 7 | 134 | 0,274 |
| Maksimum × 0,90 | 14 | 154 | 0,306 |
| İç bölge medyanı × 1,15 | 14 | 160 | 0,323 |
| İç bölge medyanı × 1,25 | 10 | 148 | 0,306 |
| İç bölge medyanı × 1,35 | 4 | 129 | 0,266 |

Yani kazancın büyük kısmı **daha düşük eşik seçmekten** geliyor. Daha sağlam istatistik küçük bir ek katkı veriyor. Temel sınır, normal dokunun uç değerleri ile zayıf kusurların skorlarının birbirine yakın olması. Kanıt: `a11_summary.csv`.

### 2.3 Başlık başarısı beş görüntüye ve onlara göre yazılmış dala bağlı
**Sınıf: değerlendirme/raporlama hatası + aşırı uyum riski**

- Periyot dalı kapatılınca mikro F1 **0,639'dan 0,186'ya** düşüyor. Temas ise yalnız 134'ten 125'e iniyor (/189).
- Dal yalnız beş adet 010 görüntüsünde çalışıyor: 0072, 0073, 0075, 0102, 0105. 84 normalde hiç alarm vermiyor, bu iyi.
- Uzunluk, yön ve güven kuralları dev sonuçlarına bakılarak seçilmiş; `experiments/dev14/README.md` bunu açıkça yazıyor. Aynı beş örnek hem tasarım hem başarı kanıtı.
- Boyuta göre mikro F1: GT < 2000 px için 0,444, GT < 300 px için 0,322.

### 2.4 Yöntem karşılaştırması adil kurulmamış
**Sınıf: değerlendirme hatası**

Baseline, Gabor ve GLCM referansları ve aramaları beyaz arka planı ve kumaş kenarını içeriyor; eşikleri sabit (0,08 ve 3). Improved ise kendi ROI'sini ve kumaşa özel eşiğini kullanıyor. Aynı özelliklere yalnız aynı ROI'yi ve normal kalibrasyonunu verdim:

| Yöntem | Mevcut kurulum: normal alarm, temas | Adil kurulum: yanlış alarm /84, zirve kusurda /189 |
|---|---|---|
| Gabor | 28/28, 18/63 | 3/84, 27/189 |
| GLCM | 16/28, 0/63 | 5/84, 55/189 |
| İki ölçekli DoG | – | 6/84, 124/189 |

GLCM'nin "hiç kusur bulamaması" yöntemin doğasından değil, kurulumdan geliyor. **Sıralama yine değişmiyor**: DoG belirgin biçimde daha iyi. Adil GLCM sütununda 32×32 pencerenin kusura değmesi yeterli sayıldı, yani GLCM lehine gevşek bir ölçüt. Kanıt: `c3.log`.

### 2.5 Karmaşıklığın çoğu ölçülebilir katkı vermiyor
**Sınıf: doğrulanmış algoritmik tasarım problemi**

Fourier, RMS birleştirme ve çok aşamalı filtreler olmadan, **iki DoG + işarete ayrı eşik + aynı periyot dalı** denedim:

| 3 kat toplamı | Yanlış alarm /84 | Temas /189 | IoU≥0,5 /189 | Mikro F1 | Ortalama IoU |
|---|---:|---:|---:|---:|---:|
| DualStrict (mevcut) | 7 | 134 | 52 | 0,639 | 0,274 |
| Basit alternatif, κ=1,3 | 6 | 133 | 44 | 0,648 | 0,286 |
| Basit alternatif, κ=1,2 | 16 | 139 | 46 | 0,647 | 0,291 |
| DualStrict, medyan × 1,15 | 14 | 160 | 56 | 0,637 | 0,323 |

- Düşük alarm noktasında ikisi **pratikte eşit**. Yaklaşık %17 alarmda ise mevcut iki dallı yapı daha iyi.
- Basit yöntemin ayarları kusurların bir yarısında seçildi, öteki yarısında doğrulandı. Doğrulama yarısında temas 62/93, DualStrict'te 67/93. Yani **basit yöntem daha başarılı değil, daha kolay savunulur**.
- İki yöntem de aynı tavana çarpıyor. Darboğaz filtre seçimi değil, zayıf kusurların normal dokudan az ayrışması.

---

## 3. Kod ve matematik denetimi

Dev arşivindeki TP/FP sayılarını bağımsız koşuyla **birebir yeniden ürettim** (`a1_permethod.csv`). Metrik formülleri doğru. Algılama yolunda sonucu geçersiz kılan bir kod hatası bulmadım.

| Parça | Ölçtüğü fiziksel özellik | Bulgu |
|---|---|---|
| Baseline | Yerel parlaklık farkı | Matematik doğru. Örgünün kendisi 0,08'i aştığı için 28/28 normal alarm veriyor. Kusur dedektörü olarak çalışmıyor |
| Gabor | Belirli periyot ve yöndeki salınım gücü | Matematik doğru. RMS 12 kanalı ortaladığı için tek kanaldaki bozulma sönüyor. λ=16 örgü periyoduna (yaklaşık 4–6 px) uzak |
| GLCM | 32×32 penceredeki gri seviye düzeni | Matematik doğru. 10–40 piksellik nokta, 1024 piksellik pencerede seyreliyor. Konum ve alan için uygun değil |
| Fourier çentik | Düzenli örgü enerjisi | Yüksek frekans enerjisinin %73–95'ini bastırıyor. Bazı "tepeler" (23–28 px periyot, %1–4 enerji) örgü değil. Net katkısı ölçülemedi |
| DoG 2/8, 3/12 | Yerel koyu/açık leke | **Sistemin asıl çalışan parçası** |
| Mutlak değer alma | – | Koyu ve açık sapmalar aynı eşiği paylaşıyor. Tasarım yarısında işarete ayrı eşik, DoG 4/16 için sıfır alarmda isabeti 9/32'den 16/32'ye çıkardı |
| Periyot dalı | Düşey örgü tekrarının bozulması | Fiziksel mantığı sağlam, kuralları beş örneğe göre ayarlı |
| Kumaş ROI | Dokusuz kenar şeridi | AITEX'te çalışıyor, genelliği sınırlı |
| Morfoloji / bileşen | – | Küçük ve zayıf gerçek kusurları siliyor |
| Alan | Ön plan piksel sayısı | Sayım doğru, sorun maskede |

**"Gerçekten kusur mu, genel görüntü farkı mı?"** DualStrict gerçek yerel kusura tepki veriyor: alarm verdiği 48 kusurlu karenin yalnız 3'ünde alarm tamamen yanlış yerde. Baseline (12/62) ve Gabor (45/63) ise büyük ölçüde doku ve kenara tepki veriyor.

**Sızıntı.** Algılama kodunda maske, görüntü kimliği veya kusur kodu kullanılmıyor. Ancak:
- Kumaş tipi dışarıdan veriliyor.
- Bölme rulo bazında değil, görüntü bazında. Aynı rulonun parçaları iki kümeye düşmüş olabilir.
- Tüm kurallar aynı 63 kusurda ayarlandı; **dev sonuçları iyimserdir**.

**Diğer.** Üretim beş `experiments/` klasörüne bağımlı (`src/improvedDependencies.m`). Hata değil, bakım ve sunum zayıflığı.

---

## 4. Metriklerin tamamı (dev, seed 42)

| | Baseline | Gabor | GLCM | DualStrict |
|---|---:|---:|---:|---:|
| **A. Görüntü:** doğruluk | 0,681 | 0,692 | 0,495 | **0,813** |
| Precision / recall | 0,69 / 0,98 | 0,69 / 1,00 | 0,67 / 0,52 | **0,96 / 0,76** |
| Özgüllük | 0 | 0 | 0,43 | **0,93** |
| F1 | 0,81 | 0,82 | 0,59 | **0,85** |
| Dengeli doğruluk | 0,49 | 0,50 | 0,48 | **0,85** |
| **B. Konum:** temas /63 | 50 | 18 | 0 | **45** |
| Alarm var, yeri tamamen yanlış | 12 | 45 | 33 | **3** |
| IoU ≥ 0,1 / 0,3 / 0,5 | 0/0/0 | 1/0/0 | 0/0/0 | **44/27/16** |
| Kusur bölgesi yakalama /76 | 60 | 26 | 0 | 53 |
| Yanlış bölge sayısı | 12.204 | 3.117 | 175 | **76** |
| **C. Piksel:** mikro F1 | 0,030 | 0,006 | 0 | **0,639** |
| Alan MAE (px) | 13.473 | 83.462 | 17.714 | **419** |

- Baseline ve Gabor'un 0,81 görüntü F1'i yanıltıcı: her kareye alarm veriyorlar. Dengeli doğruluk bunu gösteriyor (yaklaşık 0,50, yazı-tura).
- DualStrict için mikro P/R/F1/IoU: 0,713 / 0,579 / 0,639 / 0,469. Makro: 0,432 / 0,418 / **0,366 / 0,268**.
- Alan hatası ±%10 içinde 4, ±%25 içinde 10, ±%50 içinde 18 kare.

**Boyuta göre**

| GT (px) | Kare | Temas | Ortalama IoU | ±%25 alan |
|---|---:|---:|---:|---:|
| < 20 | 10 | 6 | 0,246 | 1 |
| 20–49 | 16 | 13 | 0,389 | 4 |
| 50–299 | 14 | 8 | 0,135 | 0 |
| 300–1999 | 14 | 10 | 0,242 | 2 |
| ≥ 2000 | 9 | 8 | 0,323 | 3 |

**Kumaşa göre**

| Kumaş | Kusurlu | Temas | IoU≥0,5 | Ortalama IoU |
|---|---:|---:|---:|---:|
| 00 | 4 | 2 | 0 | 0,082 |
| 01 | 7 | 4 | 0 | 0,099 |
| 02 | 23 | 18 | 10 | 0,357 |
| 03 | 18 | 12 | 3 | 0,236 |
| 04 | 6 | 5 | 3 | 0,415 |
| 05 | 1 | 0 | 0 | 0 |
| 06 | 4 | 4 | 0 | 0,230 |

**Kusur koduna göre (temas):** 006: 6/6, 010: 5/5, 019: 20/24, 002: 4/6, 022: 2/4, 030: 4/9, 023: 1/3 (hiçbiri IoU 0,1'e ulaşmıyor), 025: 1/3, 027: 0/1, 016: 1/1, 029: 1/1.

---

## 5. Kaçan 18 kusur ve yanlış alarmlar

Görseller (soldan sağa: ham, z skoru, v skoru, son maske; mavi = gerçek kusur): [1](figures/misses_1.png) · [2](figures/misses_2.png) · [3](figures/misses_3.png) · [4](figures/misses_4.png). Yereldir, git'e girmez. Tüm 63 kare `figures/defects_1..7.png` içinde.

z: Fourier+DoG skoru, v: 3/12 DoG skoru. İkisinde de 1 = eşik. Değerler kusur üzerindeki en büyük skor.

| Görüntü | Kumaş | GT px | z / v | Gözle | Kaybolduğu aşama |
|---|---|---:|---|---|---|
| 0031_019_02 | 02 | 10 | 1,43 / 1,01 | Küçük nokta, seçiliyor | Son güç filtresi |
| 0049_030_03 | 03 | 61 | 1,54 / 1,08 | Silik | Son güç filtresi (0,02 farkla) |
| 0052_019_03 | 03 | 33 | 2,13 / 0,90 | Net koyu nokta | Son güç filtresi |
| 0062_022_00 | 00 | 166 | 1,60 / 0,90 | Net koyu iz | Son güç filtresi; başka yerde yanlış alarm |
| 0089_002_01 | 01 | 718 | 1,08 / 1,01 | Net | Son güç filtresi |
| 0097_030_03 | 03 | 86 | 1,18 / 1,01 | İki nokta, seçiliyor | Son güç filtresi |
| 0107_025_03 | 03 | 28 | 1,67 / 0,80 | Silik | Son güç filtresi |
| 0005_002_01 | 01 | 2566 | 1,17 / 0,98 | **Çok net** | Parçalanıp boyut/güven kuralında |
| 0030_019_02 | 02 | 12 | 1,34 / 0,91 | Küçük nokta | Boyut/güven kuralı |
| 0032_019_02 | 02 | 10 | 1,37 / 0,95 | Küçük nokta | Boyut/güven kuralı |
| 0068_023_02 | 02 | 1517 | 1,15 / 0,87 | Kırışık, net | İnce parçalar boyut kuralında |
| 0069_023_02 | 02 | 1050 | 1,26 / 0,96 | Kırışık, net | İnce parçalar boyut kuralında |
| 0071_030_03 | 03 | 43 | 1,37 / 0,85 | Silik | Boyut/güven kuralı |
| 0094_027_05 | 05 | 265 | 1,39 / 0,87 | **Çok net** | Parçalanıp boyut kuralında |
| 0109_025_03 | 03 | 12 | 1,41 / 0,83 | Silik | Boyut/güven kuralı |
| 0082_030_04 | 04 | 136 | 0,77 / 0,97 | Net koyu leke | Eşiği geçmiyor; başka yerde yanlış alarm |
| 0092_030_01 | 01 | 293 | 0,94 / 0,90 | Net | Eşiği geçmiyor |
| 0065_022_00 | 00 | 473 | 0,51 / 0,34 | **Görünmüyor** | Hiç sinyal yok; başka yerde yanlış alarm |

- **Hiçbiri ROI yüzünden kaybolmadı.** Gözle seçilemeyen yalnız 0065; kalanların çoğunda sinyal var.
- 0005, 0062, 0082, 0089, 0092 ve 0094 gözle görülüyor. Veri setine bağlanamaz, algoritma başarısızlığıdır.
- **Neyi değiştirmek gerekir:** uzun düşey izlerde (0005, 0089) parçaları aynı doğrultuda birleştirmek; kırışıkta (0068, 0069) parlaklık yerine doku yönü değişimini ölçmek; küçük noktada işarete ayrı eşik. İlk ikisini denemedim.

**Normal alarmlar.** 0006_000_05 (17 px) ve 0009_000_06 (23 px). İkisi de kumaş içinde tek parlak nokta, kenar değil. z'leri yüksek (2,68 ve 2,12), v'leri 0,92 ve 0,91; yani `v≥.9 & z≥1.6` kuralından geçiyorlar. Kaçan 0052'nin skorları (2,13 / 0,90) neredeyse aynı. **Bu iki yanlış alarm ile bu gerçek kusur mevcut skorlarla ayrılamıyor.**

### Hipotezlerin sonucu

| Hipotez | Sonuç | Sınıf |
|---|---|---|
| Metrik veya maske kodu hatalı | Çürütüldü | – |
| Sol doğal kenar hâlâ yanlış alarm üretiyor | Dev'de çürütüldü. Kenar, eşiği yükselterek dolaylı etki ediyor | Tasarım problemi |
| ROI gerçek kusuru kesiyor | Sınırlı: 4 karede 3.556 px (3.363'ü 0102), hiçbiri tamamen kaybolmuyor | Tasarım problemi |
| Kaçışların nedeni eşik ve son filtre | 18 kaçışın 15'inde doğrulandı. Gevşetmenin bedeli daha çok alarm | Tasarım problemi |
| Skor haritası alanı veremiyor | Doğrulandı | Tasarım problemi |
| Etiketler kaba | Doğrulandı | Veri seti sınırlılığı |
| Başlık F1'i birkaç büyük kusura bağlı | Doğrulandı | Raporlama hatası |
| Karşılaştırma yöntemleri dezavantajlı | Doğrulandı | Değerlendirme hatası |
| Kırışık için yön, uzun iz için doğrultu birleştirme gerekir | Denenmedi | Doğrulanmamış hipotez |
| Periyot dalı yeni kumaşlarda çalışır | Dev ile sınanamaz | Doğrulanmamış hipotez |

---

## 6. Veri seti kararı: AITEX'te kalın

**Uygun:** gerçek endüstriyel kumaş, kontrollü satır tarama, piksel maskesi, 7 kumaş. Maske eşleşmesini denetledim; 63 dev maskesinin hepsi kaynak maskelerle tutarlı.

**Sınırlılıklar:**
- Maskeler elle ve kaba çizilmiş. Örneğin 0025'te nokta 3×3 kareyle işaretli. Veri setinin makalesi de yer belirlemenin bazen zor olduğunu söylüyor.
- Kumaş 05'te tek kusur var, başarı ölçülemez. 010 kodunun beş dev örneğinin hepsi kumaş 03'te.
- Her kumaşın normalleri birkaç çekimden geliyor; parlaklık ve kenar konumu değişiyor. Sekiz referans uç değer tahmini için az.
- Kumaş 01 ve 05'te x≈2004'te sabit bir sensör/ek çizgisi var.
- Tek yöntem tüm tiplere yetmiyor: nokta, kırışık ve örgü kayması farklı fiziksel olaylar.

**Düzeltilecek bilgi.** [AITEX makalesi](https://riunet.upv.es/server/api/core/bitstreams/52d318c8-921f-4172-ad2f-889effa7dd15/content) ölçeği 4 px/mm veriyor. **1 px² = 0,0625 mm².** Raporun ve `audit/DENETIM.md`'nin "fiziksel ölçek bilinmiyor" ifadesi düzeltilmeli. Alan mm² olarak yazılabilir; MAE yaklaşık 26 mm².

**RAW-FABRID.** [709 görüntü, 204 maske, CC BY 4.0](https://data.mendeley.com/datasets/db6g85xsyg/1). Kenarları kırpılmış olduğundan ROI sorunu azalır ve iyi bir **ek dış sınama** olur. Teslimden bir gün önce geçmek tüm kanıtı sıfırlar. Daha kolay olduğu için seçmek de savunulamaz. Performans makalesini okuyamadım.

---

## 7. Sağlamlık ve genellik

| Dev girdisi (91 kare) | Temas /63 | Normal alarm /28 | Mikro F1 |
|---|---:|---:|---:|
| Özgün | 45 | 2 | 0,639 |
| Parlaklık ×0,9 / ×1,1 | 42 / 48 | 2 / 3 | 0,643 / 0,634 |
| Gürültü σ=0,01 / 0,02 | 45 / 44 | 1 / 2 | 0,633 / 0,602 |
| Bulanıklık σ=0,6 | 43 | 4 | 0,592 |
| Aynalanmış (kenar sağda) | 45 | 2 | 0,526 |

Hafif bozulmalara dayanıklı. Bu tablo kılavuzun istediği sağlamlık testini karşılar ve rapora konabilir (`a12_perturb.csv`).

ROI'nin zayıf yanı: ön yumuşatma kaldırıldığında 147 karenin 14'ünde, hafif bulanıklıkta 10'unda kumaş başlangıcı 24 pikselden fazla kayıyor. `edge14` yalnız sol kenar için yazılmış; aynalı görüntüde 4.466 kusur pikseli ROI dışında kalıyor.

**Referans seçimi.** Üç farklı kalibrasyonda temas 46, 43, 45 ve normal alarm 3, 2, 2 (/28). Referansa duyarlılık düşük. Asıl belirsizlik aynı 63 kusurda ayar yapılmış olması; bunu yalnız held-out koşusu gösterir.

---

## 8. Literatürle karşılaştırma

| Kaynak | Veri / düzey | Sonuç | Karşılaştırılabilir mi? |
|---|---|---|---|
| [AITEX makalesi, Gabor + morfoloji](https://riunet.upv.es/server/api/core/bitstreams/52d318c8-921f-4172-ad2f-889effa7dd15/content) (okudum) | AITEX 245 kare, görüntü | Duyarlılık %78,1 / özgüllük %97,1; ikinci ayar %86,7 / %88,6 | **En yakın referans.** Bizde dev %76,2 / %92,9. Ayrı test kümesi bildirmiyorlar |
| [Koulali ve Eskil](https://ar5iv.labs.arxiv.org/html/2312.00224) (web aracıyla okundu) | HKU yıldız desenli, piksel | Klasik WGIS, BB, RB, ER: F1 0,01–0,25; önerilen CNN 0,77 | Doğrudan hayır. Klasik yöntemlerde piksel F1'in düşük kaldığını gösterir |
| [SAM tabanlı çalışma](https://www.tandfonline.com/doi/full/10.1080/15440478.2024.2401525) (yalnız arama özeti) | AITEX, denetimli derin model | F1 0,52 | Hayır, protokol farklı |
| [Dalgacık çalışması](https://scholars.hkbu.edu.hk/en/publications/wavelet-based-methods-on-patterned-fabric-defect-detection-2/), [düzenlilik analizi](https://hub.hku.hk/bitstream/10722/58843/1/Content.pdf) (özet düzeyi) | HKU, görüntü | %96,7 ve %99,4 doğruluk | Hayır, farklı veri ve düzey |
| [TILDA, LBP/GLCM + SVM](https://www.academia.edu/43800429/Texture_classification_of_fabric_defects_using_machine_learning) (özet düzeyi) | Parça sınıflandırma | %98–99 | Hayır, konum ölçmüyor |

- **Görüntü düzeyinde sonuç, veri setinin kendi klasik yöntemiyle aynı mertebede.** Alt küme, sınıf oranı ve protokol farklı olduğu için "geçtik" veya "eşitledik" denemez.
- AITEX'te klasik bir yöntemin piksel F1/IoU sonucunu bulamadım.
- LBP, dalgacık, yeniden oluşturma ve şablon/simetri yöntemlerini **MATLAB'de denemedim**.

---

## 9. Baştan tasarlasaydım

Yalnız MATLAB ve klasik yöntemlerle:

1. Kumaş bölgesi bulma, sonra kenardan sabit iç pay. Eşik hesabına kenar pikselleri girmez.
2. Yerel ortalama ve kontrast normalizasyonu.
3. **Nokta/leke dalı:** iki ölçekli DoG, koyu ve açık için ayrı eşik.
4. **Örgü kayması dalı:** mevcut periyot dalı, sadeleştirilmiş.
5. **Kırışık dalı:** yerel doku yönü (yapı tensörü).
6. Tek kural: normal maksimumlarının medyanı × κ. κ yalnız normallerden, önceden ilan edilen alarm hedefiyle seçilir.
7. Alan için bileşen başına yarı-maksimum sınırı. Sonuç mm² ve belirsizlik aralığıyla verilir.

3, 4, 6 ve 7'yi denedim (bölüm 2.5): mevcut sistemle **eşit**, daha kısa. 5 denenmedi.

**Başarısız veya yararsız çıkan denemelerim**

| Deneme | Sonuç |
|---|---|
| Çok özellikli istatistiksel anomali (Hotelling T²) | Katlara göre 2–4/28 alarmda temas 24–27/63. Daha kötü |
| Normal spektrumla beyazlatılmış uyumlu filtre | Tasarım yarısında 4/84 alarmda 21/32, düz DoG ile aynı |
| Güç filtresini kaldırmak | Temas 134 → 154, alarm 7 → 17, yanlış bölge 226 → 1.097 |
| Yarı-maksimum alan sınırı | Ortalama IoU 0,27 → 0,29. Alan sorununu çözmedi |

İlk T² ve kanal taramamda ROI'yi yanlış girdiyle çağırmıştım. Sonuçları geçersiz sayıp yeniden koştum; eski sürümler `superseded/` içinde.

---

## 10. Çözümler: fayda/maliyet sırası

| # | Çözüm | Beklenen yarar | Zorluk | Teknik değişiklik | Risk | Deneyle doğrulandı mı? |
|---|---|---|---|---|---|---|
| 1 | Held-out testini bir kez koşmak | Projenin tek tarafsız sonucu | Düşük | Yok | Sonuç dev'den düşük çıkabilir; yine yazılır | Koşulmadı |
| 2 | Başlığı çok ölçütlü vermek (temas, IoU≥0,3, makro IoU, alarm, 010 hariç F1) | Hocanın ilk itirazını karşılar | Düşük | Yalnız rapor | Yok | Evet |
| 3 | Raporun eski tablolarını DualStrict ile değiştirmek | Çelişkiyi kaldırır | Düşük–orta | Yalnız rapor | Aktarma hatası | Sayılar hazır |
| 4 | Sağlamlık tablosu ve mm² ölçeği eklemek | Kılavuz maddesi kapanır | Düşük | Yalnız rapor | Yok | Evet |
| 5 | Adil Gabor/GLCM satırı eklemek | Karşılaştırma savunulur | Düşük | Ek deney tablosu | Yok | Evet |
| 6 | Eşiği medyan × 1,15 yapmak | Temas %71 → %85 | Düşük | `fit14` içinde bir satır | Alarm %8 → %17 | Evet, dev 3 kat |
| 7 | İşarete ayrı eşik | Küçük koyu noktalar | Düşük | Skoru ikiye ayırmak | Ek kalibrasyon | Kısmen |
| 8 | Sade DoG + periyot sistemi | Savunması kolay, aynı başarı | Orta | Yeni çekirdek | Yeniden doğrulama | Evet, eşdeğer |
| 9 | Kırışık ve uzun iz dalları | 0005, 0089, 0068, 0069 | Orta–yüksek | Yeni dallar | Aşırı uyum, yeni alarm | Hayır |
| 10 | RAW-FABRID ile dış sınama | Genellik kanıtı | Orta | Yeni kalibrasyon | Zaman | Hayır |

**Teslimden önce 1–5'i yapın.** 6–10 "gelecek çalışma"dır. Algoritma dondurulmuş durumda ve held-out'tan bir gün önce ayar değiştirmek kazancından fazla güven kaybettirir.

**Mevcut sistemde düzeltilebilecekler:** eşik istatistiği, son güç filtresi, işaret ayrımı, sağ kenar desteği. **Yeniden tasarlanması gerekenler:** alan çıkarma, kırışık tespiti, uzun ama zayıf izlerin birleştirilmesi.

---

## 11. Hoca gözüyle

- **Başarılı mı?** Ders projesi olarak evet: tam akış, dört yöntem, düzgün ölçüm, hata analizi. Endüstriyel denetim sistemi olarak hayır.
- **Gerçekten çalışıyor mu?** Evet, yalnız yöntem karşılaştırması değil. 84 sağlam karenin 77'sinde susuyor.
- **Alan amacı?** Teknik olarak hesaplanıyor, doğruluk açısından karşılanmıyor. "Yaklaşık ön plan alanı" denmeli.

**Puan kırılacak yerler**
1. Raporda Tablo 10 ve 11 boş; öğrenci numaraları ve katkı onayları TODO.
2. Rapor içi çelişki: özet dördüncü yöntemi "yan şerit kırpmalı DoG" diye tanıtıyor, sonra DualStrict diyor. **Tablo 4, 7, 8 ve tartışmanın çoğu eski Improved'ı anlatıyor.**
3. Yalnız mikro F1'in öne çıkarılması.
4. Gabor/GLCM'nin zayıf kurulumla karşılaştırılması.
5. Kurallar dev'e göre seçilmişken tarafsız test olmaması.
6. Öğrencinin Fourier, RMS ve periyot kurallarını açıklayamaması. Kılavuza göre bireysel not sıfırlanabilir.

**Canlı demo riskleri.** Kumaş tipi bilinmeyen dış görüntüde yalnız Baseline çalışıyor. İlk açılışta kalibrasyon bekletir; tespit yaklaşık 0,5 sn. Güvenli örnekler: 0016_006_02 (başarı), 0102_010_03 (periyot dalı), 0005_002_01 (dürüst başarısızlık), 0009_000_06 (yanlış alarm).

**Savunmanız gereken kararlar.** Neden AITEX; neden Gabor/GLCM nihai değil; neden düşük alarm noktası seçildi; periyot dalı neden beş örneğe dayanıyor; alan neden güvenilir değil.

---

## 12. Teslim edilebilir mi?

**Bugünkü haliyle hayır, 1–5 tamamlanınca evet.** Engel algoritma değil: final sonucu yok ve rapor güncel sistemi anlatmıyor.

### Bu proje senin kendi üniversite projen olsaydı, mevcut sonuçlarla teslim eder miydin? Etmezsen tam olarak neyi değiştirirdin?

Bu algoritmayla teslim ederdim, bu raporla etmezdim. Son günde şunları yapardım:

1. Algoritmaya **dokunmazdım**. Daha iyi görünen eşik değişikliğini de held-out öncesinde uygulamazdım; kazancı daha çok yanlış alarmla geliyor.
2. Takım arkadaşımla onaylayıp held-out testini **bir kez** koşar, sonucu ne çıkarsa çıksın yazardım.
3. Raporun ana cümlesini değiştirirdim: "Sağlam karelerin %92'sinde alarm vermiyor, kusurlu karelerin %71'inde doğru yere temas ediyor; kusur alanını güvenilir ölçmüyor." Mikro F1'i 010 hariç değeri (0,465) ve makro IoU (0,268) ile yan yana verirdim.
4. Eski Improved tablolarını "geçmiş" ekine taşır, sağlamlık, adil karşılaştırma ve 18 kaçış tablosunu eklerdim.
5. Kalan zamanı 0005, 0052 ve 0009 örneklerini ezbersiz açıklamaya ayırırdım.

Bir haftam daha olsaydı sade DoG + periyot sistemine geçer, kırışık dalını ekler ve RAW-FABRID'de dış sınama yapardım.

---

## Ek: yeniden üretim

MATLAB R2026b, depo kökünden: `addpath('audit/indep16')`, sonra ilgili betik. Ara dosyalar `AUDIT_CACHE` ortam değişkeninin gösterdiği klasöre yazılır.

| Betik | Konu |
|---|---|
| `a1_reproduce`, `a5_metrics` | Yeniden üretim ve tüm metrikler |
| `a4_stages`, `a10_evidence` | Aşama kaybı ve kaçış görselleri |
| `a6_calib`, `a7_cv`, `a11_opcurve` | Kalibrasyon, 3 kat, eşik eğrisi |
| `a8_gtlimit`, `a9_roi_robust`, `a12_perturb` | Etiket sınırı, ROI ve girdi sağlamlığı |
| `c0_sdogcache`, `c1_peaks`, `c2_segment`, `c3_fairtexture` | Sade alternatif ve adil Gabor/GLCM |
| `b1_t2cache`, `b2_t2table`, `b3_channels`, `b4_signs` | T², kanal ve işaret taraması |
