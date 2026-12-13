# A02 deimantų klasifikavimas

Šiame projekte klasifikuojami A02 duomenų aibės deimantai,
prognozuojant Ideal ir Premium klases. Naudojami 4000 objektų
ir 19 skaitinių požymių. Duomenys ruošiami pagal bendrą
grupės protokolą.

- Sutvarkytos neteisingos ir trūkstamos reikšmės.
- Apskaičiuoti išvestiniai požymiai.

## Duomenų rinkinys

A02 duomenys aprašo realius apvaliai šlifuotus deimantus.

- Objektų skaičius: **4000**
- Stulpelių skaičius: **20**
- Skaitinių požymių skaičius: **19**
- Kategorinis požymis: `class`
- Klasės: **Ideal** ir **Premium**


Klasės subalansuotos: po 2000 Ideal ir Premium objektų.
Klasių dydžių santykis yra 1, mažumos klasės dalis – 50 %.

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

## Kaip paleisti kodą

Kodas parašytas R kalba. Visi `.R` failai ir duomenų failas `A02.csv` turi būti viename darbo aplanke.

### Failai

| Failas | Paskirtis |
|---|---|
| `vykdymas.R` | Bendras grupės kodas: duomenų nuskaitymas ir klaidingų reikšmių taisymas, išvestiniai požymiai, 80/20 padalijimas, 5 CV dalys, apdorojimo grandinė, šešių klasifikatorių pradinis palyginimas |
| `decision_tree.R` | Sprendimų medžio individualus tyrimas |
| `random_forest.R` | Atsitiktinio miško individualus tyrimas |
| `svm.R` | SVM RBF individualus tyrimas |

### Vykdymo tvarka

1. Įdiegti paketus:

   ```r
   install.packages(c("dplyr", "ggplot2", "class", "e1071", "rpart",
                      "randomForest", "pROC", "tidyr", "patchwork"))
   ```

2. Nustatyti darbo aplanką į projekto aplanką, kad būtų pasiekiamas `A02.csv`:

   ```r
   setwd("kelias/iki/projekto")
   ```

3. Paleisti individualius tyrimus (tvarka nesvarbi). Kiekvienas jų pats paleidžia `vykdymas.R`, todėl jo atskirai leisti nereikia:

   ```r
   source("decision_tree.R")
   source("random_forest.R")
   source("svm.R")
   ```

Rezultatai išsaugomi aplanke `rezultatai/` (kiekvienam metodui atskirame poaplankyje), grafikai – aplanke `grafikai/`. Aplankai sukuriami automatiškai.

### Vykdymo trukmė

Apytiksliai (priklauso nuo kompiuterio):

| Skriptas | Trukmė |
|---|---|
| `vykdymas.R` (šešių klasifikatorių pradinis CV) | kelios sekundės |
| `decision_tree.R` (588 deriniai, 2940 modelių) | ~1,3 min. |
| `random_forest.R` (36 deriniai, 180 modelių) | ~10 min. |
| `svm.R` (56 deriniai, 280 modelių) | ~7 min. |

### Atkuriamumas

Visuose skriptuose naudojama atsitiktinė sėkla `SEED = 42`. Prieš kiekvieno modelio mokymą sėkla nustatoma iš naujo, todėl rezultatai atsikartoja paleidžiant kodą dar kartą.

Indeksai sudaromi bendrame `vykdymas.R` faile:

- testavimo imtis (20 %) atrenkama stratifikuotai: iš kiekvienos klasės po 400 objektų (iš viso 800), likę 3200 objektų sudaro mokymo imtį;
- mokymo imtis kiekvienoje klasėje suskirstoma į 5 vienodo dydžio dalis (po 640 objektų, po 320 kiekvienos klasės).

Visi grupės nariai naudoja tuos pačius indeksus, todėl rezultatai yra tiesiogiai palyginami. Testavimo imtis nenaudojama parametrams parinkti.

### Indeksų ir prognozių failai

| Failas | Turinys |
|---|---|
| `rezultatai/klasifikavimas_indeksai.csv` | Visų 4000 objektų `id`, aibė (`aibe`: `train` arba `test`) ir CV dalies numeris (`fold`; testavimo objektams 0) |
| `rezultatai/decision_tree/imciu_indeksai.csv`, `imciu_indeksai.rds` | Mokymo ir testavimo imčių indeksai |
| `rezultatai/decision_tree/cv_indeksai.csv`, `cv_indeksai.rds` | Mokymo ir validavimo objektai kiekvienoje iš 5 CV dalių |
| `rezultatai/*/testavimo_prognozes.csv` | Kiekvieno klasifikatoriaus 800 testavimo objektų prognozės |

Prognozių failų stulpelių pavadinimai skiriasi: SVM faile `id`, `class`, `P_Premium`, o medžio ir miško failuose `id`, `tikroji_klase`, `prob_Premium`. Bendras palyginimo kodas tai atsižvelgia.

### Aplinka ir paketų versijos

Darbui naudota 4.5.3 R versija.
Kiekvienas individualus skriptas išsaugo savo R aplinkos ir paketų versijų informaciją:

| Skriptas | Pilna sesijos informacija | Paketų versijos |
|---|---|---|
| `decision_tree.R` | `rezultatai/decision_tree/sessionInfo.txt` | `rezultatai/decision_tree/biblioteku_versijos.csv` |
| `random_forest.R` | `rezultatai/random_forest/sessionInfo.txt` | `rezultatai/random_forest/paketu_versijos.csv` |
| `svm.R` | `rezultatai/svm/sessionInfo.txt` | `rezultatai/svm/biblioteku_versijos.csv` |

Šie failai sukuriami paleidus atitinkamą skriptą. Visų reikalingų paketų versijas galima pasitikrinti ir rankiniu būdu:

```r
paketai <- c("dplyr", "ggplot2", "class", "e1071", "rpart",
             "randomForest", "pROC", "tidyr", "patchwork")
data.frame(paketas = paketai,
           versija = sapply(paketai, function(p) as.character(packageVersion(p))))
```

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


### 13. Galutinio sprendimų medžio mokymas

Atlikus hiperparametrų optimizavimą ir parinkus geriausią
parametrų kombinaciją, galutinis sprendimų medis mokomas
naudojant visą mokymo imtį.

Duomenų apdorojimo parametrai iš naujo nustatomi
naudojant visą mokymo imtį. Atliekamas trūkstamų
reikšmių užpildymas, ekstremalių išskirčių šalinimas
ir normavimas.

#### 13.1. Galutinės mokymo imties paruošimas

| Rodiklis | Reikšmė |
|---|---:|
| Pradinis mokymo objektų skaičius | 3200 |
| Pašalinta ekstremalių išskirčių | 15 |
| Pašalintų objektų dalis | 0.47 % |
| Galutinis mokymo objektų skaičius | 3185 |
| Požymių skaičius | 19 |
| Ideal klasės objektų skaičius | 1592 |
| Premium klasės objektų skaičius | 1593 |
| Trūkstamų reikšmių skaičius | 0 |
| Klasių disbalanso koeficientas | 1.0006 |

Pašalintos 8 Ideal ir 7 Premium klasės ekstremalios
išskirtys. Po išskirčių pašalinimo klasės išlieka
praktiškai vienodai subalansuotos, todėl papildomas
klasių balansavimas neatliekamas.

#### 13.2. Galutinio modelio mokymas ir struktūra

Galutinis sprendimų medis mokomas naudojant anksčiau
kryžminės validacijos metu parinktus hiperparametrus.

| Parametras | Reikšmė |
|---|---:|
| cp | 0.005 |
| maxdepth | 5 |
| minsplit | 10 |
| minbucket | 3 |

| Modelio charakteristika | Reikšmė |
|---|---:|
| Mokymo laikas | 0.065 s |
| Galutinių mazgų skaičius | 2 |
| Bendras mazgų skaičius | 3 |
| Faktinis medžio gylis | 1 |
| Dalijimui panaudotų požymių skaičius | 1 |

Nors modelio mokymui pateikti visi 19 požymių,
galutinis sprendimų medis dalijimui pasirinko
tik vieną požymį – table.

Suformuotos dvi klasifikavimo taisyklės:

- Jeigu normuotas table < 0.1833333,
  objektas priskiriamas Ideal klasei.
- Jeigu normuotas table >= 0.1833333,
  objektas priskiriamas Premium klasei.

| Mazgas | Objektų skaičius | Ideal | Premium | Prognozuojama klasė |
|---|---:|---:|---:|---|
| Šakninis | 3185 | 1592 | 1593 | Premium |
| Kairysis | 1714 | 1517 | 197 | Ideal |
| Dešinysis | 1471 | 75 | 1396 | Premium |

Galutinis modelis turi tik vieną dalijimą ir du
galutinius mazgus. Toks sprendimų medis vadinamas
Decision Stump.

Rezultatas atitinka ankstesnę požymių informatyvumo
analizę, kurioje table pasižymėjo didžiausiu
ROC-AUC rodikliu (0.9306).

#### 13.3. Mokymo imties klasifikavimo kokybė

| Rodiklis | Reikšmė |
|---|---:|
| Accuracy | 0.914600 |
| Macro-F1 | 0.914476 |
| Balanced Accuracy | 0.914612 |
| ROC-AUC | 0.914612 |

Atskirų klasių klasifikavimo kokybės rodikliai:

| Klasė | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| Ideal | 0.885064 | 0.952889 | 0.917725 | 1592 |
| Premium | 0.949014 | 0.876334 | 0.911227 | 1593 |

Iš 3185 mokymo objektų teisingai klasifikuoti
2913 objektų, klaidingai – 272 objektai.

Ideal klasė pasižymi didesniu jautrumu,
o Premium klasė – didesniu preciziškumu.
Abiejų klasių F1 rodikliai yra panašūs.

#### 13.4. Mokymo ir kryžminės validacijos rezultatų palyginimas

| Rodiklis | CV vidurkis | Galutinė mokymo imtis |
|---|---:|---:|
| Macro-F1 | 0.914234 | 0.914476 |
| Accuracy | 0.914375 | 0.914600 |
| Balanced Accuracy | 0.914375 | 0.914612 |
| ROC-AUC | 0.921790 | 0.914612 |
| Recall Ideal | 0.945000 | 0.952889 |
| Recall Premium | 0.883750 | 0.876334 |

Mokymo ir CV Macro-F1 skirtumas:

0.914476 - 0.914234 = 0.000242.

Skirtumas siekia tik 0.0242 procentinio punkto.

Galutinio modelio mokymo kokybė yra labai panaši
į kryžminės validacijos metu gautą validavimo kokybę.

Galutinio modelio ROC-AUC yra mažesnis už CV
vidurkį. Galutinis medis turi tik du lapus,
todėl generuoja tik dvi skirtingas prognozuojamas
priklausymo Premium klasei tikimybes.

Modelio gebėjimas apibendrinti duomenis bus
vertinamas nepriklausomoje testavimo imtyje.

#### 13.5. Galutinio modelio išsaugojimas

Išmokytas sprendimų medis išsaugotas RDS formatu
kartu su duomenų apdorojimo grandine,
hiperparametrais, požymių sąrašu ir atsitiktine sėkla.

| Failas | Turinys |
|---|---|
| `galutinio_modelio_info.csv` | Modelio parametrai, struktūra ir mokymo informacija |
| `galutinio_mokymo_metrikos.csv` | Mokymo imties klasifikavimo kokybės rodikliai |
| `galutinis_modelis.rds` | Išmokytas modelis ir apdorojimo grandinė |

Visi failai saugomi aplanke
`rezultatai/decision_tree/`.

Išlaikoma bendra grupės duomenų apdorojimo metodika.
Anksčiau nustatytas galimo duomenų nutekėjimo
šaltinis atkuriant klaidingas požymių reikšmes
išlieka tyrimo ribotumu.

### 14. Galutinio sprendimų medžio testavimas

Parinkus optimalius hiperparametrus ir išmokius
galutinį sprendimų medį, modelis vertinamas
atskiroje testavimo imtyje.

Testavimo objektai nebuvo naudojami klasifikatoriaus
mokymui ir hiperparametrų parinkimui.

#### 14.1. Testavimo imties paruošimas

Testavimo imčiai taikoma iš visos mokymo imties
nustatyta duomenų apdorojimo grandinė.

Trūkstamos reikšmės užpildomos pagal mokymo imties
medianas, o normavimui naudojami mokymo imtyje
nustatyti parametrai.

Testavimo imtyje ekstremalios išskirtys nešalinamos.

| Rodiklis | Mokymo imtis | Testavimo imtis |
|---|---:|---:|
| Pradinis objektų skaičius | 3200 | 800 |
| Pašalintos ekstremalios išskirtys | 15 | 0 |
| Galutinis objektų skaičius | 3185 | 800 |
| Požymių skaičius | 19 | 19 |
| Ideal klasės objektų skaičius | 1592 | 400 |
| Premium klasės objektų skaičius | 1593 | 400 |
| Trūkstamų reikšmių skaičius | 0 | 0 |

Testavimo imtyje išlaikyti visi 800 objektų,
visi 19 požymių ir originalios klasių proporcijos.

#### 14.2. Testavimo objektų klasifikavimas

Naudojant išmokytą sprendimų medį, apskaičiuojamos
testavimo objektų priklausymo Premium klasei
tikimybės.

Klasei priskirti naudojamas 0.5 tikimybės slenkstis:

- Kai P(Premium) >= 0.5, prognozuojama Premium klasė.
- Kai P(Premium) < 0.5, prognozuojama Ideal klasė.

| Rodiklis | Reikšmė |
|---|---:|
| Klasifikuotų objektų skaičius | 800 |
| Teisingai klasifikuoti objektai | 736 |
| Klaidingai klasifikuoti objektai | 64 |
| Teisingų prognozių dalis | 92 % |
| Klaidingų prognozių dalis | 8 % |
| Bendras prognozavimo laikas | 0.005 s |
| Vidutinis vieno objekto prognozavimo laikas | 0.00000625 s |

Prognozavimo laikas nustatytas vieno matavimo metu,
todėl gali priklausyti nuo naudojamos kompiuterinės
įrangos ir aplinkos apkrovos.

#### 14.3. Prognozuotų klasių pasiskirstymas

| Klasė | Tikrasis objektų skaičius | Prognozuotas objektų skaičius | Skirtumas |
|---|---:|---:|---:|
| Ideal | 400 | 428 | +28 |
| Premium | 400 | 372 | -28 |

Modelis dažniau prognozuoja Ideal klasę.
Šiai klasei priskirta 28 objektais daugiau,
negu iš tikrųjų yra testavimo imtyje.

Kadangi galutinis sprendimų medis turi tik du
galutinius mazgus, jis generuoja tik dvi skirtingas
priklausymo Premium klasei tikimybes.

| P(Premium) | Prognozuojama klasė | Objektų skaičius |
|---:|---|---:|
| 0.114936 | Ideal | 428 |
| 0.949014 | Premium | 372 |

### 15. Testavimo klasifikavimo kokybės rodikliai

#### 15.1. Bendrieji klasifikavimo kokybės rodikliai

| Rodiklis | Reikšmė |
|---|---:|
| Accuracy | 0.920000 |
| Macro-F1 | 0.919902 |
| Balanced Accuracy | 0.920000 |
| ROC-AUC | 0.920000 |

Pagrindinės tyrimo metrikos Macro-F1 reikšmė
testavimo imtyje siekia 0.919902.

Bendras klasifikavimo tikslumas siekia 92 %.

Accuracy ir Balanced Accuracy reikšmės sutampa,
nes testavimo imtyje abi klasės turi vienodą
objektų skaičių.

#### 15.2. Kryžminės validacijos, mokymo ir testavimo rezultatų palyginimas

| Rodiklis | CV vidurkis | Mokymo imtis | Testavimo imtis |
|---|---:|---:|---:|
| Accuracy | 0.914375 | 0.914600 | 0.920000 |
| Macro-F1 | 0.914234 | 0.914476 | 0.919902 |
| Balanced Accuracy | 0.914375 | 0.914612 | 0.920000 |
| ROC-AUC | 0.921790 | 0.914612 | 0.920000 |
| Recall Ideal | 0.945000 | 0.952889 | 0.955000 |
| Recall Premium | 0.883750 | 0.876334 | 0.885000 |

Testavimo ir kryžminės validacijos Macro-F1 skirtumas:

0.919902 - 0.914234 = 0.005668.

Testavimo Macro-F1 yra 0.567 procentinio punkto
didesnis už kryžminės validacijos vidurkį.

Testavimo imtyje klasifikavimo kokybė nesumažėjo.
Tai rodo, kad pagal gautus rezultatus ryškių
modelio persimokymo požymių nenustatyta.

Šiek tiek geresni testavimo rezultatai gali būti
susiję su konkrečios testavimo imties objektų
pasiskirstymu ir klasifikavimo sudėtingumu.

#### 15.3. Atskirų klasių klasifikavimo kokybės rodikliai

| Klasė | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| Ideal | 0.892523 | 0.955000 | 0.922705 | 400 |
| Premium | 0.951613 | 0.885000 | 0.917098 | 400 |

Ideal klasės jautrumas siekia 95.5 %, o Premium
klasės – 88.5 %.

Modelis geriau atpažįsta Ideal klasės objektus,
tačiau Premium klasės prognozės pasižymi didesniu
preciziškumu.

Premium klasės Precision siekia 95.16 %,
o Ideal klasės – 89.25 %.

Abiejų klasių F1 rodikliai yra panašūs,
jų skirtumas siekia apie 0.56 procentinio punkto.

#### 15.4. Tarpinės testavimo išvados

1. Galutinis sprendimų medis teisingai klasifikavo
   736 iš 800 testavimo objektų.

2. Testavimo Accuracy ir Balanced Accuracy siekia 0.92.

3. Pagrindinės tyrimo metrikos Macro-F1 reikšmė
   siekia 0.919902.

4. Testavimo rezultatai yra šiek tiek geresni
   už kryžminės validacijos rezultatus.

5. Ryškių persimokymo požymių nenustatyta.

6. Modelis pasižymi didesniu Ideal klasės jautrumu
   ir didesniu Premium klasės preciziškumu.

7. Nepaisant labai paprastos medžio struktūros
   ir tik vieno dalijimui naudojamo požymio,
   pasiekta aukšta klasifikavimo kokybė.

8. Išlieka anksčiau nustatytas tyrimo ribotumas,
   susijęs su klasių žymių naudojimu atkuriant
   klaidingas požymių reikšmes bendroje grupės
   duomenų apdorojimo grandinėje.

#### 15.5. Sugeneruoti rezultatų failai

| Failas | Turinys |
|---|---|
| `testavimas_bendri.csv` | Bendrieji testavimo kokybės rodikliai |
| `testavimas_klasiu.csv` | Atskirų klasių klasifikavimo kokybės rodikliai |

Failai saugomi aplanke `rezultatai/decision_tree/`.

### 16. Klaidų matricos analizė

Siekiant išsamiau įvertinti galutinio sprendimų medžio
klasifikavimo kokybę, sudaryta testavimo imties
klaidų matrica.

Eilutėse pateikiamos tikrosios objektų klasės,
stulpeliuose – modelio prognozuotos klasės.

#### 16.1. Klaidų matrica

| Tikroji / Prognozuota klasė | Ideal | Premium | Iš viso |
|---|---:|---:|---:|
| Ideal | 382 | 18 | 400 |
| Premium | 46 | 354 | 400 |
| Iš viso | 428 | 372 | 800 |

Procentinė klaidų matrica:

| Tikroji / Prognozuota klasė | Ideal | Premium |
|---|---:|---:|
| Ideal | 95.5 % | 4.5 % |
| Premium | 11.5 % | 88.5 % |

![Sprendimų medžio klaidų matrica](grafikai/decision_tree/klaidu_matrica.png)

Grafike pateikiamas objektų skaičius ir procentinė
dalis, apskaičiuota pagal kiekvieną tikrąją klasę.
Tamsesnė spalva žymi didesnę objektų dalį.

#### 16.2. Klaidų matricos elementai

Teigiama klase laikoma Premium, neigiama – Ideal.

| Elementas | Reikšmė | Paaiškinimas |
|---|---:|---|
| TP | 354 | Teisingai klasifikuoti Premium objektai |
| TN | 382 | Teisingai klasifikuoti Ideal objektai |
| FP | 18 | Ideal objektai, priskirti Premium klasei |
| FN | 46 | Premium objektai, priskirti Ideal klasei |

Bendras teisingai klasifikuotų objektų skaičius:

TP + TN = 354 + 382 = 736.

Bendras klaidingai klasifikuotų objektų skaičius:

FP + FN = 18 + 46 = 64.

#### 16.3. Klaidų pasiskirstymo analizė

| Klaidos tipas | Objektų skaičius | Visų klaidų dalis |
|---|---:|---:|
| Ideal priskirta Premium | 18 | 28.125 % |
| Premium priskirta Ideal | 46 | 71.875 % |
| Iš viso | 64 | 100 % |

Didžiąją dalį klasifikavimo klaidų sudaro Premium
klasės objektų priskyrimas Ideal klasei.

Premium klasės objektai klaidingai klasifikuojami
maždaug 2.56 karto dažniau negu Ideal klasės objektai.

Ideal klasės klaidų dalis siekia 4.5 %,
o Premium klasės – 11.5 %.

Tai paaiškina mažesnį Premium klasės jautrumą
(0.885), palyginti su Ideal klasės jautrumu (0.955).

Kadangi galutinis sprendimų medis klasifikavimui
naudoja tik table požymį, tikėtina, kad dalies
Ideal ir Premium objektų table reikšmės persidengia.

Ši prielaida bus tikrinama atliekant išsamesnę
klaidingai klasifikuotų objektų analizę.

#### 16.4. Sugeneruoti failai

| Failas | Turinys |
|---|---|
| `klaidu_matrica.csv` | Absoliutūs klaidų matricos objektų skaičiai |
| `klaidu_matrica_proc.csv` | Procentinės klaidų matricos reikšmės |
| `klaidu_matrica.png` | Klaidų matricos vizualizacija |

### 17. ROC kreivės ir ROC-AUC analizė

Siekiant įvertinti galutinio sprendimų medžio
gebėjimą atskirti Ideal ir Premium klases,
sudaryta ROC kreivė naudojant testavimo imties
objektų prognozuotas tikimybes.

Teigiama klase laikoma Premium, neigiama – Ideal.

ROC kreivė vaizduoja teisingai teigiamų prognozių
dalies (TPR) priklausomybę nuo klaidingai teigiamų
prognozių dalies (FPR), keičiant klasifikavimo slenkstį.

#### 17.1. ROC kreivės taškai

| Slenkstis | FPR | TPR |
|---:|---:|---:|
| Inf | 0.000 | 0.000 |
| 0.531975 | 0.045 | 0.885 |
| -Inf | 1.000 | 1.000 |

Galutinis sprendimų medis generuoja tik dvi
skirtingas priklausymo Premium klasei tikimybes:

- 0.114936;
- 0.949014.

Todėl ROC kreivę sudaro tik trys taškai.

Tarpinis slenkstis 0.531975 apskaičiuojamas
kaip dviejų prognozuojamų tikimybių vidurkis.
Jis duoda tokias pačias klasifikavimo prognozes
kaip tyrime naudojamas 0.5 slenkstis.

#### 17.2. ROC kreivės vizualizacija

![Sprendimų medžio ROC kreivė](grafikai/decision_tree/ROC_kreive.png)

Grafike:

- Mėlyna linija – sprendimų medžio ROC kreivė.
- Geltonas taškas – tarpinis klasifikavimo slenkstis.
- Punktyrinė linija – atsitiktinio klasifikatoriaus atskaita.
- Nuspalvinta sritis – plotas po ROC kreive.

#### 17.3. ROC-AUC rezultatų analizė

| Imtis | ROC-AUC |
|---|---:|
| Pradinio modelio CV vidurkis | 0.914375 |
| Optimizuoto modelio CV vidurkis | 0.921790 |
| Galutinio modelio mokymo imtis | 0.914612 |
| Galutinio modelio testavimo imtis | 0.920000 |

Testavimo imtyje ROC-AUC siekia 0.92.
Pagal klasifikavimo kokybės vertinimo skalę
tai yra labai geras rezultatas.

Esant tarpiniam klasifikavimo slenksčiui,
teisingai atpažįstama 88.5 % Premium klasės
objektų, o 4.5 % Ideal klasės objektų
klaidingai priskiriami Premium klasei.

Nepaisant paprastos sprendimų medžio struktūros,
modelis pasižymi geru gebėjimu atskirti klases.

Vis dėlto dėl dviejų galutinių mazgų modelis
generuoja tik dvi tikimybių reikšmes, todėl
klasifikavimo slenksčio keitimo galimybės
yra ribotos.

#### 17.4. Sugeneruoti failai

| Failas | Turinys |
|---|---|
| `ROC_taskai.csv` | ROC kreivės taškai ir slenksčiai |
| `ROC_kreive.png` | ROC kreivės vizualizacija |

### 18. PR kreivės ir PR-AUC analizė

Siekiant papildomai įvertinti galutinio sprendimų
medžio klasifikavimo kokybę, sudaryta Precision-Recall
(PR) kreivė, naudojant testavimo imties objektų
prognozuotas tikimybes.

Teigiama klase laikoma Premium.

PR kreivė parodo preciziškumo priklausomybę
nuo jautrumo, keičiant klasifikavimo slenkstį.

#### 18.1. PR kreivės taškai

| Slenkstis | TP | FP | FN | Precision | Recall |
|---:|---:|---:|---:|---:|---:|
| Inf | 0 | 0 | 400 | 1.000000 | 0.000 |
| 0.949014 | 354 | 18 | 46 | 0.951613 | 0.885 |
| 0.114936 | 400 | 400 | 0 | 0.500000 | 1.000 |

Kadangi galutinis sprendimų medis generuoja tik dvi
skirtingas tikimybių reikšmes, PR kreivę sudaro
trys taškai.

Pradiniame kreivės taške naudojama sutartinė
Precision = 1 reikšmė, nes nė vienas objektas
dar nėra priskirtas teigiamai klasei.

#### 18.2. PR-AUC skaičiavimas

Plotas po PR kreive apskaičiuojamas trapecijų metodu:

$$
PR\text{-}AUC =
\sum_{i=1}^{n-1}
(R_{i+1}-R_i)\frac{P_i+P_{i+1}}{2}
$$

Čia R – jautrumas (Recall), P – preciziškumas
(Precision), n – kreivės taškų skaičius.

Pirmosios trapecijos plotas:

$$
S_1 = (0.885-0)\frac{1+0.951613}{2}
\approx 0.863589
$$

Antrosios trapecijos plotas:

$$
S_2 = (1-0.885)\frac{0.951613+0.5}{2}
\approx 0.083468
$$

Bendras plotas po PR kreive:

$$
PR\text{-}AUC = S_1+S_2 \approx 0.947056
$$

#### 18.3. PR kreivės vizualizacija

![Sprendimų medžio PR kreivė](grafikai/decision_tree/PR_kreive.png)

Grafike:

- Mėlyna linija – sprendimų medžio PR kreivė.
- Geltonas taškas – klasifikavimo rezultatas,
  atitinkantis naudojamą 0.5 tikimybės slenkstį.
- Punktyrinė linija – atsitiktinio klasifikatoriaus
  atskaitos reikšmė.
- Nuspalvinta sritis – plotas po PR kreive.

Atsitiktinio klasifikatoriaus atskaitos reikšmė
lygi teigiamos klasės objektų daliai testavimo
imtyje:

400 / 800 = 0.5.

#### 18.4. PR-AUC rezultatų analizė

| Rodiklis | Reikšmė |
|---|---:|
| PR-AUC | 0.947056 |
| Atsitiktinio klasifikatoriaus atskaita | 0.500000 |
| PR kreivės taškų skaičius | 3 |
| Unikalių prognozuotų tikimybių skaičius | 2 |

Gauta PR-AUC reikšmė yra gerokai didesnė už
atsitiktinio klasifikatoriaus atskaitos reikšmę.

Naudojant pasirinktą klasifikavimo slenkstį,
modelis atpažįsta 88.5 % Premium klasės objektų,
išlaikydamas 95.16 % preciziškumą.

Sumažinus klasifikavimo slenkstį tiek, kad visi
objektai būtų priskirti Premium klasei,
jautrumas padidėja iki 1, tačiau preciziškumas
sumažėja iki 0.5.

Dėl paprastos medžio struktūros galimų
klasifikavimo slenksčių rezultatų įvairovė
yra ribota.

#### 18.5. ROC-AUC ir PR-AUC apibendrinimas

| Rodiklis | Testavimo reikšmė | Atsitiktinio klasifikatoriaus atskaita |
|---|---:|---:|
| ROC-AUC | 0.920000 | 0.500000 |
| PR-AUC | 0.947056 | 0.500000 |

Abiejų kreivių plotai yra dideli, palyginti
su atitinkamomis atsitiktinio klasifikatoriaus
atskaitos reikšmėmis.

Nepaisant paprastos sprendimų medžio struktūros,
modelis pasižymi geru gebėjimu atskirti klases
ir aukštu Premium klasės preciziškumu.

PR-AUC apskaičiuotas trapecijų metodu.
Dėl nedidelio kreivės taškų skaičiaus rezultatas
priklauso nuo tiesinės interpoliacijos ir
sutartinio pradinio kreivės taško.

#### 18.6. Sugeneruoti failai

| Failas | Turinys |
|---|---|
| `PR_taskai.csv` | PR kreivės taškai ir slenksčiai |
| `PR_kreive.png` | PR kreivės vizualizacija |
| `auc.csv` | ROC-AUC ir PR-AUC rezultatų suvestinė |

### 19. Galutinio sprendimų medžio vizualizacija

#### 19.1. Dalijimo ribos perskaičiavimas

Kadangi duomenų apdorojimo metu naudojamas robust
normavimas, sprendimų medžio dalijimo riba iš pradžių
pateikiama normuotoje skalėje.

Normavimo formulė:

$$
x_{norm} = \frac{x-mediana}{IQR}
$$

Dalijimo ribai perskaičiuoti į originalią požymio
skalę naudojama atvirkštinė transformacija:

$$
x = x_{norm} \cdot IQR + mediana
$$

| Rodiklis | Reikšmė |
|---|---:|
| Dalijimo požymis | table |
| Normuota dalijimo riba | 0.1833333 |
| Požymio mediana | 57 |
| Požymio IQR | 3 |
| Originali dalijimo riba | 57.55 |

Dalijimo ribos perskaičiavimas:

$$
0.1833333 \cdot 3 + 57 \approx 57.55
$$

Požymis table parodo deimanto viršutinės plokštumos
plotį procentais, palyginti su bendru deimanto pločiu.

#### 19.2. Galutinio sprendimų medžio struktūra

![Galutinis sprendimų medis](grafikai/decision_tree/galutinis_medis.png)

Galutinis sprendimų medis sudarytas iš vieno
šakninio mazgo ir dviejų galutinių mazgų.

Nors modelio mokymui pateikti visi 19 požymių,
dalijimui pasirinktas tik vienas požymis – table.

Suformuotos dvi klasifikavimo taisyklės:

- Jeigu table < 57.55 %, prognozuojama Ideal klasė.
- Jeigu table >= 57.55 %, prognozuojama Premium klasė.

#### 19.3. Galutinių mazgų analizė

| Rodiklis | Kairysis mazgas | Dešinysis mazgas |
|---|---:|---:|
| Prognozuojama klasė | Ideal | Premium |
| Mokymo objektų skaičius | 1714 | 1471 |
| Mokymo objektų dalis | 53.81 % | 46.19 % |
| Ideal objektų skaičius | 1517 | 75 |
| Premium objektų skaičius | 197 | 1396 |
| P(Ideal) | 0.885064 | 0.050986 |
| P(Premium) | 0.114936 | 0.949014 |

Kairiajame mazge dominuoja Ideal klasės objektai,
o dešiniajame – Premium klasės objektai.

Dešinysis mazgas pasižymi didesniu klasės grynumu:
94.90 % šiame mazge esančių mokymo objektų
priklauso Premium klasei.

Kairiajame mazge Ideal klasės objektai sudaro
88.51 % visų mazgo objektų.

Mazguose esančių klasių proporcijos naudojamos
kaip prognozuojamos priklausymo klasėms tikimybės.

#### 19.4. Modelio interpretuojamumas

| Modelio charakteristika | Reikšmė |
|---|---:|
| Maksimalus leistinas gylis | 5 |
| Faktinis medžio gylis | 1 |
| Bendras mazgų skaičius | 3 |
| Galutinių mazgų skaičius | 2 |
| Dalijimų skaičius | 1 |
| Mokymui pateiktų požymių skaičius | 19 |
| Dalijimui panaudotų požymių skaičius | 1 |
| Testavimo Accuracy | 0.920000 |
| Testavimo Macro-F1 | 0.919902 |
| Testavimo ROC-AUC | 0.920000 |
| Testavimo PR-AUC | 0.947056 |

Galutinis modelis pasižymi paprasta struktūra
ir aukštu interpretuojamumu.

Nepaisant to, kad klasifikavimui naudojamas tik
vienas požymis ir viena dalijimo riba, pasiekta
aukšta klasifikavimo kokybė.

Paprasta modelio struktūra taip pat paaiškina,
kodėl ROC ir PR kreives sudaro tik trys taškai:
modelis generuoja tik dvi skirtingas tikimybių
reikšmes.

#### 19.5. Sugeneruoti failai

| Failas | Turinys |
|---|---|
| `dalijimo_riba.csv` | Normuota ir originali dalijimo riba bei normavimo parametrai |
| `galutinis_medis.png` | Galutinio sprendimų medžio vizualizacija |
### 20. Požymių svarbos analizė

Siekiant nustatyti svarbiausius klasifikavimo
požymius, atlikta galutinio sprendimų medžio
požymių svarbos analizė.

Naudojamos rpart algoritmo apskaičiuotos
variable.importance reikšmės.

Santykinė požymio svarba apskaičiuojama
absoliučią požymio svarbą padalijus iš bendros
visų požymių svarbos ir padauginus iš 100 %.

#### 20.1. Požymių svarbos rezultatai

| Požymis | Absoliuti svarba | Santykinė svarba (%) | Naudotas pagrindiniam dalijimui |
|---|---:|---:|---|
| table | 1101.4324 | 36.0274 | Taip |
| table_depth_ratio | 867.0692 | 28.3615 | Ne |
| carat_per_volume | 289.0231 | 9.4538 | Ne |
| length_width_ratio | 271.0527 | 8.8660 | Ne |
| depth_ratio | 265.0626 | 8.6701 | Ne |
| dimension_cv | 263.5651 | 8.6211 | Ne |
| carat | 0 | 0 | Ne |
| depth | 0 | 0 | Ne |
| price | 0 | 0 | Ne |
| x | 0 | 0 | Ne |
| y | 0 | 0 | Ne |
| z | 0 | 0 | Ne |
| volume_xyz | 0 | 0 | Ne |
| area_xy | 0 | 0 | Ne |
| area_xz | 0 | 0 | Ne |
| area_yz | 0 | 0 | Ne |
| mean_dimension | 0 | 0 | Ne |
| price_per_carat | 0 | 0 | Ne |
| price_per_volume | 0 | 0 | Ne |

| Rodiklis | Reikšmė |
|---|---:|
| Bendras požymių skaičius | 19 |
| Požymiai su teigiama svarba | 6 |
| Požymiai su nuline svarba | 13 |
| Pagrindiniam dalijimui naudoti požymiai | 1 |
| Bendra santykinė svarba | 100 % |

#### 20.2. Požymių svarbos vizualizacija

![Sprendimų medžio požymių svarba](grafikai/decision_tree/pozymiu_svarba.png)

Mėlyna spalva pažymėtas požymis, naudojamas
pagrindiniam sprendimų medžio dalijimui.

Pilka spalva pažymėti kiti požymiai,
kuriems algoritmas priskyrė svarbą.

Grafike pateikiami visi 19 požymių,
įskaitant požymius su nuline svarba.

#### 20.3. Pakaitinių dalijimo požymių analizė

Nors galutinis sprendimų medis pagrindiniam
dalijimui naudoja tik table požymį,
teigiama svarba priskirta šešiems požymiams.

Taip yra todėl, kad rpart požymių svarbos
skaičiavimo metodika įvertina ir pakaitinius
dalijimo požymius (angl. surrogate splits).

Pakaitiniai požymiai gali atkartoti pagrindinio
požymio atliekamą objektų padalijimą.

Didžiausia svarba priskirta table požymiui
(36.03 %), kuris naudojamas pagrindiniam
sprendimų medžio dalijimui.

Antras pagal svarbą yra table_depth_ratio
(28.36 %). Šis požymis tiesiogiai susijęs
su table požymiu, nes apskaičiuojamas
kaip table ir depth santykis.

Bendra šių dviejų požymių santykinė svarba
siekia 64.39 %.

#### 20.4. Požymių svarbos analizės išvados

1. Svarbiausias klasifikavimo požymis yra table.

2. Galutiniame sprendimų medyje pagrindiniam
   dalijimui naudojamas tik vienas požymis,
   tačiau teigiama svarba priskirta šešiems.

3. Didžiausia svarba priskirta požymiams,
   susijusiems su deimanto geometrinėmis
   proporcijomis.

4. Kainos, svorio ir absoliučių geometrinių
   matmenų požymiams galutinis modelis
   nepriskyrė svarbos.

5. Gauti rezultatai atitinka ankstesnę požymių
   informatyvumo analizę, kurioje table
   pasižymėjo didžiausiu individualiu ROC-AUC.

6. Nulinė požymio svarba nereiškia, kad požymis
   apskritai yra neinformatyvus. Tai reiškia,
   kad konkrečiame išmokytame sprendimų medyje
   jam nebuvo priskirta svarba.

7. Santykinės svarbos reikšmės neparodo tiesioginio
   požymių indėlio į klasifikavimo tikslumą
   procentais.

#### 20.5. Sugeneruoti failai

| Failas | Turinys |
|---|---|
| `pozymiu_svarba.csv` | Visų 19 požymių absoliuti ir santykinė svarba |
| `pozymiu_svarba.png` | Požymių svarbos vizualizacija |

### 21. Klaidingai klasifikuotų objektų analizė

Siekiant nustatyti galimas klasifikavimo klaidų
priežastis, atlikta išsami klaidingai klasifikuotų
testavimo objektų analizė.

Požymių reikšmės grąžintos į originalią skalę
naudojant mokymo imtyje nustatytus normavimo
parametrus.

Analizuojamos apdorotos požymių reikšmės,
pateiktos originaliais matavimo vienetais.

#### 21.1. Klaidų pasiskirstymas

| Rodiklis | Reikšmė |
|---|---:|
| Testavimo objektų skaičius | 800 |
| Teisingai klasifikuoti objektai | 736 |
| Klaidingai klasifikuoti objektai | 64 |
| Ideal priskirta Premium | 18 |
| Premium priskirta Ideal | 46 |
| Bendra klaidų dalis | 8 % |

Didžiąją dalį klasifikavimo klaidų sudaro
Premium objektų priskyrimas Ideal klasei.

Kadangi galutinis sprendimų medis pagrindiniam
dalijimui naudoja tik table požymį,
išsamiau analizuojamas šio požymio pasiskirstymas.

#### 21.2. Teisingai ir klaidingai klasifikuotų objektų palyginimas

| Tikroji klasė | Klasifikavimo rezultatas | n | Mediana | IQR | Min. | Maks. |
|---|---|---:|---:|---:|---:|---:|
| Ideal | Teisingai | 382 | 56 | 2 | 52 | 57 |
| Ideal | Klaidingai | 18 | 58 | 1 | 58 | 60 |
| Premium | Teisingai | 354 | 59 | 2 | 58 | 62 |
| Premium | Klaidingai | 46 | 56 | 1 | 54 | 57.2 |

Klaidingai klasifikuotų Ideal objektų table
reikšmės yra didesnės negu teisingai
klasifikuotų tos pačios klasės objektų.

Klaidingai klasifikuotų Premium objektų table
reikšmės yra mažesnės negu teisingai
klasifikuotų Premium objektų.

Visi klaidingai klasifikuoti Ideal objektai
turi table reikšmes, didesnes už 57.55 %,
o visi klaidingai klasifikuoti Premium objektai
turi mažesnes reikšmes.

#### 21.3. Svarbiausių požymių medianų palyginimas

| Požymis | Ideal teisingai | Ideal klaidingai | Premium teisingai | Premium klaidingai |
|---|---:|---:|---:|---:|
| table | 56 | 58 | 59 | 56 |
| length_width_ratio | 0.99535 | 0.99313 | 1.00627 | 1.00838 |
| depth_ratio | 0.61799 | 0.61644 | 0.61137 | 0.62114 |
| table_depth_ratio | 0.90468 | 0.94156 | 0.96534 | 0.90763 |
| carat_per_volume | 0.006074 | 0.006153 | 0.006142 | 0.006095 |
| dimension_cv | 0.20637 | 0.20733 | 0.21050 | 0.20453 |

Klaidingai klasifikuotų Premium objektų
table_depth_ratio mediana yra artima
teisingai klasifikuotų Ideal objektų medianai.

Tai rodo, kad klaidingai klasifikuoti objektai
pagal kai kurias geometrines charakteristikas
yra panašūs į kitos klasės objektus.

#### 21.4. Klasių persidengimo vizualizacija

![Ideal ir Premium klasių persidengimas](grafikai/decision_tree/table_pasiskirstymas.png)

Ideal klasės objektų table reikšmės dažniausiai
patenka į 55–57 % intervalą, o Premium klasės
objektų – į 58–60 % intervalą.

Raudona punktyrinė linija žymi galutinio
sprendimų medžio dalijimo ribą – 57.55 %.

Abiejų klasių požymio reikšmės persidengia,
todėl naudojant vieną dalijimo taisyklę
nepavyksta teisingai atskirti visų objektų.

#### 21.5. Teisingai ir klaidingai klasifikuotų objektų boxplotai

![Teisingai ir klaidingai klasifikuotų objektų palyginimas](grafikai/decision_tree/klaidu_boxplot.png)

Grafike pateikiamos keturios objektų grupės.

Klaidingai klasifikuotų Ideal objektų
table reikšmės persidengia su teisingai
klasifikuotų Premium objektų reikšmėmis.

Klaidingai klasifikuotų Premium objektų
mediana sutampa su teisingai klasifikuotų
Ideal objektų mediana.

Klaidingai klasifikuotų objektų tarpkvartilinis
plotis siekia 1, o teisingai klasifikuotų – 2.

Baltas rombas žymi grupės vidurkį,
horizontali linija dėžutėje – medianą.

#### 21.6. Atstumo iki dalijimo ribos analizė

Atstumas iki klasifikavimo ribos apskaičiuojamas
pagal formulę:

$$
d_i = |table_i - 57.55|
$$

Atstumas išreiškiamas procentiniais punktais.

| Atstumas iki ribos | Klaidų skaičius | Visų klaidų dalis (%) |
|---|---:|---:|
| Iki 0.5 | 11 | 17.19 |
| 0.5–1 | 18 | 28.12 |
| 1–2 | 22 | 34.38 |
| 2–3 | 6 | 9.38 |
| Daugiau nei 3 | 7 | 10.94 |
| Iš viso | 64 | 100 |

![Klaidų pasiskirstymas pagal atstumą](grafikai/decision_tree/klaidu_atstumai.png)

Iki vieno procentinio punkto atstumu nuo
dalijimo ribos yra 29 klaidingi objektai,
sudarantys 45.31 % visų klaidų.

Iki dviejų procentinių punktų atstumu nuo
ribos yra 51 objektas, sudarantis 79.69 %
visų klaidų.

Septyni klaidingai klasifikuoti objektai
nuo ribos nutolę daugiau nei trimis
procentiniais punktais.

Tai rodo, kad klasifikavimo klaidos atsiranda
ne tik dėl objektų buvimo arti dalijimo ribos.

Pateikiamas visų klaidų pasiskirstymas,
o ne klaidos tikimybė atskiruose atstumo
intervaluose.

#### 21.7. Penkių konkrečių klaidų pavyzdžiai

Atrinkti penki skirtingi objektai, apimantys
abiejų tipų klasifikavimo klaidas.

Atrinkti arčiausiai ir toliausiai nuo dalijimo
ribos esantys abiejų klasių klaidingi objektai
bei vienas Premium objektas, kurio atstumas
artimiausias šios klasės klaidų atstumo medianai.

| ID | Tikroji klasė | Prognozuota klasė | Table | Atstumas iki ribos | Prognozuotos klasės tikimybė |
|---:|---|---|---:|---:|---:|
| 788 | Ideal | Premium | 58.0 | 0.45 | 0.949014 |
| 1422 | Ideal | Premium | 60.0 | 2.45 | 0.949014 |
| 1500 | Premium | Ideal | 57.2 | 0.35 | 0.885064 |
| 3576 | Premium | Ideal | 54.0 | 3.55 | 0.885064 |
| 221 | Premium | Ideal | 56.0 | 1.55 | 0.885064 |

##### Bazinių požymių reikšmės

| ID | carat | depth | table | price | x | y | z |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 788 | 1.16 | 62.6 | 58.0 | 6768 | 6.68 | 6.73 | 4.20 |
| 1422 | 0.71 | 61.5 | 60.0 | 2432 | 5.70 | 5.74 | 3.52 |
| 1500 | 2.01 | 61.2 | 57.2 | 18705 | 8.08 | 8.14 | 4.97 |
| 3576 | 0.32 | 62.7 | 54.0 | 648 | 4.41 | 4.39 | 2.76 |
| 221 | 0.72 | 62.7 | 56.0 | 3601 | 5.76 | 5.69 | 3.59 |

##### Svarbiausių išvestinių požymių reikšmės

| ID | table_depth_ratio | carat_per_volume | length_width_ratio | depth_ratio | dimension_cv |
|---:|---:|---:|---:|---:|---:|
| 788 | 0.926518 | 0.006144 | 0.992571 | 0.626398 | 0.201200 |
| 1422 | 0.975610 | 0.006165 | 0.993031 | 0.615385 | 0.207998 |
| 1500 | 0.934641 | 0.006149 | 0.992629 | 0.612824 | 0.209591 |
| 3576 | 0.861244 | 0.005989 | 1.004556 | 0.627273 | 0.200644 |
| 221 | 0.893142 | 0.006119 | 1.012302 | 0.627074 | 0.200835 |

##### Individuali klaidų interpretacija

**Objektas ID 788.**

Ideal klasės objektas, kurio table reikšmė
siekia 58 %. Objektas nuo ribos nutolęs
tik 0.45 procentinio punkto, tačiau
patenka į Premium klasei priskiriamą sritį.

Tai ribinio objekto klasifikavimo klaida.

**Objektas ID 1422.**

Ideal klasės objekto table reikšmė siekia
60 % ir gerokai viršija dalijimo ribą.

Table_depth_ratio reikšmė taip pat artima
teisingai klasifikuotų Premium objektų medianai.

Objektas pagal šias geometrines charakteristikas
yra panašus į Premium klasės objektus.

**Objektas ID 1500.**

Premium klasės objekto table reikšmė yra
57.2 %. Objektas nuo dalijimo ribos nutolęs
tik 0.35 procentinio punkto.

Dėl mažesnės už ribą table reikšmės
objektas priskiriamas Ideal klasei.

**Objektas ID 3576.**

Premium klasės objekto table reikšmė
siekia tik 54 %. Atstumas iki dalijimo
ribos yra 3.55 procentinio punkto.

Table ir table_depth_ratio reikšmės
patenka į teisingai klasifikuotų Ideal
objektų reikšmių intervalus.

Šis pavyzdys parodo, kad klaidos atsiranda
ne tik arti klasifikavimo ribos.

**Objektas ID 221.**

Premium klasės objekto table reikšmė
siekia 56 % ir sutampa su teisingai
klasifikuotų Ideal objektų mediana.

Table_depth_ratio reikšmė taip pat artimesnė
Ideal klasės medianai negu Premium.

Todėl pagal dalijimui naudojamą požymį
objektas priskiriamas Ideal klasei.

#### 21.8. Klaidų analizės išvados

1. Pagrindinė klasifikavimo klaidų priežastis
   yra Ideal ir Premium klasių table požymio
   reikšmių persidengimas.

2. Premium klasės objektai klaidingai
   klasifikuojami dažniau negu Ideal.

3. 79.69 % visų klaidų padaryta objektams,
   esantiems ne daugiau kaip dviejų procentinių
   punktų atstumu nuo dalijimo ribos.

4. Klaidų pasitaiko ir klasifikuojant
   nuo dalijimo ribos nutolusius objektus.

5. Vien table požymio ir pasirinktos dalijimo
   taisyklės nepakanka visiems objektams
   teisingai atskirti.

6. Dėl dviejų galutinių mazgų modelis
   gali priskirti dideles klasių tikimybes
   ir klaidingai klasifikuojamiems objektams.

7. Nepaisant nustatytų ribotumų, paprastas
   vieno dalijimo sprendimų medis pasiekė
   92 % klasifikavimo tikslumą.

8. Klaidų analizė yra aprašomoji.
   Pagal testavimo rezultatus modelis
   papildomai neoptimizuojamas.

9. Kitų požymių analizė padeda paaiškinti
   objektų panašumą į kitos klasės objektus,
   tačiau neįrodo, kad jų panaudojimas
   pagerintų klasifikavimo kokybę.

#### 21.9. Sugeneruoti rezultatų failai

| Failas | Turinys |
|---|---|
| `testavimo_prognozes.csv` | Visų 800 testavimo objektų prognozės ir požymiai |
| `klaidingi_objektai.csv` | Visų 64 klaidingai klasifikuotų objektų informacija |
| `klaidu_pozymiu_palyginimas.csv` | Visų 19 požymių aprašomoji statistika |
| `atstumu_statistika.csv` | Atstumų iki dalijimo ribos statistika |
| `klaidu_atstumai.csv` | Klaidų pasiskirstymas pagal atstumą |
| `penki_klaidu_pavyzdziai.csv` | Penkių atrinktų klaidų pavyzdžių duomenys |

#### 21.10. Sugeneruoti grafikai

| Failas | Turinys |
|---|---|
| `table_pasiskirstymas.png` | Klasių persidengimo histograma |
| `klaidu_boxplot.png` | Teisingai ir klaidingai klasifikuotų objektų boxplotai |
| `klaidu_atstumai.png` | Klaidų pasiskirstymas pagal atstumą iki ribos |

#### 21.7.1. Išsamus ID 3576 objekto tyrimas

Papildomai išanalizuotas klaidingai klasifikuotas
Premium klasės objektas ID 3576, kuris nuo
sprendimų medžio dalijimo ribos nutolęs
3.55 procentinio punkto.

Siekiant nustatyti klaidos priežastį, patikrinta
objekto duomenų kokybė, klasės žymė, ekstremalios
išskirtys ir panašių objektų buvimas mokymo imtyje.

##### Duomenų kokybės patikrinimas

| Rodiklis | Reikšmė |
|---|---:|
| Trūkstamų reikšmių skaičius | 0 |
| Galutinio apdorojimo metu pasikeitę požymiai | 0 iš 19 |
| Sutampantys objektai originalioje diamonds aibėje | 1 |
| Originali klasė | Premium |
| Tiriamos duomenų aibės klasė | Premium |
| Ekstremalių požymių skaičius | 0 iš 19 |

Originalioje ggplot2::diamonds duomenų aibėje
pagal visus septynis bazinius požymius rastas
vienintelis sutampantis objektas.

Paieškai klasės žymė nebuvo naudojama.

Originalaus objekto klasė yra Premium,
todėl klasės žymės neatitikimo nenustatyta.

##### Ekstremalių išskirčių patikrinimas

Ekstremalioms išskirtims nustatyti naudojamos
mokymo imtyje apskaičiuotos ribos:

$$
L = Q_1 - 3 \cdot IQR
$$

$$
U = Q_3 + 3 \cdot IQR
$$

Pagrindinio dalijimo požymio table rezultatai:

| Rodiklis | Reikšmė |
|---|---:|
| Objekto table reikšmė | 54 |
| Q1 | 56 |
| Q3 | 59 |
| IQR | 3 |
| Apatinė riba | 47 |
| Viršutinė riba | 68 |

Objekto table reikšmė patenka į nustatytas
ekstremalių išskirčių ribas.

Patikrinus visus 19 požymių nustatyta,
kad nė vienas požymis nėra ekstremali
išskirtis pagal taikomą vienmatį 3 × IQR kriterijų.

##### Mokymo objektų su tokia pačia table reikšme analizė

Mokymo imtyje atrinkti visi objektai,
kurių table reikšmė lygi 54 %.

| Klasė | Objektų skaičius | Procentinė dalis |
|---|---:|---:|
| Ideal | 131 | 92.91 % |
| Premium | 10 | 7.09 % |
| Iš viso | 141 | 100 % |

Tarp mokymo objektų su table = 54 %
dominuoja Ideal klasė.

Ideal objektų yra 13.1 karto daugiau
negu Premium objektų.

Mokymo imtyje taip pat rastas panašiomis
fizinėmis charakteristikomis pasižymintis
Premium klasės objektas ID 2543.

| Požymis | ID 3576 (testavimo) | ID 2543 (mokymo) |
|---|---:|---:|
| carat | 0.32 | 0.32 |
| depth | 62.7 | 62.3 |
| table | 54 | 54 |
| price | 648 | 936 |
| x | 4.41 | 4.45 |
| y | 4.39 | 4.38 |
| z | 2.76 | 2.75 |

Tai rodo, kad panašių Premium objektų
mokymo imtyje buvo, tačiau galutinis
sprendimų medis nesuformavo papildomų
dalijimo taisyklių jiems atskirti.

##### Galutinė objekto klasifikavimo klaidos interpretacija

Atlikus papildomą tyrimą nenustatyta
trūkstamų reikšmių, galutinio apdorojimo
metu pakeistų požymių, klasės žymės
neatitikimo ar ekstremalių išskirčių.

Pagrindinė klasifikavimo klaidos priežastis
yra klasių persidengimas pagal table požymį
ir ribotas galutinio sprendimų medžio
sudėtingumas.

Nors ID 3576 objektas priklauso Premium
klasei, jo table reikšmė yra būdinga
didelei daliai Ideal klasės objektų.

Kadangi galutinis medis klasifikavimui
naudoja tik vieną dalijimo taisyklę,
objektas priskiriamas Ideal klasei.

Šis pavyzdys parodo, kad statistiškai
neekstremalus ir teisingai pažymėtas
objektas gali būti klasifikuojamas
klaidingai dėl modelio ribotumo.

Objektas iš testavimo imties nešalinamas,
modelio parametrai ir dalijimo riba nekeičiami.

##### Papildomo tyrimo failai

| Failas | Turinys |
|---|---|
| `ID3576_isskirtys.csv` | Visų 19 požymių ekstremalių išskirčių patikrinimas |
| `ID3576_panasus_objektai.csv` | 141 mokymo objektas, kurio table = 54 % |

### 22. Tyrimo atkuriamumas

Siekiant užtikrinti tyrimo atkuriamumą,
išsaugota programinės aplinkos informacija,
bibliotekų versijos, duomenų skaidymo indeksai,
hiperparametrų tinklelis, eksperimentų
konfigūracija ir galutinis apmokytas modelis.

#### 22.1. Programinė aplinka

| Parametras | Reikšmė |
|---|---|
| Programavimo kalba | R |
| R versija | 4.5.2 |
| Operacinė sistema | macOS Sequoia 15.6.1 |
| Platforma | x86_64-apple-darwin20 |
| Atsitiktinė sėkla | 42 |

Pagrindinių naudotų bibliotekų versijos:

| Biblioteka | Versija | Paskirtis |
|---|---|---|
| rpart | 4.1.27 | Sprendimų medžio mokymas |
| dplyr | 1.2.1 | Duomenų apdorojimas ir analizė |
| ggplot2 | 4.0.5 | Duomenų vizualizacija |
| pROC | 1.19.1 | ROC kreivės ir ROC-AUC skaičiavimas |

Visa R sesijos informacija ir kitų
naudojamų bibliotekų versijos išsaugotos
sessionInfo.txt faile.

#### 22.2. Duomenų skaidymo atkuriamumas

Visuose eksperimentuose naudojama
fiksuota atsitiktinė sėkla SEED = 42.

Išsaugoti originalūs mokymo, validavimo
ir testavimo imčių indeksai.

| Imtis | Ideal | Premium | Iš viso |
|---|---:|---:|---:|
| Mokymo | 1600 | 1600 | 3200 |
| Testavimo | 400 | 400 | 800 |
| Iš viso | 2000 | 2000 | 4000 |

Patikrinta, kad mokymo ir testavimo
imtys neturi bendrų objektų indeksų.

Hiperparametrų optimizavimui naudojamas
5 dalių stratifikacinis kryžminis validavimas.

| CV iteracija | Mokymo objektai | Validavimo objektai | Ideal validavime | Premium validavime |
|---:|---:|---:|---:|---:|
| 1 | 2560 | 640 | 320 | 320 |
| 2 | 2560 | 640 | 320 | 320 |
| 3 | 2560 | 640 | 320 | 320 |
| 4 | 2560 | 640 | 320 | 320 |
| 5 | 2560 | 640 | 320 | 320 |

Lentelėje pateikti imčių dydžiai prieš
individualų kiekvienos CV iteracijos
mokymo duomenų apdorojimą.

Atlikti papildomi indeksų patikrinimai:

- Kiekvienas iš 3200 mokymo objektų
  validavimui naudojamas vieną kartą.
- Kiekvienoje validavimo imtyje
  išlaikomos vienodos klasių proporcijos.
- Testavimo objektų indeksai nepatenka
  į kryžminio validavimo imtis.
- Iš viso išsaugota 16000 CV įrašų.

#### 22.3. Eksperimentų konfigūracija

| Parametras | Reikšmė |
|---|---|
| Algoritmas | Decision Tree (rpart) |
| Atsitiktinė sėkla | 42 |
| Duomenų objektų skaičius | 4000 |
| Požymių skaičius | 19 |
| Klasių skaičius | 2 |
| Teigiama klasė | Premium |
| Mokymo imties dalis | 80 % |
| Testavimo imties dalis | 20 % |
| Pradinė mokymo imtis | 3200 |
| Galutinė mokymo imtis | 3185 |
| Pašalintos mokymo išskirtys | 15 |
| Testavimo imtis | 800 |
| CV dalių skaičius | 5 |
| Stratifikacija | Taikyta |
| Pagrindinė vertinimo metrika | Macro-F1 |
| Trūkstamų reikšmių pildymas | Mokymo imties medianos |
| Ekstremalių išskirčių kriterijus | 3 × IQR |
| Normavimo metodas | Mediana ir IQR |
| Klasių balansavimas | Netaikytas |
| Hiperparametrų kombinacijos | 588 |
| Hiperparametrų paieškos modelių mokymai | 2940 |
| Dalijimo kriterijus | Gini |
| Vidinis rpart kryžminis validavimas | Išjungtas |
| Klasifikavimo tikimybės slenkstis | 0.5 |

#### 22.4. Galutinio modelio konfigūracija

| Hiperparametras | Reikšmė |
|---|---:|
| cp | 0.005 |
| maxdepth | 5 |
| minsplit | 10 |
| minbucket | 3 |

| Modelio charakteristika | Reikšmė |
|---|---|
| Faktinis medžio gylis | 1 |
| Lapų skaičius | 2 |
| Bendras mazgų skaičius | 3 |
| Dalijimo požymis | table |
| Dalijimo riba originalioje skalėje | 57.55 % |

Galutinis apmokytas modelis išsaugotas
galutinis_modelis.rds faile kartu su
duomenų apdorojimo grandine,
hiperparametrais ir požymių sąrašu.

Papildomai išsaugotas galutinio mokymo
imties keep vektorius, leidžiantis
identifikuoti pašalintus 15 objektų.

#### 22.5. Atkuriamumo failai

Visi individualaus tyrimo atkuriamumo
failai saugomi rezultatai/decision_tree kataloge.

| Failas | Turinys |
|---|---|
| `sessionInfo.txt` | R sesijos ir programinės aplinkos informacija |
| `biblioteku_versijos.csv` | Pagrindinių bibliotekų versijos |
| `imciu_indeksai.csv` | Mokymo ir testavimo objektų indeksai |
| `imciu_indeksai.rds` | Originalūs mokymo ir testavimo indeksai |
| `cv_indeksai.csv` | Visų penkių CV iteracijų objektų indeksai |
| `cv_indeksai.rds` | Originalus CV dalių vektorius |
| `eksperimentu_konfiguracija.csv` | Pagrindiniai tyrimo nustatymai |
| `hiperparametru_tinklelis.csv` | Visos 588 hiperparametrų kombinacijos |
| `naudoti_pozymiai.csv` | Visų 19 požymių sąrašas |
| `tyrimo_konfiguracija.rds` | Struktūrizuota tyrimo konfigūracija |
| `galutinis_modelis.rds` | Galutinis apmokytas sprendimų medis |

#### 22.6. Tyrimo pakartojimas

Tyrimui pakartoti reikalingi:

- Pradinė A02.csv duomenų aibė.
- Bendras grupės programinis kodas vykdymas.R.
- Individualus programinis kodas decision_tree.R.
- Nurodytos R bibliotekos.
- Išsaugoti duomenų skaidymo indeksai
  ir eksperimentų konfigūracija.

Naudojant tą pačią duomenų aibę,
programinį kodą, skaidymo indeksus,
atsitiktinę sėklą ir programinės aplinkos
versijas sudaromos sąlygos pakartoti
atliktus klasifikavimo eksperimentus.

#### 22.7. Atkuriamumo ir metodikos ribotumai

Fiksuota atsitiktinė sėkla, išsaugoti
indeksai ir programinės aplinkos informacija
leidžia atkurti taikytą tyrimo metodiką.

Skirtingose programinėse aplinkose
vykdymo laikas ir kai kurie skaitiniai
rezultatai gali nežymiai skirtis.

Bendrame grupės duomenų atkūrimo etape,
ieškant atitikmenų originalioje diamonds
duomenų aibėje, buvo naudojama ir klasės žymė.

Kadangi šis atkūrimas atliktas prieš
mokymo ir testavimo imčių atskyrimą,
egzistuoja informacijos nutekėjimo rizika.

Siekiant išlaikyti vienodą grupės
klasifikatorių palyginimo metodiką,
bendras duomenų atkūrimo procesas
individualiame tyrime nebuvo keičiamas.

Į šį ribotumą atsižvelgiama
interpretuojant galutinius rezultatus.

Visiško tyrimo atkuriamumo patvirtinimui
reikėtų pakartotinai įvykdyti visą tyrimą
naujoje R sesijoje ir palyginti rezultatus.

### 23. Galutinės individualaus sprendimų medžio tyrimo išvados

#### 23.1. Duomenų paruošimas

1. Klasifikavimo tyrimui naudota A02.csv
   duomenų aibė, kurią sudaro 4000 objektų,
   19 klasifikavimui naudojamų požymių
   ir dvi klasės – Ideal bei Premium.

2. Pradinė duomenų aibė yra subalansuota:
   kiekvienai klasei priklauso po 2000 objektų.
   Todėl papildomi klasių balansavimo metodai
   nebuvo taikomi.

3. Duomenys stratifikaciniu būdu suskaidyti
   į 80 % mokymo ir 20 % testavimo imtis,
   išlaikant vienodas klasių proporcijas.

4. Hiperparametrų optimizavimui naudotas
   5 dalių stratifikacinis kryžminis
   validavimas.

5. Kiekvienoje CV iteracijoje trūkstamų
   reikšmių pildymo, ekstremalių išskirčių
   nustatymo ir normavimo parametrai
   apskaičiuoti naudojant tos iteracijos
   mokymo imtį.

6. Prieš galutinio modelio mokymą pašalinta
   15 ekstremalių mokymo objektų.
   Galutiniam modeliui apmokyti panaudoti
   3185 objektai.

7. Testavimo imties objektai nebuvo šalinami.
   Galutinis klasifikatorius įvertintas
   naudojant visus 800 testavimo objektų.

#### 23.2. Hiperparametrų optimizavimas

1. Sudarytas pradinis 672 hiperparametrų
   kombinacijų tinklelis.

2. Pritaikius pasirinktą apribojimą
   minsplit >= 2 × minbucket,
   atmestos 84 kombinacijos.

3. Ištirtos 588 hiperparametrų kombinacijos,
   kiekvieną vertinant 5 dalių kryžminiu
   validavimu. Iš viso atlikta 2940
   modelių mokymų hiperparametrų paieškoje.

4. Pagrindine modelio atrankos metrika
   pasirinktas Macro-F1, nes svarbu
   vienodai įvertinti abiejų klasių
   klasifikavimo kokybę.

5. Geriausią vidutinį validavimo Macro-F1
   pasiekė modelis su šiais hiperparametrais:

| Hiperparametras | Reikšmė |
|---|---:|
| cp | 0.005 |
| maxdepth | 5 |
| minsplit | 10 |
| minbucket | 3 |

6. Pradinio ir optimizuoto klasifikatorių
   palyginimas:

| Rodiklis | Pradinis | Optimizuotas |
|---|---:|---:|
| CV Macro-F1 | 0.914209 | 0.914234 |
| CV Macro-F1 SD | 0.011393 | 0.011379 |
| CV Accuracy | 0.914375 | 0.914375 |
| CV Balanced Accuracy | 0.914375 | 0.914375 |
| CV ROC-AUC | 0.914375 | 0.921790 |

Hiperparametrų optimizavimas pagrindinę
vertinimo metriką pagerino labai nežymiai.

Tai rodo, kad pradinis sprendimų medis
jau pasižymėjo aukšta klasifikavimo kokybe.

Negalima teigti, kad nustatytas Macro-F1
pagerėjimas yra statistiškai reikšmingas,
nes statistinio reikšmingumo testas
nebuvo atliktas.

7. Nustatyta 70 hiperparametrų kombinacijų,
   kurių pagrindiniai vertinimo rezultatai
   sutapo su pasirinkto geriausio modelio
   rezultatais.

Tai rodo, kad nagrinėjamuose hiperparametrų
intervaluose egzistuoja daug praktiškai
lygiaverčių modelio konfigūracijų.

#### 23.3. Hiperparametrų įtakos analizė

1. Didžiausią įtaką modelio sudėtingumui
   ir klasifikavimo kokybei iš nagrinėtų
   hiperparametrų turėjo cp.

2. Kai cp = 0, modelio vidutinis lapų
   skaičius siekė 14.2, tačiau validavimo
   Macro-F1 sumažėjo iki 0.9087.

3. Kai cp = 0.005, vidutinis lapų
   skaičius sumažėjo iki 2.6,
   o validavimo Macro-F1 padidėjo
   iki 0.9142.

4. Didinant cp mažėjo mokymo ir
   validavimo rezultatų skirtumas.

| cp | Mokymo Macro-F1 | Validavimo Macro-F1 | Persimokymo tarpas | Vidutinis lapų skaičius |
|---:|---:|---:|---:|---:|
| 0.000 | 0.9260 | 0.9087 | 0.0173 | 14.2 |
| 0.001 | 0.9239 | 0.9125 | 0.0114 | 8.0 |
| 0.005 | 0.9162 | 0.9142 | 0.0019 | 2.6 |
| 0.010 | 0.9145 | 0.9142 | 0.0003 | 2.0 |

Sudėtingesni medžiai geriau klasifikavo
mokymo objektus, tačiau jų rezultatai
validavimo imtyse buvo prastesni.

Tai rodo, kad per didelis modelio
sudėtingumas gali lemti persimokymą.

5. Didinant maxdepth nuo 5 iki 30,
   kai kiti hiperparametrai fiksuoti,
   validavimo rezultatai nebesikeitė.

6. Nagrinėtuose minsplit ir minbucket
   intervaluose, fiksavus kitus
   hiperparametrus, reikšmingų praktinių
   klasifikavimo kokybės skirtumų
   nenustatyta.

#### 23.4. Modelio stabilumas ir persimokymas

Optimizuoto modelio kryžminio validavimo
rezultatai:

| Rodiklis | Reikšmė |
|---|---:|
| Vidutinis mokymo Macro-F1 | 0.916151 |
| Vidutinis validavimo Macro-F1 | 0.914234 |
| Validavimo Macro-F1 SD | 0.011379 |
| Mokymo ir validavimo Macro-F1 skirtumas | 0.001917 |

Nedidelis mokymo ir validavimo rezultatų
skirtumas rodo, kad pasirinkto modelio
persimokymas nėra ryškus.

Validavimo Macro-F1 standartinis nuokrypis
siekia apie 0.0114, todėl rezultatai
skirtingose CV dalyse yra gana stabilūs.

Stabilumas vertinamas pagal rezultatų
svyravimus penkiose kryžminio validavimo
dalyse, o ne pagal pakartotinius
eksperimentus su skirtingomis sėklomis.

#### 23.5. Galutinio modelio testavimo rezultatai

Galutinis sprendimų medis apmokytas
naudojant 3185 mokymo objektus ir
įvertintas su 800 testavimo objektų.

| Rodiklis | Reikšmė |
|---|---:|
| Accuracy | 0.920000 |
| Macro-F1 | 0.919902 |
| Balanced Accuracy | 0.920000 |
| ROC-AUC | 0.920000 |
| PR-AUC | 0.947056 |
| Teisingai klasifikuoti objektai | 736 |
| Klaidingai klasifikuoti objektai | 64 |

Atskirų klasių klasifikavimo rezultatai:

| Klasė | Precision | Recall | F1 | Support |
|---|---:|---:|---:|---:|
| Ideal | 0.892523 | 0.955000 | 0.922705 | 400 |
| Premium | 0.951613 | 0.885000 | 0.917098 | 400 |

Galutinio modelio mokymo Macro-F1
siekia 0.914476, o testavimo Macro-F1
siekia 0.919902.

Testavimo rezultatai yra šiek tiek
geresni už mokymo ir kryžminio
validavimo rezultatus.

Tai gali būti susiję su konkrečių
imčių sudėtimi ir savaime neįrodo,
kad modelis geriau klasifikuoja
visus nematytus duomenis.

#### 23.6. Klaidų matricos analizė

| Tikroji klasė / Prognozuota klasė | Ideal | Premium |
|---|---:|---:|
| Ideal | 382 | 18 |
| Premium | 46 | 354 |

1. Teisingai klasifikuota 95.5 %
   Ideal klasės objektų.

2. Teisingai klasifikuota 88.5 %
   Premium klasės objektų.

3. Premium klasės objektai klaidingai
   klasifikuojami dažniau negu Ideal.

4. Iš 64 klasifikavimo klaidų net
   46 sudaro Premium objektų
   priskyrimas Ideal klasei.

5. Premium objektų priskyrimas Ideal
   klasei sudaro 71.875 % visų klaidų.

Modelis pasižymi aukštu abiejų klasių
klasifikavimo tikslumu, tačiau
geriau atpažįsta Ideal klasės objektus.

#### 23.7. ROC ir PR kreivių analizė

1. ROC-AUC reikšmė siekia 0.9200,
   todėl modelis pasižymi gera
   klasių atskyrimo kokybe.

2. PR-AUC reikšmė siekia 0.9471
   ir viršija atsitiktinio klasifikatoriaus
   bazinį lygį, kuris subalansuotoje
   testavimo imtyje yra 0.5.

3. Galutinis sprendimų medis turi
   tik du galutinius mazgus, todėl
   objektams priskiriamos tik dvi
   skirtingos Premium klasės tikimybės.

4. Dėl nedidelio skirtingų prognozės
   tikimybių skaičiaus ROC ir PR
   kreivės turi nedaug taškų.

5. PR-AUC apskaičiuotas trapecijų metodu.
   Interpoliuojama kreivė tarp nedaugelio
   taškų, todėl šį rodiklį reikia
   interpretuoti atsižvelgiant į
   modelio struktūrą ir skaičiavimo metodą.

#### 23.8. Galutinio sprendimų medžio interpretacija

Nors optimizavimo metu pasirinktas
maksimalus medžio gylis yra 5,
galutinio medžio faktinis gylis yra 1.

| Charakteristika | Reikšmė |
|---|---|
| Faktinis medžio gylis | 1 |
| Lapų skaičius | 2 |
| Mazgų skaičius | 3 |
| Pagrindinis dalijimo požymis | table |
| Dalijimo riba | 57.55 % |

Galutinio modelio klasifikavimo taisyklės:

- Jeigu table < 57.55 %, objektas
  priskiriamas Ideal klasei.
- Jeigu table >= 57.55 %, objektas
  priskiriamas Premium klasei.

Paprasta modelio struktūra leidžia
lengvai interpretuoti ir paaiškinti
kiekvieną klasifikavimo sprendimą.

Nepaisant to, kad modelio mokymui
pateikti 19 požymių, galutinis medis
pagrindiniam dalijimui naudoja tik table.

Modelio požymių svarbos analizėje
didžiausia svarba priskirta:

| Požymis | Santykinė svarba (%) |
|---|---:|
| table | 36.03 |
| table_depth_ratio | 28.36 |
| carat_per_volume | 9.45 |
| length_width_ratio | 8.87 |
| depth_ratio | 8.67 |
| dimension_cv | 8.62 |

Kitų požymių teigiama svarba
susijusi su alternatyviais dalijimais.

Teigiama požymio svarba nereiškia,
kad jis naudojamas kaip atskira
pagrindinė galutinio medžio
klasifikavimo taisyklė.

#### 23.9. Klaidingai klasifikuotų objektų analizė

1. Pagrindinė nustatyta klasifikavimo
   klaidų priežastis yra Ideal ir Premium
   klasių table požymio reikšmių
   persidengimas.

2. Iki vieno procentinio punkto
   atstumu nuo dalijimo ribos yra
   45.31 % visų klaidingų objektų.

3. Iki dviejų procentinių punktų
   atstumu nuo dalijimo ribos yra
   79.69 % visų klaidingų objektų.

4. Septyni klaidingi objektai
   nuo ribos nutolę daugiau negu
   trimis procentiniais punktais.

5. Išanalizuoti penki konkretūs
   klaidingai klasifikuoti objektai:
   ID 788, 1422, 1500, 3576 ir 221.

6. Papildomai išsamiai ištirtas
   Premium klasės objektas ID 3576.

Atlikus ID 3576 patikrinimą nustatyta:

- Trūkstamų reikšmių nėra.
- Galutinio apdorojimo metu nepasikeitė
  nė vienas iš 19 požymių.
- Originalioje diamonds duomenų
  aibėje patvirtinta Premium klasė.
- Nė vienas požymis nėra ekstremali
  išskirtis pagal taikytą vienmatį
  3 × IQR kriterijų.
- Mokymo imtyje yra 141 objektas,
  kurio table reikšmė lygi 54 %.
- Iš jų 131 priklauso Ideal klasei
  ir tik 10 priklauso Premium klasei.

Šis pavyzdys parodo, kad modelis
gali klaidingai klasifikuoti net
teisingai pažymėtus, tvarkingus
ir statistiškai neekstremalius objektus.

Pagrindinė šios klaidos priežastis
yra modelio ribotumas ir klasių
persidengimas pagal dalijimo požymį.

#### 23.10. Tyrimo ribotumai

1. Galutinis sprendimų medis naudoja
   tik vieną pagrindinį dalijimą,
   todėl neatsižvelgia į sudėtingesnes
   požymių tarpusavio sąveikas.

2. Modelis pateikia tik dvi skirtingas
   klasių tikimybių reikšmes,
   todėl ribotos objektų rangavimo
   pagal tikimybes galimybės.

3. Hiperparametrų optimizavimas
   pagrindinę metriką pagerino
   labai nežymiai.

4. Modelio stabilumas vertintas
   naudojant vieną 5 dalių
   kryžminio validavimo skaidymą.

5. Bendrame grupės duomenų atkūrimo
   etape naudota klasės žymė,
   ieškant atitikmenų originalioje
   diamonds duomenų aibėje.

Kadangi šis procesas atliktas prieš
mokymo ir testavimo imčių atskyrimą,
atsiranda informacijos nutekėjimo rizika.

Siekiant išlaikyti vienodą grupės
klasifikatorių palyginimo metodiką,
šis duomenų atkūrimo procesas
individualiame tyrime nebuvo keičiamas.

Todėl galutiniai testavimo rezultatai
turi būti interpretuojami atsižvelgiant
į šį metodologinį ribotumą.

6. Rezultatų statistinis reikšmingumas
   nebuvo papildomai tikrinamas.

7. Visiškas tyrimo atkuriamumas
   atskiroje naujoje R sesijoje
   dar nėra praktiškai patvirtintas.

#### 23.11. Apibendrinamoji išvada

Atliktas tyrimas parodė, kad sprendimų
medžio algoritmas tinkamas nagrinėjamai
Ideal ir Premium deimantų klasifikavimo
užduočiai.

Ištyrus 588 hiperparametrų kombinacijas
nustatyta, kad sudėtingesni modeliai
neužtikrina geresnės klasifikavimo
kokybės validavimo imtyse.

Galutinis sprendimų medis, turintis
tik vieną dalijimą ir du lapus,
testavimo imtyje pasiekė 92 % tikslumą,
0.9199 Macro-F1, 0.9200 ROC-AUC
ir 0.9471 PR-AUC.

Nedidelis mokymo ir validavimo
rezultatų skirtumas rodo, kad
modelio persimokymas nėra ryškus.

Pagrindiniai modelio privalumai
yra paprasta struktūra, aukšta
klasifikavimo kokybė, nedidelis
sudėtingumas ir lengvas
klasifikavimo sprendimų paaiškinimas.

Pagrindinis modelio trūkumas
yra ribota galimybė teisingai
klasifikuoti objektus, kurių
pagrindinio dalijimo požymio
reikšmės būdingos abiem klasėms.

Atsižvelgiant į modelio
klasifikavimo kokybės ir
sudėtingumo santykį, pasirinktas
sprendimų medis laikomas tinkamu
nagrinėjamai klasifikavimo užduočiai
pagal taikytą tyrimo metodiką
ir nustatytus jos ribotumus.

## Individualus tyrimas – atsitiktinis miškas (Neda)

### 1. Tyrimo metodika

Atsitiktinis miškas tiriamas naudojant R paketą `randomForest`.
Kiekvienas medis mokomas iš atsitiktinės mokymo objektų imties,
sudarytos su grąžinimu. Kiekviename mazgo dalijime geriausias
požymis parenkamas iš atsitiktinai atrinktų požymių kandidatų.
Testuojant mišką, Premium įvertis gaunamas kaip už šią klasę
balsavusių medžių dalis; klasė nustatoma taikant 0,5 slenkstį.

Naudojami tie patys 19 požymių, duomenų paruošimas, mokymo ir
testavimo indeksai bei CV dalys kaip bendrame grupės tyrime.
Medžių metodams normavimas paprastai nebūtinas; šiame tyrime
jis išlaikytas dėl bendro grupės protokolo. Normavimo parametrai
apskaičiuojami tik atitinkamoje mokymo dalyje.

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

Bendrame duomenų paruošime išlaikytas ankstesnis klaidingų
reikšmių atkūrimas naudojant klasių žymes. Tai galimo
informacijos nutekėjimo šaltinis, todėl į šį ribotumą
atsižvelgiama interpretuojant rezultatus.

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
| CV balansuotas tikslumas | 0,911875 | 0,912813 |
| CV ROC-AUC | 0,970319 | 0,967036 |
| Mokymo macro-F1 | 1,000000 | 0,950710 |
| Mokymo ir validavimo macro-F1 skirtumas | 0,088144 | 0,037916 |

![Pradinio ir parinkto modelių kokybės palyginimas](grafikai/random_forest/modeliu_kokybes_palyginimas.png)

CV macro-F1 padidėjo apie 0,094 procentinio punkto,
balansuotas tikslumas taip pat pagerėjo nežymiai,
o ROC-AUC sumažėjo. Todėl parametrų derinimas nepagerino
visų rodiklių. Modelis pasirinktas pagal pagrindinį
atrankos kriterijų – CV macro-F1 vidurkį.

![Pradinio ir parinkto atsitiktinio miško CV rezultatų palyginimas](grafikai/random_forest/cv_modeliu_palyginimas.png)

Pradinio ir parinkto modelių CV macro-F1 standartiniai
nuokrypiai buvo panašūs: atitinkamai 0,012404 ir 0,012581.
Todėl pagal šias penkias CV dalis rezultatų stabilumo
pagerėjimo nenustatyta.

26-ojo derinio su 500 medžių macro-F1 buvo beveik toks
pats (0,912791), o SD mažesnis (0,009217). Pasirinktas
27-asis derinys pagal iš anksto numatytą didžiausio
CV vidurkio kriterijų; aiškaus pranašumo prieš
26-ąjį derinį šie rezultatai nepatvirtina.

Galutinė testavimo imtis parametrams parinkti nenaudota.

### 5. Persimokymo analizė

Analizei naudojami anksčiau atliktos CV parametrų paieškos
rezultatai. Papildomas modelių mokymas neatliekamas,
pasirinkti parametrai nekeičiami.

![Mokymo ir validavimo rezultatų palyginimas](grafikai/random_forest/persimokymo_analize.png)

Parinkto modelio mokymo macro-F1 vidurkis siekė 0,950710,
validavimo – 0,912794. Visose penkiose CV dalyse mokymo
rezultatai buvo geresni už validavimo rezultatus.
Vidutinis skirtumas sudarė 3,79 procentinio punkto,
todėl matyti persimokymo požymių.

Palyginti su pradiniu modeliu, vidutinis skirtumas sumažėjo
nuo 8,81 iki 3,79 procentinio punkto, tačiau validavimo
macro-F1 pagerėjo tik nežymiai.

### 6. Hiperparametrų įtakos analizė

Analizei naudojami anksčiau atliktos CV parametrų paieškos
rezultatai. Keičiamas vienas parametras, kitus du fiksuojant:
`ntree = 1000`, `mtry = 2`, `nodesize = 15`.
Papildomas modelių mokymas neatliekamas, galutinio modelio
parametrai nekeičiami.

![Atsitiktinio miško parametrų įtaka](grafikai/random_forest/parametru_itaka.png)

Grafike pateikti mokymo ir validavimo macro-F1 vidurkiai.
Vertikalios atkarpos žymi validavimo ± SD, balti taškai –
pasirinktas parametrų reikšmes. SD apibūdina rezultatų
sklaidą tarp penkių CV dalių, o ne pasikliautinį intervalą.

#### Medžių skaičius – ntree

Padidinus medžių skaičių nuo 200 iki 500, validavimo
macro-F1 padidėjo nuo 0,910285 iki 0,912791.
Padidinus iki 1000, rezultatas beveik nepasikeitė
(0,912794), o SD padidėjo nuo 0,009217 iki 0,012581.
Todėl aiškaus 1000 medžių pranašumo prieš 500 nenustatyta.
1000 medžių pasirinkta pagal didžiausio CV vidurkio kriterijų.

#### Požymių kandidatų skaičius – mtry

Didinant mtry nuo 2 iki 19, mokymo macro-F1 padidėjo
nuo 0,950710 iki 0,967821, tačiau validavimo macro-F1
sumažėjo nuo 0,912794 iki 0,907147.
Mokymo ir validavimo skirtumas padidėjo nuo 3,79 iki
6,07 procentinio punkto. Esant kitiems fiksuotiems
parametrams, geriausias validavimo vidurkis gautas su mtry = 2.

#### Mazgo dydžio parametras – nodesize

Didinant nodesize nuo 1 iki 15, mokymo macro-F1 sumažėjo
nuo 1,000000 iki 0,950710, o validavimo macro-F1 padidėjo
nuo 0,909053 iki 0,912794. Mokymo ir validavimo skirtumas
sumažėjo nuo 9,09 iki 3,79 procentinio punkto.
Tai rodo, kad didesnis nodesize ribojo prisitaikymą prie
mokymo duomenų, tačiau persimokymo požymių visiškai nepašalino.

Šios tendencijos galioja nagrinėtoms parametrų reikšmėms,
kitus parametrus laikant fiksuotus. Visos paieškos rezultatai
saugomi `cv_visi_rezultatai.csv`, šios analizės suvestinė –
`parametru_itaka.csv` aplanke `rezultatai/random_forest/`.

### 7. Galutinio modelio testavimas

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
| PR-AUC (trapecijų metodu; Premium) | 0,976452 |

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

### 8. Klaidų matrica

| Tikroji klasė \ Prognozuota | Ideal | Premium |
|---|---:|---:|
| Ideal | 375 | 25 |
| Premium | 41 | 359 |

Premium objektai dažniau klaidingai priskirti Ideal klasei
(41 atvejis) nei Ideal objektai – Premium klasei (25 atvejai).

![Atsitiktinio miško klaidų matrica](grafikai/random_forest/klaidu_matrica.png)

### 9. ROC ir PR kreivių analizė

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

ROC kreivė artėja prie viršutinio kairiojo kampo, o PR
kreivėje preciziškumas ilgai išlieka aukštas didėjant
jautrumui. Retos klasės nėra: abi klasės sudaro po 50 %
testavimo imties. ROC-AUC ir PR-AUC vertina skirtingus
aspektus, todėl didesnis vienas AUC savaime nereiškia
pranašumo prieš kitą. Aukštos AUC reikšmės taip pat
nereiškia tokio pat klasifikavimo tikslumo su 0,5 slenksčiu.

![ROC kreivė](grafikai/random_forest/ROC_kreive.png)

![PR kreivė](grafikai/random_forest/PR_kreive.png)

### 10. Klaidingai klasifikuotų objektų analizė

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

### 11. Požymių svarba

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

### 12. Atsitiktinio miško tyrimo išvados

1. Ištyrus 36 parametrų derinius su 5 dalių CV (180 modelių
   mokymų), pasirinkti `ntree = 1000`, `mtry = 2`, `nodesize = 15`.
   CV macro-F1 padidėjo nuo 0,911856 iki 0,912794, tačiau
   ROC-AUC sumažėjo nuo 0,970319 iki 0,967036. Parametrų
   derinimas nepagerino visų kokybės rodiklių, o macro-F1
   sklaida tarp CV dalių išliko panaši.

2. Palyginus mokymo ir validavimo rezultatus, parinkto modelio
   macro-F1 vidurkiai siekė 0,950710 ir 0,912794.
   Jų skirtumas sumažėjo nuo pradinio modelio 8,81 iki
   3,79 procentinio punkto, tačiau persimokymo požymių išliko.

3. Atskirai įvertinus parametrų įtaką, 500 ir 1000 medžių
   validavimo macro-F1 buvo beveik vienodas (0,912791 ir
   0,912794). Kitus parametrus fiksavus, didinant `mtry`
   nuo 2 iki 19 validavimo macro-F1 sumažėjo nuo 0,912794
   iki 0,907147, o didinant `nodesize` nuo 1 iki 15 mokymo
   ir validavimo skirtumas sumažėjo nuo 9,09 iki 3,79
   procentinio punkto. Šios tendencijos galioja nagrinėtoms
   parametrų reikšmėms, kitus parametrus laikant fiksuotus.

4. Galutinį modelį įvertinus su visais 800 testavimo objektų,
   teisingai klasifikuoti 734 objektai (91,75 %).
   Macro-F1 siekė 0,917467, balansuotas tikslumas – 0,917500,
   ROC-AUC – 0,974503, PR-AUC trapecijų metodu – 0,976452.
   Ideal klasės jautrumas buvo 93,75 %, Premium – 89,75 %;
   klaidų skaičiai atitinkamose klasėse buvo 25 ir 41.

5. OOB permutacijų analizėje svarbiausi buvo `table`
   ir `table_depth_ratio`: jų svarbos reikšmės siekė
   atitinkamai 0,191491 ir 0,101662. Mokymo imtyje
   Ideal klasės `table` mediana buvo 56, Premium – 59.
   Penkių klaidų analizėje aptikta objektų, kurių proporcijos
   labiau priminė kitos klasės profilį. Tai galimas pasirinktų
   klaidų paaiškinimas, o ne įrodytas sprendimų mechanizmas.

6. Rezultatai vertinami atsižvelgiant į bendro duomenų
   paruošimo ribotumą: ankstesniame klaidingų reikšmių
   atkūrime naudotos tikrosios klasių žymės. Dėl šio
   informacijos nutekėjimo šaltinio CV ir testavimo rodikliai
   gali būti optimistiški; jo poveikio dydis šiame tyrime
   nenustatytas.

### 13. Tyrimo atkūrimas

Tyrimo kodas pateiktas faile `random_forest.R`.
Jis paleidžiamas iš projekto pagrindinio aplanko:

```r
source("random_forest.R", encoding = "UTF-8")
```

Skriptas pirmiausia paleidžia bendrą `vykdymas.R`, tada
atlieka atsitiktinio miško parametrų paiešką, galutinį
testavimą ir išsaugo lenteles bei grafikus.

- Atsitiktinė sėkla: 42.
- Mokymo, testavimo indeksai ir CV dalys: `rezultatai/klasifikavimas_indeksai.csv`.
- Paketų versijos: `rezultatai/random_forest/paketu_versijos.csv`.
- R versija ir aplinkos informacija: `rezultatai/random_forest/sessionInfo.txt`.
- Parinkti parametrai: `rezultatai/random_forest/geriausi_parametrai.csv`.
- Galutinis modelis ir jo duomenų apdorojimo parametrai: `rezultatai/random_forest/galutinis_modelis.rds`.

Vykdymui reikalingi `A02.csv`, `vykdymas.R` ir
`random_forest.R` projekto pagrindiniame aplanke. Naudotų paketų
ir R versijos nurodytos aukščiau pateiktuose versijų failuose.

Jei paketai dar neįdiegti, prieš vykdymą juos galima įdiegti:

```r
install.packages(c(
  "randomForest", "dplyr", "ggplot2", "pROC",
  "class", "e1071", "rpart"
))
```

Ši komanda įdiegia prieinamas paketų versijas; tiksliai atkuriant
aplinką jas reikia sulyginti su išsaugota versijų lentele.

Paleidus visą skriptą iš naujo atliekama ir CV parametrų paieška,
o rezultatų failai perrašomi. Tik papildomiems grafikams atnaujinti
pakanka vykdyti 17–19 kodo skyrius, naudojančius išsaugotus CSV.

Rezultatų lentelės saugomos `rezultatai/random_forest/`,
grafikai – `grafikai/random_forest/`.

---

## SVM

Pasirinktas atraminių vektorių klasifikatorius (Support Vector Machine, SVM) su RBF branduoliu. Pradiniame šešių
klasifikatorių palyginime jis užėmė trečią vietą pagal Macro-F1
(0.9075) ir turėjo mažiausią rezultatų kintamumą (SD = 0.0070).

Naudojama R biblioteka `e1071` (`svm`), Premium – teigiama klasė.

### 1. Algoritmo veikimas ir hiperparametrai

SVM ieško ribos (hiperplokštumos), kuri atskiria dvi klases taip, kad
atstumas iki artimiausių abiejų klasių objektų (paraštė) būtų
didžiausias. Artimiausi objektai vadinami atraminiais vektoriais, tik
jie lemia ribos padėtį.

Kai klasių tiese atskirti negalima, naudojamas branduolys. Jis leidžia
rasti netiesinę ribą, neperskaičiuojant duomenų į aukštesnės dimensijos
erdvę tiesiogiai. Čia naudojamas RBF (Gauso) branduolys:

K(Xi, Xj) = exp(−γ · ‖Xi − Xj‖²)

Artimi objektai turi panašumą, artimą 1, tolimi – artimą 0.

| Parametras | Ką valdo | Pradinė reikšmė |
|---|---|---:|
| `cost` | Bauda už klaidas. Didelė reikšmė reiškia mažiau leidžiamų klaidų mokyme ir sudėtingesnę ribą, maža – platesnę paraštę | 1 |
| `gamma` | RBF branduolio plotis. Didelė reikšmė reiškia siaurą, vingiuotą ribą (persimokymo rizika), maža – glotnią | 1/19 ≈ 0.0526 |

SVM jautrus požymių mastelio skirtumams, todėl naudojamas bendras
grupės apdorojimas su robust scaling (parametrai nustatomi tik mokymo
dalyje). Balansavimas netaikytas, nes klasės subalansuotos (2000 / 2000).

### 2. Tyrimo metodika

- Duomenų aibė: `A02.csv`, 4000 objektų, 19 požymių.
- Mokymo imtis: 3200, testavimo imtis: 800 (po 400 kiekvienos klasės).
- Validavimas: 5 dalių stratifikuota kryžminė validacija (tos pačios
  dalys kaip ir kitiems grupės nariams), `SEED = 42`.
- Pagrindinė metrika: **Macro-F1**. Klasės subalansuotos ir vienodai
  svarbios, todėl pasirinkta metrika, vienodai vertinanti abi klases.
  Papildomai: balansuotas tikslumas, kiekvienos klasės jautrumas ir
  preciziškumas, ROC-AUC.
- Kiekvienoje CV iteracijoje užpildymo, išskirčių šalinimo ir normavimo
  parametrai nustatomi tik tos iteracijos mokymo dalyje (po išskirčių
  šalinimo mokymui lieka 2546–2550 objektų, validavimui – 640).
- Kiekvienam parametrų deriniui ir CV daliai mokomas naujas SVM modelis.
- Testavimo imtis parametrams parinkti nenaudota.

### 3. Pradinio klasifikatoriaus rezultatai

Parametrai: `cost = 1`, `gamma = 1/19`.

| Rodiklis | Reikšmė |
|---|---:|
| Macro-F1 vidurkis | 0.907497 |
| Macro-F1 SD | 0.007025 |
| Balanced Accuracy | 0.9075 |
| ROC-AUC | 0.9608 |
| Recall Ideal | 0.9075 |
| Recall Premium | 0.9075 |

| CV dalis | Macro-F1 | Accuracy |
|---:|---:|---:|
| 1 | 0.895306 | 0.895313 |
| 2 | 0.910936 | 0.910938 |
| 3 | 0.907811 | 0.907813 |
| 4 | 0.912499 | 0.912500 |
| 5 | 0.910936 | 0.910938 |

Abi klasės atpažįstamos vienodai gerai.

### 4. Hiperparametrų paieškos tinklelis

| Parametras | Tiriamos reikšmės |
|---|---|
| `cost` | 1, 5, 10, 50, 100, 500, 1000, 5000 |
| `gamma` | 0.001, 0.002, 0.003, 0.005, 0.007, 0.01, 1/19 (≈ 0.0526) |

- Parametrų kombinacijų skaičius: 56 (pradinės reikšmės `cost = 1`,
  `gamma = 1/19` įtrauktos).
- Modelių mokymų skaičius: 280 (56 × 5 CV dalys).
- Vykdymo laikas: 6.56 min.
- Atrankos kriterijus: didžiausias validavimo Macro-F1 vidurkis,
  esant lygiems – mažesnis SD.
- Tinklelis sudarytas po pirminės paieškos, kurioje geriausias `cost`
  buvo ties tinklelio riba: `cost` išplėstas iki 5000, `gamma` sutankinta
  aplink pirminį optimumą, aiškiai persimokančios reikšmės
  (`gamma` ≥ 0.1) atmestos.

#### 4.1. Dešimt geriausių parametrų kombinacijų

| Nr. | cost | gamma | Macro-F1 | SD | Mokymo Macro-F1 | Skirtumas | Atraminių vektorių dalis |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 36 | 50 | 0.0070 | 0.91374 | 0.00728 | 0.91829 | 0.0046 | 26.0 % |
| 29 | 100 | 0.0050 | 0.91343 | 0.00705 | 0.91806 | 0.0046 | 25.9 % |
| 14 | 500 | 0.0020 | 0.91281 | 0.00907 | 0.91806 | 0.0052 | 26.0 % |
| 15 | 1000 | 0.0020 | 0.91124 | 0.01108 | 0.91766 | 0.0064 | 25.0 % |
| 8 | 5000 | 0.0010 | 0.91092 | 0.01067 | 0.91821 | 0.0073 | 24.7 % |
| 44 | 50 | 0.0100 | 0.91061 | 0.00972 | 0.91923 | 0.0086 | 25.0 % |
| 23 | 1000 | 0.0030 | 0.91061 | 0.01092 | 0.91876 | 0.0081 | 24.0 % |
| 22 | 500 | 0.0030 | 0.91061 | 0.01097 | 0.91829 | 0.0077 | 24.9 % |
| 37 | 100 | 0.0070 | 0.91030 | 0.00875 | 0.91821 | 0.0079 | 24.9 % |
| 50 | 5 | 0.0526 | 0.90969 | 0.00844 | 0.92544 | 0.0158 | 25.4 % |

Skirtumas tarp geriausio ir dešimto derinio (0.4 p.p.) yra mažesnis už
SD (≈ 0.7 p.p.), todėl aiškaus lyderio nėra. Pirmieji du deriniai
skiriasi tik 0.0003.

Geriausi deriniai išsidėsto išilgai "įstrižainės": didesnį `cost`
atitinka mažesnė `gamma` (50 / 0.007, 100 / 0.005, 500 / 0.002,
5000 / 0.001). Tai rodo, kad abu parametrai kartu valdo ribos
sudėtingumą ir panašų rezultatą galima gauti keliais deriniais.

Parinkta kombinacija Nr. 36: **cost = 50, gamma = 0.007**. Tai vienintelis
derinys su tokiu Macro-F1 ir SD (vienodai gerų kombinacijų nėra), o
optimumas yra tinklelio viduje.

![Hiperparametrų šilumos žemėlapis](grafikai/svm/sildymo_zemelapis.png)

Šilumos žemėlapyje geriausi deriniai (Macro-F1 ≈ 0.911–0.914) sudaro
įstrižą juostą: didesnį `cost` atitinka mažesnė `gamma`. Kampuose,
kur abu parametrai kartu maži (`cost = 1`, `gamma = 0.001`: 0.886) arba kartu
dideli (`cost = 5000`, `gamma = 0.0526`: 0.878), rezultatai prasčiausi.
Prie didelės `gamma` (0.0526) tinka tik mažas `cost` (5–10: 0.909–0.910),
o prie mažos `gamma` (0.001–0.003) reikia didelio `cost`.

### 5. Pradinio ir parinkto modelio palyginimas (CV)

| Rodiklis | Pradinis | Parinktas |
|---|---:|---:|
| cost | 1 | 50 |
| gamma | 0.0526 | 0.007 |
| Macro-F1 | 0.90750 | 0.91374 |
| Macro-F1 SD | 0.00702 | 0.00728 |
| Balanced Accuracy | 0.90750 | 0.91375 |
| ROC-AUC | 0.96075 | 0.95923 |
| Recall Ideal | 0.9075 | 0.91375 |
| Recall Premium | 0.9075 | 0.91375 |

Macro-F1 padidėjo 0.62 procentinio punkto, tačiau tai mažiau nei
vienas standartinis nuokrypis (0.007), todėl pagerėjimas yra nežymus.
ROC-AUC šiek tiek sumažėjo, rezultatų stabilumas (SD) beveik nepakito.

![SVM CV rezultatų stabilumas](grafikai/svm/cv_boxplot.png)

### 6. Persimokymo analizė

| Rodiklis | Reikšmė |
|---|---:|
| Mokymo Macro-F1 vidurkis | 0.91829 |
| Validavimo Macro-F1 vidurkis | 0.91374 |
| Skirtumas | 0.0046 |

Parinkto modelio mokymo ir validavimo rezultatų skirtumas yra mažas
(0.46 p.p.), ryškių persimokymo požymių nėra.

![SVM persimokymo analizė](grafikai/svm/persimokymo_analize.png)

Mokymo ir validavimo kreivės kertasi (2 ir 4 dalyse validavimo rezultatas
net aukštesnis už mokymo), o didžiausias skirtumas yra 1 dalyje (mokymo
≈ 0.921, validavimo ≈ 0.902). Ta pati 1 dalis turi žemiausią validavimo
rezultatą ir pradiniam modeliui (0.895), todėl ji galimai yra sudėtingesnė
nei kitos dalys.

### 7. Hiperparametrų įtakos analizė

Keičiamas vienas parametras, kitas paliekamas optimalus.
Iš pradžių buvo tikrinama iki cost = 100, bet jis buvo tinklelio ribinė reikšmė. Cost analizėje validavimo Macro-F1 kyla nuo 0.877 iki 0.913 ir niekur nesustoja, o SD krenta. Tai nebuvo rastas tikrasis optimumas.

#### 7.1. Baudos parametro (cost) įtaka (gamma = 0.007)

| cost | Mokymo Macro-F1 | Validavimo Macro-F1 | SD | Skirtumas | Atraminių vektorių vid. |
|---:|---:|---:|---:|---:|---:|
| 1 | 0.89693 | 0.89278 | 0.01477 | 0.0042 | 929.4 |
| 5 | 0.90887 | 0.90217 | 0.01514 | 0.0067 | 760.2 |
| 10 | 0.91272 | 0.90749 | 0.01369 | 0.0052 | 730.2 |
| 50 | 0.91829 | 0.91374 | 0.00728 | 0.0046 | 663.0 |
| 100 | 0.91821 | 0.91030 | 0.00875 | 0.0079 | 634.8 |
| 500 | 0.92111 | 0.90874 | 0.00993 | 0.0124 | 587.8 |
| 1000 | 0.92284 | 0.90936 | 0.01112 | 0.0135 | 579.2 |
| 5000 | 0.92622 | 0.90437 | 0.01119 | 0.0219 | 569.0 |

![Cost parametro įtaka](grafikai/svm/cost_itaka.png)

Grafike matyti, kad paklaidų juostos (± SD) tarp visų `cost` reikšmių
persidengia, todėl skirtumai tarp jų statistiškai neryškūs. Pastebimai
žemesnis vidurkis tik ties `cost = 1`, o nuo `cost = 50` validavimo
rezultatas nebegerėja.

Didinant `cost` nuo 1 iki 50, validavimo Macro-F1 auga (0.893 → 0.914),
o SD mažėja. Toliau didinant `cost`, validavimo rezultatas nebegerėja
(0.904–0.910), o mokymo rezultatas toliau auga, todėl skirtumas didėja
nuo 0.0046 iki 0.0219. Tai silpnas persimokymo požymis esant labai
dideliam `cost`. Skirtumai tarp `cost` = 50–1000 yra mažesni už SD.

#### 7.2. Branduolio parametro (gamma) įtaka (cost = 50)

| gamma | Mokymo Macro-F1 | Validavimo Macro-F1 | SD | Skirtumas | Atraminių vektorių vid. |
|---:|---:|---:|---:|---:|---:|
| 0.001 | 0.90243 | 0.89996 | 0.01571 | 0.0025 | 745.0 |
| 0.002 | 0.90864 | 0.90623 | 0.01614 | 0.0024 | 723.4 |
| 0.003 | 0.91256 | 0.90811 | 0.01497 | 0.0045 | 710.0 |
| 0.005 | 0.91633 | 0.90905 | 0.01123 | 0.0073 | 686.2 |
| 0.007 | 0.91829 | 0.91374 | 0.00728 | 0.0046 | 663.0 |
| 0.01 | 0.91923 | 0.91061 | 0.00972 | 0.0086 | 637.0 |
| 0.0526 | 0.93344 | 0.90500 | 0.01232 | 0.0284 | 587.0 |

![Gamma parametro įtaka](grafikai/svm/gamma_itaka.png)

Paklaidų juostos tarp `gamma` = 0.001–0.0526 taip pat persidengia, todėl
nors maksimumas ties 0.007 yra ryškus, jo pranašumas prieš gretimas
reikšmes mažesnis už SD.

Esant mažai `gamma` (0.001–0.003) modelis per paprastas, validavimo
rezultatas žemesnis (≈ 0.900–0.908). Geriausias rezultatas gaunamas ties
`gamma = 0.007`. Didėjant `gamma`, mokymo Macro-F1 auga, o validavimo
mažėja, todėl skirtumas didėja iki 0.0284 (`gamma = 0.0526`).
Ankstesnėje paieškoje didesnės `gamma` (0.1 ir 0.5) davė stiprų
persimokymą (skirtumas 0.058 ir 0.142), todėl jos iš tinklelio pašalintos.

#### 7.3. Atraminių vektorių analizė

Parinkto modelio atraminiai vektoriai sudaro 26.0 % mokymo imties
(vidutiniškai 663 objektai). Jų dalis mažėja didėjant `cost` (nuo 929
iki 569) ir didėjant `gamma` (nuo 745 iki 587). Mažiau atraminių
vektorių reiškia griežtesnę ribą, kuri labiau prisitaiko prie mokymo
duomenų.

![Atraminių vektorių dalis](grafikai/svm/atraminiai_vektoriai.png)

Atraminių vektorių dalis mažėja nuo ≈ 0.52 (`cost = 1`, `gamma = 0.001`) iki
≈ 0.21 (`cost = 5000`, `gamma = 0.0526`). Kuo didesnis `cost`, tuo
mažiau skiriasi skirtingų `gamma` kreivės (esant `cost` ≥ 500, dalis
svyruoja tik apie 0.21–0.27).

#### 7.4. Hiperparametrų įtakos apibendrinimas

| Parametras | Pastebėta įtaka |
|---|---|
| cost | Didėjant iki ≈ 50 validavimo rezultatas gerėja ir SD mažėja, toliau rezultatas nebegerėja, o mokymo ir validavimo skirtumas didėja |
| gamma | Didžiausia įtaka persimokymui: didelės reikšmės didina skirtumą tarp mokymo ir validavimo rezultatų, per mažos – nepakankamai išmoko |

### 8. Branduolių palyginimas

Palyginti keturi branduoliai su standartiniais parametrais
(`cost = 1`, `gamma = 1/19`), 5 dalių CV.

| Branduolys | Macro-F1 | SD | Balanced Accuracy | ROC-AUC |
|---|---:|---:|---:|---:|
| radial (RBF) | 0.90750 | 0.00702 | 0.90750 | 0.96075 |
| polynomial | 0.89990 | 0.01848 | 0.90000 | 0.94031 |
| linear | 0.89684 | 0.01608 | 0.89687 | 0.95006 |
| sigmoid | 0.74553 | 0.00586 | 0.74562 | 0.78947 |

![SVM branduolių palyginimas](grafikai/svm/branduoliu_palyginimas.png)

Grafike matyti, kad `linear` ir `polynomial` branduolių rezultatus
pablogina po vieną žemą CV dalies reikšmę (≈ 0.87), todėl jų SD didesnis
(0.016–0.018), o RBF rezultatai tarp dalių stabilesni (SD = 0.007).

RBF davė geriausią Macro-F1 ir ROC-AUC bei mažiausią SD tarp trijų
tinkamų branduolių, todėl jis pasirinktas. Tiesinis branduolys
atsilieka apie 1 p.p., tad klasės yra beveik tiesiškai atskiriamos.
Sigmoid branduolys pasirodė gerokai prasčiau. Palyginimas atliktas be
parametrų derinimo, todėl yra apytikslis.

### 9. Galutinis modelis ir testavimas

Apdorojimo parametrai iš naujo nustatyti visoje mokymo imtyje,
modelis (`cost = 50`, `gamma = 0.007`) išmokytas su visa mokymo imtimi
ir vieną kartą įvertintas testavimo imtyje (800 objektų).

| Rodiklis | Reikšmė |
|---|---:|
| Accuracy | 0.92125 |
| Macro-F1 | 0.92124 |
| Balanced Accuracy | 0.92125 |
| ROC-AUC | 0.9628 |
| PR-AUC (Premium) | 0.9593 |

| Klasė | Preciziškumas | Jautrumas | F1 | Objektų skaičius |
|---|---:|---:|---:|---:|
| Ideal | 0.91400 | 0.9300 | 0.92193 | 400 |
| Premium | 0.92875 | 0.9125 | 0.92055 | 400 |

Klaidų matrica:

| Tikroji \ Prognozuota | Ideal | Premium |
|---|---:|---:|
| Ideal | 372 | 28 |
| Premium | 35 | 365 |

Testavimo Macro-F1 (0.9212) yra apie 0.75 p.p. aukštesnis už CV
vidurkį (0.9137), t. y. maždaug vieno CV SD dydžio skirtumas. Tai
atitinka atsitiktinį imties svyravimą. Ideal klasė atpažįstama šiek
tiek geriau (jautrumas 93.00 % prieš 91.25 %), tai atitinka ir CV
rezultatus.

![ROC kreivė](grafikai/svm/roc_kreive.png)

![PR kreivė](grafikai/svm/pr_kreive.png)

ROC kreivė staigiai kyla: ties FPR ≈ 0.07 jautrumas jau siekia apie 0.92.
PR kreivėje preciziškumas išlieka ≈ 0.96–0.98 iki maždaug 0.85 jautrumo,
o paskutiniame ruože (jautrumas > 0.9) krenta. Kreivės pabaiga ties 0.5
atitinka atsitiktinio spėjimo lygį subalansuotoje aibėje (50 % Premium
objektų). Taigi modelis labai tiksliai atpažįsta daugumą Premium objektų,
o klaidos susitelkia ties sunkiausiai atskiriamais atvejais.

### 10. Klaidų analizė

Testavimo imtyje klaidingai klasifikuota 63 objektai (7.88 %): 28
Ideal klasės objektai priskirti Premium ir 35 Premium klasės objektai
priskirti Ideal. Žemiau – 10 klaidų, kuriose modelis buvo
pasitikintis labiausiai.

| ID | Tikroji | Prognozė | P(Premium) | carat | table | depth | price |
|---:|---|---|---:|---:|---:|---:|---:|
| 1206 | Ideal | Premium | 0.9998 | 0.31 | 60 | 59.5 | 749 |
| 1422 | Ideal | Premium | 0.9996 | 0.71 | 60 | 61.5 | 2432 |
| 2222 | Premium | Ideal | 0.0046 | 1.11 | 54 | 62.0 | 13405 |
| 3985 | Ideal | Premium | 0.9948 | 0.50 | 59 | 60.6 | 1655 |
| 2118 | Premium | Ideal | 0.0097 | 0.40 | 54 | 62.2 | 1323 |
| 3576 | Premium | Ideal | 0.0120 | 0.32 | 54 | 62.7 | 648 |
| 1841 | Ideal | Premium | 0.9865 | 0.71 | 59 | 62.3 | 2233 |
| 2626 | Ideal | Premium | 0.9847 | 0.64 | 59 | 60.7 | 2224 |
| 346 | Premium | Ideal | 0.0195 | 0.32 | 55 | 62.1 | 828 |
| 1720 | Ideal | Premium | 0.9774 | 0.80 | 59 | 60.7 | 3010 |

Pastebėjimai (tik šiai dešimčiai klaidų):

- Šeši Ideal objektai, klaidingai priskirti Premium, turi aukštą
  `table` (59–60), o keturi Premium objektai, klaidingai priskirti
  Ideal, – žemą (54–55). Požymis `table` yra informatyviausias (vieno
  požymio ROC-AUC = 0.9306, `table_depth_ratio` – 0.9059), todėl
  objektai su kitai klasei būdinga `table` reikšme gauna klaidingą
  prognozę. Tai galima priežastis, o ne įrodytas faktas, nes
  išanalizuota tik dalis klaidų.
- Modelis klysta labai užtikrintai (tikimybės > 0.97 arba < 0.02), taigi
  tai ne ribiniai atvejai, o neįprasti savo klasės objektai.
- Klaidų pasiskirstymas tarp klasių yra panašus (28 ir 35), todėl
  sistemingo palinkimo į vieną klasę nėra.

### 11. Tarpinės išvados

1. Ištirtos 56 SVM (RBF) hiperparametrų kombinacijos, iš viso atlikta
   280 modelių mokymų.
2. Parinkta kombinacija: `cost = 50`, `gamma = 0.007`, optimumas yra
   tinklelio viduje.
3. Derinimas padidino Macro-F1 tik 0.62 p.p. (mažiau nei vienas SD),
   o ROC-AUC nepagerėjo, todėl standartiniai parametrai jau buvo
   tinkami. Keli deriniai davė beveik tokį patį rezultatą.
4. Persimokymo požymių parinktam modeliui nenustatyta (skirtumas
   0.46 p.p.), tačiau didelė `gamma` ir labai didelis `cost` didina
   mokymo ir validavimo skirtumą.
5. RBF branduolys buvo geriausias iš tirtų, tiesinis atsilieka apie
   1 p.p.
6. Testavimo imtyje pasiektas Macro-F1 0.9212, ROC-AUC 0.9628, abi
   klasės atpažįstamos panašiai.
7. Tarp pasitikinčiausių klaidų dažnos neįprastos `table` reikšmės.

**Ribotumai:**

- Skirtumai tarp geriausių derinių yra mažesni už SD, todėl dalis
  derinių statistiškai nesiskiria.
- Parinkto derinio CV rezultatas yra šiek tiek optimistiškas, nes jis
  parinktas kaip geriausias iš 56 derinių.
- Branduolių palyginimas atliktas be parametrų derinimo.
- Klaidų priežastys vertintos tik pagal 10 pasitikinčiausių klaidų.
- Klaidingų reikšmių atkūrimas pagal originalią `diamonds` bazę
  naudoja ir klasės žymę, todėl galimas duomenų nutekėjimas.

### 12. Sugeneruoti failai

Rezultatai saugomi aplanke `rezultatai/svm/`.

| Failas | Turinys |
|---|---|
| `parametru_tinklelis.csv` | 56 hiperparametrų kombinacijos |
| `cv_visi_rezultatai.csv` | 280 modelių CV rezultatų |
| `cv_suvestine.csv` | Visų kombinacijų apibendrinti rezultatai |
| `geriausi_parametrai.csv` | Parinkta kombinacija |
| `modeliu_palyginimas.csv` | Pradinio ir parinkto modelio palyginimas |
| `persimokymo_analize.csv` | Mokymo ir validavimo Macro-F1 |
| `cost_itaka.csv`, `gamma_itaka.csv` | Atskirų parametrų įtakos analizė |
| `branduoliu_palyginimas.csv` | Branduolių palyginimas |
| `vienodai_geros_kombinacijos.csv` | Vienodai gerų kombinacijų analizė |
| `testavimas_bendri.csv`, `testavimas_klasiu.csv` | Testavimo rodikliai |
| `klaidu_matrica.csv`, `auc.csv` | Klaidų matrica, ROC-AUC ir PR-AUC |
| `klaidingi_objektai.csv` | Klaidingai klasifikuoti objektai |

Grafikai saugomi aplanke `grafikai/svm/`: `persimokymo_analize.png`,
`sildymo_zemelapis.png`, `cost_itaka.png`, `gamma_itaka.png`,
`atraminiai_vektoriai.png`, `branduoliu_palyginimas.png`,
`cv_boxplot.png`, `roc_kreive.png`, `pr_kreive.png`.
