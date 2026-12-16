# Zeynep'e teknik devir

## R08 resmî held-out sonuçları (16 Aralık 2026) — güncel durum

Algoritma geliştirme tamamlandı. **Held-out testi tekrar çalıştırılmayacak.** Aşağıdaki eski bölümler tarihseldir; oradaki görevlerden yalnız rapor, sunum ve demo kaldı.

- Dondurulan commit: `cfb523072ba88dbf793494bcd24bb422ae65566e`. MATLAB R2026b.
- 97 görüntü (41 kusurlu, 56 normal) × 4 yöntem = 388/388, 0 hata.
- Kalibrasyonda yalnız 56 development normali kullanıldı.
- **Onay kaydı:** Duhan sohbette ortak onayı ("onaylıyoruz") iletti. **Zeynep'in ayrı yazılı onayı depoda yoktur.**
- İlk başlatma kabuk tırnak hatası yüzünden değerlendiriciye girmeden durdu (0/388, veri okunmadı). İkinci başlatma tek gerçek koşudur.
- Sunum ve canlı demo 18 Aralık Cuma. Kod ve rapor teslimi 24 Aralık.

### Ana sonuçlar

| Yöntem | Doğruluk | Recall | Normal alarm /56 | GT teması /41 | IoU≥0,10 | IoU≥0,50 | Micro F1 | Macro F1 | Macro IoU | Alan MAE (px) | Süre (s) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Baseline | %86,60 | %73,17 | 2 | 27 | 12 | 3 | 0,056 | 0,194 | 0,135 | 7834 | 0,072 |
| Gabor | %67,01 | %46,34 | 10 | 10 | 2 | 0 | 0,097 | 0,039 | 0,023 | 9691 | 0,865 |
| GLCM | %71,13 | %46,34 | 6 | 9 | 5 | 0 | 0,085 | 0,045 | 0,028 | 8812 | 0,551 |
| Improved | %92,78 | %90,24 | 3 | 35 | 29 | 13 | 0,238 | 0,453 | 0,345 | 7349 | 0,562 |

Recall, görüntüde herhangi bir alarm çıkmasıdır; doğru yeri bulmak GT temasıdır.

Ek ölçüler (Baseline, Gabor, GLCM, Improved sırasıyla): IoU≥0,01: 27, 10, 7, 33. Medyan mutlak alan hatası: 456, 285, 274, 105 px. Ortalama işaretli alan hatası: −7254, −2713, −7582, −7282 px. ROI 405.889 GT pikselinin 1054'ünü dışladı (%99,74 korundu); 5 görüntü kısmen, hiçbiri tamamen dışlanmadı.

### Sunumda belirtilecek sınırlılıklar

- Piksel örtüşmesi ve alan ölçümü development'a göre belirgin düştü. Improved micro F1 0,640 → 0,238, alan MAE 415 → 7349 px.
- `0080_036_01` kusur piksellerinin yaklaşık %58'ini tutar. Bu görüntü hariç duyarlılık satırında Improved micro F1 0,455, MAE 2559 px. Resmî sonuç tam kümedir.
- Development %69, test %42 kusurlu; doğruluk ve precision doğrudan karşılaştırılmamalı. Ayarlar development verisinde seçildi.
- Kumaş tipi önceden bilinmeli. Kumaş 05'te kusurlu test örneği yok; bazı kusur kodlarında 1–2 örnek var.

### Sunum örnekleri

Görseller veri kümesi pikseli içerdiği için GitHub'a yüklenmedi. Duhan'ın bilgisayarında `results/final/test_20261216_164347/examples/` altındadır (yedek: `C:\School_Project\CENG471_R08_backup_20261216\final\`). Renkler: yeşil doğru, kırmızı yanlış pozitif, mavi kaçan.

| Durum | Görüntü | Dosya |
|---|---|---|
| Küçük kusur, başarılı (IoU 0,81) | 0098_019_02 | `improved_best_1_0098_019_02.png` |
| Küçük kusur, başarılı (IoU 0,80) | 0047_019_04 | `improved_best_2_0047_019_04.png` |
| Küçük kusur, başarılı (IoU 0,71) | 0029_019_02 | `improved_best_3_0029_019_02.png` |
| Kaçan kusur | 0018_010_03 | `improved_worst_1_0018_010_03.png` |
| Kaçan kusur | 0060_022_06 | `improved_worst_2_0060_022_06.png` |
| Yanlış yerde alarm | 0063_022_00 | `improved_worst_3_0063_022_00.png` |
| Yanlış alarm, iki uzun çizgi (27.712 px) | 0012_000_02 | `improved_normal_1_0012_000_02.png` |
| Büyük kusur, kısmi (IoU 0,39) | 0103_010_03 | kayıtlı Improved görseli yok |
| Çok eksik alan (IoU 0,009) | 0080_036_01 | Improved görseli yok; `gabor_best_3_0080_036_01.png` yalnız Gabor'u gösterir |

### Kanıt dosyaları

[Dondurma kaydı](../results/final/freeze_record.md) · [summary](../results/final/test_20261216_164347/summary.csv) · [görüntü bazında](../results/final/test_20261216_164347/per_image.csv) · [kumaş](../results/final/test_20261216_164347/summary_by_fabric.csv) · [kusur kodu](../results/final/test_20261216_164347/posthoc_by_code.csv) · [boyut](../results/final/test_20261216_164347/posthoc_by_size.csv) · [eşikler](../results/final/test_20261216_164347/references_thresholds.csv) · [protokol ve kalibrasyon kimlikleri](../results/final/test_20261216_164347/protocol.txt)

Boyut sınırları (<1000, 1000–4999, ≥5000 px) koşudan sonra raporlama için seçildi. `test_20261216_164347/` klasörü depoda olduğu için değerlendirici yeni bir test koşusunu reddeder.

## 16 Aralık entegrasyon ve teslim devri

Sunum ve canlı demo 18 Aralık Cuma. Kod ve rapor teslimi gelecek hafta. Mevcut üretimde Improved DualStrict'tir. Aşağıdaki adaylar development deneyi olarak hazırlanmıştır ve entegrasyonları henüz yapılmamıştır.

- [Codex bağımsız denetimi](../audit/independent16/DENETIM_TR.md) ve [Claude bağımsız denetimi](../audit/indep16/DENETIM_RAPORU_TR.md).
- [marginAB deneyleri ve sonuçları](../audit/target16_codex/SONUCLAR.md).
- [Dört yöntemin karşılaştırması ve entegrasyon önerileri](../audit/fair16_codex/SONUCLAR.md), [çalıştırma ayrıntıları](../audit/fair16_codex/README.md), [toplu sonuçlar](../audit/fair16_codex/all_scores.csv) ve [görüntü bazında sonuçlar](../audit/fair16_codex/all_cases.csv).

### Kalan görevler

1. Kalibre edilmiş Baseline yöntemini entegre et.
2. Kalibre edilmiş Gabor yöntemini entegre et.
3. 12×12 pencereli yeni GLCM yöntemini entegre et.
4. Improved + marginAB yöntemini entegre et.
5. Entegrasyon testlerini ve development sonuç doğrulamasını yap. Aynı görüntü ve referans ayrımını kullan, piksel ve görüntü ölçütlerini ayrı değerlendir.
6. Ekiple nihai konfigürasyonu belirleyip dondur.
7. Zeynep ve Duhan'ın ortak açık onayından sonra held-out testini gerçekleştir. Entegre sürümün protokolünü ve değerlendirici uyumluluğunu önce kontrol et.
8. 18 Aralık sunumunu ve canlı demoyu hazırla.
9. Raporu doğrulanan nihai sonuçlara göre güncelle. Development ve held-out sonuçlarını ayrı göster.

Öneriler development verilerinden seçildi. Gabor ve GLCM'nin alan doğruluğu sınırlı. Özellikle normal alarm, anlamlı örtüşme ve alan hatasını birlikte değerlendir. Orijinal veri görsellerinin dağıtım izni doğrulanmadığından veri kümesini resmî kaynaktan temin et. Aşağıdaki 14 Aralık metni tarihsel bağlamdır.

MAT dosyaları, ara önbellekler, günlükler ve veri kümesinden üretilen görseller devre dahil edilmedi. Deneylerde kullanılan referans dosyalarını, yerel development verileri kurulduktan sonra `audit/independent16` klasöründe `cal16` çalıştırarak yeniden oluştur. Görsel atlas ve vaka raporlarındaki görüntüler, yerel verilerle ilgili betikler çalıştırıldığında yeniden üretilir. Held-out görüntülerini bu hazırlıkta kullanma.

## 14 Aralık tarihsel kayıt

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

## 14 Aralık'ta kaydedilen işler

1. Kendi yerel değişikliklerini koru. `git status`, `git switch main`, `git pull --ff-only origin main` ile devir sürümünü al. Dondurulan işlem kodu `df2f615` geçmişinden geliyor. `git log -1 main` güncel birleşimi gösterir.
2. [Kurulum](INSTALL.md) ve [yalnız dev veri düzeni](../audit/README.md) ile MATLAB'ı hazırla. `addpath('app'); app = fabricDefectApp();` ile dört yöntemi aç. `0102_010_03`, `0069_023_02` ve `0009_000_06` üzerinde başarı, kaçış ve normal alarmı canlı kontrol et. `Compare all` ortak karşılaştırmayı gösterir. Improved kendi ROI'sini kullanır.
3. Yalıtılmış test için `addpath('audit'); checkHandover(true)` çalıştırabilirsin. Gerekirse gerçek dev regresyonu için `addpath('tests'); testGuiDevCandidates` kullan. [91 karelik GUI doğrulama kaydı](../audit/dev14/gui_final_evaluation.csv) yeniden kalibrasyonda DualStrict arşivindeki TP, FP ve GT sayılarının korunduğunu gösteriyor.
4. Protokolü, 56 kalibrasyon kimliğini, 97 held-out kaydını, MATLAB sürümünü ve temiz Git durumunu gözden geçir. Görüntüleri açmadan dosya yerleşimini doğrula. Zeynep inceleyip onayladıktan sonra Duhan ile açık koşu onayını kaydedin. Ayarları aynı tutun.
5. Onaydan sonra [tek seferlik final protokolünü](FINAL_PROTOCOL.md) çalıştırıp `results/final/` içindeki commit, eşikler, per-image ve per-fabric sonuçlar, hata kayıtları ve görselleri saklayın. Bir hata olursa ikinci koşu başlatmadan önce kaydı ekipçe inceleyin.
6. Gerçek sayılar geldikten sonra [mevcut rapor PDF’inde](report/CENG471_ID17_report.pdf) ve [sunumda](presentation/CENG471_ID17_slides.pptx) bekleyen bölümleri doldurun. Dev ve held-out sayıları ayrı gösterin. Her iki ekip üyesi Fourier, DoG, periyot, ROI, alan ve hata örneklerini [çalışma rehberinden](DEV_CANDIDATES_TR.md) savunmaya hazırlansın.

Bu devirdeki onay **yöntem seçimi ve Git birleşimi** içindir. Held-out koşusu, ekip incelemesinden sonraki ayrı onayı bekliyor.
