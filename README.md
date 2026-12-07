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
