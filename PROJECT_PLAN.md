# CENG471 | ID17 – Proje geliştirme planı

**Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques**  
Zeynep Gerçekdoğan & Duhan Demir · 6 Aralık 2026 · Revizyon 2 (P02 denetimi sonrası)  
**Resmî teslim: 17 Aralık 2026 · Ekip içi bitiş: 16 Aralık**

## 1. Hedef ve güncel çalışma takvimi

**Güncel durum (6 Aralık):** Repo açıldı, Zeynep kendi bilgisayarına klonladı, Duhan davet edildi, `zeynep` ve `duhan` dalları kullanıcı tarafından açıldı. P01 altyapısı Zeynep tarafından tamamlandı; MATLAB R2026b ve Image Processing Toolbox doğrulandı, P01 commit edildi (push/merge ve Duhan erişimi ayrıca kontrol edilecek). P02 doğrulayıcısı Zeynep tarafından yazıldı; gerçek veri doğrulaması henüz başarısız ve manifest yok. Sıradaki iş P02-R düzeltmesi. Öncelik çalışan MATLAB uygulaması; rapor için gerçek deney kanıtları geliştirme sırasında biriktirilecek. Sunum provası en sona kalacak, ancak her modül yazılırken ne yaptığı öğrenilecek.

**Minimum ürün:** Kumaş görüntüsü → ön işleme → seçilen baseline, Gabor veya GLCM yöntemi → hata maskesi → morfolojik temizlik → kusur konumu ve alanı → sonuç görselleştirme. Ayrı deney akışı gerçek maskelerle sonuçları karşılaştıracak. Klasik görüntü işleme kullanılacak; hazır derin öğrenme modeli, YOLO veya karmaşık GUI yok. App Designer ve hibrit yöntem ancak zaman kalırsa.

| Tarih | Zeynep | Duhan | Birlikte kabul kriteri |
|---|---|---|---|
| 6 Ara | P01 tamamlandı; P02 denetimi ve P02-R düzeltmesi | Müsait olduğunda repo ve veri kurulumu | Ortak altyapı ve doğrulanmış manifest |
| 7 Ara | Gabor ilk sürüm | Veri eşleşme kontrolü, ön işleme, baseline | Bir kusurlu örnekte ilk gerçek maske |
| 8 Ara | Gabor iyileştirme, GLCM | Baseline ve maske temizliği | Üç yöntem aynı arayüzle çalışıyor |
| 9 Ara | Alan analizi, metrikler | Main ve görselleştirme | Tek görüntü demo ve sentetik testler |
| 10 Ara | Gabor/GLCM geliştirme deneyleri | Baseline geliştirme deneyleri | Parametreler ve test listesi sabit |
| 11–12 Ara | Doku yöntemlerinin toplu testleri | Baseline toplu testi, entegrasyon | Gerçek CSV, görseller, hata örnekleri |
| 13–14 Ara | Sonuçlar, tartışma ve kendi metodolojisi | Veri, uygulama ve kendi metodolojisi | Rapor taslağı, tekrarlanabilir kod |
| 15 Ara | Rapor kontrolü ve sunum | README, teslim paketi ve sunum | İki bilgisayarda temiz çalıştırma |
| 16 Ara | Kod inceleme, soru-cevap | Kod inceleme, canlı demo | Final PDF, slayt, kod ve prova |
| 17 Ara | Teslim kontrolü | Teslim kontrolü | Teslim; yeni özellik yok |

**Kritik kural:** 9 Aralık'ta çalışan temel demo hedeflenir. GLCM veya Gabor zorlanırsa algoritmayı sadeleştirip gerçek sınırlılığını raporlayın; sonuç uydurmayın. Son test verisi üzerinde parametre ayarlamayın. Tarihler ekip içi öneridir, resmî son tarih dışında zorunlu değildir.

## 2. İlk iş: GitHub ve MATLAB ortamı

### 2.1 Zeynep – ortak repoyu aç

1. GitHub hesabına giriş yap; [github.com/new](https://github.com/new) adresinden yeni repository oluştur.
2. Repository name: `CENG471-Fabric-Defect-Detection`. Visibility: **Private**. README ekle; ilk commit için Create repository seç.
3. Repo → Settings → Collaborators (Access / Manage access) → Add people → Duhan'ın GitHub kullanıcı adını seç ve davet gönder.
4. Duhan daveti kabul etsin. İkiniz de repo sayfasını açabildiğinizi doğrulayın. Şifre, token veya veri seti dosyalarını repoya koymayın.

### 2.2 İkiniz – bilgisayarınıza klonlayın

Git ve MATLAB kurulu olmalı. GitHub Desktop kullanılabilir; aşağıdaki terminal komutları aynı işin Git karşılığıdır. `KULLANICI_ADI` yerini Zeynep'in GitHub kullanıcı adıyla değiştirin.

```bash
git clone https://github.com/KULLANICI_ADI/CENG471-Fabric-Defect-Detection.git
cd CENG471-Fabric-Defect-Detection
git status
git config user.name "Kendi Adiniz"
git config user.email "Kendi GitHub e-posta adresiniz"
```

MATLAB'da Current Folder olarak klonlanan klasörü açın ve Command Window'da aşağıdakileri çalıştırın. Her iki bilgisayarda sürümü ve toolbox durumunu not edin.

```matlab
version
ver
license('test','image_toolbox')
which imread
which imgaborfilt
which graycomatrix
```

**Kontrol:** `ver` çıktısında Image Processing Toolbox bulunmalı, fonksiyonlar çözümlenmeli ve gerçek bir örnek görüntü üzerinde çağrılabilmeli. Lisans testi tek başına yeterli değildir. Eksik toolbox varsa üniversite lisansı/kurulumu kontrol edin. MATLAB sürüm farkı varsa ortak desteklenen fonksiyonları seçin.

**P01 commit (Zeynep; commit yapıldı, push/merge kontrol edilecek):** Aşağıdaki iskelet, `.gitignore`, `PROJECT_PLAN.md` (bu MD'nin kopyası), veri klasörü açıklaması ve ortak fonksiyon sözleşmesi. Duhan yerel veri hazırlığını yapabilir. P01 ve doğrulanmış P02 değişiklikleri ortak `main` dalına alındıktan sonra kendi dalını güncellemelidir.

## 3. Klasör yapısı ve Git çalışma düzeni

Aşağıdaki yapı nihai hedefi gösterir. İlk aşamada boş algoritma dosyaları sahte sonuç döndürmesin; henüz hazır değilse açık hata versin veya daha oluşturulmasın. Boş klasörleri Git izlemez: gerektiğinde `.gitkeep` kullanın.

```text
CENG471-Fabric-Defect-Detection/
|-- main.m
|-- README.md
|-- PROJECT_PLAN.md
|-- .gitignore
|-- config/
|   `-- defaultConfig.m
|-- src/
|   |-- preprocessImage.m
|   |-- detectBaseline.m
|   |-- detectGabor.m
|   |-- detectGLCM.m
|   |-- postprocessMask.m
|   |-- analyzeDefects.m
|   |-- evaluateMetrics.m
|   |-- visualizeResults.m
|   `-- runDetection.m
|-- dataset/
|   |-- README.md
|   |-- manifest.csv
|   |-- defective/          [local]
|   |-- non_defective/      [local]
|   |-- ground_truth/       [local, raw]
|   |-- ground_truth_binary/ [local, generated]
|   `-- exclusions.csv       [tracked, proposed P02-R]
|-- experiments/
|   |-- prepareDataset.m
|   |-- calibrateTexture.m
|   `-- runExperiments.m
|-- tests/
|   |-- testDetection.m
|   `-- testMetrics.m
|-- results/
|   |-- calibration/       [generated]
|   |-- figures/           [generated]
|   `-- metrics/           [generated]
`-- docs/
    |-- references.md
    |-- contributions.md
    |-- zeynep_notes.md
    |-- duhan_notes.md
    |-- technical_study_guide.md [P09]
    |-- report/            [final PDF]
    `-- presentation/      [slides]
```

**`.gitignore` başlangıcı:** `dataset/defective/`, `dataset/non_defective/`, `dataset/ground_truth/`, `dataset/ground_truth_binary/` (P02-R ile eklenecek), `results/calibration/`, `results/figures/`, `results/metrics/`, `*.asv`, `*.autosave`, `.DS_Store`, `.env`. Her biri ayrı satır. Büyük ham veri ve geçici çıktılar yerel kalır. Manifest, README, kod ve kaynak notları Git'te tutulur. Final sonuçları lisans uygunsa teslim paketine manuel ekleyin.

**Git kuralı (güncel):** Mevcut `main`, `zeynep`, `duhan` dalları kullanılır; yeni feature branch zorunlu değil. GitHub Desktop'ta Current Branch ile kendi dalını seç, Changes ekranında yalnız ilgili dosyaları incele, commit mesajını yaz, Commit to branch ve Push origin yap. GitHub üzerinden kendi dalından `main` dalına PR aç; diğer üye gözden geçirdikten sonra merge. Kendi dalını güncellemek için Fetch origin ve Branch → Merge into current branch → `main` (gerekirse önce `main` dalında Pull origin) kullan. Dalı silme, diğer üyenin değişikliklerini ezme. `duhan` dalı görünmüyorsa uzak depoya yayımlandığını kontrol et. P01 ve P02-R tamamlanmadan ortak manifest varmış gibi davranma.


## 4. Duhan'ın sorumlulukları – baseline, entegrasyon ve veri çapraz kontrolü

Duhan temel tespit yönteminin ve veri girişinden kullanıcı çıktısına kadar çalışan sistemin sahibi. P02 başlangıçta Duhan'a atanmıştı; 6 Aralık'ta Zeynep devraldı. Aşağıdaki ilk üç veri dosyasının asıl üretimi artık Zeynep'te; Duhan aynı veri düzenini kurup bağımsız çapraz kontrol yapacak. Baseline dışındaki yöntemlerin entegrasyonu ortak arayüz üzerinden yapılacak.

| Dosya / görev | İçerik ve tamamlanma koşulu |
|---|---|
| `dataset/README.md` | AITEX indirme adresi, erişim/lisans, gerçek görüntü sayısı ve türleri, maskelerin eşleşme biçimi, klasör kurulum adımları. Diğer üye aynı veriyi hazırlayabilmeli. |
| `experiments/prepareDataset.m` | Ham klasörleri tarar, dosya adı eşleştirmelerini doğrular; boyutları, eksikleri, etiketleri kontrol eder. Deterministik geliştirme/test ayrımı ve manifest üretir. |
| `dataset/manifest.csv` | Hazırlama kodunun çıktısı: görüntü/maskeye göre bağıl yol, kumaş tipi, kusur etiketi, split. İki bilgisayarda aynı satırlar ve ayrım kullanılmalı. |
| `src/preprocessImage.m` | Gri ton dönüşümü ve [0,1] normalizasyonu; ayarlanabilir filtreleme. Görüntü boyutunu koruyup kusurları aşırı yumuşatmadığını örnekle gösterir. |
| `src/detectBaseline.m` | Yerel arka plan farkı ve eşikleme ile açık/koyu anormallikleri ayıran başlangıç yöntemi. Ham logical maske ve skor haritası döndürür. |
| `src/postprocessMask.m` | Açma/kapama ve minimum alan filtresiyle gürültüyü temizler. Üç yöntemin de ortak son işlemidir; yalnızca bir kez uygulanır. |
| `src/runDetection.m` | Ön işleme → yöntem seçimi → son işlem → alan analizi akışını bağlar. Üç yöntem aynı çıktı yapısıyla çalışmalı. |
| `src/visualizeResults.m` | Orijinal, işlenmiş görüntü, skor/maske ve kutulu sonuçları gösterir. Alan, oran ve varsa gerçek maskeyi görünür yapar. |
| `main.m` | Tek görüntü için dosya seçimi/yolu, yöntem seçimi, yapılandırma ve görselleştirme. Kök klasörden tek komutla demo yapılmalı. |
| `tests/testDetection.m` | RGB/gri görüntü, sabit görüntü, maskenin boyutu/tipi, kusursuz örnek, boş maske ve üç yöntemin entegrasyonu için testler. Sentetik veriler gerçek deney yerine geçmez. |
| `README.md` | MATLAB sürümü, toolbox, veri hazırlama, demo ve test/deney çalıştırma komutları; bilinen kısıtlar. |
| `docs/duhan_notes.md` | Dataset, ön işleme, baseline, görselleştirme/entegrasyon; parametre denemeleri, kaynaklar, gerçek görseller ve kendi katkıları. |

**Duhan'ın teknik teslimi:** 7–8 Aralık'ta baseline ve veri kurulumunun bağımsız doğrulaması; 9 Aralık'ta main, ortak tespit akışı ve görselleştirme; 10–12 Aralık'ta baseline deneyleri ve karşılıklı kod incelemesi. Rapor: dataset/preprocessing/baseline/implementation ve kendi deneyleri. Zeynep'in metriklerini gerçek örneklerle çalıştırır.

## 5. Zeynep'in sorumlulukları – doku tespiti, alan ve değerlendirme

Zeynep P01 ve P02/P02-R ile birlikte Gabor ve GLCM algoritmalarından, ortak alan ölçümü ve deneylerin karşılaştırılabilirliğinden sorumlu. P02-R için `experiments/prepareDataset.m`, `dataset/manifest.csv`, `dataset/exclusions.csv`, `dataset/README.md` ve gerekli ortak belge değişiklikleri Zeynep'te. Duhan'ın veri hazırlama/ön işleme çıktısına bağımlı; başlangıçta sentetik örnekle bağımsız geliştirebilir.

| Dosya / görev | İçerik ve tamamlanma koşulu |
|---|---|
| `PROJECT_PLAN.md`, `.gitignore` | İskeleti ve çalışma kurallarını ilk PR ile ekler. Her ikisi tarafından doğrulanır. |
| `config/defaultConfig.m` | Ortak parametrelerin tek kaynağı: filtre, eşik, Gabor yön/dalga boyu, GLCM pencere/adım/gri seviye, morfoloji, seed. Duhan baseline alanlarını PR ile ekler. |
| `experiments/calibrateTexture.m` | Yalnız geliştirme kümesindeki kusursuz kumaş bölgelerinden kumaş türüne özel doku referansı/ölçeği oluşturur. Eşikler geliştirme görüntüleriyle seçilir; test verisi okunmaz. Referans ve seçilmiş ayarlar `results/calibration/textureReference.mat` dosyasına kaydedilir. |
| `src/detectGabor.m` | Farklı yön ve dalga boylarında Gabor büyüklük tepkileri çıkarır; normal doku referansından sapmayla anomali skoru, eşikleme ile ham maske üretir. |
| `src/detectGLCM.m` | Yerel pencerelerde contrast, correlation, energy, homogeneity ölçer; normal doku özelliklerinden sapmaları skora dönüştürür. Skoru görüntü boyutuna taşır, eşikleyerek maske üretir. |
| `src/analyzeDefects.m` | Bağlantılı bileşenlerin kutularını ve alanlarını, toplam kusurlu pikseli ve yüzdeyi hesaplar. Boş maske sıfır kusur döndürür. |
| `src/evaluateMetrics.m` | TP/FP/FN/TN, Precision, Recall, F1 ve IoU; boş maskelerde önceden tanımlanmış kuralları kullanır. |
| `experiments/runExperiments.m` | Sabit veri listesi ve ayarlarla yöntemleri toplu çalıştırır, görüntü bazlı metrik ve süreleri CSV'ye yazar. Duhan kendi baseline koşusunu yürütür ve doğrular. |
| `tests/testMetrics.m` | Elle hesaplanabilen maskelerle metrikleri, alan hesabını ve boş maske durumlarını doğrular. |
| `docs/zeynep_notes.md` | Gabor/GLCM, parametre seçimi, alan/metrik açıklamaları, sonuç ve başarısızlık örnekleri, ilgili kaynaklar ve kendi katkıları. |

**Zeynep'in teknik teslimi:** 7–8 Aralık'ta Gabor/GLCM ilk sürüm; 9 Aralık'ta alan/metrik fonksiyonları; 10 Aralık'ta geliştirme kalibrasyonu; 11–12 Aralık'ta toplu deneyler ve karşılaştırma. Rapor: doku yöntemleri, alan analizi, metrikler, bulgular ve tartışma.

**Ortak görevler:** `docs/references.md` ve `docs/contributions.md` (her üye kendi gerçek katkısını işler); rapor, slayt, çapraz test ve demo. İş yükü satır sayısıyla değil karmaşıklıkla dengelendi: Zeynep iki doku yöntemi ve değerlendirme; Duhan veri, baseline, ana uygulama, entegrasyon ve README. Gerekirse 9 Aralık kontrolünde birlikte yeniden dağıtın; teknik ve değerlendirme sorumluluğu ikisinde de kalır.

## 6. Ortak MATLAB sözleşmesi – kodlar nasıl birleşecek?

Bunlar önerilen **sabit arayüzlerdir**, hazır kod değildir. Ajan her fonksiyonun imzasını korumalı; değiştirmek gerekiyorsa önce iki üyeye bildirilmeli. `cfg` bir struct; `ref` yalnız geliştirme verisinden üretilen kumaşa özgü doku referansı (baseline için `[]`).

| Fonksiyon imzası | Girdi ve çıktı |
|---|---|
| `cfg = defaultConfig()` | Ortak parametreleri ve seed'i döndürür. |
| `I = preprocessImage(raw,cfg)` | RGB/gri raw → H×W double, [0,1]. |
| `[mask,score] = detectBaseline(I,cfg)` | H×W logical maske, H×W sayısal anomali skoru. |
| `[mask,score] = detectGabor(I,cfg,ref)` | Aynı boyutta Gabor ham maskesi ve skoru. |
| `[mask,score] = detectGLCM(I,cfg,ref)` | Aynı boyutta GLCM ham maskesi ve skoru. |
| `mask = postprocessMask(mask,cfg)` | Logical maskeyi temizler, boyutu korur. |
| `stats = analyzeDefects(mask)` | `count`, `totalAreaPx`, `areaPercent`, `regions` (Area, BoundingBox). |
| `m = evaluateMetrics(pred,gt)` | TP, FP, FN, TN ve precision, recall, f1, iou alanları. |
| `result = runDetection(raw,method,cfg,ref)` | `processed`, `score`, `rawMask`, `mask`, `stats`, `runtimeSec`, `method`. |
| `visualizeResults(raw,result,gt)` | Görselleştirir; maske yoksa `gt=[]`. |

`method`: `'baseline'`, `'gabor'`, `'glcm'`. Maskede `true` = kusurlu, `false` = normal. Tüm maskeler orijinalle aynı H×W boyutunda; maske boyutunu sessizce değiştirmek yasak. Son işlem yalnız `runDetection` içinde yapılır. `runtimeSec` ön işleme + tespit + son işlem + alan analizi süresidir; disk okuma ve çizim dahil değildir. Kalibrasyon süresi ayrıca raporlanır.

### Uygulama ve deney girişleri

Repo kökünden `main` çalıştırılacak; `main.m` başında `src`, `config`, `experiments` klasörleri `fullfile`/`addpath` ile eklenmeli. `main` seçilen kumaş türünün geliştirme referansını `results/calibration/textureReference.mat` dosyasından yükler; mevcut değilse açık uyarı verir, test görüntüsünden referans uydurmaz. `prepareDataset`, `calibrateTexture` ve `runExperiments` girişleri/config yolları README'de açıkça yazılmalı. Mutlak kişisel klasör yolları kullanılmamalı.

**Manifest sözleşmesi:** `image_id,image_path,mask_path,fabric_type,is_defective,split`. Bağıl yollar repo kökünden, `split` = `dev` veya `test`; doğrulanmış kusursuz görüntüde maske yolu boş ve gerçek maske tümüyle false; kusurlu görüntüde doğrulanmış binary maske yolu `dataset/ground_truth_binary/` altına işaret eder. Eksik veya doğrulanamayan maske varsa örnek `dataset/exclusions.csv` içinde gerekçesiyle kayıt altına alınır ve ortak manifest dışında kalır. Gerçek maske tespit algoritmasına girdi olmaz.

## 7. Veri hazırlama, deneyler ve doğrulama

### 7.1 Veri seti ve ayrım (Zeynep; Duhan çapraz kontrol)

İlk tercih [AITEX AFID](https://www.aitex.es/afid/). Resmî sayfa 7 kumaş türü, 245 görüntü ve 4096×256 boyutunu bildiriyor; indirilen kopyanın gerçek sayısı, boyutları, arşiv isimleri, lisansı ve maske eşleşmeleri ayrıca doğrulanmalı. Veri erişimi başarısızsa alternatif maskeli veri seti iki üye tarafından onaylanır.

- Her görüntüyü kimlik, kumaş türü ve kusur etiketi ile kaydet. Maskeleri görsel olarak örnekle doğrula. Ham veriyi değiştirme.
- Başlangıç için bir kumaş türünden kusurlu/kusursuz örneklerle çalış; ardından mümkün olduğunca farklı türlere genişlet. Her türde geliştirme için yeterli kusursuz örnek bul.
- Öneri: tür ve kusur etiketi dengesi gözetilerek görüntü bazında yaklaşık %60 geliştirme, %40 test; sabit seed (42). Aynı görüntünün parçaları iki kümeye düşmemeli. Aynı kaynak kumaş rulosu bilgisi varsa grup bazında ayır. Az örnekli türlerin sınırlılığını belgele.
- Gabor/GLCM referansları sadece `dev` kusursuz görüntülerden; parametre/eşik seçimi yalnız `dev` üzerinde. Test listesi ve ayarlar 10 Aralık'ta sabitlenir.

### 7.2 Deney planı (Zeynep + Duhan)

Her yöntem aynı test listesi, aynı temel ön işleme ve belgelenmiş son işlem koşullarında çalıştırılır. Baseline referans karşılaştırmadır. Parametre etkisi geliştirme verisiyle, örneğin iki eşik/iki pencere boyutu ile ölçülür. Son testte mümkünse farklı kusur türü, düşük kontrast ve zor görüntü örnekleri; ek dayanıklılık deneyi yapılırsa dönüşüm ve şiddet kaydedilir.

**Metrikler:** Precision = TP/(TP+FP); Recall = TP/(TP+FN); F1 = 2TP/(2TP+FP+FN); IoU = TP/(TP+FP+FN). Alan = `nnz(mask)` piksel², alan oranı = 100 × alan / toplam piksel. Fiziksel kalibrasyon yoksa cm² hesaplanmaz.

Payda sıfırsa Precision/Recall `NaN` (tanımsız); F1 ve IoU her iki maske boşken `NaN`, yalnız biri boşken 0. Ortalama alırken geçerli örnek sayısı belirtilir; ayrıca bütün test görüntülerinde TP/FP/FN toplamından mikro metrikler ve kusursuz görüntülerde yanlış pozitif piksel oranı raporlanır. Boş maskeler gizlenmez.

**Çıktılar:** `results/metrics/per_image.csv` (ID, yöntem, TP/FP/FN/TN, metrikler, süre, alan, durum); `summary.csv` (yöntem, mikro metrikler, geçerli örnek sayısı, ortalama süre ve yanlış pozitif oranı); `results/figures/` (orijinal, skor, tahmin, gerçek maske, kutulu çıktı). Parametre, split, MATLAB sürümü ve commit kimliği saklanır. Başarısız koşular hata bilgisiyle belirtilir; sessizce atlanmaz.

**Kontrol:** Bilinen küçük maskelerde elle hesap ve MATLAB sonucu eşleşmeli; üç yöntem normal/kusurlu örneklerde çalışmalı. Test sonuçları iki üye tarafından gözden geçirilmeli. Hiçbir deney sayısı önceden uydurulmamalı.

## 8. Ajanla ilerleme sırası ve teslim kontrolü

Her prompt tek bir görev paketi oluşturacak; ajan bütün projeyi bir defada yazmayacak. Repo ve P01 dosyaları mevcut. P02 doğrulayıcısı mevcut ama manifest üretilmedi; aşağıdaki güncel durum ve P02-R kuralları eski varsayımların önüne geçer. Ajanın MATLAB çalıştırma imkânı yoksa bunu açıkça bildirmesini, çalıştırma komutunu ve beklenen kontrolü vermesini isteyeceğiz; gerçek testi siz yapacaksınız.

| Paket | Sorumlu | Ajanın yapacağı iş |
|---|---|---|
| P01 | Zeynep | Tamamlandı; commit bildirildi, push/merge kontrol edilecek |
| P02 | Zeynep | Doğrulayıcı hazır; gerçek veri denetimi başarısız |
| P02-R | Zeynep | Maske yorumlama, istisnalar, doğrulanmış manifest; sıradaki |
| P03 | Duhan | Ön işleme, baseline ve son işlem |
| P04 | Zeynep | Gabor ve normal doku kalibrasyonu |
| P05 | Zeynep | Yerel GLCM ve referans kalibrasyonu |
| P06 | Zeynep | Alan analizi, metrikler ve birim testleri |
| P07 | Duhan | runDetection, main, görselleştirme ve entegrasyon testi |
| P08 | İkisi | Toplu deney betiği (Zeynep), koşular ve çıktı denetimi (ikisi) |
| P09 | İkisi | README, kaynaklar, rapor kanıtları ve teslim denetimi |

P02-R ile P03 (sentetik görüntüde) ve P06 paralel yürüyebilir; P04/P05 de sentetik veriyle başlayabilir; referans kalibrasyonu gerçek manifestten sonra doğrulanır. P06 bağımsızdır. P07 ortak arayüzler tamamlanınca; P08 tüm yöntemler çalışınca başlar. Her promptta mevcut dosyaları ve imzaları oku, yalnız atanmış dosyaları değiştir, hazır derin öğrenme kullanma, bağımlılık eklemeden bildir, test et veya test edilemediğini yaz, değişiklikleri ve kaynakları açıkla. PR incelemeden merge etme.

### Hocanın şartları ve final paketi

- [ ] Problem, araştırma soruları, ölçülebilir başarı kriterleri, literatür karşılaştırması ve kaynak gösterimi.
- [ ] Algoritmaların teori/matematik, parametre ve koddaki karşılıkları; veri kaynağı, hazırlığı, deney ayrımı.
- [ ] Çalışan kod, gerçek deney tablosu/görseller, sınırlılıklar, kurulum ve çalıştırma bilgisi; veri seti veya erişim bağlantısı.
- [ ] En az 15 sayfa PDF: kapak, özet/anahtar kelime, giriş, related work, metodoloji, dataset, implementation, experiments/results, discussion, contributions/learning outcomes, conclusion/future work, kaynakça.
- [ ] En az 10 dakika yüz yüze sunum, 5 dakika soru-cevap ve zorunlu canlı demo; iki üye de kodu ve deneyleri açıklayabilmeli. Temel teknik sorularda yeterli anlayışı gösteremeyen öğrenci bireysel olarak 0 alır.
- [ ] Bireysel gerçek katkılar, dış kaynak/yeniden kullanılan kod ve lisanslar belirtilmeli. Ajan desteğinin ders kurallarına uygunluğu kontrol edilmeli; önerileri incelemeden teslim etmeyin. Repo erişimi/son commit kimliği ve tekrar üretilebilir teslim paketi hazır olmalı.

**Dayanaklar:** CENG471 Term Project Guidelines (2026–2027, §§1–14); ID17 önceki proje yol haritası (27.11.2026). Ek doğrulama: [GitHub collaborator rehberi](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository), [AITEX AFID](https://www.aitex.es/afid/). Takvim, arayüzler, dosya sahiplikleri, parametre yaklaşımı ve ayrım oranları güncel ekip içi önerilerdir; kesin deney sonucu veya öğretmen şartı değildir.


## 9. Güncel ortak veri kurulumu (iki bilgisayar için zorunlu)

GitHub Desktop → Repository → Show in Explorer ile yerel repo kökünü açın. AITEX'in [resmî indirme sayfasından](https://www.aitex.es/afid/) aynı arşivleri alın. ZIP/7z dosyalarını repo dışında açın, yalnız PNG dosyalarını ilgili klasöre kopyalayın. Klasör yoksa oluşturun. Dosya adlarını değiştirmeyin, arşiv içinden gelen ek klasör katmanını kaldırın; ham dosyaları düzenlemeyin.

| Arşiv (resmî sayfadaki ad) | Repo kökünden hedef | Zeynep'te okunan adet |
|---|---|---:|
| `defect_images.zip` | `dataset/defective/` | 106 |
| `nodefect_images.zip` | `dataset/non_defective/` | 141 |
| `mask_images.zip` | `dataset/ground_truth/` | 107 |

Örnek: `dataset/defective/0030_019_02.png`, `dataset/non_defective/0015_000_00.png`, `dataset/ground_truth/0030_019_02_mask.png`. `dataset/defective/Defect_images/...` gibi iç içe yapı kullanmayın. Ham PNG ve arşivler Git'e eklenmez. `ground_truth_binary/` klasörü P02-R tarafından yerelde üretilir, Git'e eklenmez. `manifest.csv`, `exclusions.csv`, hazırlama kodu ve kurallar Git'te tutulur. Duhan aynı ham veri kopyasını edinip aynı kodu çalıştırmalı; Zeynep'in onaylı manifesti ile kendi manifestini ve üretilen binary maskelerin içerik özetlerini karşılaştırmalı. Fark varsa durup bildirmeli, bağımsız split oluşturmamalı. Ham veri lisansı doğrulanmadığından yeniden dağıtmayın.

## 10. P02 denetim bulguları ve P02-R kararları

6 Aralık'ta Zeynep'in MATLAB R2026b çıktısında `prepareDataset:ValidationFailed` ve 104 doğrulama sorunu raporlandı. 247 orijinal görüntü (106 kusurlu, 141 kusursuz klasöründe) ve 107 maske okundu; 103 kusurlu görüntü standart maske adıyla eşleşti. AITEX'in sitesindeki 245/105/140/7 sayıları ile yerel veri sürümü farklıdır. 8 kumaş kodu görüldü: 00, 01, 02, 03, 04, 05, 06, 08. Birebir görüntü kopyası bulunmadığı bildirildi. 94 maskede ara gri değer, 61 maskede tam beyaz piksel yok; 12 maskede kısmi saydamlık. Sentetik 6 görüntülük denetim 4 dev/2 test üretti; gerçek AFID split ve manifest henüz yok. Bu sayılar ajan ve kullanıcı çıktısından alınmıştır, burada bağımsız MATLAB çalıştırılmamıştır.

| Bulgular | Önerilen P02-R politikası (henüz uygulanmadı) |
|---|---|
| Ara gri değerler / beyaz piksel yok | `imread` ile değerler, varsa palet ve alpha ayrı incelenir. Arka plan sıfır ise `M > 0` aday kuraldır, kesin kaynak standardı değildir. Histogram, alan ve orijinal üzerine maske bindirme ile doğrulanır. Sabit 128 veya 255 eşiği körlemesine uygulanmaz. |
| Saydamlık (alpha) | Gerçek alpha düzeni incelenir. Saydam arka plan doğrulanırsa görünür gri anotasyon için `(M > 0) & (alpha > 0)` adaydır; alpha tek başına anotasyon taşıyorsa ancak görsel/biçimsel kanıtla ayrı kural tanımlanır. Kararsız örnek hariç tutulur. |
| `0044_019_04`, `0097_030_03` | `_mask1` ve `_mask2` ayrı doğrulanır; binary maskeler piksel bazında OR ile birleşir. |
| `0100_025_08` | Eksik maske ve normal referans yok: üç yöntemli ortak değerlendirme dışında. |
| `0106_010_03_mask.png` | Siyah maske; alpha/palet de geçerli anotasyon taşımıyorsa hariç. Kusursuz etikete çevrilmez. |
| `0018_00_01.png` | Standart dışı ad ve standart adlı örnekten farklı içerik; etiketi doğrulanana kadar hariç. |
| `0094_027_05` | Görüntü ve maskesi 3796×256; eşleşme doğrulanırsa olduğu gibi korunur. |

Önce ham anotasyonların bütünlüğü değerlendirilir (detektör çalıştırılmadan). Aday maskeler için piksel histogramı, alpha değerleri, alan oranı ve overlay oluşturulur; Zeynep ile Duhan görsel doğrulamayı kaydeder. Ham maskeler yeniden yazılmaz. Belirsizlik varsa o örneği açıkça gerekçelendirerek hariç tutmak, tahmini anotasyon uydurmaktan iyidir. Onaylı dönüşüm `ground_truth_binary/<image_id>_mask.png` olarak üretilir; mantıksal `true` kusurlu piksel, `false` normal. Dosya boyutu orijinalle aynı olmalıdır. `exclusions.csv`: `image_id,reason` (gerekirse kaynak yol ve ayrıntı eklenebilir, şema belgelenir). Manifest yalnız geçerli örnekleri içerir; kesin adetler uygulama sonunda raporlanır. Aynı yöntemler aynı manifest üzerinde değerlendirilir; test sonuçlarına göre maske yorumu değiştirilmez. Ayırma yalnız veri denetimi tamamlanınca, seed 42 ve yaklaşık 60/40 oranıyla, kumaş ve kusur etiketi gözetilerek yapılır. Kaynak rulo bilgisi belirsizliği raporlanır.

**Kaynak ayrımı:** AITEX resmî sayfası kusuru beyaz piksel olarak tanımlar; ara gri veya alpha için kesin dönüşüm kuralı yayımlamaz. Bağımsız bir [veri denetimi](https://git.mitgai.net/alifarzadjamali/industrial-fabric-defect-inspection/blob/main/docs/dataset_audit.md) aynı ham adetleri, çoklu maskeleri ve eksik maskeyi raporlamıştır. Bu dış kaynak sadece veri anormalliklerinin karşılaştırması içindir; onun kodu veya öğrenme modeli kullanılmaz.

## 11. Tüm sohbetler ve kodlama ajanları için kalıcı kurallar

- Hocanın PDF yönergesi §§4–8, 11–12: hazır bir uygulamayı çalıştırmak yeterli değildir; dış bağımlılık, yeniden kullanılan kod ve kaynaklar açıklanmalı, gerçek deneyler yürütülmeli, iki öğrenci uygulamanın tamamını savunabilmelidir. Temel teknik sorularda yeterli anlayış gösteremeyen öğrenci bireysel olarak 0 alır.
- ID17 kapsamı MATLAB ve klasik görüntü işleme: preprocessing, thresholding, morphology, Gabor, GLCM, kusur konumu/alanı, precision/recall/F1/IoU. YOLO, CNN, hazır/pretrained derin öğrenme modeli, hazır uçtan uca detektör veya komple kopya repo yok. Python uygulama bağımlılığı, GUI, gereksiz framework ve class yok.
- Basit fonksiyon, açık döngü/matris işlemleri, anlamlı İngilizce ad ve kısa İngilizce yorumlar kullan. Temel MATLAB/Toolbox işlevleri ancak ders kuralları izin veriyorsa kullanılabilir; Gabor/GLCM dahil önemli hazır fonksiyonların matematiksel karşılığını ve görevini açıklayın. Ana algoritma mantığı açıkça uygulanmalı. Yazılı yönergede tüm Toolbox fonksiyonlarının genel yasağı yoktur; hocanın sözlü ek kısıtları ve AI politikası ayrıca teyit edilmeden izin varsayılmasın. AI kullanımını gizlemeyin; gerçek katkıları ve yardımın kapsamını doğru kaydedin.
- Her prompt öncesi `PROJECT_PLAN.md`, README, ilgili config, dosyalar ve üye notunu oku; aktif dalı doğrula. Son değişiklikleri görmeden eski varsayımlarla kod yazma. Yalnız görev kapsamındaki dosyaları değiştir; imza/config/manifest sözleşmesini koru, ortak değişiklikleri bildir. Otomatik commit/push/merge yapma.
- Her aşamada gerçek MATLAB doğrulaması veya çalıştırılamadı açıklaması, tam komutlar, beklenen ve gerçek sonuçlar, açık sorunlar, kaynaklar ve önerilen commit mesajı ver. Her modülde not dosyasına fonksiyonların işlevini, girdisini, çıktısını, önemli parametreleri, neden seçildiğini ve testlerini yaz. Test sonuçları veya katkı uydurulmaz.

## 12. Teknik çalışma rehberi (P09'da tamamlanacak)

Zeynep ve Duhan her paket sonunda kendi `docs/zeynep_notes.md` ve `docs/duhan_notes.md` dosyasında kod ve çalışma notlarını biriktirir. P09'da bunları birlikte `docs/technical_study_guide.md` dosyasına birleştirin. İstenirse PDF çıktısı da alınır. Bu dosya raporun yerine geçmez; sunum ve soru-cevap öncesi kişisel teknik tekrar rehberidir. Her modül için dosya, amaç, algoritma adımları, matematik, fonksiyon imzası, girdi/çıktı tipi, MATLAB built-in işlevleri, parametrelerin birimi ve etkisi, karar gerekçesi, çalıştırma komutu, gerçek örnek sonuç, hata durumları, sınırlar ve olası hoca soruları kaydedilir. İki üye diğerinin modüllerini de çalışır ve açıklayabilir olmalı.

| P02 komutu/fonksiyonu | Görevi ve neden kullanılır |
|---|---|
| `addpath(fullfile(pwd,'experiments'))` | MATLAB arama yoluna deney klasörünü ekler; proje kökünden çalıştırılır. |
| `manifest = prepareDataset()` | Yerel veriyi doğrular, koşullar sağlanırsa manifest üretir ve table döndürür. Şu an gerçek veri için hata veriyor; P02-R bekleniyor. |
| `head(manifest)` | Başarılı çağrı sonrası tablonun ilk satırlarını gösterir; yol ve split kontrolü yapılır. |
| `height(manifest)` | Başarılı çağrı sonrası kabul edilen görüntü sayısını gösterir; ham sayıyla karıştırılmaz. |
| `dir`, `imfinfo`, `imread` | Sırasıyla dosya listeleme, görüntü üstverisi ve piksel okuma; alfa/palet gerekiyorsa ayrı çıktılar okunur. |
| `regexp`, `fullfile` | Dosya adından kodları ayırır ve taşınabilir dosya yolları oluşturur. |
| `rng`, `randperm` | Sabit tohumla tekrar üretilebilir rastgele sıralama sağlar. |
| `table`, `writetable` | Katalog sütunlarını oluşturur ve CSV olarak yazar. |

## 13. Duhan'a ve yeni sohbete devir özeti

- Tamamlandı: repo ve P01; P02 doğrulayıcı kodu ve sentetik testi. Gerçek AFID doğrulaması geçmedi. Manifest ve deneyler yok, P02 commit/push/merge yapılmadı. P01 push/merge durumunu kontrol edin.
- Zeynep'in hemen sonraki işi: P02-R. Duhan geldiğinde aynı veri klasörlerini kurup ortak kodu/manifesti doğrular, ardından P03 (preprocessing, baseline, morphology) ve P07 (entegrasyon) görevlerini üstlenir. Zeynep P04/P05/P06 ve deney betiğinden sorumlu kalır. Yeni görev değişikliği yapılırsa bu tablo ve gerçek katkı notları güncellenir; P02-R henüz tamamlanmış sayılmaz.
- Ajan prompt sırası: P02-R → P03 ve P06 paralel → P04/P05 → P07 → P08 → P09. P03/P06 sentetik örneklerle P02-R sırasında da başlayabilir. Test verisi parametre seçimi için kullanılmaz.
- Yeni sohbete bu planı ve son ajan/MATLAB çıktısını verin. Ajan mevcut repo dosyalarını incelemeden yeni bir aşama başlatmasın. Bu planı kökte `PROJECT_PLAN.md` adıyla saklayın; yeni ilerleme ve kesin kararlar eklendikçe iki üye aynı sürümü kullansın.
