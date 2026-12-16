# CENG471 · Eleme ve alan için kontrollü deney

**Karar** — Küçük koyu kusurlarda aday kurtarma ve yerel kontrastla sınır düzeltme birlikte değerlendirmeye değer. Birleşik adayın adı `marginAB`. Yalnız sınır düzeltmesi için `compact`, yalnız kurtarma için `marginA`. Büyük kusurlarda ve genel alan doğruluğunda problem sürüyor. Bunlar development sonuçları. Entegrasyon yapılmadı.

## Deney koşulları

Önceki denetimin [seed 42](../independent16/dual.csv) ve [seed 7](../independent16/swap7.csv) sonuçları ile kalibrasyonlarını kullandım. Silinen ara skorları [cacheT.m](cacheT.m) ile her seçim için bir geçişte yeniden çıkardım. [target.m](target.m) her karede referans yöntemin GT, TP ve FP sayılarının eski ölçümlerle eşitliğini ve bütün tahminlerin ROI içinde kalmasını doğruluyor. Yeni skorlar için GT, tahmin çağrısından sonra okundu. 56 dev normal kalibrasyonda, 28 ayrı normal ve 63 kusurlu değerlendirmede. Seed 7 aynı kusurları ve ilk grubun 11 normalini tekrar kullanıyor. Bağımsız test veya istatistiksel anlamlılık iddiası yok. Yeni kurallar seed 42 sonuçlarına bakılarak geliştirildi. Son dört piksel koşulu eklenmeden önce iki koşunun da hata kayıtları görüldü.

İki tabloda her alarm boş olmayan maske anlamında. Accuracy tüm 91 karenin doğruluk oranı, recall 63 kusurluda alarm oranı. Temas ≥1 ortak piksel, YA 28 normalde yanlış alarm. Mikro F1 tüm piksellerden, makro F1 kusurlu karelerin F1 ortalaması. İki IoU sütunu tam kare eşik sayısı. MAE = ortalama |tahmin alanı − GT alanı|, MAPE = bu farkın mutlak değerinin GT alanına oranının ortalaması. Ortak = IoU ≥0,50 ve alan ±%25. Boş tahminli kusurlular da paydada.

### Ana koşu · 42

| Aday | Acc % | Recall % | Temas | YA | Mikro F1 | Makro F1 | ≥0,10 | ≥0,50 | MAE px | MAPE % | ±%25 | Ortak |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| base | 81,32 | 76,19 | 45 | 2 | 0,6387 | 0,3664 | 44 | 16 | 419,44 | 80,94 | 10 | 8 |
| symmetric | 83,52 | 84,13 | 48 | 5 | 0,6363 | 0,3776 | 46 | 14 | 423,40 | 92,66 | 11 | 8 |
| dark | 83,52 | 80,95 | 48 | 3 | 0,6352 | 0,3751 | 45 | 15 | 424,00 | 115,11 | 12 | 10 |
| direction | 78,02 | 80,95 | 47 | 8 | 0,5958 | 0,3832 | 46 | 16 | 462,78 | 242,28 | 10 | 8 |
| half | 81,32 | 76,19 | 45 | 2 | 0,6403 | 0,3726 | 44 | 13 | 418,73 | 88,73 | 8 | 5 |
| third | 81,32 | 76,19 | 45 | 2 | 0,6408 | 0,3543 | 44 | 11 | 415,57 | 113,18 | 9 | 6 |
| thread | 81,32 | 76,19 | 45 | 2 | 0,6400 | 0,3676 | 44 | 16 | 419,52 | 80,96 | 10 | 8 |
| band | 81,32 | 76,19 | 45 | 2 | 0,6136 | 0,3660 | 44 | 16 | 475,59 | 81,18 | 10 | 8 |
| combined | 83,52 | 80,95 | 48 | 3 | 0,6329 | 0,3658 | 44 | 9 | 429,70 | 159,11 | 8 | 3 |
| plusLine | 79,12 | 84,13 | 50 | 9 | 0,5903 | 0,3722 | 45 | 10 | 486,81 | 324,73 | 8 | 4 |
| rawContrast | 86,81 | 85,71 | 52 | 3 | 0,6088 | 0,3845 | 48 | 12 | 512,37 | 277,80 | 9 | 6 |
| fallback | 86,81 | 85,71 | 51 | 3 | 0,6392 | 0,4281 | 50 | 19 | 418,46 | 75,49 | 12 | 9 |
| compact | 81,32 | 76,19 | 45 | 2 | 0,6393 | 0,3821 | 44 | 18 | 416,40 | 63,74 | 17 | 12 |
| selective | 86,81 | 85,71 | 51 | 3 | 0,6410 | 0,4471 | 50 | 22 | 415,54 | 58,65 | 18 | 12 |
| gate15 | 86,81 | 85,71 | 51 | 3 | 0,6397 | 0,4459 | 50 | 22 | 415,46 | 58,63 | 18 | 12 |
| gate20 | 82,42 | 79,37 | 47 | 3 | 0,6394 | 0,4060 | 46 | 20 | 416,19 | 61,86 | 17 | 12 |
| marginA | 87,91 | 85,71 | 51 | 2 | 0,6392 | 0,4281 | 50 | 19 | 418,46 | 75,49 | 12 | 9 |
| marginAB | 87,91 | 85,71 | 51 | 2 | 0,6398 | 0,4459 | 50 | 22 | 415,46 | 58,63 | 18 | 12 |

### Referans duyarlılığı · 7

| Aday | Acc % | Recall % | Temas | YA | Mikro F1 | Makro F1 | ≥0,10 | ≥0,50 | MAE px | MAPE % | ±%25 | Ortak |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| base | 82,42 | 79,37 | 47 | 3 | 0,6393 | 0,3946 | 46 | 17 | 410,35 | 76,19 | 11 | 8 |
| direction | 79,12 | 84,13 | 50 | 9 | 0,5920 | 0,4082 | 48 | 17 | 457,05 | 238,91 | 11 | 8 |
| thread | 82,42 | 79,37 | 47 | 3 | 0,6407 | 0,3959 | 46 | 17 | 409,10 | 76,10 | 11 | 8 |
| band | 82,42 | 79,37 | 47 | 3 | 0,6147 | 0,3942 | 46 | 17 | 465,60 | 76,42 | 11 | 8 |
| fallback | 90,11 | 92,06 | 54 | 4 | 0,6395 | 0,4547 | 52 | 19 | 409,41 | 71,28 | 14 | 10 |
| compact | 82,42 | 79,37 | 47 | 3 | 0,6397 | 0,4017 | 46 | 18 | 408,63 | 63,38 | 16 | 10 |
| marginA | 90,11 | 90,48 | 54 | 3 | 0,6396 | 0,4547 | 52 | 19 | 409,51 | 71,29 | 14 | 10 |
| marginAB | 90,11 | 90,48 | 54 | 3 | 0,6400 | 0,4683 | 52 | 22 | 407,54 | 57,00 | 19 | 12 |

[Tüm ölçümler 42](metrics42.csv) · [Tüm ölçümler 7](metrics7.csv) · [Kareler 42](cases42.csv) · [Kareler 7](cases7.csv). CSV içindeki err işaretli göreli hatadır. Normalde tanımsızdır. Her koşuda 18 satırdan biri mevcut yöntemdir. Ara kararlar aynı haritaları paylaşır.

## A · Hangi sinyal korunmalı?

[predictT.m](predictT.m) 5–26, 52–77. Hibrit Z>1 tepkisinin en az 6 piksellik parçaları ile mevcut son eleme öncesi destek birleşir. Yatay ROI sınırına yakın parçalar ve iki eksende 20 piksel açıklığı aşanlar dışarıda kalır. Yerel referans, kutunun 12 px dışına kadar uzanan ve içte üç piksellik tampon bırakan çevre halkasıdır. Sapma ölçeği max(2, 1,4826 MAD). Ham ve σ=1,25 yumuşatılmış gri parlaklık ayrı ölçülür.

- symmetric ve dark tek güçlü kanala da izin verir. İlkinde iki polarite, ikincide koyu yön ve daha gevşek kanal koşulu kullanılır. Z ve V tepeleri aynı pikselde olmak zorunda değildir. İki yöntemde de ek yanlış alarmlar çıktı.
- rawContrast en fazla 45 px, tepe Z≥1,3, ham koyuluk ≥0,8 ve yumuşatılmış koyuluk ≥1,5 yerel ölçek ister. V zorunlu değil. Tüm adayları eklemek ciddi taşmaya yol açtı. 42’de MAPE %277,8. Özellikle parlak ipliğin çevresindeki koyu izleri de ekleyebiliyor.
- fallback yalnız **iki üretim dalı da boşsa** ham koyuluk × Z tepesi en yüksek tek adayı geri alır. Kazanç az sayıda baskın kusur bulunan karelerde. Aynı karede başka bir alarm varken eksik kusuru kurtaramaz. 42’de 0002_000_02, 7’de 0016_000_01 yeni normal alarmları oldu. Güven puanını 1,5 ve 2 ile sınırlayan gate15/20, compact ile birlikte bile bu sorunu çözmedi.
- marginA yeni adayın üst ve alt kenarda dört piksellik sınır arama payını şart koşar. Mevcut tahminlere, ROI’ye ve GT’ye dokunmaz. En iyi adayın payı eksikse ikinciye geçmez. Normal alarmlardaki artış iki koşuda da kayboldu. Doğal kare kenarındaki gerçek bir kusuru kurtaramama riski var. Yanlış alarm garantisi çıkarılamaz.
- direction (27–38) iki yatay ölçekte düşey yumuşatma, 41 satır boyunca destek, yerel tepe ve en az 65 satır devamlılığı sınar. Ek temaslara karşı 42’de 8/28, 7’de 9/28 yanlış alarm. Düşey kolu önermiyorum.

## B · Adaydan sınıra

[predictT.m](predictT.m) 39–67 ve 74–110. Başlangıç maskesi aynı. Sabit büyütme veya küçültme taraması yapılmadı. İnce çizgide kesit yönü ve iki yanın kontrastını ayrı düşünme gerekçesi [Steger, 1998](https://nexp.pt/pdf/1998.PAMI.Steger.UnbiasedDetector.pdf) çalışmasındaki çizgi modeliyle ilişkilidir. Buradaki satır kesiti basitleştirilmiş kendi deneyimizdir, makalenin alt piksel yönteminin uygulaması değildir.

- **Noktalar.** half ve third, yerel kontrast tepesinin %50 ve %35’ini kullanır. İki polariteye uygulanınca küçük lekeler fazla büyüdü. combined, dark ile half birleşimidir. plusLine buna yönlü kararı ekler. İkisini de eledim.
- **compact.** Yalnız çevresinden koyu, ≤80 px, her iki eksen açıklığı ≤21 px, tepe kontrastı ≥3 çevre ölçeği olan bileşenler. Orijinal gri görüntü σ=1 ile süzülür. Dört piksel genişletilmiş arama kutusunda yerel arka plandan en az max(%65 tepe kontrastı, 2 çevre ölçeği) kadar ayrılan pikseller seçilir. İlk adayla kesişen bağlı parçalar kalır. Yeni alan 4 px altına düşerse veya öncekinin üç katını aşarsa eski maske korunur. Bu işlem ilk konumun çevresinde yeni bir fotometrik sınır arar. Birden çok parametre birlikte değişti, kazancın yalnız %65 eşiğinden geldiği söylenemez.
- **thread.** Uzun düşey bileşenlerin her satırında ±8 px çevre medyanı ve aynı işaretli yarı tepe genişliği ile kesit çıkarılır. Mikro F1 biraz artıyor. Ortak başarı sayısında kazanç yok.
- **band.** Uzun yatay dalda örgü gecikme yanıtının 15 satırlık yerel tepesinin %60’ı ve yatay süreklilik kullanıldı. 42’de 2.857 TP kaybı, MAE 475,59. Mevcut şeridi aynen tutmak daha iyi.
- **selective** fallback, compact ve iplik kesitini birleştirir. Mikro F1 en yüksek adaylardan biri, ama her iki koşuda bir ek normal alarm var. **marginAB** yalnız marginA ve compact birleşimidir. İlk 42 koşusunda 48.432 → 48.445 TP ve 19.504 → 19.292 FP. Mikro fark çok küçük. Makro F1 ve göreli hata, küçük nesnelerin iyileşmesini daha iyi gösteriyor.

## Vaka kontrolü ve karar

![Hedefli karşılaştırma](proof.png)

Soldan sağa ham görüntü, GT, DualStrict, selective, marginAB. Yeşil her sütunun kendi maskesi. Satırlar 0032_019_02, 0052_019_03, 0045_019_04, 0024_019_02 ve 0002_000_02. Son satırda selective alt sınıra alarm koyuyor. [proofT.m](proofT.m) yakınlaştırma için GT veya yanlış alarm merkezini kullanır. Algoritma bu bilgiyi almaz.

| 42’de yeni temas | GT | Son alan | TP | IoU |
|---|---:|---:|---:|---:|
|0030_019_02|12|17|11|0,611|
|0031_019_02|10|21|10|0,476|
|0032_019_02|10|14|9|0,600|
|0052_019_03|33|21|19|0,543|
|0107_025_03|28|14|14|0,500|
|0109_025_03|12|12|6|0,333|

Altı yeni temasın dördünde IoU ≥0,50. 0109’da alan tam eşitken yalnız altı piksel doğru. 7’de 0005_002_01 için 2.566 GT pikselinden yalnız üçü tutuldu. Bu temas pratik başarı değildir.

42’de 20 kusurluda IoU arttı, 10’unda azaldı. Alan mutlak hatası 23 karede düştü, 7’sinde arttı. 7’de bu sayılar 19/8 ve 19/9. Her iki koşuda ortak kriteri beş kare kazandı, biri kaybetti. 0035_019_02 için 42’de alan 25’ten gerçek 20’ye yaklaşırken IoU 0,500 → 0,481 oldu. 0045’te 46 gerçek piksele karşı tahmin 21 → 44, doğru piksel 19 → 34. 0024’te doğru piksel 35 → 28 düştü. Küçük parça, büyük bir kusurun kopmuş parçası da olabilir.

**Öneri.** Claude’un bulgularıyla karşılaştırmaya marginAB ve daha az riskli compact adaylarını taşıyın. Sunum için dondurulmuş sürümü koruyun. Yeni yöntemi ayrı development deneyi olarak anlatın. Küçük koyu kusurlardaki yarar iki seçimde de görüldü. Büyük alan MAE’si ilk koşuda yalnız %0,95 azaldı. Hâlâ 51/63 kare ortak koşulu sağlayamıyor. 0062, 0065, 0082 yanlış konumları ve 023 kırışıklıkları çözülmedi. Ek alarmı engelleyen sınır koşulu gözlenen hatadan türetildi. Daha sonra onay verilirse öncelik başka normal örneklerde ve kenara gelen gerçek küçük kusurlarda bu koşulun güvenilirliğini sınamak olmalı.

## Tekrarlama

MATLAB R2026b ve Image Processing Toolbox. Bu klasörde önceki bağımsız denetimin mevcut yardımcı fonksiyonları ve refs42.mat, refs7.mat dosyaları salt okunur kullanılır. Sadece bu klasörün çıktılarını yeniden yazar. Kaynak, config, GUI, rapor, slaytlar ve diğer denetimler değişmez. Git işlemi yapılmadı.

```matlab
cd('C:\School_Project\Image\audit\target16_codex')
% c42_ ve c7_ ara dosyaları yoksa önce cacheT(42) ve cacheT(7)
target(42)
target(7)
proofT
```

Önbellekte yalnız ROI içindeki 0,65 üstü skorlar ve kullanılan destekler saklanır. Karar eşikleri bu tabanın üzerindedir. Karar kodu ID, kumaş kusur etiketi ve GT almaz. [predictT.m](predictT.m) deneyleri birlikte hesapladığı için zamanlama kıyaslaması yapılamaz.
