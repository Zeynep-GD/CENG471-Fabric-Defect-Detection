# Dört klasik yöntemin adil development karşılaştırması

**16 Aralık 2026 · MATLAB R2026b · 91 development karesi**

Sunum karşılaştırması için **kalibre edilmiş Baseline, kalibre edilmiş sabit bankalı Gabor, 12×12 GLCM ve Improved + marginAB**. Baseline’ın iyileşmesi belirgin. Gabor’un alarm davranışı düzeliyor, alan sorunu devam ediyor. GLCM kısa pencereyle konum bilgisi üretmeye başlıyor. Improved en güçlü tespit ve alan adayı.

## Eski ve önerilen sürümler

| Yöntem | Acc. % | Dengeli acc. % | Recall % | Normal alarm /28 | Temas /63 | Mikro F1 | Makro F1 | IoU ≥0,10 / ≥0,50 | MAE px | MAPE % | Ort. sn |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Baseline · eski | 68,13 | 49,21 | 98,41 | 28 | 50 | 0,0300 | 0,0219 | 0 / 0 | 13473,05 | 26079,88 | 0,028 |
| Baseline · ROI + kalibre eşik | 74,73 | 80,75 | 65,08 | 1 | 40 | 0,1666 | 0,2307 | 27 / 6 | 1627,98 | 448,61 | 0,126 |
| Gabor · eski | 69,23 | 50,00 | 100,00 | 28 | 18 | 0,0059 | 0,0072 | 1 / 0 | 83461,90 | 144430,69 | 1,187 |
| Gabor · temiz referans + kalibre RMS | 56,04 | 65,28 | 41,27 | 3 | 14 | 0,0410 | 0,0242 | 2 / 0 | 9277,83 | 2287,78 | 1,089 |
| GLCM · eski | 49,45 | 47,62 | 52,38 | 16 | 0 | 0,0000 | 0,0000 | 0 / 0 | 17714,19 | 75855,39 | 1,434 |
| GLCM · 12×12 + kalibre tepe | 57,14 | 68,06 | 39,68 | 1 | 9 | 0,1463 | 0,0497 | 7 / 0 | 1580,84 | 251,31 | 0,781 |
| Improved · DualStrict | 81,32 | 84,52 | 76,19 | 2 | 45 | 0,6387 | 0,3664 | 44 / 16 | 419,44 | 80,94 | 1,118 |
| Improved · marginAB | 87,91 | 89,29 | 85,71 | 2 | 51 | 0,6398 | 0,4459 | 50 / 22 | 415,46 | 58,63 | 1,136 |

Görüntü recall, herhangi bir maske üretme oranıdır. Temas, en az bir ortak GT pikselidir. Balanced accuracy, recall ve normal özgüllüğünün aritmetik ortalamasıdır. Mikro F1 tüm 91 karenin piksel toplamlarından gelir. Makro F1 63 kusurlunun F1 ortalamasıdır. IoU bütün kare üzerindedir. MAE ve MAPE, 63 kusurludaki mutlak alan farkı ve GT alanına göre mutlak yüzde farkının ortalamasıdır. Yanlış yerdeki alan da tahmin alanına dahildir. “Ort. sn” kalibrasyonla I/O hariç ortalama tahmin süresidir. Eşzamanlı MATLAB oturumları nedeniyle küçük süre farkları güvenilir hız sıralaması vermez.

## ROI, kalibrasyon ve son işlemin ayrı etkisi

| Yöntem | Acc. % | Dengeli acc. % | Recall % | Normal alarm /28 | Temas /63 | Mikro F1 | Makro F1 | IoU ≥0,10 / ≥0,50 | MAE px | MAPE % | Ort. sn |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline_clip | 71,43 | 64,48 | 82,54 | 15 | 50 | 0,0649 | 0,2028 | 24 / 5 | 6392,49 | 8840,88 | — |
| baseline_roiFixed | 72,53 | 66,27 | 82,54 | 14 | 50 | 0,0652 | 0,2033 | 24 / 5 | 6363,14 | 8786,63 | 0,134 |
| baseline_cal20 | 74,73 | 80,75 | 65,08 | 1 | 40 | 0,1666 | 0,2307 | 27 / 6 | 1627,98 | 448,61 | 0,126 |
| baseline_cal6 | 69,23 | 73,81 | 61,90 | 4 | 26 | 0,1525 | 0,1184 | 16 / 3 | 1657,46 | 561,54 | 0,124 |
| gabor_clip | 70,33 | 59,72 | 87,30 | 19 | 18 | 0,0066 | 0,0205 | 2 / 0 | 74623,78 | 129141,69 | — |
| gabor_roiFixed | 62,64 | 52,18 | 79,37 | 21 | 23 | 0,0097 | 0,0382 | 5 / 0 | 60395,38 | 68526,74 | 1,091 |
| gabor_cal20 | 58,24 | 66,87 | 44,44 | 3 | 15 | 0,0214 | 0,0265 | 3 / 0 | 19306,52 | 11797,96 | 1,091 |
| gabor_cal6 | 56,04 | 65,28 | 41,27 | 3 | 14 | 0,0410 | 0,0242 | 2 / 0 | 9277,83 | 2287,78 | 1,089 |
| glcm_clip | 32,97 | 51,59 | 3,17 | 0 | 0 | 0,0000 | 0,0000 | 0 / 0 | 1312,94 | 99,29 | — |
| glcm_roiFixed | 61,54 | 61,31 | 61,90 | 11 | 26 | 0,0129 | 0,0171 | 0 / 0 | 68248,56 | 36187,74 | 0,907 |
| glcm_cal20 | 60,44 | 70,44 | 44,44 | 1 | 19 | 0,0113 | 0,0180 | 2 / 0 | 64481,11 | 40158,01 | 0,906 |
| glcm_cal6 | 60,44 | 70,44 | 44,44 | 1 | 19 | 0,0113 | 0,0180 | 2 / 0 | 64427,54 | 40111,88 | 0,904 |

- **Baseline.** Sadece maskeyi kırpma 28 → 15 normal alarm ve 0 → 24 kaba konum sağladı. Yeniden filtreleme farkı küçük. Kalibrasyonun asıl katkısı alarmı 14 → 1’e, MAE’yi 6.363 → 1.628 px’e indirmek. Temas 50 → 40 düşüyor, fakat IoU ≥0,10 24 → 27’ye çıkıyor. Bu yöntem için 20 px ve disk işlemlerini koruyorum. Min6 ile yeniden kalibrasyon, normal referanslarda daha küçük yüksek tepki parçalarının eşiği belirlemesine neden oluyor. 26 temas ve 4 alarm kaldı. Yerel varyansla bölme çok fazla küçülme üretti. F1 0,0097’ye geriledi. Sınır düzeltmesiyle 0,0102 oldu. Bu dalı eleme kararım değişmedi.
- **Gabor.** Kırpma 28 → 19 alarm yapıyor fakat temas 18’de. Temiz referans, ROI içinde filtreleme ve yansıtma beraber uygulandığında temas 23, yanlış alarm 21. Eşik kalibrasyonu bu yanlış alarmları 3’e indiriyor. Min6 ve yeniden kalibrasyon, cal20’ye göre mikro F1’i 0,0214’ten 0,0410’a çıkarıyor, MAE’yi 19.307’den 9.278 px’e indiriyor. Kaba örtüşme 3 → 2. Daha düşük alan taşması nedeniyle min6 olanı esas aldım. Alarm ve yerelleştirme arasında farklı öncelik varsa cal20 satırı da sunulabilir.
- **GLCM.** Kırpma 16 → 0 normal alarm ve hâlâ 0 temas. Temiz kumaş içi referans ve tam pencere kurulumu 26 temas, 11 alarm. Kalibre 32×32 19 temas ve 1 alarm sağlıyor, fakat yalnız iki karede IoU ≥0,10. Başlangıç ROI’si ve eşik tek başına alan sorununu çözmüyor.
- **Improved.** Aday kurtarma ve sınır düzeltmesini önceki marginAB’deki gibi uyguladım. Şerit dalı aynen kullanıldı. 45 → 51 temas, 16 → 22 yüksek örtüşme ve 8 → 12 ortak IoU/alan başarısı elde edildi. 2/28 alarm değişmedi. MAE farkı yaklaşık 4 px, MAPE farkı 22,32 yüzde puanı. Kazanç özellikle küçük kusurlarda.

## Yönteme özel kontrollü deneyler

| Yöntem | Acc. % | Dengeli acc. % | Recall % | Normal alarm /28 | Temas /63 | Mikro F1 | Makro F1 | IoU ≥0,10 / ≥0,50 | MAE px | MAPE % | Ort. sn |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline_raw6 | 73,63 | 67,06 | 84,13 | 14 | 37 | 0,1067 | 0,1098 | 11 / 3 | 2767,92 | 2105,99 | 0,128 |
| baseline_contrast | 61,54 | 68,25 | 50,79 | 4 | 15 | 0,0097 | 0,0705 | 6 / 4 | 1316,11 | 85,41 | 0,122 |
| baseline_contrastBoundary | 61,54 | 68,25 | 50,79 | 4 | 15 | 0,0102 | 0,0763 | 6 / 5 | 1316,38 | 87,87 | 0,132 |
| gabor_robustRms | 57,14 | 66,07 | 42,86 | 3 | 14 | 0,0126 | 0,0158 | 1 / 0 | 31637,78 | 53272,59 | 1,089 |
| gabor_robustMax | 60,44 | 64,48 | 53,97 | 7 | 15 | 0,0100 | 0,0266 | 3 / 0 | 47871,43 | 73604,75 | 1,082 |
| gabor_periodRms | 56,04 | 64,29 | 42,86 | 4 | 10 | 0,0060 | 0,0079 | 1 / 0 | 45633,87 | 72730,09 | 0,943 |
| gabor_periodMax | 54,95 | 61,51 | 44,44 | 6 | 13 | 0,0061 | 0,0122 | 1 / 0 | 47142,65 | 79771,59 | 0,936 |
| gabor_periodBoundary | 54,95 | 61,51 | 44,44 | 6 | 13 | 0,0061 | 0,0122 | 1 / 0 | 47142,65 | 79771,59 | 0,944 |
| glcm_robust32 | 59,34 | 70,63 | 41,27 | 0 | 15 | 0,0098 | 0,0114 | 1 / 0 | 45103,92 | 31056,68 | 0,902 |
| glcm_smallWindow | 57,14 | 68,06 | 39,68 | 1 | 9 | 0,1463 | 0,0497 | 7 / 0 | 1580,84 | 251,31 | 0,781 |
| glcm_smallRms | 50,55 | 60,32 | 34,92 | 4 | 8 | 0,1236 | 0,0437 | 6 / 0 | 1617,98 | 285,47 | 0,783 |
| glcm_smallCenter | 56,04 | 64,29 | 42,86 | 4 | 8 | 0,1595 | 0,0586 | 6 / 0 | 1259,48 | 104,25 | 0,657 |
| glcm_smallCenterLoose | 63,74 | 61,90 | 66,67 | 12 | 11 | 0,1623 | 0,0630 | 7 / 0 | 1368,75 | 265,47 | 0,658 |
| gabor_local | 45,05 | 56,35 | 26,98 | 4 | 10 | 0,0043 | 0,0039 | 0 / 0 | 3042,84 | 4719,61 | 1,116 |

- **Gabor kanal seçimi.** Robust RMS’te 3 normal alarm, tepe kanala geçince 7. Kaba örtüşme 1’den 3’e çıkıyor, yüksek örtüşme sıfır. Baskın örgü periyoduyla seçilen bankada sağlam alarm 4 ya da 6, kaba örtüşme bir. Tek güçlü kanal seçimi iplik kusurları için genellenebilir kazanç vermedi. Sınır düzeltmesi periodMax maskelerini değiştirmedi. Sabit banka içindeki RMS’i koruyorum.
- **Gabor yerel enerji.** cal6, 0010_006_02’de 2.306 gerçek piksel için 233.753 piksel tahmin etti. Altı 006 görüntüsü bu sürümün kusurlu karelerdeki 516.078 yanlış pikselinin 478.512’sini üretti. 61×61 yerel normalizasyonun MAE’si 3.043 px’e düştü, ancak temas 14 → 10, IoU ≥0,10 2 → 0 ve mikro F1 0,0410 → 0,0043. Bu denemeyi toplam taşma gözlendikten sonra tasarladım. Eklemiyorum.
- **GLCM pencere ve skor.** Sağlam merkez/ölçekli RMS ve aynı min6 ile 32/8’den 12/4’e geçişte kaba örtüşme 1 → 6, MAE 45.104 → 1.618 px, alarm 0 → 4. 12/4’te aynı pencereleri koruyup dört özellikten maksimum sapmaya geçince kaba örtüşme 7 ve alarm 1. En iyi merkeze yayma sürümü MAE 1.259 px ve 4 alarm verdi, kaba örtüşme 6. %90 eşiğe gevşetmek 12 alarm üretti. 12×12 tepe skoru, örneğin 0077_022_03’te 91 gerçek piksel, 144 tahmin ve 57 doğru piksel üretti. Altı 006 örneği de kaba ölçütü geçti. Hiçbir GLCM sürümü IoU≥0,50’ye ulaşmadı.
- **Küçük kusurlara genelleme.** Improved’ın kompakt sınır çıkarımının başarılı olması, diğer skorların da düzgün başlangıç maskesi vereceğini göstermedi. Baseline ve Gabor sınır pilotlarında geniş ya da parçalı aday destekleri kaldı. GLCM’de destek penceresinin alanı, piksel kusurunun alanı için zayıf bir vekil. Önerilen ilk üç yöntemin birleşik IoU ve alan başarısı sırasıyla 1, 0 ve 0 kare.

## Entegrasyon kararı

1. **Baseline için entegre edilecek aday** ortak ROI + kumaş başına normalden kalibre edilmiş 31×31 mutlak artık + mevcut disk işlemleri ve 20 px. Kontrast oranını ve ek sınır kodunu bu yöntemin önerilen adayına katmayın.
2. **Gabor için entegre edilecek karşılaştırma adayı** ortak ROI, simetrik uzatma, orijinal banka, temiz normalden kanal ortalaması ve standart sapması, RMS, normalden kalibre eşik ve min6. Alarm iyileşti. Sonuç maskesinden hassas alan çıkarmayı destekleyecek düzeyde örtüşme yok. Uyarlanmış banka, en güçlü kanal ve yerel enerji oranı pilotlarını dahil etmeyin.
3. **GLCM için entegre edilecek karşılaştırma adayı** ortak ROI, 12×12 pencere, 4 px adım, dört özgün özellik, sağlam normal ölçeği ve en sapkın özelliğin skoru. Eşiği normalden, min6 protokolü ile ayarlayın. Canlı demoda pencere tepkisini kaba konum olarak anlatın.
4. **Improved için entegre edilecek aday** marginAB. Ana yöntem rolünü korur. Şerit dalı ve dondurulmuş karşılaştırma satırı saklanmalı. Adaya ilişkin önceki iki referans koşusu, aynı kusurları tekrar kullandığı için dış doğrulama sağlamaz.

Seçimler development sonuçlarına dayanıyor. Normal alarm, yüksek örtüşme ve taşan alan birlikte tartıldı. Kesin performans taahhüdü için bağımsız yeni veri gerekir. Gabor referans örnekleme adımı 16’dır. Bu sabit ızgaranın örgü fazına etkisi ayrıca ölçülmedi. Üretim entegrasyonu için GUI ve rapor değişikliği bu deneye dahil edilmedi.

[Tüm sayısal sonuçlar](all_scores.csv) · [Görüntü bazında sonuçlar](all_cases.csv) · [Yöntem, süre ve tekrarlama ayrıntıları](README.md)

