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




