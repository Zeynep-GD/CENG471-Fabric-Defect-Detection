# CENG471 | ID17 — Güncel proje planı ve ekip devir belgesi

**Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques**  
Zeynep Gerçekdoğan ve Duhan Demir · 6 Aralık 2026, gün sonu · Revizyon 3  
**Teslim: 17 Aralık 2026 | Ekip içi hedef: 16 Aralık**

Bu belge hem günün çalışma kaydı hem de Duhan'ın projeye katılım kılavuzudur. Önceki planın güncel olmayan durum ve görev dağılımlarının yerine geçer. Repo kökünde `PROJECT_PLAN.md` olarak tutulması önerilir. Yeni bir AI sohbeti veya kodlama ajanı için başlangıç bağlamıdır; gerçek repo durumu her zaman ayrıca incelenmelidir.

## 1. Bugünün özeti ve güncel durum

**Proje hedefi:** MATLAB ile klasik görüntü işleme kullanarak kumaş kusurlarını tespit etmek, aynı boyutta binary maske üretmek, kusurun konumunu ve alanını hesaplamak, baseline/Gabor/GLCM yöntemlerini gerçek anotasyonlarla karşılaştırmak. Öncelik çalışan uygulama; GUI, hibrit yöntem ve otomatik kusur türü sınıflandırması zorunlu değil.

| Paket | Bugün yapılanlar | Durum |
|---|---|---|
| GitHub | Repo açıldı, Duhan davet edildi, Zeynep klonladı; `zeynep` ve `duhan` dalları oluşturulduğu bildirildi. | Duhan erişimi ve uzak dal/push/merge kontrolü gerekli. |
| P01 | Klasör yapısı, `.gitignore`, README, ortak config ve ekip notları oluşturuldu. | Tamamlandı; P01 commit edildiği bildirildi. |
| P02 | AFID dosyaları okundu, isim, boyut ve maske eşleşmesi kontrol edildi. İlk denetim 104 sorun buldu. | Tamamlandı. |
| P02-R | Gri/alpha maske yorumu, çoklu maskeler, istisnalar, denetim görselleri ve sentetik testler hazırlandı. | Tamamlandı. |
| P02-FINAL | 104 binary maske, 244 satırlık manifest, sabit ayrım ve koruma kontrolleri tamamlandı; belgeler güncellendi. | Zeynep'te teknik olarak tamamlandı. Duhan çapraz kontrolü bekliyor. |
| P03 | Ön işleme, yerel ortalama farkına dayalı baseline ve morfolojik temizlik yazıldı; sentetik testler ve 4 dev örneği çalıştırıldı. | İşlevsel olarak tamamlandı. |
| P03 manuel demo | Altı aşamalı MATLAB figürü çalıştı; sınır yanlış tespiti ve gerçek kusurun kaçırılması gözlendi. | Çalıştırma başarılı; doğruluk henüz ölçülmedi. |

**Kanıtın kapsamı:** P02 kaynak dosyaları, CSV'ler ve dokuz önizleme sohbet içinde incelendi; manifest dağılımı ayrıca CSV üzerinden hesaplandı. P02-FINAL ve P03'ün MATLAB sonuçları Zeynep'in paylaştığı terminal/Codex çıktılarıdır. P03 kaynak kodlarının tamamı burada ayrıca incelenmedi. Ham veri ve tüm üretilmiş maskeler burada bağımsız MATLAB ile yeniden çalıştırılmadı. Duhan'ın görsel onayı, yerel testleri ve tüm son commit/push/merge durumları henüz doğrulanmış değildir.

**Gün sonu kontrol noktası:** Yeni algoritma geliştirmeden önce GitHub Desktop'ta `zeynep` dalında P01–P03 kodlarının, güncel manifestin ve belgelerin gerçekten commit/push edildiğini kontrol edin. P03 için önerilen commit: `Implement P03 preprocessing, baseline detection, and mask cleanup`. Geçici `demoP03.m` teslim koduna dahil edilmek zorunda değil. Duhan ortak altyapıyı aldıktan sonra P05 ve P07 geliştirmesine geçecek; Zeynep P06 ve P04 ile devam edecek (önerilen yeni dağılım, bölüm 6).

## 2. Duhan'ın ilk yapacağı işler — GitHub Desktop

1. GitHub davetini kabul et; private repo sayfasını açabildiğini doğrula. Repo adı `CENG471-Fabric-Defect-Detection`.
2. GitHub Desktop → File → Clone repository üzerinden repo'yu kendi bilgisayarına klonla (zaten klonluysa tekrar etme). Current Repository ve Current Branch'i kontrol et.
3. Zeynep, kendi `zeynep` dalındaki bugünkü değişiklikleri gözden geçirip gerekiyorsa commit ve Push origin yapar. Son commitleri ve `.gitignore` kurallarını kontrol eder; ham PNG, ZIP, binary maske ve geçici çıktı commit edilmez.
4. Ortak başlangıç için Zeynep `zeynep → main` Pull Request açar. Duhan inceleyip uygun bulursa merge edilir. İkinizin kişisel dalları silinmez. Bu adımın yapıldığı varsayılmamalı; GitHub'da teyit edin.
5. Duhan GitHub Desktop'ta Fetch origin yapar; `main` dalına geçip Pull origin ile günceller. `duhan` dalını seçer, Branch → Merge into current branch → `main` ile ortak kodu alır. `duhan` dalı yoksa güncel `main` üzerinden oluşturup Publish branch yapar; zaten varsa ikinci dal açmaz. Zeynep de kendi dalını güncel `main` ile eşitler.
6. Çalışma klasöründe README, PROJECT_PLAN, `config/defaultConfig.m`, `experiments/prepareDataset.m`, `dataset/manifest.csv`, `dataset/exclusions.csv`, P03 kaynakları ve testlerin bulunduğunu doğrula. Eksikse yeni kod yazmadan önce dal/commit sorununu çöz.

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

## 3. Duhan'ın veri kurulumu ve bağımsız P02/P03 kontrolü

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

**Sonraki geliştirme uyarıları:** 17 kaynak anotasyon 20 pikselden küçük, en küçüğü 9 px, en büyüğü 233.499 px. Açma, minimum alan ve Gaussian ince/küçük kusurları silebilir. Geliştirme kümesinde temizleme kapalı/açık ve eşik-pencere seçenekleri değerlendirilecek. Kumaş dışı alan/ROI için önce `dev` üzerinde ortak, anotasyondan bağımsız yöntem araştırılacak; tüm yöntemlere ve metriklere aynı adil kural uygulanmadıkça kırpma yapılmayacak. Başlangıç config'i şimdilik değişmedi; son test üzerinde ayar yapılmaz. Doğruluk/IoU P06/P08 tamamlanınca ölçülür.

## 6. Yeni görev dağılımı ve paralel geliştirme sırası

**Önerilen ekip kararı:** Zeynep P01, P02 ve P03'ü gerçekleştirdiği için Duhan'ın önceki P02/P03 kodlama görevleri yeniden yapılmayacak. Duhan bu kodları bağımsız doğrulayıp GLCM ve ana uygulamayı geliştirecek. Her iki öğrenci de algoritma yazacak, deney gerçekleştirecek ve birbirinin kodunu inceleyecek. Bu dağılım Duhan ile teyit edilmelidir; katkı beyanında sadece gerçekten yapılan işler yazılır.

| Paket / dosya | Sorumlu | Teslim edilecek iş |
|---|---|---|
| P01–P03 | Zeynep (gerçekleşen); Duhan (çapraz kontrol) | Altyapı, veri ve baseline hazır. Duhan kurulum, maske onayı ve testlerin tekrarını kaydeder. |
| P06 `analyzeDefects.m`, `evaluateMetrics.m`, `testMetrics.m` | Zeynep | Bölge, alan, kutu ve piksel metrikleri; elle hesaplanabilen sentetik testler. |
| P04 `detectGabor.m`, Gabor referans kalibrasyonu | Zeynep | Yön/dalga boyu filtre bankası, normal doku sapması, aynı boyutta skor ve ham maske. |
| P05 `detectGLCM.m`, GLCM referans kalibrasyonu | Duhan | Yerel doku matrisi, contrast/correlation/energy/homogeneity ve referans sapması; aynı boyutta skor ve ham maske. |
| `experiments/calibrateTexture.m` | Zeynep ana entegrasyon; Duhan GLCM kısmı | Ortak kayıt formatını beraber sabitleyin; yöntem bazında ayrı yardımcı fonksiyonlar ile çakışmayı önleyin. Yalnız normal dev verileri. |
| P07 `runDetection.m`, `visualizeResults.m`, `main.m` | Duhan | Tek görüntü analizi, yöntem seçimi, ortak maske temizliği, alan ve sonuç gösterimi. Baseline ile başlayabilir. |
| P08 `experiments/runExperiments.m` | Zeynep betik; Duhan baseline/GLCM koşuları; Zeynep Gabor koşuları | Aynı sabit split, geliştirmede parametre denemesi, final testte ölçümler, gerçek CSV ve görseller. |
| P09 | İkisi | Rapor, slayt, README, teknik rehber, çapraz doğrulama, canlı demo ve teslim. |

**Sıradaki ilk iş:** Zeynep P06'ya, Duhan kendi kurulumunu bitirince P05'e geçebilir. P06 numarası bir iş paketi numarasıdır; Gabor ve GLCM beklenmeden ortak ölçüm fonksiyonları yazılabilir. Zeynep sonra P04'ü geliştirirken Duhan P05'i geliştirir. P07 iskeleti baseline üzerinden başlayabilir; üç yöntem entegrasyonu ve P08, bağımlılıklar tamamlanınca bitirilir.

| Tarih (öneri) | Zeynep | Duhan |
|---|---|---|
| 7 Aralık | P06 + Gabor tasarımı | Kurulum, bağımsız P02/P03 kontrolü, P05 tasarımı |
| 8–9 Aralık | P04 ve ortak kalibrasyon | P05 ve P07; 9 Aralık çalışan demo hedefi |
| 10 Aralık | Gabor dev deneyleri, ortak deney betiği | Baseline/GLCM dev deneyleri, ROI ve küçük kusur etkisi |
| 11–12 Aralık | Sabit ayarlar sonrası Gabor testleri, özet | Baseline/GLCM testleri, entegrasyon ve karşılaştırma |
| 13–14 Aralık | Metodoloji, Gabor/metrikler, tartışma | Dataset, baseline/GLCM, uygulama, deneyler |
| 15–16 Aralık | Rapor/teknik rehber, karşılıklı prova | README/teslim paketi, teknik rehber, canlı demo |
| 17 Aralık | Teslim; yeni özellik yok | Teslim; yeni özellik yok |

## 7. Dosya yapısı ve ortak MATLAB sözleşmeleri

Aşağıdaki ağaç hedef yapıdır; [hazır] kod/çıktı Zeynep'te mevcut, [sonraki] henüz geliştirilmedi. Ortak dalda varlığı ayrıca kontrol edilecek.

```text
CENG471-Fabric-Defect-Detection/
|-- main.m                          [P07]
|-- README.md / PROJECT_PLAN.md / .gitignore
|-- config/defaultConfig.m          [hazır]
|-- src/
|   |-- preprocessImage.m           [hazır]
|   |-- detectBaseline.m            [hazır]
|   |-- postprocessMask.m           [hazır]
|   |-- detectGabor.m               [P04]
|   |-- detectGLCM.m                [P05]
|   |-- analyzeDefects.m            [P06]
|   |-- evaluateMetrics.m           [P06]
|   |-- runDetection.m              [P07]
|   `-- visualizeResults.m          [P07]
|-- dataset/
|   |-- README.md / manifest.csv / exclusions.csv [tracked]
|   |-- defective/ / non_defective/ [local raw]
|   |-- ground_truth/               [local raw]
|   `-- ground_truth_binary/        [local generated]
|-- experiments/
|   |-- prepareDataset.m            [hazır]
|   |-- calibrateTexture.m          [P04/P05 ortak]
|   `-- runExperiments.m            [P08]
|-- tests/
|   |-- testDatasetPreparation.m    [hazır]
|   |-- testDetection.m             [hazır; P07 ile genişlet]
|   `-- testMetrics.m               [P06]
|-- results/                        [local generated]
|   |-- calibration/ / figures/ / metrics/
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

Tüm yöntemler aynı H×W boyutunu korur; true=kusur, false=normal. `method` baseline/gabor/glcm; baseline için `ref=[]`. `ref` seçilen kumaşa ait dev referansı olmalı. P04/P05 başlamadan yöntem bazında `ref.gabor` ve `ref.glcm` gibi alanlar ve yardımcı kalibrasyon fonksiyonlarının imzaları iki kişi tarafından kesinleştirilmeli (önerilen, henüz uygulanmadı). Ortak `textureReference.mat` kalibrasyon çıktısı `results/calibration/` altında. Test görüntüsünden referans oluşturulmaz. Ground truth yalnız tespit bittikten sonra değerlendirme/görsel karşılaştırmada kullanılır. Son işlem sadece ortak akışta bir kez; süre ön işleme+tespit+son işlem+alan analizi, disk okuma/çizim hariç. Kalibrasyon süresi ayrıca kaydedilir.

## 8. Sonraki ajan görevleri ve deney kuralları

### Zeynep — P06 (ilk sıradaki görev)

`analyzeDefects` ile 8-bağlantılı bölgeler, kutular, piksel alanı ve toplam görüntüye oran hesapla. Boş maskede sıfır kusur, sıfır alan, boş bölgeler. `evaluateMetrics` için `TP=nnz(pred & gt)`, `FP=nnz(pred & ~gt)`, `FN=nnz(~pred & gt)`, `TN=nnz(~pred & ~gt)`; elle formülleri yaz. Logical, aynı boyutlu, boş olmayan matris girişini doğrula. Sentetik maskelerle tam eşleşme, hiç eşleşmeme, kısmi eşleşme, iki boş ve tek boş maske, alan/bounding box testleri. Hazır uçtan uca değerlendirme sistemi yok.

Precision=TP/(TP+FP), Recall=TP/(TP+FN), F1=2TP/(2TP+FP+FN), IoU=TP/(TP+FP+FN). Payda sıfırsa precision/recall NaN; F1/IoU iki maske boşken NaN, yalnız biri boşken 0. Alan=nnz(mask) piksel², yüzde=100×alan/numel(mask). Fiziksel ölçek yoksa cm² hesaplanmaz. Geliştirme örneklerinde metrik hesaplanabilir, held-out test sonuçları henüz üretilmez.

### Duhan — ilk ajan promptu (kurulum ve kontrol)

Aşağıdaki metin yeni sohbete veya Codex'e aktarılabilir; önce kurulum kontrolü, sonra ayrı P05 promptu. Ajan bu belgeyi ve gerçek repoyu okumalıdır.

```text
Read PROJECT_PLAN.md (Revision 3 / end of Dec 6), README.md,
dataset/README.md, config/defaultConfig.m and relevant code.
I am Duhan, working on the duhan branch. Verify the branch,
P01-P03 files, shared manifest and local MATLAB environment.
The raw AFID dataset is in our shared Drive; I will place it
in the documented local folders. Do not download or commit data.
Guide me through independent preview review and local reproduction.
Run audit and synthetic tests if MATLAB is available; do not
claim my visual approval or call approved mode without my review.
After my approval, verify the 244 rows, 104 masks, 147/97 split,
CSV consistency and P03 tests. Record actual results in duhan_notes.md.
Report missing files/errors; do not regenerate a different split.
Do not implement new algorithms or commit/push/merge in this task.
Then explain in Turkish what is ready for P05 and what remains.
```

### P04/P05 yöntem tasarımı

P04: Gabor filtre bankası (4,8,16 px; 0,45,90,135 derece başlangıç), magnitude ve normal doku referansından sapma. P05: yerel GLCM (32 px pencere, 8 px adım, 16 gri seviye, dört yön), contrast/correlation/energy/homogeneity ve normal referanstan sapma. Skor eşiği her ikisinde başlangıç 3. Doku referansının ortalama/ölçek tanımı, sıfır varyans kontrolü, kenar/pencere kapsamı ve skor haritasına geri dönüş yöntemi açıkça yazılmalı. Duhan kendi AI sohbetine belgeyi verip P05 için ayrı ayrıntılı prompt hazırlatsın; Zeynep P04/P06 promptlarını ayrı hazırlayacak. Her ikisi de ortak sözleşmeye uysun, kalibrasyon formatı üzerinde anlaşmadan ortak dosyayı eşzamanlı düzenlemesin.

### P07/P08 deney koşulları

Aynı test listesi ve belgelenmiş ortak ön/son işlem; önce `dev` ile parametre/ROI ve küçük kusur etkisi, sonra ayarları sabitle. Testte mikro TP/FP/FN toplamlarından metrikler; görüntü bazında geçerli değerlerin ortalaması ve sayısı; normal görüntülerde yanlış pozitif piksel oranı, süre. `results/metrics/per_image.csv` ve `summary.csv`, temsilî başarı/başarısızlık görselleri, config, split, MATLAB sürümü ve commit kimliği saklanır. Başarısız çalışmaları atlamayın. Gerçek değerleri ölçmeden sonuç yazmayın.

## 9. Hocanın şartları, kalıcı ajan kuralları ve teknik rehber

**Hocanın yazılı yönergesi (CENG471 Term Project Guidelines, §§1–14):** Çalışan görüntü işleme uygulaması, analitik literatür incelemesi, matematiksel yöntem açıklaması, izlenebilir veri, tekrarlanabilir deney, en az 15 sayfa PDF rapor, kaynak kod ve kurulum/çalıştırma talimatları, veri veya erişim bağlantısı, en az 10 dakika yüz yüze sunum ve 5 dakika soru-cevap, zorunlu canlı demo. İki üye hem kodlama hem değerlendirmede aktif rol almalı ve uygulamanın tamamını savunabilmeli. Temel teknik soruları cevaplayamayan öğrenciye bireysel 0 verilebilir. Dış kaynak, kod, bağımlılık, lisans ve gerçek bireysel katkılar açıklanır.

**Proje kısıtları ve ajan standardı:** MATLAB + klasik görüntü işleme. YOLO, CNN, hazır/pretrained derin öğrenme modeli, komple kopya repo, hazır uçtan uca detektör, gereksiz Python bağımlılığı, GUI ve karmaşık sınıf mimarisi yok. Basit fonksiyonlar, döngüler, anlaşılır matris işlemleri, İngilizce isim/yorum ve belgeler. Temel MATLAB/Toolbox fonksiyonları ders kuralları izin veriyorsa kullanılabilir; merkezi algoritma açıkça yazılmalı, önemli hazır fonksiyonların matematiği açıklanmalı. Yazılı yönerge bütün toolbox fonksiyonlarını yasaklamıyor; hocanın sözlü ek kurallarını ve AI politikasını teyit edin. AI kullanımını gizlemeyin; yardımın kapsamını ve öğrencilerin gerçekten yaptığı işleri kaydedin. Öğrenciler kodları anlayıp kontrol etmeden teslim etmesin.

**Her prompt:** Güncel planı, README, config, ilgili kaynak/test ve üye notunu oku; doğru branch'i doğrula; yalnız görev dosyalarını değiştir; imza ve manifesti koru; hazır sistem kullanma; MATLAB testini çalıştır veya çalıştırılmadığını bildir; Türkçe özet, gerçek sonuç, sınırlılık, çalıştırma komutu, kaynak ve commit önerisi ver. Onaysız commit/push/merge yok. İki üye ayrı not tutar.

### P09'da unutulmayacak: teknik çalışma ve sunuma hazırlık rehberi

`docs/technical_study_guide.md` ve PDF çıktısı, iki üyenin notlarından birleştirilecek. Her dosya için neden var, algoritma, matematik, adım adım kod akışı, girdi/çıktı, built-in fonksiyonların amaç ve örnekleri, parametre etkileri, test, hata/çözüm, gerçek deney, sınırlılık ve muhtemel hoca sorusu/cevabı yer alacak. Her aşamada `docs/zeynep_notes.md` veya `docs/duhan_notes.md` içine bu bilgiler yazılmalı. Sunumdan önce iki kişi de diğerinin modülünü çalıştırıp açıklayacak.

| Bugünkü önemli komutlar | Neden kullanıldı? |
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

**Dayanaklar:** Hocanın yüklenen proje yönergesi; önceki Revizyon 2 planı; 6 Aralık Codex/MATLAB çıktıları, `prepareDataset.m`, `testDatasetPreparation.m`, `defaultConfig.m`, `manifest.csv`, `exclusions.csv`, `mask_audit.csv`, dokuz QC görseli ve P03 manuel demo. AITEX: https://www.aitex.es/afid/ ; veri makalesi DOI: https://doi.org/10.2478/aut-2019-0035 . Yeni görev paylaşımı, referans alanları ve takvim ekip içi önerilerdir. Gerçek test, onay ve Git durumu mevcut repoda teyit edilir.
