# CENG471 | ID17 – Proje geliştirme planı

**Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques**  
Zeynep Gerçekdoğan & Duhan Demir · 6 Aralık 2026  
**Resmî teslim: 17 Aralık 2026 · Ekip içi bitiş: 16 Aralık**

## 1. Hedef ve güncel çalışma takvimi

**Başlangıç durumu:** Henüz kod, repo ve veri hazırlığı yapılmadı. Öncelik çalışan MATLAB uygulaması; rapor için gerçek deney kanıtları geliştirme sırasında biriktirilecek. Sunum provası en sona kalacak, ancak her modül yazılırken ne yaptığı öğrenilecek.

**Minimum ürün:** Kumaş görüntüsü → ön işleme → seçilen baseline, Gabor veya GLCM yöntemi → hata maskesi → morfolojik temizlik → kusur konumu ve alanı → sonuç görselleştirme. Ayrı deney akışı gerçek maskelerle sonuçları karşılaştıracak. Klasik görüntü işleme kullanılacak; hazır derin öğrenme modeli, YOLO veya karmaşık GUI yok. App Designer ve hibrit yöntem ancak zaman kalırsa.

| Tarih | Zeynep | Duhan | Birlikte kabul kriteri |
|---|---|---|---|
| 6 Ara | Repo, ortak arayüz, ilk iskelet | Daveti kabul, MATLAB/Toolbox, veri indirme | İki bilgisayarda repo erişimi |
| 7 Ara | Gabor ilk sürüm | Veri manifesti, ön işleme, baseline | Bir kusurlu örnekte ilk gerçek maske |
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

**İlk commit (Zeynep):** Aşağıdaki iskelet, `.gitignore`, `PROJECT_PLAN.md` (bu MD'nin kopyası), veri klasörü açıklaması ve ortak fonksiyon sözleşmesi. Duhan bunun `main` dalına birleşmesini beklemeden yerel veri hazırlığını yapabilir. İskelet birinci PR ile birleştikten sonra ikiniz geliştirmeye başlayın.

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
|   `-- ground_truth/       [local]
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
    |-- report/            [final PDF]
    `-- presentation/      [slides]
```

**`.gitignore` başlangıcı:** `dataset/defective/`, `dataset/non_defective/`, `dataset/ground_truth/`, `results/calibration/`, `results/figures/`, `results/metrics/`, `*.asv`, `*.autosave`, `.DS_Store`, `.env`. Her biri ayrı satır. Büyük ham veri ve geçici çıktılar yerel kalır. Manifest, README, kod ve kaynak notları Git'te tutulur. Final sonuçları lisans uygunsa teslim paketine manuel ekleyin.

**Git kuralı:** `main` her zaman çalışan sürüm olsun. Her iş için ayrı kısa dal açın (`feat/zeynep-gabor`, `feat/duhan-baseline` vb.). Ajan yalnızca ilgili dal ve atanmış dosyalarda çalışsın. Commit → push → Pull Request → diğer üye kontrolü → merge. Ortak dosyaları aynı anda değiştirmeyin.

```bash
git switch main
git pull --ff-only
git switch -c feat/zeynep-gabor
# Dosyalari duzenle, MATLAB'da dene, git diff ile kontrol et.
git add src/detectGabor.m
git commit -m "Implement Gabor defect detection"
git push -u origin feat/zeynep-gabor
```

GitHub'da Compare & pull request ile PR açın; birleşince `main` dalına dönüp `git pull --ff-only` yapın. Duhan kendi dal adını ve dosyalarını kullanır. Çakışma varsa diğerinin kodunu ezmeden birlikte çözün.

## 4. Duhan'ın sorumlulukları – veri, baseline ve entegrasyon

Duhan temel tespit yönteminin ve veri girişinden kullanıcı çıktısına kadar çalışan sistemin sahibi. Baseline dışındaki yöntemlerin entegrasyonu ortak arayüz üzerinden yapılacak.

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

**Duhan'ın teknik teslimi:** 7–8 Aralık'ta baseline ve veri hazırlama; 9 Aralık'ta main, ortak tespit akışı ve görselleştirme; 10–12 Aralık'ta baseline deneyleri ve karşılıklı kod incelemesi. Rapor: dataset/preprocessing/baseline/implementation ve kendi deneyleri. Zeynep'in metriklerini gerçek örneklerle çalıştırır.

## 5. Zeynep'in sorumlulukları – doku tespiti, alan ve değerlendirme

Zeynep Gabor ve GLCM algoritmalarından, ortak alan ölçümü ve deneylerin karşılaştırılabilirliğinden sorumlu. Duhan'ın veri hazırlama/ön işleme çıktısına bağımlı; başlangıçta sentetik örnekle bağımsız geliştirebilir.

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

**Manifest sözleşmesi:** `image_id,image_path,mask_path,fabric_type,is_defective,split`. Bağıl yollar repo kökünden, `split` = `dev` veya `test`; doğrulanmış kusursuz görüntüde maske yolu boş ve gerçek maske tümüyle false; kusurlu görüntüde eksik maske hata olarak raporlanır. Gerçek maske tespit algoritmasına girdi olmaz.

## 7. Veri hazırlama, deneyler ve doğrulama

### 7.1 Veri seti ve ayrım (Duhan)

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

Her prompt tek bir görev paketi oluşturacak; ajan bütün projeyi bir defada yazmayacak. Repo ve veri dosyaları henüz oluşturulmadı. Ajanın MATLAB çalıştırma imkânı yoksa bunu açıkça bildirmesini, çalıştırma komutunu ve beklenen kontrolü vermesini isteyeceğiz; gerçek testi siz yapacaksınız.

| Paket | Sorumlu | Ajanın yapacağı iş |
|---|---|---|
| P01 | Zeynep | Repo iskeleti, Git kuralları, config ve fonksiyon sözleşmesi |
| P02 | Duhan | Veri inceleme, manifest ve geliştirme/test ayrımı |
| P03 | Duhan | Ön işleme, baseline ve son işlem |
| P04 | Zeynep | Gabor ve normal doku kalibrasyonu |
| P05 | Zeynep | Yerel GLCM ve referans kalibrasyonu |
| P06 | Zeynep | Alan analizi, metrikler ve birim testleri |
| P07 | Duhan | runDetection, main, görselleştirme ve entegrasyon testi |
| P08 | İkisi | Toplu deney betiği (Zeynep), koşular ve çıktı denetimi (ikisi) |
| P09 | İkisi | README, kaynaklar, rapor kanıtları ve teslim denetimi |

P02 ve P03 ile P04/P05 paralel yürüyebilir; referans kalibrasyonu gerçek manifestten sonra doğrulanır. P06 bağımsızdır. P07 ortak arayüzler tamamlanınca; P08 tüm yöntemler çalışınca başlar. Her promptta mevcut dosyaları ve imzaları oku, yalnız atanmış dosyaları değiştir, hazır derin öğrenme kullanma, bağımlılık eklemeden bildir, test et veya test edilemediğini yaz, değişiklikleri ve kaynakları açıkla. PR incelemeden merge etme.

### Hocanın şartları ve final paketi

- [ ] Problem, araştırma soruları, ölçülebilir başarı kriterleri, literatür karşılaştırması ve kaynak gösterimi.
- [ ] Algoritmaların teori/matematik, parametre ve koddaki karşılıkları; veri kaynağı, hazırlığı, deney ayrımı.
- [ ] Çalışan kod, gerçek deney tablosu/görseller, sınırlılıklar, kurulum ve çalıştırma bilgisi; veri seti veya erişim bağlantısı.
- [ ] En az 15 sayfa PDF: kapak, özet/anahtar kelime, giriş, related work, metodoloji, dataset, implementation, experiments/results, discussion, contributions/learning outcomes, conclusion/future work, kaynakça.
- [ ] En az 10 dakika yüz yüze sunum, 5 dakika soru-cevap ve zorunlu canlı demo; iki üye de kodu ve deneyleri açıklayabilmeli. Temel teknik sorularda yeterli anlayışı gösteremeyen öğrenci bireysel olarak 0 alır.
- [ ] Bireysel gerçek katkılar, dış kaynak/yeniden kullanılan kod ve lisanslar belirtilmeli. Ajan desteğinin ders kurallarına uygunluğu kontrol edilmeli; önerileri incelemeden teslim etmeyin. Repo erişimi/son commit kimliği ve tekrar üretilebilir teslim paketi hazır olmalı.

**Dayanaklar:** CENG471 Term Project Guidelines (2026–2027, §§1–14); ID17 önceki proje yol haritası (27.11.2026). Ek doğrulama: [GitHub collaborator rehberi](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/inviting-collaborators-to-a-personal-repository), [AITEX AFID](https://www.aitex.es/afid/). Takvim, arayüzler, dosya sahiplikleri, parametre yaklaşımı ve ayrım oranları güncel ekip içi önerilerdir; kesin deney sonucu veya öğretmen şartı değildir.
