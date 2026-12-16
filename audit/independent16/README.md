# Bağımsız development denetimi · 16 Aralık 2026

[Rapor](DENETIM_TR.md) · [Görsel inceleme](Atlas.html) · [21 kritik vaka](Vakalar.md) · [Toplu ölçümler](scores.csv) · [Alt gruplar](groups.csv)

MATLAB R2026b, Image Processing Toolbox 26.2, Windows. Yalnızca bu dizindeki dosyalar üretilir. Depo kökünün iki seviye altında çalışır. Kaynak sürüm 23b0f2e335df54d082a6fdb9eb5d057db130a8cb. Ayrı, temiz bir MATLAB oturumunda bu klasöre geçildikten sonra çalıştırma sırası aşağıdaki gibidir. Tekrar koşmak bu klasördeki aynı adlı sayısal sonuçların üzerine yazar. Girdi olarak projenin mevcut development arşivi, kanonik maskeler ve salt okunur kimlik listeleri gerekir. Test çalıştırıcısı kullanılmaz.

```matlab
cd('C:\School_Project\Image\audit\independent16')
cal16
clearvars
run16
clearvars
bench16
clearvars
swap16
clearvars
data16
clearvars
trace16
clearvars
atlas16
clearvars
checks16
clearvars
spots16
clearvars
vertical16
line16
details16
summary16
```

- init16.m 1–14 manifest metaverisini dev ile sınırlar, seed 42 üyeliğini iki kayıtla karşılaştırır. cal16.m 3–7 beş ayrı normal seçimini kurar. run16.m 4–17 üretim maskesi ile doğrudan çekirdeği karşılaştırır. maps geçici, büyük bir ara önbellektir. Sayısal ölçüm için ilk aşamadan yeniden üretilebilir.
- bench16.m 2–20 karşılaştırmaları kendi donmuş ayarlarında çalıştırır. counts16.m 1–12 içindeki out, karşılaştırma yöntemlerinin nihai guard dışında bıraktığı tahmin sayısını sonradan ölçer. Tahminler kırpılmaz. left ilk 512 sütundaki FP’dir. swap16.m 3–11 seed 7 DualStrict kontrolüdür. data16.m 3–42 piksel karmalarını, normal istatistikleri, maske birleşimini ve frekans denetimini yazar.
- trace16.m 6–64, lag16.m 1–21 ve details16.m 5–38 ara maskeleri, bağlı bileşenleri ve deneyleri oluşturur. Çekirdek, son yerel karar ve şerit yeniden hesaplanıp üretimle eşitlik sınanır. Z saklanan tek duyarlıklı normalize hibrittir. D yeniden hesaplanır. F = √max(0, 2(Z·TH)² − D²) ile geri çıkarılan normalize Fourier büyüklüğüdür. Yuvarlama nedeniyle bu değer ve Z>1 eşiği tanısal yaklaşımdır. Ana sonuç ve H sonrası maske üretimden doğrudan gelir. Q ve asimetri, kol açıksa kendi eşiklerine bölünür. k=0 yerel minimum yok, oran ≥0,5 yetersiz tekrar demektir.
- trace.csv içindeki x,y,x2,y2 GT’yi, normal alarmda tahmini sınırlar. px,py,px2,py2 tahmini sınırlar. Inf ve 0 boş kutu uçlarıdır. rawH,h,seedH,core ve rawW,recW,wide sırasıyla hibrit ve geniş kanalın hedefe değen piksel sayılarıdır. u birleştirilmiş yerel destek, local son yerel maske, long ilk uzunluk testi, rib son şerittir. contrast hedef ortalaması eksi çevresindeki 8 px halka ortalamasıdır. maxZ ve maxV tüm geçerli görüntü tepesidir. components.csv kritik vakalarda bileşenin tamamını gösterir. strong aynı pikseldeki güçlü tohum koşuludur. regions.csv 76 GT bileşeninin tamamını içerir.
- variants.csv 20 kararın her karedeki sonucu. spots16.m 3–33 ayrı DoG 1/4 deneyi. spot1/2 normal tepe maksimumu veya medyanı, 3/4 DualStrict ile, 5/6 yalnız şeritle birleşim. vertical16.m 3–49 içinde v1 geniş V>0,85 ve min12 + şerit, v2/3 buna maksimum veya medyan kalibrasyonlu düşey kol ekler. v4/5 aynı eklemeyi DualStrict üzerinde yapar. v6/7 yalnız düşey koldur. s eki tohumu gösterir. line16.m 13–46 daha ince düşey çizgiyi dener. line1 doğrudan DualStrict ile birleşim, line2 yakın mevcut tahmine bağlı düşey bileşenleri eklemez, line3 aynı işlemi v1 üzerine uygular, line4 sadece çizgidir. Geleneksel MATLAB işlemleri kullanılır.
- summary16.m 1–33 kayıt eşitliği ve gruplar, 35–son metrik hesabıdır. Her dosyada bir satır bir görüntüyü veya belirtilen grubu temsil eder. D ve N kusurlu ve normal sayıları, alarm ve fa sınıf bazında boş olmayan tahminlerdir. Küçük harfli prec,rec,f1 görüntü düzeyindedir. P,R,F,J mikro, m ile başlayan karşılıkları kusurlu kare makrosudur. mP tanımlı olanları, mPzero boş tahmini sıfır sayan alternatifi verir. gc,gh GT bileşen ve temas sayısı, pc,ph tahmin bileşen ve temas sayısıdır. a10/25/50 alan toleransı sayıları, joint aynı anda IoU≥0,50 ve ±%25 alan sayısıdır. groups.csv içinde f kumaş, c kusur kodu, size alt sınırı dahil boyut dilimidir. Alt grup paydası sıfırsa NaN beklenir.
- panel16.m, atlas16.m ve details16.m görsel dosyaları üretir. Atlas.html ve Vakalar.md bu koşuya özgü açıklamalı dizinlerdir. HTML yerel panels klasörünü kullanır. _line pilot görsellerinde beşinci sütun düşey skoru, altıncı çizgi adayını, yedinci line2 sonucunu gösterir. Dışarıya görsel dağıtmadan önce veri kullanım koşullarını doğrulayın.

İlk çalıştırmada MATLAB tercih klasörü erişimi, CSV başlık algılama, ek araç kutusu gerektiren range çağrısı ve aynı oturumda değişken çakışması giderildi. checks16.log sonundaki ilk spots16 hatası sonrasında temiz değişkenle koşuldu. Ölçüm olarak yalnız tamamlanan CSV’ler kullanıldı. RGB için checks16.m içindeki iki hata yakalanan üretim davranışıdır. Klasörün yerel .gitignore dosyası ham görüntü içeren panelleri, MAT ve çalışma günlüklerini hariç tutar. Git işlemi gerekmez.
