# CENG471 / ID17 — Günlük geliştirme ve devir raporu

**Tarih:** 13 Aralık 2026 (Pazar)  
**Proje:** Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques  
**Ekip:** Zeynep Gerçekdoğan · Duhan Demir  
**Depo:** `CENG471-Fabric-Defect-Detection`  
**Çalışma dalı:** `zeynep`  
**Sunum:** 18 Aralık 2026 · **Final teslim:** 24 Aralık 2026

**Durum:** Step 0–4 deneyleri tamamlandı. Nihai mimari önerildi; ekip onayı, üretim entegrasyonu, GUI doğrulaması ve kör final testi bekliyor.

Bu belge Duhan'ın çalışmayı devralabilmesi için hazırlanmış Türkçe iç ekip devir notudur; İngilizce ders raporunun yerine geçmez. Sayısal değerler 13 Aralık'ta Antigravity tarafından iletilen deney raporlarına dayanır. Bu belge hazırlanırken MATLAB deneyleri yeniden çalıştırılmamış, yerel CSV/MAT/PNG çıktıları bağımsız olarak doğrulanmamıştır. Kaynak ve çıktı yolları son bölümde verilmiştir.

## 1. Günün özeti ve başlangıç durumu

Bugün yeni bir uygulama geliştirmedik. Mevcut dört dedektörlü MATLAB uygulaması, veri hazırlama akışı, GUI, alan analizi, rapor ve sunum taslakları zaten bulunuyordu. Asıl sorun, dedektörlerin kusurları düşük doğrulukla konumlandırması ve alan hesabının güvenilir olmamasıydı. Duhan'ın devir ve denetim çalışmaları üzerinden Zeynep tarafında kontrollü performans iyileştirmeleri yürütüldü. Önce nedenleri belirledik, daha sonra tek tek değişiklikleri ölçtük; hiçbir deneysel değişikliği henüz üretim uygulamasına taşımadık.

| Aşama | Bugün yapılan iş | Sonuç |
|---|---|---|
| Step 0 | Denetim sonuçlarını yeniden üretme ve ölçüm kontrolü | Tamamlandı |
| Step 1 | ROI ve normal referans kalibrasyonu | Yeni güvenli ROI adayı |
| Step 2 | Morfoloji, minimum alan, histerezis ve güven filtresi | Basit son işlem ve alternatifler |
| Step 3 | Çok ölçekli DoG, Fourier, yönsel ve bölgesel doku, Gabor | Fourier–DoG hibrit aday |
| Step 4 | Sınır artefaktı, ROI tamponu, kararlılık ve GLCM | Son mimari önerisi |
| Sonraki | Üretim entegrasyonu, GUI, dondurma, final test | Bekliyor |

Günün başlangıcındaki ortak akış: gri seviye [0,1] dönüşümü ve Gaussian yumuşatma (σ=0,8), dedektör skoru ve eşikleme, disk açma (r=1), kapama (r=2), 8-bağlı minimum alan 20 px, isteğe bağlı ROI v1, bileşen ve alan analizi. Dört dedektör: Baseline (31×31 yerel ortalamadan fark, eşik 0,08), Gabor (12 kanal, z-RMS >3), GLCM (32×32, stride 8, 16 gri seviye, dört yön ortalaması, z-RMS >3) ve Improved (DoG [2,8], iç ROI v2, normal q=0,9999 eşiği).

## 2. Veri ve değerlendirme protokolü

| Veri grubu | Görüntü sayısı | Amaç |
|---|---:|---|
| Kabul edilen toplam veri | 244 | 104 kusurlu, 140 normal |
| Development (dev) | 147 | Yöntem geliştirme ve seçim |
| Normal kalibrasyon | 56 | 7 kumaş türü × 8 normal |
| Development değerlendirme | 91 | 63 kusurlu + 28 normal |
| Held-out test | 97 | 41 kusurlu + 56 normal; henüz açılmadı |

Birincil deneylerde `seed=42`, `audit/cal.csv` ve `audit/eval.csv` ile aynı üyelik kullanıldı. 63 kusurlu değerlendirme görüntüsünde toplam 76 ground truth (GT) bağlı bileşeni ve 83.711 GT pikseli bulunuyor. Kumaş türleri `00–06`. Çoklu tohum deneyleri `[7,19,42,71,101]` yalnızca 147 dev görüntüsü üzerinde gerçekleştirildi; ayrımlar örtüşebilir ve bağımsız final test değildir. Her tohumda normal referans ve değerlendirme grubu ayrıdır.

**Veri güvenliği:** Manifesti dosya yollarına erişmeden `split == "dev"` ile filtrele. GT yalnızca ölçüm ve genel aday seçimi için kullanılabilir; tespit kodunun girdisi olamaz. 97 test görüntüsünü veya maskesini açma, kopyalama, hashleme, önizleme. Gerçek veri üzerinde `prepareDataset` veya `evaluateFinal` çalıştırma. Nihai kör test ancak iki ekip üyesinin açık ortak onayı ve konfigürasyon dondurması sonrasında yapılabilir. Ham veri, maskeler ve üretilen MAT/CSV/PNG dosyaları Git'e eklenmemeli.

### Metriklerin anlamı

| Metrik | Ne ölçer? |
|---|---|
| Overlap (temas) | GT ile en az bir piksel örtüşen kusurlu görüntü sayısı. Alan doğruluğu değildir. |
| IoU | TP / (TP + FP + FN). 0,10 ve 0,50 eşiklerinde görüntü sayısı raporlanır. |
| F1 | 2TP / (2TP + FP + FN). Mikro: 91 görüntünün piksel sayıları havuzlanır. Makro: 63 kusurlu görüntünün F1 ortalaması. |
| Bölge eşleşmesi | 76 GT bileşeni üzerinden 1'e 1 açgözlü maksimum IoU eşleşmesi (eşik 0,10). |
| Normal alarm | 28 normal değerlendirme görüntüsünden nihai maskesi boş olmayanların sayısı. |
| Alan MAE / MedAE | Kusurlu görüntülerde tahmini ve gerçek kusur piksel alanı arasındaki mutlak hatanın ortalaması / medyanı. |
| ±%25 | Mutlak alan hatası GT alanının %25'ini aşmayan kusurlu görüntü sayısı. Tek başına doğru konumu garanti etmez. |
| ROI kaybı | Gerçek GT piksellerinin etkin ROI dışında kalması; tam silinen görüntü/bileşen ayrıca sayılır. |

Tüm birincil metrikler tam çözünürlüklü GT üzerinde değerlendirilir; ROI dışında kalan GT pikselleri değerlendirmeden çıkarılmaz. Boş maske ve tanımsız metrik durumları mevcut `evaluateMetrics` sözleşmesine göre korunmalıdır.

## 3. Step 0 — Başlangıç denetimi ve kök nedenler

Antigravity önce `AI_HANDOVER.md`, `docs/HANDOVER_ZEYNEP.md`, `audit/DENETIM.md` ve kaynak kodu inceledi. Eski denetimdeki dört üretim dedektörü aynı 56/91 ayrımında tekrar ölçüldü. Aşağıdaki dört üretim sonucu arşivle aynı çıktı; ROI A ve Pilot A satırları arşivden alındı, yeniden üretilmiş gibi yorumlanmamalı.

| Yöntem | Mikro F1 | Temas /63 | IoU≥0,10 /63 | Normal alarm /28 | ROI GT kaybı (px) |
|---|---:|---:|---:|---:|---:|
| Baseline | 0,0300 | 50 | 0 | 28 | 0 |
| Gabor | 0,0059 | 18 | 1 | 28 | 0 |
| GLCM | 0,0000 | 0 | 0 | 16 | 0 |
| Improved | 0,0844 | 20 | 12 | 4 | 1.971 |
| Improved + ROI A (arşiv) | 0,1535 | 42 | 32 | 1 | 6.602 |
| Pilot A (arşiv) | 0,2169 | 40 | 38 | 3 | 6.602 |

**Tespit edilen temel problemler:**

- ROI v1 yalnız çok düz kenarları ayırıyor; çizgili zemini kaçırabiliyor. ROI v2 bazen erken duruyor, bazen gerçek kusur piksellerini kesiyor. Eski değerlendirme iç ROI v2'nin kaybını eksik raporluyordu. 3796 px genişliğindeki görüntüde son sütunların atlanması da risk oluşturuyordu.
- ROI A sabit bir genişlik bandında son anormal sütuna kadar kırpıyor; kenarla bağlantı aramıyor. Beş kusurlu görüntüyü ve yedi GT bileşenini tamamen sildi. Pilot A mikro F1'de yüksek olsa da bu nedenle güvenli değil.
- Üretim Improved'daki 71.426 FP pikselinin 69.759'u (%97,7) ilk 512 sütunda. Normal kalibrasyon görüntülerindeki kenar tepkileri kumaşa özel eşiği de yükseltiyor; gerçek kusurlar eşik altında kalıyor.
- Gabor geniş görüntü alanlarında kontrast ve dokuma yönü değişimlerini kusur sanıyor. 12 kanalın RMS birleştirmesi tek yönde güçlü yanıtları seyreltebiliyor. GLCM'de 32×32 pencere ve yön ortalaması küçük kusurları seyreltiyor; normal kenarlar referans varyansını kirletiyor.
- Minimum 20 px bileşen filtresi ve disk açma küçük/ince kusurları silebiliyor. DoG [2,8] parlak iplik kusurunun etrafında hale üretiyor; geniş doku değişimlerinin içini ise algılayamıyor.

**Çıktı:** Step 1 deney paketindeki `original_reproduction.csv` ve ayrıntılı etkin ROI/region/area metrikleri. Böylece sonraki iyileştirmeleri aynı ölçüm temeline oturttuk. [S0, S1]

## 4. Step 1 — ROI ve normal kalibrasyonu

**Amaç:** Kumaş dışındaki alanı güvenli şekilde ayırmak ve normal referans eşiklerinin arka plan yüzünden bozulmasını önlemek.

### Uygulanan yöntem

Yeni Edge-Connected ROI görüntüyü 8 yatay banda ayırıyor. Her bandın sütun ortalaması, standart sapması ve yatay/dikey gradyanları 17 px hareketli ortalama ile yumuşatılıyor. Merkezdeki %45–85 aralığından medyan normal doku istatistikleri elde ediliyor. En az 6/8 bandın mutabakatı, kenara bağlantı (dış 16 sütun), 32 ardışık normal sütun ve 24 px geçiş tamponu kullanılıyor. Şüpheli durumda muhafazakâr davranılıyor. Orijinal ROI ve yeni ROI ayrı ayrı test edildi.

Robust DoG kalibrasyonunda kumaş başına sekiz normal görüntünün her birindeki üst kuyruk q=0,9999 değeri alınarak `T = median(q_j) + 1.5 × max(1.4826 × MAD(q_j), 1e-4)` hesaplandı. MAD medyandan mutlak sapmaların medyanıdır. Gabor/GLCM için kanal bazlı medyan ve MAD alternatifleri denendi. Bu değişikliklerin etkisini görmek için A/B/C/D karşılaştırması yapıldı; filtreler ve morfoloji sabit tutuldu.

| Improved konfigürasyonu | Temas /63 | IoU≥0,10 /63 | Mikro F1 | Makro IoU | Normal alarm /28 | Alan MAE (px) |
|---|---:|---:|---:|---:|---:|---:|
| A: Eski ROI + eski kalibrasyon | 20 | 12 | 0,0844 | 0,056 | 4 | 2.010 |
| B: Yeni ROI + eski kalibrasyon | 45 | 30 | 0,1140 | 0,170 | 1 | 2.421 |
| C: Eski ROI + robust kalibrasyon | 21 | 13 | 0,0777 | 0,066 | 5 | 1.806 |
| D: Yeni ROI + robust kalibrasyon | 42 | 31 | 0,1209 | 0,170 | 2 | 2.187 |

B ve D, ROI'nin hem kalibrasyon hem tespit sırasında kullanılmasının önemini gösterdi. Yalnız yeni kalibrasyon ROI'si ile 45 temas ama 15/28 alarm; yalnız yeni tespit ROI'si ile 20 temas ve 1/28 alarm elde edildi. Her iki aşamada temiz ROI kullanınca bu iki sorun arasında daha iyi denge sağlandı. Örnek: Fabric 00 DoG eşiği 0,24768'den B'de 0,04931'e düştü; Fabric 04'te 0,29655'ten 0,06316'ya.

| ROI yöntemi | Dışlanan GT (px) | GT kapsama | Tam silinen görüntü / bileşen |
|---|---:|---:|---:|
| Tam görüntü | 0 | %100 | 0 / 0 |
| ROI v1 | 0 | %100 | 0 / 0 |
| ROI v2 | 1.971 | %97,65 | 0 / 0 |
| ROI A | 6.602 | %92,11 | 5 / 7 |
| Step 1 yeni ROI | 3.556 | %95,75 | 0 / 0 |
| Yeni ROI + GLCM tam pencere desteği | 4.011 | %95,21 | 0 / 0 |

Yeni ROI tarihsel ROI A'nın sildiği beş örneği tamamen korudu. Ancak dört Fabric 03 görüntüsünde kısmi kayıp devam etti; bu nedenle "ROI kaybı sıfır" denemez. Baseline mikro F1 0,0300 → 0,0603; IoU≥0,10 0 → 22/63. GLCM B'de temas 0 → 27/63 olsa da IoU≥0,10 hâlâ 0. Gabor'da geniş FP sorunu sürdü; MAD ölçeğinin sabit z=3 ile kullanılması bazı yöntemlerde alarmı artırdı.

**Karar:** B ana araştırma adayı, D alternatif; ikisi de Step 2'ye taşındı. En önemli yeni bulgu: B'nin ham maskesi 20 px altındaki 10 kusurun tamamıyla temas ediyor fakat bazıları son işlemde siliniyor.

**Dosyalar:** `experiments/step1_roi_ablation/` (9 MATLAB dosyası ve README; `detectEdgeConnectedROI`, `calibrateStep1`, `runDetectorStep1`, `evaluateMetricsStep1`, `runStep1Ablation`, `testStep1Synthetic` vb.). 9 CSV, 13 PNG, `step1_references.mat`. 15/15 sentetik test. Step 1 raporu `checkcode` için 8 dosya bildirirken dosya listesi 9 MATLAB dosyası içeriyor; teslim öncesi tüm dosyalar yeniden kontrol edilmeli. [S1]

## 5. Step 2 — Son işlem ve küçük kusur kurtarımı

**Amaç:** Dedektörün ham aşamada bulduğu kusurları kaybetmeden normal doku gürültüsünü elemek. DoG [2,8], ROI ve B/D kalibrasyonları donduruldu. E00 ile önceki sonuçlar birebir yeniden üretildi.

| Config B aşaması | Temas /63 | TP (px) | FP (px) |
|---|---:|---:|---:|
| Ham eşikleme | 59 | 11.823 | 145.353 |
| Açma r=1 | 59 | 10.949 | 119.118 |
| Kapama r=2 | 59 | 11.440 | 127.730 |
| Minimum 20 px | 45 | 10.738 | 93.987 |

B'de 14, D'de 17 kusurlu görüntünün teması alan filtresinde kayboldu. Açma bazı bileşenleri küçültüp alan filtresine takılmasına yol açtı. Kapama 8.612 FP pikseli ekledi (B aşama karşılaştırması). `0030`, `0032`, `0033`, `0109`, `0094`, `0092` örneklerinde nedenler ayrı incelendi.

| Deney | Bulgu | Karar |
|---|---|---|
| Açmayı kapat | B: temas 45→47, alarm 1→3 | Kullanılabilir |
| Min alan 20→10 | B/open1: temas 45→56, alarm 1→10 | Tek başına reddedildi |
| Min alan 5 veya 0 | B/open1: alarm 22 veya 26 | Reddedildi |
| Kapamayı kapat | Hale ve gereksiz birleşme azalıyor | Kullanılabilir |
| Histerezis | Daha fazla temas; düşük eşik gürültüyü büyütüyor | Alternatif |
| Güven-duyarlı filtre | Küçük güçlü bileşenleri seçiyor; mevcut DoG'da alarmlar artıyor | Yeni skorla tekrar dene |
| Şekil kontrolü | Basit yöntemden üstün değil | Reddedildi |

Histerezis `imreconstruct(highMask, lowMask, 8)` ile güçlü tohumlara bağlı zayıf bölgeleri korur. ConfC8, alan eşiğinden küçük bileşenlerin göreli tepe ve ortalama anomali skorlarını da değerlendirir. Bunlar kusur olasılığı değil, normal eşiğe göre skor oranlarıdır. DoG [2,8] altında gerçek küçük kusurlar ve normal beneklerin alan/tepe oranları örtüşüyor; son işlem tek başına sorunu çözemez.

| Aday | Temas /63 | IoU≥0,50 /63 | Mikro F1 | Makro IoU | Normal alarm /28 | Küçük temas /10 |
|---|---:|---:|---:|---:|---:|---:|
| D_P0 (Step 1 D) | 42 | 8 | 0,1209 | 0,170 | 2 | 6 |
| D_P1 | 44 | 10 | 0,1183 | 0,180 | 2 | 7 |
| D_P3 (ConfC8) | 46 | 8 | 0,1212 | 0,186 | 5 | 8 |
| D_P4b (histerezis) | 50 | 8 | 0,1101 | 0,195 | 4 | 9 |
| B_P4b (histerezis) | 53 | 7 | 0,1021 | 0,201 | 7 | 10 |

**Karar:** D_P1 geçici ana aday (open=0, close=0, minArea=20, histerezis/güven/şekil kapalı), D_P4b yüksek duyarlılık alternatifi (high=1,25×T, low=0,85×T, open=0, close=2, min20). D_P1 düşük alarmı korurken IoU≥0,50 8→10, alan MAE 2.187→2.142 px oldu. Mikro F1 az miktarda geriledi. Step 3'te skorun kendisini iyileştirmeye karar verdik.

**Dosyalar:** `experiments/step2_postprocessing/` (5 MATLAB dosyası, README; `postprocessStep2`, `runStep2Ablation`, `testStep2Synthetic` vb.). 11 CSV, 11 PNG. 18/18 sentetik test, 5/5 dosyada sıfır checkcode uyarısı raporlandı. [S2]

## 6. Step 3 — Dedektörün anomali skorunu iyileştirme

**Amaç:** Normal dokuma dokusunu gerçek kusurlardan ayırmak. Step 2 D_P1 ve alternatifleri yeniden üretildi. Başlangıçta son işlem sabit tutuldu; yalnız en iyi skorlar için sınırlı son işlem karşılaştırması yapıldı.

| Araştırma | Ölçülen bulgu | Karar |
|---|---|---|
| İnce DoG [1,3] | 6/63 temas; `0016_006_02` IoU 0,457, FP 601 | Tek başına yetersiz |
| Geniş DoG [4,12] | 49/63 temas, 10/28 alarm; max kalibrasyonla 2 alarm, 41 temas | Alternatif kontrol |
| DoG [6,18] | 13/28 alarm; MAE 7.308 | Reddedildi |
| Multi-scale DoG RMS [1,3]+[2,8] | Mikro F1 0,1406, 0/28 alarm fakat 26/63 temas | Dengeli aday değil |
| Fourier F2 + Min20 | 26/63 temas, 0/28 alarm; MAE 1.489 | Temiz skor; düşük duyarlılık |
| Fourier F2 + Min10 | 43/63 temas, 3/28 alarm; küçük 9/10 | Hızlı tek dedektör |
| Yönsel filtre | Birleşik yatay/dikey IoU≥0,10 12/63 | Reddedildi |
| Bölgesel periyodik enerji | `0102` için 8.220 TP, 0 FP, IoU 0,269; genel FP çok yüksek | Tek başına reddedildi |
| Kontrast-normalize Gabor | Bazı geniş FP'ler azaldı; açısal kaymada hâlâ yüzbinlerce FP | İleri araştırma durduruldu |

Normal kalibrasyon yamalarının FFT spektrumlarında 4,2–6,4 px dalga boyuna karşılık gelen belirgin dokuma tepeleri bulundu. Fourier yöntemi kumaşa özel normal PSD modelinden kararlı periyodik tepe çiftlerini öğreniyor, 2B FFT'de eşlenik-simetrik Gaussian notch maskesi ile dokumayı bastırıyor ve ters FFT ile artık görüntü elde ediyor. Yansıtmalı padding sınır etkisini azaltıyor. F2, artık görüntüye σ=1 Gaussian yumuşatma uygulanıp mutlak değer alınmasıdır. Bu işlem normal iplik tekrarını azaltır fakat bazı gerçek kusur enerjilerini de bastırabilir.

Fourier F2 ve DoG [2,8] skorları kendi normal eşiklerine göre normalize edildi. RMS birleşimi `sqrt((Z_Fourier^2 + Z_DoG^2)/2)` ve Max birleşimi ayrı ayrı denendi. Birleşik skor normal görüntüler üzerinde tekrar kalibre edildi. ConfC8 güçlü küçük bileşenleri korumak için yeniden denendi; artık daha temiz bir anomali haritası olduğu için Step 2'ye göre daha iyi denge sağladı.

| Aday | Temas /63 | IoU≥0,10 /63 | Mikro F1 | Makro IoU | Normal alarm /28 | Alan MAE (px) |
|---|---:|---:|---:|---:|---:|---:|
| Step 2 D_P1 | 44 | 31 | 0,1183 | 0,180 | 2 | 2.142 |
| Hybrid RMS + ConfC8 | 45 | 35 | 0,1258 | 0,203 | 3 | 1.898 |
| Hybrid Max + ConfC8 | 48 | 37 | 0,1159 | 0,209 | 4 | 2.257 |
| Hybrid RMS + Min10 | 51 | 37 | 0,1156 | 0,203 | 5 | 2.143 |
| Fourier F2 + Min10 | 43 | 32 | 0,0987 | 0,175 | 3 | 1.939 |

RMS+ConfC8 küçük kusur temasını 7/10→9/10, küçük kusur ortalama IoU'yu 0,218→0,309 yaptı. `0016_006_02` FP 6.066→5.525, IoU 0,273→0,297. `0102_010_03` ise dengeli hibritte 0 TP kaldı. Beş farklı dev seed'de hibrit IoU≥0,10 ortalaması 35,2±1,5, küçük temas 9,2±0,4; normal alarm 4,2±3,0 (0–8). Kararlılık sorunu sürüyor.

**Gabor karşılaştırması:** Önceki P04-R yeniden ölçüldü: 6/63 temas, 6/63 IoU≥0,10, 1/63 IoU≥0,50, mikro F1 0,1191, makro IoU 0,037, 8/28 alarm, MAE 1.373 px. Orijinal Gabor 18 temas, 1 anlamlı IoU, 28 alarm ve 83.462 px MAE. P04-R çok daha az FP üretse de 57/63 kusurlu görüntüyü kaçırıyor. Karşılaştırma yöntemi olarak P04-R daha uygun; üstün genel tespit algoritması olarak sunulmamalı.

**Karar:** Fourier–DoG RMS + ConfC8 dengeli aday, Max alternatif, D_P1 muhafazakâr yedek. Geniş `010` kusurları, sınır FP'leri ve kalibrasyon kararlılığı Step 4'e bırakıldı.

**Dosyalar:** `experiments/step3_detector_improvement/` (9 MATLAB dosyası + README; `fourierWeaveModel`, `computeStep3Score`, `calibrateStep3`, `runStep3Ablation` vb.). 15 CSV, 11 PNG, `step3_shortlist_references.mat`, `e07_gabor_results.mat`. 17/17 sentetik test, 9/9 checkcode temiz. [S3]

## 7. Step 4 — Son hedefli deneyler ve mimari önerisi

**Amaç:** Yeni bir geniş araştırma paketi başlatmadan çözülmemiş sorunlara bakmak ve üretime taşınacak yöntemleri seçmek. Step 3'ün dört ana adayı yeniden doğrulandı; eşik farkı sıfır olarak raporlandı.

### E01: Büyük doku kusurları

Periyodik/toplam yerel enerji oranı ve görüntü içi medyan-normalizasyon denendi. `0102_010_03` (30.545 GT px) üzerinde R5, 12.300 TP, 0 FP ve IoU 0,403 üretti. Ancak `0025_019_02` ve `0085_030_02` gibi görüntülerde dokuma eğilmesine tepki vererek yüzbinlerce FP üretti; diğer dört `010` görüntüsünde TP sıfır kaldı. Hibrite kapılı olarak eklenmesi mikro F1'i 0,1258→0,0534, MAE'yi 1.898→9.290 px yaptı. **Bölgesel dal üretime alınmayacak.**

### E02: ROI geçiş tamponu

| Tampon | Dışlanan GT (px) | D_P1 alarm /28 | Hybrid alarm /28 |
|---|---:|---:|---:|
| 0 px | 2.027 | 5 | 8 |
| 12 px | 2.731 | 5 | 6 |
| 24 px | 3.556 | 2 | 3 |

Daha dar tampon daha fazla GT koruyor ancak normal referansı ve kenar tepkisini kötüleştiriyor. **24 px korunacak.** Kısmi GT kaybı dürüstçe raporlanacak.

### E03: Genel, simetrik sınır iyileştirmesi

Dış 16 sütunun tamamında en az 6/8 bandın düşük mikro-dokuma ölçütünü (`hGrad < 0.45×refHGrad`, `vGrad < 0.55×refVGrad`) sağlaması ve sütun parlaklık kaymasının 0,08'den büyük olması koşulu eklendi. İki kenara aynı kural uygulanıyor; 32 ardışık normal sütun ile durma şartı korunuyor. Sabit kumaş kodu veya görüntü kimliği kullanılmıyor.

147 dev görüntüsünde yalnızca beş çizgili sol sınırda tetiklendiği raporlandı. Sağ kenarda ve normal kalibrasyonda değişiklik olmadı. Fabric 01 ilk-512 FP 33.975→15.648 px (%53,9 azalma). Beş tarihsel ROI A kaybı örneğinin tümü %100 korunuyor; 0 ek GT kaybı, 0 tamamen silinen görüntü veya bileşen. Toplam kısmi kayıp yine 3.556 px (%95,75 GT kapsama). **Bu kural kabul edildi.**

### E04: Kalibrasyon ve alarm kararlılığı

LOO (bir normal kalibrasyon görüntüsünü sırayla dışarıda bırakma) eşik değişim katsayısı kumaşlar ortalamasında %2,61; Fabric 04'te %13,19. k=2,5 ve daha sıkı güven oranları alarm yayılımını azalttı ancak küçük kusur kurtarımı ve IoU≥0,10 sayısı düştü. Normal-maksimum kalibrasyonu seed 42'de mikro F1 0,1552 ve 1/28 alarm üretse de yalnız 24/63 IoU≥0,10 ve 4/10 küçük temas sağladı. **k=1,5 ve ConfC8 dengeli adayda korunacak.** Daha kararlı D_P1 yedek olarak kalacak.

### E05: Sınırlı GLCM iyileştirmesi

| GLCM | IoU≥0,10 /63 | Mikro F1 | Normal alarm /28 | MAE (px) | MedAE (px) |
|---|---:|---:|---:|---:|---:|
| Step 1 temiz ROI, W32/z3 | 0 | 0,0105 | 11 | 80.760 | 3.283 |
| W32 RobustMax | 0 | — | 1 | 80.084 | — |
| W16/stride4 RobustMax | 9 | 0,0244 | 5 | 20.343 | 380 |
| W16 yönsel RobustMax | 2 | 0,0180 | 3 | — | 236 |

W16 daha iyi konumlandırıyor, alan hatasını azaltıyor; yine de blok temelli ve Hybrid'in çok gerisinde. Antigravity güncellemeyi isteğe bağlı önermişti; ekip devir önerimiz, ölçülmüş W16 sürümünü bağımsız GLCM seçeneği olarak kullanmak ve Hybrid'e eklememek. Tam eşik, pencere desteği, özellik ve son işlem ayarları `runGLCMStep4.m` ve deney konfigürasyonundan alınmalı.

### E06–E07: Nihai adaylar ve kararlılık

| Step 4 aday | Temas /63 | IoU≥0,10 /63 | IoU≥0,50 /63 | Mikro F1 | Makro IoU | Alarm /28 | MAE (px) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Hybrid RMS + ConfC8 | 45 | 36 | 8 | 0,1426 | 0,207 | 3 | 1.666 |
| Hybrid Max + ConfC8 | 48 | 38 | 9 | 0,1327 | 0,213 | 4 | 1.939 |
| D_P1 (DoG) | 44 | 32 | 10 | 0,1346 | 0,186 | 2 | 1.854 |
| Fourier F2 + Min10 | 43 | 33 | 8 | 0,1098 | 0,177 | 3 | 1.771 |
| Hybrid k=2,5 + ConfC8 | 40 | 32 | 8 | 0,1475 | 0,186 | 3 | 1.551 |

Yeni sınır kuralı bütün finalistlere uygulandı. Beş seed'de dengeli Hybrid mikro F1 0,1424±0,0031, IoU≥0,10 36,2±1,5, makro IoU 0,209±0,012, küçük temas 9,2±0,4, normal alarm 4,2±3,0 (0–8). Step 4 D_P1 mikro F1 0,1370±0,0033, IoU≥0,10 31,4±0,5, makro IoU 0,179±0,004, küçük temas 5,8±1,1, normal alarm 2,0±1,0 (1–3). Hibrit daha duyarlı; DoG yedek daha kararlı.

**Dosyalar:** `experiments/step4_final_refinement/` (8 MATLAB dosyası, `README.md`, `FINAL_CANDIDATE_RECOMMENDATION.md`). 16 CSV, 6 PNG, `step4_shortlist_references.mat`. 15/15 yeni sentetik test; 8/8 checkcode temiz. [S4]

## 8. Toplu gelişim ve nihai karar gerekçesi

Aşağıdaki tablo seçilmiş aşama referanslarını karşılaştırır; her satır bir öncekinin üretime alınmış hali değildir. Bütün değerler development ölçümleridir.

| Aşama / aday | Temas /63 | IoU≥0,10 /63 | IoU≥0,50 /63 | Bölge /76 | Mikro F1 | Makro F1 | Makro IoU | Alarm /28 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| İlk Improved | 20 | 12 | 2 | 21 | 0,0844 | 0,086 | 0,056 | 4 |
| Step 1 D | 42 | 31 | 8 | 39 | 0,1209 | 0,243 | 0,170 | 2 |
| Step 2 D_P1 | 44 | 31 | 10 | 41 | 0,1183 | 0,257 | 0,180 | 2 |
| Step 3 RMS | 45 | 35 | 8 | 44 | 0,1258 | 0,290 | 0,203 | 3 |
| Step 4 RMS | 45 | 36 | 8 | 44 | 0,1426 | 0,295 | 0,207 | 3 |
| Pilot A (güvensiz) | 40 | 38 | 11 | — | 0,2169 | — | — | 3 |

| Metrik | İlk Improved | Step 4 RMS | Değişim |
|---|---:|---:|---|
| Temas | 20/63 (%31,7) | 45/63 (%71,4) | +25 görüntü; başarı doğruluğu değil |
| IoU ≥ 0,10 | 12/63 | 36/63 | 3 kat |
| IoU ≥ 0,50 | 2/63 | 8/63 | 4 kat |
| Mikro F1 | 0,0844 | 0,1426 | Yaklaşık %69 göreli artış |
| Makro IoU | 0,056 | 0,207 | Yaklaşık 3,7 kat |
| Küçük kusur teması | 1/10 | 9/10 | +8 görüntü |
| Alan MAE | 2.010 px | 1.666 px | %17,1 azalma |
| Medyan alan hatası | 301 px | 188 px | %37,5 azalma |
| ±%25 alan sınırı | 1/63 | 7/63 | +6 görüntü |
| Normal alarm | 4/28 | 3/28 | -1 görüntü |
| ROI GT kaybı | 1.971 px | 3.556 px | Artış; sınırlılık |

### Önerilen teslim mimarisi (onay ve entegrasyon bekliyor)

| Bileşen | Öneri | Neden? |
|---|---|---|
| Baseline | 31×31 yerel ortalama farkı, eşik 0,08 + Step 4 ROI | Sade klasik referans. Step 1 ROI faydası ölçüldü; Step 4 uyarlaması üretimde doğrulanmalı. |
| Gabor | P04-R Revised | Orijinale göre çok daha az FP ve daha iyi mikro F1; duyarlılığı düşük olduğundan karşılaştırma yöntemi. |
| GLCM | Step 4 W16, stride 4, RobustMax | W32'den daha iyi konumlandırma ve alan hatası; bağımsız karşılaştırma yöntemi. |
| Improved | Step 4 Hybrid Fourier–DoG RMS + ConfC8 | En dengeli genel aday: küçük kusur, konum, alan, alarm ve hız arasında iyi denge. |
| ROI | Step 4 muhafazakâr kenar bağlantılı ROI, 24 px tampon | Kenar FP'sini güvenli biçimde azaltıyor. Gabor'un ölçülmüş kendi ROI'si korunmalı. |
| Kalibrasyon | Kumaş ve yöntem bazlı normal referans | Uyumsuz eşik/MAT kullanılmaz; hibrit füzyon yeniden kalibre edilir. |
| Postprocessing | Yöntem bazında ölçülmüş ayarlar | Ortak ayar zorlaması sonuçları bozabilir. |
| Alan/ölçüm | Mevcut `analyzeDefects`, `evaluateMetrics` | 8-bağlı bileşen, bbox, piksel alanı ve mevcut metrikler. |
| GUI | Dört mevcut seçenek korunur | Fourier Improved'ın içine girer; deneysel yöntem yığını eklenmez. |

RMS neden Max yerine seçildi? Seed 42'de RMS 3/28 alarm, 0,1426 mikro F1 ve 1.666 px MAE ile Max'in 4/28, 0,1327 ve 1.939 px sonuçlarına göre daha dengeli. Max 38/63 anlamlı IoU ile daha duyarlı, ancak varsayılan olarak gerekli değil. DoG D_P1 niçin yedek? Beş tohumda daha düşük alarm yayılımı, 10/63 yüksek IoU ve daha sade/hızlı uygulama; küçük kusur duyarlılığı daha düşük. k=2,5 en yüksek Step 4 mikro F1'i verse de anlamlı IoU ve küçük kusur performansını düşürüyor. Pilot A'nın mikro F1'i yüksek, ama 5 görüntü ve 7 bileşeni ROI ile tamamen sildiği için reddedildi. Bölgesel dalın tek büyük kusurda kazancı genel FP maliyetine değmiyor. GLCM ve Gabor hibrite dahil edilmemeli.

**Nihai öneri:** `E06_S4_BoundRef_Hybrid_RMS_ConfC8`. Bu bir mühendislik tercihi, her metrikte mutlak kazanan değil. Duhan ile ortak onay alındıktan sonra entegrasyon yapılmalı. GLCM güncellemesi ve Baseline ROI uyarlaması için üretim/deney eşleşmesi özellikle kontrol edilmeli. Ek geniş algoritma araması önerilmiyor.

## 9. Üretime aktarılacak Improved yapılandırması

| Parça | Parametre / değer |
|---|---|
| Preprocessing | Gri seviye [0,1], Gaussian σ=0,8; deneydeki padding ve veri tipi korunur. |
| ROI | 8 bant, 6/8 oy, smooth=17, core=[0.45,0.85], flatStd=0.20, bgH=0.30, bgV=0.55 |
| ROI yeni çizgili sınır | stripedH=0.45, stripedV=0.55, meanShift=0.08, seed=16, normalRun=32 |
| ROI güvenlik | tampon=24, maxTrim=0.35; diğer güvenlik/transition ayarları deney konfigürasyonundan eksiksiz alınır. |
| Fourier | K=8, tile=256, pad=32, dcExcl=0.035, notchSigma=0.025, dcSigma=0.012, smooth=1.0 |
| DoG | σ=[2,8] |
| Füzyon | İki normalize skorun RMS'i; birleşik normal eşik yeniden hesaplanır. |
| Robust kalibrasyon | q=0.9999, k=1.5 MAD; 56 normal, kumaş başına 8; ölçek tabanı deneyle aynı. |
| Son işlem | opening=0, closing=0, standardMinArea=20, smallMinArea=10, peakRatio≥1.35, meanRatio≥1.18 |
| Histerezis/şekil | Kapalı |

Bu liste ana parametreleri içerir; tüm küçük ayrıntıların kaynağı `defaultStep4Config.m`, `defaultStep3Config.m`, `defaultStep1ROIConfig.m`, `postprocessStep2.m` ve kayıtlı referans metadata'sıdır. Elle tahmin edilen bir ayarla üretim kodu oluşturulmamalı.

**Akış:** Görüntü → preprocessing → etkin ROI → Fourier artık skoru ve DoG skoru → normalize RMS → normal kalibre eşik → ham maske → 8-bağlı bileşen filtresi → tam boyutlu nihai maske → alan/bbox. En az 20 px bileşen veya 10–19 px olup hem peak/T ≥ 1,35 hem mean/T ≥ 1,18 koşulunu sağlayan bileşen korunur. Tam eşik karşılaştırma operatörü ve skor tanımı gerçek deney koduyla birebir olmalı.

Gabor P04-R ayarları: Gaussian OFF, λ=[4,8,16], yönler=[0,45,90,135], arithmetic mean, eşik=5, kendi `detectFabricROI` politikası, post=[1,2,20]. Kendi `selectedCfg` ve `gaborReference_revised.mat` uyumu korunmalı. Step 4 ROI ile değiştirilirse ayrı doğrulama gerekir. GLCM'de etkin destek yalnız ROI içinde kalan geçerli pencerelerdir; olası ek GT kaybı ayrıca ölçülmelidir.

## 10. Test durumu — GUI'den denedik mi?

**Hayır: 13 Aralık'taki yeni Step 1–4 algoritmaları mevcut GUI üzerinden çalıştırılmadı.** Deneyler izole MATLAB fonksiyonları ve toplu dev değerlendirmesiyle gerçekleştirildi. GUI zaten başlangıçta mevcuttu, fakat yeni yöntemler henüz `src/` veya `app/` içine taşınmadı. Bu nedenle bugünkü sonuçlar GUI'de doğrulanmış değildir. Step 1 raporunda Java runtime eksikliği nedeniyle `testGui` durdu; sonraki headless MATLAB oturumlarında GUI testi çalıştırılmadı. Mevcut GUI'nin hiç test edilmediğini söylemek de doğru olmaz; bugün yeni algoritmalar için başarılı GUI testi kanıtı yok.

| Kontrol | Bildirilen durum |
|---|---|
| `verifyEvidence` | PASS |
| Step 1 sentetik | 15/15 PASS |
| Step 2 sentetik | 18/18 PASS |
| Step 3 sentetik | 17/17 PASS |
| Step 4 sentetik | 15/15 PASS |
| Toplam yeni sentetik | 65/65 PASS (raporlanan) |
| Step 4 checkcode | 8/8 dosyada 0 mesaj |
| `git diff --check` | 0 hata (ajan raporu) |
| Üretim/deney eşdeğerliği (entegrasyon sonrası) | Bekliyor |
| GUI otomatik + manuel demo | Bekliyor |
| Nihai held-out test | Bekliyor / kapalı |

### GUI doğrulama planı (entegrasyon sonrası)

Java açık yeni MATLAB R2026b masaüstü oturumu kullan. Önce gerçek veri ağacı dışında geçici sentetik projede güvenli GUI regresyonunu çalıştır. `AI_HANDOVER.md`, `audit/README.md` ve test kaynaklarını kontrol et; gerçek ağaçta `testGui` engellenmiş dosya kopyalayabildiği için doğrudan çalıştırma. Devirde belirtilen `addpath('audit'); checkHandover(true)` yalnız izole güvenli koşulda ve kaynak kontrolü sonrası kullanılmalı. Testler gerçek held-out dosyalarına erişmemeli. Manuel test için manifestten dev üyeliği doğrulanmış örnekleri seç.

| ID | GUI testi / adımlar | Beklenen sonuç |
|---|---|---|
| GUI-01 | Uygulamayı başlat; dört yöntemi seç | Baseline, Gabor, GLCM, Improved seçilebilir; açılış hatası yok |
| GUI-02 | Her yöntemde normal dev görüntüsü çalıştır | Hata yok; maske/alan/region değerleri aynı üretim fonksiyonunun CLI çıktısıyla eşleşir |
| GUI-03 | `0033_019_02` gibi küçük kusur seç | Improved sonucu deney referansıyla eşleşir; küçük kusur gösterimi doğru |
| GUI-04 | `0016_006_02` çalıştır | Maske ve bbox orijinal konumda; alan değeri CLI ile aynı |
| GUI-05 | `0094_027_05` (3796 genişlik) çalıştır | Boyut korunur, sütun kaybı veya kayma yok |
| GUI-06 | `0006_002_01`, `0091_030_01` gibi sınır vakaları | ROI ve maske doğru yerleşir; deney sonucuyla aynı |
| GUI-07 | `0102_010_03` zor örneğini çalıştır | Bilinen başarısızlık dürüstçe görünür; sahte başarı veya manuel maske yok |
| GUI-08 | Görüntü/yöntem değiştir, yeniden çalıştır | Eski maske/alan ekranda kalmaz, güncel sonuç gösterilir |
| GUI-09 | Geçersiz giriş, iptal, eksik/uyumsuz referans | Açıklayıcı hata, çökme veya sessiz yanlış eşik kullanımı yok |
| GUI-10 | Maskeyi ve alanı denetle (varsa dışa aktarımı da) | `nnz(mask)`, bölge alanları, yüzdelik ve bbox tutarlı; ROI dışı tahmin yok |

Her test için gerçek/ beklenen sonuç, PASS/FAIL, görüntü ID'si, yöntem, konfigürasyon ve hata notu kaydedilmeli. Görsel olarak iyi görünen bir örnek yeterli değildir; tam maske ve sayısal değer eşleşmesi aranmalı. Normal örneğin mutlaka boş maske vermesi beklenmez; ölçülmüş yanlış alarmlar varsa onlar kaydedilir. Ekran görüntüleri yalnız dev örneklerinden alınmalı, test görüntülerinden değil.

## 11. Duhan için devralma ve sonraki adımlar

### Önce güncel dal ve deneyleri al

- [ ] GitHub Desktop'ta `zeynep` ve `main` durumunu, son commit'i ve yerel değişiklikleri kontrol et. Başkasının yerel çalışmasını silme. Step 4 raporundaki son commit `1bd5eb1`, Step 4 klasörü ise untracked idi; sonradan commit/push yapılmış olabilir, teyit et.
- [ ] `AI_HANDOVER.md`, `docs/HANDOVER_ZEYNEP.md` ve `audit/README.md` oku. Bugünkü rapor eski devir durumunu günceller, veri güvenliği kurallarını kaldırmaz.
- [ ] Step 1–4 README ve `experiments/step4_final_refinement/FINAL_CANDIDATE_RECOMMENDATION.md` dosyalarını oku. İki ekip üyesi nihai aday ve parametreler üzerinde anlaşmalı.
- [ ] `results/` Git dışında olduğundan CSV/PNG/MAT paketlerini gerekirse güvenli ekip paylaşımı ile al veya yalnız dev üzerinden yeniden üret. Ham veri ve held-out'u Git'e koyma. Mevcut yerel manifest/maskeleri gereksiz yere yeniden üretme.

### Step 5 — Minimal üretim entegrasyonu

- [ ] Yalnız yeniden kullanılabilir algoritma çekirdeklerini `src/` içine sade ve okunur biçimde taşı: Step 4 ROI, Fourier dokuma baskılama, Improved skor ve tespit; gerekli kalibrasyon ve konfigürasyon değişiklikleri. Deney koşucuları ve rapor üreticileri üretime kopyalanmasın.
- [ ] `defaultConfig.m`, `runDetection.m`, `improvedScore.m`, `detectImproved.m`, `calibrateImproved.m`, `postprocessMask.m` ve GLCM/Gabor ilgili fonksiyonlarının çağrı sözleşmelerini incele. Ortak arayüz ve mevcut GUI akışı korunmalı. Eski ve yeni ROI üst üste uygulanmasın.
- [ ] Baseline Step 4 ROI ile yeni dev ölçümü yap; P04-R Gabor'u kendi ayarlarıyla; W16 GLCM'yi kendi referans, ROI desteği ve son işlem ayarlarıyla taşı. Yeni ortak ayarlar bütün yöntemlere zorla uygulanmasın.
- [ ] Aynı 56/91 dev ayrımında seçilen deneysel sonuçlarla üretim sonuçlarını eşleştir. Özellikle Improved RMS+ConfC8 için aynı ROI, skor, eşik, ham/nihai maskeler, TP/FP/FN, IoU, alan ve bbox. Fark varsa açıklayıp düzelt; yeni algoritma araması başlatma.
- [ ] Kalibrasyonun yeni kurulumda yeniden üretilebilir olmasını sağla; eski uyumsuz MAT dosyaları sessizce yüklenmesin. Gerekli normal referans kimlikleri, parametreler ve model sürümü doğrulansın.
- [ ] Üretim regresyon testlerini ve yeni uyumluluk testlerini çalıştır; `checkcode` tüm değişen dosyaları kapsasın. Tüm mevcut dosya değişiklikleri ekipçe gözden geçirilsin.

### Step 6–9 — Doğrulama ve teslim

- [ ] Step 6: GUI otomatik/manuel kontrol planını uygula. Dev üzerinden dört dedektör karşılaştırmasını ve canlı demo senaryosunu doğrula.
- [ ] Step 7: İki üye birlikte algoritma, ROI, kalibrasyon, eşikler, son işlem, sürüm ve referans üyeliğini dondurup commit'i kaydet. Ayrı ortak onay sonrası 97 held-out örneğinde tek seferlik gerçek final değerlendirmesi yap. Sonuçları gördükten sonra eşik seçme veya tekrar tekrar test setine göre ayar yapma.
- [ ] Step 8: İngilizce mevcut rapor ve sunumu ölçülmüş final sonuçları, uygun dev ablasyonları, başarısız deneyler, sınırlılıklar, katkılar ve gerçek AI kullanım açıklamasıyla güncelle. Sunum 18 Aralık; teslim 24 Aralık. Rapor ve GUI hazır taslaklarını gereksiz yere baştan yazma.
- [ ] Step 9: Nihai kod üzerinden iki kişinin de açıklayabileceği teknik çalışma rehberi oluştur; Fourier, DoG, Gabor, GLCM, ROI, MAD, RMS, bağlı bileşen ve alan hesabını sunuma hazırla.

## 12. Bilinen sınırlılıklar ve devir uyarıları

- Beş `010` büyük kusur 59.518 / 83.711 GT pikselini (%71,1) oluşturuyor. Genel amaçlı hibrit bunları büyük ölçüde kaçırıyor; `0102_010_03` 0 TP. Bölgesel oran deneyinin tek görüntüde IoU 0,403 üretmesi genel iyileşme değildir.
- ROI 4 Fabric 03 görüntüsünde 3.556 GT pikselini dışlıyor (`0072`: 27, `0073`: 69, `0075`: 97, `0102`: 3.363). Tam silinen görüntü/bileşen yok, fakat toplam kayıp sıfır değil. Yeni sınır iyileştirmesi ek GT kaybı oluşturmadı.
- Fabric 01'de 15.648 ilk-512 FP pikseli kaldı. Tam güvenli ayırt edilemeyen kenar bölgeleri muhafazakâr olarak bırakıldı.
- Hybrid farklı dev seed'lerde normal alarm 0–8 arasında değişiyor. Seed 42'de 3/28 olması genelleme garantisi değil. P04-R Gabor ve W16 GLCM hâlâ zayıf karşılaştırma yöntemleri.
- Step 4 RMS yalnız 8/63 görüntüde IoU≥0,50 ve 7/63 görüntüde ±%25 alan hatası sağlıyor. Proje deneysel bir klasik görüntü işleme uygulamasıdır; endüstriyel doğruluk veya güvenilirlik iddiasında bulunulmamalı.
- Üretim entegrasyonu, GUI ve gerçek final test yapılmadı. Ajanın raporladığı süreler izole skor/çıkarım ölçümleridir; GUI uçtan uca gecikmesi değildir. Step 4 Hybrid yaklaşık 41 ms skor/çıkarım + 2–4 ms son işlem, DoG yaklaşık 21 ms, Fourier yaklaşık 9 ms, GLCM yaklaşık 758 ms (rapordaki ölçüm kapsamı ile). GUI'de tekrar ölçülmeli.
- Başarısız deneyleri silmek zorunda değiliz. Araştırma kodu ve README'ler kanıt olarak kalabilir; final GUI'ye gereksiz seçenek veya başarısız algoritma eklenmemeli.

## 13. Dosya haritası, yeniden üretim ve kaynaklar

| Aşama | İzlenen deney kodu | Ignored çıktı klasörü |
|---|---|---|
| 0–1 | `experiments/step1_roi_ablation/` | `results/metrics/step1_roi_ablation/` |
| 2 | `experiments/step2_postprocessing/` | `results/metrics/step2_postprocessing/` |
| 3 | `experiments/step3_detector_improvement/` | `results/metrics/step3_detector_improvement/` |
| 4 | `experiments/step4_final_refinement/` | `results/metrics/step4_final_refinement/` |

Aynı alt klasör adları `results/figures/` ve gerekli aşamalarda `results/calibration/` altında bulunur. Step 1–4 toplam 51 CSV ve 41 PNG çıktısı raporlandı (9+11+15+16 CSV; 13+11+11+6 PNG). Bunlar deney raporlarına göre sayılmıştır; fiili dosya envanterini yerelde doğrula. Kalibrasyon paketleri özellikle Step 1 `step1_references.mat`, Step 3 `step3_shortlist_references.mat`, `e07_gabor_results.mat` ve Step 4 `step4_shortlist_references.mat`.

**Öncelikli inceleme dosyaları:** Step 1 `original_reproduction.csv`, `ablation_summary.csv`, `roi_safety.csv`, `calibration_statistics.csv`; Step 2 `postprocessing_stage_losses.csv`, `selected_configurations.csv`, `small_defect_recovery.csv`; Step 3 `selected_configurations.csv`, `large_defect_analysis.csv`, `robustness_summary.csv`; Step 4 `final_candidate_comparison.csv`, `boundary_artifact_analysis.csv`, `roi_buffer_comparison.csv`, `glcm_comparison.csv`, `calibration_stability.csv`, `robustness_summary.csv`, `roi_safety.csv`. Her aşamanın `watchlist_results.csv` ve `per_image_metrics.csv` tabloları örnek denetimleri için önemlidir.

### MATLAB yeniden üretim komutları

Depo kökünden, yalnız dev verisi ve uygun referanslar mevcutken; önce runner'ın güncel kaynaklarını ve dev filtrelemesini kontrol et. Başarılı deneyleri gereksiz yere tekrar başlatma. Her aşamayı yeni oturumda veya kontrollü path ile çalıştır; dosya ve isim gölgelemesi olmasın.

```matlab
% Step 1 (Step 0 dahil)
addpath('experiments/step1_roi_ablation');
testStep1Synthetic;
summary = runStep1Ablation(true);
```

```matlab
% Step 2
addpath('experiments/step2_postprocessing');
testStep2Synthetic;
summary = runStep2Ablation(true);
```

```matlab
% Step 3
addpath('experiments/step3_detector_improvement');
testStep3Synthetic;
out = runStep3Ablation(true);
```

```matlab
% Step 4
addpath('experiments/step4_final_refinement');
testStep4Synthetic;
out = runStep4Refinement(true);
```

### Kaynak ve izlenebilirlik

- **[S0]** `AI_HANDOVER.md` ve 13 Aralık başlangıç Antigravity kök neden raporu (sohbete yüklenen `Yapıştırılan markdown(5).md`). Asıl repo denetim kaynakları `audit/DENETIM.md`, `audit/summary.csv`, `audit/control.csv`.
- **[S1]** Antigravity Step 0–1 sonuç raporu (`Yapıştırılan markdown(6).md`), Step 1 kaynak dosyaları; raporlanan başlangıç commit'i `5c4242d`.
- **[S2]** Antigravity R02 sonuç raporu (`Yapıştırılan metin(2).txt`), başlangıç commit'i `19fae7d`.
- **[S3]** Antigravity R03 sonuç raporu (`Yapıştırılan metin(3).txt`), başlangıç commit'i `f2126ab`.
- **[S4]** Antigravity R04 sonuç raporu (`Yapıştırılan metin(4).txt`), başlangıç commit'i `1bd5eb1`. Repo içi nihai karar kaynağı: `experiments/step4_final_refinement/FINAL_CANDIDATE_RECOMMENDATION.md` (ajan tarafından oluşturulduğu bildirildi; bu belge hazırlanırken içeriği ayrıca açılmadı).

Step 3 araştırmasında ajan Chan & Pang (2000) Fourier tabanlı kumaş kusuru tespiti, Silvestre-Blanes ve ark. (2019) AITEX veri tabanı çalışması ve MathWorks FFT/Gabor dokümantasyonunu incelediğini bildirdi. Nihai akademik kaynakça için Step 3 README'deki kaynakların bibliyografik bilgileri ayrıca kontrol edilmeli. ChatGPT deney planlaması ve sonuç değerlendirmesinde, Antigravity kod/deney yürütmede kullanıldı; teslim raporunda gerçek katkı ve kullanım kapsamı ekipçe doğrulanmalı.

**Gün sonu karar:** Algoritma araştırmalarını burada kapatmayı, Step 4 dengeli Hybrid'i önerilen Improved olarak onaya sunmayı, dört mevcut dedektörlü yapıyı korumayı ve sonraki oturumda minimal entegrasyon + GUI doğrulaması yapmayı öneriyoruz. Bu belge bir final test raporu veya üretim tamamlanma beyanı değildir.

**Bu devir belgesi için önerilen repo konumu:** `docs/CENG471_ID17_2026-12-13_HANDOVER.md` (PDF kopyası aynı dizinde tutulabilir). **Önerilen commit mesajı:** `docs: add December 13 experiment handover and integration checklist`
