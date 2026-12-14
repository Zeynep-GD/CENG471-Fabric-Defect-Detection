# DualStrict, Balanced ve Simple · Kaynak kodla MATLAB uygulaması

**Teslim sürümü.** Ana arayüzde Improved, DualStrict’i çalıştırır. Balanced ve Simple geliştirme arşivinde durur. [Dondurulan protokol](FINAL_PROTOCOL.md)

Üç yöntem AITEX kumaş taramasından özgün boyutunda mantıksal maske üretir. Ortak bir fikirleri var. Normal örgünün beklenen davranışını belirleyip bundan sapan yerleri ararlar. DualStrict ve Balanced küçük ve yerel izler için Fourier–DoG birleşimini kullanır. Simple'ın yerel maskesi geniş ölçekli DoG'dan gelir. Üçü de uzun dokuma bozulmalarını aynı periyot analiziyle arar.

## Arayüzde deneyin

MATLAB R2026b ve Image Processing Toolbox ile depo kökünden çalıştırın.

```matlab
addpath('app')
app = fabricDefectApp();
```

**Compare all** aynı görüntüde Baseline, Gabor, GLCM ve Improved (DualStrict) üst bindirmelerini gösterir. Karşılaştırma sekmesini kaydırarak metriklere ulaşın. **Run** tek yöntem için ara skor, son maske ve renkli GT karşılaştırması verir. Yeşil doğru tespit, kırmızı yanlış alarm, mavi kaçan kusurdur. Skor paneli yerel dalı gösterir. Uzun dokuma kusuru dalının etkisi son maskede görünür. **Fabric ROI** kutusu Baseline, Gabor ve GLCM içindir. Improved kendi sınırını belirler. İlk Improved çalıştırıldığında normal referanslar hazırlanır ve pencere açıkken yeniden kullanılır.

```matlab
app.selectImage("0102_010_03");
app.method.Value = 'Improved';
app.runSelected();
```

|Dev görüntüsü|Neye bakmalı?|
|---|---|
|0102_010_03|Geniş atkı kusuru. Eski Step 4 kaçırıyor. Ortak periyot dalı alanın önemli bölümünü işaretliyor.|
|0016_006_02|İnce iplik izinde maskenin kalınlığı ve alan farkı.|
|0005_002_01|Sol kenardaki yanlış alarm temizleniyor. Ayrı konumdaki gerçek kusur yine kaçıyor.|
|0094_027_05|Kenar yakınındaki düğüm. ROI içinde kalması, adayların onu bulmasına yetmiyor.|
|0009_000_06|Sağlam kumaşta yanlış alarm. Boş GT ile tahmini aynı ölçekte inceleyin.|

Bir değerlendirme karesinde **tam kaçış** `gt_px > 0 && tp == 0` demektir. Maske başka bir yerde işaret taşıyabilir. **Normal alarm** `gt_px == 0 && fp > 0` demektir. Küçük IoU değeri tam kaçıştan ayrıdır. [Tam kaçış ve yanlış alarm listesi](../results/metrics/dev14/gui_review_cases.csv) her kayıt için kimlik, yöntem ve piksel sayılarını taşır. Kimliği kopyalayıp `app.selectImage` ile açabilirsiniz. [Tüm 273 satır](../results/metrics/dev14/gui_evaluation.csv).

|Aday|Tam kaçış /63|Normal alarm /28|
|---|---:|---|
|DualStrict|18|2 · 0006_000_05 (17 px), 0009_000_06 (23 px)|
|Balanced|15|2 · 0006_000_05 (17 px), 0009_000_06 (23 px)|
|Simple|19|3 · 0001_000_01 (15 px), 0002_000_02 (32 px), 0011_000_01 (13 px)|

Önce `0062_022_00` ve `0089_002_01` ile adayların neden farklı karar verdiğine bakın. `0069_023_02` üç yöntemin de kaçırdığı bir kırışıklık. `0025_019_02` küçük kusurda Fourier–DoG katkısını gösteriyor.

## 1. Girdi, ön işleme ve ROI

Grinin `im2double` ile [0,1] aralığına çevrilmesi ortak birim sağlar. `preprocessImage` σ=0,8 Gauss yumuşatmasıyla tek piksel gürültüsünü bastırır. Fourier ve dar DoG bu yumuşatılmış kareyi, geniş DoG ve periyot dalı ham gri karenin `im2single` kopyasını kullanır.

ROI, işlem yapılmasına izin verilen piksellerin mantıksal maskesidir. Step 4 görüntüyü 8 yatay banda ayırır. Sütunların parlaklığını, değişkenliğini ve yatay/dikey farklarını iç kumaşla karşılaştırır. 6 bandın desteklediği, dış kenara bağlı düşük dokuyu arar. Art arda 32 normal sütun bulununca tarama durur. 24 piksel tampon kesim çizgisindeki kuvvetli filtre tepkisini azaltır. Sol ek kuralda dikey farkın 15 sütun ortalaması iç dokunun medyanıyla ölçeklenir. İlk 16 sütunun oranı 0,5'i geçmiyorsa, 20 sütundan en az 16'sı 0,55'i geçene kadar düzenli dokunun başlangıcı aranır. 8 sütun aralığında en az 0,05 parlaklık basamağı varsa 24 piksel pay kullanılır. İki tarafta denenmiş ek kural gerçek bir kırışıklığı tamamen kestiği için bu ek işlem sol tarafta uygulanıyor.

```matlab
roi = detectEdgeConnectedROIv2Step4(I,defaultStep1ROIConfig(),true);
guard = edge14(im2single(raw),roi);
```

Fourier ve dar DoG eski Step 4 ROI ile hesaplanır. Son yerel maske, geniş DoG ve periyot dalı daha sıkı `guard` içinde çalışır. ROI dışındaki tahmin sıfırdır. Ölçüm tam GT ile yapılır. Böylece kesilmiş gerçek kusur da yanlış negatif sayılır. [Ortak özellikler](../experiments/dev14/features14.m) · [Step 4 ROI](../experiments/step4_final_refinement/detectEdgeConnectedROIv2Step4.m) · [Sol sınır](../experiments/dev14/edge14.m)

## 2. Fourier ile normal örgünün bastırılması

Bir görüntü, farklı sıklık ve yönlerdeki dalgaların toplamı gibi temsil edilebilir. N×M bir yamanın dönüşümünde her frekans için karmaşık katsayı hesaplanır.

$$
F(u,v)=\sum_{y=0}^{N-1}\sum_{x=0}^{M-1}I(y,x)e^{-2\pi i(uy/N+vx/M)}
$$

|F|² enerji ölçüsüdür. Sık tekrar eden normal örgü dar frekans tepeleri oluşturur. 7 kumaş türünün her birinde 8 sağlam referans kullanılır. Kod ROI içinden örtüşmeyen 256×256 yamalar alır, her yamanın ortalamasını çıkarır ve `abs(fftshift(fft2(patch))).^2` ortalamasını alır. Merkezden 0,035 çevrim/piksel altındaki bileşenler tepe seçiminden çıkarılır. Aynı tepeyi tekrar almamak için en az 0,035 frekans uzaklığıyla en çok 8 tepe çifti seçilir. Frekanslar çevrim/piksel olarak tutulur ve farklı genişliğe uygulanabilir.

Yeni görüntüde ROI ortalaması çıkarılır, 32 piksel ayna dolgusu yapılır, FFT alınır. Her ±f₀ çifti için Gaussian çentik `1 - max(g1,g2)` oluşturulur. Burada `g = exp(-d^2/(2*0.025^2))` ve d frekans uzaklığıdır. Çentikler çarpılır. σ=0,012 ile çok yavaş değişim de bastırılır. Simetrik maske ters dönüşümün gerçek değerli kalmasını sağlar. `ifft2` sonucu özgün koordinatlara kırpılır. Formüldeki R bu artık görüntü, F2 ise |G₁ * R|. Önce yumuşatma sonra mutlak değer uygulanır. Model bir normal örneğin pikselini kusurlu örnekten çıkarmaz. Normal desenlerin **frekanslarını** bastırır. [Fourier kodu](../experiments/step3_detector_improvement/fourierWeaveModel.m) · [F2 ve ayarlar](../experiments/step3_detector_improvement/computeStep3Score.m)

## 3. DoG, normal kalibrasyon ve skor birleştirme

Gauss filtresi, komşu piksellere uzaklıklarına göre ağırlık verir. İki ölçekteki yumuşatılmış görüntünün farkı belirli büyüklükteki detayları öne çıkarır. σ küçükken ince detay, büyükken daha geniş değişim kalır. Dar DoG 2 ve 8 pikseli kullanır.

$$
D=|G_2*I-G_8*I|,\qquad S=\sqrt{\big((F2/T_F)^2+(D/T_D)^2\big)/2}
$$

Kumaş başına her normal görüntüde ROI skorlarının %99,99 yüzdeliği qⱼ alınır. T = medyan(qⱼ) + 1,5 × max(1,4826 × MAD(qⱼ), alt sınır). MAD, medyandan mutlak uzaklıkların medyanıdır. 1,4826 ölçek düzeltmesidir. Küçük alt sınır, normal örneklerin neredeyse aynı olduğu durumda gereksiz düşük eşik oluşmasını engeller. F2 ve dar DoG için alt sınır 0,0001, oran birimindeki birleşik skor için 0,02. Birleştirilmiş S de aynı normal örneklerle yeniden eşiklenir. Böylece farklı birimdeki iki kanalın tepkisi doğrudan toplanmaz.

Geniş DoG, ham dokuda |G₃ * I − G₁₂ * I| kullanır. Her dört satır ve sütundan örnek alır ve bu değerlerin medyanından farkı, ölçeklenmiş MAD'e (alt sınır 0,001) böler. 5×5 ortalama ile komşu desteği ister. Son skor kumaşın 8 normalindeki en yüksek geniş skora bölünür. Bu yüzden geniş skor 1'i geçince referans normallerinde görülen tepeyi aşmış olur. [Kalibrasyon](../experiments/dev14/fit14.m) · [Yüzdelik hesabı](../experiments/step3_detector_improvement/calibrateStep3.m) · [Geniş DoG](../experiments/dev14/features14.m)

## 4. Yatay dokuma kusurunu periyottan bulma

Merkezdeki %40–85 sütun aralığında her üçüncü sütunda, 1–14 satır arası gecikmeler için `mean(abs(I(y+k,x)-I(y,x)))` hesaplanır. k≥4 için ilk yerel minimum p'dir. Eğer bu çukur, p'ye kadarki en yüksek farkın yarısından derin değilse dal devreye girmez. Örneğin örgü 7 satırda tekrar ediyorsa 7 satır arayla normal fark küçülür. Eksik atkı bu eşleşmeyi bozar.

3×41 pencere ile yerel fark ölçülür. İlk ölçü p gecikmesindeki uyumsuzluk, ikinci ölçü p+1 ile p−1 farklarının asimetrisidir. İkisi yarım periyottaki yerel kontrastla ölçeklenir. Tohum eşiği `max(medyan + 6*1.4826*MAD, 0.5)`. `imreconstruct` güçlü tohumları %70 eşik üzerindeki bağlı komşulara büyütür. 150 sütun uzanımı ve 350 piksel desteği ilk elemedir. Son adım 350 piksel yatay açıklık ve düşey açıklığın en az dört katı yatay uzanım ister. İkinci ölçüden en az %20 destek veya |r|≥0,9 çizgisellik aranır. Alan/yatay açıklık ≥15 ise dikey 9 piksellik kapama, diğerlerinde 5 piksellik aşındırma uygulanır. Dikey işlemler, uzun ekseni korurken kalınlığı düzeltir. [Periyot ve ana işlev](../experiments/dev14/detect14.m) · [Histerezis ve asgari boy](../experiments/dev14/long14.m) · [Geometri](../experiments/dev14/ridge14.m)

## 5. Maskeler tam olarak nasıl seçiliyor?

RMS ilk maskesi 8-bağlı bileşenleri kullanır. 20 piksel ve üstü korunur. 10–19 piksel için tepe/ eşik ≥1,35 ve ortalama/eşik ≥1,18 istenir. Yerel düzeltmede güçlü tohum bulunan bileşenler veya en az 60 piksellik bileşenler yerel tepenin %40'ı kadar destekle inceltilir. Geniş kanal 1 üzerinden tohum, 0,75 üzerinden büyütme, 21×21 yerel tepenin %50'si ve en az 12 piksel kullanır. Mevcut çekirdeğe değen geniş bileşen eklenmez. Böylece geniş kanal ince iplik maskesini tekrar kalınlaştırmaz.

```matlab
strong = imreconstruct(joined & ((v>=1.1) | (v>=.9 & z>=1.6)),joined);
dualStrict = strong | bwareaopen(joined,50) | ribbon;
balanced   = strong | bwareaopen(joined,30) | ribbon;
simple     = wideMask | ribbon;
```

Bu, kaynak kodun sadeleştirilmiş son adımıdır. z eşik birimindeki RMS, v normal tepe birimindeki geniş DoG, joined ortak yerel destek, ribbon uzun atkı maskesidir. Balanced, ek güçlü kanıtı aramadan kabul ettiği bileşenlerde sınırı 50'den 30 piksele düşürür. Simple kararında FFT kullanılmaz. Ortak GUI çalıştırması üç sonucu tek çağrıda ürettiğinden Fourier hesabını paylaşır. Birleşim piksel bazında mantıksal VEYA'dır. İki dalın ortak pikseli bir kez sayılır. [Yerel birleştirme](../experiments/dev14/local14.m) · [Üç adayın son maskesi](../experiments/dev14/detect14.m)

## 6. Alan, konum ve doğrulama

`analyzeDefects`, 8-bağlı bölgeleri `bwconncomp` ile ayırır ve bileşen sınır kutularını `regionprops` ile hesaplar. Tahmini kusur alanı `nnz(mask)`, görüntü yüzdesi `100*nnz(mask)/numel(mask)`. Örneğin 400 tahmin pikseli, 256×4096 karede yaklaşık %0,038'dir. Payda bütün karedir. mm² için kamera geometrisi ve piksel ölçeği gerekir.

TP ortak piksel, FP GT dışında bulunan tahmin, FN kaçan GT. IoU = TP/(TP+FP+FN). F1 = 2TP/(2TP+FP+FN). Örneğin TP=60, FP=20, FN=40 ise IoU=0,50, F1≈0,667. Tahmin 80, gerçek 100 piksel, mutlak alan hatası 20 piksel. Alan tek başına konumu anlatmaz. Bu nedenle arayüzde IoU ve renkli çakışma birlikte kullanılır. [Alan](../src/analyzeDefects.m) · [Metrikler](../src/evaluateMetrics.m) · [GUI regresyonu](../tests/testGuiDevCandidates.m)

## Hocanın sorabileceği sorular

|Soru|Yanıt|
|---|---|
|FFT tepesinin anlamı nedir?|Belirli yönde ve sıklıkta tekrarlanan bir desenin görüntüye güçlü katkısıdır. 0,143 çevrim/piksel yaklaşık 7 piksel tekrara karşılık gelir.|
|Çentik neden iki tarafta?|Gerçek görüntüde +f ve −f katsayıları eşleniktir. İkisini aynı oranda bastırmak ters dönüşümde bu ilişkiyi korur.|
|Ayna dolgu ve son kırpma niye var?|FFT görüntüyü periyodik görür. Yapay sınır sıçramasını azaltmak için yansıtıp işlemden sonra özgün alanı alıyoruz.|
|DoG kendi başına tüm atkı kusurlarını bulur mu?|Düşük kontrastlı bir atkı kusuru DoG'da zayıf kalabilir. Satır gecikmesi düzenli örgüden sapmayı doğrudan ölçer.|
|Niçin normal referanslara göre kalibrasyon yapıyoruz?|Beklenen parlaklık ve örgü frekansları kumaşa göre değişir. Sağlam örnekler her kumaşın olağan skor aralığını verir.|
|ROI her zaman güvenli mi?|Gerçek kenar kusurunu kesebilir. Tam GT üzerinden değerlendirme bu kaybı FN olarak sayar. Dev deneyinde üç adayda 3.556 GT pikseli ROI dışında kaldı.|
|Balanced ve DualStrict'i ayıran nedir?|Aynı skorları kullanırlar. Balanced 30 piksellik bileşeni ek tepe kanıtı olmadan tutabilir. DualStrict bu kuralı 50 piksele çıkarır.|
|Aynı alanı veren iki maske eşit kalitede mi?|Konumları farklı olabilir. IoU ve piksel örtüşmesi konum hatasını, alan farkı boyut hatasını ölçer.|
|Beş tohum neden kör test yerine geçmez?|Normal referanslar değişir ama kusurlu dev görüntüleri aynıdır. Parametrelerin bazıları da dev incelemesiyle seçilmiştir.|

[Önceki sayısal kıyas](../experiments/dev14/README.md) · [Arayüz kılavuzu](../app/README.md)
