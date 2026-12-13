# CENG471 · ID17 — Kumaş kusuru tespiti ve alan analizi

**Bağımsız teknik denetim · 12 Aralık 2026 · 9e063f0 · MATLAB R2026b · yalnızca development**

**Kararım** — AITEX'i koruyun. İlk geliştirme işini kumaşın başlangıcını ve normal tepki dağılımını birlikte modellemeye ayırın. Mevcut uygulama karşılaştırmalı ders deneyi olarak anlamlı. Kusurun yerini ve alanını güvenilir veren bir prototip olarak henüz kabul etmem. Bunu en iyi anlatan örnek, 30.545 kusur pikselinden yalnızca 15'ini bulan bir çıktının başarılı sayılması.

## 1. Ne vaat edildi?

CENG471_project_topics_2026_2027fall_2.xlsx (ID17) Sheet1, 34–35. satırlar ile CENG471_Project_Guidelines_2026_2027.pdf yönergesini ve [planı](../PROJECT_PLAN.md) birlikte okudum. Bulunan bağımsız Proposal DOCX dosyaları başka derslere ait. Esas aldığım teklif konu tablosundaki metin.

- **Projeye özgü sözler** — MATLAB, klasik ön işleme, Gabor ve GLCM ile doku incelemesi, eşik ve morfolojiyle maske, kusur konumu, açık veri, GT varsa precision, recall, F1 ve IoU ile kıyaslama, kumaş ve kusur türlerine göre sınırların incelenmesi. İplik kopması, delik ve dokuma hataları örnekleniyor. Dev etiketlerinde açık bir delik sınıfı kanıtlanmadı. Delik başarısı iddia etmeyin. Alan başlıkta açıkça var. Birim veya hedef hata oranı belirtilmemiş.
- **Kapsam durumu** — Kodda bu işlem zinciri, piksel sayımı ve kutular var. Alan doğruluğu ve kullanılabilir konum bulma zayıf. Baseline ilk iş bölümünde de var. Improved, iki ROI sürümü, GUI ve Gabor revizyonu ek işler. AITEX'in adı kaynakçada geçiyor, tek zorunlu veri seti olarak belirtilmiyor. Otomatik tür sınıflama, telefon görüntüsü ve belirli bir F1 barajı yok.
- **Ders şartları** — §§1–8 ve 12–14 ölçülebilir soru, analitik literatür, matematik ve kod ilişkisi, parametre gerekçesi, veri izlenebilirliği, zor örnekler, tekrar üretim ve kaynak açıklaması istiyor. §§9–11 en az 15 sayfa PDF, en az 10 dakika sunum, 5 dakika soru, canlı demo ve iki kişinin tüm kodu savunmasını gerektiriyor. Temel konuları açıklayamamak bireysel sıfır nedeni. Mevcut PDF 24 sayfa, slayt ve kurulum belgeleri mevcut. Sayı ve dosya varlığı içerik veya canlı yeterliliği kanıtlamaz. Teklifte Duhan veri ve baseline, Zeynep doku ve değerlendirme sorumlusu. [Katkı kaydı](../docs/contributions.md) fiilen değişen rolleri ve ajanların kod katkısını gösteriyor. Her iki öğrenci hangi kısımları bizzat kodlayıp doğruladığını gösterebilmeli.

## 2. Deneyin güvenilirliği

[prepareDataset.m](../experiments/prepareDataset.m#L375) 375–400 kumaş ve kusur durumuna göre gruplar, tam kopya gruplarını birlikte tutar. Tek grup dev'de kalabilir. Ham arşiv taramasını yeniden başlatmadım. Manifestte dev seçildikten sonra yalnızca o satırların dosyaları açıldı. Test görüntüsü, maskesi veya final değerlendirmesi kullanılmadı. Çekim partisi kimliği bulunmadığından aynı rulonun benzer kareleri açısından bağımsızlık garantisi yok.

[splitGaborDevelopment](../experiments/splitGaborDevelopment.m#L4) ile tohum 42, 7 kumaş × 12 normal. Her birinden 8 kalibrasyon, 4 değerlendirme. [56 referans](cal.csv) ve [91 değerlendirme](eval.csv) ayrık. 63 kusurlunun tamamı değerlendirildi. [auditDev](auditDev.m#L3) referansları sıfırdan hesapladı. Dört yöntemi doğrudan [runDetection](../src/runDetection.m#L20) ile çağırdım, maske sayılarını bağımsız saydım. [auditSummary](auditSummary.m#L3) önceki run_20261212_175657 ile 364 satırda kimlik, TP, FP, GT alanı ve vurulan bölge sayısının aynı olduğunu doğruladı. Önceki sonuç tablosu ölçüm girdisi olmadı.

**Karıştırılmaması gerekenler** — [main.m 41–94](../main.m#L41) manifest tipiyle diskten referans seçiyor. Alt küme belirtilmeden kalibrasyon yapılırsa kumaş başına 12 normal kullanılabilir. Demo aynı 8 görüntüyle tekrar edilmiş sayılmaz. Varsayılan yöntem baseline. Yeni bir taramaya referans seçebilmek için bilinen kumaş kodunun da sağlanacağı bir giriş gerekir. Değerlendirme ortak ROI kapalı, eşik yeniden ayarlama seçeneği boş, standart Gabor ile yapıldı. Improved kendi ROI'sini yine kullanıyor. Gabor revised ayrı bir deney.

### Görüntü ve anotasyon kontrolü

[robustness.m 3–12](robustness.m#L3) 147 farklı dev kimliğini, tek kanallı uint8 görüntüleri ve çözülmüş piksel SHA-256 değerlerinin benzersizliğini doğruladı. [auditDev.m 18–36](auditDev.m#L18) her kusurda ham maskeyi görüntü kimliğinden yeniden buldu. Pozitif gri değerleri birleştirince 63/63 kanonik maskeyle piksel piksel eşleşti. 57 görüntüde ara ton var, 37'sinde tam beyaz yok. Yalnızca 255'e bakmak bu 37 kusuru silerdi. Sekiz kaynak dosyada alfa vardı, tamamen saydam piksel yoktu. İki parçalı 0044_019_04 ve 0097_030_03 birleşimleri 82 ve 86 piksel. [prepareDataset 95–105 ve 239 vd.](../experiments/prepareDataset.m#L239) kuralı bu kopyada tutarlı. Bu kontrol anotatörün her sınırı doğru çizdiğini kanıtlamaz.

MATLAB dizisi yükseklik × genişlik. Değerlendirmede 90 kare 256 × 4096, 0094_027_05 ise 256 × 3796. Koordinatlar sütun x, satır y. Döndürme, yeniden boyutlandırma veya transpozisyon bulmadım. [analyzeDefects 5–11](../src/analyzeDefects.m#L5) 8 komşuluk, nnz ve regionprops kullanıyor. Kutu alanı ile kusur alanı farklı. Yüzde tüm görüntüye bölünüyor, beyaz boşluk da paydada. Kumaş yüzdesi için ayrıca güvenilir kumaş alanına bölünmeli. Fiziksel ölçek doğrulanmadan mm² çıkarılamaz.

## 3. Sol çizginin görüntüdeki karşılığı

Görüntü dağıtım izni doğrulanmadı. [Yerel üretim adımları](README.md) ile aşağıdaki PNG dosyalarını oluşturun.

**Tam şeritler ve anotasyon sınırları** · Yerel görsel `audit/strips.png`

Üstten alta 0001_000_01, 0005_002_01, 0002_000_02, 0016_006_02, 0002_002_00, 0013_000_05 ve 0102_010_03. Yeşil, görünürlük için kalınlaştırılmış GT sınırı. İnce kırmızı çizgi varsa v2 kesimi. Birinci, üçüncü ve altıncı örnek normal. Normaller için veri setinde ayrı GT dosyası yok, beklenen maske boş. Ölçümler özgün çözünürlükte.

**Aynı sırayla sol 650 sütunun gerçek piksel kesitleri** · Yerel görsel `audit/edges.png`

Sol bölüm bazen doygun beyaz boşluk, bazen yatay izler taşıyan zemin, bazen birkaç parlak ve koyu şeritten oluşan kumaş kenarı. Aynı normal kumaşlarda da görülmesi ve GT'nin genellikle başka yerde olması bunu çekim alanı ile düzenli dokunun geçişi olarak yorumlamayı destekliyor. Her çizginin hangi mekanik parçaya, ışığa veya kenar örgüsüne ait olduğu yayımlanan bilgilerden kesinleştirilemiyor. İçteki ince dikey çizgiler ayrıca gerçek kopuk iplik olabiliyor. Tüm dikey çizgileri silmek tehlikeli.

- [detectFabricROI 9–33](../src/detectFabricROI.m#L9) dıştan neredeyse sabit bir plato arıyor. Standart sapma ≤0,002 ve kenardan fark ≤0,003. Dokulu zemini kaçırıyor ve geçişin kendisini özellikle tutuyor. [runDetection 39–50](../src/runDetection.m#L39) ortak kırpmayı en son da uyguluyor. Bu aşamada dış piksellerin iç skorlar üzerindeki etkisi kalabilir.
- [detectFabricROIv2 20–60](../src/detectFabricROIv2.m#L20) 32 sütunluk bloklarda parlaklık, yüksek geçiren artık sapması ve iki yönlü farkı orta bölümle kıyaslıyor. 5 kat tolerans ve ölçek tabanı nedeniyle dokusal özelliklerde merkezin yaklaşık %100'ü kadar fark bile yetmeyebilir. İki olağan blok görülürse arama bitiyor. İlk iki blok normal sanılırsa ilerideki geçişe ulaşmıyor. 0005_002_01'de 80 sütun kesiliyor, görünür sınır yaklaşık 480'de. 0016_006_02'de kesim sıfır. 0102_010_03'te 1200 sütun kesilerek 1.971 gerçek piksel kaybediliyor.
- **Doğrulanmış raporlama hatası** — [evaluateDev 217–235](../experiments/evaluateDev.m#L217) yalnız genel bayrak açıksa v1 kaybını sayıyor. Improved'un özel v2 kaybı eski tabloda 0. Gerçek kayıp 1.971/83.711. F1 tam GT'ye karşı hesaplandığı için bu hata F1'i değiştirmiyor. İki ROI açıksa etkin kesişimi ölçmek gerekir. Ek olarak v2'de floor ile artan sağ sütunlar blok analizine girmiyor. 3796 genişlikte 20 sütun artıyor. Bu örnekte bundan kaynaklanan GT kaybı saptamadım.
- İlk 512 sütun tanı amaçlı sabit bir şerit. GT'nin yalnız 265 pikseli burada. Improved yanlış pozitiflerinin 69.759/71.426'sı **%97,7** burada. GLCM'de 1.546.336/1.771.104, Baseline'da 373.514/1.088.851, Gabor'da 498.093/5.405.205. Gabor'daki sorun görüntü geneline yayılıyor. 512'yi sabit kesmek 0094'ün iki bölgesini birden siler ve daha sağdaki geçişleri çözmez.

## 4. Dört yöntemin gerçek sonucu

[Ölçümler](summary.csv) · [Baseline](baseline.csv) · [Gabor](gabor.csv) · [GLCM](glcm.csv) · [Improved](improved.csv)

|Yöntem|Piksel kesinlik / duyarlılık|Mikro F1 / IoU|GT bölgesi|GT'ye temas eden kusurlu|Normal alarm|Görüntü IoU ≥ 0,10 / ≥ 0,50|Alan MAE px|
|---|---|---|---|---|---|---|---|
|Baseline|0,0161 / 0,2133|0,0300 / 0,0152|60/76|50/63|28/28|0 / 0|13.473|
|Gabor|0,0030 / 0,1930|0,0059 / 0,0029|26/76|18/63|28/28|1 / 0|83.462|
|GLCM|0 / 0|0 / 0|0/76|0/63|16/28|0 / 0|17.714|
|Improved|0,0873 / 0,0816|0,0844 / 0,0441|27/76|20/63|4/28|12 / 2|2.010|

[evaluateMetrics 9–34](../src/evaluateMetrics.m#L9) ve [evaluateDev 262–288](../experiments/evaluateDev.m#L262) formülleri doğru. Mikro F1 = 2TP/(2TP+FP+FN), IoU = TP/(TP+FP+FN). Mikro toplam normallerdeki yanlış pikselleri de içerir. Makro ortalama yalnız kusurlularda. Bölge yakalama her bağlantılı GT bileşenine bir piksel temasla sağlanır. Tek büyük tahmin birçok bileşeni vurabilir. Bu ölçü bölge kesinliği vermez.

**%31,75 tam olarak 20/63.** Improved 30 kusurlu görüntüde herhangi bir alarm veriyor, 10'unda tamamı yanlış yerde. Baseline, Gabor ve GLCM'de herhangi bir alarm sırasıyla 62, 63, 33. Bu yüzden salt görüntü sınıflandırması ile konum isabetini ayrı yazın. IoU eşikleri burada ek tanı ölçüsü. Alan MAE kusurlu 63 karede ortalama |tahmin pikseli − GT pikseli|. Improved yalnız 1/63 karede ±%25 içinde. Yanlış yerde aynı alan bile sayısal olarak yakın çıkabilir.

### Kusur hangi aşamada kayboluyor?

|Yöntem|Eşik sonrası TP → açma → kapama → alan eleme|Aynı aşamalarda yanlış piksel|GT'ye değen görüntü sayıları|
|---|---|---|---|
|Baseline|31.333 → 21.504 → 23.523 → 17.856|9.881.528 → 2.442.744 → 2.728.703 → 1.088.851|63 → 62 → 62 → 50|
|Gabor|16.855 → 16.499 → 16.513 → 16.154|5.429.286 → 5.329.866 → 5.434.980 → 5.405.205|21 → 21 → 21 → 18|
|GLCM|0 → 0 → 0 → 0|1.771.072 → 1.770.303 → 1.771.104 → 1.771.104|0 → 0 → 0 → 0|
|Improved|8.124 → 7.256 → 7.350 → 6.835|83.070 → 72.526 → 76.794 → 71.426|31 → 30 → 30 → 20|

[preprocessImage 14–27](../src/preprocessImage.m#L14) uint8'i 255'e ölçekler, kareye göre kontrastı zorla germez. σ=0,8 Gauss ve tekrarlı kenar düzgün uygulanmış. İnce iplik kontrastını da azaltabilir. [postprocessMask 14–24](../src/postprocessMask.m#L14) yarıçap 1 açma, 2 kapama, 20 pikselden küçük 8-bağlı bileşenleri silme yapar. 10 kusurlu görüntünün toplam GT'si zaten 20 pikselden küçük. Kusursuz tahmin edilseler bile son filtre bunları siler. Aynı ayarı her kanala uygulamak savunulamaz.

1. **Baseline** — [detectBaseline 13–23](../src/detectBaseline.m#L13). |I − 31×31 kutu ortalaması| > 0,08. Referans aynı pencerenin ortalaması. Yaklaşık 20 gri seviye fark yeterli. Tekrarlı doldurma çerçevedeki yapay siyah kenarı önler. İçteki kumaş geçişinde ortalama iki tarafı karıştırır. İplik periyodu ve olağan parlak kenar da sinyal verir. Ham aşamada her GT'ye dokunması 9,88 milyon yanlış piksel eşliğinde gerçekleşiyor.
2. **Gabor** — [extractGaborFeatures 16–21](../src/extractGaborFeatures.m#L16), [calibrateGabor 60–88](../experiments/calibrateGabor.m#L60), [gaborAnomalyScore 8–24](../src/gaborAnomalyScore.m#L8), [detectGabor](../src/detectGabor.m). 4, 8, 16 px dalga boyu × 0°,45°,90°,135°. Gerçek Gabor büyüklüğü hesaplanıyor. Kumaş başına tüm normal piksellerden kanal ortalaması ve popülasyon sapması, ardından z değerlerinin kare ortalamasının kökü >3. Ölçek tabanı 10⁻⁶. Tek kanalın baskın olduğu durumda diğerleri sıfırsa yaklaşık 10,4 sapma gerekir. Kanal korelasyonu ve konumsal dağılım hesaba katılmıyor. Varsayılan referansa boşluk dahil. Filtreler tam görüntüde çalışıyor, dış dolgu imgaborfilt'e bırakılmış. Ayrı bir sayısal dolgu hatası kanıtlanmadı. Periyoda göre dalga boyu seçimi ve yerel enerji havuzlaması denenmeli.
3. **GLCM** — [extractGLCMFeatures 26–94](../src/extractGLCMFeatures.m#L26), [calibrateGLCM 58–93](../experiments/calibrateGLCM.m#L58), [detectGLCM 44–77](../src/detectGLCM.m#L44). 16 gri seviye, 32×32 pencere, adım 8, dört yakın komşu yönü. (C+Cᵀ)/(2N) ile olasılık, kontrast, korelasyon, enerji ve homojenlik hesaplanıyor. Sabit pencerede korelasyon 1 kabul ediliyor. Yön ortalaması sonrası dört özellik için normal pencerelerin z-RMS değeri >3. Kalan kenara son pencere ekleniyor. Örtüşen pencerelerde maksimumu tüm kareye yaymak tek tetiklemede 1.024 piksel boyayabilir. 12 piksellik bir nokta pencerenin yalnız %1,17'si. Gri nicemleme ve yön ortalaması sinyali zayıflatabilir. GT üzerinde eşik daha ilk adımda hiç aşılmıyor. Morfoloji bunu kurtaramaz. Küçük adayın çevresini doğrulama özelliği olarak daha anlamlı.
4. **Improved** — [improvedScore 4–12](../src/improvedScore.m#L4), [calibrateImproved 32–47](../experiments/calibrateImproved.m#L32), [detectImproved 13–24](../src/detectImproved.m#L13). v2 sonrası kırpılmış görüntüde simetrik dolgulu |G₂∗I − G₈∗I|. Skor özgün sütunlara geri yazılıyor. Normal kumaşın ROI pikselleri havuzlanıp %99,99 yüzdeliği eşik oluyor. Formül doğru. Bu yüzdelik görüntü başına yanlış alarm olasılığını belirlemez. Geçiş referansa sızarsa eşik büyür. Geniş, içerisi düzgün olan anormallik iki ölçekte benzer görünür ve yalnız kenarı yanıt verir. 32 kusur daha ham eşikte, 11'i sonraki işlemlerde kaçıyor.

## 5. Görsel kanıt

[panels.m](panels.m) ile her satırda iki kesit yan yana. Soldaki kesit geçişi, sağdaki GT civarını veya normalde ikinci bir kenar kesitini gösteriyor. Üst satırda görüntü çifti, GT çifti, tekrar görüntü çifti var. Sonraki dört satır sırasıyla Baseline, Gabor, GLCM ve Improved. Her satırda soldan sağa **skor çifti | eşik maskesi çifti | son maske çifti**. Skorda eşik 180 gri seviyesine karşılık geliyor. En alt satır görüntü, GT ve aşağıdaki Pilot A. Kesitler anlatım için seçildi, tüm ölçümler tam karede.

**Normal 0002_000_02** · Yerel görsel `audit/0002_000_02.png`

**Normal 0002_000_02.** GT boş. GLCM'nin beyaz dikdörtgeni 59.392 yanlış piksel, tamamı ilk 512 sütunda. Improved bu örneği temiz bırakıyor. Pilot A kesitin dışında 44 yanlış piksel verdi. Normal 0013_000_05 (`audit/0013_000_05.png`) ise Improved'da 321 yanlış piksel üretiyor. Dört normal alarmının tamamı kumaş 05'te. Global %14,3 oranı bu kumaştaki 4/4 sorunu gizliyor.

**Kenar ve gerçek kopuk iplik 0005_002_01** · Yerel görsel `audit/0005_002_01.png`

**0005_002_01.** Sağ kesitin ortasında kumaşla aynı yönde koyu ince iz var. Improved eşikte 75, açmada 55, sonunda 22 gerçek piksel tutuyor. Solda 12.085 yanlış piksel kalıyor. Gabor 21 gerçek pikselden sıfıra iniyor. Bu örnekte doğru konuma temas, kullanılabilir alan anlamına gelmiyor.

**Kısmi kazanım 0002_002_00** · Yerel görsel `audit/0002_002_00.png`

**0002_002_00.** GT 1.208 piksel. Improved'un GT'deki en yüksek skoru 0,0743, kumaş eşiği 0,2477. Sağda hiçbir şey kalmıyor. Pilot A'da aynı kıvrımın 518 pikseli bulundu, 235 yanlış piksel var.

**Parlak iplik 0016_006_02** · Yerel görsel `audit/0016_006_02.png`

**0016_006_02.** Improved 2.375 pikselin 1.885'ini buluyor, 2.641 fazladan piksel ekliyor. Pilot A 2.374 pikseli kapsıyor ama çizgiyi kalınlaştırarak 4.635 yanlış piksel ekliyor. Temas düzelirken alan kötüleşebilir.

**Geniş kusur 0102_010_03** · Yerel görsel `audit/0102_010_03.png`

**0102_010_03.** Büyük kama biçimli anotasyonun içerisindeki düzenli doku düşük DoG yanıtı veriyor. Improved 61 → 30 → 30 → 15 gerçek piksel tutuyor. GT'nin tek başına %36,5'ini taşıyan bu kare mikro sonuçları etkiliyor. Pilot A tamamen kaçırıyor. Bu görüntüyü çıkarmadım.

## 6. Kontrollü MATLAB ön deneyleri

Aynı 56 normal referans, aynı 91 değerlendirme, özgün boyut ve tam GT. Hiçbir kusur türü veya zor örnek dışarıda bırakılmadı. Aşağıdaki yöntemler yalnız audit içinde. Bunlar geliştirme üzerinde görülen sonuçlar, bağımsız genelleme tahmini sayılmaz.

|Yöntem|Temas /63|Normal alarm /28|IoU ≥ 0,10 / ≥ 0,50|Mikro F1|ROI dışında GT px|
|---|---:|---:|---:|---:|---:|
|Improved|20|4|12 / 2|0,0844|1.971|
|Improved + ROI A ve aynı kuralla yeniden kalibrasyon|42|1|32 / 8|0,1535|6.602|
|Pilot A, t=1|40|3|38 / 11|0,2169|6.602|
|Pilot A, t=0,8|53|15|45 / 9|0,2189|6.602|
|Pilot A, t=1,2|28|0|26 / 9|0,2048|6.602|
|Pilot B, t=1|43|6|41 / 17|0,2198|7.405|

**En güçlü nedensel bulgu** — [controlROI 5–35](controlROI.m#L5) eski ön işleme, σ=2/8, yüzdelik ve morfolojiyi korur. Yeni ROI A, ham sütun ortalaması, standart sapması ve dikey mutlak farkı 12 sütunda yumuşatır. Sağdaki %60'ın medyanına göre parlaklıkta 0,055, diğer ikisinde %32 sapmayı işaretler. İlk %35'te 20 sütundan en az 14'ü sıra dışı olan son merkezin 32 piksel sonrasından başlar. Aynı kural kalibrasyonda da kullanılır. [Eşikler](thresholds.csv) kumaş 00'da 0,2477 → 0,0492, 02'de 0,1350 → 0,0504, 04'te 0,2966 → 0,0634, 06'da 0,2242 → 0,0501. [Sonuç](control.csv) 10.594 TP, 43.762 FP. Bu, kenar seçiminin eşik tahminine büyük etkisini gösterir. Yalnız son maskeyi kırpmak kaçan düşük skorlu kusurları geri getiremez.

**Pilot A** — [pilot 8–35](pilot.m#L8) ve eşdeğer tek kanallı [robustness](robustness.m). Aynı ROI üzerinde ham görüntüden |G₃∗I − G₁₂∗I|. Her dördüncü satır ve sütundan medyan ve MAD hesaplanır. Tipik değerden uzaklık, max(0,001, 1,4826×MAD) ile bölünür. 5×5 ortalama, tek gürültü pikseli yerine komşu desteği arar. Kumaşın sekiz normal görüntüsünde görülen en yüksek skor eşik ölçeğidir. t üzerindeki tohumlar 0,65t üzerindeki komşulara büyür, 12 piksel altı silinir. Kesinlik 0,4894, piksel duyarlılığı 0,1393, 49/76 bölge, 1.250 px alan MAE, ±%25 içinde 9/63. 43 kusurluda herhangi bir çıktı, 40'ında GT teması var. Birden fazla işlem birlikte değiştiğinden kazancı yalnız MAD'a atfetmiyorum.

**Olumsuz bulgular** — A ilk 512'de yanlış piksel bırakmadı ama 11 karede GT'yi kesti. 0030_019_02, 0062_022_00, 0091_030_01, 0092_030_01 ve 0094_027_05 tamamen kayboldu. [Pilot B](pilotB.m#L12) ilk 64 sütunluk olağan diziyi arıyor, en çok 5 sıra dışı sütuna izin veriyor ve 15 piksel ekliyor. Toplam kayıp arttı. İki kuralı da doğrudan üretime taşımam. A'da yalnız yüksek frekans enerjisi t=1 ile 7/63 ve F1 0,0089. İnce DoG, geniş DoG ve enerji skorlarının maksimumu 42/63 ama 7 normal alarm ve F1 0,0429. Koşulsuz birleştirme pahalı. [Tüm ayarlar](summary.csv) içinde 2 geniş DoG, 3 enerji, 4 maksimum, B ikinci sınır. Alt çizgiden sonrası t.

**Dayanıklılık** — [Beş tohum](robustness.csv) ile Pilot A t=1, aynı 63 kusur, farklı normal kalibrasyon ve doğrulama grupları. 35–51 temas, 1–6 normal alarm, F1 0,2160–0,2219. F1 benzer kalırken alarm davranışı değişiyor. Bunlar bağımsız beş test değil. Maksimum tek bir uç normalden etkilenebilir. 28 normalden bir tanesi 3,57 yüzde puanı oynatıyor.

**Dağılım** — [groups.csv](groups.csv) ilk 12 satırda etiket, devamında kumaş kodu. 019 tüy topağında Improved 4/24, sınır kontrolü 21/24, Pilot A 18/24. 006 kopuk iplikte üçü de 6/6. 010 atkı kopuğunda 2/5, 1/5, 1/5. 025'te üçü de 0/3. 030'da 3/9, 3/9, 6/9. Kumaş 02 ve 03 birlikte 41/63 kareyi taşıyor. Kazanç türler arasında eşit değil.

## 7. Literatürden ne alınmalı?

- [Silvestre-Blanes vd., 2019, §§5–6](https://riunet.upv.es/server/api/core/bitstreams/52d318c8-921f-4172-ad2f-889effa7dd15/content) AITEX üzerinde Gabor yönlerini ayrı eşikleyip birleştiriyor, ardından morfoloji ve kontur çıkarıyor. Daha muhafazakâr deneyde 140 normalde 4 hata, σ artınca daha fazla bulgu ve yanlış alarm bildiriliyor. Bizdeki 12 z değerinin RMS'i farklı bir karar. Makaledeki görüntü kararlarını piksel F1 ile kıyaslamayın. Yön bazlı eşikleme iyi bir karşılaştırma olur.
- [Detection of fabric defects with intertwined frame vector feature extraction](https://www.sciencedirect.com/science/article/pii/S1110016821005329) AITEX pencerelerinde iç içe çerçevelerin ağırlık merkezi sapmalarını sınıflandırıyor. Yazarlar kıyasladıkları en hızlı yönteme göre %55 hız avantajı bildiriyor. Blokta doku simetrisinin bozulması ucuz bir aday özelliği. Blok sınıfı piksel sınırı vermiyor.
- [Under-Complete Dictionary Reconstruction, 2025](https://xuebao.sjtu.edu.cn/EN/Y2025/V59/I2/283) normal blokları MRELBP ile seçip K-SVD sözlüğü ve SSIM yeniden yapılandırma hatası kullanıyor. AITEX için ortalama doğru tespit %83,29 bildiriliyor. Bizim tam kare GT temas ölçümüzle eşdeğerliği doğrulanmadı. Normal desenin açıklayamadığı kısmı arama fikri değerli. Ders için daha sade bir başlangıç, normal yamaların küçük PCA altuzayına izdüşüm hatası. K-SVD'nin ek optimizasyon ve savunma yükü var.

## 8. Veri seti kararı

|Kaynak|Proje açısından karar|
|---|---|
|[AITEX](https://www.aitex.es/afid/)|Resmî tanım 245 görüntü, yedi kumaş. Yerel [hazırlık kaydı](../dataset/README.md) istisnaları ve 244 kabulü açıklıyor. Bağımsız piksel denetimim 147 dev ile sınırlı. Gerçek geçişler ve alan maskeleri nedeniyle ana deney için korunmalı.|
|[RAW-FABRID](https://data.mendeley.com/datasets/db6g85xsyg/1)|709 gri 1792×1024 kare, 204 piksel maskesi. Üretici karanlık kenar ve çevresel ışığı kırpmış. En uygun ek deney. Tam kareleri tercih edin. Kaynak kare bazında ayrım, kumaş kodu eşleme, maskesiz normalleri doğrulama, yeni ölçek kalibrasyonu ve görsel kontrol gerekir. Tahminim 1–2 iş günü, indirme ve erişim hariç. AITEX kenar sorununu çözmüş olduğumuzu kanıtlamaz.|
|[LUSITANO](https://kailashhambarde.github.io/Lusitano/) ve [v2](https://zenodo.org/records/22150068)|İlk sürüm 4096×1024 endüstriyel görüntüler ve yaklaşık 32 bin normal eğitim örneği sağlıyor. Piksel alanı için yeterli GT kapsamını doğrulayamadım. v2'de 25.120 RGB kare ve 18.557 kutu var, piksel maskesi yok. Alarm ve kutu için yararlı. Alan için ayrıca elle maskeleme gerekir.|
|[ZJU-Leaper](https://nico-zck.github.io/zju-leaper/)|Düz, çizgili, ekose ve baskılı desen grupları, piksel etiketli deney düzenleri ve veri API'si var. Normal referansın desen bağımlılığını sınar. Format aktarımı, desen başına kalibrasyon ve maske kapsamı denetimi gerekir. İlk sürüm için gereksiz kapsam genişlemesi.|
|[BDFD9 v3](https://data.mendeley.com/datasets/z49cc7zvfc/3)|Dört fabrikadan 1.088 telefon fotoğrafı, kutu ve çokgen. Çokgenleri piksele çevirmek mümkün. Telefon geometrisi, ölçek ve ışık farklı olduğundan kontrollü hat hedefi için ikinci planda.|

Alternatifleri yayımlanan veri tanımlarına göre karşılaştırdım. Dosyaları indirip üzerlerinde başarı deneyi yapmadım. Yeni veri setine geçiş veya yalnız kolay yamaları raporlama önermiyorum.

## 9. Öncelik sırası ve kabul kararı

1. **Ölçümü düzeltin.** Etkin ROI, kesilen GT, herhangi bir alarm, GT teması, IoU, eşleşmeyen bileşen sayısı, kare başına alan hatası ve normal alarmını ayrı kaydedin. Kalibrasyon kimlikleri ve ayarlar demo çıktısıyla birlikte saklansın. Aynı protokolde üç temel yöntemi de ortak ROI ile yeniden kıyaslayın.
2. **Kenar ve iç dokuyu ayrı ele alın.** Her kumaşın normal taramalarında sol geçiş profilini çıkarın. Çerçeveye bağlı olmayan yamaları kesmeyin. Düzenli dokunun başladığı yeri satır gruplarında bulun. Belirsiz sınır bandını ayrı bir kenar modeliyle kontrol edin. 022 kenar kesikleri ve 0094 örneği zorunlu regresyon örnekleri olsun. Kırpılan tüm GT'yi FN saymaya devam edin.
3. **Önce tespit, sonra alan.** DoG adaylarını koruyun. İnce çizgide yönlü çizgi filtresi ve uzunluk desteği, küçük noktada yerel kontrast, 010 gibi geniş kesimlerde doku enerjisi veya periyot değişimi deneyin. Yön ve ölçeği normal otokorelasyon tepesinden seçin. GT kodunu seçim girdisi yapmayın. Aday çevresinde daha dar eşik veya bölge büyütme ile sınırı ölçün. Sabit 20 px yerine yerel güven ve şekle göre eleme deneyin.
4. **Karar ölçütlerini önceden yazın.** Önerdiğim ilk mühendislik hedefi 63 kusurlunun en az 45'inde IoU ≥0,10, en fazla 3/28 normal alarm, ROI'nin tamamen sildiği sıfır kusur. Alan için ±%25 içinde kalan kareler ve IoU ≥0,50 sayısı birlikte yükselmeli. Bunlar hocanın barajı değil. Normal ayrımlarında tekrarlayın. Aday seçimini kusur türü tabakalı dev katlarında doğrulayın. Test kapalı kalsın.

**Öğretim üyesi değerlendirmesi** — Gerçek yöntemler, izlenebilir veri, çalıştırılabilir zincir ve tekrar üretilebilir karşılaştırma için puan verirdim. Yanıltıcı ROI sayacı, tek pikselin başarı sayılması, alan hatasının yeterince sınanmaması, kumaş bazında başarısızlığın genel ortalamada saklanması ve parametrelerin zayıf gerekçesi için puan kırardım. Doğru açıklanan başarısız deney akademik değer taşır. Güvenilir alan ölçümü iddiasını bugün onaylamam. İlk teknik karar için aynı Improved + yeni sınır kontrolünü temel alır, Pilot A'yı konum ve alan karşılaştırması olarak tutardım.

## Tekrar üretim

Proje kökünde MATLAB ve Image Processing Toolbox ile çalıştırılır. Üretim dosyalarına veya results dizinine yazmaz. Mevcut audit çıktıları yeniden üretilir. auditSummary, 20261212_175657 koşusunun depoya alınmış altı sütununu [originalDev.csv](originalDev.csv) üzerinden okur. Önce [kurulum adımlarını](README.md) izleyin.

```matlab
addpath('audit')
prepareDevMasks
auditDev
strips
repeat
robustness
controlROI
controlSummary
verifyEvidence
```

[repeat.m](repeat.m) Pilot B, Pilot A, özet ve panelleri sırayla üretir. Yöntem CSV'lerindeki left, lost ve outside sütunları tüm yöntemler için tanısal v2 karşılaştırmasıdır. [Toplu tabloda](summary.csv) lost yalnız fiilen uygulanan ROI'yi sayar. [Kod ve ölçüm özeti](controlSummary.m) alan ve grup karşılaştırmalarını verir. Görseller yerel inceleme içindir. Ham AITEX içeriğinin yeniden dağıtım iznini doğrulamadım.
