# 14 Aralık 2026 · Ana yöntem seçimi

**Önerim, Improved için dualStrict adayını entegrasyon görüşmesine almak.** Seed 42'de Step 4 ile aynı sayıda görüntüye temas ediyor. Aynı konumları bulmuyor. 8 görüntüyü kazanıp 8 görüntüyü kaybediyor. IoU ≥ 0,10 düzeyinde ise 15 kazanım ve 7 kayıp var. Bu ölçüte göre net sekiz ek kusur doğru konumlandırılıyor. Normal alarmlar ve alan hatası da azalıyor. Nihai sürüm olarak dondurmak için erken.

Kaynak sürüm 4a50f5c. [13 Aralık devir belgesi](../../CENG471_ID17_2026-12-13_HANDOVER.md) ve [Step 4 önerisi](../step4_final_refinement/FINAL_CANDIDATE_RECOMMENDATION.md) incelendi. Tüm yeni kod experiments/dev14 içinde. Deneyin yardımcı dosyaları ve CSV'ler yerel results/metrics/dev14 dizininde. Üretim, GUI, main ve held-out değişmedi.

## Neyi doğruladım?

[loadDevSplitStep1](../step1_roi_ablation/loadDevSplitStep1.m) önce split=dev filtresini uyguluyor ve tohum 42 üyeliğini audit kayıtlarıyla karşılaştırıyor. 7 kumaş × 8 sağlam referans, ayrı 28 normal ve 63 kusurlu görüntü. Tam GT ölçüldü. Tek piksel temas ile konum başarısı farklı. Mikro F1 tüm piksellerden, ortalama IoU ve alan hatası kusurlu karelerden hesaplanır. Alan hatası, maskelerin piksel sayılarının mutlak farkıdır. Küçük kusur sütunu GT toplamı 20 pikselin altında olan 10 karedeki temastır.

- [archive14](archive14.m) önceki Improved, ROI A ve Pilot A ölçümlerini arşiv CSV'lerinden topladı. Aynı eski yöntem taramasını tekrarlamadım.
- Step 1–4 sentetik testleri geçti. [replay14](replay14.m) eski MAT paketine ihtiyaç duymadan normal referansları yeniden kurdu. [Fourier](../step3_detector_improvement/fourierWeaveModel.m) normal doku spektrumundaki tekrarlı tepelere çentik filtresi uyguluyor. [Skor](../step3_detector_improvement/computeStep3Score.m) yumuşatılmış Fourier artığını ve DoG 2/8'i kendi eşiklerine bölüyor, kare ortalamasının kökünü alıyor. [Kalibrasyon](../step3_detector_improvement/calibrateStep3.m) görüntü başına %99,99 yüzdeliği ve medyan + 1,5 ölçekli MAD kuralını kullanıyor. Birleşik skor tekrar kalibre ediliyor.
- Step 2'nin P1 son işlemi açma ve kapama olmadan 20 px altını atıyor. ConfC8 küçük bileşenleri 10 px, 1,35 tepe ve 1,18 ortalama güven oranlarıyla kurtarıyor. Step 3 koşulunda DoG P1 F1 0,1183 ve 31 konum, Fourier F2 Min10 F1 0,0987 ve 32 konum doğrulandı.
- [Step 4 ROI](../step4_final_refinement/detectEdgeConnectedROIv2Step4.m) 8 yatay bantta kenara bitişik düşük dokuyu arar, 24 px tampon bırakır. Çizgili kenar uzantısı kapalı ve açık karşılaştırmasında RMS doğru pikseli 9.765'te sabit, yanlış piksel 61.760'tan 43.433'e indi. İlk 512 sütundaki tüm kumaşların toplamı 34.032 → 15.705. Devir belgesindeki 33.975 → 15.648 yalnız 01 kumaşına ait. Önceki ROI A beş görüntüyü tamamen siliyordu. Step 4'te tam kayıp yok, kısmi kayıp 3.556 px. Ek Gabor/GLCM taramalarını tekrarlamadım. Bunları proposal karşılaştırmasında koruyun.

## Aynı 91 karede sonuçlar

|Yöntem|Temas /63|IoU ≥0,10 / ≥0,50|Normal alarm /28|Mikro F1|Ort. IoU|Alan MAE px|±%25 /63|Küçük /10|
|---|---:|---:|---:|---:|---:|---:|---:|---:|
|Üretim Improved|20|12 / 2|4|0,0844|0,056|2010|1|1|
|Improved + ROI A|42|32 / 8|1|0,1535|0,182|1815|4|6|
|Pilot A|40|38 / 11|3|0,2169|0,244|1250|9|4|
|Step 3 RMS|45|35 / 8|3|0,1258|0,203|1898|7|9|
|Step 4 DoG P1|44|32 / 10|2|0,1346|0,186|1854|4|7|
|Step 4 Fourier F2|43|33 / 8|3|0,1098|0,177|1771|8|9|
|Step 4 RMS|45|36 / 8|3|0,1426|0,207|1666|7|9|
|RMS + sol kenar ve periyot dalı|49|41 / 10|3|0,5614|0,235|778|9|9|
|Pilot ölçeği + periyot (simple)|44|42 / 13|3|0,6451|0,262|395|10|4|
|İki ölçek + periyot (dual)|52|47 / 10|5|0,6208|0,270|456|11|7|
|balanced|48|45 / 15|2|0,6335|0,264|425|10|6|
|**dualStrict**|**45**|**44 / 16**|**2**|**0,6387**|**0,268**|**419**|**10**|**6**|

[Karşılaştırma](../../results/metrics/dev14/comparison.csv), [balanced](../../results/metrics/dev14/balanced.csv), [arşiv](../../results/metrics/dev14/archive.csv), [Step 3](../../results/metrics/dev14/replay42_0.csv), [Step 4](../../results/metrics/dev14/replay42_1.csv), [doğrudan ölçüm](../../results/metrics/dev14/direct.csv). 76 GT bileşeninden bire bir IoU ≥0,10 eşleşmeleri Step 4'te 44, dualStrict'te 48. Eşleşmeyen tahmin bileşenleri 821 → 135. Bazıları aynı kusurun parçaları olabilir.

## Yeni yöntemin mantığı

1. **Sol geçiş.** [edge14](edge14.m) ilk 16 sütundaki dikey değişim iç dokunun yarısından zayıfsa düzenli dokuya kadar parlaklık basamağı arar. Yeterli basamak varsa 24 piksel payla dışarıda tutar. Bu ek kural sağa da uygulandığında 0069_023_02 silindi ve toplam kayıp 5.267 px oldu. Bu nedenle ek düzeltme yalnız bu çekim düzeninin sorunlu sol tarafında. Step 4 çift taraflı kontrolü devam eder. Tek başına bu ek maske ilk 512 FP'yi 15.705 → 211 yaptı, TP sabit kaldı. Son adayda geniş kanal da var, sonuç 297 FP. Toplam ROI kaybı yine 3.556 px. ROI dışında kalan GT değerlendirmede FN sayıldı.
2. **Yerel izler.** [features14](features14.m) geniş kanalda Pilot A'nın 3/12 Gauss farkını, medyan ve MAD normalizasyonunu ve 5×5 yumuşatmasını kullanır. [fit14](fit14.m) bu kanalı kumaşın 8 normalindeki en yüksek skorla ölçekler. [local14](local14.m) Step 4 bulgularında yerel tepeye göre haleyi daraltır, mevcut adaya bağlı olmayan geniş kanal bileşenlerini ekler. [detect14](detect14.m) küçük adaylarda geniş tepki ≥1,1 veya geniş ≥0,9 ve RMS ≥1,6 desteği ister. Bu desteği aramadan kabul edilen alan dualStrict için 50 px, balanced için 30 px. Büyük sayısal eşik, büyük nesne tespiti anlamına gelmez. Burada düşük güvenli parçaların kabulü kontrol ediliyor.
3. **Yatay örgü bozulması.** Gri görüntünün orta bölümünde bir pikseli 1–14 satır aşağıdaki pikselle karşılaştır. Ortalama mutlak farkın ilk belirgin çukuru yaklaşık tekrar aralığı p'dir. Düzenli dokuda p satır sonra benzer doku beklenir. Bu benzerlik bozulursa parlaklık sabit kalsa bile kusur sinyali çıkar. Yeterince düzenli tekrar yoksa dal kapalı. Yerel farklar 3×41 pencerede ölçülür, yarım periyottaki kontrastla ölçeklenir. p−1 ve p+1 farklarının asimetrisi ikinci kanıtı verir. Medyan + 6 ölçekli MAD ve 0,5 alt sınırıyla tohum seçilir, %70 eşikte bağlantılı alan büyütülür. [ridge14](ridge14.m) en az 350 px yatay uzanım, yatay/dikey açıklık ≥4 ve ikinci kanıtla en az %20 örtüşme veya kuvvetli doğrusal eğilim (|r| ≥0,9) arar. İnce tepkiler dikey aşındırılır, kalınlarda boşluklar kapatılır. Son maske iki dalın birleşimidir.
4. **Girdi güvenliği.** detect14 yalnız ham gri kare ve normal kumaş referansını alır. Kimlik, kusur türü ve GT kullanılmaz. [verify14](verify14.m) yeniden kalibrasyonla 91 tam karede doğrudan fonksiyonu çalıştırdı. Hem dualStrict hem balanced maskeleri ayrı deney akışının maskeleriyle birebir eşleşti. Kalibrasyon ve dosya okuma hariç ortanca işlem süresi bu makinede 0,53 saniye. GUI ölçümü yapılmadı.

## Ne kadar güvenebiliriz?

[Beş ayrımın ortalaması](../../results/metrics/dev14/mean.csv). Tohumlar 42, 7, 19, 71, 101. Aynı 63 kusurlu görüntü ve yeniden seçilmiş normal gruplar. Bulgular normal referans değişimine duyarlılığı gösterir. Bağımsız doğrulama sayılmaz.

|Aday|Temas|IoU ≥0,10|IoU ≥0,50|Alarm ort. ve aralık|Mikro F1|Alan MAE|
|---|---:|---:|---:|---:|---:|---:|
|Step 4 RMS|45,2|36,2|8,2|4,2 (0–8)|0,1424|1692|
|simple|44,8|43,4|13,2|3,4 (1–5)|0,6440|395|
|balanced|48,2|45,4|15,0|3,0 (1–6)|0,6324|425|
|dualStrict|46,0|44,4|16,8|2,2 (0–4)|0,6387|416|

**Neden bu seçim?** simple Fourier gerektirmeden iyi alan MAE ve F1 veriyor. Ancak küçük kusur teması düşük. balanced ortalamada 2,2 fazla kusura temas ediyor, alarm üst sınırı 6. dualStrict normal alarm, IoU ≥0,50 ve eşleşmeyen parçalar açısından daha uygun. Daha yüksek hassasiyet istenirse balanced tek alan ayarıyla erişilebilir. Hiçbiri her ölçütte üstün değil.

**Büyük kusurların etkisi.** [Tür ve dışlama analizi](../../results/metrics/dev14/codes.csv) beş 010 görüntüsünde 59.518 GT pikseli gösteriyor. Bunların hepsi tek kumaşta. Step 4'ün 209 doğru pikseli 39.652'ye çıktı. Bu beş görüntü çıkarılıp tüm normaller tutulduğunda mikro F1 yine 0,2482 → 0,4650. Yalnız 0102 çıkarılırsa 0,1836 → 0,4944. İyileşmenin çoğu büyük izlerden geliyor. Şerit uzunluğu, yön ve güven koşulları dev sonuçları incelenerek seçildi. Bu nedenle kör başarı tahmini yapılamaz.

**Kalan riskler.** 20 px altı GT teması 9/10'dan 6/10'a indi. 025'te 3/3'ten 1/3'e geriledi. 023 kırışıklıklarında iki yöntem de IoU ≥0,10 düzeyinde 0/3. dualStrict için yalnız 10/63 alan ±%25 içinde. Seed 42'de 18 kusurlu kare tamamen kaçıyor. Sağlam tarafta 0006_000_05 ve 0009_000_06 alarm verdi. Koşulsuz periyot farkı çok sayıda normal alarm üretti. Sadece kumaşın düzenlilik oranıyla kapı koymak da yeterli olmadı. İlgili ara karşılaştırmalar [cross](../../results/metrics/dev14/cross.csv), [iki taraflı kontrol](../../results/metrics/dev14/crossBoth.csv) ve [birleşimler](../../results/metrics/dev14/table42.csv) içinde.

## Görsel kontrol

![Sol baştan ham görüntü, GT, Step 4 RMS, dualStrict](../../results/metrics/dev14/examples.png)

Sütunlar ham görüntü, GT, Step 4 RMS, dualStrict. Satırlar 0005_002_01 kenarı, 0016_006_02 ipliği, 0025_019_02 noktası, 0075_010_03 ve 0102_010_03 atkı bozulmaları, 0094_027_05 kaçırılan düğüm ve 0009_000_06 normal yanlış alarmı. İlk satırda sınır temizleniyor, o görüntünün başka yerdeki gerçek kusuru yine kaçıyor. Kesitler yalnız anlatım için. Ölçüm tam karede.

## Tekrar üretim

Yeni MATLAB oturumunda, depo kökünde, hazır dev görüntüleri ve kanonik maskelerle çalıştırın. Yalnız öneri için aşağıdaki akış yeterlidir.

```matlab
addpath('experiments/dev14')
setup14
verify14
load('results/metrics/dev14/refs.mat','refs')
[~,e] = loadDevSplitStep1(pwd);
j = find(e.image_id=="0102_010_03");
raw = imread(e.image_path(j));
[mask,parts] = detect14(raw,refs.("f_"+e.fabric_type(j)));
imshowpair(raw,mask,'montage')
```

[runStudy14](runStudy14.m) ana karşılaştırmaların tam yeniden üretimi için isteğe bağlıdır. Yaklaşık 8 GB geçici alan ayırın. [replay14](replay14.m) Step 3 ve Step 4 çekirdeklerini çalıştırır. cache14 → ribbon14 → choice14 ve balance14 hesapları tekrar kullanır. compare14 ve report14 tablo üretir. inspect14, probe14, period14, weave14, scan14 ve diagnose14 geliştirme sırasında yapılan isteğe bağlı incelemelerdir. Tüm sonuçlar results/metrics/dev14 altına yazılır, eski ölçümlerin üzerine yazılabilir. Dağıtım izni doğrulanmadığı için yerel görseller Git'e eklenmemeli. Final değerlendirmesini çalıştırmayın.
