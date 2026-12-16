# Dört yöntemin development karşılaştırması

MATLAB R2026b ve Image Processing Toolbox ile depo kökü altındaki bu dizinde çalıştırılır. Önceki Codex denetiminin `init16.m` ve `refs42.mat` dosyaları aynı seed 42 ayrımını sağlamak için okunur. Önceki diğer denetim çıktıları kontrol verisidir. Bu betikler yalnız burada dosya oluşturur ve aynı adlı CSV’leri yeniler. Kalibrasyon dosyaları üretilmez.

```matlab
cd('C:\School_Project\Image\audit\fair16_codex')
frozenFair('baseline')
frozenFair('gabor')
frozenFair('glcm')
fairRun('baseline')
fairRun('gabor')
fairRun('glcm')
improvedFair
gaborLocalFair
summarizeFair
```

- `*_old.csv` eski tam kare ve maskeyi sonradan kırpma karşılaştırmasıdır. Kırpma yalnız tanısal olduğu için süresi boş bırakılır.
- `*_thresholds.csv` kumaş başına kullanılan gerçek eşikleri ve normal spektrumdan gelen baskın periyodu kaydeder. Periyot yalnız uyarlanmış Gabor bankasına girdi olur.
- `*_cases.csv` her kare için referans alanı, maske alanı, doğru ve yanlış piksel sayısı ve tahmin süresini içerir.
- `all_scores.csv` dört yöntemin bütün sürümleri. Her satıra aynı 91 kare katkı verir. `normalPixels` normal görüntülerdeki toplam yanlış pozitif pikseldir.
- `all_cases.csv` bütün tahminlerin birleşik denetim tablosudur. Her yöntem satırında `gt` gerçek alan, `n` tahmin alanı ve `sec` tahmin süresidir.

## Protokol ve karşılaştırmanın sınırı

Her satır için seed 42 ile ayrılmış aynı 63 kusurlu ve 28 normal development karesi kullanıldı. Kumaş başına sekiz normal kalibrasyon karesi aynı kimliklerden seçildi. Durum değerlendirmesi bütün karedeki orijinal kanonik maskeyle yapıldı. ROI dışındaki gerçek kusur pikselleri FN sayılır. Tahmin fonksiyonları GT okumaz. MATLAB R2026b ve Image Processing Toolbox kullanıldı.

Eski üç yöntem üretim çağrısından aynı ayar ve referans prosedürüyle yeniden çalıştırıldı. Her görüntünün GT, TP ve FP sayıları önceki denetimle eşitlik kontrolünden geçti. Improved için dondurulmuş çekirdek ile marginAB’nin ayrı ve ölçülebilir çağrısı kullanıldı. Önceki marginAB ile kare başına TP ve FP birebir eşleşti. Bu sayılar maskelerin piksel konumlarının önceki koşuyla birebir aynı olduğunu tek başına göstermez.

Üç karşılaştırma yöntemi ortak ROI olarak Improved’ın Step 4 ve ek sol korumasını kullanır. Gri dönüşüm ve σ=0,8 ön süzme ortaktır. Gabor kumaş içini süzerken 48 px simetrik uzatma uygular. GLCM sadece kumaş içi pencereleri kullanır. Baseline 31×31 ortalama için uç değer tekrarı kullanır. Gabor yansıtma etkisi, ROI içinde filtreleme ve temiz referansla aynı adımda gelir. Ayrı yansıtma etkisi ölçülmedi. Eski çalışmayla süre kıyası bu makinedeki koşuyla sınırlı. Tahmin süresi referans kalibrasyonunu ve dosya okuma/yazmayı dışlar. Yeni üç yöntemde ROI, özellik ve karar duvar süreleri ayrı ölçülüp toplanır. Improved süresi çekirdek ve sınır düzeltmesini kapsar. Oturumlar kısmen eşzamanlı çalıştığı için küçük süre farklarından hız sonucu çıkarmayın.

Ortak ablation sırası `old → clip → roiFixed → cal20 → cal6`. `clip` eski maskenin ROI ile kesişimidir. `roiFixed` özellikleri ROI içinde yeniden çıkarır, Gabor/GLCM referansını temiz bölgede öğrenir, eski sayısal eşiği ve son işlemi korur. `cal20` aynı skoru sekiz normalin bileşen üreten en yüksek eşik değerinin maksimumuyla kalibre eder. Her karede bu değer 11 adımlık ikiye bölme ile üstten yaklaşık hesaplanır. `cal6` disk açma ve kapama olmadan min6 kullanır ve eşiği yeniden kalibre eder. Eşik yeniden ayarlandığından iki satır saf morfoloji etkisine indirgenemez. `raw6` ve `smallCenterLoose` ilgili 6 px eşiğinin %90’ında tek bir duyarlılık kontrolüdür. Improved kendi dondurulmuş kalibrasyonunu ve şerit kararını korur. Algoritmalar arasında normal hedefi ve veri protokolü ortaktır. Eşit gerçekleşmiş normal alarm sayısı dayatılmadı.

## Yöntemlerin korunması

- Baseline yerel ortalamadan mutlak sapmayı ölçer. Ayrı bir deneyde sapma yerel standart sapmaya bölündü. Pozitif ya da negatif işaretin kendisini karar olarak kullanmadı.
- Gabor sabit 4/8/16 px dört yönlü banka karşı, aynı normal kumaştan öğrenilmiş baskın dalga boyunun 0,8, 1 ve 1,6 katında filtreler sınandı. Referans merkez ve ölçeği için ortalama ve standart sapmaya karşı medyan ve ölçekli MAD. MAD tabanı normal standart sapmanın %15’i. RMS’e karşı en güçlü kanalın z skoru. Yaygın yanlış işaretler görülünce sabit banka tek bir ek deney uygulandı. Her kanalın büyüklüğü 61×61 yerel ortalamasına göre log oranına dönüştürüldü. Bu pilot RMS ve min6 kararını korur.
- GLCM simetrik komşuluk sayımları, 16 gri seviye ve dört özgün özelliği korur. 32/8 ve 12/4 pencere/adım eşleşmeleri, RMS ve maksimum özellik, tam pencereye yayma ile merkez skorlarının doğrusal interpolasyonu ayrı incelendi. Merkez interpolasyonu piksel sınırının doku penceresinden kesin çıkarıldığı anlamına gelmez.
- Improved için yalnız marginAB. Boş maske halinde küçük koyu aday ve sınırlı fotometrik düzeltme. Şerit aynı kaldı. Aynı kompakt sınır düzeltmesi Baseline ve Gabor’da uygun maskelerde kapsam sınırlı olarak denendi. Eşiğin 0,65 ve kenar payının önceki denetimde seçilmiş olması yeni doğrulama ihtiyacını sürdürür.

