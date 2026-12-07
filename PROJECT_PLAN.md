# CENG471 | ID17 — Proje planı ve ekip devir belgesi

**Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques**  
Zeynep Gerçekdoğan ve Duhan Demir · 7 Aralık 2026, gün sonu · Revizyon 4  
**Teslim: 17 Aralık 2026 | Ekip içi hedef: 16 Aralık**

Bu belge V3'ün yerine geçer. Repo kökünde `PROJECT_PLAN.md` olarak saklanır. Duhan ve kodlama ajanları için güncel başlangıç bağlamıdır. Önce gerçek repo/branch durumunu kontrol edin; bu plan tek başına bir commit veya test kanıtı değildir.

## 1. İlerleme ve gün sonu özeti

**Hedef:** MATLAB ile klasik görüntü işleme; kumaş kusur maskesi, konum ve alan analizi, baseline/Gabor/GLCM karşılaştırması. Öncelik çalışan ve açıklanabilir proje; GUI, hibrit ve otomatik kusur türü sınıflandırması kapsam dışı.

| Paket | Gerçekleşen iş | Durum |
|---|---|---|
| GitHub | Repo, davet, Zeynep klonu ve kişisel branch'ler. | Uzak dal, commit/push/merge ve Duhan erişimi teyit edilmeli. |
| P01 (6 Aralık) | Altyapı, config, README, ignore, notlar. | Hazır. |
| P02 / R / FINAL (6 Aralık) | Veri denetimi, maskeler, dışlamalar, 244 satır, 147/97 ayrımı. | Zeynep'te hazır; Duhan bağımsız doğrulaması bekliyor. |
| P03 (6 Aralık) | Ön işleme, baseline, morfoloji ve manuel demo. | İşlevsel olarak hazır; performans sınırlı. |
| P06 (7 Aralık) | Alan, kutu, piksel metrikleri; otomatik ve manuel test. | İşlevsel olarak hazır. |
| P04 (7 Aralık) | 12 Gabor kanalı, 84 normal dev ile kalibrasyon, test ve manuel demo. | İlk sürüm hazır; tespit performansı düşük. |
| P04-R (7 Aralık) | ROI, kalibrasyon, skor/parametre deneyleri ve regresyon. | İsteğe bağlı revize sürüm hazır; nihai seçim yapılmadı. |
| P05 / P07 | GLCM ve ana uygulama. | Duhan; güncel repo durumu bilinmiyor. |
| P08 / P09 | Nihai deneyler, rapor, sunum, teknik rehber. | Bekliyor. |

**Kanıt sınırı:** V3'te P02 kaynakları, CSV'ler ve QC görselleri incelendi. P06/P04/P04-R için bu belge Zeynep'in aktardığı Codex raporları, terminal sonuçları ve P04 manuel görsellerine dayanıyor. Yeni kaynak kodları ve P04-R deney CSV'leri bağımsız olarak incelenmedi, burada MATLAB çalıştırılmadı. Duhan'ın gerçek ilerlemesi ve Git durumu teyit edilmeli. Tespit performansı işlevsel test başarısından farklıdır.

### Bugünkü commit kontrolü

| Paket | Önerilen commit mesajı |
|---|---|
| P06 | `Implement P06 defect area analysis and pixel metrics` |
| P04 | `Implement P04 Gabor detection and fabric-specific calibration` |
| P04-R | `Revise Gabor scoring and validate fabric ROI on development data` |
| V4 | `Update project plan and team handover after Gabor revision` |

Önce GitHub Desktop Changes ekranında yalnız ilgili kod ve belgeleri kontrol et. Daha önce atılmış commitleri tekrar atma. P04-R commit öncesi beş test grubunu tekrar çalıştırmak isteğe bağlı son yerel kontroldür; raporda geçtikleri bildirildi. Ham ve binary PNG, MAT, sonuç CSV/figür, ZIP ve geçici demolar commit edilmez. Manifest ve exclusions CSV ise takip edilir. V4 MD'yi repo kökünde PROJECT_PLAN.md olarak kaydet, commit ve Push origin yap. Duhan ile PR/merge'i koordine et.


## 2. Duhan'ın ilk yapacağı işler — GitHub Desktop

1. GitHub davetini kabul et; private repo sayfasını açabildiğini doğrula. Repo adı `CENG471-Fabric-Defect-Detection`.
2. GitHub Desktop → File → Clone repository üzerinden repo'yu kendi bilgisayarına klonla (zaten klonluysa tekrar etme). Current Repository ve Current Branch'i kontrol et.
3. Zeynep, kendi `zeynep` dalındaki P06, P04, P04-R ve V4 dahil güncel değişiklikleri gözden geçirip gerekiyorsa commit ve Push origin yapar. Son commitleri ve `.gitignore` kurallarını kontrol eder; ham PNG, ZIP, binary maske ve geçici çıktı commit edilmez.
4. Ortak başlangıç için Zeynep `zeynep → main` Pull Request açar. Duhan inceleyip uygun bulursa merge edilir. İkinizin kişisel dalları silinmez. Bu adımın yapıldığı varsayılmamalı; GitHub'da teyit edin.
5. Duhan GitHub Desktop'ta Fetch origin yapar; `main` dalına geçip Pull origin ile günceller. `duhan` dalını seçer, Branch → Merge into current branch → `main` ile ortak kodu alır. `duhan` dalı yoksa güncel `main` üzerinden oluşturup Publish branch yapar; zaten varsa ikinci dal açmaz. Zeynep de kendi dalını güncel `main` ile eşitler.
6. Çalışma klasöründe README, PROJECT_PLAN, `config/defaultConfig.m`, `experiments/prepareDataset.m`, `dataset/manifest.csv`, `dataset/exclusions.csv`, P03, P06, P04, P04-R kaynakları ve testlerin bulunduğunu doğrula. Eksikse yeni kod yazmadan önce dal/commit sorununu çöz.

**Normal geliştirme döngüsü:** Kendi dalında çalış → Changes ekranından diff'i kontrol et → MATLAB testini çalıştır → ilgili notları güncelle → anlamlı commit → Push origin → PR → diğer üye incelemesi → main'e merge → iki kişisel dalı güncelle. Ortak dosyaları aynı anda düzenlemeyin. Çakışmada diğerinin kodunu silmeyin, beraber çözün. Ajan otomatik commit, push, merge veya branch değiştirmesin.

### MATLAB ortam kontrolü

MATLAB Current Folder olarak repo kökünü aç. Command Window'da:

```matlab
version
ver
license('test','image_toolbox')
addpath('config');
addpath('src');
addpath('experiments');
addpath('tests');
cfg = defaultConfig();
disp(cfg)
```

Zeynep'te MATLAB R2026b Update 1 / Windows 10 ve Image Processing Toolbox çalışıyor. Duhan kendi sürümünü ve lisansını kontrol etsin; `1` lisans kontrolünün olumlu sonucudur, gerçek fonksiyon testleri de yapılmalıdır. Sürüm farkında ortak desteklenen MATLAB fonksiyonları kullanılmalıdır. Repo içinde kişisel mutlak dosya yolu kullanılmaz.

## 3. Duhan'ın veri kurulumu ve bağımsız doğrulama

**ÖNEMLİ: Ham veri seti Zeynep ve Duhan'ın ortak Drive'ında bulunuyor.** Zeynep hatırlatmasa da Duhan aynı arşivleri oradan alabilir. Ortak Drive bağlantısı/klasör adı bu sohbette verilmedi; ekip kendi ortak klasörünü kullanmalı. Alternatif kaynak: https://www.aitex.es/afid/ . AITEX ham veri lisansı doğrulanmadığı için herkese açık paylaşım yapmayın ve kullanım/ekip içi dağıtım iznini teyit edin.

GitHub Desktop → Repository → Show in Explorer. ZIP'leri repo dışında açın ve PNG'leri aşağıdaki klasörlere doğrudan koyun. Ek arşiv alt klasörü kalmasın, dosya adlarını değiştirmeyin. Klasör yoksa oluşturun.

| Arşiv / kaynak | Repo içindeki hedef | Beklenen ham adet |
|---|---|---:|
| `defect_images.zip` | `dataset/defective/` | 106 |
| `nodefect_images.zip` | `dataset/non_defective/` | 141 |
| `mask_images.zip` | `dataset/ground_truth/` | 107 |
| MATLAB ile yerel üretim | `dataset/ground_truth_binary/` | 104 |

Örneğin `dataset/defective/0030_019_02.png` doğrudur; `dataset/defective/Defect_images/0030_019_02.png` yanlıştır. Ham ve üretilen PNG'ler Git dışında kalır. `manifest.csv` ve `exclusions.csv` Git'ten gelir; kendi başınıza yeni split oluşturmayın.

### Sırayla çalıştırılacak komutlar

```matlab
addpath('config'); addpath('src');
addpath('experiments'); addpath('tests');
prepareDataset();             % Audit; preview + exclusions
testDatasetPreparation();    % Synthetic data tests
% Review the nine previews and record actual approval first.
manifest = prepareDataset('approved');
head(manifest)
height(manifest)
groupcounts(manifest,'split')
groupsummary(manifest,{'fabric_type','is_defective','split'})
testDetection();
testMetrics();
testGabor();
testFabricROI();
```

Audit modunun boş tablo döndürmesi normaldir. `results/figures/afid_annotation_qc/` içindeki dokuz görseli ve `mask_audit.csv` dosyasını incele. Orijinal anotasyon, aday maske, alpha (varsa), histogram ve overlay tutarlı mı? Özellikle 0044, 0097 (çoklu), 0081 (alpha), 0080 (geniş kusur) ve 0094 (farklı boyut). Emin değilsen onay komutunu çalıştırma; Zeynep'le görüş. İnceleme yalnız anotasyon kalitesi içindir, test parametresi seçimi değildir.

Onay sonrası **244 satır, 104 binary maske, 147 dev, 97 test** beklenir. Mevcut manifest aynıysa kod onu korur; farklıysa hata verir. İki bilgisayarda CSV'leri ve binary maskelerin özetlerini karşılaştırın. PowerShell'de repo kökünden:

```powershell
Get-FileHash dataset/manifest.csv,dataset/exclusions.csv
Get-ChildItem dataset/ground_truth_binary/*.png |
 Sort-Object Name | ForEach-Object {
 "{0} {1}" -f $_.Name,(Get-FileHash $_.FullName).Hash
 }
```

Satır sonu veya PNG kodlaması sürüme göre farklıysa CSV içeriğini ve çözümlenen logical piksel dizilerini de karşılaştırın; farkı sessizce kabul etmeyin. `testDetection()` için beklenen üç mesaj: `Preprocessing checks passed.`, `Baseline checks passed.`, `Morphology checks passed.`. Duhan gerçek sonuçları, onayını, tarih ve commit kimliğini `docs/duhan_notes.md` içine kaydetsin. Sorun çıkarsa aşama atlanmaz; hata çıktısı ekiple paylaşılır.

Duhan P06/P04/P04-R testlerinin de gerçekten geçtiğini not etsin. `testGabor()` içindeki küçük fixture (2 ve 1 görüntü) gerçek AFID referans sayısı değildir. Kendi ortamında gerçek referansları nasıl oluşturacağı bölüm 7'de açıklanır. Daha önce kurulum yaptıysa yalnız eksik kontrolleri tamamlasın.


## 4. P02 teknik kararları ve sabit veri seti

Resmî AITEX açıklaması 245 görüntü bildiriyor; indirilen yerel kopyada 247 kumaş görüntüsü ve 107 maske bulundu. İlk doğrulama sadece saf siyah/beyaz beklediği için 104 sorun raporladı. P02-R ile aşağıdaki politika uygulanarak ham veriler korunmuştur.

| Karar | Uygulama |
|---|---|
| Gri maskeler | 94 maskede ara gri değer, 61 boş olmayan maskede tam beyaz piksel yok. Sıfır arka plan ve pozitif anotasyon gözlemine dayanarak `gray > 0` kullanıldı; bu resmî dönüşüm standardı değil, belgelenmiş yerel yorum. |
| Alpha | 12 maskede kısmi saydamlık, sıfır alpha yok. Bu kopyada alpha aday pikselleri değiştirmedi. Tam saydam arka plan doğrulanırsa görünür pozitif gri kuralı kullanılır; belirsizlikte kod hata verir. |
| Çoklu maske | `0044_019_04` (42 + 40 = 82 piksel) ve `0097_030_03` (33 + 53 = 86 piksel) için numaralı maskeler logical OR ile birleştirildi. |
| Farklı boyut | `0094_027_05` görüntü/maskesi 3796 × 256 olarak kaldı; diğerleri 4096 × 256. |
| Hariç tutulan 3 dosya | `0100_025_08`: eksik maske, normal referans yok. `0106_010_03`: boş siyah anotasyon. `0018_00_01`: standart dışı ad ve doğrulanmamış etiket. Ham dosyalar silinmedi. |

**Manifest sözleşmesi:** `image_id,image_path,mask_path,fabric_type,is_defective,split`. Bağıl yollar, kumaş kodları metin (00–06), kusur etiketi CSV'de 0/1, split `dev` veya `test`. Normal örnekte boş mask_path; değerlendirmede görüntü boyutunda `false` maske. Kusurluda `ground_truth_binary/` yolu. Hariç tutulanlar `exclusions.csv` dosyasında gerekçeleriyle bulunur.

| Kumaş | Dev normal | Dev kusurlu | Test normal | Test kusurlu |
|---|---:|---:|---:|---:|
| 00 | 12 | 4 | 8 | 3 |
| 01 | 12 | 7 | 8 | 5 |
| 02 | 12 | 23 | 8 | 15 |
| 03 | 12 | 18 | 8 | 12 |
| 04 | 12 | 6 | 8 | 4 |
| 05 | 12 | 1 | 8 | 0 |
| 06 | 12 | 4 | 8 | 2 |
| **Toplam** | **84** | **63** | **56** | **41** |

**Sabit ayrım:** 244 görüntü; 147 dev (%60,25), 97 test (%39,75). Seed 42, Twister, kumaş ve kusur etiketi bazında ayrım; tam kopyalar aynı grupta tutulur. Her kumaş için 12 normal dev referansı mevcut. `05` için kusurlu test örneği yok; bu türde kusurlu test başarısı genellenemez. Kaynak rulo kimliği yok; aynı rulodan ilişkili görüntülerin ayrımı garanti edilemez. Test görüntüleri ve maskeleri parametre ayarlamada kullanılmaz.

P02-FINAL'da 354 ham dosya, 104 binary PNG ve iki CSV'nin SHA-256 özetleri ve değişiklik zamanlarının korunduğu; 104 maskenin piksel eşleşmesinin ve sentetik testin geçtiği bildirildi. Zeynep'in onaylı üretimi tamam; Duhan'ın bağımsız onayı bekliyor. Maske yorumu test başarısına göre değiştirilmez.

## 5. P03 — İlk çalışan yöntem ve dikkat edilecek noktalar

**Oluşturulan modüller:** `src/preprocessImage.m`, `src/detectBaseline.m`, `src/postprocessMask.m`, `tests/testDetection.m`. README, Zeynep notları, katkılar ve kaynaklar güncellendi. Sentetik testler ve `checkcode` dört dosyada başarılı olarak bildirildi.

| Aşama | Gerçekleştirilen işlem |
|---|---|
| Ön işleme | Gri/RGB → [0,1] double; isteğe bağlı Gaussian sigma 0,8 px ve kenar tekrarı. Boyut korunur. |
| Baseline | 31 × 31 yerel ortalama B; skor S = abs(I − B); ham maske S > 0,08. Açık ve koyu sapmaları yakalar. |
| Son işlem | Disk açma r=1, kapama r=2, 8-bağlantılı minimum alan=20 px. Her adım bağımsız kapatılabilir. |

Codex'in yalnız `dev` görüntülerinde yaptığı ilk deneme (sayılar tahmin edilen piksel adetleridir; başarı metriği değildir):

| Görüntü | Etiket | Ham | Temizlenmiş |
|---|---|---:|---:|
| 0025_019_02 | Kusurlu; GT 9 px | 141.746 | 16.650 |
| 0073_010_03 | Kusurlu | 255.534 | 14.928 |
| 0001_000_02 | Normal | 43.058 | 7.749 |
| 0001_000_03 | Normal | 243.368 | 12.437 |

`results/figures/p03_baseline/` altında beş gerçek kontrol figürü raporlandı. Zeynep ayrıca geçici `demoP03.m` ile altı paneli manuel görüntüledi: Original, Preprocessed, Residual Score, Raw Defect Mask, Cleaned Defect Mask, Ground Truth. Görüntünün solundaki beyaz alan/kumaş geçişi yanlış işaretlendi, sağdaki gerçek kusur temiz maskede görünmüyor. Bu işlevsel testin başarısıdır, tespit doğruluğunun başarısı değildir.

**Sonraki geliştirme uyarıları:** 17 kaynak anotasyon 20 pikselden küçük, en küçüğü 9 px, en büyüğü 233.499 px. Açma, minimum alan ve Gaussian ince/küçük kusurları silebilir. Geliştirme kümesinde temizleme kapalı/açık ve eşik-pencere seçenekleri değerlendirilecek. Kumaş dışı alan/ROI için önce `dev` üzerinde ortak, anotasyondan bağımsız yöntem araştırılacak; tüm yöntemlere ve metriklere aynı adil kural uygulanmadıkça kırpma yapılmayacak. Başlangıç config'i şimdilik değişmedi; son test üzerinde ayar yapılmaz. P06 ile piksel metrikleri artık ölçülüyor; P08 nihai karşılaştırması henüz yapılmadı. ROI prototipi P04-R kapsamında geliştirilmiştir; diğer yöntemlere uygulanması ortak karardır.

## 6. 7 Aralık — P06, P04 ve P04-R teknik kaydı

### P06 — Alan ve piksel metrikleri

Yeni dosyalar: `src/analyzeDefects.m` (13 satır), `src/evaluateMetrics.m` (35 satır), `tests/testMetrics.m` (103 satır). `bwconncomp(mask,8)` köşeden temas edenleri de bir bileşen kabul eder; `regionprops` Area ve BoundingBox [x,y,width,height] verir, kutu kenarları yarım piksel koordinatındadır. Alan = nnz(mask) piksel²; yüzde = 100 × alan / numel(mask). Bileşen sayısı fiziksel kusur sayısı garantisi değildir. Fiziksel ölçek yok, cm² raporlanmaz.

TP=nnz(pred & gt), FP=nnz(pred & ~gt), FN=nnz(~pred & gt), TN=nnz(~pred & ~gt). Precision=TP/(TP+FP), Recall=TP/(TP+FN), F1=2TP/(2TP+FP+FN), IoU=TP/(TP+FP+FN). Payda sıfırsa NaN; iki maske boşsa dört metrik NaN; yalnız biri boşsa F1/IoU 0. Girişler eş boyutlu, boş olmayan 2B logical; dönüşüm, kırpma, morfoloji yok. Piksel doğruluğu küçük kusurlarda yanıltıcıdır.

Manuel 4×4 testte sonuç: count=1, totalAreaPx=3, areaPercent=18,75, BoundingBox=[0.5 0.5 2 2], TP/FP/FN/TN=2/1/1/12, precision/recall/F1=2/3, IoU=0,5. `testMetrics` ve P03 regresyonu geçti; üç dosya checkcode temiz, dört dev örneği tekrarında aynı CSV bildirildi.

| Baseline dev örneği | GT piksel | Ham TP / FP | Temiz TP / FP |
|---|---:|---:|---:|
| 0025_019_02 | 9 | 9 / 141737 | 9 / 16641 |
| 0073_010_03 | 4796 | 1242 / 254292 | 33 / 14895 |
| 0001_000_02 | 0 | 0 / 43058 | 0 / 7749 |
| 0001_000_03 | 0 | 0 / 243368 | 0 / 12437 |

Temizlik her zaman yararlı değil: 0073'te TP 1242'den 33'e düştü. Sonuçlar `results/metrics/p06_dev_smoke.csv` (yerel); dört görüntü genel performansı temsil etmez.

### P04 — İlk Gabor sürümü

`extractGaborFeatures.m`, `detectGabor.m`, `experiments/calibrateGabor.m`, `tests/testGabor.m` oluşturuldu. `gabor` ve `imgaborfilt` ile 12 magnitude kanalı: her 0°,45°,90°,135° yönü için 4,8,16 px dalga boyu (yön yoğunluk değişimine aittir). Normal dev görüntülerden kumaşa özgü kanal ortalaması μ ve popülasyon std σ. Z=abs(F−μ)/max(σ,1e-6); score=sqrt(sum(Z²)/K); eşik >3. Morfoloji dışarıda, tek kez. İlk config Gaussian sigma 0,8; morfoloji açma 1, kapama 2, min alan 20.

84 normal dev (7×12) kullanıldı; kumaş/kanal başına 12.582.912 piksel. Kalibrasyon 78,356 ve 76,923 sn, değerler aynı bildirildi. Mean aralığı 0,090299–6,794206; std 0,050472–5,730408; tabana düşen kanal yok. `gaborReference.mat` yerel, Git dışında. TestGabor ve P06/P03 regresyonu geçti. Dört dev örneğinde iki kusurlu görüntüde TP=0; normal örneklerin kalibrasyona da dahil olduğu için bağımsız genelleme kanıtı yok.

| 0002_002_00 manuel deneme | TP | FP | FN | F1 | IoU |
|---|---:|---:|---:|---:|---:|
| Baseline ham | 130 | 10331 | 1078 | 0,0223 | 0,0113 |
| Baseline temiz | 0 | 5868 | 1208 | 0 | 0 |
| Gabor ham | 0 | 3008 | 1208 | 0 | 0 |
| Gabor temiz | 0 | 3002 | 1208 | 0 | 0 |

Sol kumaş/arka plan sınırı yanlış tespit, sağdaki ince kusur kaçırılıyor. Gabor ham maskede de kaçırdığı için sorun yalnız morfoloji değil. İlk referansın normal istatistikleri arka planı da içeriyor. Bu bulgular P04-R'nin gerekçesi.

### P04-R — Gabor revizyonu ve geliştirme deneyi

Yeni: `src/detectFabricROI.m`, `src/gaborAnomalyScore.m`, `experiments/splitGaborDevelopment.m`, `experiments/optimizeGabor.m`, `tests/testFabricROI.m`. Güncellenen: `defaultConfig.m`, `detectGabor.m`, `calibrateGabor.m`, `testGabor.m`, README, Zeynep notları ve katkılar. İlk sürüm korunmuş; revize isteğe bağlı. `optimizeGabor.m` 457 satır; teslim öncesi okunabilirlik/kod incelemesi yapılmalı, sırf uzun diye çalışan işlevler silinmemeli.

Her kumaş için 8 normal dev kalibrasyon ve 4 ayrı normal dev doğrulama: toplam 56 kalibrasyon + 28 normal doğrulama; 63 kusurlu dev ile değerlendirme 91 görüntü. Orijinal/revize aynı değerlendirme kümesinde karşılaştırıldı. Makro F1/IoU 63 kusurlu görüntüyü, mikro metrik 91 görüntünün tüm piksellerini kapsıyor. Parametre seçimi bu veride yapıldığı için bağımsız test değildir. Held-out 97 görüntü açılmadığı bildirildi.

| Temiz Gabor | İlk | Revize |
|---|---:|---:|
| Mikro precision | 0,00298 | 0,19764 |
| Mikro recall | 0,19297 | 0,08527 |
| Mikro F1 | 0,00587 | 0,11914 |
| Mikro IoU | 0,00294 | 0,06334 |
| Makro F1 | 0,00725 | 0,05307 |
| Makro IoU | 0,00389 | 0,03727 |
| Normal FP oranı (%) | 0,49639 | 0,00957 |
| Ort. süre (sn) | 1,004 | 0,960 |
| TP>0 olan kusurlu görüntü | 18/63 | 6/63 |

**Yorum:** Mikro F1 yaklaşık 20,3 kat, normal FP oranı yaklaşık %98,1 azaldı; recall ve örnek kapsaması düştü. Revize TP>0 olan altı görüntü yalnız kumaş 02. TP>0 sadece herhangi bir piksel örtüşmesi, tam kusur tespiti değildir. `0014_006_02` IoU 0,00489 → 0,50337; 0002, 0025, 0073 iki modda da kaçırıldı. Nihai Gabor seçimi açık, iki sürüm korunur.

- ROI: `mean`, `std`, `find` ile kenara bağlı uzun ve neredeyse sabit sütun şeritleri, komşu dokunun kontrastı yetersizse koru. 91 görüntünün 54'ünde alan ayırdı, 83.711 anotasyon pikselinin tamamı korundu. Kenar tepkisi kumaş içine taşabiliyor; üç örnekte kenar uzatma işe yaramadı. Bu sonuç gelecekteki her görüntünün kusurunun korunacağını garanti etmez.
- Referans: tam görüntüde 8.388.608 piksel/kumaş/kanal; ROI ile 6.027.008–8.388.608. Mean en çok %28,4, std %64,2 değişti. Kalibrasyon süreleri 62,0 ve 59,4 sn.
- Skor: aynı Z değerlerinin RMS, max ve aritmetik ortalaması karşılaştırıldı. Sekiz eşik taramasında en iyi ham makro F1 sırasıyla 0,01812 / 0,01149 / 0,05245, her biri eşik 5 seçti (taranan üst sınır; global optimum değildir).
- Gaussian kapalı küçük iyileşme; seçilen ayarda orijinal morfoloji en iyi makro F1. Temizleme 3009 FP ve 43 TP kaldırdı. [2 4 8] filtre bankası daha hızlı ama en iyi makro F1 0,03911.
- Beş test grubu geçti; dokuz yeni/değişen MATLAB dosyası checkcode temiz. İlk ham/temiz sonuçları 91 görüntünün tamamında değişiklik öncesi arşivle eşleşti. Kaydedilen revize config ve referans iki örnekte yeniden üretildi. Manifest, exclusions ve özgün MAT korundu (Codex raporu).

## 7. Gabor entegrasyonu ve Duhan'a teknik devir

### İki ayrı çalıştırma modu

| Ayar | İlk mod | Revize aday |
|---|---|---|
| ROI | Kapalı | Açık |
| Skor | RMS | Aritmetik ortalama |
| Eşik | 3 | 5 |
| Gaussian | Açık, sigma 0,8 | Kapalı |
| Dalga boyu | [4 8 16] | [4 8 16] |
| Yönler | [0 45 90 135] | [0 45 90 135] |
| Morfoloji rOpen/rClose/minArea | 1 / 2 / 20 | 1 / 2 / 20 |

Ortak config'in ilk davranışı korunur. Revize Gabor ayarlarını global olarak baseline/GLCM'e uygulamayın. Eklenen iki config alanının tam adları ve değerleri gerçek `defaultConfig.m`/README'den okunmalı (bu raporda alan isimleri doğrulanmadı).

`gaborReference(i).fabricType` metin (00–06); `.gabor` altında `mean`, `std`, `wavelengthsPx`, `orientationsDeg`, `filterPairs`, `referenceImageIds`, `referenceImageCount`, `pixelCount`, `preprocessing` ve revizyonda varsa uyumluluk bilgisi. Tam yeni alan adlarını kaynak koddan doğrula. Seçilen kumaşın struct elemanını ref olarak geçir. Referans ile config aynı ön işleme, özellik ve ROI kalibrasyon politikasına ait olmalı.

Revize dosya: `results/calibration/gaborReference_revised.mat`. İçindeki `selectedCfg` ve `gaborReference` birlikte yüklenmeli. İlk `gaborReference.mat` ile karıştırma. MAT dosyaları yerel; `optimizeGabor()` ve README komutlarıyla üretilebilir. Kaydedilmiş revize referansın 8 mi 12 mi normal dev kullandığını `referenceImageIds`/`referenceImageCount` üzerinden doğrula; geliştirme içi karşılaştırma referansı ile nihai test için yeniden kalibre edilen referansı ayır. İlk ve revize final karşılaştırma aynı normal kalibrasyon protokolüne dayanmalı.

```matlab
addpath('config','src','experiments','tests');
testFabricROI(); testGabor(); testMetrics();
testDetection(); testDatasetPreparation();
% Original reference if absent:
gaborReference = calibrateGabor(defaultConfig());
% Reproduce revised experiment and MAT if needed:
summary = optimizeGabor();
```

`optimizeGabor` geniş geliştirme deneyini tekrar çalıştırır; her testte çalıştırmak gerekmez. README'deki güncel komutları ve üretilen dosya varlığını önce kontrol edin.

Örnek revize entegrasyon (repo kökü, raw görüntü ve fabricType çağıran tarafından sağlanır):

```matlab
s = load('results/calibration/gaborReference_revised.mat');
cfg = s.selectedCfg;
refs = s.gaborReference;
j = find(string({refs.fabricType}) == string(fabricType), 1);
assert(~isempty(j),'Missing fabric reference.');
I = preprocessImage(raw,cfg);
[rawMask,score] = detectGabor(I,cfg,refs(j));
roi = detectFabricROI(I,cfg);
mask = postprocessMask(rawMask,cfg);
mask = mask & roi;  % revised mode: prevent morphology outside ROI
stats = analyzeDefects(mask);
% Only after detection, if ground truth is available:
% metrics = evaluateMetrics(mask,gt);
```

Bu örnek mevcut rapordaki arayüze dayanıyor; ajan gerçek imzaları/ROI etkinleştirme kuralını kontrol etsin. `detectGabor` içinde ROI uygulanma biçimini incele; son işlemden sonra tekrar ROI ile kesiştir. ROI kapalı orijinal modda zorunlu ROI kesişimi yok. Her zaman tam görüntü ground truth kullanılır; ROI dışındaki gerçek kusurlar FN olarak kalır. Area yüzdesi tam görüntüye göredir. ROI-restricted metrik varsa sadece ayrı tanısal sonuç olarak raporlanır.

Yerel çıktılar: `results/metrics/p04_dev_smoke.csv`, `p04_revision/experiment_summary.csv`, `per_image_metrics.csv`, `roi_validation.csv`, `reference_comparison.csv`, varsa `selected_configuration.mat`; `results/figures/p04_gabor/` ve `p04_revision/` (revizyonda 17 figür bildirildi). Git dışında kalan deney sonuçlarını teslim için tekrar üretin veya izinli ortak arşivde saklayın. Başarı ve başarısızlık örneklerini beraber koruyun.

## 8. Güncel görev paylaşımı ve sonraki adımlar

| Paket | Sorumlu | Sonraki somut çıktı |
|---|---|---|
| P01–P04-R + P06 | Zeynep | Gerçekleşen kod ve deneyler; commit/PR; yeni arayüz bilgisi. |
| P02/P03 ve yeni testler | Duhan | Kendi ortamında bağımsız doğrulama ve gerçek sonuç kaydı. |
| P05 | Duhan | GLCM, yerel özellikler, referans kalibrasyonu, sentetik ve dev testleri. |
| P07 | Duhan ağırlıklı | runDetection, visualizeResults, main, yöntem seçimi ve entegrasyon testleri. |
| Ortak kalibrasyon | Zeynep + Duhan | Ayrı `calibrateGabor` / GLCM yardımcıları; gerekiyorsa ortak koordinatör, sözleşme teyidi. |
| P08 | Zeynep deney betiği/Gabor; Duhan baseline/GLCM | Ortak dev protokolü, sabit final ayarlar, 97 test üzerinde karşılaştırma. |
| P09 | İkisi | Rapor, teknik çalışma PDF/MD, sunum, canlı demo, teslim. |

Duhan'ın şu ana kadarki P05/P07 ilerlemesi bilinmiyor. İlk olarak kendi repo durumunu bildirip V4 ile karşılaştırmalı, varsa mevcut çalışan kodunu korumalı. Zeynep 8 Aralık'ta P08 deney altyapısına (testi açmadan) ve baseline'ın dev iyileştirmelerine başlayabilir; Duhan GLCM/P07 ile paralel ilerler. Gabor performans iyileştirmesi şimdilik yeterli teknik ilerleme, nihai tespit kalitesi henüz yeterli değil; daha fazla Gabor deneyi ancak dev kanıtı ve zaman planı gerekçelendirirse. Tüm adaylar ve başarısız örnekler korunur.

| Tarih (öneri) | Zeynep | Duhan |
|---|---|---|
| 7 Aralık | P06, P04, P04-R tamamlandı; V4 devir | Durumunu teyit et |
| 8–9 Aralık | P08 betiği, baseline dev ayarları, çapraz inceleme | Kurulum/tekrar üretim, P05 ve P07; çalışan demo hedefi |
| 10 Aralık | Ortak dev değerlendirmesi, Gabor mod seçimi | GLCM dev ayarları, entegrasyon, ortak ROI kararı |
| 11–12 Aralık | Sabit konfigürasyonla final Gabor ve sonuç özeti | Baseline/GLCM testleri ve karşılaştırma |
| 13–14 Aralık | Metodoloji, Gabor/metrikler, tartışma | Veri, baseline/GLCM, uygulama, deneyler |
| 15–16 Aralık | Teknik rehber, rapor, çapraz prova | Teknik rehber, teslim paketi, canlı demo |
| 17 Aralık | Teslim | Teslim |

### Duhan'ın AI sohbetine ilk mesaj

```text
Read PROJECT_PLAN.md (V4, end of Dec 7), README.md, dataset/README.md,
config/defaultConfig.m and the actual repo. I am Duhan on branch duhan.
Check my current progress; do not redo working modules. Zeynep completed
P01-P03, P06, P04 and P04-R locally. The raw AFID archives are in our
shared Drive. Help me reproduce P02 and review masks independently;
do not claim my approval. Verify the shared manifest (244, 147/97),
104 masks, then run all five test groups. Read Gabor reference and
selectedCfg contracts in section 7 and the real source. Record only
actual checks in duhan_notes.md. Help me prepare a separate P05 prompt
if not completed, then P07. Respect classical MATLAB and academic rules,
keep held-out test data untouched, preserve signatures and baseline.
Do not commit, push, merge or switch branches automatically.
Explain next steps and blockers in Turkish.
```

P05: yerel GLCM (32 px pencere, 8 px adım, 16 gri seviye, dört yön; başlangıç eşik 3), contrast/correlation/energy/homogeneity ve kumaşa özel normal referans sapması. Açıkça belirt: pencere kenarları, piksel skoruna geri haritalama, sıfır varyans, sabit normalizasyon, referans uyumluluğu. Ortak ROI fonksiyonunu değerlendirebilir; Gabor'a özel parametreleri otomatik kopyalama. GLCM referans alanları ve yardımcı kalibrasyon imzası gerçek kodda belgelenmeli. `ref.glcm` önerilir. P05'te yalnız dev; P07 başlangıcı baseline ile yapılabilir.

## 9. Güncel dosya yapısı ve sözleşmeler

```text
CENG471-Fabric-Defect-Detection/
|-- README.md / PROJECT_PLAN.md / .gitignore
|-- main.m                          [P07 bekliyor]
|-- config/defaultConfig.m          [hazır; P04-R alanları ekli]
|-- src/
|   |-- preprocessImage.m           [P03]
|   |-- detectBaseline.m            [P03]
|   |-- postprocessMask.m           [P03]
|   |-- extractGaborFeatures.m      [P04]
|   |-- detectGabor.m               [P04/R]
|   |-- detectFabricROI.m            [P04-R]
|   |-- gaborAnomalyScore.m          [P04-R]
|   |-- analyzeDefects.m             [P06]
|   |-- evaluateMetrics.m           [P06]
|   |-- detectGLCM.m                [P05; durum teyit]
|   |-- runDetection.m              [P07]
|   `-- visualizeResults.m          [P07]
|-- dataset/
|   |-- README.md / manifest.csv / exclusions.csv [tracked]
|   |-- defective/ / non_defective/ / ground_truth/ [local raw]
|   `-- ground_truth_binary/        [local generated]
|-- experiments/
|   |-- prepareDataset.m            [P02]
|   |-- calibrateGabor.m             [P04/R]
|   |-- splitGaborDevelopment.m     [P04-R]
|   |-- optimizeGabor.m              [P04-R]
|   |-- GLCM calibration            [P05; isim teyit]
|   |-- calibrateTexture.m          [ortak koordinatör; gerekirse]
|   `-- runExperiments.m            [P08]
|-- tests/
|   |-- testDatasetPreparation.m    [P02]
|   |-- testDetection.m             [P03]
|   |-- testMetrics.m               [P06]
|   |-- testGabor.m                 [P04/R]
|   `-- testFabricROI.m              [P04-R]
|-- results/                        [local generated]
|   `-- calibration/ / figures/ / metrics/
`-- docs/
    |-- references.md / contributions.md
    |-- zeynep_notes.md / duhan_notes.md
    |-- technical_study_guide.md     [P09]
    `-- report/ / presentation/      [P09]
```



| Sabit imza | Çıktı / sözleşme |
|---|---|
| `cfg = defaultConfig()` | Ortak struct. |
| `I = preprocessImage(raw,cfg)` | H×W double, [0,1]. |
| `[mask,score] = detectBaseline(I,cfg)` | H×W logical ham maske ve sayısal skor. |
| `[mask,score] = detectGabor(I,cfg,ref)` | Aynı boyutta maske ve skor. |
| `[mask,score] = detectGLCM(I,cfg,ref)` | Aynı boyutta maske ve skor. |
| `mask = postprocessMask(mask,cfg)` | Logical, boyut korunur. |
| `stats = analyzeDefects(mask)` | count, totalAreaPx, areaPercent, regions (Area, BoundingBox). |
| `m = evaluateMetrics(pred,gt)` | TP, FP, FN, TN, precision, recall, f1, iou. |
| `result = runDetection(raw,method,cfg,ref)` | processed, score, rawMask, mask, stats, runtimeSec, method. |
| `visualizeResults(raw,result,gt)` | `gt=[]` ise gerçek maske olmadan gösterim. |

Ek P04/R imzaları: `features = extractGaborFeatures(I,cfg)`, `gaborReference = calibrateGabor(cfg)`, `roi = detectFabricROI(I,cfg)`, `summary = optimizeGabor()`. Diğer yardımcıların imzalarını gerçek kaynak koddan al.

H×W boyut korunur; true=kusur. method baseline/gabor/glcm; baseline ref=[]. Referans doğru kumaşa ve config'e ait, normal dev verilerinden. Ground truth tespit bittikten sonra değerlendirme için. Ortak pipeline ön işlem → detektör → morfoloji bir kez → gerekiyorsa ROI kesişimi → alan. Süre tanımını sabitle (ön işlem+tespit+son işlem+alan, disk/çizim hariç; kalibrasyon ayrı). Revize Gabor config/ref eşleşmesi bölüm 7.

## 10. P08 — Nihai deneyler için kurallar

Önce geliştirme kümesinde baseline, GLCM ve Gabor modları üzerinde aynı ölçüm politikasıyla adayları karşılaştırın. Ortak seçim kuralını önceden kaydedin (ör. kusurlu makro F1/IoU, normal FP, recall ve kumaş başına kapsama birlikte); sırf düşük FP veya tek başarılı görüntüye göre seçim yapmayın. Gabor revize sürümünün düşük recall ve kumaş 02'ye yoğunlaşması özellikle değerlendirilmeli. 8/4 normal dev protokolüyle adil karşılaştırma, gerekli ise bütün 12 normal dev ile son referans üretimi. Model/ayar seçimi bittikten sonra config, ROI, referans, split, commit, MATLAB sürümü ve metrik tanımlarını sabitleyin. 97 test (41 kusurlu, 56 normal) yalnız nihai değerlendirme için; sonuç görüldükten sonra ayar yapılmaz.

`runExperiments.m`: aynı manifest, tüm örnekler, tam görüntü metrikleri, per-image CSV ve summary CSV, hata kayıtları, çalışma süresi, yöntem ayarları ve kalibrasyon bilgisi. Mikro TP/FP/FN/TN topla; makro kusurlu F1/IoU ve geçerli örnek sayısı; normal FP piksel oranı; kumaş bazında ve küçük/ince kusur gruplarında kapsama. NaN sözleşmesini koru. ROI dışı GT FN, normal GT all-false. Aynı test listesi ve metrikler; yöntem özel ön/son işlem kullanılırsa şeffafça ayrı ayrı belirt, ortak kontrollü karşılaştırma da mümkünse sun. Başarı ve başarısızlık figürleri. P04-R değerleri nihai test sonuçları değildir.


## 11. Hocanın şartları, kalıcı ajan kuralları ve teknik rehber

**Hocanın yazılı yönergesi (CENG471 Term Project Guidelines, §§1–14):** Çalışan görüntü işleme uygulaması, analitik literatür incelemesi, matematiksel yöntem açıklaması, izlenebilir veri, tekrarlanabilir deney, en az 15 sayfa PDF rapor, kaynak kod ve kurulum/çalıştırma talimatları, veri veya erişim bağlantısı, en az 10 dakika yüz yüze sunum ve 5 dakika soru-cevap, zorunlu canlı demo. İki üye hem kodlama hem değerlendirmede aktif rol almalı ve uygulamanın tamamını savunabilmeli. Temel teknik soruları cevaplayamayan öğrenciye bireysel 0 verilebilir. Dış kaynak, kod, bağımlılık, lisans ve gerçek bireysel katkılar açıklanır.

**Proje kısıtları ve ajan standardı:** MATLAB + klasik görüntü işleme. YOLO, CNN, hazır/pretrained derin öğrenme modeli, komple kopya repo, hazır uçtan uca detektör, gereksiz Python bağımlılığı, GUI ve karmaşık sınıf mimarisi yok. Basit fonksiyonlar, döngüler, anlaşılır matris işlemleri, İngilizce isim/yorum ve belgeler. Temel MATLAB/Toolbox fonksiyonları ders kuralları izin veriyorsa kullanılabilir; merkezi algoritma açıkça yazılmalı, önemli hazır fonksiyonların matematiği açıklanmalı. Yazılı yönerge bütün toolbox fonksiyonlarını yasaklamıyor; hocanın sözlü ek kurallarını ve AI politikasını teyit edin. AI kullanımını gizlemeyin; yardımın kapsamını ve öğrencilerin gerçekten yaptığı işleri kaydedin. Öğrenciler kodları anlayıp kontrol etmeden teslim etmesin.

**Her prompt:** Güncel planı, README, config, ilgili kaynak/test ve üye notunu oku; doğru branch'i doğrula; yalnız görev dosyalarını değiştir; imza ve manifesti koru; hazır sistem kullanma; MATLAB testini çalıştır veya çalıştırılmadığını bildir; Türkçe özet, gerçek sonuç, sınırlılık, çalıştırma komutu, kaynak ve commit önerisi ver. Onaysız commit/push/merge yok. İki üye ayrı not tutar.

### P09'da unutulmayacak: teknik çalışma ve sunuma hazırlık rehberi

`docs/technical_study_guide.md` ve PDF çıktısı, iki üyenin notlarından birleştirilecek. Her dosya için neden var, algoritma, matematik, adım adım kod akışı, girdi/çıktı, built-in fonksiyonların amaç ve örnekleri, parametre etkileri, test, hata/çözüm, gerçek deney, sınırlılık ve muhtemel hoca sorusu/cevabı yer alacak. Her aşamada `docs/zeynep_notes.md` veya `docs/duhan_notes.md` içine bu bilgiler yazılmalı. Sunumdan önce iki kişi de diğerinin modülünü çalıştırıp açıklayacak.

| Önceki önemli komutlar | Neden kullanıldı? |
|---|---|
| `addpath`, `fullfile`, `pwd` | MATLAB arama yolu ve taşınabilir repo yolları. |
| `prepareDataset()` / `prepareDataset('approved')` | Audit / onay sonrası sabit manifest ve binary maske üretimi. |
| `head`, `height`, `groupcounts`, `groupsummary` | Tablo önizleme, adet ve sınıf/bölüm dağılımı. |
| `dir`, `imread`, `imfinfo`, `imwrite`, `regexp` | Dosya tarama, piksel/palet/alpha, üstveri, yazma ve ad ayrıştırma. |
| `rng`, `randperm`, `table`, `writetable` | Tekrarlanabilir split ve CSV üretimi. |
| `nnz`, `abs`, `imfilter`, `imgaussfilt` | Piksel sayma, mutlak fark, yerel ortalama ve yumuşatma. |
| `imopen`, `imclose`, `strel`, `bwareaopen` | Morfolojik temizlik, yapı elemanı ve küçük bileşen filtresi. |
| `assert`, `checkcode`, `testDetection` | Sentetik doğrulama ve kaynak analizi. |
| `detectImportOptions`, `setvartype`, `readtable` | Manifesti baştaki sıfırları koruyarak oku. |
| `subplot`, `imshow` | Aşamaları tek figürde göster. |

**Teslim kontrolü:** Kapak, özet/anahtar kelimeler, giriş, related work, metodoloji, dataset, implementation, experiments/results, discussion, individual contributions/learning outcomes, conclusion/future work ve kaynaklar; minimum 15 sayfa PDF. Slaytlar, canlı demo, tüm kaynak kod, bağımlılık/README, veri erişim bilgisi, belirlenebilir final commit ve gerçek katkılar. 16 Aralık'ta iki bilgisayarda son koşu ve prova.

### 7 Aralık'ta teknik rehbere eklenecek konular

| Fonksiyon / kavram | Açıklanacak iş |
|---|---|
| bwconncomp, regionprops, nnz, numel | 8-bağlantı, gerçek piksel alanı ve yarım piksel bounding box. |
| logical, isnan, assert | Geçerli maskeler, tanımsız metrikler ve sentetik doğrulama. |
| gabor, imgaborfilt | Gaussian zarf, sinüzoid, yön, dalga boyu, magnitude; 12 kanal. |
| mean, std, sum, sqrt, max, abs | Referans popülasyon istatistikleri, standart sapma tabanı, RMS/max/mean skor. |
| save, load, tic, toc | Referans saklama, uyumlu cfg yükleme, süre ölçümü. |
| find ve sütun istatistikleri | ROI, güvenli fallback ve sınır tepkileri. |
| rng, iç dev ayrımı | 8/4 normal kalibrasyon/doğrulama ve sızıntı önleme. |
| optimizeGabor | Aşamalı aday seçimi, aynı görüntüler, tam görüntü metrikleri, recall/precision dengesi. |

P09 rehberi bu özetin ötesine geçmeli: her gerçek fonksiyonun girdi/çıktısı, neden kullanıldığı, küçük elle örnek, matematik, parametreler, kod akışı ve olası hoca soruları. P04-R uzun deney betiğini de iki kişi anlayacak biçimde bölüm bölüm açıklayın. İngilizce proje kod/notları korunur; ekip içi çalışma rehberi Türkçe olabilir. Rapor dilini ders yönergesine göre teyit edin.

**Dayanaklar:** V3 planı ve önceki proje yönergesi özeti; 6–7 Aralık kullanıcı tarafından paylaşılan MATLAB/Codex sonuçları, P06 manuel hesap, P04 manuel görselleri ve P04-R raporu. AITEX: https://www.aitex.es/afid/ ; veri makalesi DOI: https://doi.org/10.2478/aut-2019-0035 . P04-R kaynakları/CSV/MAT bu turda bağımsız incelenmedi. Yeni tarihler, nihai seçim yöntemi ve kalan görev dağılımı öneridir; Duhan ile teyit edilir. Hocanın AI kullanım politikasını ayrıca teyit edin.

