# CENG471 · Kumaş kusuru tespiti ve alan analizi

**Bağımsız teknik denetim · 16 Aralık 2026 · MATLAB R2026b / Image Processing Toolbox 26.2**

[65 karelik görsel atlas](Atlas.html) · [21 kritik vaka](Vakalar.md) · [Deney tablosu](scores.csv) · [Kumaş, tür ve boyut](groups.csv) · [Tekrarlama ve veri sözlüğü](README.md)

## 1. Projenin mevcut gerçek durumu

**Kararım, bugünkü haliyle teslim etmemek.** Çalışan bir klasik görüntü işleme prototipi var. En güçlü sonucu, belirli bir örgüdeki uzun atkı bozulmalarını ve belirgin iplik kusurlarını bulabilmesi. Temel başarısızlık, anormalliğin en güçlü kısmını bulduktan sonra fiziksel kusurun sınırını ölçememesi. Normal bir karenin sessiz kalma oranı 26/28. Kusurlu bir karenin anlamlı ölçüde doğru yerde ve doğru alanda sonuç verme oranı çok daha düşük. **IoU ≥ 0,50 ile ±%25 alan koşulunu birlikte yalnız 8/63 kare sağladı.** Bu ikili ölçütü denetim için ben seçtim. Hocanın geçme standardı değildir.

### Söz verilen ve gerçekten gösterilen

Özgün öneri, İndirilenler içindeki [ders konu çizelgesinin](<file:///C:/Users/Duhan%20Demir/Downloads/CENG471_project_topics_2026_2027fall_2.xlsx>) Sheet1, C34:G35 aralığındaki ID17 kaydıdır. Ayrı bir imzalı öneri belgesini doğrulayamadım. Aynı dizindeki “Project Proposal.docx” başka bir projeye ait. [Ders yönergesi](<file:///C:/Users/Duhan%20Demir/Downloads/CENG471_Project_Guidelines_2026_2027.pdf>) §§1–14, [plan](../../PROJECT_PLAN.md) satır 11, 404–427 ve [28 sayfalık rapor](../../docs/report/CENG471_ID17_report.pdf) özellikle s. 9–11 ve 21–26 birlikte değerlendirildi.

| Taahhüt veya koşul | Durum ve eksik |
|---|---|
| MATLAB, klasik ön işleme, doku analizi, Gabor ve GLCM, eşik, morfoloji, şüpheli bölgenin yeri | Uygulama mevcut. İki doku yönteminin de karşılaştırmada bulunması öneriye sadık. Nihai kararda ikisini kullanma zorunluluğu yok. Fourier, DoG, şerit kuralları, 50 px, GUI ve AITEX seçimi ekip kararı. Planın ilk sürümündeki hibrit ve GUI kapsamı sonradan genişlemiş. |
| Kopuk iplik, delik, dokuma kusuru gibi düzensizlikler | Kapsama kısmen ulaşıldı. Kırık iplikte kuvvetli kanıt var, kırışıklıkta yok. Dev etiketlerinde bağımsız delik sınıfı yok. Delik başarısı veya otomatik kusur sınıflandırması vaat edilmiş bir sonuç gibi sunulmamalı. |
| Kamuya açık veri, GT ile precision, recall, F1, IoU, kumaş ve türlere göre hata analizi | Dev için yapılabiliyor. Öneride asgari başarı yüzdesi belirtilmemiş. Rapordaki ayrıntılı tarihsel tablolarla nihai sürümün sonuçları ayrı tutulmalı. S. 22’deki iki test tablosu boş. |
| Başlıktaki alan analizi | Maske alanı ve yüzdesi doğru hesaplanıyor. Duyarlı bir kusur alanı ölçümü gösterilemedi. Öneri belirli bir tolerans veya mm² garantisi vermiyor. Bir kusurun yerini yaklaşık bulmak ve sınırını ölçmek ayrı hedefler. |
| Yönerge §§2, 4–14 | Analitik literatür, matematik ve kod bağlantısı, tekrarlanabilir karşılaştırma, en az 15 sayfa, çalışır uygulama, kaynaklar, iki kişinin katkısı, en az 10 dk sunum, ardından 5 dk soru ve canlı demo zorunlu. Her öğrenci tüm yöntemi açıklayabilmeli. §11 temel soruları cevaplayamayan öğrenci için bireysel sıfır öngörüyor. AITEX veya belirli bir F1 tabanı dayatılmıyor. |

Öneride Zeynep doku analizi ve değerlendirmeyi, Duhan veri ve baseline çalışmalarını üstlenmiş. Son rapor s. 25’te ve [katkı kaydında](../../docs/contributions.md) uygulamadaki dağılım değişiyor. Değişikliği açıklayın. Katkıyı Git yazarlığına indirgemeyin. Raporda AI desteğinin açıklanması yerinde. Öğrencilerin kişisel olarak tekrarladıkları ve savunabildikleri kısım ayrıca belirtilmeli.

### Sürüm ve denetimin sınırı

Başlangıçta temiz main, HEAD `23b0f2e335df54d082a6fdb9eb5d057db130a8cb`. Kod konumları bu sürüme aittir. [defaultConfig](../../config/defaultConfig.m) 6–47 ve [runDetection](../../src/runDetection.m) 22–35 belirleyici. `improved` doğrudan **detect14** çalıştırır. [detectImproved](../../src/detectImproved.m) 7–25 ve [improvedScore](../../src/improvedScore.m) 4–13 eski DoG yoludur. `results/metrics/final_dryrun_dev/summary.csv` satır 5’te 147 kare ve 0,08353 F1 var. Bu, şu anki 91 karelik Improved sonucu olarak kullanılamaz. O dosyanın oluştuğu kaynak sürümünü yalnız değerlerden çıkarmadım.

[Protokol](../../docs/FINAL_PROTOCOL.md) 3–16, [splitGaborDevelopment](../../experiments/splitGaborDevelopment.m) 4–21 ve [init16](init16.m) 4–14 uyarınca manifest metaverisi dev ile süzüldü. 7 × 12 normalin her kumaştan 8’i referans, 4’ü değerlendirme için ayrıldı. 56 ve 91 kimlik birebir doğrulandı. **Test görüntüsü ve test maskesi açılmadı.** Yeni final koşusu veya test üzerinden seçim yapılmadı. Üretim, ayarlar, önceki deneyler ve kaynak veriler değiştirilmedi. Yeni ölçüm dosyaları sadece bu klasörde.

[run16](run16.m) 4–17 ile her karede hem çekirdeği hem üretim çağrısını çalıştırdım. Maskeler, ROI ve ölçülen toplam alan eşitti. [summary16](summary16.m) 2–8, yeni [dual.csv](dual.csv) ile [arşiv](../dualstrict_seed42.csv) ve [GUI kaydındaki](../dev14/gui_final_evaluation.csv) **91/91 kimlik, GT alanı, TP ve FP** eşitliğini doğruladı. Eski kayıtlar tam maskeleri içermediğinden eski maskelerin piksel piksel özdeşliği iddia edilmiyor. Verdiğiniz altı sayının tamamı doğrulandı.

## 2. En önemli beş teknik problem

| Öncelik ve sınıf | Ölçülen etki | Kod ve kanıt |
|---|---|---|
| 1 · Algoritmik tasarım. Skor desteği kusurun dış sınırı sayılıyor | ±%25 alan yalnız 10/63. 40 eksik, 23 fazla. En iyi konum ve alan birlikte 8/63. | detect14:15–23, local14:5–16, [scores.csv](scores.csv) dual, dilate, grow |
| 2 · Algoritmik tasarım. Çok katmanlı sert eleme | 18 konum kaçışının 15’inde hibrit eşik üstü GT var. 7’sinde son yerel kural doğru desteği siliyor. | postprocessStep2:106–166, local14:4–16, detect14:16–17, [components.csv](components.csv) |
| 3 · Algoritmik tasarım. Geometri ve ölçek kapsamı dar | 006 için 6/6 yüksek örtüşme, 023 için 0/3 düşük eşiği bile geçemiyor. 100–499 px grubunda 0/12 yüksek örtüşme. | detect14:26–58, long14:2–6, ridge14:5–14, [groups.csv](groups.csv) |
| 4 · Algoritmik tasarım. Kenar geçişi ve gerçek hasar aynı bölgede | 3.556 GT pikseli dışarıda. 0093’te sadece geçiş yakınında 262 FP. Ek korumayı kaldırmak da pahalı. | features14:3–14, edge14:3–14, [trace.csv](trace.csv) ve [kenar görseli](panels/0093_030_01_edge.png) |
| 5 · Değerlendirme ve veri sınırlılığı. Tek skora ve aynı dev kusurlarına bağımlılık | 5 kare GT’nin %71,1’ini taşır. Mikro F1 0,6387, makro 0,3664. Tekrar seçimler bağımsız test sayılmaz. | evaluateFinal:381–421, [groups.csv](groups.csv) c010 ve no010_dual, [seçim geçmişi](../../experiments/dev14/README.md) 37–57 |

Ayrıca 4. bölümde RGB için doğrulanmış kod sorunu, 3. bölümde iki yanıltıcı metrik adı var. Bunlar gri AITEX karelerindeki düşük segmentasyon başarısının ana nedeni değil.

## 3. Kanıt ve performansa etki

### 3.1 Görüntü kararı

En az bir tahmin pikseli varsa alarm. Kusurlu karede yeri yanlış bile olsa görüntü sınıflandırması açısından pozitif. Satırlarda TP/FP/FN/TN **görüntü sayılarıdır**. P = TP/(TP+FP), R = TP/(TP+FN), özgüllük = TN/(TN+FP), doğruluk = (TP+TN)/N, F1 = 2TP/(2TP+FP+FN), dengeli doğruluk = (R+özgüllük)/2.

| Yöntem | TP/FP/FN/TN | Doğruluk | P | R | Özgüllük | F1 | Dengeli |
|---|---|---:|---:|---:|---:|---:|---:|
| Baseline | 62/28/1/0 | %68,13 | %68,89 | %98,41 | %0 | %81,05 | %49,21 |
| Gabor | 63/28/0/0 | %69,23 | %69,23 | %100 | %0 | %81,82 | %50,00 |
| GLCM | 33/16/30/12 | %49,45 | %67,35 | %52,38 | %42,86 | %58,93 | %47,62 |
| **DualStrict** | **48/2/15/26** | **%81,32** | **%96,00** | **%76,19** | **%92,86** | **%84,96** | **%84,52** |

Gabor her görüntüde alarm veriyor. %81,82 görüntü F1 tek başına bu yüzden yetersiz. %96 precision da kusurlu oranı 63/91 olan seçilmiş bu örneklemin değeri. 28 normal görüntüyle az sıklıkta hata yapan üretim hattının performansını ölçemeyiz.

### 3.2 Konum ve bölge

| Yöntem | En az bir ortak piksel | Alarm yanlış yerde | Boş kusurlu | IoU ≥0,10 | IoU ≥0,50 | GT bileşen teması |
|---|---:|---:|---:|---:|---:|---:|
| Baseline | 50 | 12 | 1 | 0 | 0 | 60/76 |
| Gabor | 18 | 45 | 0 | 1 | 0 | 26/76 |
| GLCM | 0 | 33 | 30 | 0 | 0 | 0/76 |
| DualStrict | 45 | 3 | 15 | 44 | 16 | 53/76 |

DualStrict için IoU ≥0,25 sayısı 27, ≥0,75 sayısı 2. 0,10 yalnız kaba konum göstergesidir. 8-komşulukla 76 GT bileşeninin **23’ü tamamen kaçtı**. 183 tahmin bileşeninin 107’si herhangi bir GT’ye dokundu, **76’sı bütünüyle yanlış**. Aynı kusurun parçaları birden fazla kez sayılmasın diye [evaluateMetricsStep1](../../experiments/step1_roi_ablation/evaluateMetricsStep1.m) 94–96, 137–182 ile en yüksek IoU çiftini seçip tarafları çıkaran açgözlü bire bir eşleme de uygulandı. ≥0,10 için 48 eşleşme, 28 eşleşmeyen GT, 135 eşleşmeyen tahmin. ≥0,50 için sırasıyla 24, 52 ve 159. Eşleşmeyenler içinde parçalanmalar da var. Bir GT bileşeni her zaman tek fiziksel hasar anlamına gelmez.

**Raporlama bulgusu.** [evaluateFinal](../../experiments/evaluateFinal.m) 280–302, 381–421 içindeki defectiveImageDetectionRate, overlapsGT ortalamasıdır. Görüntü recall olarak okunursa 45/63 ile 48/63 karışır. Rapor s. 10 temas tanımını doğru veriyor. S. 21 ve [HTML kaynak](../../docs/report/report.html) 392’deki “18 tamamen kaçtı” ifadesi konum açısından doğru, alarm açısından belirsiz. Özellikle 0062, 0065 ve 0082’de yanlış yerde maske var. İki oranı yan yana yazın. Aynı şekilde runDetection:28–33 içindeki rawMask eşiklemenin hemen sonrası değildir. Yerel seçimlerden geçmiş destek ve tamamlanmış şerittir.

### 3.3 Piksel ve alan

P ve R aynı denklemlerin piksel karşılıkları. IoU = TP/(TP+FP+FN). Mikro tüm 91 karede toplam sayılardan, makro her kusurlu karenin oranlarından hesaplandı. Boş tahminde P tanımsız olduğu için makro P sadece tahminli kusurlu kareleri içerir. Diğer üç makro oran 63 kareyi içerir. Boş tahmine P=0 verilirse DualStrict makro P 0,4319 olur. [evaluateMetrics](../../src/evaluateMetrics.m) 10–34, [counts16](counts16.m) 1–12, [summary16](summary16.m) 35–son.

| Yöntem | Mikro P / R / F1 / IoU | Makro P / R / F1 / IoU |
|---|---|---|
| Baseline | 0,0161 / 0,2133 / 0,0300 / 0,0152 | 0,0133 / 0,5211 / 0,0219 / 0,0115 |
| Gabor | 0,0030 / 0,1930 / 0,0059 / 0,0029 | 0,0075 / 0,1951 / 0,0072 / 0,0039 |
| GLCM | 0 / 0 / 0 / 0 | 0 / 0 / 0 / 0 |
| **DualStrict** | **0,7129 / 0,5786 / 0,6387 / 0,4692** | **0,5669 / 0,4182 / 0,3664 / 0,2679** |

Toplam GT 83.711, TP 48.432, FP 19.504, FN 35.279. FP’nin yalnız 40’ı normal görüntülerden. **Sağlam görüntüde sessiz kalmak, kusurlu görüntüde doğru sınırı bulmayı garanti etmiyor.** Tahmin piksellerinin %28,71’i GT dışında, GT’nin %42,14’ü yakalanmadı.

Kusurlu karede e = |P| − |G|, mutlak hata |e|, mutlak göreli hata |e|/|G|. Diğer hatalı bölgeler de tahmine dahil. MAE **419,44 px**, medyan 72 px, işaretli ortalama −251,03 px. Ortalama mutlak göreli hata %80,94, medyan %80,05. 40/63 eksik (%63,49), 23/63 fazla (%36,51), tam eşit 0. ±%10 içinde 4, ±%25 içinde 10, ±%50 içinde 18. 35 kare %25’ten fazla eksik, 18 kare %25’ten fazla yüksek. Mutlak fark, fazla ve eksik piksellerin aynı karede birbirini götürmesine izin verir. Örneğin GLCM iki karede ±%25 içindeyken tek doğru piksel bulamadı. [analyzeDefects](../../src/analyzeDefects.m) 7–12 doğru biçimde nnz ve tam kare yüzdesi kullanıyor. Kutunun alanını saymıyor. Kumaş yüzdesi için ayrıca geçerli kumaş alanı, fiziksel ölçüm için iki eksende kalibrasyon gereklidir.

### 3.4 Büyük kusurlar, gruplar ve genelleme

[groups.csv](groups.csv), [summary16.m](summary16.m) 19–33. Boyut, bir görüntünün toplam etiket alanıdır. Dilimleri bu inceleme için seçtim. Kumaş satırları o kumaşın dört normalini de içerir. Tür ve boyut satırlarında yalnız kusurlular var. Mikro sonuçlar bu nedenle bire bir aynı paydayı kullanmaz.

| Grup | n | Temas | ≥0,10 | ≥0,50 | Mikro F1 | Makro F1 | ±%25 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1–19 px | 10 | 6 | 6 | 1 | 0,4904 | 0,3439 | 1 |
| 20–99 | 23 | 18 | 18 | 7 | 0,4402 | 0,4473 | 4 |
| 100–499 | 12 | 7 | 7 | 0 | 0,2050 | 0,1751 | 0 |
| 500–999 | 3 | 2 | 1 | 1 | 0,4461 | 0,2757 | 0 |
| ≥1000 | 15 | 12 | 12 | 7 | 0,6608 | 0,4287 | 5 |

| Grup | n | Temas | ≥0,10 | ≥0,50 | Mikro F1 | Makro F1 | ±%25 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Kumaş 00 | 4 | 2 | 2 | 0 | 0,1858 | 0,1397 | 0 |
| 01 | 7 | 4 | 4 | 0 | 0,1205 | 0,1667 | 0 |
| 02 | 23 | 18 | 17 | 10 | 0,6169 | 0,4745 | 5 |
| 03 | 18 | 12 | 12 | 3 | 0,6911 | 0,3246 | 4 |
| 04 | 6 | 5 | 5 | 3 | 0,4069 | 0,5284 | 1 |
| 05 | 1 | 0 | 0 | 0 | 0,0000 | 0,0000 | 0 |
| 06 | 4 | 4 | 4 | 0 | 0,3079 | 0,3579 | 0 |

| Grup | n | Temas | ≥0,10 | ≥0,50 | Mikro F1 | Makro F1 | ±%25 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 002 Çözgü kopuğu | 6 | 4 | 4 | 0 | 0,1357 | 0,1785 | 0 |
| 006 İplik kopuğu | 6 | 6 | 6 | 6 | 0,7260 | 0,7447 | 3 |
| 010 Atkı kopuğu | 5 | 5 | 5 | 2 | 0,6963 | 0,4704 | 2 |
| 016 Atkı kıvrılması | 1 | 1 | 1 | 0 | 0,2677 | 0,2677 | 0 |
| 019 Tüy topağı | 24 | 20 | 20 | 8 | 0,5544 | 0,5037 | 4 |
| 022 Kesik kenar | 4 | 2 | 2 | 0 | 0,0963 | 0,1427 | 0 |
| 023 Kırışıklık | 3 | 1 | 0 | 0 | 0,0068 | 0,0083 | 0 |
| 025 Çözgü topağı | 3 | 1 | 1 | 0 | 0,2927 | 0,1905 | 1 |
| 027 Düğüm | 1 | 0 | 0 | 0 | 0,0000 | 0,0000 | 0 |
| 029 Kirlenme | 1 | 1 | 1 | 0 | 0,2816 | 0,2816 | 0 |
| 030 Nep | 9 | 4 | 4 | 0 | 0,2175 | 0,1543 | 0 |

**Kumaş 05 tek örnekte başarısız.** Bundan bütün 05 kumaşı için sıfır başarı çıkarılamaz. 00, 01, 05 ve 06’da IoU≥0,50 sağlayan kare yok. 03’te 60.662 GT pikselinin 59.518’i aynı beş 010 vakası. Kumaş ve tür etkisi bu tasarımda birbirine karışıyor. 02’deki üç kırışıklığın başarısızlığı aynı kumaştaki altı başarılı 006 ile yan yana değerlendirilmeli.

Büyük örneklerin etkisi için aynı normal kareleri korudum. 0102 tek başına 25.827 TP, yani tüm doğru piksellerin %53,3’ü. Çıkarılırsa mikro F1 0,4944. En büyük üç alan çıkarılırsa 0,4111. En büyük beş alan çıkarılırsa 0,4742. **Beş 010 farklı bir seçimdir.** Bunları çıkarınca 0,4650 ve aynı dışlamayla Step 4 RMS 0,2482. Mikro kazancın tamamı büyük kusurlardan gelmiyor. Kalan örneklerde DualStrict TP’yi 9.556’dan 8.780’e düşürürken FP’yi 43.249’dan 4.787’ye indirdi. Kazanç büyük ölçüde yanlış işaretleri temizlemekten geliyor.

### 3.5 Sızıntı ve referans bağımlılığı

[fit14](../../experiments/dev14/fit14.m) 1–28 yalnız normal dev satırlarını alıyor. [evaluateFinal](../../experiments/evaluateFinal.m) 49–85, 254–302’de tahmin GT okumasından önce. [fabricDefectApp](../../app/fabricDefectApp.m) 175–188 GT’yi görüntü için önceden yüklese de 313–335’te tahmine ham görüntü, yöntem, ayar ve kumaş referansı gidiyor. [main](../../main.m) 43–69 aynı ayrımı yapıyor. Kaynak ve yürüttüğüm yolda piksel GT’sinin doğrudan karara girdiğine dair bulgu yok. Kumaş kodu biliniyor, kusur kodu karar girdisi değil. Bu, doğru kumaş reçetesinin operatör tarafından sağlandığı koşullu bir problem. GT ile normal kimliğinin ayrılması kalibrasyon protokolünün parçası.

**Dolaylı etki var.** Dev sonuçları, hangi dalın ve eşiklerin tutulacağını etkiledi. [Deney geçmişi](../../experiments/dev14/README.md) 37’de sağ korumanın 0069’u silmesi üzerine sol tarafla sınırlama açıkça yazılı. [Rapor](../../docs/report/CENG471_ID17_report.pdf) s. 17–21’de çoklu aday seçimi var. Bu seçim yanlılığıdır. Kodda görüntü kimliğiyle ayrı karar dalı bulmadım. Önceki bütün çalışmaların test verisini hiç görmediğini veya farklı karelerin bağımsız rulolardan geldiğini doğrulayamam. Ayrı ruloda genelleme kaybının büyüklüğü henüz doğrulanmamış hipotezdir.

Beş referans setini yeniden kurdum. Tam DualStrict tahminlerini seed 42 ve 7 için yeniden çalıştırdım. [swap7.csv](swap7.csv) ve [swap16.m](swap16.m) 3–11. 7’de mikro F1 0,6393, temas 47, ≥0,10 sayısı 46, ≥0,50 sayısı 17, normal alarm 3. Aynı 63 kusurda 0049, 0052, 0062, 0097, 0107 temas kazandı. 0033, 0034, 0070 kaybetti. Yedi kare 0,50 eşiğinin tarafını değiştirdi. İki normal değerlendirme grubunda sadece 11 ortak görüntü var. Alarm farkının tamamını referans değişimine bağlayamam. [Önceki beş koşuda](../dev14/comparison.csv) DualStrict F1 0,6353–0,6410, alarm 0–4, ≥0,50 sayısı 14–19. Diğer üç tam DualStrict satırı arşiv kanıtıdır.

[models.csv](models.csv) 03 için geniş normal tepe eşiği 9,00–11,29, 02 için 7,02–8,55. Maksimumu tek bir normal örnek belirleyebiliyor. Eşiklerden uzak, büyük kusurlar aynı kalırken sınırdaki küçük kararların değişmesi beklenir. Geniş tepeyi tek başına değiştirerek bu etkinin payını ayırmadım.

## 4. Hangi algoritmalar gerçekten işe yarıyor?

**Sistem normalden sapmayı ölçüyor.** Gri değer farkı, yönlü frekans enerjisi, komşuluk dağılımı ve örgü tekrarındaki bozulma fiziksel hasarın dolaylı göstergeleri. Kat izi, iplik kopması, aydınlatma çizgisi ve parlak lif aynı mutlak skoru üretebilir. Hiçbir adım fiziksel hasarı bağımsız olarak doğrulamıyor. Bununla birlikte düzenli örgüde gecikme uyumsuzluğu ve belirgin iplik anomalisi için ölçülebilir yerelleştirme başarısı var.

### 4.1 Karşılaştırma yöntemleri

[preprocessImage](../../src/preprocessImage.m) 4–28 tamsayıyı [0,1] aralığına dönüştürür, RGB ise griye çevirir, σ=0,8 Gauss uygular, sınırda uç değerleri tekrarlar. Bu doğrusal ölçeklemedir. Aydınlatma alanı veya kumaş kontrastı otomatik eşitlenmez. [postprocessMask](../../src/postprocessMask.m) 14–25 diskle açma r=1, kapama r=2, 8-komşulukta en az 20 px. [runDetection](../../src/runDetection.m) 36–68 ile karşılaştırma yöntemlerinde ortak ROI kapalı. Farklı ROI ve son işlemler nedeniyle kıyaslanan şey bütün sistemlerdir. Tek özelliğin doğrudan üstünlüğü bu tablodan çıkarılamaz.

- **Baseline.** [detectBaseline](../../src/detectBaseline.m) 7–23. |I − 31×31 yerel ortalama| > 0,08. Ani koyu-açık değişimini, iplik ve dış kenarı birlikte güçlendirir. Yavaş değişen geniş bölgede iç tarafı kaybedebilir. Formül doğru. 1.088.851 FP’nin 663.945’i sonradan hesaplanan guard dışında. 50 temasa karşın 0 anlamlı konum. [baseline.csv](baseline.csv).
- **Gabor.** [extractGaborFeatures](../../src/extractGaborFeatures.m) 6–son, [calibrateGabor](../../experiments/calibrateGabor.m) 46–78, [gaborAnomalyScore](../../src/gaborAnomalyScore.m) 7–26, [detectGabor](../../src/detectGabor.m) 45–54. 4/8/16 px dalga boyu × 0/45/90/135° büyüklükleri, bant genişliği 1, en-boy 0,5. Normal kanal ortalaması ve popülasyon standart sapmasıyla z, sonra √ortalama(z²)>3. Kanal sırası uyumlu. Skor bir olasılık veya tek Gauss değişkeninde üç sigma değildir. Korelasyon ve yerel faz hesaba katılmaz. Zayıf tek kanal 12 kanal arasında seyrelir. 5.405.205 FP’nin 750.867’si guard dışında. Gabor’un derdi yalnız kenar değil. [gabor.csv](gabor.csv).
- **GLCM.** [extractGLCMFeatures](../../src/extractGLCMFeatures.m) 27–95, [calibrateGLCM](../../experiments/calibrateGLCM.m) 70–94, [detectGLCM](../../src/detectGLCM.m) 41–77. 16 seviye, 32×32 pencere, adım 8. Dört yönde simetrik çift olasılıkları Pij. Kontrast Σ(i−j)²Pij, enerji ΣPij², homojenlik ΣPij/(1+|i−j|), korelasyon normalize kovaryans. Sabit pencerede korelasyon 1 kabulü açık. Yönler ortalanır, dört z skorunun RMS’i >3 ve örtüşen pencerelerin maksimumu tüm pencereye yayılır. 10 px leke 1.024 px pencerenin yalnız %1’i. Pozitif pencere de gereğinden geniş maske üretir. [checks16](checks16.m) 16–24 dört gerçek pencerede graycomatrix/graycoprops ile en çok 1,11×10⁻¹⁶ fark verdi. Örnek kontrolü bir matematik hatasına işaret etmiyor. **1.771.104 FP’nin 1.770.108’i guard dışında**, kalan 996 da yanlış. [glcm.csv](glcm.csv). Son maskeyi kırpmak sıfır TP’yi kurtaramaz. İç dokuya göre yeniden kalibrasyon başka bir deneydir.

### 4.2 DualStrict’in gerçek işlem sırası

1. [features14](../../experiments/dev14/features14.m) 3–14, [Step 4 ROI](../../experiments/step4_final_refinement/detectEdgeConnectedROIv2Step4.m) 50–179 ve walkSideMarginStep4 198–son, [ROI ayarları](../../experiments/step1_roi_ablation/defaultStep1ROIConfig.m) 5–son. Sekiz yatay bant, merkezde %45–85 sütunlar, ortalama, sapma ve iki yönde değişim. En az altı bandın klasik oyu, ayrıca çizgili kenar tohumu. Dıştan içe yürür, 32 normal sütun arar, 24 px geçiş marjı bırakır. [edge14](../../experiments/dev14/edge14.m) 3–14 ham görüntüde ek sol koruma yapar. Geniş dal korumalı alanda, hibrit önce Step 4 içinde hesaplanır. Bu ayrım kenar deneyi için önemlidir.
2. [fourierWeaveModel](../../experiments/step3_detector_improvement/fourierWeaveModel.m) fitWeaveModel 32–147, buildNotchMask 149–196, applyWeaveSuppression 203–284. Sekiz normalin ortalaması çıkarılmış 256² karolarında ortalama |FFT2|². DC çevresindeki 0,035 çevrim/px dışlanır. Yarı düzlemde en fazla sekiz tepe ve negatif eşleri, asgari tepe aralığı 0,035. 32 px simetrik uzatma, σf=0,025 Gauss çentikleri ve σ=0,012 düşük frekans bastırma, ters dönüşüm ve kırpma. [defaultStep3Config](../../experiments/step3_detector_improvement/defaultStep3Config.m) 46–58. Frekansların çevrim/piksel olması farklı genişlikte doğru seçimdir. 35 referans modelinin 256² maskesinde simetri hatası 0. İlk tepenin dalga boyu 4,17–6,09 px. Modelin yüksek frekans enerjisi bastırma istatistiği %72,6–94,7. Bu değer kusur ayırma doğruluğunu ölçmez. Sabit tepe sayısı ve pencereleme olmadan karo kesimi yan frekanslar üretebilir. Hatalı frekans seçiminin ana neden olduğu doğrulanmadı.
3. [computeStep3Score](../../experiments/step3_detector_improvement/computeStep3Score.m) 73–81, 154–186, 204–228. F = |G₁ ∗ FFT artığı|, D = |G₂ ∗ I − G₈ ∗ I|. DoG orta ölçek kontrastını, Fourier örgü dışı kalıntıyı vurgular. [calibrateStep3](../../experiments/step3_detector_improvement/calibrateStep3.m) 138–181, 211–230. ROI skorları sıralanır, her normalde yukarı yuvarlanmış %99,99 sıra değeri q alınır. T = medyan(q)+1,5·max(1,4826·MAD(q), taban). Yoğunluk tabanı 0,0001, oran tabanı 0,02. Z = √[((F/Tf)²+(D/Td)²)/2]/Th. Hibrit de yeniden kalibre edilir. [fit14](../../experiments/dev14/fit14.m) 5–26. Diğer dal ham görüntüde |G₃−G₁₂| yanıtının örneklenmiş medyandan mutlak uzaklığını ölçekli MAD’a böler, taban 0,001. 5×5 ortalama ve sekiz normaldeki en yüksek değere bölüm V’yi verir.
4. [postprocessStep2](../../experiments/step2_postprocessing/postprocessStep2.m) 37–91, 106–166 ve [detect14](../../experiments/dev14/detect14.m) 7–19. Hibritte eşik üstü bağlı alan ≥20 veya alan ≥10, tepe ≥1,35 ve ortalama ≥1,18. **Burada disk açma ve kapama kapalı.** [local14](../../experiments/dev14/local14.m) 4–16 çekirdekte Z≥1,5 veya V≥1 tohumu ya da ≥60 px arar. 17×17 yerel tepenin %40’ı ve min6 ile inceltir. V>1 tohumu V>0,75 desteğinde büyür, 21×21 tepenin %50’si ve min12 ile daralır. Çekirdeğe değen geniş bileşenin tümü dışarıda kalır. Birleşmiş yerel bileşen ya 50 px olmalı ya da bir pikselinde V≥1,1 veya aynı anda V≥0,9 ve Z≥1,6 olmalı. Ayrı tepe noktaları bu koşulu sağlamaz.
5. [periodBreak ve delta](../../experiments/dev14/detect14.m) 26–58. Orta sütunlarda 1–14 satır kaymada ortalama mutlak fark, k≥4 ilk belirgin yerel minimum, oran <0,5. Bu bir gecikme farkıdır, doğrudan otokorelasyon katsayısı değildir. 3×41 ortalama fark yarım periyot kontrastına göre ölçeklenir. k±1 asimetrisi ikinci kanıttır. Her kanalda medyan+6 ölçekli MAD, en az 0,5 ve %70 destek. [long14](../../experiments/dev14/long14.m) 2–6 yatay açıklık ≥150 ve alan >350. [ridge14](../../experiments/dev14/ridge14.m) 5–14 yatay açıklık ≥350 ve düşeyin ≥4 katı, ikinci kanaldan ≥%20 destek veya |r|≥0,9. Kalınlık vekili alan/açıklık ≥15 ise 9×1 kapama, diğerlerinde 5×1 aşındırma. Sonuç yerel maskeyle OR. Bu dal 91 karede 67 kez etkinleşti, sadece beşinde çıktı verdi. Beşinde de k=7 ve kod 010. Periyodun genel olarak yanlış tahmin edildiğini gösteren kanıt yok. Tek yön ve şekil süzgecinin kapsamı dar.

**Doğrulanmış kaynak kod sorunu, RGB giriş sözleşmesi.** preprocessImage:4–18 RGB kabul ederken features14:5–14 ve detect14:18 ham diziyi tekrar kullanıyor. [checks16.m](checks16.m) 3–15 ile ilk normalin aynı kanallı RGB kopyası ve renkli varyantı ayrı ayrı imreconstruct boyut hatası verdi. [Günlük](checks16.log) ilk dört satır. detect14 gri tarama varsayar. Üst API bu önkoşulu açıkça doğrulamıyor. Gri AFID performansında etkisi yok. Bir defa griye çevirip doğru dallara yumuşatılmış veya ham gri giriş vermek ya da girişte açıklayıcı ret uygun olur. GUI’de kumaş kodu bulunmayan dosyalar zaten referanslı yöntemlerden geçmez.

## 5. Başarısız görüntülerin kök nedenleri

Her olayın koordinatı, GT alanı, görünümü, ara desteği ve yapılabilecek değişiklik [vaka defterinde](Vakalar.md). [Atlas](Atlas.html) 63 kusurlu görüntünün tamamını ve iki normal alarmı içerir. [regions.csv](regions.csv) 76 etiket bölgesini tek tek izler. [trace16](trace16.m) 11–22’de çekirdek ile son yerel ve şerit maskelerinin üretimle eşitliği sınanır. [details16](details16.m) 8–28 ile her adayı ayrı ölçtüm. Aşağıdaki sınıflama **son kalan yerel desteğin** hangi aşamada kaybolduğunu anlatır. Aynı karede diğer dalın da farklı nedenle başarısız olması mümkündür.

| Algoritmik tasarım bulgusu | Kareler, ilk dört hane | Mekanizma ve kanıt |
|---|---|---|
| 3 eşik altı | 0065, 0082, 0092 | GT içinde Z ve V birin altında. 0092’de dar DoG 1,162 olsa da RMS sonrasında 0,944. 0065’te 441 doğru piksele değen periyot adayı da yalnız 174 sütun yayıldığı için reddediliyor. |
| 5 ilk bileşen elemesi | 0005, 0030, 0068, 0069, 0071 | Eşik aşılmış. 0005’te iki parça 7 ve 9 px. 0069’da 53 doğru eşik pikseli var, tek parçada en fazla 9 px. 0071’de bileşen ortalaması 1,171 ile 1,18 altında. |
| 3 çekirdek | 0032, 0094, 0109 | 15, 11 ve 12 px adaylar ilk güven elemesini geçiyor. Çekirdek için daha yüksek tepe veya ≥60 px yok. |
| 7 son yerel karar | 0031, 0049, 0052, 0062, 0089, 0097, 0107 | Sırasıyla 22, 17, 21, 38, 40, 31 ve 14 px bileşen güçlü ortak tohum taşımıyor. 0052’de Z=2,131 iken V=0,897. 0062’de ayrı maksimumlar Z=1,604 ve V=0,9004, ama aynı pikselde şart sağlanmıyor. |
| 1 çok düşük örtüşme | 0070 | 682 GT pikselinden 12’si yakalanıyor. 280 piksel tahmin, IoU 0,0126. Kırışıklığın ucu tutuluyor, uzunluğu kayboluyor. |
| 2 normal alarm | 0006_000_05, 0009_000_06 | 3184–3188 × 224–227 ve 3210–3214 × 35–40. Yerel halkaya göre +43,6 ve +31,7 gri seviye. İkisi de güçlü ortak tohumla geçiyor. Görünür parlak noktaların lif, yabancı madde veya aydınlatma kaynağı olduğu doğrulanamadı. Etikete göre ikisi de FP. |

0062, 0065 ve 0082’nin yanlış konumdaki tahminleri sırasıyla 29, 10 ve 32 px. [0062 yerel ve periyot haritası](panels/0062_022_00.png) ve [yanlış konum](panels/0062_022_00_fp.png) ayrı kırpıldı. 0062’de yatay aday tüm 166 GT pikselini içeriyor ama 28.653 px alanla arka plana taşıyor. İkincil destek sıfır ve |r|=0,245. Bunu koşulsuz kabul etmek alanı bozardı.

18 sıfır temasta toplam 21 ayrı bölge var. Bunlara 0056’daki 9 px ve 0076’daki 67 px kısmi kaçışlar eklenince 23 bölge oluyor. 0056’da küçük parçanın 5 pikseli geniş destekte var, birleşimde yok. 0076’da küçük parçanın Z tepesi 1,417 ama Step 4 sonrası kesişim sıfır. [0056](panels/0056_019_06.png) · [0076](panels/0076_030_03.png).

**Alan kaybı yalnız kaçan karelerden gelmiyor.** 0073 tek GT bileşenine karşı 33 parça üretiyor. 4.796 gerçek, 7.391 tahmin, 1.809 ortak piksel. [Tam boy örnek](panels/0073_010_03_full.png) ince ve eğimli bir etiketin birkaç satır kaymasının ağır bedelini gösteriyor. 0105’te uzun aday 4.134 GT pikselini tutarken geometri ve düşey morfoloji sonrası 1.068 kalıyor. Bu ikisinin ayrı payını ölçmedim. 0004’te 2.050 piksel etiketin 235’i tutuldu. Algoritma çoğu zaman çizginin sadece belirgin bölümlerini yakalıyor.

### Sol kenar gerçekten çözüldü mü?

**Büyük ölçüde bastırıldı, hâlâ hata var.** [Sol kenar şeritleri](edges16.png) yukarıdan aşağı 0001_000_01, 0005_002_01, iki normal alarm, 0062, 0065, 0068 ve 0069. Turkuaz çizgi koruma sınırıdır. Kenar genişliği değiştiği için ilk 512 sütun ile korumanın hemen içindeki 48 sütunu ayrı ölçtüm.

- Step 4 ilk maskesine ek koruma uygulandığında 9.765 TP sabit kaldı, FP 43.433 → 27.939. İlk 512’de 15.705 → 211. Ek kural yalnız dört karede sınırı değiştirdi. 0004_002_01, 0005_002_01, 0091_030_01, 0092_030_01. [variants.csv](variants.csv) step4 ve step4Guard.
- Yalnız hibrit yerel desteği ek korumadan muaf tutup geniş ve şerit haritalarını sabit bıraktım. FP 19.504 → 31.753, TP değişmedi. Bu kısmi müdahaledir, tüm sistemi ROI’siz yeniden eğitme değildir. [trace16.m](trace16.m) 19–34, partialNoGuard.
- Finalde ilk 512 sütunda 297 FP, korunan alanın ilk 48 sütununda 967 FP var. Sayaçlar örtüşebilir. İkinci bölgede aynı zamanda 3.554 GT pikseli var. Her yakın FP doğal kenar sayılamaz. [0093](panels/0093_030_01_edge.png) geçişte **262 yanlış piksel**, [0076](panels/0076_030_03_edge.png) 57 piksel gösteriyor. İki normal alarm bu bölgede değil.
- 0072’de 27, 0073’te 69, 0075’te 97 ve [0102’de 3.363](panels/0102_010_03_edge.png) GT pikseli kesiliyor. Toplam **3.556/83.711 = %4,25**. Hepsi Step 4’te kesilmiş. Ek sol kuralın yeni GT kaybı sıfır. Tamamen silinen GT bileşeni yok. 18 sıfır temasın hiçbirinde GT kesilmemiş. ROI tüm kaçışları açıklamıyor.
- Gerçek ölçüm tam GT’yi kullanıyor. Kırpılmış GT’ye karşı puan verilseydi aynı tahminde mikro F1 yaklaşık 0,6541 olurdu. Gerçek 0,6387’de bu yapay artış yok. ROI gerçek TP’yi de engellediği için ideal kalan-alan recall tavanı tam kareye göre %95,75.

## 6. Veri seti kararı ve literatür

### AITEX’i korurum

[Resmî AFID açıklamasında](https://www.aitex.es/afid/) 7 kumaş, 105 kusurlu, 140 normal, 4096×256 belirtiliyor. [Yerel kayıt](../../dataset/README.md) 20–28, 51–76, arşivde 247 giriş ve üç dışlamayla 244 kabul edilmiş görüntü bildiriyor. Bunu bütün arşivi açarak tekrar doğrulamadım. **Bağımsız dosya denetimim yalnız 147 dev görüntüsünü kapsıyor.** [data16.m](data16.m) 3–29 ve [data.csv](data.csv).

- 147 farklı çözülmüş piksel karması, 8 bit gri, 256 satır. 0094_027_05 genişliği 3796, kalanlar 4096. 63 kusurlu ID için 65 kaynak maske. 0044_019_04 ve 0097_030_03’te iki ayrı bileşen dosyası OR ile birleştirildi. İsim ve boyut kontrolü geçildi, pozitif gri kuralıyla yeniden oluşturulan **63/63 maske kayıtla piksel piksel eşit**.
- 65 kaynağın 59’unda ara gri, 8’inde kısmi alfa var. Tam saydam piksel yok. Yalnız beyaz kuralı 37/63 etiketi tümüyle boşaltır, toplam 83.711 yerine 47.325 piksel bırakır. Bu nedenle geçerli yerel kuralı korurum. Eşitlik, elle çizilmiş sınırın fiziksel olarak doğru olduğunu kanıtlamaz. Bağımsız ikinci anotatör yok. 0073, 0065 ve 0105 çıplak gözle özellikle zor. Gri düzey farkı düşükken örgü fazı yine değişebilir.
- 12’şer normalde merkezi %45–85 sütun ortalaması 00 için 71,3–80,8, 03 için 81,5–84,9, 06 için 131,7–135,4. Merkez standart sapması 03’te 28,5–29,8 ve 06’da 14,0–14,9. Sol kesim 00’da 1163–1267, 02’de 325–348 sütun. Normal görüntüler tek ortak dağılıma ait değil. 01’de 12 normalin gecikme adayı 6 fakat hiçbiri 0,5 kapısını geçmiyor. 03’te 12’si de 7 ile geçiyor. Referanslar aynı kurulum için başlangıca yeterli, uç değerler ve farklı rulolar için sınırlı.
- Çok geniş, alçak şerit geometriyi ve örgüyü test etmeye uygun. Kesilen gerçek kenar hasarı, kare sınırına giren büyük kusurlar ve 10 px altında bileşenler alan doğruluğunu zorlaştırıyor. Üretimde sabit kamera, poz, çekim hızı ve çözünürlük gereksinimini ayrıca sınamak gerekir. Bu veriyle kamera ve rulolar arası güvenilirlik ispatlanamaz.

**İkinci veri tercihim RAW-FABRID.** [Veri makalesi](https://www.mdpi.com/2306-5729/11/5/116) 709 adet 1792×1024 gri görüntü, ikili maskeler, kırpılmış tam görüntüler ve kaynak kareye bağlı 256² yamalar bildiriyor. [Veri kaydı](https://doi.org/10.17632/db6g85xsyg.1). Doğrudan bölge ve alan doğrulaması için uygun. Çevresel çekim artefaktları kırpıldığı için AITEX kenar sınamasının yerine geçmez. Tam görüntü ve varsa rulo kimliği üzerinden ayırmak, aynı kaynağın yamalarını bölmemek gerekir. [LUSITANOv2](https://www.mdpi.com/2079-9292/15/19/4403) üretim hattında 25.120 tarama ve kutularla konum testine uygun. Kutu alanını gerçek piksel alanı kabul etmem. TILDA’yı Gabor doku kıyası için düşünürüm. Bu alternatiflerde yeni deney yürütmedim.

### Akademik sonuçlar neden daha yüksek görünebilir?

| Doğrulanabilen kaynak ve erişim | Yöntem, bulgu ve bu projeye çıkarım |
|---|---|
| [Silvestre-Blanes vd., 2019, AFID, tam metin, Tablo 4–5](https://riunet.upv.es/server/api/core/bitstreams/52d318c8-921f-4172-ad2f-889effa7dd15/content) | Gabor tabanlı değerlendirmede görüntü düzeyinde 82/105 ve 91/105 duyarlılık, 136/140 ve 124/140 özgüllük. DSR %88,98 ve %87,76. Eşik tercihi hataları farklı yönlerde oynatıyor. Yerel 91 görüntü, maske politikası ve bölme farklı. Bu sayılar piksel F1 değil. |
| [Bissi vd., 2013, yayıncı özeti](https://www.sciencedirect.com/science/article/pii/S1047320313001119) | TILDA, karmaşık simetrik Gabor, PCA ve kumaş özelinde karar. %98,8 tespit, %0,20–0,37 yanlış alarm **yama bazında**. Yerel uygulamada PCA yok. Yama pozitifliği tam karede bir yanlış bölge çıkma olasılığına eşit değil. |
| [Hu, Wang ve Zhang, 2015, PubMed özeti](https://pubmed.ncbi.nlm.nih.gov/25967212/) | Her görüntüde baskın spektral bileşenleri bastırıp wavelet küçültme ve iki ayrı geri dönüşümle düşük ve yüksek frekans kusurlarını ayırıyor. Çok ölçekli yeniden yapılandırma makul bir sonraki karşılaştırma. Mevcut sekiz sabit normal tepesine göre avantajı burada ölçülmedi. |
| [Fabric Defect Detection and Classification Using Image Analysis, 1995, özet](https://journals.sagepub.com/doi/10.1177/004051759506500101) | Düz ve dimi kumaşta otokorelasyonla tekrar birimi buluyor, düğüm ve iplik kalınlaşmalarını istatistik ve morfolojiyle inceliyor. Filtre boyunu örgü birimine bağlamak için gerekçe. |
| [Fabric Defect Detection Using Modified Local Binary Patterns, 2008, yöntem ve özet](https://doi.org/10.1155/2008/783898) | Normal görüntüden yerel ikili desen referansı çıkarıyor. Yerel gri değer sıralamasına dayalı özellikler mutlak parlaklığa alternatif sunar. Küçük bir kusur büyük pencere histogramında kaybolabilir. |
| [Ngan ve Pang, Regularity Analysis, kurumsal özet](https://hub.hku.hk/handle/10722/58843) ve [Motif-based defect detection, yayıncı özeti](https://www.sciencedirect.com/science/article/pii/S003132030700502X) | Düzenlilik bantları üç desen türünde sınanmış. Motif yaklaşımı öteleme simetrisi, fark enerjisi ve normal dağılım sınırları kullanıyor. Düzenli 03 için kaydırılmış yerel referans anlamlı. Tekrarı kararsız kumaşlarda motif varsayımı ayrıca sınanmalı. |
| [Carrilho vd., 2024, yöntem derlemesi](https://www.mdpi.com/2079-9292/13/18/3728) | İstatistiksel ve spektral yöntemlerde doku düzeni ve kusur boyutu belirleyici. Kontrast, çok ölçekli filtre ve yerel sapma yöntemlerini aynı alan protokolünde denemek gerekir. Derlemedeki farklı veri kümelerini tek başarı sıralamasına dönüştürmedim. |

Özet düzeyinde erişilen makalelerden tam metin deney ayrıntısı veya garanti çıkarmıyorum. Yüksek tek sayıların arkasında farklı birim, kusur tanımı, negatif örnek sıklığı, görüntü kırpması ve ayar seçimi olabilir. Projedeki Gabor’un %81,82 görüntü F1 ile %0 özgüllüğü birlikte vermesi bu sorunun doğrudan örneği.

## 7. Mevcut sistemde düzeltilebilecek sorunlar ve deneyler

Aşağıdaki satırlar aynı seed 42 ve tam kare değerlendirmesi. [trace16.m](trace16.m) 15–35, [spots16.m](spots16.m) 3–33, [vertical16.m](vertical16.m) 3–49, [line16.m](line16.m) 13–46. Ana algoritmanın parametrelerini değiştirmeden, yalnız denetim klasöründe alternatif maskeler kurdum. [Tüm sonuçlar](scores.csv) ve [isimlerin açıklamaları](README.md).

| Deney | Temas | ≥0,10 | ≥0,50 | Normal alarm | Mikro F1 | Makro F1 | MAE px | ±%25 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| dual | 45 | 44 | 16 | 2 | 0,6387 | 0,3664 | 419 | 10 |
| step4 | 45 | 36 | 8 | 3 | 0,1426 | 0,2948 | 1666 | 7 |
| dog | 44 | 33 | 10 | 2 | 0,1523 | 0,2673 | 1721 | 3 |
| fft | 26 | 23 | 6 | 0 | 0,1459 | 0,1997 | 1263 | 8 |
| rms | 36 | 30 | 8 | 1 | 0,1642 | 0,2487 | 1490 | 3 |
| local | 42 | 39 | 14 | 2 | 0,1829 | 0,3293 | 1194 | 8 |
| ribbon | 5 | 5 | 2 | 0 | 0,5746 | 0,0374 | 549 | 2 |
| simple | 44 | 42 | 13 | 3 | 0,6451 | 0,3596 | 395 | 10 |
| beforeFinal | 52 | 47 | 10 | 5 | 0,6208 | 0,3809 | 456 | 11 |
| union | 45 | 44 | 12 | 2 | 0,6395 | 0,3691 | 422 | 9 |
| dilate | 45 | 44 | 7 | 2 | 0,6222 | 0,3214 | 523 | 5 |
| shrink | 45 | 42 | 15 | 2 | 0,6395 | 0,3634 | 422 | 11 |
| grow | 45 | 43 | 5 | 2 | 0,5802 | 0,3258 | 729 | 8 |
| plain | 34 | 30 | 13 | 0 | 0,6414 | 0,2677 | 432 | 10 |
| lowWide | 49 | 43 | 12 | 0 | 0,6379 | 0,3584 | 443 | 10 |
| lowHybrid | 60 | 38 | 6 | 13 | 0,3761 | 0,3221 | 2174 | 7 |
| spot3 | 45 | 43 | 14 | 6 | 0,6370 | 0,3574 | 415 | 9 |
| spot4 | 45 | 42 | 12 | 14 | 0,6340 | 0,3402 | 411 | 9 |
| v4s42 | 47 | 45 | 10 | 2 | 0,5233 | 0,3424 | 1046 | 7 |
| line2 | 47 | 46 | 16 | 2 | 0,6210 | 0,3756 | 452 | 10 |

- **Gerçek katkı.** dog, fft ve rms aynı guard ve min20 ile tanısal karşılaştırma. Fourier tek başına daha az yanlış alarm, DoG daha çok temas sağlıyor. rms bu ikisinin her ölçütte en iyisini alamıyor. Yerel dalın F1’i 0,1829. Şerit tek başına yalnız beş kareyi bulduğu halde 0,5746. Final mikro F1’i yükselten baskın etkenin ne olduğu bu deneyde görülüyor.
- **Son eleme.** beforeFinal, son güç ve 50 px kuralını kaldırır. 7 ek temas karşılığında 3 ek normal alarm, 6 daha az yüksek örtüşme. union, geniş desteği çekirdeğe değdiğinde de alır. 963 ilave doğru piksele karşı 1.872 ilave yanlış piksel ve yüksek örtüşmede dört kayıp. Bu kural bazı olaylarda doğru pikselleri atıyor, topluca kaldırılması çözüm getirmedi.
- **Alanı büyütmek.** dilate yerel maskeyi r=2 büyüttü. grow eşik altı komşulara yeniden yapılandırma uyguladı. İkisi de alanı kötüleştirdi. shrink ile çekirdek daraltıldığında ±%25 sayısı bir arttı, yüksek örtüşme bir azaldı. Tek sabit yarıçapla genel alan düzeltmesi savunulamaz.
- **Basit alternatif.** simple = temizlenmiş geniş DoG ∪ şerit. FFT gerektirmeyen karar, seed 42’de daha iyi mikro F1 ve MAE, ama 1 ek alarm ve 3 daha az yüksek örtüşme üretti. ±%25 sayısı değişmedi. Kararı saklanan haritalardan çıkardım, süre avantajını ölçmedim. plain salt V>1 min12 + şerit. lowWide V>0,85 min12 + şerit. lowHybrid Z>0,85 min12 + şerit. Son ikisi üretimdeki diğer eleme kurallarını da değiştiren ayrı adaylardır. 60 temas veren lowHybrid’in 13 normal alarmı var.
- **Referans kontrolü.** lowWide tek koşuda 0/28 normal alarm verdi. Beş ayrı yeniden kurulumda 42, 7, 19, 71, 101 sırasıyla 0, 7, 5, 2, 1 alarm. Birincil sonuçta sessiz kalması genellenmedi. [vert42](vert42.csv), [vert7](vert7.csv), [vert19](vert19.csv), [vert71](vert71.csv), [vert101](vert101.csv) içindeki v1. Aynı 63 kusur yeniden kullanılıyor.
- **Yeni ince ölçek.** 1/4 DoG, medyan/MAD, normal tepe maksimumu veya medyanı, 0,62 destek, 13×13 yerel tepe ve 5 px. spot3/4 mevcut maskeyle OR. Yeni temas yok, normal alarmlar 6 ve 14. Küçük kusurun tek çözümü küçük Gauss seçmek değil. [spots.csv](spots.csv).
- **Düşey pilot.** Düşeyde σ=16 ile biriktirilen yatay σ=2 ve 12 farkı, normal maksimumuyla kalibrasyon ve düşey geometri. Kalın maskeyi DualStrict’e eklemek (v4s42) MAE’yi 1.046’ya çıkardı. lowWide üzerine eklenen geniş düşey kol beş tohumun tamamında mikro F1’i geriletti. Sonra yatay yerel maksimum çevresinde en çok beş piksellik şeritler alıp mevcut adaylara değen desteği dışladım. [line2](lines.csv) ile [0068](panels/0068_023_02_line.png) IoU 0,222, [0069](panels/0069_023_02_line.png) 0,131 oldu. 0030’da 1.158 yanlış piksel oluştu, 0070 daha da kötüleşti. Makro F1 biraz yükseldi, mikro F1 düştü. Dört kare değişti. Bu takip deneyi aynı hataları gördükten sonra tasarlandı. Yeni üretim adayı olarak önermiyorum.

## 8. Yeniden tasarlasaydım

Mevcut dondurulmuş sürümü kıyas noktası olarak korur, ikinci bir MATLAB prototipi kurardım. İlk hedefi düzenli örgüde 006 ve 010, ayrı hedefi küçük 019/030 ve düşey 002/023 olarak koyardım. Kalan türleri ölçmeye devam eder, az sayıda örnekten garanti çıkarmam.

1. **Giriş ve sınır.** Kumaş reçetesi bilinen sabit çekim. Gri dönüşüm bir kez. Her yatay bantta dıştan içe parlaklık ve doku değişimiyle kenar tahmini, bantlar arasında sağlam doğru/eğri uydurma. Düz bir sütun kesimi yerine iç alan, geçiş ve kesin dış alan. Geçişte ölçümü tamamen yasaklamadan kenara paralellik ve sağlam kenar profiliyle karşılaştırma. Ham tam koordinatlar ve GT korunur.
2. **Normal model.** İç bölgede satır ve sütun yönünde otokorelasyon veya normalize gecikme benzerliği. Ana periyodu, harmonikleri ve kararlılığını ayrı kaydetme. Kararsız kumaşta periyot dalını kapatma. Referans olarak yerel enerji, işaretli açık/koyu kontrast ve örgü fazına göre eşlenmiş komşu tekrarların medyanı. Eşikleri tek normal maksimumu yerine her referansı sırayla dışarıda tutarak gözlenen sahte bileşen dağılımına göre seçme.
3. **Aday üretme.** Geniş DoG ve yatay uyumsuzluk dalını açıklanabilir temel model olarak tutma. Düşey ve kısa yatay izler için yön boyunca kararlı yanıt arama. Nokta için işareti koruyup çevre halkası ve yerel doku enerjisini birlikte ölçme. Gabor ve GLCM karşılaştırma olarak kalır. Fourier’i ancak aynı son işlem altında bağımsız fayda sağlarsa karar yoluna eklerdim. Çok sayıda ardışık 10/20/50/60 kuralı yerine her geometri için bir tohum ve bir büyüme kararı.
4. **Alanı ayrı çıkarma.** İlk alarmı başlangıç noktası sayarım. Çizgide merkez hattına dik kesitlerde aynı fazdaki normal komşuya dönüş sınırını, lekede halkanın medyan ve MAD değerine göre işaretli bağlı bölgeyi ararım. DoG’nun karşı işaretli halesini alana katmam. Destek belirsizse alanın güvenilir olmadığını belirtirim. Donanım kalibrasyonu olmadan px ve paydası tanımlı yüzde veririm.
5. **Doğrulama.** Eşit sayıda yeni rulo ve çekim koşulu bulunabiliyorsa rulo bazında dış doğrulama. Mevcut veride dev içinde referans ve aday seçimini ayıran iç döngü, görüntü bazında sabit dış katlar. Dev geçmişte görüldüğü için bunu bağımsız final saymam. Aynı görüntüden yama sızıntısını engellerim. Birincil başarıyı normal alarm, ≥0,50 eşleşme ve ±%25 alanı birlikte gözeterek tanımlarım. Ayrıca her kusur ailesine göre kırılım, GT bileşen sayısı, FP/birim kumaş alanı ve süre veririm. Bu bölümdeki yeni mimarinin tamamı denenmedi.

## 9. Fayda ve maliyete göre çözüm planı

| Sıra | Teknik değişiklik | Beklenen fayda | Zorluk ve risk | Kanıt durumu |
|---|---|---|---|---|
| 1 | Rapora aynı 91 karede dört nihai yöntem, ayrı alarm/temas, makro değerler, ortak alan ve IoU ölçütü, üç yanlış konum örneği eklemek | Yanlış başarı yorumunu giderir, savunmayı güçlendirir | Düşük. Tarihsel tablolarla karıştırmamak gerekir | Sayılar yeniden üretildi, rapor değiştirilmedi |
| 2 | Kapak, katkı, lisans ve test durumunu tamamlamak. Bilinen kumaş ve gri giriş sözleşmesini demoda açık göstermek | Doğrudan teslim ve demo riskini azaltır | Düşük. Kullanım izni doğrulanmadan ham görüntü paylaşılmamalı | Belge ve RGB kontrolü yapıldı, canlı prova yapılmadı |
| 3 | Simple ve DualStrict’i sabit karşılaştırma olarak tutmak. Yeni sürümde RGB’yi açıkça işlemek, arayüzde Z, V, şerit ve son maskeyi ayırmak | Anlaşılabilirlik ve hata teşhisi | Düşük–orta. Tek skor tüm kararı temsil etmiyor | Simple ölçüldü, arayüz değişikliği denenmedi |
| 4 | Sınır eğrisi ve geçiş modeli. 0093, 0076, 0102 ve sağlamları birlikte değerlendirmek | Yanlış kenar bölgelerini ve gerçek kaybı azaltma olasılığı | Orta. Gerçek kesik kenarı baskılama riski | Mevcut guard etkisi ölçüldü, yeni eğri hipotez |
| 5 | Tip bazında aday ve ayrı alan çıkarımı. Özellikle merkez hattına dik kesitler | Alan ve yüksek IoU için en önemli potansiyel | Orta–yüksek. Faz hatası veya halo büyümesi | Düşey pilot kısmi konum kazandı, genel alan büyütme başarısız. Yeni sınır kestirimi denenmedi |
| 6 | Referansları sırayla dışarıda bırakmak, farklı ruloda ve RAW-FABRID’de doğrulamak | Eşik oynaklığı ve genelleme belirsizliğini ölçer | Yüksek. Yeni veri, lisans, farklı ölçek ve yeniden kalibrasyon | Referans duyarlılığı ölçüldü, bağımsız aktarım bilinmiyor |

Hiçbir satır dondurulmuş çalışmanın ayarlarını geriye dönük değiştirme önerisi değildir. Onaylı final protokolünde aynı sürüm ve ayarlar korunmalı. Yeni tasarım ayrı sürüm ve değerlendirme planı gerektirir.

## 10. Öğretim üyesi değerlendirmesi ve teslim kararı

**Ders düzeyinde** özgün işleme, karşılaştırma, veri temizleme ve hatalar üzerinden savunulabilecek ciddi bir çalışma var. 006 ve 010 örnekleri, gerçek konum bilgisi üreten bir uygulama bulunduğunu gösteriyor. **Alan analizi** doğru piksel sayma ve hatayı ölçme düzeyinde yapılmış. Genel amaçlı doğru alan tahmini iddiası desteklenmiyor. Endüstriyel kabul için farklı rulo, çekim değişimi, üretim sıklıkları, hız ve en küçük güvenilir kusur ölçüsü eksik. Bunları ders için otomatik geçme şartı saymam.

Puanı özellikle nihai yöntemlerle tarihsel sonuçların karıştırılmasından, tek temasın başarı diye sunulmasından, alanın güvenilirliği için dayanak eksikliğinden, küçük örneklerle genellemeden ve açıklanamayan kurallardan kırardım. Savunmada neden FFT tepe sayısı sekiz, neden 50 px, neden yalnız sol koruma, neden k’nın ilk minimumu, neden Z yüksekken maske boş, neden yüksek görüntü F1’e rağmen Gabor işe yaramıyor sorularını sorardım. Sadece kodu okuyarak yanıt vermek yerine ara görüntü ve karşı deney isterdim.

**Teslimden önce.** [HTML kaynak](../../docs/report/report.html) 73, 392–413, 433–438 ve 450 ile rapor s. 1, 21–22, 25–28’de öğrenci numaraları, katkı onayı, test tabloları ve veri kullanım notları kontrol edilmeli. Açık TODO’lar giderilmeli. Planlanmış kör test için [protokol](../../docs/FINAL_PROTOCOL.md) 18–son uyarınca ekip onayı alınırsa dondurulmuş sürüm bir kez değerlendirilir. Henüz yapılmadıysa gerçekleşmiş gibi gösterilmez. Onay yetişmezse boş sonuç tablosu yerine dev kapsamı ve nihai genellemenin ölçülmediği açıkça yazılır. Bu denetimde yeni test koşusu yapılmadı.

**Canlı demo sırası.** 0001_000_01 sessiz normal, 0046_019_04 iyi küçük leke (29 gerçek, 30 tahmin, IoU 0,844), 0102_010_03 şerit ve kenar kaybı, 0065_022_00 yanlış konum, 0006_000_05 normal alarm. [GUI](../../app/fabricDefectApp.m) 299–335 ilk çağrıda Improved kalibrasyonu yapar. Reçetesiz dış görüntüde referanslı yöntemler atlanabilir. ROI düğmesi Improved’ın iç ROI’sini kapatmaz. Hibrit ekranı şerit kararını göstermediğinde maskenin neden oluştuğu ayrıca açıklanmalı. Bu değerlendirme kaynak ve MATLAB çağrısına dayanır, GUI’yi etkileşimli çalıştırmadım.

**Benim kendi üniversite projem olsaydı mevcut dosyaları bugün olduğu gibi teslim etmezdim.** Önce raporun eksik alanlarını tamamlardım. Dört yöntemi aynı koşullarda gösterir, 15 sessiz kaçışı üç yanlış konumdan ayırır, alan sonucunu 10/63 ve ortak başarıyı 8/63 olarak açıkça yazardım. İki kişi de en az bir başarıyı ve bir hatayı kaynaktan son maskeye kadar açıklayabilene dek prova yapardım. Bu düzeltmelerle, dondurulmuş DualStrict’i koruyarak sınırlılıkları ölçülmüş bir ders prototipi olarak teslim ederdim. Kullanıcının güvenilir alan ölçümü beklentisi için sonraki çalışmayı doğrudan yerel sınır kestirimine ayırırdım.

