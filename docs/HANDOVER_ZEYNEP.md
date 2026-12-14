# Zeynep'e teknik devir

14 Aralık 2026. Duhan **Improved için DualStrict** seçimini onayladı. MATLAB uygulaması, GUI ve final değerlendiricisi aynı çekirdeği çağırıyor. [Türkçe çalışma rehberi](DEV_CANDIDATES_TR.md) · [Dondurulan protokol](FINAL_PROTOCOL.md) · [Güncel kurulum](INSTALL.md)

Proje kontrollü endüstriyel AITEX görüntülerinde klasik yöntemlerle kusur konumu ve piksel alanı ölçer. Baseline, Gabor ve GLCM ders kapsamındaki akademik karşılaştırmalardır. Duhan'ın denetimi ve önceki ROI ile Pilot A [audit](../audit/DENETIM.md) altında, Zeynep'in Step 1–4 çalışmaları [13 Aralık devir kaydında](../CENG471_ID17_2026-12-13_HANDOVER.md), sonraki adaylar [dev14 deneylerinde](../experiments/dev14/README.md) bulunur. Eski DoG tabanlı Improved, `runDetection` içinde `improved_legacy` adıyla yeniden üretilebilir. Balanced ve Simple, [ortak deney çekirdeğinde](../experiments/dev14/detect14.m) korunuyor.

## Seçim ve doğrulanmış performans

Aynı 56 normal referans ve 91 development değerlendirme karesi kullanıldı. 63 kare kusurlu, 28 kare normal. Aşağıdaki sayılar seed 42 içindir.

| Yöntem | Mikro F1 | Gerçek kusura temas /63 | IoU ≥ 0,10 /63 | IoU ≥ 0,50 /63 | Normal alarm /28 | Alan MAE (px) |
|---|---:|---:|---:|---:|---:|---:|
| Eski Improved | 0,0844 | 20 | 12 | 2 | 4 | 2.010 |
| Pilot A | 0,2169 | 40 | 38 | 11 | 3 | 1.250 |
| Step 4 RMS | 0,1426 | 45 | 36 | 8 | 3 | 1.666 |
| **Improved (DualStrict)** | **0,6387** | **45** | **44** | **16** | **2** | **419** |
| Balanced | 0,6335 | 48 | 45 | 15 | 2 | 425 |
| Simple | 0,6451 | 44 | 42 | 13 | 3 | 395 |

Beş normal referans ayrımında DualStrict ortalama 2,2 alarm ve 16,8 yüksek IoU isabeti verdi. Balanced için bu değerler 3,0 ve 15,0, Simple için 3,4 ve 13,2. Seçimde normal alarm ile daha sıkı konum örtüşmesine ağırlık verildi. Balanced daha çok kusura temas ediyor. Simple seed 42’de biraz daha yüksek mikro F1 ve daha düşük alan hatası veriyor. [Sayısal kanıt ve vaka listeleri](../audit/dev14/README.md)

## Nasıl çalışıyor?

1. **Kumaş sınırı.** Step 4, yatay bantlardaki tutarlı düşük dokuyu dış kenardan arar. Sola eklenen kural, dokusuz şeridi ve parlaklık geçişini kullanır. Kırpılan GT yine FN sayılır.
2. **Yerel doku.** Sağlam örneklerin Fourier güç spektrumundaki örgü tepeleri Gaussian çentiklerle bastırılır. Fourier artığı ile 2/8 px DoG, normal eşiklerine bölünüp RMS ile birleştirilir. Normalleştirilmiş 3/12 px DoG ek yerel adaylar verir. Küçük veya zayıf bileşenler güven ve alan ölçütleriyle elenir. Ek güçlü kanıt aranmadan kabul edilen bileşen sınırı 50 px.
3. **Uzun izler.** Düşey yöndeki gecikmeli mutlak fark, örgünün tekrar aralığını tahmin eder. Düzenin bozulduğu uzun ve yataya yakın bölgeler komşu gecikmelerin desteği veya güçlü doğrusal eğilimle süzülür.
4. **Son maske ve alan.** İki dal mantıksal VEYA ile birleşir. Ortak piksel bir kez sayılır. Alan özgün karedeki ön plan piksel sayısı, oran tam karenin yüzdesidir. GT yalnız ölçümde kullanılır. [Matematik, MATLAB satırları ve savunma soruları](DEV_CANDIDATES_TR.md)

### Sınırlılıklar

18/63 kusurlu karede temas yok. 20 piksel altındaki on kusurun altısına temas edildi. Kırışıklıklarda IoU ≥ 0,10 sayısı 0/3. Yalnız 10/63 karede alan hatası ±%25 içinde. ROI 3.556 GT pikselini dışarıda bırakıyor. Beş büyük atkı kusuru GT piksellerinin %71,1'ini taşıyor. Bu beş kare çıkarıldığında DualStrict mikro F1 0,4650, Step 4 RMS 0,2482. Beş referans ayrımında aynı kusurlu dev kareleri kullanıldı. Kör sonuç hâlâ bekleniyor.

## Zeynep'in kalan işleri

1. Kendi yerel değişikliklerini koru. `git status`, `git switch main`, `git pull --ff-only origin main` ile devir sürümünü al. Dondurulan işlem kodu `df2f615` geçmişinden geliyor. `git log -1 main` güncel birleşimi gösterir.
2. [Kurulum](INSTALL.md) ve [yalnız dev veri düzeni](../audit/README.md) ile MATLAB'ı hazırla. `addpath('app'); app = fabricDefectApp();` ile dört yöntemi aç. `0102_010_03`, `0069_023_02` ve `0009_000_06` üzerinde başarı, kaçış ve normal alarmı canlı kontrol et. `Compare all` ortak karşılaştırmayı gösterir. Improved kendi ROI'sini kullanır.
3. Yalıtılmış test için `addpath('audit'); checkHandover(true)` çalıştırabilirsin. Gerekirse gerçek dev regresyonu için `addpath('tests'); testGuiDevCandidates` kullan. [91 karelik GUI doğrulama kaydı](../audit/dev14/gui_final_evaluation.csv) yeniden kalibrasyonda DualStrict arşivindeki TP, FP ve GT sayılarının korunduğunu gösteriyor.
4. Protokolü, 56 kalibrasyon kimliğini, 97 held-out kaydını, MATLAB sürümünü ve temiz Git durumunu gözden geçir. Görüntüleri açmadan dosya yerleşimini doğrula. Zeynep inceleyip onayladıktan sonra Duhan ile açık koşu onayını kaydedin. Ayarları aynı tutun.
5. Onaydan sonra [tek seferlik final protokolünü](FINAL_PROTOCOL.md) çalıştırıp `results/final/` içindeki commit, eşikler, per-image ve per-fabric sonuçlar, hata kayıtları ve görselleri saklayın. Bir hata olursa ikinci koşu başlatmadan önce kaydı ekipçe inceleyin.
6. Gerçek sayılar geldikten sonra [mevcut rapor PDF’inde](report/CENG471_ID17_report.pdf) ve [sunumda](presentation/CENG471_ID17_slides.pptx) bekleyen bölümleri doldurun. Dev ve held-out sayıları ayrı gösterin. Her iki ekip üyesi Fourier, DoG, periyot, ROI, alan ve hata örneklerini [çalışma rehberinden](DEV_CANDIDATES_TR.md) savunmaya hazırlansın.

Bu devirdeki onay **yöntem seçimi ve Git birleşimi** içindir. Held-out koşusu, ekip incelemesinden sonraki ayrı onayı bekliyor.
