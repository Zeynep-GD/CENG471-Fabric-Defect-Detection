# ID17 · Zeynep için teknik devir

13 Aralık 2026 · CENG471 · Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques

**Devam kararı** — Kod ve GUI çalışıyor. Güvenilir tespit ve alan ölçümü henüz çözülmedi. İlk çalışma konusu, doğal kenarı dışarıda bırakırken gerçek kenar kusurlarını korumak. Nihai yöntem seçilmedi. **Held-out kümesi değerlendirmeye açılmadı. Final test yapılmadı.** Önce [ajan başlangıcını](../AI_HANDOVER.md), sonra bu belgeyi ve [denetimi](../audit/DENETIM.md) okuyun.

## A. Projenin amacı ve gereklilikleri

Özgün teklif, CENG471_project_topics_2026_2027fall_2.xlsx dosyasının Sheet1 sayfasında 34–35. satırlardaki ID17 kaydıdır. Ders dosyaları kişisel bilgiler içerdiğinden buraya özetleri alındı. Eski [proje planı](../PROJECT_PLAN.md) 7 Aralık'taki durumu yansıtır.

- Kontrollü endüstriyel kumaş görüntüsünde iplik kopması, delik ve dokuma bozukluğu gibi düzensizlikleri bulmak, yerini göstermek ve alanını ölçmek amaçlanıyor. Girdi gri görüntü ve referans gereken yöntemlerde bilinen kumaş kodu. Çıktı aynı boyutta mantıksal maske, bileşen kutuları, piksel alanı ve oranı. Her örnek kusur türünün yerel veride bulunduğunu varsaymayın.
- Teklif MATLAB'da klasik ön işleme, Gabor ve GLCM doku analizi, eşikleme ve morfoloji, açık veri, anotasyonlarla kesinlik, duyarlılık, F1 ve IoU kıyası, kumaş ve kusur türü analizi içeriyor. Baseline ilk iş bölümünde. Gabor ve GLCM karşılaştırmada kalmalı. En iyi yöntemin hangisi olacağı açık. CNN, YOLO ve hazır derin öğrenme modelleri kullanılmayacak.
- GUI, Improved, iki ROI ve pilotlar ek çalışmalar. Otomatik kusur sınıflandırması, rastgele telefon fotoğrafları, mm² ve belirli bir başarı barajı teklif şartı değil.
- CENG471_Project_Guidelines_2026_2027.pdf §§1–8 ve 12–14 açıklanabilir özgün uygulama, matematik ile kodun ilişkisi, analitik literatür, izlenebilir veri ve lisanslar, tekrarlanabilir karşılaştırma, zor örnekler, ara çıktılar ve sınırlılıkların tartışılmasını ister. §§9–11 en az 15 sayfa PDF, slayt, en az 10 dakika yüz yüze sunum, 5 dakika soru ve canlı demo gerektirir. Çalışır kaynak kodu, bağımlılıklar, kurulum ve veri erişimini verin. İki kişi hem kod hem değerlendirme katkısını göstermeli ve tüm sistemi savunabilmeli. Temel sorulara cevap verememek bireysel sıfır nedeni.
- Teklifte Zeynep doku ve değerlendirme, Duhan hazırlık ve baseline üstlenmişti. Uygulamada görevler değişti. Gerçek katkılar ve ajan desteği [katkı kaydında](contributions.md), [Zeynep'in](zeynep_notes.md) ve [Duhan'ın](duhan_notes.md) notlarında. [Türkçe çalışma rehberini](duhan_study_guide_tr.md) güncel kodla karşılaştırın.

## B. Mimari ve ilk çalıştırma

Depo kökünde MATLAB R2026b, Image Processing Toolbox ve Java destekli oturum kullanın. Tam arşiv hazırlığını başlatmayın. [Dev kurulumu ve görsel üretimi](../audit/README.md) güncel başlangıç yoludur.

|Yol|Görev|
|---|---|
|[config/defaultConfig.m](../config/defaultConfig.m)|Pencere, sigma, eşik, morfoloji, ROI, rastgele tohum ve varsayılan yöntem.|
|[dataset](../dataset/README.md), [prepareDataset](../experiments/prepareDataset.m)|Ham PNG denetimi, istisnalar, parçalı maske birleşimi ve kalıcı manifest. Tam hazırlık bütün arşivi tarar. Dev için [prepareDevMasks](../audit/prepareDevMasks.m) kullanın.|
|[main.m](../main.m), [runDetection](../src/runDetection.m)|Tek görüntü arayüzü ve ortak hesaplama. main diskten kumaş referansı yükler. runDetection ham görüntü, yöntem, cfg ve referans alır. Baseline için ref boş.|
|[preprocessImage](../src/preprocessImage.m), [postprocessMask](../src/postprocessMask.m)|Gri ton ve [0,1] ölçeği, Gauss σ=0,8. Yöntemden sonra disk yarıçapı 1 açma, 2 kapama, sonra 20 px altını silme.|
|[detectFabricROI](../src/detectFabricROI.m), [detectFabricROIv2](../src/detectFabricROIv2.m)|İlki isteğe bağlı sabit dış plato kontrolü. İkincisi Improved'un skordan önce kullandığı uyarlamalı kırpma.|
|[analyzeDefects](../src/analyzeDefects.m), [evaluateMetrics](../src/evaluateMetrics.m), [visualizeResults](../src/visualizeResults.m)|8-bağlı bölgeler, kutular, alan, GT ile piksel sayımı, ara sonuçların çizimi.|
|[splitGaborDevelopment](../experiments/splitGaborDevelopment.m), [evaluateDev](../experiments/evaluateDev.m)|Üç referanslı yöntemin ortak dev ayrımı ve karşılaştırma. [calibrateThreshold](../experiments/calibrateThreshold.m) isteğe bağlı yüzdelik, [optimizeGabor](../experiments/optimizeGabor.m) önceki revizyon taraması.|
|[evaluateFinal](../experiments/evaluateFinal.m)|Tüm 84 sağlam dev ile ayrı protokol. Test için onay ve tek koşu koruması var. Şimdilik çalıştırmayın.|
|[app](../app/README.md), [tests](../tests), [audit](../audit/README.md)|Arayüz, regresyon testleri, denetim betikleri ve taşınabilir sayısal kanıtlar.|
|results, [docs/report](report), [docs/presentation](presentation)|Yerel cache ve deney çıktıları, rapor ve sunum taslakları. Sonuç ve MAT dosyalarını körlemesine başka bilgisayara taşımayın.|

**Akış** — Görüntüyü oku → ön işle → kumaşa uygun referansla skor üret → eşikle → maskeyi temizle → gerekiyorsa ortak ROI uygula → bölgeleri ve alanı say → varsa GT ile kıyasla. GT, üretim detektörüne girdi yapılmaz. runDetection çıktısındaki processed, score, rawMask ve mask sırasıyla sorunun hangi adımda oluştuğunu gösterir. Alan nnz(mask), yüzde paydası tüm kare. Kutunun içindeki sağlam boşluk alan sayılmaz.

**Başlangıç kontrolleri** — Yeni MATLAB oturumunda depo kökünden aşağıdakileri çalıştırın. Son satırı yalnız dev dosyalarını hazırladıktan sonra kullanın.

```matlab
addpath('audit','src','config','experiments','app')
verifyEvidence
checkHandover(false)
prepareDevMasks
```

Masaüstünde yeni oturumda `addpath('audit'); checkHandover(true)` ile gerçek tıklama testini de çalıştırın. Gerçek veri üzerinde topluca test çağırmayın. testGui bir engellenmiş dosyayı kopyalar. checkHandover bunu geçici sentetik dosyalarla sınar.

**GUI** — Yalnız dev dosyaları olan kopyada `addpath('app'); app = fabricDefectApp();` çalıştırın. [guiImageCatalog](../app/guiImageCatalog.m) listesinden referans olarak işaretlenmemiş bir normal ve bir kusurlu seçin. Kumaş ve normal/kusurlu filtrelerini deneyin. Method → Run tek sonucu, Compare all dört maskeyi ve metrikleri gösterir. Zoom in/out, sürükleme ve Reset zoom ile inceleyin. Improved kendi ROI'sini kullanır. Fabric ROI kutusu onu değiştirmez. [guiReferences](../app/guiReferences.m) ilk kullanımda 8 normal/kumaş ile results/calibration altında iki ROI ayarı için ayrı önbellek kurar. Kod değiştiğinde eski cache geçerliliğini kontrol edin. [guiResolveImage](../app/guiResolveImage.m) yol ve gerektiğinde dosya baytlarını kıyaslar. Harici bilinmeyen görüntüde yalnız Baseline çalışır. Test dosyalarının da bulunduğu kopyada GUI'yi başlatmayın.

**Deney** — Yeni oturumda aşağıdaki ilk iki satır küçük dev kontrolü, son satır tam karşılaştırmadır. Çıktı results/metrics/dev_eval altında tarihli dizine gider. errors.csv ve errorCount kontrol edilmeli. CLI için varsayılan calibrateGabor, calibrateGLCM, calibrateImproved çağrıları 12 normal/kumaş kullanabilir. Aynı referans seçiminden emin olmadan GUI ile CLI sonucunu karşılaştırmayın.

```matlab
addpath('config','src','experiments')
evaluateDev('Methods',"baseline",'MaxImages',2)
evaluateDev('Methods',["baseline","gabor","glcm","improved"])
```

## C. AITEX ve veri ayrımı

[Resmî AFID](https://www.aitex.es/afid/) tanımı 245 görüntü, 7 kumaş, 140 sağlam, 105 kusurlu. [Yerel arşiv kaydı](../dataset/README.md) 247 görüntü ve 107 ham maske bildiriyor. [Üç dışlama](../dataset/exclusions.csv) sonrasında [manifest](../dataset/manifest.csv) 244 satır. Kimlik biçimi nnnn_ddd_ff, son ikisi kusur ve kumaş kodu. Kumaşlar 00–06. MATLAB satır × sütun 256×4096, 0094_027_05 için 256×3796. Koordinatları özgün boyutta tutun.

|Ayrım|Sağlam|Kusurlu|Kullanım|
|---|---:|---:|---|
|[Dev referans](../audit/cal.csv)|56|0|Tohum 42, 7×8 normal|
|[Dev değerlendirme](../audit/eval.csv)|28|63|7×4 farklı normal ve tüm dev kusurlular|
|Held-out|56|41|97 kapalı örnek, geliştirme dışında|

Dev toplamı 147. Yeni ayrım üretmeyin. Önceki arşiv hazırlığı ve manifest oluşturma, kör performans deneyi değildir. **Held-out üzerinde final değerlendirmesi yapılmadı.** Eşik, örnek gösterimi, hata analizi veya dosya kontrolü için de test verisini açmayın. Aynı rulodan karelerin bağımsızlığı doğrulanamıyor. Beş tohum aynı kusurluları tekrar kullanıyor.

Maskede sıfır zemin, pozitif gri kusur. 63 dev anotasyonunun 37'sinde tam beyaz yok. Beyaz eşitliği kullanmayın. Alfa içeren 8 kaynakta tamamen saydam piksel yok. 0044_019_04 ve 0097_030_03 için iki parçayı mantıksal VEYA ile birleştirin. Denetimde 63/63 kanonik maskeyle birebir eşleşti. Normallerde ayrı maske yok, boş maske varsayılır. 63 kusurlu görüntüde 76 bağlantılı GT bölgesi ve 83.711 piksel var.

Dev kodları 002 çözgü kopması, 006 iplik kopması, 010 atkı kopması, 016 atkı kıvrılması, 019 tüy topağı, 022 kesik kenar, 023 kırışıklık, 025 çözgü topağı, 027 düğüm, 029 kirlenme, 030 nep. 000 sağlam. [Grup tablosu](../audit/groups.csv) ilk bölümde üç haneli kusur, ardından iki haneli kumaş kodu kullanır. 02 ve 03 birlikte 41/63 kusurlu örneği taşıyor.

**Veri kararı** — AITEX aynı karelerde hem gerçek kenar sorununu hem piksel alanını sınamaya izin veriyor. [RAW-FABRID](https://data.mendeley.com/datasets/db6g85xsyg/1) 709 tam kare ve 204 maske ile ek kontrol adayı. Kenarları önceden kırpılmış, AITEX'teki sorunun çözümünü kanıtlamaz. Kaynak kareyi bölmeden gruplandırın, ölçeği ve kumaş kodunu yeniden kalibre edin. [LUSITANO](https://kailashhambarde.github.io/Lusitano/) alarm için, [v2](https://zenodo.org/records/22150068) kutu için uygun, v2 piksel maskesi vermiyor. [ZJU-Leaper](https://nico-zck.github.io/zju-leaper/) desen çeşitliliği, [BDFD9](https://data.mendeley.com/datasets/z49cc7zvfc/3) telefon çekimi ve çokgenler sunuyor. Alternatifler belgelerden incelendi, deney yapılmadı.

## D. Yöntemlerin teknik özeti

1. **[Baseline](../src/detectBaseline.m)**. |I − ortalama₃₁ₓ₃₁(I)| > 0,08. Hızlı ve harici referanssız. Pencere iki farklı yüzeyi içerince doğal kenarı ve örgü periyodunu da seçiyor. Ham eşikte yaklaşık 9,88 milyon yanlış piksel.
2. **[Gabor](../src/detectGabor.m)**. [Filtre bankası](../src/extractGaborFeatures.m) 4/8/16 px ve 0/45/90/135° ile 12 büyüklük üretir. [Kalibrasyon](../experiments/calibrateGabor.m) kumaş başına kanal ortalaması ve sapması bulur. [Skor](../src/gaborAnomalyScore.m) z değerlerinin kare ortalamasının karekökü >3. Yönlü doku değişimini ölçer. Tek yöndeki kusur zayıflayabilir, doğal doku değişimleri geniş alanda alarm oluşturur. Standart Gabor ile opsiyonel revised ayrı tutulmalı.
3. **[GLCM](../src/detectGLCM.m)**. [Özellikler](../src/extractGLCMFeatures.m) 32×32 pencerede adım 8, 16 gri seviye ve dört yakın komşu yönünde simetrik çift olasılığı. Kontrast, korelasyon, enerji, homojenlik yön ortalaması alınır. [Normal pencere referansına](../experiments/calibrateGLCM.m) göre z-RMS >3. Örtüşen pencerelerin maksimum skoru kullanılır. Bölgesel dokuyu özetler, küçük lekeyi seyreltebilir. a4ae324 düzeltmesi ortak ROI açıkken sınırı aşan pencerelerin boyamasını önler. Varsayılan ortak ROI kapalı.
4. **[Improved](../src/detectImproved.m)**. [v2](../src/detectFabricROIv2.m) 32 sütunluk bloklarla parlaklık, yüksek frekans sapması ve yönlü farkları inceler. Tolerans 5, durma 2 olağan blok, pay 16 px, arama oranı 0,30. [DoG skoru](../src/improvedScore.m) kırpılmış dokuda |G₂∗I − G₈∗I|, simetrik dolgu ve özgün sütunlara geri yazma. [Referans](../experiments/calibrateImproved.m) normal ROI piksellerinin 0,9999 yüzdeliği. Açıklanabilir, orta ölçekli izlerde işe yarar. Kirli normal kuyruk eşiği yükseltir, düzgün geniş kusurun içi silik kalır.

## E. Bağımsız denetim ve kanıtlar

[DENETIM §§2–6](../audit/DENETIM.md) ayrıntılı kaynak satırlarını ve görsel yorumlarını içerir. [Yerel görsel üretimi](../audit/README.md) sonrasında audit içindeki dosyaları açın. Panellerde ilk satır görüntü ve GT, sonraki dört satır yöntemlerin skor, ham ve son maskeleri, son satır Pilot A'dır.

|Kanıt düzeyi|Bulgu ve kontrol noktası|
|---|---|
|Doğrulanmış raporlama hatası|[evaluateDev 217–235](../experiments/evaluateDev.m#L217) genel ROI açıksa v1 kaybını sayıyor. Improved kendi v2'sinde [0102_010_03](../audit/improved.csv) için 1.971 gerçek piksel kaybettiği halde eski sayaç 0. F1 tam GT üzerinden doğru. Görsel 0102_010_03.png.|
|Gözlenen sınır sorunu|[v2 20–60](../src/detectFabricROIv2.m#L20) ilk iki olağan blokta durabiliyor. 0005_002_01'de yaklaşık 480. sütundaki geçişe karşı yalnız 80 sütun kesiliyor. [Improved](../audit/improved.csv) yanlış piksellerinin 69.759/71.426'sı (%97,7) ilk 512'de. edges.png, strips.png ve 0005_002_01.png. Fiziksel kaynağı kesinleşmedi. Dik çizgilerin tamamını silmeyin.|
|Kontrollü deney|[controlROI](../audit/controlROI.m) ile aynı yöntem ve yüzdelikte sınır kuralını değiştirince [00 eşiği](../audit/thresholds.csv) 0,2477'den 0,0492'ye indi. Kenar normal kalibrasyonunu etkiliyor. 0002_002_00.png örneğinde eski GT tepe skoru yalnız 0,0743.|
|Tasarım sınırı|[postprocessMask 14–24](../src/postprocessMask.m#L14) 20 px altını siliyor. On görüntünün GT toplamı bundan küçük. [Improved](../audit/improved.csv) ham temas 31, açmadan sonra 30, sonda 20.|
|Ölçülen başarısızlık|[GLCM](../audit/glcm.csv) ham eşikte bile 0 TP. 0002_000_02.png normalinde 59.392 yanlış piksel. [Gabor](../audit/gabor.csv) 5.405.205 yanlış pikselin yalnız 498.093'ünü ilk 512'de üretiyor. Sadece kenarı düzeltmek yetmez. 0016_006_02.png.|
|Metrik sınırı|[evaluateDev 230–236 ve 279–282](../experiments/evaluateDev.m#L230) tek ortak pikseli temas sayar. 0102_010_03'te 15/30.545 bile isabet. [Alan ölçümü](../src/analyzeDefects.m) tahmini sayıyor. [Özette](../audit/summary.csv) Improved alan MAE 2.010 px, ±%25 içinde 1/63, IoU ≥0,50 yalnız 2/63.|
|Henüz hipotez|Doku periyoduna göre ölçek, satır bazında sınır, ayrı kenar modeli veya yönlü çizgi desteği iyileştirebilir. Kontrollü deneyle sınanmadan bunları sonuç gibi yazmayın.|

## F. Aynı development protokolünde sonuçlar

[verifyEvidence](../audit/verifyEvidence.m) her satırı aşağıdaki kaynaklardan yeniden toplar. Mikro F1 = 2TP/(GT + TP + FP). GT toplam gerçek piksel sayısıdır. FP'ye normaller de dahildir. Temas en az bir TP, normal alarm en az bir tahmin pikselidir.

|Yöntem ve kaynak CSV|Piksel F1|Temas /63|Normal alarm /28|
|---|---:|---:|---:|
|[Baseline](../audit/baseline.csv)|0,0300|50 · %79,4|28 · %100|
|[Gabor](../audit/gabor.csv)|0,0059|18 · %28,6|28 · %100|
|[GLCM](../audit/glcm.csv)|0,0000|0 · %0|16 · %57,1|
|[Improved](../audit/improved.csv)|0,0844|20 · %31,7|4 · %14,3|
|[Improved + yeni ROI](../audit/control.csv)|0,1535|42 · %66,7|1 · %3,6|
|[Pilot A, k=2 ve t=1](../audit/pilot.csv)|0,2169|40 · %63,5|3 · %10,7|

**Nasıl okunur?** Baseline tüm normallerde alarm verdi. Improved kusurluların 30'unda bir şey çizdi ama 10'unda gerçek yere hiç değmedi. 4 normal alarmının tümü 05 kumaşında. IoU ≥0,10 sağlayan kareler Improved, ROI kontrolü ve Pilot A için 12, 32 ve 38. IoU ≥0,50 için 2, 8 ve 11. Temas artışı tek başına güvenilir alan sağlamıyor.

**ROI A** — [controlROI](../audit/controlROI.m) sütun ortalaması, sapması ve dikey farkı 12 sütunda yumuşatır. Sağ %60'ın medyanıyla karşılaştırır. Soldaki %35'te 20 sütunun en az 14'ü sıra dışı olan son merkeze 32 px ekler. Aynı sınırla referansı yeniden kurar. Eski DoG ve temizlik korunuyor. 019'da 4/24 → 21/24 ancak 010'da 2/5 → 1/5. 6.602 GT pikseli kesiliyor. **0030_019_02, 0062_022_00, 0091_030_01, 0092_030_01, 0094_027_05 tamamen dışarıda.** Aynı sınırı kullanan [pilot kayıtlarında](../audit/pilot.csv) lost=gt>0 ile bulunabilir.

**Pilot A** — [pilot.m](../audit/pilot.m) geniş DoG σ=3/12, medyan ve MAD ile ölçekleme, 5×5 ortalama, kumaşın sekiz normalindeki en yüksek tepkiye göre eşik kullanır. Güçlü tohumdan 0,65 kat eşiği geçen bağlı komşulara büyür. Minimum 12 px. Konum ve alan ölçümleri daha iyi, ancak alan MAE 1.250 px ve ±%25 içinde yalnız 9/63. Birlikte değişen adımların tek tek katkıları bilinmiyor. [Beş tohumda](../audit/robustness.csv) 35–51 temas ve 1–6 normal alarm var. Aynı kusurluları kullanan duyarlılık deneyi.

**Aynen tekrarlamaya değmeyen denemeler**

- [Pilot B](../audit/pilotB.m) ilk olağan 64 sütunu aradı. 43 temas, 6 alarm ve 7.405 kayıp GT pikseli. Daha erken durma güvenli sınırı garanti etmedi.
- [Pilot taraması](../audit/summary.csv) t=0,8 ile 53 temas ama 15 alarm, t=1,2 ile sıfır alarm ama 28 temas. Enerji tek başına F1 0,0089, tüm kanalların maksimumu 0,0429. Her özelliği birleştirmek işe yaramadı.
- [Önceki eşik taraması](duhan_notes.md) 0,99/0,999/0,9999 ile GLCM'yi kurtarmadı. [Önceki 48 varyant ve temizlik tablosu](report/dev_results_tables.md) küçük 019 noktalarında yalnız son filtreyi gevşetmenin sınırlı kaldığını bildiriyor. Bunlar tarihsel kayıt, bu devirde yeniden koşulmadı. Farklı özelliği veya referansı aynı kontrollü protokolle yeniden sınamak serbest.

## G. Gerçek durum ve geçmiş

Zeynep'in 6fc91f4'e kadarki hazırlık, Baseline, Gabor, ROI ve ölçüm geçmişi Duhan'ın dalının atası. Duhan dalında runDetection 6aed92e, GLCM d7c8f3b, GUI 14ddddf ve ee72397, Improved e4af784, GLCM pencere düzeltmesi a4ae324, GUI entegrasyonu ca340e1, korumalı değerlendirme 0d02f52, rapor ve sunum 9e063f0. Denetim paketi 4cc45c4. Bu kayıtlar katkı günlüğü ile birlikte okunmalı.

[PDF](report/CENG471_ID17_report.pdf) ve [slayt](presentation/CENG471_ID17_slides.pptx) **taslak**. Yazılım büyük ölçüde hazır, dört yöntem uygulanmış, pilotlar yalnız audit içinde. Final yöntemi seçilmedi, alan yeterli değil, final testi yapılmadı. Eski raporu cilalamak teknik sorunu çözmez.

## H. Sonraki işler ve karar noktaları

1. Aynı 56/91 ile geçiş ve doku dağılımını inceleyin. Referans, ROI ve skoru birer birer değiştirin. Her adımın etkisini ayrı tabloya yazın.
2. Etkin ROI kaybını tam GT'den ölçün. Beş tam kayıp, 0102 ve gerçek kenar kesikleri için regresyon listesi oluşturun. Kesilen GT'yi değerlendirmeden çıkarmayın.
3. Nokta, çizgi ve geniş alan için ayrı ölçek veya doku özelliklerini karşılaştırın. Yöntemi GT tür koduyla seçmeyin.
4. Aday bulma ile hassas alan çıkarımını ayrı ölçün. İnce izin aşırı kalınlaşmasını ve geniş kusurun yalnız kenarının bulunmasını gözleyin.
5. Düzeltilmiş referans ve ortak ROI ile Gabor ve GLCM'yi yeniden sınayın. Mevcut sonuçları karşılaştırma satırı olarak saklayın.
6. İlk deneyden itibaren temas, IoU, yanlış bölge sayısı, normallerde alarm, alan MAE, ±%25 ve tür bazlı dökümü tutun. İlk tartışma hedefi IoU ≥0,10 olan en az 45/63 kare, en çok 3/28 alarm, sıfır tamamen kesilmiş kusur. Bunlar ders şartı değil.
7. Gerekirse RAW-FABRID tam kareleriyle ek kontrol yapın. Veri seçme ölçütünü sonuçları görmeden kaydedin.
8. Savunulabilir aday bulunduğunda ortak runDetection, GUI ve referans önbelleğine entegre edin. İzole testleri ve dev kıyasını tekrarlayın.
9. Duhan ve Zeynep birlikte yöntem, eşikler, kalibrasyon, commit ve ölçütleri dondursun. evaluateFinal'in seçilen yöntemi gerçekten içerdiğini kontrol edin. Ortak açık onaydan sonra tek final koşusu ayrı görevdir. Bu devir onayı final izni vermez.
10. Gerçek final sonuçlarıyla rapor, sunum, canlı örnekler ve katkı beyanını eşleştirin. Dev ile finali ayrı gösterin.

Zeynep mevcut pilotları benimsemek zorunda değil. Daha iyi bir klasik yöntemi aynı veri ayrımı ve başarısızlık örnekleriyle gerekçelendirebilir.
