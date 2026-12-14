# MATLAB kumaş kusuru tespiti — Duhan'ın sözlü savunma kılavuzu

**Teslim güncellemesi.** Ana Improved yöntemi DualStrict olarak seçildi. Aşağıdaki eski DoG ve karşılaştırma notları tarihsel çalışmayı açıklar. Güncel matematik, MATLAB kodu, örnekler ve soru-cevap için [Türkçe DualStrict rehberini](DEV_CANDIDATES_TR.md) izleyin.

## Büyük resim

1. `raw` ham gri veya RGB görüntüdür. `H` satır, `W` sütun sayısıdır.
2. `preprocessImage` görüntüyü aynı yükseklik ve genişlikte, [0,1] aralığında gri `double` matrise dönüştürür. Gaussian yumuşatma isteğe bağlıdır.
3. Detektör `baseline`, `gabor` veya `glcm` olabilir. Her biri piksel skoru ve eşiklenmiş `rawMask` üretir.
4. Baseline yerel parlaklık farkına bakar. Gabor ve GLCM, ilgili kumaşın normal geliştirme görüntülerinden çıkarılmış referansla çalışır.
5. `runDetection` ham maskeye ortak `postprocessMask` işlevini bir kez uygular.
6. `cfg.general.useFabricROI=true` ile ortak kumaş ROI’si açılır. `runDetection`, üç yöntemde de morfolojiden sonra son maskeyi ROI ile kesiştirir. Gabor’un kendi ROI ayarı açıksa detektör ham maskede de aynı kesişimi yapar.
7. `analyzeDefects` son maskeden piksel alanı, yüzde, bağlı bileşen ve kutu bilgilerini çıkarır.
8. `evaluateMetrics` gerçek maske (`gt`) sağlanmışsa en sonda tahmini onunla karşılaştırır. `gt` detektöre verilmez.
9. Kalibrasyon ve ayar seçimi `dev` içinde yapılır. `evaluateDev`, `ThresholdQuantile` verilirse normal kalibrasyon görüntülerinden yöntem ve kumaş başına eşik seçer. Ayrılmış `test` kümesi sabit ayarlarla nihai değerlendirmeye ayrılır.
10. Kodun bir sentetik kontrolü geçmesi, gerçek kumaşta iyi sonuç aldığı anlamına gelmez. [Geliştirme kaydı](duhan_notes.md#2026-12-12--first-development-comparison-no-tuning)

Satır numaraları bu kılavuz hazırlanırken okunan kaynaklara aittir. Fonksiyon tablolarında ilk satır çağrıyı, ikinci satır beklenen sonucu gösterir. Küçük örneklerdeki sayılar formülleri anlatmak için elle seçilmiştir. Kaydedilmiş proje ölçümleri ayrıca kaynak gösterilerek belirtilir.

## `src/runDetection.m`

### 1. Bu dosya neden var?

Tek görüntü için ortak işlem sırasını yürütür. Bunun sayesinde yöntem değişse de giriş, son maske ve alan hesabı aynı sözleşmeye uyar.

### 2. Girdi / çıktı

`raw` ön işlemenin kabul ettiği H×W gri veya H×W×3 RGB görüntüdür. `method` bir satır `char` veya eksik olmayan skaler `string` değeridir. `cfg` ayar yapısıdır. `ref`, baseline için tam olarak `[]`, diğer yöntemler için ilgili kumaşın tek referansıdır. `result` içinde H×W `processed` (gri `double`, [0,1]), sayısal H×W `score`, logical H×W `rawMask` ve `mask`, `stats` yapısı, saniye cinsinden `runtimeSec` ve `char` türünde `method` bulunur.

### 3. Algoritma adım adım

1. Satır 4–18, `method` değerini `char` yapar, izinli üç yazımı kontrol eder, baseline referansını ve GLCM işlevinin erişilebilirliğini denetler.
2. Satır 20–24, `imageSize` olarak ilk iki boyutu kaydeder, `timer` başlatır, `preprocessImage` çağrısından sonra H×W boyutunu doğrular.
3. Satır 25–35, seçilen detektörden `rawMask` ve `score` alır. Yerel `assertMask` (56–61) logical türü ve boyutu denetler. Skor için sayısal tür ve boyut kontrol edilir.
4. Satır 37–48, ham maskeyi bir kez temizler. Varsa `cfg.general.useFabricROI` değerini skaler `logical` olarak doğrular. Ortak ROI açıksa veya Gabor’un kendi ROI ayarı etkinse ön işlenmiş görüntüden ROI çıkarıp `mask & roi` alır.
5. Satır 49–53, son maskeyi ölçer, süreyi durdurur ve alanları `result` yapısında birleştirir.

### 4. Matematik

`final = postprocessMask(rawMask, cfg)`. Ortak ROI veya Gabor dalında Gabor’a özgü ROI açıksa `final = final & roi`. Örneğin bir temiz maske satırı `[1 1 0]`, ROI satırı `[1 0 1]` ise son satır `[1 0 0]`. Süre `toc(timer)` ile ön işleme, detektör, son işlemler ve alan hesabını kapsar.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `ischar`, `isstring`, `isrow`, `isscalar`, `ismissing`, `char` metnin türünü, biçimini ve eksik değerini ayırt eder. | `[ischar('glcm'), isstring("glcm"), isrow('glcm'), isscalar("glcm"), ismissing("glcm")]`<br>→ `[1 1 1 1 0]`; `char("glcm")` → `'glcm'`. |
| `ismember` izinli kümede arar. `strcmp` yazımı büyük/küçük harfe duyarlı karşılaştırır. | `ismember('glcm', {'baseline','glcm'}); strcmp('Baseline','baseline')`<br>→ sırasıyla `true`, `false`. |
| `isequal` boyutları ve boş referansı karşılaştırır. `size(A,dim)` RGB kanal eksenini dışarıda bırakmaya yarar. | `A=zeros(2,4,3); isequal([size(A,1),size(A,2)],[2 4])`<br>→ `true`. |
| `exist(...,'file')` MATLAB yolundaki dosyayı arar. `isfield` isteğe bağlı ROI alanını kontrol eder. | `exist('ornek_bulunmayan_islev','file'); isfield(struct('x',1),'x')`<br>→ ilki dosya yoksa `0`, ikincisi `true`. |
| `isnumeric`, `islogical` skor ve maske türlerini ayırt eder. `struct` ad-değer çiftlerinden sonuç oluşturur. | `R=struct('mask',true,'score',1); [islogical(R.mask),isnumeric(R.score)]`<br>→ `[1 1]`. |
| `tic`, `toc` aynı zamanlayıcıyla geçen saniyeyi ölçer. | `t=tic; s=toc(t)`<br>→ ölçüme bağlı skaler saniye değeri. |
| `assert` sözleşme bozulursa, `error` seçilen hata yolunda işlemi keser. Kimlik, hatayı ayırt eder. | `assert(false,'demo:BadSize','Boyut');`<br>→ `demo:BadSize`; `error('demo:BadMethod','Yöntem')` → `demo:BadMethod`. |

### 6. Parametreler ve etkileri

`method` detektörü seçer. Pencere, adım, gri seviye ve eşik ilgili detektörde kullanılır. `cfg.postprocessing` son maskeyi ve dolayısıyla alanı etkiler. `cfg.general.useFabricROI` üç yöntem için son maske kesişimini açar. Gabor’da `cfg.gabor.useFabricROI` bu kesişimi kendi başına da açabilir ve detektörün ham maskesi ile referans politikasını belirler.

### 7. Sınırlılıklar / bilinen sorunlar

Skor doğrulaması şekil ve sayısal türle sınırlıdır. Sonluluk kontrolü gibi kurallar ilgili detektördedir. Ortak ROI kesişimi son maskeye uygulanır ve skor haritası tam görüntü boyutunda kalır. Ölçülen süreye dosyadan okuma, çizim ve kalibrasyon dahil değildir.

### 8. Hoca soruları

- **Neden `rawMask` ve `mask` ayrı?** Eşikleme sonucunu ve temizlik/ROI sonrasını ayrı incelemek için.
- **Ground truth nerede kullanılır?** Bu işlev onu almaz. Maskeler sonradan karşılaştırılır.
- **ROI neden morfolojiden sonra uygulanır?** Özellikle kapama, ROI sınırının dışında piksel üretebilir. Son kesişim bu pikselleri eler.
- **`'Baseline'` çalışır mı?** Hayır. Kabul edilen ad `'baseline'`.
- **`stats` hangi maskeden?** ROI varsa kesişimden sonra kalan son maskeden.

## `src/visualizeResults.m`

### 1. Bu dosya neden var?

Tek görüntüde işlem aşamalarını ve varsa gerçek maskeyle piksel karşılaştırmasını gösterir.

### 2. Girdi / çıktı

`raw` gri veya RGB görüntüdür, `result` boru hattı çıktısıdır. `gt` ya `[]` ya da son maskeyle aynı H×W boyutlarında logical gerçek maskedir. Dönüş değeri yoktur. Bir figür açılır.

### 3. Algoritma adım adım

1. Satır 4–8, `original = im2double(raw)` ile görüntüyü gösterime hazırlar. `gt` boş değilse `evaluateMetrics(result.mask,gt)` çağrılır.
2. Satır 10–32, figürü ve `tiledlayout` düzenini kurar. İlk beş panel orijinal, ön işlenmiş, skor, ham maske ve son maskedir. `imshow(result.score,[])` skorun kendi gösterim aralığını kullanır.
3. Satır 34–37 ve 55–62, kırmızı RGB katmanını `AlphaData = 0.5 * double(mask)` ile orijinal görüntü üzerine bindirir.
4. Satır 39–51, varsa GT ve karşılaştırma panellerini ekler. `cat(3,fp,tp,fn)` ile FP kırmızı, TP yeşil, FN mavi olur. TN'de katman saydamdır.
5. Satır 64–72, `metricText` içinde `NaN` değerini `n/a`, diğer değerleri üç ondalıkla yazar.

### 4. Matematik

`tp = mask & gt`, `fp = mask & ~gt`, `fn = ~mask & gt`. Seçilen pikselde gösterim rengi `0.5*orijinal + 0.5*katman`. Örnek olarak siyah `[0 0 0]` üzerine yeşil TP `[0 1 0]` gelirse sonuç `[0 0.5 0]` olur. Maskenin dışında alfa sıfırdır.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `im2double` tamsayı görüntüyü ölçekler. `isempty` GT paneli koşulunu belirler. | `im2double(uint8([0 255])); isempty(false(2))`<br>→ `[0 1]`; `false` (maske var, ön planı boş). |
| `figure` pencere açar. `Name` başlık, `NumberTitle='off'` numarayı kaldırır. `colormap`, `gray(n)` gri palet ayarlar. | `f=figure('Name','Örnek','NumberTitle','off'); colormap(f,gray(2))`<br>→ adlı figür, siyah ve beyaz palet satırları. |
| `tiledlayout`, `nexttile` panel düzenini ve sonraki ekseni oluşturur. `compact` aralıkları daraltır. | `t=tiledlayout(f,1,2,'TileSpacing','compact'); ax=nexttile(t);`<br>→ ilk panelin ekseni `ax`. |
| `imshow` görüntüyü hedef `Parent` eksenine çizer. `[]` matris min/max değerlerini gösterim uçlarına koyar. | `imshow([2 4],[],'Parent',ax)`<br>→ solda siyah, sağda beyaz. |
| `title` başlık yazar. Hücre dizisi çok satırlı başlık verir. | `title(ax,{'Üst','Alt'})`<br>→ iki satır. |
| `cat` üçüncü eksende RGB düzlemlerini birleştirir. `ones`, `zeros`, `size` her düzlemi maske boyutunda kurar. | `M=false(2); C=cat(3,ones(size(M)),zeros(size(M)),zeros(size(M))); size(C)`<br>→ `[2 2 3]`, her piksel kırmızı. |
| `hold` taban çizimini korur. `image` RGB katmanını piksel bazlı `AlphaData` ile ekler. `double` maskeyi sayıya çevirir. | `hold(ax,'on'); image(ax,C,'AlphaData',0.5*double(logical(eye(2)))); hold(ax,'off');`<br>→ yalnız köşegen piksellerde yarı saydam kırmızı. |
| `isnan` tanımsız değeri bulur. `sprintf` değeri ekrana basmadan metin olarak biçimler. | `isnan(NaN); sprintf('%.3f',2/3)`<br>→ `true`; `'0.667'`. |

### 6. Parametreler ve etkileri

`gt=[]` ile 3×2, GT verilirse 4×2 panel vardır. Alfa kodda sabit 0.5'tir. Pencere, adım, gri seviye ve eşik değişimleri önce `result` değerlerini değiştirir. Görselleştirici bu ayarları yeniden uygulamaz.

### 7. Sınırlılıklar / bilinen sorunlar

Skor panelinin min/max ölçeği görüntüye özgüdür. İki figürde aynı gri ton farklı skorları gösterebilir. Bir panelin görünür olması maskenin doğruluğunu kanıtlamaz. Bölge kutuları bu figürde çizilmez.

### 8. Hoca soruları

- **Mavi alan nedir?** GT'de kusurlu, tahminde arka plan olan FN pikselleri.
- **GT tamamen `false` ise paneller çıkar mı?** Evet. Boyutlu bir maske, bütün elemanları false olsa bile boş dizi sayılmaz.
- **`imshow(score,[])` skoru değiştirir mi?** Gösterim ölçeğini ayarlar. Skor matrisi aynı kalır.
- **Neden `n/a` görülebilir?** Metrik paydası sıfırsa hesaplanan değer `NaN` kalır.
- **Neden orijinal panel RGB olabilir?** `im2double(raw)` kanal sayısını korur. Gri dönüşüm ön işleme panelindedir.

## `main.m`

### 1. Bu dosya neden var?

Tek görüntülük demoyu başlatır. Dosya yollarını ve kumaş referansını çözer, tespit sonucunu yazdırır ve gösterir.

### 2. Girdi / çıktı

`main(imagePath, method, testPermission)` isteğe bağlı argümanlar alır. `imagePath` depo içi bağıl yol metni, `method` yöntem adı, `testPermission` gerekirse `"allowTest"` olur. Argümansız çağrı ilk kusurlu dev satırını ve varsayılan baseline'ı seçer. Dönüş değeri yoktur. Konsola saniye, piksel alanı, alan yüzdesi ve bileşen sayısı yazılır, figür açılır.

### 3. Algoritma adım adım

1. Satır 4–11, dosyanın konumundan `repoRoot` bulur. `config` ve `src` yolunu ekler, `onCleanup` ile eski yolu geri yükleyecek işlem kurar. `nargin < 2` ise `cfg.general.defaultMethod` seçilir.
2. Satır 13–16, `manifest.csv` okur. Kimlik, yollar, kumaş kodu ve split metindir. `is_defective` türünü bu dosya açıkça sabitlemez. Kod onu 1 ile karşılaştırır.
3. Satır 18–39, argümansızsa ilk kusurlu dev satırını seçer. Aksi halde `relativeImagePath` (93–127) ayraçları birleştirir, boş ve `.` parçalarını atlar, `..` için bir üst parçaya döner. Depo kökünün üstüne çıkma, başta slash, iki nokta ve boş yol hata verir. Windows'ta `strcmpi`, diğer sistemlerde birebir eşitlik kullanılır. Eşleşen `test` satırında uyarı verilir ve üçüncü argüman kontrol edilir.
4. Satır 41–78, `ref=[]` ile başlar. Gabor veya GLCM için ilgili MAT dosyasının varlığına ve manifest satırına bakar. MAT'ten ilgili değişkeni yükler, `fabricType` ile ilk eşleşen tek referansı alır.
5. Satır 80–90, `raw` okur, tespiti yürütür ve özet yazdırır. Sonra varsa `mask_path` dosyasını okuyup `logical` yapar ve görselleştirir.

### 4. Matematik

Tespit hesabı `runDetection` içindedir. Burada yol çözümlemesi ve ilk eşleşme seçimi vardır. Örneğin `a/./b/../c.png` yolundaki `.` atılır, `..` ile `b` geri alınır ve `a/c.png` kalır. `logical([0 2])` sonucu `[0 1]` olur. Bu, GT için sıfır ve sıfır dışı ayrımıdır.

### 5. Kullanılan MATLAB fonksiyonları

CSV, MAT ve PNG örneklerinde isimler temsili dosyalardır. Okuma örnekleri, belirtilen içerik varsa gösterilen sonucu verir.

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `mfilename('fullpath')`, `fileparts`, `fullfile` kaynak konumundan platforma uygun yol kurar. | `fileparts(fullfile('repo','main.m'))`<br>→ `'repo'`; `mfilename('fullpath')` bir işlev içinden çağrıldığında çalışan dosyanın uzantısız tam yolunu verir. |
| `path`, `addpath`, `onCleanup` arama yolunu kaydeder, genişletir ve kapsam bitince geri yükler. | `p=path; c=onCleanup(@() path(p)); addpath(tempdir);`<br>`clear c` → `p` geri yüklenir. |
| `nargin` sağlanan argüman sayısını verir. | `main()` çağrısında `nargin` → `0`.<br>`main("a.png","glcm")` çağrısında → `2`. |
| `detectImportOptions`, `setvartype`, `readtable` CSV ayarlarını çıkarır, kolon türünü sabitler ve tabloyu okur. Ayraç virgüldür. | `o=detectImportOptions('mini.csv','Delimiter',','); o=setvartype(o,'fabric_type','string');`<br>`T=readtable('mini.csv',o);` → kolon hücresindeki `01` metin olarak `"01"` kalır. |
| `find(...,1)`, `isempty` ilk eşleşmeyi bulur ve yokluğunu kontrol eder. | `find([false true true],1); isempty(find(false,1))`<br>→ `2`; `true`. |
| `replace`, `ispc`, `strcmpi` ayraçları düzeltir ve Windows eşlemesini kurar. | `replace("a\b","\","/"); strcmpi("A.png","a.png")`<br>→ `"a/b"`; `true`. `ispc` Windows'ta `true` verir. |
| `warning`, `error` uyarır veya işlemi keser. `isequal` izin metnini karşılaştırır. | `warning('demo:Test','Ayrılmış test'); isequal(string('allowTest'),"allowTest")`<br>→ uyarı ve `true`; `error('demo:Denied','İzin yok')` → `demo:Denied` hatası. |
| `isfile`, `load` MAT dosyasını denetler ve adı verilen değişkeni yapı alanına yükler. | `isfile('mini.mat'); S=load('mini.mat','x');`<br>→ dosya varsa `true`; dosyada `x=3` ise `S.x=3`. |
| `string`, `ismissing`, `strlength` metne dönüştürür, eksik değeri ve uzunluğu sorgular. | `s=string('01'); [ismissing(s),strlength(s)]`<br>→ `[0 2]`. |
| `imread`, `logical` dosyadan görüntü okur, GT'nin sıfır dışı piksellerini `true` yapar. | `A=imread('mini.png'); M=logical(A);`<br>→ gri piksel satırı `[0 255]` ise `M=[0 1]` logical. |
| `fprintf` ölçüleri konsola biçimli basar. | `fprintf('%d px (%.3f%%)\n',2,12.5)`<br>→ `2 px (12.500%)` ve satır sonu. |
| `ischar`, `isrow`, `isstring`, `isscalar` yolun metin biçimini kontrol eder. | `[ischar('a'),isrow('a'),isstring("a"),isscalar(["a" "b"])]`<br>→ `[1 1 1 0]`. |
| `startsWith`, `contains` mutlak yol işaretlerini arar. | `[startsWith("/a","/"),contains("C:/a",":")]`<br>→ `[1 1]`. |
| `split`, `strings`, `size`, `numel`, `join` parçaları ayırır, saklama dizisini ayırır ve yeniden birleştirir. | `p=split("a/b","/"); k=strings(size(p)); k(:)=p;`<br>`[numel(k),strlength(join(k,"/"))]` → `[2 3]`, birleşen metin `"a/b"`. |

### 6. Parametreler ve etkileri

`method` ve `imagePath` işlenecek detektörü ve örneği belirler. `testPermission` yalnız manifestte test olarak eşleşen satırın geçiş iznidir. `main` ayarları `defaultConfig` içinden alır. Pencere, eşik, adım, gri seviye ve referans uyumu bu ayarlara ve açılan MAT dosyasına bağlıdır.

### 7. Sınırlılıklar / bilinen sorunlar

Test kontrolü **manifestte eşleşen yola** dayanır. Manifestte bulunmayan geçerli bağıl yol baseline’a gidebilir ve GT’siz gösterilir. Doku yöntemleri kumaş satırı ve uyumlu yerel MAT gerektirir. Normal satırın `mask_path` alanı boşsa bu demoda GT `[]` kalır. `evaluateDev` normal örneğe tümü `false` bir gerçek maske verir. `main`, Gabor için `gaborReference.mat`, GLCM için `glcmReference.mat` açar. Ortak ROI ve kumaşa özel kantil eşikleri `evaluateDev` deneyinde seçenek olarak sunulur. [Proje planı, §4 ve §7](../PROJECT_PLAN.md)

### 8. Hoca soruları

- **`main()` hangi görüntüyü seçer?** Manifest sırasındaki ilk `dev` ve `is_defective == 1` satırını.
- **Kumaş kodunu neden metin okuyoruz?** `"01"` gibi kodun başındaki sıfırı ve kimliğini korumak için.
- **Test görüntüsüyle eşik seçebilir miyiz?** Hayır. `allowTest` son değerlendirme çağrısına izin verir. Ayar seçimi dev içindedir.
- **Referans nereden seçiliyor?** Yöntemin MAT dosyasından, manifestteki `fabric_type` ile ilk eşleşen eleman.
- **GT görüntüsü ne zaman okunur?** `runDetection` döndükten sonra.
- **`onCleanup` neden var?** Fonksiyon hata ile sonlansa da eklenen MATLAB yolları kapsam sonunda geri alınır.

## `src/extractGLCMFeatures.m`

### 1. Bu dosya neden var?

GLCM, gri seviye eş oluşum matrisidir. Dosya her yerel pencerede belirli uzaklık ve yönlerde hangi gri seviye çiftlerinin ne sıklıkta görüldüğünü sayar ve bunları dört doku özelliğine indirger.

### 2. Girdi / çıktı

`I`, H×W, [0,1] aralığında, gerçek, sonlu, boş olmayan, seyrek olmayan `double` matristir. `w`, `s`, `L` pozitif tamsayı değerli sayılar, `offsets` K×2 tamsayı değerli `[dr dc]` matrisidir. H ve W en az w olmalıdır, her ofset bileşeninin mutlak değeri w'den küçüktür. `windowFeatures`, pencere satırı sayısı × pencere sütunu sayısı × 4 boyutlu `double` dizisidir. Son boyutun sırası `contrast`, `correlation`, `energy`, `homogeneity`. `starts.rowStarts` ve `starts.colStarts` birden başlayan pencere koordinatlarıdır. Tam aritmetikte contrast [0,(L−1)^2], correlation [−1,1], energy [1/L²,1], homogeneity [1/L,1] sınırları içindedir. Bunlar aşağıdaki formüllerden gelen sınırlardır. Sonlu duyarlıkta ayrıca kırpma yapılmaz.

### 3. Algoritma adım adım

1. Satır 5–23, görüntü ve ayarları doğrular. `w`, `s`, `L`, `offsets` hesap için `double` yapılır.
2. Satır 25–31, görüntüyü bir kez `q` seviyelerine nicemler. `windowStarts` (88–96) son başlangıç `lengthPx-w+1` dizide yoksa ekler. `ndgrid` bütün pencere başlangıçlarını kurar. Sütun öncelikli doğrusal başlangıç indisi `top + (left-1)*imageHeight` olur.
3. Satır 33–41, `(i-1)*L+j` çift kodlama düzenine göre ters çiftin indisini `transposeCode` içinde hazırlar. Kontrast ve homojenlik ağırlıklarını önceden oluşturur.
4. Satır 43–57, her ofset için `pairCodes` görüntüsü kurar. `validRows` ve `validCols` görüntü dışına çıkmayı önler. `localRows` ve `localCols` ayrıca iki pikselin de **aynı** pencere içinde kalmasını sağlar. `pairOffsets` bu yerel konumları görüntü adımı `imageHeight` ile doğrusal indise çevirir.
5. Satır 58–65, en fazla 256 pencereyi bir grupta toplar. `bins` her pencereye ayrı L² kutu verir. `accumarray` sayımları yapar. `counts + counts(transposeCode,:)` simetriyi kurar. Toplam sayım iki katına çıktığından `2*pairCount` ile bölünür.
6. Satır 66–80, yön başına dört özelliği hesaplar. Korelasyon için `marginal`, `centered`, `variance` ve `covariance` kullanılır. `variance > 0` için bölme yapılır, diğer halde korelasyon 1 kalır.
7. Satır 84–85, özellikleri yön sayısına böler ve pencere ızgarasına geri yerleştirir. Yön matrislerini önce birleştirmek, özellikle enerji için farklı bir işlem olur.

### 4. Matematik

- `q = min(floor(I*L)+1,L)`. `I=1` en son seviyeye kırpılır.
- Ofset `[dr dc]` için pencere başına geçerli sıralı çift sayısı `pairCount = (w-abs(dr))*(w-abs(dc))`.
- `p(i,j) = (C(i,j)+C(j,i))/(2*pairCount)`, burada `C` yönlü çift sayımı.
- `contrast = sum p(i,j)*(i-j)^2`, `energy = sum p(i,j)^2`, `homogeneity = sum p(i,j)/(1+abs(i-j))`.
- `m(i) = sum_j p(i,j)`, `mu = sum_i i*m(i)`, `variance = sum_i m(i)*(i-mu)^2`. Simetri nedeniyle iki eksen aynı marjinale sahiptir. `covariance = sum p(i,j)*(i-mu)*(j-mu)`. `correlation = covariance/variance`, varyans sıfırsa 1.

**Elle 4×4, dört gri seviye.** `L=4`, `w=4` ve tek ofset `[0 1]` alalım. Dört satırın her biri `[0 0.25 0.5 0.75]`. Nicemlenince dört satırın her biri `[1 2 3 4]` olur. Her satır sırayla (1,2), (2,3), (3,4) çiftlerini verir. Toplam 12 yönlü çift vardır. `C` içinde bu üç hücrenin her biri 4, diğer hücreler 0'dır. Simetrik toplamda ters yöndeki üç hücreye de 4 gelir. Dolayısıyla 24'e bölünce altı hücrenin her biri `1/6` olur.

- Her sıfır dışı hücrede `abs(i-j)=1`. `contrast = 6*(1/6)*1^2 = 1`.
- `energy = 6*(1/6)^2 = 1/6`.
- `homogeneity = 6*(1/6)/(1+1) = 1/2`.
- Marjinal `[1/6 1/3 1/3 1/6]`, ortalama `5/2`, varyans `11/12`. Kontrast `2*variance-2*covariance=1` olduğundan kovaryans `5/12` ve korelasyon `5/11` olur. Bu örnek dört seviyeyi kullanır. `tests/testGLCM.m:39–47` ayrıca iki seviyeli bir elle sayım içerir.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `validateattributes`, `mfilename` tür, şekil, aralık ve değeri denetler. Fonksiyon adı hata bağlamıdır. | `validateattributes(4,{'double'},{'scalar','integer','positive'},mfilename,'L')`<br>→ başarılı, çıktı yok. |
| `double`, `size`, `numel` türü ve eksen/eleman sayısını verir. | `A=double(uint8([1 2 3])); [size(A,1),size(A,2),numel(A)]`<br>→ `[1 3 3]`. |
| `any`, `abs`, `error` ile izin dışı ofset bulunur ve hata üretilir. `(:)` tüm hücreleri sütuna açar. | `any(abs([0; -4])>=4)`<br>→ `true`; `error('demo:Offset','Ofset büyük')` → `demo:Offset`. |
| `floor`, `min`, `max` seviye nicemleme, kenar ve grup sınırlarını belirler. İki girdili `min/max` eleman bazında çalışır. | `min(floor([0 0.5 1]*4)+1,4); max(1,1-(-1))`<br>→ `[1 3 4]`; `2`. |
| `ndgrid` satır ve sütun koordinatlarının bütün birleşimlerini kurar. İlk giriş en hızlı değişen eksendir. | `[R,C]=ndgrid([1 3],[2 4]); [R(:) C(:)]`<br>→ `[1 2;3 2;1 4;3 4]`. |
| `reshape` sütun öncelikli sırayı korur. `[]` o boyutu eleman sayısından çıkarır. | `reshape([1 2;3 4],1,[])`<br>→ `[1 3 2 4]`. |
| `zeros`, `ones` biriktirme tamponunu ve korelasyonun başlangıç değerini kurar. | `zeros(2,1); ones(1,2)`<br>→ `[0;0]`; `[1 1]`. |
| `accumarray` kutu indislerinde değer toplar. Burada her çiftin katkısı 1, hedef uzunluk `L^2*grup_pencere_sayısı`. | `accumarray([1;3;3],1,[4 1])`<br>→ `[1;0;2;0]`. |
| `sum(...,dim)` olasılık ve moment toplamlarında hangi eksenin indirgeneceğini belirler. | `sum([1 2;3 4],1)`<br>→ `[4 6]`, her sütunun toplamı. |

`cumsum` kullanılmaz. Üretimde GLCM sayımı `accumarray` ile yapılır. `graycomatrix` ve `graycoprops` karşılaştırma için test dosyasındadır.

### 6. Parametreler ve etkileri

`w` büyüyünce daha geniş doku birlikte ölçülür. Pencereye göre küçük kusur normal doku içinde seyrelir. `s` küçülünce daha çok pencere ve örtüşme oluşur, iş artar. `s > w` ise arada penceresiz piksel kalabilir. `L` arttığında yoğunluk bölmeleri incelir, histogram boyutu `L^2` olur ve aynı sayıda çift daha çok kutuya dağılabilir. `offsetsPx` hangi komşuluğun sayıldığını belirler. Dışa doğru büyük ofsetler daha az geçerli çift bırakır. Eşik, sonraki detektörde uygulanır.

### 7. Sınırlılıklar / bilinen sorunlar

Yönlere ait ayrı özellikler ortalanınca yön bilgisi tek tek saklanmaz. Son pencere kenara eklenir, ancak `s > w` iken bunun aradaki boşlukları kapatması garanti edilmez. Girdi pencereden küçükse hata üretilir. `[0 0]` ofseti ve yinelenen ofsetler açıkça reddedilmez. Sıfır ofset aynı pikseli kendisiyle eşler. Yinelenen yön ortalamada birden fazla katkı verir.

### 8. Hoca soruları

- **GLCM ile gri seviye histogramı arasındaki fark nedir?** Histogram tek pikselleri, GLCM belirli ofsetle eşlenmiş gri seviye çiftlerini sayar.
- **Niçin hem görüntü hem pencere sınırı kontrol ediliyor?** Çift görüntüde geçerli olsa bile ikinci piksel ilgili pencerenin dışında kalabilir.
- **Matris nasıl simetrik oluyor?** Sayım matrisine transpozu eklenip toplam çift sayısının iki katına bölünüyor.
- **Düz pencere ne verir?** Tek köşegen kutuda olasılık 1. Özellik sırası ile `[0 1 1 1]`.
- **Pencere neden sonda ayrıca ekleniyor?** Adım son başlangıca denk gelmezse sağ ve alt kenara dayalı pencereyi almak için.
- **Neden yön başına özellik çıkarıp sonra ortalıyoruz?** Dört özellikli sabit bir temsil elde etmek için. Enerji gibi doğrusal olmayan özelliklerde ortalama GLCM'yi ölçmek farklı sonuç verir.

## `src/detectGLCM.m`

### 1. Bu dosya neden var?

Yerel doku özelliklerinin seçilen kumaşın normal referansından sapmasını ölçer. Pencere skorlarını piksel alanına aktarır ve ham kusur maskesini üretir.

### 2. Girdi / çıktı

`I`, çıkarıcının kabul ettiği H×W gri `double` görüntü, `cfg` ortak yapı, `ref` tek kumaşlık skaler yapıdır. `ref` içinde `fabricType` ve skaler `glcm` bulunur. `mean`, `std` gerçek ve sonlu sayısal 1×4 satırlarıdır. `std` ve skaler `scoreThreshold` negatif olamaz. Çıktı H×W logical `mask` ve eşleşen H×W negatif olmayan sonlu `double` `score` matrisidir. Skor [0,1] ile sınırlı değildir.

### 3. Algoritma adım adım

1. Satır 4–10, `required` alanlarının ve skaler yapıların mevcut olduğunu kontrol eder.
2. Satır 11–27, ROI politikalarını karşılaştırır. Varsa `cfg.general.useFabricROI` skaler `logical` olmalıdır. `true` için `"edge-plateau-v1"`, diğer durumda `"full-image"` beklenir. Eksik `ref.glcm.roiPolicy` alanı `"full-image"` sayılır. Alan bir `char` satır vektörüyse `string` türüne çevrilir. Uyuşmazlık `detectGLCM:IncompatibleReference` hatası verir. Satır 28–37, özellik sırası, pencere, adım, gri seviye sayısı, tam ofset dizisi ve `preprocessing` eşleşmesini denetler. Satır 38–42, `mean`, `std` ve `threshold` değerlerini doğrular.
3. Satır 44–52, `extractGLCMFeatures` ile `features` ve `starts` alır. `center` ve `scale` 1×1×4 olarak biçimlenir. `Z` ve üçüncü eksen boyunca `windowScores` hesaplanır. Sonlu olmayan pencere skoru hata verir.
4. Satır 54–66, pencere skorlarının piksel haritasına aktarımını açıklar ve uygular. Satır 58–66, `score` haritasını sıfırla başlatır ve örtüşen pencerelerde her pikselde `max` ile en yüksek skoru tutar.
5. Satır 67–68, `mask = score > threshold` ile ham maskeyi döndürür. Temizlik ortak boru hattındadır.

### 4. Matematik

`Z_k = abs(feature_k-mean_k)/max(std_k,1e-6)`, `windowScore = sqrt((Z_1^2+Z_2^2+Z_3^2+Z_4^2)/4)`. Bu, özelliklerin ölçeklenmiş farklarının RMS'idir (karelerin ortalamasının karekökü). Örneğin `Z=[2 0 0 0]` ile RMS 1 olur. Eşik 1 ise tek pencereyle örtülen piksel `false` kalır. Örtüşen pencerelerden birinin skoru 3 ve diğerinin 1 ise ortak piksel skoru 3 olur.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `isstruct`, `isscalar`, `isfield`, `all` tek referans ve zorunlu alanların varlığını denetler. | `S=struct('mean',0); [isstruct(S),isscalar(S),all(isfield(S,{'mean','std'}))]`<br>→ `[1 1 0]`. |
| `string`, `isequal` metinleri ve dizi sırasını karşılaştırır. | `isequal(string({'energy','contrast'}),["contrast","energy"])`<br>→ `false`. |
| `validateattributes`, `mfilename`, `error` istatistiklerin ve eşik değerinin sözleşmesini zorlar. | `validateattributes([0 1 2 3],{'numeric'},{'size',[1 4],'nonnegative'},mfilename,'std')`<br>→ başarılı, çıktı yok. `error('demo:Ref','Eksik')` → `demo:Ref`. |
| `reshape`, `double`, `max` dört özelliği 3. eksene yerleştirir ve bölme tabanını uygular. | `A=reshape(max(double([0 1 2 3]),1e-6),1,1,4); size(A)`<br>→ `[1 1 4]`; ilk eleman `1e-6`. |
| `abs`, `mean`, `sqrt` işaret bağımsız sapma ve RMS hesaplar. Üçüncü eksen özellik eksenidir. | `Z=reshape(abs([-2 0 0 0]),1,1,4); sqrt(mean(Z.^2,3))`<br>→ `1`. |
| `any`, `isfinite` bütün pencere skorlarını denetler. | `any(~isfinite([0 Inf]))`<br>→ `true`. |
| `zeros`, `size`, `numel` piksel haritasını ve pencere döngülerini kurar. `max(A,b)` her örtüşen pikselde uygulanır. | `I=zeros(2,3); S=zeros(size(I)); S(:,2)=max(S(:,2),3);`<br>→ `S=[0 3 0;0 3 0]`; `numel(S)` → `6`. |

### 6. Parametreler ve etkileri

Aynı skor haritasında eşiği yükseltmek ham maskeyi ancak küçültebilir. Bir özellikte referans `std` büyüdükçe aynı mutlak farkın katkısı azalır. Çok küçük `std` için taban `1e-6` devrededir. `w`, `s`, `L`, ofsetler veya ön işleme için eşleşen bir referans gerekir. `cfg.general.useFabricROI` değiştiğinde `ref.glcm.roiPolicy` yeni ayarla eşleşmelidir (`"full-image"` veya `"edge-plateau-v1"`). Uyumsuz ROI politikası satır 25–27’de `detectGLCM:IncompatibleReference` hatası üretir. Eşik `cfg.glcm.scoreThreshold` alanından okunur ve aynı referansla değiştirilebilir.

### 7. Sınırlılıklar / bilinen sorunlar

Kod yorumları varsayılan adım 8’de bloklu kenarı ve 32 px’lik pencereden küçük kusurların seyrelmesini belirtir. `s > w` durumunda örtülmeyen pikseller sıfır kalır. `detectGLCM` satır 11–27’de ROI politikasını doğrular ve pencere skorlarını tam görüntüde hesaplar. Ortak ROI etkinse `runDetection`, morfolojiden sonra son maskeyi ROI ile kesiştirir. İlk, tam görüntülü dev karşılaştırmasında 63 kusurlu görüntüde hiçbir kusur pikseli 3 eşiğini geçmedi ve tahmin piksellerinin %86,5’i sol veya sağ kenarın 400 px içindeydi. Kenar şeridinin referans varyansını yükseltmiş olabileceği günlükte hipotez olarak kaydedildi. [Geliştirme kaydı](duhan_notes.md#2026-12-12--first-development-comparison-no-tuning)

### 8. Hoca soruları

- **Skor olasılık mı?** Hayır. Kumaş referansına göre ölçeksiz sapma skorudur.
- **Neden standart sapma tabanı var?** Sabit özellikte sıfıra bölmeyi önlemek için.
- **Örtüşen iki pencerenin skoru nasıl birleşiyor?** Pikselde büyük olan tutulur.
- **Eşiğe eşit skor kusur mu?** Hayır. Koşul kesin `>`.
- **Pencere ayarı değişince eski referansla devam edilir mi?** Ayarlar eşleşmezse `detectGLCM:IncompatibleReference` verilir.
- **Kumaş referansını kim seçiyor?** `main` ve `evaluateDev` ilgili kumaşa ait referansı seçer. Detektör verilen yapıda `fabricType` alanının varlığını denetler.

## `experiments/calibrateGLCM.m`

### 1. Bu dosya neden var?

Her kumaş türü için normal yerel dokunun ortalamasını ve yayılımını çıkarır. Detektör bu özeti yeni pencereyi puanlamak için kullanır.

### 2. Girdi / çıktı

`cfg` ön işleme ve GLCM ayarlarını, isteğe bağlı `cfg.general.useFabricROI` bayrağını ve `cfg.glcm.referenceImageIds` listesini taşır. Çıktı 1×F `glcmReference` yapı dizisidir. Her öğede `fabricType` ve `glcm` bulunur. `glcm.mean` ve `glcm.std` 1×4’tür. `featureNames`, pencere/adım/seviye/ofset ayarları, `preprocessing`, `roiPolicy`, `referenceImageIds`, `referenceImageCount` ve `windowCount` saklanır.

### 3. Algoritma adım adım

1. Satır 5–21, süreyi başlatır, `src` yolunu geçici ekler ve ROI bayrağını doğrular. Varsayılan `"full-image"` politikası `glcmReference.mat`, etkin ROI’nin `"edge-plateau-v1"` politikası `glcmReference_roi.mat` dosyasına karşılık gelir.
2. Satır 23–46, manifesti okur (`is_defective` türü `double`), normal dev satırlarını kimliğe göre sıralar ve varsa alt kümeyi uygular. Boş, yinelenen veya normal dev dışında kimlikler reddedilir. Her dev kumaşına en az bir normal satır kalmalıdır.
3. Satır 48–79, kumaş başına seçili görüntüleri ön işler ve pencere özelliklerini `reshape(...,[],4)` ile satırlara açar. ROI açıksa `integralImage` ile her pencerede ROI dışında kalan piksel sayısını bulur ve yalnız tamamı ROI içinde olan pencereleri tutar. ROI modunda pencere boyutundan küçük görüntü atlanır.
4. Satır 80–102, pencere satırlarını birleştirir. Hiç pencere kalmazsa `calibrateGLCM:NoROIWindows` verir. Özellik başına `mean(values,1)` ve `std(values,1,1)` ile ortalama ve popülasyon standart sapmasını bulur, ayarları ve sayaçları kaydeder.
5. Satır 104–117, alt küme verilmediyse seçilen MAT dosyasını `results/calibration` altında yalnız dosya henüz yoksa yazar. Alt küme referansı dönüş değeri olarak verilir. Süre konsola yazılır.

### 4. Matematik

Bir kumaşta özellik başına `mu = sum(x_i)/N`, `std = sqrt(sum((x_i-mu)^2)/N)`. N, pencere sayısıdır. Örneğin tek özellikte bir görüntü iki pencerede `0, 2`, diğer görüntü bir pencerede `4` sağlarsa `mu=2`, `std=sqrt(8/3)`. Karşılaştırma için iki görüntüye eşit ağırlık verilse görüntü ortalamaları 1 ve 4 olur, birleşik değer `2.5` olurdu. Kod pencereye eşit ağırlık verir.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `tic`, `toc`, `fprintf` toplam süreyi ve kumaş başına sayıları raporlar. | `t=tic; fprintf('%.3f s\n',toc(t));`<br>→ üç ondalıklı, ölçüme bağlı saniye metni. |
| `mfilename('fullpath')`, `fileparts`, `fullfile` deney dosyasından iki üst yol parçasıyla kökü bulur. | `fileparts(fileparts(fullfile('repo','experiments','calibrateGLCM.m')))`<br>→ `'repo'`. |
| `path`, `onCleanup`, `addpath` geçici arama yolu yönetir. | `p=path; c=onCleanup(@() path(p)); addpath(tempdir);`<br>`clear c` → eski yol geri gelir. |
| `detectImportOptions`, `setvartype`, `readtable` virgüllü CSV'yi, metin kodları ve sayısal etiketle okur. | `o=detectImportOptions('mini.csv','Delimiter',','); o=setvartype(o,'is_defective','double');`<br>`T=readtable('mini.csv',o);` → hücre içeriği `0` ise `T.is_defective` sayısal `0`. |
| `isfile`, `imread`, `error` seçilen görüntüyü doğrular ve okur. | `isfile('mini.png'); A=imread('mini.png');`<br>→ dosya varsa `true` ve piksel dizisi. Uygulamada dosya yoksa önce `calibrateGLCM:MissingImage` hatası. |
| `sortrows`, `height` tabloyu kimliğe göre sıralar ve satır sayısını verir. | `T=table(["b";"a"],'VariableNames',{'image_id'}); U=sortrows(T,'image_id');`<br>→ `U.image_id=["a";"b"]`, `height(U)=2`. |
| `isfield`, `string`, `isempty`, `numel`, `unique`, `ismember` alt küme alanını ve kimliklerini denetler. | `S=struct('referenceImageIds',["a";"a"]); ids=string(S.referenceImageIds(:));`<br>→ alan var, `isempty(ids)=false`, `numel(unique(ids))=1`, `numel(ids)=2`, `ismember(ids,"a")=[1;1]`. |
| `all`, `any`, `ismissing` tüm kumaşların temsil edilmesini ve eksik kumaş kodunu denetler. | `all(ismember(["00";"01"],"00")); any(ismissing(["00";string(missing)]))`<br>→ `false`; `true`. |
| `struct`, `repmat`, `cell` referans dizisine ve görüntü özelliklerinin konteynerine yer ayırır. | `R=repmat(struct('fabricType',"",'glcm',struct()),1,2); C=cell(2,1);`<br>→ 1×2 yapı dizisi, 2×1 hücre dizisi. |
| `reshape`, `vertcat`, `size` özellik eksenini koruyarak pencere satırlarını toplar. | `A=reshape(1:8,[],4); B=vertcat(A,A); size(B,1)`<br>→ `4` pencere satırı. |
| `mean`, `std` sütun istatistiğini çıkarır. `std` için ikinci parametre 1, N ile böler. Üçüncü parametre 1 satırlar boyunca hesaplar. | `X=[0;2;4]; mean(X,1); std(X,1,1)`<br>→ `2`; `sqrt(8/3)`. |
| `integralImage` sıfır dolgulu kümülatif toplam verir. Dört köşe değeriyle penceredeki dışlanan piksel sayısı bulunur. | `S=integralImage([0 1;0 0]); S(3,3)-S(1,3)-S(3,1)+S(1,1)`<br>→ `1`. |
| `isfolder`, `mkdir`, `save` ilk tam referansın dosyasını oluşturmak için kullanılır. | `isfolder('ornek_klasor'); mkdir('ornek_klasor'); x=3; save(fullfile('ornek_klasor','r.mat'),'x');`<br>→ klasör önceden yoksa ilk kontrol `false`. Yazma başarılıysa MAT’te `x=3`. |

### 6. Parametreler ve etkileri

Pencere, adım, gri seviye, ofset ve ön işleme özellik dağılımını etkiler. `cfg.general.useFabricROI` istatistiğe hangi pencerelerin katılacağını belirler. Bu ayarlar referansa yazılır. Alt küme seçimi, normal dev görüntülerinin bir bölümünü dev değerlendirmesine ayırmayı sağlar. `scoreThreshold` bu istatistikleri değiştirmez.

### 7. Sınırlılıklar / bilinen sorunlar

Daha çok geçerli penceresi olan görüntü istatistiğe daha fazla katkı verir. Örtüşen pencereler ayrı sayılır ve kumaş başına özellikler bellekte toplanır. ROI, ön işlenmiş görüntüden çıkarılır. ROI modunda atlanan veya hiç geçerli penceresi olmayan görüntünün kimliği ve sayısı seçilen görüntü meta verisinde kalabilir. Mevcut MAT dosyası korunur. İlk tam görüntü kalibrasyonu kumaş başına 12 normal dev görüntüsü ve 177.132 pencere ile 57 saniye olarak kaydedildi. [İlk GLCM kaydı](duhan_notes.md#2026-12-12--p05-local-glcm-detector-first-version)

### 8. Hoca soruları

- **Kusurlu dev görüntüsü referansa girer mi?** Hayır. Filtre `split == "dev"` ve `is_defective == 0`.
- **`std(values,1,1)` içindeki iki 1 ne demek?** İlki N ile normalizasyon, ikincisi satır ekseninde hesap.
- **Bir alt küme verilirken test kimliği girilirse?** Normal dev kimlikleri arasında bulunmadığı için `calibrateGLCM:InvalidSubset`.
- **ROI sınırını kesen pencere referansa girer mi?** ROI modunda pencerenin bütün pikselleri ROI içinde olmalıdır.
- **Kalibrasyon dosyası zaten varsa?** Diskteki eski MAT korunur. Yeni hesap dönüş değerinde bulunur.
- **Neden test setine ait normal görüntüler bile alınmaz?** Test dağılımından bilgi ayar veya referans seçimine sızmasın diye.

## `experiments/calibrateThreshold.m`

### 1. Bu dosya neden var?

Bir yöntem ve kumaş için normal geliştirme görüntülerinin piksel skorlarından bir kusur eşiği seçer.

### 2. Girdi / çıktı

`method` baseline, Gabor veya GLCM dalını seçer. `cfg` detektör ayarları, `ref` o kumaşın referansıdır. Baseline için `[]` verilir. `imagePaths`, çağıranın sağladığı aynı kumaşa ait normal dev görüntülerinin mutlak yollarıdır. `q`, `0 < q < 1` aralığındadır. Çıktı sonlu, negatif olmayan skaler `double` eşiktir.

### 3. Algoritma adım adım

1. Satır 5–20, `q` değerini doğrular, görüntüleri ön işler ve ilgili detektörün piksel skor haritasını alır.
2. Satır 21–28, ortak ROI açıksa yalnız ROI içindeki skorları seçer. Her görüntünün skorlarını `single` sütun vektörüne çevirip tek havuzda birleştirir. Boş havuzda `calibrateThreshold:NoScores` hatası verir.
3. Satır 29–34, skorları sıralar, seçilen sıradaki değeri `double` olarak döndürür ve baseline eşiğini en fazla 1 yapar.

### 4. Matematik

Sıralı `N` piksel skorunda eşik `skor(ceil(q*N))` olur. Örneğin `[0 0.25 0.5 1]` ve `q=0.75` için üçüncü değer `0.5` seçilir. Detektör kesin `>` kullandığından eşit skor geçmez.

### 5. Kullanılan MATLAB fonksiyonları

`sort` skorları artan sıraya dizer, `ceil` sırayı yukarı yuvarlar ve `vertcat` skor vektörlerini birleştirir. `ceil(0.8*4)` sonucu `4` olur.

### 6. Parametreler ve etkileri

`q` arttıkça aynı skor havuzundan seçilen eşik düşmez. `cfg.general.useFabricROI` havuza giren pikselleri belirler. GLCM için havuza giren piksel skoru, onu örten pencerelerin maksimumudur.

### 7. Sınırlılıklar / bilinen sorunlar

Görüntülerin normal dev örneği olduğunu çağıran kod güvenceye alır. Daha çok piksel sağlayan görüntünün ağırlığı daha büyüktür. Sıralama `single` duyarlığında yapılır. Kalibrasyon skorları morfolojiden önce alındığından `q` son maskenin yanlış pozitif oranını doğrudan belirlemez.

### 8. Hoca soruları

- **Doku referansı da değişir mi?** İşlev mevcut referansı kullanır ve yalnız eşik değerini döndürür.
- **Piksel skoru eşiğe eşitse ne olur?** Detektör o pikseli eşiklemede işaretlemez.

## `experiments/evaluateDev.m`

### 1. Bu dosya neden var?

Detektörleri dev içinde kalibrasyondan ayrılan örneklerde karşılaştırır ve deney sonuçlarını kaydeder.

### 2. Girdi / çıktı

`Methods`, `MaxImages`, `UseROI`, `ThresholdQuantile` ve `OutputFolder` ad-değer seçenekleridir. Çıktı `summary` tablosudur. Yeni çıktı klasörüne `per_image.csv`, `summary.csv`, `summary_by_fabric.csv` ve `protocol.txt`, varsa hatalar için `errors.csv`, kantil verilirse `thresholds.csv` yazılır.

### 3. Algoritma adım adım

1. Satır 7–55, seçenekleri doğrular ve manifesti `dev` ile sınırlar. Sabit seed ile kumaş başına 8 normal görüntüyü kalibrasyona ayırır. Kalan 4 normal ve kusurlu dev örnekleri değerlendirmeye adaydır. `MaxImages` değerlendirme listesini sınırlar.
2. Satır 57–64 ve 169–211, Gabor ve GLCM için kalibrasyon kimliklerinden referans hazırlar. Ortak ROI açıkken standart Gabor’un kendi ROI bayrağını da açar. `gabor_revised` kayıtlı ayar ve referansı yükler, referansın kalibrasyon kimliklerini kumaş bazında denetler ve MAT dosyası eksikse uyarıyla atlanır.
3. Satır 77–131, kantil verilirse baseline, standart Gabor ve GLCM için kalibrasyon görüntülerinden kumaş başına bir eşik hesaplar. Bu eşiği ilgili kumaşın değerlendirme çağrılarında kullanır ve görüntü-yöntem hatalarını kaydeder.
4. Satır 213–234, önce tespiti çalıştırır, ardından kusurlu örneğin GT maskesini okur veya normal örnek için tümü `false` maske kurar. Piksel ve bölge ölçümlerini tam görüntüde hesaplar. Ortak ROI etkinse `roiExcludedGtPx`, ROI dışındaki gerçek kusur piksellerini sayar. Satır 136–146 ve 236–290, özetleri ve çıktı dosyalarını oluşturur.

### 4. Matematik

Mikro F1, görüntülerden toplanan `TP`, `FP` ve `FN` ile `2*TP/(2*TP+FP+FN)` olarak hesaplanır. Makro F1 ve IoU, kusurlu görüntülerde tanımlı değerlerin ortalamasıdır. Normal piksel yanlış pozitif yüzdesi `100*sum(FP)/sum(FP+TN)` olur.

### 5. Kullanılan MATLAB fonksiyonları

`inputParser` seçenekleri doğrular, `writetable` tabloları CSV’ye yazar. `mean([0.4 NaN 0.6],'omitnan')` sonucu `0.5` olur.

### 6. Parametreler ve etkileri

Varsayılan olarak dört yöntem istenir, `MaxImages=Inf`, `UseROI=false` ve `ThresholdQuantile=[]` olur. `ThresholdQuantile` için `0 < q < 1` kabul edilir. Boş bırakıldığında yöntem eşikleri kendi ayarlarından okunur. `gabor_revised`, kayıttaki ayarlarını ve eşiğini kullanır. `MaxImages` sıralı değerlendirme listesinden bir ön ek alır. En az iki satır seçilecekse ve iki etiket de mevcutsa gerektiğinde son satır diğer etiketten bir örnekle değiştirilir.

### 7. Sınırlılıklar / bilinen sorunlar

İç ayrım kumaş başına 12 normal dev örneği bekler. Çıktı yolu önceden varsa çağrı hata verir. Nicelikli yöntemlerde referans veya eşik hazırlığı hatası çalışmayı durdurur. Özetler hem bütün seçili örneklerle hem de `0080_036_01` hariç hesaplanır.

### 8. Hoca soruları

- **Aynı görüntü eşik seçiminde ve değerlendirmede kullanılır mı?** Kalibrasyon ve değerlendirme kimlikleri dev içinde ayrıdır.
- **ROI dışındaki gerçek kusur pikseli nasıl sayılır?** Ortak ROI o pikseli son maskeden çıkardığında tam görüntü metriğinde FN olur ve `roiExcludedGtPx` sayacına da girer.

## `tests/testRunDetection.m`

### 1. Bu dosya neden var?

Ortak boru hattı ile tek görüntü figürünün sözleşmelerini sentetik girdilerde kontrol eder.

### 2. Girdi / çıktı

Argüman ve dönüş değeri yoktur. Kod 64×83 `uint8` gri temelden üç kanallı RGB giriş, 40×64 `double` Gabor dokusu ve logical maskeler kurar. Bir denetim bozulursa `assert` ya da yardımcı hata verir. Kontrollerin ardından bir konsol mesajı vardır.

### 3. Algoritma adım adım

1. Satır 4–14, arama yolunu geçici ayarlar, `gray` içinde parlak kare ve ayrı piksel kurar, `repmat` ile RGB oluşturur ve baseline boru hattını çağırır.
2. Satır 15–27, alan adlarını, yöntem ve süreyi, H×W boyutlarını ve maske türlerini denetler. Kare merkezi iki maskede kalmalı, tek parlak piksel yalnız ham maskede kalmalıdır. Doğrudan detektör, temizlik ve alan hesabıyla eşitlik aranır.
3. Satır 29–47, iki Gabor kanallı sentetik referans kurar. `texture` sinüs dokusu ve solda sabit şerit içerir. Boru hattı ile doğrudan hesap karşılaştırılır.
4. Satır 49–52 ve 79–94, baseline ve Gabor’da ortak ROI alanının yokluğunu, `false` ve `true` durumlarını karşılaştırır. Skor ve ham maske eşitliğini, son maskenin ROI kesişimini ve alan hesabını denetler. Satır 54–60, Gabor’a özgü ROI’yi `"edge-plateau-v1"` referans politikasıyla sınar.
5. Satır 62–67 ve 96–106, yanlış yöntem, yöntem dizisi ve yanlış baseline referansının beklenen kimlikle hata vermesini denetler. GLCM yoksa erişilememe hatası ayrıca beklenir.
6. Satır 69–75 ve 108–116, figür varsayılan görünürlüğünü geçici kapatır, GT’siz 6 ve GT’li 8 eksen arar. `false` GT ve sıfır tahmin de 8 eksenle denenir. `onCleanup` figürü kapatır ve görünürlük ayarını geri yükler.

### 4. Matematik

`texture = 0.5+0.3*sin(x+y)` ifadesi şerit yazılmadan önce [0.2,0.8] içinde kalır. Sinin sıfır olduğu fazda değer 0.5’tir. Satır 42, ilk 10 sütunu 1 yapar. Gabor ROI testi `isequal(gabor.mask, postprocessMask(gabor.rawMask,cfg) & roi)` eşitliğini arar. Örneğin temiz maske değeri 1, ROI değeri 0 ise sonuç 0’dır.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `mfilename`, `fileparts`, `fullfile`, `path`, `addpath`, `onCleanup` kökü bulur ve MATLAB yolunu geri yükler. | `p=path; c=onCleanup(@() path(p)); fileparts(fileparts(fullfile('repo','tests','testRunDetection.m')))`<br>→ `'repo'`; `addpath(tempdir); clear c` sonrası `p` geri gelir. |
| `zeros`, `false`, `repmat`, `size` sentetik görüntü ve maskeleri kurar. `[1 1 3]` eksen başına tekrar sayısıdır. | `I=zeros(2,4,'uint8'); R=repmat(I,[1 1 3]); size(R)`<br>→ `[2 4 3]`; `false(size(I))` 2×4 boş ön planlı logical maskedir. |
| `fieldnames` yapı alanlarını sütun hücre dizisi olarak döndürür. | `fieldnames(struct('score',1,'mask',true))`<br>→ `{'score';'mask'}`. |
| `meshgrid`, `sin` X/Y ızgarası ve radyan cinsinden sentetik desen kurar. | `[X,Y]=meshgrid(1:3,1:2); [X(2,3),Y(2,3),sin(0)]`<br>→ `[3 2 0]`. |
| `assert`, `isequal`, `strcmp`, `isscalar`, `isfinite`, `islogical` değer, boyut ve türü kontrol eder. | `assert(isequal([2 4],[2 4]) && strcmp('gabor','gabor')); [isscalar(1),isfinite(Inf),islogical(true)]`<br>→ ilk kontrol sessiz, ikinci çıktı `[1 0 1]`. |
| `any(...,'all')` ROI şeridinin herhangi bir yerinde true olup olmadığına bakar. | `any([false false;true false],'all')`<br>→ `true`. |
| `exist(...,'file')` eksik GLCM dalını seçer. `error` beklenen hata gelmezse testi durdurur. | `exist('detectGLCM','file')`<br>→ yol durumuna göre dosya kodu, bulunmazsa `0`; `error('demo:Expected','Hata gelmedi')` → `demo:Expected`. |
| `groot`, `get`, `set` kök grafik ayarını ve güncel figürü okur. `DefaultFigureVisible` yeni figürler için varsayılandır. | `p=get(groot,'DefaultFigureVisible'); set(groot,'DefaultFigureVisible','off'); get(groot,'DefaultFigureVisible')`<br>→ `'off'`; `set(groot,'DefaultFigureVisible',p)` eski ayarı geri alır. |
| `findall`, `numel`, `close` figürde `Type='axes'` öğelerini sayar ve figürü kapatır. | `f=figure('Visible','off'); axes('Parent',f); numel(findall(f,'Type','axes'))`<br>→ `1`; `close(f)` kapatır. |
| `disp` kontrol mesajını basar. | `disp('Kontrol tamam')`<br>→ konsolda `Kontrol tamam`. |

### 6. Parametreler ve etkileri

Baseline kısmı `defaultConfig` ile morfolojiye bağlı sabit beklentiler kurar. Gabor kısmı `wavelengthsPx=[4 8]`, `orientationsDeg=0`, Gaussian kapalı ayarlar. Bu değerleri değiştirirken referans kanal sırası ve ön işleme de değişmelidir. GLCM ayar taraması bu dosyanın görevi değildir.

### 7. Sınırlılıklar / bilinen sorunlar

Görselleştirme denetimi görünürlüğe ve eksen sayısına bakar. Piksel renklerini veya başlık metnini doğrulamaz. Gerçek kumaş performansını ölçmez. `detectGLCM` bulunabiliyorsa bu dosyadaki eksik GLCM dalı atlanır. `testRunDetection` çalıştırılıp geçti olarak geliştirme günlüğünde kayıtlıdır. [P07-core kaydı](duhan_notes.md#2026-12-12--setup-dataset-reproduction-and-p07-core)

### 8. Hoca soruları

- **Neden tek parlak piksel var?** Ham maskede yakalanıp temizlikten sonra silinme farkını kontrol etmek için.
- **Neden ROI'li ve ROI'siz Gabor ayrı?** İki çalışma yolunun farklı maske bileşimleri var.
- **Neden `try/catch` ile hata kimliğine bakılıyor?** Rastgele bir hata, beklenen sözleşmenin uygulandığını göstermez.
- **Konsolda başarı mesajı her zaman çıkar mı?** Hayır. Önceki kontrollerin bitmesi gerekir.
- **8 eksen testi renkleri doğrular mı?** Hayır. Yalnız beklenen panel sayısı ve figürün görünürlüğü kontrol edilir.

## `tests/testGLCM.m`

### 1. Bu dosya neden var?

Nicemleme, GLCM özellikleri, pencere yerleşimi, piksele skor aktarımı, referans hataları ve boru hattı entegrasyonu için sentetik kontroller içerir.

### 2. Girdi / çıktı

Argüman ve dönüş değeri yoktur. Sentetik `double` görüntüler, logical maskeler ve üretilen referans yapıları kullanılır. Bir beklenti bozulursa hata oluşur. Başarılı akış sonunda 256×4096 görüntü için ölçülen çıkarım süresi ve başarı mesajı basılır.

### 3. Algoritma adım adım

1. Satır 4–16, geçici MATLAB yolu ve RNG durumu kurar. `rng(42,'twister')` diziyi sabitler. `onCleanup` önceki durumları geri yükler. Dört yerel kontrol işlevi çağrılır.
2. Satır 28–37, dört gri seviyenin nicemleme sınırlarını `intensity` ve `expectedLevels` ile sınar. İlk pikselin seviye 1 olması, contrast’tan diğer pikselin seviyesini denetlemeyi sağlar.
3. Satır 39–57, iki seviyeli 4×4 elle sayımı, düz pencereyi, `std` tabanını ve eşikteki `>` davranışını doğrular.
4. Satır 63–92, 14×16 rastgele görüntüde `w=5`, `s=4` ve son pencere başlangıçlarını sınar. Her ofset ayrı çalıştırılır. Aynı nicemlenmiş pencere `graycomatrix` ve `graycoprops` ile hesaplanır. Yön başına ve yön ortalaması için tolerans `1e-10`.
5. Satır 94–105, sentetik referansla pencere skorlarını kurar. Her piksel için hangi pencerelerin onu kapsadığını ayrı hesaplayıp detektörün maksimumuyla karşılaştırır.
6. Satır 111–138, üç 128×128 normal sentetik görüntüyle referans oluşturur. 448×448 görüntüye daha geniş dağılımlı `patch` ekler. Boyut, tür, skor aralığı, maske kuralı, yama/arka plan farkı ve `runDetection` eşitliğini denetler. Pozitif oranı yamada `>0.90`, uzak arka planda `<0.05` beklenir.
7. Satır 140–151, eksik ve çoklu referans, ters ofset sırası, farklı ön işleme ve küçük boyutlar için hata kimliklerini sınar. Satır 154–181, eksik veya uyumsuz ROI politikasının nasıl ele alındığını ve son maskenin ROI kesişimini denetler. `makeReference` (183–198) kalibrasyon şemasını sentetik özelliklerden doldurur.
8. Satır 18–21, büyük sentetik görüntü için `tic/toc` ile süreyi bildirir. Bir süre üst sınırı doğrulanmaz.

### 4. Matematik

Satır 39–47’deki `[0 0 1 1]` satırı dört kez tekrarlanır. Nicemlenmiş her satır (1,1), (1,2), (2,2) çiftlerini verir. `C=[4 4;0 4]`, `C+C'=[8 4;4 8]`. 24'e bölünür. Kontrast iki köşegen dışı hücreden `1/3`, enerji `2*(1/3)^2+2*(1/6)^2=5/18`, homojenlik `2/3+(1/3)/2=5/6`. Marjinal `[1/2,1/2]`, varyans `1/4`, kovaryans `1/12`, korelasyon `1/3`. Düz pencerede ilk referans bileşeni `2e-6` yapılıp sıfır `std` için `1e-6` tabanı kullanılır. `Z=[2 0 0 0]`, RMS 1 ve eşik 1 ile maske tamamen `false`.

Yama ve normal için beklenen parlaklık `0.05+0.9/2 = 0.375+0.25/2 = 0.5`. Uniform gürültünün aralık genişliği farklıdır. Bu yüzden test parlaklığın beklenen değeri aynı kalırken doku değişimini hedefler.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `mfilename`, `fileparts`, `fullfile`, `path`, `addpath`, `onCleanup` kaynak ve config yolunu ayarlayıp kapsam sonunda geri alır. | `p=path; c=onCleanup(@() path(p)); fileparts(fileparts(fullfile('repo','tests','testGLCM.m')))`<br>→ `'repo'`; `addpath(tempdir); clear c` sonra `p` geri gelir. |
| `rng`, `rand` tekrarlanabilir uniform rastgele matris verir. `rng` argümansız durum kaydını alır. | `old=rng; rng(42,'twister'); a=rand(2); rng(42,'twister'); b=rand(2);`<br>`isequal(a,b)` → `true`; `rng(old)` eski durumu geri alır. |
| `eps(x)` x civarındaki kayan nokta aralığını verir. Nicemleme sınırının hemen altı denenir. | `0.25-eps(0.25) < 0.25`<br>→ `true`. |
| `repmat`, `reshape`, `size`, `isa` şekil ve türü kurar veya sorgular. | `A=repmat([0 1],2,1); B=reshape(A,1,[]);`<br>→ `A` 2×2, `B=[0 0 1 1]`, `isa(B,'double')=true`. |
| `zeros`, `true`, `false`, `cell`, `vertcat` düz resim, mantıksal seçim ve referans pencere satırlarını kurar. | `C=cell(2,1); C{1}=zeros(1,4); C{2}=double(true(1,4)); size(vertcat(C{:}))`<br>→ `[2 4]`; `false(2)` tüm değerleri yanlış 2×2 maskedir. |
| `graycomatrix` çiftleri sayar. `Offset` komşuluğu, `NumLevels` boyutu, `GrayLimits` nicemleme aralığını, `Symmetric` ters çiftlerin eklenmesini belirler. | `C=graycomatrix([1 2;1 2],'Offset',[0 1],'NumLevels',2,'GrayLimits',[1 2],'Symmetric',true)`<br>→ `[0 2;2 0]`. |
| `graycoprops` sayımları normalize ederek istenen özellikleri döndürür. | `P=graycoprops([0 2;2 0],{'Contrast','Correlation','Energy','Homogeneity'});`<br>→ sırayla `1`, `-1`, `0.5`, `0.5`. |
| `floor`, `min`, `max`, `abs`, `sqrt` nicemleme ve bağımsız skor denetiminde kullanılır. `max(A,[],'all')` tüm hücreleri tarar. | `min(floor(1*4)+1,4); max(abs([-2 1;0 3]),[],'all'); sqrt(4)`<br>→ `4`; `3`; `2`. |
| `mean`, `std` sentetik referans ve kapsama oranlarında kullanılır. `std(X,1,1)` popülasyon hesabıdır. | `mean(logical([1 0 1])); std([0;2],1,1)`<br>→ `2/3`; `1`. |
| `assert`, `isequal`, `strcmp`, `islogical`, `isfinite`, `all`, `any`, `nnz`, `numel` sözleşme, hata kimliği ve piksel sayısını denetler. | `M=logical([1 0]); assert(isequal(M,[true false]) && strcmp('a','a'));`<br>→ sessiz; `[islogical(M),all(isfinite([0 1])),any(M),nnz(M),numel(M)]` → `[1 1 1 1 2]`. |
| `rmfield`, `flipud`, `error` kasıtlı bozuk referans ve beklenmeyen kabul hatasını kurar. | `S=rmfield(struct('a',1,'std',0),'std'); flipud([0 1;-1 0])`<br>→ S yalnız `a` alanını taşır; ofset sonucu `[-1 0;0 1]`. `error('demo:Expected','Eksik hata')` işlemi keser. |
| `tic`, `toc`, `fprintf`, `disp` süre ve tamamlanma mesajlarını verir. | `t=tic; fprintf('%.3f s\n',toc(t)); disp('Kontrol tamam');`<br>→ ölçüme bağlı süre ve ardından mesaj. |

### 6. Parametreler ve etkileri

Çıkarıcı testlerinde `w`, `s`, `L` ve ofset yerel olarak değişir. `GrayLimits=[1 L]` ve `NumLevels=L` önceden nicemlenen `q` değerleriyle aynı seviye anlamını korur. `testDetector` Gaussian'ı kapatır ve eşiği 6 yapar. Bunlar sentetik yama beklentileri için test ayarıdır.

### 7. Sınırlılıklar / bilinen sorunlar

Test sentetik veri kullanır. `calibrateGLCM` ile gerçek manifest, alt küme ve MAT yazma akışı burada çağrılmaz. Geliştirme günlüğü `testGLCM` başarısını ve 256×4096 görüntü için 0,6 s gözlemini kaydeder. Bu süre donanım ve oturuma bağlı bir ölçümdür. [İlk GLCM kaydı](duhan_notes.md#2026-12-12--p05-local-glcm-detector-first-version)

### 8. Hoca soruları

- **Neden hem elle sayım hem toolbox karşılaştırması var?** İlki elle izlenen taban durum, ikincisi birçok pencere ve ofsette bağımsız uygulama karşılaştırması verir.
- **Neden `Symmetric=true`?** Üretim kodu `C+C'` kullanır.
- **Eşik testinde maske neden boş?** Skor 1, eşik 1 ve şart kesin büyüklük.
- **Neden uzak arka plan ayrı ölçülür?** Yamayla örtüşen pencerelerin etkisini arka plan kontrolünden ayırmak için.
- **Hangi durumda `ImageTooSmall` beklenir?** Eksenlerden biri pencereden kısa ise. Testte 31 piksel, varsayılan pencere 32 piksel.
- **Bu test gerçek kusur başarısını gösterir mi?** Hayır. Sentetik hesap ve arayüz davranışını kontrol eder.

## `src/preprocessImage.m`

### 1. Bu dosya neden var?

Bütün detektörlere aynı yoğunluk ölçeğinde ve aynı geometride gri görüntü verir.

### 2. Girdi / çıktı

`raw` H×W gri veya H×W×3 RGB, dolu, gerçek, sonlu ve seyrek olmayan `logical`, `uint8`, `uint16`, `single` veya `double` dizidir. Kayan noktalı girdi [0,1] aralığında olmalıdır. `I` H×W `double`, [0,1].

### 3. Algoritma adım adım

1. Satır 4–11, `raw` türünü, boyutunu ve kayan nokta aralığını kontrol eder.
2. Satır 13–17, önce `im2double`, RGB ise `rgb2gray` uygular. Griye dönüşüm tamsayıya yuvarlanmadan yapılır.
3. Satır 19–25, `useGaussian` logical skalerini kontrol eder. Açıksa pozitif `sigma` ile uzamsal Gaussian ve kenar tekrarı uygular.
4. Satır 26–27, kayan nokta uç taşmasına karşı `I` değerini [0,1] aralığına kırpar.

### 4. Matematik

Desteklenen işaretsiz tamsayı türünde `I = raw / türün_en_büyük_değeri`. Örnek `uint8(128)` yaklaşık `128/255` olur. RGB griye ağırlıklı kanal birleşimiyle döner. Gaussian, ağırlıkları merkezi vurgulayan bir komşuluk ortalamasıdır. Kavramsal ağırlık `exp(-(dx^2+dy^2)/(2*sigma^2))` ve uygulanan çekirdek toplamı 1 olacak şekilde ölçeklenir. Sabit 0.5 komşulukta ortalama 0.5 kalır. Kesin sonlu çekirdek boyutu bu çağrıda açıkça belirtilmez.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `validateattributes`, `mfilename`, `error` tür/geçerlilik ve hata bağlamı sağlar. | `validateattributes(true,{'logical'},{'scalar'},mfilename,'useGaussian')`<br>→ başarılı, çıktı yok. `error('demo:Shape','Boyut')` → `demo:Shape`. |
| `ismatrix`, `ndims`, `size` gri ve RGB şekillerini ayırt eder. | `A=zeros(2,4,3); [ismatrix(A),ndims(A),size(A,3)]`<br>→ `[0 3 3]`. |
| `isfloat`, `any` [0,1] dışında kayan nokta pikseli arar. | `x=single([0 2]); [isfloat(x),any(x(:)<0),any(x(:)>1)]`<br>→ `[1 0 1]`. |
| `im2double`, `rgb2gray` önce ölçekler, sonra varsa renk kanallarını griye indirger. | `im2double(uint8([0 255])); rgb2gray(zeros(1,1,3))`<br>→ `[0 1]`; `0`. |
| `imgaussfilt`, `double` uzamsal yumuşatma yapar. Önemli ayarlar piksel cinsinden sigma, `Padding='replicate'` ve `FilterDomain='spatial'`. | `imgaussfilt(zeros(3),double(0.8),'Padding','replicate','FilterDomain','spatial')`<br>→ 3×3 sıfır matrisi. |
| `min`, `max` aralıktan taşan değerleri uçlara getirir. | `min(max([-0.1 0.5 1.1],0),1)`<br>→ `[0 0.5 1]`. |

### 6. Parametreler ve etkileri

Varsayılan `useGaussian=true`, `gaussianSigmaPx=0.8`. Sigma artınca komşuluk ortalaması daha geniş alana yayılır. Yumuşatma kapalıysa dönüşüm ve aralık kırpması kalır. Detektörlerin pencere, adım, gri seviye ve eşikleri bu işlevde kullanılmaz.

### 7. Sınırlılıklar / bilinen sorunlar

Gri dönüşüm renk boyutunu kaybeder. Gaussian gürültüyü azaltabilir ve küçük veya ince kusurun tepkisini zayıflatabilir. [Proje planı, §5](../PROJECT_PLAN.md#5-p03--ilk-çalışan-yöntem-ve-dikkat-edilecek-noktalar)

### 8. Hoca soruları

- **Neden `im2double` önce?** Griye geçerken tamsayıya yuvarlama oluşmasın diye.
- **`double` girişte 255 olursa otomatik ölçeklenir mi?** Hayır, aralık kontrolü hata verir.
- **Kenar tekrarı nedir?** Görüntü dışındaki gereken örneğe en yakın sınır pikseli verilir.
- **Uzamsal boyut değişir mi?** Hayır. H ve W korunur, varsa üç renk kanalı griye iner.

## `src/detectBaseline.m`

### 1. Bu dosya neden var?

Bir pikselin yerel parlaklık ortalamasından ne kadar ayrıldığını ölçen referanssız detektördür.

### 2. Girdi / çıktı

`I` gerçek, sonlu, dolu, seyrek olmayan H×W `double`, [0,1]. Pencere pozitif tek tamsayı değerli sayıdır. Eşik gerçek sonlu sayısal skaler ve [0,1] içinde. Çıktı logical H×W ham maske ve H×W `double` mutlak fark haritasıdır. Skorun teorik ölçeği [0,1]'dir.

### 3. Algoritma adım adım

1. Satır 4–11, `I`, `windowSize`, `threshold` değerlerini doğrular.
2. Satır 13–15, sabit görüntüye tam sıfır `score` verir.
3. Satır 17–21, birim toplamlı kare `kernel` ile `background` hesaplar. `score=abs(I-background)`.
4. Satır 23, `score > threshold` ile ham maskeyi çıkarır.

### 4. Matematik

`background(y,x) = sum(yerel_pencere)/w^2`. `score=abs(I-background)`. Örnek olarak merkezi 1, etrafındaki sekiz pikseli 0 olan 3×3 pencerede merkez arka planı `1/9`, merkez skoru `8/9`. Merkez 0 ve çevresi 1 olsaydı mutlak fark yine `8/9` olurdu.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `validateattributes`, `mfilename` pencerenin tek ve pozitif olmasını, eşiğin aralığını denetler. | `validateattributes(3,{'numeric'},{'positive','odd'},mfilename,'w')`<br>→ başarılı, çıktı yok. |
| `all`, `zeros`, `size` sabit girişte noktasal sıfır skor kurar. | `I=[0.5 0.5]; all(I(:)==I(1)); zeros(size(I))`<br>→ `true`; `[0 0]`. |
| `double`, `ones` kare ortalama çekirdeğini kurar. | `K=ones(3,3)/double(3)^2`<br>→ 3×3, her hücre `1/9`. |
| `imfilter` yerel korelasyon uygular. `replicate` kenar tekrarı, `same` aynı boyut, `corr` korelasyon. Simetrik çekirdekte evrişimle aynı sonuç çıkar. | `A=[0 0 0;0 1 0;0 0 0]; B=imfilter(A,ones(3)/9,'replicate','same','corr');`<br>→ `B(2,2)=1/9`. |
| `abs` karanlık ve aydınlık sapmayı aynı pozitif ölçüye taşır. | `abs([0.2 -0.2])`<br>→ `[0.2 0.2]`. |

### 6. Parametreler ve etkileri

Varsayılan pencere 31 px, eşik 0.08'dir. Büyük pencere daha geniş bir alanın ortalamasını alır. Küçük pencerenin büyük, düz bir kusurun içinde kalması farkı küçültebilir. Eşik yükselince aynı skor haritasında daha az piksel geçer. Adım ve gri nicemleme burada yoktur.

### 7. Sınırlılıklar / bilinen sorunlar

Yerel parlaklık değişimi normal doku ve kumaş sınırında da görülebilir. Planın manuel dev örneğinde beyaz alan/kumaş geçişinin işaretlendiği ve gerçek kusurun temiz maskede görünmediği kaydedilmiş. [Proje planı, §5](../PROJECT_PLAN.md#5-p03--ilk-çalışan-yöntem-ve-dikkat-edilecek-noktalar)

### 8. Hoca soruları

- **Neden mutlak fark?** Pozitif ve negatif parlaklık sapmalarını aynı şekilde değerlendirmek için.
- **Sabit görüntü niye özel?** Eşik 0 iken sayısal yuvarlama farkları maskeye girmesin diye.
- **Tek pencere boyutunun faydası nedir?** Merkez pikselin iki yanına simetrik sayıda komşu düşer.
- **Detektör morfoloji yapar mı?** Hayır. Ham maske ortak boru hattına gider.

## `src/postprocessMask.m`

### 1. Bu dosya neden var?

Ham kusur maskesini açma, kapama ve küçük bileşen elemesiyle temizler.

### 2. Girdi / çıktı

Girdi ve çıktı boş olmayan, seyrek olmayan H×W logical maskedir. Üç ayar gerçek, sonlu, negatif olmayan tamsayı değerli sayısal skalerdir.

### 3. Algoritma adım adım

1. Satır 4–11, `mask`, `openingRadius`, `closingRadius`, `minArea` değerlerini doğrular.
2. Satır 13–16, yarıçap pozitifse kesin disk ile `imopen` yapar.
3. Satır 17–20, kapanış yarıçapı pozitifse kesin disk ile `imclose` yapar.
4. Satır 21–24, `minArea > 1` ise 8-bağlantılı ve minimumdan küçük bileşenleri kaldırır.

### 4. Matematik

`açma(M,B) = genişlet(aşındır(M,B),B)`. `kapama(M,B) = aşındır(genişlet(M,B),B)`. Aşındırmada yapı elemanının komşuluğu ön plana sığmalıdır. Genişletmede bir ön plan teması yeterlidir. Bir bileşende alan piksel sayısıdır. Örnek olarak 2 ve 3 piksellik iki ayrı bileşende `minArea=3` ise yalnız 3 piksellik bileşen kalır.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `validateattributes`, `mfilename`, `double` girdi kurallarını ve araçlara uygun türü sağlar. | `r=uint8(1); validateattributes(r,{'numeric'},{'integer','nonnegative'},mfilename,'r'); double(r)`<br>→ kontrol başarılı, sonuç `1` double. |
| `strel('disk',r,0)` disk komşuluğu kurar. Son 0, yaklaşık ayrıştırma yerine kesin diski seçer. | `B=strel('disk',1,0); B.Neighborhood`<br>→ logical `[0 1 0;1 1 1;0 1 0]`. |
| `imopen` ince veya izole ön planı yapı elemanıyla kaldırabilir. | `M=false(5); M(3,3)=true; A=imopen(M,strel('disk',1,0));`<br>→ tümü `false` 5×5 maske. |
| `imclose` küçük boşlukları kapatabilir. | `M=true(5); M(3,3)=false; A=imclose(M,strel('disk',1,0)); A(3,3)`<br>→ `true`. |
| `bwareaopen` küçük bileşenleri siler. Üçüncü parametre 8 bağlantı, ikinci parametre alt alan sınırıdır. | `bwareaopen(logical([1 0;0 1]),2,8)`<br>→ aynı köşegen maske. İki piksel tek bağlı bileşendir. |

### 6. Parametreler ve etkileri

Varsayılanlar açma yarıçapı 1, kapama yarıçapı 2, minimum 20 pikseldir. Açma/kapama yarıçapı 0 olunca ilgili adım atlanır. Minimum 0 veya 1 için eleme yapılmaz. Daha büyük açma ince yapıları silebilir. Daha büyük kapama yakın bölgeleri birleştirebilir. Daha büyük minimum daha çok küçük bileşeni eler.

### 7. Sınırlılıklar / bilinen sorunlar

Temizlik gerçek kusur piksellerini de kaldırabilir. Planın dev örneğinde `0073_010_03` için baseline TP sayısı 1.242'den 33'e düşmüştür. [Proje planı, §6](../PROJECT_PLAN.md#6-7-aralık--p06-p04-ve-p04-r-teknik-kaydı)

### 8. Hoca soruları

- **Açma ve kapamanın sırası nedir?** Açma aşındırma ardından genişletme, kapama genişletme ardından aşındırma.
- **Alanı minimuma eşit bileşen elenir mi?** Hayır, yalnız altındakiler elenir.
- **Köşeden temas eden pikseller nasıl sayılır?** 8-bağlantıda aynı bileşene katılır.
- **Tüm temizliği nasıl kapatırsın?** İki yarıçapı ve minimum alanı 0 yaparım.

## `src/analyzeDefects.m`

### 1. Bu dosya neden var?

Tahmin maskesinden kusur alanını, kapladığı yüzdeyi ve bileşenlerin konumunu çıkarır.

### 2. Girdi / çıktı

`mask` boş olmayan H×W logical dizidir. `stats.count`, `stats.totalAreaPx` negatif olmayan sayılardır. `areaPercent` [0,100] aralığındadır. `stats.regions` her bileşen için `Area` ve `BoundingBox=[x,y,width,height]` taşır. İlk koordinat sütun, ikinci koordinat satır yönündedir.

### 3. Algoritma adım adım

1. Satır 4–5, logical 2B maskeyi doğrular, `full` ile yoğun diziye çevirir.
2. Satır 7–9, `bwconncomp(mask,8)` ile köşe veya kenardan temas eden pikselleri gruplar. `NumObjects` bileşen sayısıdır.
3. Satır 10–12, `nnz(mask)` ve `numel(mask)` ile alanı ve yüzdeyi hesaplar. `regionprops` ile bölge ölçülerini alır.

### 4. Matematik

`totalAreaPx = sum mask(y,x)` ifadesinde bütün pikseller toplanır. `areaPercent=100*totalAreaPx/(H*W)`. 4×4 maskede (1,1), (1,2) ve (2,2) pikselleri true ise tek bileşen, 3 px² ve %18,75 çıkar. Kutu `[0.5 0.5 2 2]` olur. Piksel merkezleri tamsayı, kutunun dış sınırları yarım piksel koordinatlarındadır. Kutu alanı burada 4, gerçek işaretli piksel alanı 3'tür.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `validateattributes`, `mfilename`, `full` logical 2B girdi ve yoğun temsil sağlar. | `M=sparse(logical(eye(2))); validateattributes(M,{'logical'},{'2d','nonempty'},mfilename,'mask'); full(M)`<br>→ yoğun logical `[1 0;0 1]`. |
| `bwconncomp` bağlı bileşen yapısı döndürür. 8, köşeden teması kabul eder. | `C=bwconncomp(logical([1 0;0 1]),8); C.NumObjects`<br>→ `1`. |
| `nnz`, `numel` işaretli ve toplam piksel sayılarını verir. | `M=logical([1 1;0 1]); [nnz(M),numel(M)]`<br>→ `[3 4]`. |
| `regionprops` bileşen başına istenen ölçüleri verir. | `S=regionprops(bwconncomp(M,8),'Area','BoundingBox');`<br>→ `S.Area=3`, `S.BoundingBox=[0.5 0.5 2 2]`. |

### 6. Parametreler ve etkileri

Bağlantı seçimi burada sabit 8'dir. Bölge sayısı ve kutular maskeye bağlıdır. Detektör eşiği ve temizleme ayarları, bu işlevi değiştirmeden dolaylı olarak alanı ve bileşenleri değiştirir.

### 7. Sınırlılıklar / bilinen sorunlar

Bağlı bileşen sayısı fiziksel kusur sayısını garanti etmez. Fiziksel ölçek bilgisi olmadığı için cm² hesaplanmaz. Yüzde, varsa ROI alanına göre değil tam görüntü alanına göre hesaplanır. [Proje planı, §6 ve §7](../PROJECT_PLAN.md)

### 8. Hoca soruları

- **`Area` ile kutu alanı aynı mı?** Yalnız kutu tamamen doluysa. Bölge alanı ön plan piksel sayısıdır.
- **İlk pikselin kutu başlangıcı neden 0.5?** Piksel merkezi 1, sol ve üst sınır 0.5.
- **GT burada kullanılıyor mu?** Hayır. Alan tahmin maskesinden çıkarılır.
- **Ayrı fiziksel kusurlar tek bileşen olabilir mi?** Evet. Maskede köşeden ya da kenardan bağlanırsa.

## `src/evaluateMetrics.m`

### 1. Bu dosya neden var?

Tahmin maskesiyle gerçek maskeyi piksel piksel karşılaştırır ve pozitif kusur sınıfını ölçer.

### 2. Girdi / çıktı

`pred`, `gt` eş boyutlu, boş olmayan H×W logical maskelerdir. `m` yapısında `TP`, `FP`, `FN`, `TN` sayıları ve [0,1] aralığında ya da `NaN` olan `precision`, `recall`, `f1`, `iou` bulunur.

### 3. Algoritma adım adım

1. Satır 4–8, tür ve boyutu doğrular. Farklı boyut `evaluateMetrics:SizeMismatch` hatasıdır.
2. Satır 10–16, dört ayrık piksel grubunu `nnz` ile sayar. Toplamları piksel sayısına eşit olmalıdır.
3. Satır 18–25, precision ve recall için önce `NaN` yazar, ilgili payda pozitifse oranı hesaplar.
4. Satır 27–34, `unionArea` varsa F1 ve IoU hesaplar. İki ön plan da boşsa ikisi de `NaN` kalır.

### 4. Matematik

- `TP=nnz(pred & gt)`, `FP=nnz(pred & ~gt)`, `FN=nnz(~pred & gt)`, `TN=nnz(~pred & ~gt)`.
- `precision=TP/(TP+FP)`, `recall=TP/(TP+FN)`.
- `f1=2*TP/(2*TP+FP+FN)`, `iou=TP/(TP+FP+FN)`.
- 4×4 örneğinde `pred` konumları (1,1), (1,2), (2,2). `gt` konumları (1,1), (1,2), (2,1). İki ortak, bir fazla, bir eksik ve kalan 12 arka plan pikseli vardır. `TP/FP/FN/TN=2/1/1/12`. Precision, recall ve F1 `2/3`, IoU `2/4=0.5`.

### 5. Kullanılan MATLAB fonksiyonları

| Fonksiyon ve burada önemli olan | Küçük örnek ve sonucu |
|---|---|
| `validateattributes`, `mfilename` dönüşüm yapmadan `logical`, `2d`, `nonempty` sözleşmesini kontrol eder. | `validateattributes(false(2),{'logical'},{'2d','nonempty'},mfilename,'pred')`<br>→ başarılı, çıktı yok. Ön planın boş olması matrisin boş olduğu anlamına gelmez. |
| `isequal`, `size`, `error` aynı boyut şartını uygular. | `isequal(size(false(2)),size(false(3,2)))`<br>→ `false`, bu durumda işlev `evaluateMetrics:SizeMismatch` verir. |
| `nnz`, `numel`, `assert` piksel sayılarını ve toplam değişmezini denetler. | `P=logical([1 1 0]); G=logical([1 0 0]); C=[nnz(P&G),nnz(P&~G),nnz(~P&G),nnz(~P&~G)];`<br>→ `C=[1 1 0 1]`, `numel(G)=3`; `assert(C(1)+C(2)+C(3)+C(4)==numel(G))` sessiz. |

### 6. Parametreler ve etkileri

Fonksiyon eşik veya pencere parametresi almaz. Detektör eşiği değişince `pred` üzerinden TP, FP ve FN değişir. ROI dışındaki gerçek kusur pikseli tam görüntü karşılaştırmasında FN olarak kalır.

### 7. Sınırlılıklar / bilinen sorunlar

Boş tahmin ve boş GT için dört metrik de `NaN`. Yalnız biri boşsa F1 ve IoU 0'dır. Precision veya recall kendi paydasına göre tanımsız olabilir. Metrikler piksel bazlıdır, ayrı kusurların kaçının bulunduğunu ölçmez. [Proje planı, §6](../PROJECT_PLAN.md#6-7-aralık--p06-p04-ve-p04-r-teknik-kaydı)

### 8. Hoca soruları

- **Precision ile recall arasındaki fark nedir?** Precision, kusur diye işaretlenenlerin doğruluk oranı. Recall, gerçek kusur piksellerinin yakalanma oranı.
- **F1 ve IoU formüllerinde TN var mı?** Hayır. Hesaplar pozitif tahmin ve gerçek ön planın çakışmasına odaklanır.
- **İki maske de tamamen `false` ise IoU kaç?** Birleşim sıfır olduğu için `NaN`.
- **Tahmin boş, GT doluysa ne olur?** Precision `NaN`, recall, F1 ve IoU 0 olur.
- **Yanlış boyuttaki maskeyi fonksiyon yeniden boyutlandırır mı?** Hayır, hata verir.

## `config/defaultConfig.m`

### 1. Bu dosya neden var?

Yöntem ve deney ayarlarının ortak başlangıç değerlerini tek bir yapı olarak verir.

### 2. Girdi / çıktı

Girdi yoktur. Çıktı `general`, `preprocessing`, `baseline`, `gabor`, `glcm`, `postprocessing`, `experiment` alt yapıları olan skaler `cfg`. Yöntem ve skor birleşimi `char`, aç/kapat alanları `logical`, sayılar `double` sabitlerdir. Ofsetler 4×2, Gabor dalga boyları 1×3, yönleri 1×4’tür. Geçerli aralıkların denetimi ayarı kullanan işlevlerdedir.

### 3. Algoritma adım adım

1. Satır 5–10, `defaultMethod='baseline'`, `useGaussian=true`, `gaussianSigmaPx=0.8` atar.
2. Satır 12–14, baseline `backgroundWindowSizePx=31`, `residualThreshold=0.08` atar.
3. Satır 16–21, Gabor `wavelengthsPx=[4 8 16]`, `orientationsDeg=[0 45 90 135]`, eşik 3, `scoreAggregation='rms'`, `useFabricROI=false` atar.
4. Satır 23–28, GLCM `windowSizePx=32`, `stridePx=8`, `numGrayLevels=16`, `offsetsPx=[0 1; -1 1; -1 0; -1 -1]`, eşik 3 atar.
5. Satır 30–38, açma 1, kapama 2, minimum alan 20 ve deney için `randomSeed=42`, `developmentRatio=0.60`, `testRatio=0.40` atar.

### 4. Matematik

Yalnız sabit atamaları vardır. GLCM penceresi varsayılan olarak `32*32=1024` piksel, yön başına histogram `16^2=256` kutudur. Küçük komşuluk okuması olarak `[-1 1]` tek satır yukarı ve tek sütun sağa gider. `0.60+0.40=1` hedef ayrım oranlarının toplamıdır.

### 5. Kullanılan MATLAB fonksiyonları

Bu dosyada yerleşik fonksiyon çağrısı yoktur. `cfg` nokta alan atamasıyla oluşur. `cfg=defaultConfig(); cfg.glcm.stridePx` çağrısı sonucu `8` okunur.

### 6. Parametreler ve etkileri

Baseline’da pencere yerel arka plan ölçeğini, eşik gerekli yoğunluk farkını belirler. GLCM’de pencere doku ölçeğini, adım ızgara sıklığını, gri seviye histogram boyutunu değiştirir. Gabor’da dalga boyu ve yön kanalları belirler. `cfg.gabor.useFabricROI` varsayılan olarak `false` değerindedir. `defaultConfig`, `cfg.general.useFabricROI` alanını oluşturmaz. Ortak ROI’yi kullanan akışlar alan yokken ROI’yi kapalı kabul eder. Son işlem ayarları üç yöntemin son maskesine etki eder. `main` split’i manifestten okur.

### 7. Sınırlılıklar / bilinen sorunlar

Kaynak yorumu değerleri geliştirme için geçici başlangıç noktaları olarak tanımlar. Dokuyla ilgili ayarlar değiştiğinde uyumluluk kontrolleri eski referansı reddedebilir. Sayısal eşikleri karşılaştırırken baseline skorunun normalize yoğunluk farkı, Gabor ve GLCM skorlarının referansa göre ölçeksiz sapma olduğunu belirt.

### 8. Hoca soruları

- **Varsayılan yöntem ve GLCM ayarları?** Baseline. GLCM penceresi 32, adım 8, seviye 16, eşik 3 ve dört ofset.
- **`testRatio` değişirse `main` manifesti değiştirir mi?** Hayır. Var olan manifesti okur.
- **ROI varsayılan olarak açık mı?** Ortak ROI alanı varsayılan yapıda yoktur ve Gabor’un kendi ROI bayrağı `false` değerindedir.
- **Eşikleri iki yöntem arasında sayıya bakarak kıyaslayabilir miyiz?** Hayır. Skor tanımı ve ölçeği yöntemden yönteme değişir.

## Ekip arkadaşının Gabor dosyaları

**`src/extractGaborFeatures.m`** (satır 4–21) [0,1] aralığındaki gri `double` görüntüden H×W×K genlik dizisi çıkarır. `gabor` Gauss zarfı içindeki yön ve dalga boyu seçici filtre bankasını kurar. `imgaborfilt` genlik düzlemlerini verir. Kanallar önce yöne, sonra dalga boyuna göre sıralanır. Varsayılan ayarda 4 yön × 3 dalga boyu = 12 kanal vardır.

**`src/detectGabor.m`** (satır 4–54) tek kumaşın `ref.gabor` alanlarını, filtre çiftlerinin sırasını, ön işlemeyi ve ROI politikasını doğrular. Genlikleri çıkarır, `gaborAnomalyScore` ile bir H×W skor üretir ve kesin `>` ile eşiği uygular. `cfg.gabor.useFabricROI` açıksa ham maskeyi ROI ile kesiştirir. Skor haritası bu kesişimden etkilenmez. Boru hattı temizlikten sonra Gabor’a özgü ROI veya ortak ROI girişine göre kesişim uygular.

**`src/gaborAnomalyScore.m`** (satır 4–29) her piksel ve kanal için `Z=abs(genlik-mean)/max(std,1e-6)` hesaplar. Kanal ekseninde RMS, maksimum veya aritmetik ortalama kullanır. Örneğin `Z=[1.5 2]` için bu üç sonuç sırasıyla `sqrt(3.125)`, 2 ve 1.75’tir. Aynı yapay değerler `tests/testGabor.m:63–83` içinde kullanılır.

**`src/detectFabricROI.m`** (satır 4–34) sütun ortalaması ve standart sapmasıyla iki kenardan neredeyse sabit şerit arar. Yeterli şerit uzunluğu ve şerit sonrasında farklı kumaş dokusu kanıtı aranır. Geçiş sütunu korunur. Belirsiz durumda ilgili kenar için şerit genişliği sıfır kalır. Bulunan iki şeridin toplamı genişliğin yarısını aşarsa maske tümüyle true kalır.

**`experiments/calibrateGabor.m`** (satır 10–106) normal dev satırlarını kumaşa göre toplar, isteğe bağlı benzersiz bir alt küme ve ROI uygular. Kanal başına toplam, kare toplamı ve piksel sayısından `mean` ve popülasyon `std` üretir. Orijinal MAT dosyasını yalnız tam normal dev kapsamı ve ROI kapalıyken, dosya henüz yoksa yazar.

**`experiments/splitGaborDevelopment.m`** (satır 4–20) yalnız dev satırlarını kimliğe göre sıralar. Her kumaşta 12 normal dev görüntüsü bekler. Sabit seed ile rastgele 8 normal görüntüyü kalibrasyona ayırır. Kalan 4 normal ile tüm kusurlu dev satırları değerlendirmeye gider. Önceki RNG durumu geri yüklenir.

**`experiments/optimizeGabor.m`** iç dev ayrımında önce ROI/referans, skor birleşimi ve eşiği, sonra Gaussian ve morfolojiyi tarar. Kod koşulu sağlanırsa daha ince filtre bankasını dener. Makro F1/IoU, normal FP ve ROI kaybı kurallarıyla seçim yapar. Özet ve görüntü başına metrikleri, seçilen ayarları ve revize referansı yazar. Metriği tam görüntüde hesaplar.

**`tests/testGabor.m`** (satır 10–99, 111–206) yapay çizgi dokusunda yön tepkisini, kanal sırasını, skor formüllerini, eşik ve referans hatalarını denetler. Geçici sentetik depo kopyasında normal dev kalibrasyonunu ve ROI davranışını, ayrı bir yapay tabloda da dev içi ayrımı kontrol eder.

**`tests/testFabricROI.m`** iki kenardaki sabit şeritlerin atılmasını ve ortadaki düzgün yamanın ROI'de kalmasını bekler. Tam sabit görüntü, çok dar şerit veya genişliği belirsiz kılan şerit için ROI'nin tamamını koruma koşullarını da kontrol eder.

## Dürüstlük notu

AI araçları Claude ve Codex, proje kodu ve bu çalışma kılavuzunun hazırlanması sürecinde yardımcı olarak kullanıldı. Geliştirme günlüğü kod yazımı, inceleme ve önceki MATLAB kontrollerindeki katkıları açıklar. Bu kılavuz kaynak kod ve yazılı kayıtlardan hazırlandı. Duhan savunmadan önce kılavuzdaki her iddiayı gerçek kodu okuyarak bizzat doğrulamalı ve hesabı kendi cümleleriyle açıklayabilmelidir. [Geliştirme günlüğü](duhan_notes.md)

## Geliştirilmiş yöntem (Improved)

Bu bölüm, mevcut yöntemlerin geliştirme (`dev`) kümesindeki zayıf sonuçlarını iyileştirmek için eklenen beş parçayı sözlü savunma için sade biçimde özetler. `docs/report/dev_results_tables.md` dosyasındaki `dev` sonuçlarına göre (test kümesi kullanılmadan, seed 42, 63 kusurlu + 28 normal görüntü):

- `baseline`: Precision `0.0161`, Recall `0.2133`, F1 `0.0300`, IoU `0.0152`, Region recall `0.789`, kusurlu görüntü yakalama `0.79`, normal görüntü alarmı `1.00`.
- `gabor`: Precision `0.0030`, Recall `0.1930`, F1 `0.0059`, IoU `0.0029`, Region recall `0.342`, kusurlu görüntü yakalama `0.29`, normal görüntü alarmı `1.00`.
- `glcm`: Precision `0.0000`, Recall `0.0000`, F1 `0.0000`, IoU `0.0000`, Region recall `0.000`, kusurlu görüntü yakalama `0.00`, normal görüntü alarmı `0.57`.
- `improved`: Precision `0.0873`, Recall `0.0816`, F1 `0.0844`, IoU `0.0441`, Region recall `0.355`, kusurlu görüntü yakalama `0.32`, normal görüntü alarmı `0.14` (`4/28`).

Üç farklı kalibrasyon bölünmesinde taranan `48` varyant arasında seçim kuralı normal alarm `<= 0.30`, region recall `>= 0.35` ve en yüksek F1 olarak uygulanmıştır. Bu kuralı sağlayan en iyi varyant `s2 q0.9999 open1min20` olmuştur (ortalama F1 `0.0817`, sd `0.0018`, kod `010` hariç F1 `0.1205`, Recall `0.086`, Region recall `0.377`, Normal alarm `0.18`). Karşılaştırma için `s1 q0.9999 open0min20` daha yüksek F1 (`0.1066`) verse de Region recall `0.197` ile `0.35` alt sınırının altında kalmış; `s124 q0.9999 open1min20` ise Region recall `0.478` sağlasa da Normal alarm `0.61` ile `0.30` üst sınırını aşmıştır.

### `src/detectFabricROIv2.m`

#### Ne yapar?
Satır 9–62 arasında, `[0,1]` aralığında 2B gri `double` görüntü `I` ve `cfg.improved.roi` ayarlarını alarak aynı boyutta `logical` bir `roi` maskesi üretir. Amacı, rulo görüntüsünün sol ve sağ kenarlarındaki dokusu ortadaki kumaştan farklı şeritleri (kumaş kenarı veya arka planı) maskeden çıkarmaktır. Görüntüyü `b = cfg.improved.roi.blockWidthPx` genişliğinde `n = floor(width/b)` sütun bloğuna böler. Eğer `n < 8` ise görüntü merkezi kestirmek için çok dar kabul edilir ve tümü `true` maske döner. Aksi halde her bloktan 4 özellik çıkarılır, görüntünün orta kısmı referans alınır ve merkezden belirgin biçimde ayrılan bloklar olağandışı (`unusual`) işaretlenir. Ardından önce sol kenardan, sonra sağ kenardan içeri doğru en fazla `round(maxTrimFraction * n)` blok boyunca ilerlenir; art arda `normalRunBlocks` normal blok görülmeden önceki son olağandışı bloğa kadar olan kısım (artı `marginPx` güvenlik payı) `false` yapılır. Olağandışı blok bulunmayan kenar tamamen korunur.

#### Matematik
1. Yüksek geçiren görüntü: `highPass = I - imgaussfilt(I, 8, 'Padding', 'replicate')`.
2. Her `k = 1..n` sütun bloğu `P = I(:, cols)` ve `Q = highPass(:, cols)` için 4 özellik vektörü `F(k,:)`:
   - Ortalama parlaklık: `mean(P(:))`
   - Yüksek geçiren kontrast yayılımı: `std(Q(:))`
   - Yatay komşu farkı ortalaması: `mean(abs(diff(P, 1, 2)), 'all')`
   - Dikey komşu farkı ortalaması: `mean(abs(diff(P, 1, 1)), 'all')`
3. Orta dilim referansı: `middle = F(round(n*0.3):round(n*0.8), :)`.
4. Sağlam merkez ve ölçek (medyan / MAD karşılaştırması):
   - `center = median(middle, 1)`
   - `MAD = median(abs(middle - center), 1)`
   - `scale = max(1.4826 * MAD, [0.08 0.2 0.2 0.2] .* max(center, 1e-3))`
   Burada `1.4826 * MAD` aykırı değerlere dayanıklı yayılım kestirimidir; görece alt sınır ise çok düzgün kumaşlarda ölçek küçüldüğünde normal blokların yanlış işaretlenmesini önler.
5. Olağandışı blok koşulu: dört özellikten herhangi biri için `abs(F(k,j) - center(j)) / scale(j) > tolerance` ise `unusual(k) = true`.
6. Kırpma genişliği: ilgili kenarda `last > 0` ise `cut = min(width, last * b + marginPx)` sütun kırpılır (solda `1:cut`, sağda `width - cut + 1 : width`).

#### Neden gerekliydi?
Rulo görüntülerinde kumaşın yanındaki kenar veya arka plan şeritleri detektörde yoğun yanlış alarmlara yol açar. `docs/report/dev_results_tables.md` içindeki ROI çıkarım (ablation) tablosunda (DoG detektörü, seed 42, 91 görüntü):
- ROI yok (`none`): Micro F1 `0.0913`, Precision `0.2130`, Recall `0.0581`, Region recall `0.171`, Normal alarm `10/28`.
- Önceki ROI (`previous ROI`): Micro F1 `0.0690`, Precision `0.2644`, Recall `0.0397`, Region recall `0.171`, Normal alarm `0/28`.
- Uyarlamalı ROI (`adaptive ROI` / `detectFabricROIv2`): Micro F1 `0.0844`, Precision `0.0873`, Recall `0.0816`, Region recall `0.355`, Normal alarm `4/28`.

Bu sonuçlar uyarlamalı ROI'nin önceki ROI'ye göre bölge yakalama oranını (`0.171` → `0.355`) iki katından fazla artırdığını, piksel Recall'u yükselttiğini (`0.0397` → `0.0816`) ve ROI'siz duruma kıyasla normal alarmları `10/28`'den `4/28`'e indirdiğini gösterir.

#### Sınırlılıklar
- Kod yorumunda da belirtildiği gibi, kenara yakın gerçek kusurlar kırpılan yan şerit veya `marginPx` payı içinde kalırsa kaybedilebilir.
- Yalnızca sol ve sağ sütun şeritlerini kırpar; üst ve alt kenarlara müdahale etmez.
- `round(n*0.3):round(n*0.8)` aralığının normal kumaşı temsil ettiği varsayılır; merkezde çok büyük kusur veya bozulma varsa medyan/MAD referansı etkilenebilir.
- `n < 8` olan dar görüntülerde hiç kırpma yapılmaz; `width` değerinin `b` ile tam bölünmeyen son artan sütunları blok özellikleri `F`'ye dahil edilmez.
- ROI ablation tablosunda önceki ROI'ye göre Precision daha düşüktür (`0.0873` vs `0.2644`) ve normal görüntülerde `0/28` yerine `4/28` alarm oluşmuştur.

#### Olası 3 hoca sorusu ve kısa cevapları
- **Neden ortalama ve standart sapma yerine medyan ve `1.4826 * MAD` kullanılıyor?** Orta bölgede birkaç kusurlu veya bozuk blok olsa bile medyan ve MAD bundan kolay etkilenmez; `1.4826` katsayısı MAD değerini normal dağılımdaki standart sapma ölçeğine eşler.
- **`scale` hesabındaki `[0.08 0.2 0.2 0.2] .* max(center, 1e-3)` alt sınırı ne işe yarar?** Çok homojen kumaşlarda orta blokların MAD değeri sıfıra yaklaşabilir; bu görece taban olmasa çok küçük doğal farklar bile toleransı aşıp gereksiz kırpma yaptırır.
- **Kenara yakın gerçek bir kusur varsa bu algoritma ne yapar?** Kusur kenardaki olağandışı blokların veya `marginPx` ek payının içinde kalırsa `false` olarak kırpılır ve tespit dışı kalabilir; bu tasarımın bilinen bir ödünleşimidir.

### `src/improvedScore.m`

#### Ne yapar?
Satır 1–13 arasında tek bir gri `double` görüntü `I` ve `cfg` alıp bant geçiren skor haritası `score` ile `roi` maskesini döndürür. Önce `roi = detectFabricROIv2(I, cfg)` çağırır. Sonra `cols = find(roi(1,:))` ile tutulan kumaş sütunlarını seçer ve `J = I(:, cols)` alt görüntüsünü keser. İki farklı `sigma` ile Gauss yumuşatmasının mutlak farkını yalnızca bu `J` alt görüntüsü üzerinde hesaplar, ardından `zeros(size(I))` matrisinin yalnız `cols` sütunlarına yazar; böylece ROI dışındaki sütunlar tam `0` kalır.

#### Matematik
Tutulan kumaş alt görüntüsü `J = I(:, cols)` ve `sigma = cfg.improved.sigmaPx` için Fark-of-Gaussians (Difference of Gaussians, DoG) tepkisi:

- `response = abs(imgaussfilt(J, sigma(1), 'Padding', 'symmetric') - imgaussfilt(J, sigma(2), 'Padding', 'symmetric'))`
- Tam görüntü skoru: `score(:, cols) = response`, `cols` dışındaki tüm sütunlarda `score = 0`.

Bu ifade bir bant geçiren (band-pass) filtredir (`detectImproved.m` satır 3–4): küçük `sigma` yüksek frekanslı piksel gürültüsünü yumuşatır, büyük `sigma` düşük frekanslı yavaş aydınlanma değişimlerini yakalar. İkisinin farkı alındığında hem gürültü hem yavaş parlaklık eğimi bastırılır, orta ölçekteki leke ve kusurlar öne çıkar. `abs(...)` sayesinde kumaştan hem daha parlak hem daha koyu kusurlar pozitif skor verir. `'Padding', 'symmetric'` kenar dışını ayna yansımasıyla doldurur.

#### Neden gerekliydi?
Satır 5 yorumunun vurguladığı gibi, filtrelemenin tüm görüntü yerine **yalnızca tutulan kumaş sütunlarında (`J`)** yapılması şarttır. Eğer Gauss filtreleri tam görüntü `I` üzerinde çalıştırılıp sonra maskelenseydi, büyük `sigma` çekirdeği ROI dışındaki kumaş kenarını veya arka planı içeriye sızdırır ve ROI sınırının hemen içinde sahte yüksek skorlar üretirdi. Ayrıca DoG, tek yerel ortalama farkına kıyasla piksel gürültüsü ile yavaş aydınlanma değişimini birlikte bastırır.

#### Sınırlılıklar
- `cols = find(roi(1,:))` ifadesi ROI'nin tüm satırlarda aynı sütunları koruduğunu (dikey şerit kırpması) varsayar; keyfi 2B şekilli bir ROI ile doğrudan çalışmaz.
- Yönden bağımsız (izotropik) ve tek bir `(sigma(1), sigma(2))` ölçek çiftine dayalı leke tepkisi üretir; bu ölçek bandının dışındaki çok ince, çok geniş veya yönlü doku kusurlarında zayıf tepki verebilir.
- `roi(1,:)` tamamen `false` olursa `cols` boş kalır; bu işlev içinde boş `cols` için ayrı bir koruma yoktur.

#### Olası 3 hoca sorusu ve kısa cevapları
- **Gauss filtreleri neden tam görüntü `I` yerine sadece `J = I(:, cols)` üzerinde uygulanıyor?** ROI dışındaki kumaş kenarı veya arka plan değerlerinin Gauss çekirdeğiyle ROI içine sızıp sınırda yanlış yüksek skor oluşturmasını önlemek için.
- **DoG neden bant geçiren filtre olarak anlatılır?** Küçük `sigma` piksel düzeyindeki gürültüyü, büyük `sigma` yavaş aydınlanma değişimlerini bastırır; farkları aradaki uzamsal ölçekteki kusurları geçirir.
- **Neden farkın mutlak değeri (`abs`) alınır?** Kusur normal kumaştan hem daha koyu hem daha parlak olabilir; mutlak değer iki yönlü sapmayı tek pozitif skor ölçeğine toplar.

### `src/detectImproved.m`

#### Ne yapar?
Satır 1–25 arasında `[0,1]` aralığında gri `double` görüntü `I`, `cfg` ve tek kumaşlık referans `ref` alarak ham kusur maskesi `mask` ve skor haritası `score` döndürür. Önce `I`'yı ve `ref.improved` alanının varlığını denetler (`detectImproved:MissingReference`). Ardından referanstaki `model.settings` ile mevcut `cfg.improved` ayarlarının (`quantile` ve `referenceImageIds` alanları hariç) birebir eşleştiğini (`detectImproved:IncompatibleSettings`), `model.preprocessing` ile `cfg.preprocessing` eşleştiğini (`detectImproved:IncompatiblePreprocessing`) ve `model.threshold` değerinin sonlu, negatif olmayan skaler olduğunu doğrular. Son olarak `improvedScore(I, cfg)` ile skor ve ROI'yi alır, eşiği uygulayarak ham maskeyi döndürür.

#### Matematik
- Skor haritası: `[score, roi] = improvedScore(I, cfg)`.
- Eşikleme kuralı: `mask = (score > ref.improved.threshold) & roi`.

Eşik (`ref.improved.threshold`) o kumaşın normal geliştirme görüntülerinden hesaplanmış yüksek bir kantildir. Kesin büyüklük (`>`) kullanıldığı için skoru eşiğe tam eşit olan pikseller kusur sayılmaz.

#### Neden gerekliydi?
`docs/report/dev_results_tables.md` verilerine göre (seed 42, 63 kusurlu + 28 normal görüntü) önceki yöntemler geliştirme kümesinde yüksek yanlış alarm veya sıfır yakalama sorunu yaşıyordu: `baseline` (F1 `0.0300`, Precision `0.0161`) ve `gabor` (F1 `0.0059`, Precision `0.0030`) tüm normal görüntülerde (`1.00`) alarm veriyor, `glcm` ise `0.0000` F1 ve `0.0000` Recall ile hiç kusur yakalayamıyordu (normal alarm `0.57`). `detectImproved`, uyarlamalı ROI + DoG skoru + kumaşa özel kantil eşiğiyle aynı kümede en yüksek F1 (`0.0844`), Precision (`0.0873`), IoU (`0.0441`) ve en düşük normal alarm oranına (`0.14`, `4/28`) ulaşmıştır (`Region recall = 0.355`, kusurlu görüntü yakalama `0.32`).

#### Sınırlılıklar
- `docs/report/dev_results_tables.md` sonuçları başarımın hâlâ mütevazı ve kumaş/kusur türüne çok duyarlı olduğunu gösterir: genel Recall `0.0816`, kusurlu görüntü yakalama oranı `0.32`'dir.
- Kumaş bazında sonuçlar dengesizdir: Kumaş 2'de F1 `0.256` (Recall `0.451`, yakalama `6/23`), Kumaş 3'te Precision `0.308` ancak Recall `0.008` (yakalama `9/18`), Kumaş 1'de yakalama `5/7` (F1 `0.017`); buna karşılık Kumaş 0 (`0/4`), Kumaş 4 (`0/6`), Kumaş 5 (`0/1`) ve Kumaş 6'da (`0/4`) hiç kusurlu görüntü yakalanamamıştır.
- Normal alarmların tamamı (`4/4`) Kumaş 5'te gerçekleşmiştir; diğer tüm kumaşlarda normal alarm `0/4`'tür.
- Kusur kodlarına göre `006` (`6/6`), `002` (`3/6`) ve `016` (`1/1`) kodlarında iyi sonuç verse de `019` (`4/24`, 696 GT pikseli), `022` (`1/4`), `023` (`0/3`), `025` (`0/3`, 64 GT pikseli), `027` (`0/1`) ve `029` (`0/1`) kodlarında zayıf veya sıfır yakalama göstermiştir.
- Kumaşa özel ve ayarları birebir uyumlu bir referans gerektirir; DoG, ROI veya ön işleme değiştiğinde yeniden kalibrasyon gerekir. Morfolojik temizlik bu dosyada değil ortak boru hattında yapılır.

#### Olası 3 hoca sorusu ve kısa cevapları
- **Ayar uyumu denetlenirken `cfg.improved` içinden neden `quantile` ve `referenceImageIds` çıkarılıyor?** Bu iki alan yalnızca kalibrasyonda eşiğin nasıl seçildiğini belirler; tespit anında skor haritasını üreten DoG/ROI ayarları ve `preprocessing` aynı olduğu sürece kaydedilen `threshold` geçerlidir.
- **`score` ROI dışında zaten `0` iken neden `mask = score > model.threshold & roi` yazılıyor?** Eşik `0` olsa veya skor tanımı değişse bile ROI dışındaki hiçbir pikselin ham maskeye girmemesini açıkça güvenceye almak için.
- **Dev sonuçlarına göre `improved` nerede başarılı, nerede başarısız?** En yüksek genel F1 (`0.0844`) ve en düşük normal alarm (`0.14`) bu yöntemde; kod `006`'da `6/6` ve Kumaş 2'de `0.256` F1 alıyor. Ancak Kumaş 0, 4, 5, 6'da hiç kusur yakalayamıyor, Kumaş 5'te `4/4` normal alarm veriyor ve `023`, `025`, `027`, `029` kodlarını hiç yakalayamıyor.

### `experiments/calibrateImproved.m`

#### Ne yapar?
Satır 1–63 arasında her kumaş türü için normal geliştirme (`dev`) görüntülerinden DoG eşiği hesaplar ve `improvedReference` yapı dizisini döndürür. `dataset/manifest.csv` tablosunu okur, yalnız `split == "dev"` ve `is_defective == 0` satırlarını kimliğe göre sıralar. İsteğe bağlı `cfg.improved.referenceImageIds` verilmişse bu kimliklerin tamamının normal dev içinde olduğunu doğrular (`calibrateImproved:InvalidSubset`) ve yalnız bu alt kümeyi kullanır. Her kumaş için en az bir normal dev görüntüsü arar (`calibrateImproved:MissingNormalDevelopment`), görüntüleri `preprocessImage` ve `improvedScore` ile işler, yalnız ROI içindeki skorları `single` sütun vektörlerinde biriktirir. Kumaşın tüm ROI skorlarını birleştirip sıralayarak `q = cfg.improved.quantile` (`0 < q < 1`) kantilindeki değeri eşik seçer ve `threshold`, `quantile`, `settings`, `preprocessing`, `referenceImageIds`, `pixelCount` alanlarıyla kaydeder. Alt küme verilmediyse sonucu `results/calibration/improvedReference.mat` dosyasına yalnız dosya henüz yoksa yazar.

#### Matematik
Bir kumaşın seçili normal dev görüntülerindeki tüm ROI içi piksel skorları birleştirilip artan sırada dizilir: `pooled(1) <= pooled(2) <= ... <= pooled(N)`, burada `N = numel(pooled)` (`pixelCount`). Seçilen kantil `q` (`0 < q < 1`) için eşik:

- `threshold = double(pooled(ceil(q * N)))`

Yukarı yuvarlama (`ceil`) nedeniyle normal ROI piksellerinin en az `q` oranı eşiğe eşit veya eşikten küçük kalır; kesin `>` eşiklemesinde ham maskede eşiği geçen normal piksel oranı en fazla yaklaşık `1 - q` olur. Üç kalibrasyon bölünmesi taramasında (`docs/report/dev_results_tables.md`) seçilen `s2 q0.9999 open1min20` varyantında bu kantil `q = 0.9999` olarak kullanılmıştır.

#### Neden gerekliydi?
Farklı kumaşların kendi dokusal pürüzlülüğü ve normal DoG tepki düzeyi farklıdır; tek bir genel eşik bütün kumaşlara uymaz. Eşiği her kumaşın kendi normal dev görüntülerinin ROI içi piksellerinden kantil olarak seçmek, kenar artefaktlarını dışarıda bırakarak eşiği o kumaşın doğal arka planına uyarlar. Ayrıca `referenceImageIds` alt küme desteği, dev kümesi içinde kalibrasyon ve değerlendirme görüntülerini ayırmayı mümkün kılar (`dev_results_tables.md`'deki 3 bölünmeli tarama gibi), böylece test kümesine dokunulmaz ve veri sızıntısı önlenir.

#### Sınırlılıklar
- Eşik, morfoloji öncesi ham piksel skorlarından seçilir; `postprocessMask` sonradan uygulandığı için `q` değeri görüntü düzeyindeki son yanlış alarm oranını doğrudan belirlemez (ör. Kumaş 5'te normal alarm `4/4`).
- Birleştirme görüntü başına değil piksel başına yapıldığından daha geniş ROI'ye sahip görüntüler eşiğe daha fazla ağırlık verir.
- Bellek için skorlar sıralama öncesi `single` duyarlığına çevrilir.
- `improvedReference.mat` zaten varsa üzerine yazılmaz (`Existing improvedReference.mat preserved.`); yeni ayarlarla diske yazmak için eski dosyanın kaldırılması gerekir.
- Kalibrasyondaki normal görüntü sayısı sınırlı olduğunda çok yüksek kantiller (ör. `0.9999`) tekil olağandışı normal piksellere duyarlı olabilir.

#### Olası 3 hoca sorusu ve kısa cevapları
- **Kalibrasyonda neden yalnızca `split == "dev"`, `is_defective == 0` görüntüleri ve `score(roi)` pikselleri alınıyor?** Test kümesinden veya kusurlu örneklerden bilgi sızmasını önlemek ve ROI dışındaki kenar ya da sıfır piksellerinin normal kumaş eşik dağılımını bozmasını engellemek için.
- **`q` kantilini artırmak (örneğin `0.9999`'a çekmek) sonucu nasıl etkiler?** Aynı skor havuzunda eşik düşmez, genellikle yükselir; bu da normal görüntülerdeki yanlış alarmları azaltırken düşük tepkili gerçek kusurları kaçırma riskini artırır.
- **`cfg.improved.referenceImageIds` verilince neden `improvedReference.mat` kaydedilmiyor?** Alt küme modu dev içi doğrulama ve tarama içindir; diske kalıcı kayıt yalnız tam normal dev kümesiyle ve mevcut dosya yoksa yapılır.

### `src/detectGLCM.m` içindeki ROI-pencere düzeltmesi

#### Ne yapar?
Satır 58–75 arasında, GLCM pencere skorları (`windowScores`) piksel haritasına (`score`) aktarılırken pencerenin ROI ile ilişkisi kontrol edilir. Önceden `cfg.general.useFabricROI` açıkken (`expectedPolicy == "edge-plateau-v1"`) yalnızca referansın ROI politikası denetleniyor, ancak bütün pencerelerin skoru piksel haritasına boyanıyordu. Düzeltme ile `expectedPolicy ~= "full-image"` olduğunda `detectFabricROI(I, cfg)` maskesinin dışındaki pikseller için `integralImage` hesaplanır. Her pencerenin içerdiği ROI dışı piksel sayısı bulunur ve yalnız tamamı ROI içinde kalan pencereler `inside(r, c) = true` işaretlenir. Piksel skor haritasındaki `max` güncellemesi artık yalnız `inside(r, c)` doğru olan pencereler için yapılır.

#### Matematik
- Dışlanan piksel integral görüntüsü: `excluded = integralImage(double(~detectFabricROI(I, cfg)))`.
- Sol üst köşesi `(r, k)` ve kenarı `w = double(cfg.glcm.windowSizePx)` olan penceredeki ROI dışı piksel sayısı, sıfır dolgulu integral görüntüde dört köşe farkıyla `O(1)` zamanda hesaplanır:
  `dislanan = excluded(r + w, k + w) - excluded(r, k + w) - excluded(r + w, k) + excluded(r, k)`
- Pencere kabul koşulu: `inside(r, c) = (dislanan == 0)`.
- Piksel skor aktarımı: Yalnız `inside(r, c)` doğruysa pencerenin kapsadığı `(rows, cols)` alanında `score(rows, cols) = max(score(rows, cols), windowScores(r, c))` uygulanır.

#### Neden gerekliydi?
Satır 60 yorumunun özetlediği gibi, ROI açıkken ROI sınırını kesen bir GLCM penceresi (varsayılan `32 px`) kumaş dışındaki kenar dokusunu da içine alır ve yüksek sapma skoru üretir. Bu pencerenin skoru `max` ile boyandığında, kenar kaynaklı yüksek skor **ROI'nin iç tarafındaki kumaş piksellerine de kopyalanır**. Ortak boru hattının (`runDetection`) sonda yaptığı `mask & roi` kesişimi yalnızca ROI dışını temizleyebilir; ROI içine sızmış bu sahte yüksek skorları silemez. Ayrıca kalibrasyon (`calibrateGLCM`) ROI modunda zaten yalnızca tamamı ROI içinde kalan pencereleri kullanıyordu; bu düzeltme tespit tarafını da aynı kuralla tutarlı hale getirdi.

#### Sınırlılıklar
- Tamamı ROI içinde olma kuralı nedeniyle ROI sınırına `w` pikselden yakın iç pikseller daha az pencereyle örtülebilir veya hiçbir tam-iç pencereye girmezse skorları `0` kalabilir; sınıra çok yakın kusurlar kaçırılabilir.
- Düzeltme eski `detectFabricROI` (`edge-plateau-v1`) maskesini kullanır, yeni `detectFabricROIv2`'yi değil.
- Kenar sızıntısı hatasını giderir ama GLCM'nin kendi sınırlılıklarını (varsayılan `32 px` pencerede küçük kusurların seyrelmesi, varsayılan `8 px` adımda bloklu kenarlar) ortadan kaldırmaz; `docs/report/dev_results_tables.md` tablosunda (seed 42) `glcm` yine F1 `0.0000`, Recall `0.0000` ve Normal alarm `0.57` vermiştir.

#### Olası 3 hoca sorusu ve kısa cevapları
- **`runDetection` zaten son maskeyi `mask & roi` ile kesiştiriyordu; bu düzeltmeye neden ihtiyaç vardı?** Çünkü ROI sınırını kesen bir GLCM penceresinin yüksek skoru, o pencerenin ROI içinde kalan piksellerine de aktarılıyordu; sonradan `mask & roi` uygulamak ROI içine sızmış o yanlış pozitifleri silemez.
- **`excluded(r+w, k+w) - excluded(r, k+w) - excluded(r+w, k) + excluded(r, k) == 0` neyi hesaplar ve neden integral görüntü kullanılır?** Penceredeki ROI dışı piksel sayısını her pencere için tek tek döngü kurmadan sabit zamanda hesaplar; sonuç `0` ise pencerenin tamamı ROI içindedir.
- **Bu düzeltme GLCM'nin dev performansını kurtardı mı?** Hayır; sınır sızıntısı hatasını giderip kalibrasyonla pencere tutarlılığı sağladı ancak `dev_results_tables.md` verilerine göre GLCM dev kümesinde hâlâ `0.0000` F1 ve `0.57` normal alarm üretti.

