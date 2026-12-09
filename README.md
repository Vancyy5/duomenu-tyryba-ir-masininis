# A02 deimantų klasifikavimas

Šiame projekte atliekamas daugiamačių duomenų(A02 aibės) klasifikavimas. Šis darbas pradedamas su po pirminio apdorojimo sutvarkyta duomenų aibe.
Naudojome antrojo darbo **C duomenų aibę**, sudarytą iš `A02.csv`. Duomenų paruošimas išlaikytas toks pat kaip antrajame darbe, kad rezultatai būtų palyginami.

- Sutvarkytos neteisingos ir trūkstamos reikšmės.
- Apskaičiuoti išvestiniai požymiai.

## Duomenų rinkinys

A02 duomenys aprašo realius apvaliai šlifuotus deimantus.

- Objektų skaičius: **4000**
- Stulpelių skaičius: **20**
- Skaitinių požymių skaičius: **19**
- Kategorinis požymis: `class`
- Klasės: **Ideal** ir **Premium**


Klasės subalansuotos: 2000 Ideal ir 2000 Premium (imb = 1, minority = 100 %)

Bazinė duomenų aibė: `ggplot2::diamonds`.

Pagrindiniai požymiai:

- `carat` – deimanto masė;
- `depth`, `table` – deimanto proporcijų rodikliai;
- `price` – kaina;
- `x`, `y`, `z` – geometriniai matmenys;
- `volume_xyz`, `area_xy`, `area_xz`, `area_yz`, `mean_dimension` – išvestiniai dydžio rodikliai;
- `price_per_carat`, `length_width_ratio`, `depth_ratio`, `table_depth_ratio`, `carat_per_volume`, `price_per_volume`, `dimension_cv` – išvestiniai santykiniai rodikliai.

---


Duomenys stratifikuotai padalyti į mokymo (3200: po 1600) ir testavimo (800: po 400)
imtis, seed = 42. Trūkstamos reikšmės pildytos medianomis, išskirtys
nustatytos pagal 3 × IQR taisyklę (vienoje CV iteracijoje pašalinta
vidutiniškai 11,8 objekto), taikytas robust scaling. Visi šie parametrai
apskaičiuoti tik iš mokymo dalies, validavimo objektai nešalinti.

## 2. Algoritmų parinkimas

| Algoritmas | Parinkimo priežastis |
|---|---|
| kNN | Paprastas, atstumais paremtas metodas |
| Naive Bayes | Greitas tikimybinis metodas (nepriklausomumo prielaida čia pažeista dėl koreliacijų) |
| Sprendimų medis | Lengvai interpretuojamas |
| Atsitiktinis miškas | Atsparus triukšmui ir koreliuotiems požymiams |
| Logistinė regresija | Tiesinis atskaitos modelis |
| SVM (RBF) | Gali sudaryti netiesines klasių ribas |

## 3. Testavimas su standartiniais parametrais

Taikyta 5 dalių stratifikuota kryžminė validacija mokymo imtyje. Testavimo
imtis (20 %) nenaudota. Pagrindinė metrika: **macro-F1**, klasifikavimo
slenkstis: 0,5.

Parametrai: kNN `k = 1`, SVM `cost = 1`, `gamma = 1/19`, atsitiktinis miškas
`ntree = 500`, `mtry = 4`, sprendimų medis `cp = 0,01`, `minsplit = 20`,
Naive Bayes `laplace = 0`, logistinė regresija `family = binomial`.

| Algoritmas | Macro-F1 (vid. ± SD) | Subalansuotas tikslumas | Tikslumas | ROC-AUC | Jautrumas Ideal | Jautrumas Premium | Laikas, s |
|---|---|---|---|---|---|---|---|
| Sprendimų medis | 0,9142 ± 0,0114 | 0,9144 | 0,9144 | 0,9144 | 0,9525 | 0,8762 | 0,042 |
| Atsitiktinis miškas | 0,9119 ± 0,0124 | 0,9119 | 0,9119 | 0,9703 | 0,9213 | 0,9025 | 1,398 |
| SVM (RBF) | 0,9075 ± 0,0070 | 0,9075 | 0,9075 | 0,9607 | 0,9075 | 0,9075 | 0,998 |
| Logistinė regresija | 0,8962 ± 0,0177 | 0,8962 | 0,8962 | 0,9504 | 0,8906 | 0,9019 | 0,030 |
| kNN | 0,8469 ± 0,0208 | 0,8469 | 0,8469 | 0,8469 | 0,8512 | 0,8425 | 0,012 |
| Naive Bayes | 0,7863 ± 0,0172 | 0,7869 | 0,7869 | 0,8740 | 0,8375 | 0,7362 | 0,112 |

## 4. Geriausių algoritmų atranka

Tolesnei analizei pagal macro-F1 atrinkti:

1. **Sprendimų medis** (0,9142): didžiausias vidurkis, greitas ir interpretuojamas.
2. **Atsitiktinis miškas** (0,9119): didžiausias ROC-AUC (0,9703).
3. **SVM (RBF)** (0,9075): mažiausias rezultatų kintamumas (SD = 0,0070).

Skirtumai tarp šių trijų algoritmų yra mažesni arba panašūs į jų standartinius
nuokrypius, todėl aiškaus lyderio šiame etape nėra.


---

## Individualus tyrimas – Decision Tree (Miglė)

Individualiam tyrimui pasirinktas sprendimų medžio (Decision Tree)
klasifikatorius, kuris pradiniame šešių klasifikatorių palyginime
pasiekė didžiausią Macro-F1 vidurkį.

Naudojama R biblioteka `rpart`, CART algoritmas ir Gini kriterijus.

### 1. Tyrimo metodika

- Duomenų aibė: `A02.csv`.
- Objektų skaičius: 4000.
- Požymių skaičius: 19 (7 baziniai ir 12 išvestinių).
- Klasės: Ideal (2000) ir Premium (2000).
- Atsitiktinė sėkla: `SEED = 42`.
- Mokymo imtis: 80 % (3200 objektų).
- Testavimo imtis: 20 % (800 objektų).
- Validavimas: 5 dalių stratifikuota kryžminė validacija.
- Pagrindinė metrika: Macro-F1.

Visose CV dalyse išlaikomos vienodos klasių proporcijos.
Kiekvienoje iteracijoje prieš išskirčių šalinimą naudojami
2560 mokymo ir 640 validavimo objektų.

Kadangi klasės yra subalansuotos, papildomas balansavimas
netaikomas. Statistiniai duomenų apdorojimo parametrai
nustatomi kiekvienos CV iteracijos mokymo dalyje.

### 2. Pradinio klasifikatoriaus rezultatai

Atkurti bendrame grupės tyrime gauti sprendimų medžio
rezultatai su standartinėmis hiperparametrų reikšmėmis.

| Rodiklis | Reikšmė |
|---|---:|
| Macro-F1 vidurkis | 0.914209 |
| Macro-F1 SD | 0.011393 |
| Accuracy | 0.914375 |
| Balanced Accuracy | 0.914375 |
| ROC-AUC | 0.914375 |
| Recall Ideal | 0.952500 |
| Recall Premium | 0.876250 |

#### Atskirų CV dalių rezultatai

| CV dalis | Macro-F1 | Accuracy |
|---:|---:|---:|
| 1 | 0.899525 | 0.900000 |
| 2 | 0.929674 | 0.929688 |
| 3 | 0.912355 | 0.912500 |
| 4 | 0.920242 | 0.920313 |
| 5 | 0.909247 | 0.909375 |

Pradinis modelis pasižymi aukšta klasifikavimo kokybe
ir nedideliu rezultatų kintamumu tarp CV dalių.
Ideal klasė atpažįstama geriau nei Premium klasė.

### 3. Hiperparametrų paieškos tinklelis (Grid Search)

Tyrimui pasirinkti keturi sprendimų medžio hiperparametrai.

| Parametras | Paskirtis | Standartinė reikšmė | Tiriamos reikšmės |
|---|---|---:|---|
| `cp` | Medžio sudėtingumo kontrolė | 0.01 | 0, 0.001, 0.005, 0.01, 0.02, 0.05 |
| `maxdepth` | Maksimalus medžio gylis | 30 | 2, 3, 5, 7, 10, 15, 30 |
| `minsplit` | Minimalus objektų skaičius dalijamame mazge | 20 | 10, 20, 30, 50 |
| `minbucket` | Minimalus objektų skaičius galutiniame mazge | 7 | 3, 5, 7, 10 |

Parametrų kombinacijos sudarytos naudojant `expand.grid()` funkciją.

Pritaikytas pasirinktas apribojimas:

`minsplit >= 2 * minbucket`

- Pradinis parametrų kombinacijų skaičius: 672.
- Atmestų kombinacijų skaičius: 84.
- Tiriamų kombinacijų skaičius: 588.
- CV dalių skaičius: 5.
- Planuojamas modelių mokymų skaičius: 2940.

Optimalūs hiperparametrai bus parenkami pagal didžiausią
Macro-F1 vidurkį, papildomai atsižvelgiant į rezultatų
standartinį nuokrypį ir medžio sudėtingumą.

### 4. Tyrimo failai

- `decision_tree.R` – individualaus tyrimo programinis kodas.
- `vykdymas.R` – bendras grupės programinis kodas.
- `rezultatai/decision_tree/` – individualaus tyrimo rezultatai.
- `grafikai/decision_tree/` – individualaus tyrimo grafikai.
- `rezultatai/decision_tree/parametru_tinklelis.csv` – hiperparametrų kombinacijos.

### 5. Hiperparametrų optimizavimas

Atliktas visų 588 hiperparametrų kombinacijų tyrimas,
naudojant 5 dalių stratifikuotą kryžminę validaciją.

Kiekvienai CV iteracijai duomenų apdorojimo parametrai
nustatyti tik iš tos iteracijos mokymo dalies.
Kiekvienai parametrų kombinacijai ir CV daliai
sukurtas naujas, prieš tai nemokytas klasifikatorius.

- Ištirtos parametrų kombinacijos: 588.
- Atlikti modelių mokymai: 2940.
- Bendras vykdymo laikas: 79.35 s.
- Vidutinis vieno mokymo ir vertinimo ciklo laikas: 0.027 s.
- Pagrindinis atrankos kriterijus: validavimo Macro-F1 vidurkis.
- Papildomi kriterijai: standartinis nuokrypis ir medžio lapų skaičius.

#### 5.1. Dešimt geriausių parametrų kombinacijų

| Nr. | cp | maxdepth | minsplit | minbucket | Macro-F1 | SD | Lapų vidurkis |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 15 | 0.005 | 5 | 10 | 3 | 0.91423 | 0.011379 | 2.6 |
| 21 | 0.005 | 7 | 10 | 3 | 0.91423 | 0.011379 | 2.6 |
| 27 | 0.005 | 10 | 10 | 3 | 0.91423 | 0.011379 | 2.6 |
| 33 | 0.005 | 15 | 10 | 3 | 0.91423 | 0.011379 | 2.6 |
| 39 | 0.005 | 30 | 10 | 3 | 0.91423 | 0.011379 | 2.6 |
| 57 | 0.005 | 5 | 20 | 3 | 0.91423 | 0.011379 | 2.6 |
| 63 | 0.005 | 7 | 20 | 3 | 0.91423 | 0.011379 | 2.6 |
| 69 | 0.005 | 10 | 20 | 3 | 0.91423 | 0.011379 | 2.6 |
| 75 | 0.005 | 15 | 20 | 3 | 0.91423 | 0.011379 | 2.6 |
| 81 | 0.005 | 30 | 20 | 3 | 0.91423 | 0.011379 | 2.6 |

Visos dešimt geriausių parametrų kombinacijų pasižymėjo
vienodais pateiktais klasifikavimo kokybės rodikliais,
standartiniu nuokrypiu ir medžio lapų skaičiumi.

Pastebėta, kad visose šiose kombinacijose cp = 0.005.
Tikėtina, kad šis parametras turi didžiausią įtaką
medžio augimui tarp geriausių kombinacijų.

#### 5.2. Parinkta optimali parametrų kombinacija

Atrinkta parametrų kombinacija Nr. 15.

| Parametras | Pradinė reikšmė | Optimizuota reikšmė |
|---|---:|---:|
| cp | 0.01 | 0.005 |
| maxdepth | 30 | 5 |
| minsplit | 20 | 10 |
| minbucket | 7 | 3 |

Pasirinkta kombinacija nėra vienintelė optimali,
nes keli skirtingi parametrų deriniai davė
vienodus klasifikavimo rezultatus.

### 6. Pradinio ir optimizuoto modelio palyginimas

| Rodiklis | Pradinis | Optimizuotas |
|---|---:|---:|
| Macro-F1 | 0.914209 | 0.91423 |
| Macro-F1 SD | 0.011393 | 0.011379 |
| Accuracy | 0.914375 | 0.91438 |
| Balanced Accuracy | 0.914375 | 0.91438 |
| ROC-AUC | 0.914375 | 0.92179 |
| Recall Ideal | 0.95250 | 0.94500 |
| Recall Premium | 0.87625 | 0.88375 |

![Pradinio ir optimizuoto modelio palyginimas](grafikai/decision_tree/modeliu_palyginimas.png)

Optimizavus hiperparametrus Macro-F1, Accuracy ir
Balanced Accuracy rodikliai praktiškai nepasikeitė.

ROC-AUC padidėjo nuo 0.914375 iki 0.92179,
todėl pagerėjo modelio gebėjimas atskirti klases
pagal prognozuojamas tikimybes.

Premium klasės jautrumas padidėjo nuo 0.87625
iki 0.88375, t. y. 0.75 procentinio punkto.
Ideal klasės jautrumas sumažėjo nuo 0.95250
iki 0.94500, t. y. 0.75 procentinio punkto.

Skirtumas tarp abiejų klasių jautrumo sumažėjo
nuo 7.625 iki 6.125 procentinio punkto.

Optimizuotas modelis tolygiau atpažįsta abi klases,
tačiau bendras klasifikavimo tikslumas praktiškai
nepasikeitė.

### 7. Persimokymo analizė

Persimokymas vertinamas lyginant optimizuoto
klasifikatoriaus mokymo ir validavimo imčių
Macro-F1 rezultatus.

| Rodiklis | Reikšmė |
|---|---:|
| Mokymo Macro-F1 vidurkis | 0.91615 |
| Validavimo Macro-F1 vidurkis | 0.91423 |
| Mokymo ir validavimo skirtumas | 0.0019166 |
| Vidutinis medžio lapų skaičius | 2.6 |

![Sprendimų medžio persimokymo analizė](grafikai/decision_tree/persimokymo_analize.png)

Mokymo ir validavimo Macro-F1 reikšmės visose
penkiose CV dalyse yra panašios.

Antroje ir ketvirtoje CV dalyse validavimo
rezultatai yra geresni už mokymo rezultatus.
Tai gali būti susiję su skirtingu mokymo ir
validavimo objektų sudėtingumu.

Mokymo ir validavimo rezultatų vidurkių skirtumas
siekia tik 0.192 procentinio punkto, todėl ryškių
persimokymo požymių kryžminės validacijos metu
nenustatyta.

Vidutinis medžio lapų skaičius yra 2.6.
Nors maksimalus leidžiamas medžio gylis yra 5,
suformuojamas nesudėtingas ir lengvai
interpretuojamas modelis.

### 8. Klasifikavimo rezultatų stabilumo analizė

Pradinio ir optimizuoto klasifikatorių stabilumas
vertinamas pagal penkių kryžminės validacijos
dalių Macro-F1 reikšmių pasiskirstymą.

| Modelis | Macro-F1 vidurkis | Standartinis nuokrypis |
|---|---:|---:|
| Pradinis | 0.914209 | 0.011393 |
| Optimizuotas | 0.91423 | 0.011379 |

![Sprendimų medžio CV rezultatų stabilumas](grafikai/decision_tree/cv_boxplot.png)

Grafike:

- Juodi taškai žymi atskirų CV dalių rezultatus.
- Baltas rombas žymi rezultatų vidurkį.
- Horizontali linija dėžutėje žymi medianą.
- Dėžutė žymi intervalą tarp pirmojo ir trečiojo kvartilių.
- Ūsai žymi rezultatų ribas pagal boxploto taisyklę.

Abiejų modelių rezultatų pasiskirstymai yra
beveik identiški. Jų vidurkiai, medianos ir
tarpkvartiliniai intervalai yra panašūs.

Optimizuoto modelio standartinis nuokrypis
sumažėjo nuo 0.011393 iki 0.011379.

Hiperparametrų optimizavimas neturėjo pastebimos
įtakos modelio stabilumui. Vertinimas pagrįstas
penkiomis kryžminės validacijos dalimis.

### 9. Tarpinės išvados

1. Ištirtos 588 sprendimų medžio hiperparametrų
   kombinacijos, iš viso atlikta 2940 modelių mokymų.

2. Atrinkti parametrai: cp = 0.005, maxdepth = 5,
   minsplit = 10 ir minbucket = 3.

3. Hiperparametrų optimizavimas praktiškai nepagerino
   pagrindinės klasifikavimo kokybės metrikos Macro-F1.

4. Standartiniai sprendimų medžio parametrai jau
   buvo tinkami tiriamai duomenų aibei.

5. Optimizuotas modelis pasižymi geresniu ROC-AUC
   rodikliu ir tolygesniu abiejų klasių atpažinimu.

6. Ryškių persimokymo požymių nenustatyta.

7. Hiperparametrų optimizavimas neturėjo pastebimos
   įtakos klasifikavimo rezultatų stabilumui.

8. Optimizuotas sprendimų medis išliko nesudėtingas,
   vidutiniškai turintis 2.6 galutinio mazgo.

Rezultatai yra preliminarūs, nes nepriklausomas
testavimas dar neatliktas. Taip pat reikia įvertinti
galimą duomenų nutekėjimą atkuriant klaidingas
požymių reikšmes pagal klasių žymes.

### 10. Sugeneruoti rezultatų failai

Visi individualaus tyrimo rezultatai saugomi
aplanke `rezultatai/decision_tree/`.

| Failas | Turinys |
|---|---|
| `parametru_tinklelis.csv` | 588 hiperparametrų kombinacijos |
| `cv_visi_rezultatai.csv` | 2940 modelių mokymo ir validavimo rezultatų |
| `cv_suvestine.csv` | Visų 588 kombinacijų apibendrinti rezultatai |
| `top10_parametru.csv` | 10 geriausių parametrų kombinacijų |
| `geriausi_parametrai.csv` | Atrinktos kombinacijos parametrai ir rezultatai |
| `modeliu_palyginimas.csv` | Pradinio ir optimizuoto modelio palyginimas |
| `persimokymo_analize.csv` | Mokymo ir validavimo Macro-F1 rezultatai |
| `cv_boxplot.csv` | Atskirų CV dalių rezultatai |

Grafikai saugomi aplanke `grafikai/decision_tree/`.

| Failas | Turinys |
|---|---|
| `modeliu_palyginimas.png` | Klasifikavimo kokybės rodiklių palyginimas |
| `persimokymo_analize.png` | Mokymo ir validavimo rezultatų palyginimas |
| `cv_boxplot.png` | Klasifikavimo rezultatų stabilumo analizė |

### 11. Hiperparametrų įtakos analizė

Siekiant nustatyti atskirų hiperparametrų įtaką
klasifikavimo kokybei, keičiamas vienas parametras,
o likę trys paliekami optimalūs.

Analizei naudojami anksčiau atlikto Grid Search rezultatai.
Papildomas modelių mokymas neatliekamas.

Grafikuose pateikiami mokymo ir validavimo Macro-F1
vidurkiai, validavimo standartinis nuokrypis (± SD)
ir pažymėta pasirinkta optimali parametro reikšmė.

#### 11.1. Medžio sudėtingumo parametro (cp) įtaka

| cp | Mokymo Macro-F1 | Validavimo Macro-F1 | SD | Lapų vidurkis |
|---:|---:|---:|---:|---:|
| 0 | 0.925979 | 0.908731 | 0.012010 | 14.2 |
| 0.001 | 0.923858 | 0.912480 | 0.008472 | 8.0 |
| 0.005 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 0.01 | 0.914479 | 0.914209 | 0.011393 | 2.0 |
| 0.02 | 0.914479 | 0.914209 | 0.011393 | 2.0 |
| 0.05 | 0.914479 | 0.914209 | 0.011393 | 2.0 |

![CP parametro įtaka](grafikai/decision_tree/cp_itaka.png)

Esant cp = 0, gaunamas didžiausias mokymo Macro-F1,
tačiau mažiausias validavimo Macro-F1 tarp tirtų
cp reikšmių. Tai rodo persimokymo požymius.

Didinant cp reikšmę, mažėja medžio sudėtingumas
ir mokymo bei validavimo rezultatų skirtumas.

Vidutinis medžio lapų skaičius sumažėja nuo 14.2
iki 2.6, kai cp padidinamas nuo 0 iki 0.005.

Didžiausias validavimo Macro-F1 (0.914234)
pasiekiamas, kai cp = 0.005.

Toliau didinant cp nuo 0.01 iki 0.05,
klasifikavimo rezultatai ir medžio sudėtingumas
nebesikeičia.

#### 11.2. Maksimalaus medžio gylio (maxdepth) įtaka

| maxdepth | Mokymo Macro-F1 | Validavimo Macro-F1 | SD | Lapų vidurkis |
|---:|---:|---:|---:|---:|
| 2 | 0.914479 | 0.914209 | 0.011393 | 2.0 |
| 3 | 0.914479 | 0.914209 | 0.011393 | 2.0 |
| 5 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 7 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 10 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 15 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 30 | 0.916151 | 0.914234 | 0.011379 | 2.6 |

![Maksimalaus medžio gylio įtaka](grafikai/decision_tree/maxdepth_itaka.png)

Didinant maksimalų medžio gylį nuo 2 iki 5,
validavimo Macro-F1 pagerėja labai nežymiai.

Didinant maksimalų gylį nuo 5 iki 30,
klasifikavimo rezultatai nesikeičia.

Tai galima paaiškinti tuo, kad cp parametras
jau apriboja medžio augimą, todėl didesnis
leistinas medžio gylis nesukuria papildomų dalijimų.

Pasirinkta maxdepth = 5, nes tai mažiausias
iš tirtų maksimalių gylių, su kuriuo pasiekiamas
geriausias validavimo rezultatas.

#### 11.3. Minimalaus dalijamo mazgo dydžio (minsplit) įtaka

| minsplit | Mokymo Macro-F1 | Validavimo Macro-F1 | SD | Lapų vidurkis |
|---:|---:|---:|---:|---:|
| 10 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 20 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 30 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 50 | 0.916151 | 0.914234 | 0.011379 | 2.6 |

![Minimalaus dalijamo mazgo dydžio įtaka](grafikai/decision_tree/minsplit_itaka.png)

Visos tirtos minsplit reikšmės davė vienodus
mokymo ir validavimo rezultatus.

Nustatyta, kad, esant kitiems fiksuotiems
optimaliems hiperparametrams, minsplit neturėjo
pastebimos įtakos klasifikavimo kokybei,
rezultatų stabilumui ir medžio sudėtingumui.

#### 11.4. Minimalaus galutinio mazgo dydžio (minbucket) įtaka

| minbucket | Mokymo Macro-F1 | Validavimo Macro-F1 | SD | Lapų vidurkis |
|---:|---:|---:|---:|---:|
| 3 | 0.916151 | 0.914234 | 0.011379 | 2.6 |
| 5 | 0.916151 | 0.914234 | 0.011379 | 2.6 |

![Minimalaus galutinio mazgo dydžio įtaka](grafikai/decision_tree/minbucket_itaka.png)

Fiksuojant minsplit = 10 ir taikant pasirinktą
apribojimą minsplit >= 2 * minbucket,
analizuojamos minbucket reikšmės 3 ir 5.

Abi parametro reikšmės davė identiškus
klasifikavimo kokybės ir stabilumo rezultatus.

Tarp šių dviejų reikšmių minbucket parametro
įtakos klasifikavimo kokybei nenustatyta.

#### 11.5. Hiperparametrų įtakos apibendrinimas

| Parametras | Pastebėta įtaka |
|---|---|
| cp | Didžiausia įtaka klasifikavimo kokybei ir medžio sudėtingumui |
| maxdepth | Labai nedidelė įtaka |
| minsplit | Įtakos nenustatyta |
| minbucket | Įtakos nenustatyta tarp tirtų reikšmių |

Didžiausią įtaką sprendimų medžio klasifikavimo
kokybei ir sudėtingumui turėjo cp parametras.

Mažos cp reikšmės leido suformuoti sudėtingesnius
medžius, tačiau padidino mokymo ir validavimo
rezultatų skirtumą.

Pasirinkus cp = 0.005, pasiekiamas didžiausias
validavimo Macro-F1 vidurkis ir išlaikomas
nedidelis medžio sudėtingumas.

Kitų hiperparametrų įtaka, esant fiksuotoms
optimalioms parametrų reikšmėms, buvo labai
nedidelė arba nepastebima.

Tai paaiškina, kodėl skirtingos hiperparametrų
kombinacijos davė vienodus klasifikavimo rezultatus.

### 12. Papildomi tyrimo failai

| Rezultatų failas | Turinys |
|---|---|
| `cp_itaka.csv` | CP parametro tyrimo rezultatai |
| `maxdepth_itaka.csv` | Maksimalaus medžio gylio tyrimo rezultatai |
| `minsplit_itaka.csv` | Minimalaus dalijamo mazgo dydžio tyrimas |
| `minbucket_itaka.csv` | Minimalaus galutinio mazgo dydžio tyrimas |

| Grafiko failas | Turinys |
|---|---|
| `cp_itaka.png` | Medžio sudėtingumo parametro įtaka |
| `maxdepth_itaka.png` | Maksimalaus medžio gylio įtaka |
| `minsplit_itaka.png` | Minimalaus dalijamo mazgo dydžio įtaka |
| `minbucket_itaka.png` | Minimalaus galutinio mazgo dydžio įtaka |

#### 11.6. Vienodai gerų hiperparametrų kombinacijų analizė

Iš 588 tirtų hiperparametrų kombinacijų nustatyta
70 kombinacijų, pasižyminčių vienodais geriausiais
atrankos rodikliais.

- Vienodai gerų kombinacijų skaičius: 70.
- Visų kombinacijų dalis: 11.90 %.
- Validavimo Macro-F1 vidurkis: 0.914234.
- Standartinis nuokrypis: 0.011379.
- Vidutinis medžio lapų skaičius: 2.6.

| Parametras | Vienodai gerų kombinacijų reikšmės |
|---|---|
| cp | 0.005 |
| maxdepth | 5, 7, 10, 15, 30 |
| minsplit | 10, 20, 30, 50 |
| minbucket | 3, 5, 7, 10 |

Visose 70 kombinacijų cp reikšmė yra vienoda,
o kitų parametrų reikšmės skiriasi.

Tai papildomai patvirtina, kad cp parametras
atlieka svarbiausią vaidmenį tarp geriausių
tirtų hiperparametrų kombinacijų.

Tolesniam tyrimui pasirinkta kombinacija Nr. 15:

- cp = 0.005;
- maxdepth = 5;
- minsplit = 10;
- minbucket = 3.

Pasirinkta kombinacija nėra vienintelė optimali,
tačiau atitinka visus nustatytus atrankos kriterijus.

Visos 70 kombinacijų išsaugotos faile
`rezultatai/decision_tree/vienodai_geros_kombinacijos.csv`.








## Individualus tyrimas – atsitiktinis miškas (Neda)

### 1. Tyrimo metodika

Atsitiktinis miškas tiriamas naudojant R paketą `randomForest`.
Naudojami tie patys 19 požymių, duomenų paruošimas, mokymo ir
testavimo indeksai bei CV dalys kaip bendrame grupės tyrime.

- Duomenų aibė: 4000 deimantų, po 2000 Ideal ir Premium.
- Mokymo imtis: 3200 objektų.
- Galutinio testavimo imtis: 800 objektų.
- Validavimas: 5 dalių stratifikuota kryžminė validacija.
- Kiekvienoje validavimo dalyje: 640 objektų, po 320 kiekvienos klasės.
- Atsitiktinė sėkla: 42.
- Pagrindinis parametrų atrankos rodiklis: macro-F1.
- Teigiama klasė: Premium; prognozių slenkstis: 0,5.

Hiperparametrai parenkami tik mokymo imties CV.
Galutinė testavimo imtis šiame etape nevertinama.


### 2. Pradinio atsitiktinio miško rezultatai

Pradinis modelis vertintas taikant 5 dalių stratifikuotą
kryžminę validaciją mokymo imtyje. Naudoti standartiniai
parametrai: `ntree = 500`, `mtry = 4`, `nodesize = 1`.

| Rodiklis | CV vidurkis | SD |
|---|---:|---:|
| Macro-F1 | 0,911856 | 0,012404 |
| Tikslumas | 0,911875 | 0,012382 |
| Balansuotas tikslumas | 0,911875 | 0,012382 |
| ROC-AUC | 0,970319 | 0,005977 |
| Ideal jautrumas | 0,921250 | 0,006011 |
| Premium jautrumas | 0,902500 | 0,022686 |

Ideal klasės jautrumas buvo 1,875 procentinio punkto didesnis
nei Premium. ROC-AUC rodo klasių atskyrimą pagal modelio
įverčius, o macro-F1 vertina prognozes su pasirinktu 0,5
slenksčiu, todėl šių rodiklių reikšmės neprivalo sutapti.

Tai pradinio modelio CV rezultatai. Galutinė testavimo
imtis dar nevertinta.

Rezultatai išsaugoti:
- `rezultatai/random_forest/pradinio_modelio_cv_dalys.csv`
- `rezultatai/random_forest/pradinio_modelio_suvestine.csv`




### 3. Hiperparametrų paieška

| Parametras | Paskirtis | Pradinė reikšmė | Tiriamos reikšmės |
|---|---|---:|---|
| `ntree` | Medžių skaičius | 500 | 200, 500, 1000 |
| `mtry` | Atsitiktinai atrenkamų požymių kandidatų skaičius kiekviename dalijime | 4 | 2, 4, 8, 19 |
| `nodesize` | Minimalus galutinio mazgo dydis | 1 | 1, 5, 15 |

Tikrinamas mažesnis ir didesnis medžių skaičius bei skirtingas
medžių sudėtingumas. Kai `mtry = 19`, kiekviename dalijime
svarstomi visi požymiai.

Sudaryti 36 parametrų deriniai. Kiekvienas vertinamas tomis
pačiomis 5 CV dalimis, todėl numatyta 180 modelių mokymų.
Standartinis parametrų derinys taip pat įtrauktas į paiešką.

Parametrai parenkami pagal didžiausią CV macro-F1 vidurkį.
Sutapus vidurkiams, pirmenybė teikiama mažesniam SD,
tada mažesniam medžių skaičiui, didesniam `nodesize`
ir mažesniam `mtry`.



### 4. Hiperparametrų tyrimo rezultatai

Atliktas 36 parametrų derinių tyrimas su 5 dalių CV –
iš viso 180 modelių mokymų. Tyrimas truko apie 9,94 min.

Pagal didžiausią CV macro-F1 vidurkį pasirinktas
27-asis derinys: `ntree = 1000`, `mtry = 2`, `nodesize = 15`.

| Rodiklis | Pradinis modelis | Parinktas modelis |
|---|---:|---:|
| CV macro-F1 | 0,911856 | 0,912794 |
| CV macro-F1 SD | 0,012404 | 0,012581 |
| CV tikslumas | 0,911875 | 0,912813 |
| CV ROC-AUC | 0,970319 | 0,967036 |
| Mokymo macro-F1 | 1,000000 | 0,950710 |
| Mokymo ir validavimo macro-F1 skirtumas | 0,088144 | 0,037916 |

Macro-F1 padidėjo apie 0,094 procentinio punkto, tačiau
ROC-AUC sumažėjo. Todėl parinktas modelis nepagerino
visų rodiklių.

Padidinus `nodesize`, mokymo ir validavimo rezultatų
skirtumas sumažėjo nuo 8,81 iki 3,79 procentinio punkto.
Tai rodo mažesnį prisitaikymą prie mokymo objektų,
tačiau savaime neįrodo, kad persimokymo visiškai nėra.

26-ojo derinio su 500 medžių macro-F1 buvo beveik toks
pats (0,912791), o SD mažesnis (0,009217). Pasirinktas
27-asis derinys pagal iš anksto numatytą didžiausio
CV vidurkio kriterijų; aiškaus pranašumo prieš
26-ąjį derinį šie rezultatai nepatvirtina.

Galutinė testavimo imtis parametrams parinkti nenaudota.



### 5. Galutinio modelio testavimas

Pasirinkus parametrus (`ntree = 1000`, `mtry = 2`,
`nodesize = 15`), galutinis modelis išmokytas visa mokymo
imtimi. Po bendrame protokole numatyto išskirčių šalinimo
liko 3185 objektai: 1592 Ideal ir 1593 Premium.

Testuoti visi 800 atidėtos imties objektų. Testavimo
objektai dėl išskirčių nešalinti. Naudotas 0,5 slenkstis.

| Rodiklis | Testavimo rezultatas |
|---|---:|
| Tikslumas | 0,917500 |
| Macro-F1 | 0,917467 |
| Balansuotas tikslumas | 0,917500 |
| ROC-AUC (Premium – teigiama klasė) | 0,974503 |

| Klasė | Objektų skaičius | Preciziškumas | Jautrumas | F1 |
|---|---:|---:|---:|---:|
| Ideal | 400 | 0,901442 | 0,937500 | 0,919118 |
| Premium | 400 | 0,934896 | 0,897500 | 0,915816 |

Teisingai klasifikuoti 734 objektai, klaidingai – 66.
Ideal klasės jautrumas buvo 4 procentiniais punktais
didesnis, tačiau Premium prognozės pasižymėjo didesniu
preciziškumu.

Testavimo rezultatai nenaudojami tolesniam parametrų
ar klasifikavimo slenksčio parinkimui.


### 6. Klaidų matrica

| Tikroji klasė \ Prognozuota | Ideal | Premium |
|---|---:|---:|
| Ideal | 375 | 25 |
| Premium | 41 | 359 |

Premium objektai dažniau klaidingai priskirti Ideal klasei
(41 atvejis) nei Ideal objektai – Premium klasei (25 atvejai).

![Atsitiktinio miško klaidų matrica](grafikai/random_forest/klaidu_matrica.png)



### 7. ROC ir PR kreivių analizė

Kreivės sudarytos pagal galutinio modelio įverčius
800 objektų testavimo imtyje. Teigiama klasė – Premium.

| Rodiklis | Reikšmė |
|---|---:|
| ROC-AUC | 0,974503 |
| PR-AUC | 0,976452 |

ROC kreivė rodo jautrumo ir klaidingai teigiamų prognozių
dalies santykį keičiant slenkstį. PR kreivė parodo
preciziškumo ir jautrumo santykį.

PR grafiko punktyrinė linija ties 0,5 atitinka Premium
klasės dalį testavimo imtyje. PR-AUC apskaičiuotas
trapecijų metodu, vienodus įverčius turinčius objektus
įtraukiant kartu. Pradinis PR taškas: recall = 0,
precision = 1.

AUC rezultatai rodo gerą klasių atskyrimą pagal modelio
įverčius, tačiau nereiškia tokio pat klasifikavimo
tikslumo su konkrečiu slenksčiu.

![ROC kreivė](grafikai/random_forest/ROC_kreive.png)

![PR kreivė](grafikai/random_forest/PR_kreive.png)



### 8. Klaidingai klasifikuotų objektų analizė

Atrinkti penki didelį prognozuotos klasės įvertį turintys
klaidų atvejai, įtraukiant abi klaidų kryptis. Jie palyginti
su mokymo klasių požymių profiliais originaliais vienetais.

Mokymo imtyje Ideal klasės `table` mediana buvo 56
(tarpkvartilinis intervalas 55–57), Premium – 59 (58–60).
`table_depth_ratio` medianos buvo atitinkamai 0,9076 ir
0,9571. Šis santykis apskaičiuotas iš `table` ir `depth`,
todėl nėra nepriklausomas papildomas matavimas.

| ID | Tikroji klasė | Prognozuota | Premium įvertis | table | depth | table/depth |
|---:|---|---|---:|---:|---:|---:|
| 1206 | Ideal | Premium | 0,963 | 60 | 59,5 | 1,0084 |
| 2017 | Ideal | Premium | 0,887 | 59 | 61,6 | 0,9578 |
| 2118 | Premium | Ideal | 0,039 | 54 | 62,2 | 0,8682 |
| 3576 | Premium | Ideal | 0,052 | 54 | 62,7 | 0,8612 |
| 3856 | Premium | Ideal | 0,057 | 55 | 61,9 | 0,8885 |

- **1206:** nors deimantas mažas ir pigus (0,31 ct, 749),
  jo `table = 60` patenka į Premium tarpkvartilinį intervalą.
  Mažas `depth` lemia aukštą `table/depth` santykį.
- **2017:** `table = 59` ir santykis 0,9578 artimi Premium
  medianoms, nors tikroji klasė yra Ideal.
- **2118:** `table = 54` ir santykis 0,8682 mažesni už
  abiejų klasių medianas, tačiau artimesni Ideal profiliui.
- **3576:** `table = 54`, didesnis `depth = 62,7` ir mažas
  santykis 0,8612 galėjo prisidėti prie Ideal prognozės.
- **3856:** `table = 55` sutampa su Ideal pirmuoju kvartiliu,
  o santykis 0,8885 artimesnis Ideal nei Premium medianai.

Šie atvejai rodo, kad atskirų objektų proporcijos gali
labiau priminti kitos klasės profilį. Tai galimas klaidų
paaiškinimas, o ne įrodytas kiekvieno sprendimo mechanizmas.
Penki atrinkti atvejai neapibūdina visų 66 klaidų.
Modelio parametrai pagal šią analizę nekeičiami.



### 9. Požymių svarba

Požymių svarba įvertinta galutinio miško mokymo duomenimis,
naudojant OOB permutacijas (`type = 1`, `scale = FALSE`).

| Požymis | Vidutinis OOB tikslumo sumažėjimas |
|---|---:|
| table | 0,191491 |
| table_depth_ratio | 0,101662 |
| x | 0,037472 |
| mean_dimension | 0,032981 |
| area_xy | 0,032706 |

Didžiausia svarba nustatyta proporcijų požymiams `table`
ir `table_depth_ratio`. Atsitiktinai sumaišius jų reikšmes,
OOB tikslumas sumažėjo labiausiai. Tai dera su mokymo
klasių profilių ir pasirinktų klaidų analize.

Svarba apibūdina šio modelio naudojamą informaciją,
o ne priežastinį požymio poveikį klasei. Kadangi daug
požymių stipriai koreliuoja, jų svarba gali pasidalyti.
Mažesnė atskiro požymio svarba savaime nereiškia,
kad jį galima pašalinti nepakeitus rezultatų.

![Požymių svarba](grafikai/random_forest/pozymiu_svarba.png)

![Pradinio ir parinkto atsitiktinio miško CV rezultatų palyginimas](grafikai/random_forest/cv_modeliu_palyginimas.png)

Parinkto modelio vidutinis macro-F1 padidėjo nuo 0,911856 iki 0,912794, tačiau rezultatų sklaida buvo panaši. Taigi parametrų derinimas davė tik nedidelį pagerėjimą.


### 10. Tyrimo atkūrimas

Tyrimo kodas pateiktas faile `random_forest.R`.
Jis paleidžiamas iš projekto pagrindinio aplanko:

```r
source("random_forest.R", encoding = "UTF-8")


**Svarbu:** vidinį R kodo bloką README užbaik trimis atgaliniais apostrofais, kaip parodyta.

Tada paspausk **Ctrl + S** abiejuose failuose. Liko tavo dalies išvados ir Git patikra prieš įkeliant.


### 11. Atsitiktinio miško tyrimo išvados

1. Ištyrus 36 parametrų derinius su 5 dalių CV, pasirinkti
   `ntree = 1000`, `mtry = 2`, `nodesize = 15`.
   CV macro-F1 padidėjo nuo 0,911856 iki 0,912794.
   Pagerėjimas buvo nedidelis, o ROC-AUC sumažėjo
   nuo 0,970319 iki 0,967036.

2. Galutinį modelį įvertinus su 800 testavimo objektų,
   teisingai klasifikuoti 734 objektai (91,75 %).
   Macro-F1 siekė 0,917467, balansuotas tikslumas – 0,917500,
   ROC-AUC – 0,974503, PR-AUC – 0,976452.

3. Ideal klasės jautrumas siekė 93,75 %, Premium – 89,75 %.
   Premium objektai dažniau klaidingai priskirti Ideal
   klasei (41 atvejis) nei priešinga kryptimi (25 atvejai).

4. OOB permutacijų analizėje svarbiausi buvo `table`
   ir `table_depth_ratio`: jų svarbos reikšmės siekė
   atitinkamai 0,191491 ir 0,101662. Mokymo imtyje
   Ideal klasės `table` mediana buvo 56, Premium – 59.
   Penkių klaidų analizė parodė atvejus, kai objekto
   proporcijos labiau priminė kitos klasės profilį.

5. Rezultatai vertinami atsižvelgiant į bendro duomenų
   paruošimo ribotumą: ankstesniame klaidingų reikšmių
   atkūrime naudotos klasių žymės. Todėl šie rodikliai
   nepatvirtina tokios pačios kokybės naujiems duomenims,
   kurių klasės iš anksto nežinomos.