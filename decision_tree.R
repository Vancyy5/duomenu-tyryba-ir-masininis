
# ============================================================
# 4 DARBAS. KLASIFIKAVIMAS
# Individualus tyrimas – Decision Tree
# ============================================================


# 1. BIBLIOTEKOS IR BENDRI DUOMENYS ---------------------------

library(dplyr)
library(ggplot2)
library(rpart)
library(pROC)

# Paleidžiamas bendras grupės kodas
source("vykdymas.R")

# Atsitiktinė sėkla
set.seed(SEED)

# Sukuriami rezultatų ir grafikų aplankai
dir.create("rezultatai/decision_tree",
           recursive = TRUE,
           showWarnings = FALSE)

dir.create("grafikai/decision_tree",
           recursive = TRUE,
           showWarnings = FALSE)


# 2. BENDRŲ DUOMENŲ PATIKRINIMAS ------------------------------

cat("\n--- DUOMENŲ AIBĖ ---\n")

cat("Bendras objektų skaičius:", nrow(duom), "\n")
cat("Požymių skaičius:", length(pozymiai), "\n")

cat("\nKlasių pasiskirstymas:\n")
print(table(duom$class))

cat("\nMokymo imtis:", length(train_idx), "\n")
cat("Testavimo imtis:", length(test_idx), "\n")

cat("\nMokymo imties klasių pasiskirstymas:\n")
print(table(mokymas$class))

cat("\nTestavimo imties klasių pasiskirstymas:\n")
print(table(duom$class[test_idx]))

cat("\nKryžminės validacijos dalių pasiskirstymas:\n")
print(table(fold_m, mokymas$class))


# 3. PRADINIO SPRENDIMŲ MEDŽIO REZULTATAI ----------------------

# Paimami bendrame tyrime gauti Decision Tree rezultatai
dt_pradinis <- cv_visi %>%
  filter(algoritmas == "SprendimuMedis")

cat("\n--- PRADINIO MODELIO CV REZULTATAI ---\n")

print(dt_pradinis)

# Apskaičiuojamas pagrindinės metrikos vidurkis ir SD
cat("\nMacro-F1 vidurkis:",
    mean(dt_pradinis$macro_F1), "\n")

cat("Macro-F1 standartinis nuokrypis:",
    sd(dt_pradinis$macro_F1), "\n")

# 4. HIPERPARAMETRŲ PAIEŠKOS TINKLELIS -----------------------

# Sudaromos visos parametrų kombinacijos
dt_grid <- expand.grid(
  cp = c(0, 0.001, 0.005, 0.01, 0.02, 0.05),
  maxdepth = c(2, 3, 5, 7, 10, 15, 30),
  minsplit = c(10, 20, 30, 50),
  minbucket = c(3, 5, 7, 10)
)

# Atmetamos nelogiškos kombinacijos:
# mazge turi pakakti objektų dviem naujiems mazgams
dt_grid <- dt_grid %>%
  filter(minsplit >= 2 * minbucket)

# Kiekvienai kombinacijai suteikiamas ID
dt_grid$kombinacija <- seq_len(nrow(dt_grid))

cat("\n--- PARAMETRŲ PAIEŠKOS TINKLELIS ---\n")

cat("Parametrų kombinacijų skaičius:",
    nrow(dt_grid), "\n")

cat("Bendras modelių mokymų skaičius:",
    nrow(dt_grid) * K_CV, "\n")

# Parodomos pirmosios kombinacijos
print(head(dt_grid, 10))

# Išsaugomas parametrų tinklelis
write.csv(
  dt_grid,
  "rezultatai/decision_tree/parametru_tinklelis.csv",
  row.names = FALSE
)
# 5. SPRENDIMŲ MEDŽIO MOKYMO FUNKCIJA -----------------------

mokyti_dt <- function(Xtr, ytr, parametrai) {
  
  d <- data.frame(Xtr, klase = ytr)
  
  modelis <- rpart::rpart(
    klase ~ .,
    data = d,
    method = "class",
    parms = list(split = "gini"),
    
    control = rpart::rpart.control(
      cp = parametrai$cp,
      maxdepth = parametrai$maxdepth,
      minsplit = parametrai$minsplit,
      minbucket = parametrai$minbucket,
      xval = 0
    )
  )
  
  return(modelis)
}

# 6. PROGNOZAVIMO FUNKCIJA -----------------------------------

prognozuoti_dt <- function(modelis, X) {
  
  prob <- predict(
    modelis,
    newdata = as.data.frame(X),
    type = "prob"
  )[, "Premium"]
  
  return(prob)
}
# 7. KRYŽMINĖS VALIDACIJOS DUOMENŲ PARUOŠIMAS -------------

dt_cv_duomenys <- vector("list", K_CV)

for (f in seq_len(K_CV)) {
  
  # Mokymo ir validavimo indeksai
  tr <- which(fold_m != f)
  va <- which(fold_m == f)
  
  # Apdorojimo parametrų nustatymas mokymo dalyje
  p <- mokyti_grandine(mokymas[tr, ])
  
  # Paruoštų duomenų išsaugojimas
  dt_cv_duomenys[[f]] <- list(
    
    Xtr = p$Xtr,
    ytr = mokymas$class[tr][p$keep],
    
    Xva = taikyti_grandine(p, mokymas[va, ]),
    yva = mokymas$class[va]
    
  )
  
  cat("Paruošta CV dalis:", f,
      "| Mokymas:", nrow(p$Xtr),
      "| Validavimas:", length(va), "\n")
}


# 8. HIPERPARAMETRŲ OPTIMIZAVIMAS ---------------------------

dt_cv_rezultatai <- vector(
  "list", nrow(dt_grid) * K_CV
)

eilute <- 1
dt_pradzia <- Sys.time()

# Ciklas per visas parametrų kombinacijas
for (i in seq_len(nrow(dt_grid))) {
  
  param <- dt_grid[i, ]
  
  # Ciklas per visas 5 CV dalis
  for (f in seq_len(K_CV)) {
    
    d <- dt_cv_duomenys[[f]]
    
    set.seed(SEED)
    
    # Sukuriamas naujas sprendimų medis
    modelis <- mokyti_dt(d$Xtr, d$ytr, param)
    
    # Mokymo ir validavimo duomenų prognozės
    prob_tr <- prognozuoti_dt(modelis, d$Xtr)
    prob_va <- prognozuoti_dt(modelis, d$Xva)
    
    # Kokybės rodiklių skaičiavimas
    met_tr <- metrikos(d$ytr, prob_tr)
    met_va <- metrikos(d$yva, prob_va)
    
    # Rezultatų išsaugojimas
    dt_cv_rezultatai[[eilute]] <- data.frame(
      
      kombinacija = param$kombinacija,
      cp = param$cp,
      maxdepth = param$maxdepth,
      minsplit = param$minsplit,
      minbucket = param$minbucket,
      
      dalis = f,
      
      macro_F1_train = unname(met_tr["macro_F1"]),
      macro_F1_val = unname(met_va["macro_F1"]),
      
      accuracy = unname(met_va["accuracy"]),
      
      balanced_accuracy =
        unname(met_va["balanced_accuracy"]),
      
      ROC_AUC = unname(met_va["ROC_AUC"]),
      
      recall_Ideal = unname(met_va["recall_Ideal"]),
      recall_Premium = unname(met_va["recall_Premium"]),
      
      # Galutinių medžio mazgų skaičius
      lapai = sum(modelis$frame$var == "<leaf>")
      
    )
    
    eilute <- eilute + 1
  }
  
  # Vykdymo progreso rodymas
  if (i %% 50 == 0 || i == nrow(dt_grid)) {
    
    cat("Atlikta:", i, "/", nrow(dt_grid),
        "|", round(i / nrow(dt_grid) * 100, 1),
        "%\n")
  }
}

# Visų rezultatų sujungimas
dt_cv_visi <- bind_rows(dt_cv_rezultatai)

# Vykdymo laikas
cat("\nVykdymo laikas:\n")
print(Sys.time() - dt_pradzia)

# Rezultatų išsaugojimas
write.csv(
  dt_cv_visi,
  "rezultatai/decision_tree/cv_visi_rezultatai.csv",
  row.names = FALSE
)

cat("\nRezultatų eilučių skaičius:",
    nrow(dt_cv_visi), "\n")

# 9. HIPERPARAMETRŲ TYRIMO SUVESTINĖ -----------------------

# Kiekvienos parametrų kombinacijos rezultatų apibendrinimas
dt_suvestine <- dt_cv_visi %>%
  
  group_by(
    kombinacija, cp, maxdepth,
    minsplit, minbucket
  ) %>%
  
  summarise(
    
    # Mokymo imties Macro-F1 vidurkis
    macro_F1_train_vid = mean(macro_F1_train),
    
    # Validavimo imties Macro-F1 vidurkis ir SD
    macro_F1_vid = mean(macro_F1_val),
    macro_F1_sd = sd(macro_F1_val),
    
    # Bendras klasifikavimo tikslumas
    accuracy_vid = mean(accuracy),
    accuracy_sd = sd(accuracy),
    
    # Subalansuotas tikslumas
    balanced_accuracy_vid = mean(balanced_accuracy),
    
    # Plotas po ROC kreive
    ROC_AUC_vid = mean(ROC_AUC),
    
    # Atskirų klasių jautrumas
    recall_Ideal_vid = mean(recall_Ideal),
    recall_Premium_vid = mean(recall_Premium),
    
    # Vidutinis galutinių medžio mazgų skaičius
    lapai_vid = mean(lapai),
    
    # Mokymo ir validavimo rezultatų skirtumas
    overfitting = macro_F1_train_vid - macro_F1_vid,
    
    .groups = "drop"
    
  ) %>%
  
  # Rikiuojama pagal didžiausią Macro-F1,
  # mažiausią SD ir mažiausią medžio sudėtingumą
  arrange(desc(macro_F1_vid), macro_F1_sd, lapai_vid)


# 9.1. VISŲ KOMBINACIJŲ REZULTATŲ IŠSAUGOJIMAS ------------

write.csv(
  dt_suvestine,
  "rezultatai/decision_tree/cv_suvestine.csv",
  row.names = FALSE
)

cat("\nApibendrintų kombinacijų skaičius:",
    nrow(dt_suvestine), "\n")


# 9.2. DEŠIMT GERIAUSIŲ PARAMETRŲ KOMBINACIJŲ --------------

cat("\n--- TOP 10 PARAMETRŲ KOMBINACIJŲ ---\n")

dt_top10 <- dt_suvestine %>%
  select(
    kombinacija,
    cp,
    maxdepth,
    minsplit,
    minbucket,
    macro_F1_vid,
    macro_F1_sd,
    macro_F1_train_vid,
    overfitting,
    lapai_vid
  ) %>%
  slice_head(n = 10)

print(as.data.frame(dt_top10), digits = 5)

write.csv(
  dt_top10,
  "rezultatai/decision_tree/top10_parametru.csv",
  row.names = FALSE
)


# 9.3. GERIAUSIOS PARAMETRŲ KOMBINACIJOS PARINKIMAS ---------

dt_geriausias <- dt_suvestine[1, ]

cat("\n--- GERIAUSIA PARAMETRŲ KOMBINACIJA ---\n")

print(as.data.frame(dt_geriausias), digits = 5)

write.csv(
  dt_geriausias,
  "rezultatai/decision_tree/geriausi_parametrai.csv",
  row.names = FALSE
)
# 9.4. PRADINIO IR OPTIMIZUOTO MODELIO PALYGINIMAS ---------

dt_palyginimas <- data.frame(
  rodiklis = rep(c(
    "Macro-F1", "Accuracy", "Balanced Accuracy",
    "ROC-AUC", "Recall Ideal", "Recall Premium"
  ), 2),
  
  modelis = rep(c("Pradinis", "Optimizuotas"), each = 6),
  
  reiksme = c(
    mean(dt_pradinis$macro_F1),
    mean(dt_pradinis$accuracy),
    mean(dt_pradinis$balanced_accuracy),
    mean(dt_pradinis$ROC_AUC),
    mean(dt_pradinis$recall_Ideal),
    mean(dt_pradinis$recall_Premium),
    
    dt_geriausias$macro_F1_vid,
    dt_geriausias$accuracy_vid,
    dt_geriausias$balanced_accuracy_vid,
    dt_geriausias$ROC_AUC_vid,
    dt_geriausias$recall_Ideal_vid,
    dt_geriausias$recall_Premium_vid
  )
)

dt_palyginimas$modelis <- factor(
  dt_palyginimas$modelis,
  levels = c("Pradinis", "Optimizuotas")
)

# Palyginimo grafikas
g_palyginimas <- ggplot(
  dt_palyginimas,
  aes(x = rodiklis, y = reiksme, fill = modelis)
) +
  geom_col(
    position = position_dodge(0.8),
    width = 0.7
  ) +
  geom_text(
    aes(label = sprintf("%.4f", reiksme)),
    position = position_dodge(0.8),
    hjust = -0.1,
    size = 3.5
  ) +
  coord_flip() +
  scale_y_continuous(limits = c(0, 1.08)) +
  scale_fill_manual(
    values = c(
      "Pradinis" = "#9CA3AF",
      "Optimizuotas" = "#2878B5"
    )
  ) +
  labs(
    title = "Pradinio ir optimizuoto sprendimų medžio palyginimas",
    subtitle = "5 dalių kryžminės validacijos rezultatai",
    x = NULL,
    y = "Rodiklio reikšmė",
    fill = "Modelis"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    legend.position = "bottom",
    plot.title = element_text(face = "bold")
  )

print(g_palyginimas)

ggsave(
  "grafikai/decision_tree/modeliu_palyginimas.png",
  g_palyginimas,
  width = 10,
  height = 6,
  dpi = 300
)

write.csv(
  dt_palyginimas,
  "rezultatai/decision_tree/modeliu_palyginimas.csv",
  row.names = FALSE
)
# 9.5. PERSIMOKYMO ANALIZĖ --------------------------------

# Atrenkami geriausios kombinacijos CV rezultatai
dt_best_cv <- dt_cv_visi %>%
  filter(kombinacija == dt_geriausias$kombinacija)

# Paruošiami duomenys grafikui
dt_persimokymas <- data.frame(
  dalis = rep(dt_best_cv$dalis, 2),
  imtis = rep(
    c("Mokymo", "Validavimo"),
    each = nrow(dt_best_cv)
  ),
  macro_F1 = c(
    dt_best_cv$macro_F1_train,
    dt_best_cv$macro_F1_val
  )
)

# Mokymo ir validavimo rezultatų grafikas
g_persimokymas <- ggplot(
  dt_persimokymas,
  aes(x = dalis, y = macro_F1, color = imtis)
) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  scale_x_continuous(breaks = 1:5) +
  scale_color_manual(
    values = c(
      "Mokymo" = "#2878B5",
      "Validavimo" = "#2E8B57"
    )
  ) +
  labs(
    title = "Sprendimų medžio persimokymo analizė",
    subtitle = "Optimali hiperparametrų kombinacija",
    x = "CV dalis",
    y = "Macro-F1",
    color = "Imtis"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    legend.position = "bottom",
    plot.title = element_text(face = "bold")
  )

print(g_persimokymas)

ggsave(
  "grafikai/decision_tree/persimokymo_analize.png",
  g_persimokymas,
  width = 8,
  height = 5,
  dpi = 300
)

write.csv(
  dt_persimokymas,
  "rezultatai/decision_tree/persimokymo_analize.csv",
  row.names = FALSE
)
# 9.6. KRYŽMINĖS VALIDACIJOS BOXPLOTAI ---------------------

dt_boxplot <- data.frame(
  modelis = rep(
    c("Pradinis", "Optimizuotas"),
    each = K_CV
  ),
  dalis = c(
    dt_pradinis$dalis,
    dt_best_cv$dalis
  ),
  macro_F1 = c(
    dt_pradinis$macro_F1,
    dt_best_cv$macro_F1_val
  )
)

dt_boxplot$modelis <- factor(
  dt_boxplot$modelis,
  levels = c("Pradinis", "Optimizuotas")
)

g_boxplot <- ggplot(
  dt_boxplot,
  aes(x = modelis, y = macro_F1, fill = modelis)
) +
  geom_boxplot(
    width = 0.45,
    alpha = 0.6,
    outlier.shape = NA
  ) +
  geom_jitter(
    width = 0.08,
    size = 2.5
  ) +
  stat_summary(
    fun = mean,
    geom = "point",
    shape = 23,
    size = 4,
    fill = "white"
  ) +
  scale_fill_manual(
    values = c(
      "Pradinis" = "#9CA3AF",
      "Optimizuotas" = "#2878B5"
    )
  ) +
  labs(
    title = "Sprendimų medžio CV rezultatų stabilumas",
    subtitle = "Pradinių ir optimizuotų parametrų palyginimas",
    x = "Modelis",
    y = "Macro-F1"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    legend.position = "none",
    plot.title = element_text(face = "bold")
  )

print(g_boxplot)

ggsave(
  "grafikai/decision_tree/cv_boxplot.png",
  g_boxplot,
  width = 7,
  height = 5,
  dpi = 300
)

write.csv(
  dt_boxplot,
  "rezultatai/decision_tree/cv_boxplot.csv",
  row.names = FALSE
)

# 10. HIPERPARAMETRŲ ĮTAKOS ANALIZĖ --------------------------

# Tiriami hiperparametrai
dt_parametrai <- c(
  "cp", "maxdepth", "minsplit", "minbucket"
)

# Vieno hiperparametro įtakos analizės funkcija
dt_parametro_analize <- function(parametras, pavadinimas) {
  
  duomenys <- dt_suvestine
  
  # Kiti trys parametrai paliekami optimalūs
  kiti_parametrai <- setdiff(dt_parametrai, parametras)
  
  for (p in kiti_parametrai) {
    
    duomenys <- duomenys %>%
      filter(near(.data[[p]], dt_geriausias[[p]]))
    
  }
  
  # Rezultatai surikiuojami pagal tiriamą parametrą
  duomenys <- duomenys %>%
    arrange(.data[[parametras]])
  
  # Grafiko kūrimas
  grafikas <- ggplot(
    duomenys,
    aes(x = factor(.data[[parametras]]), group = 1)
  ) +
    
    # Validavimo rezultatų standartinis nuokrypis
    geom_errorbar(
      aes(
        ymin = macro_F1_vid - macro_F1_sd,
        ymax = macro_F1_vid + macro_F1_sd
      ),
      width = 0.12,
      color = "#2E8B57"
    ) +
    
    # Mokymo rezultatai
    geom_line(
      aes(
        y = macro_F1_train_vid,
        color = "Mokymo"
      ),
      linewidth = 1
    ) +
    
    geom_point(
      aes(
        y = macro_F1_train_vid,
        color = "Mokymo"
      ),
      size = 3
    ) +
    
    # Validavimo rezultatai
    geom_line(
      aes(
        y = macro_F1_vid,
        color = "Validavimo"
      ),
      linewidth = 1
    ) +
    
    geom_point(
      aes(
        y = macro_F1_vid,
        color = "Validavimo"
      ),
      size = 3
    ) +
    
    # Pažymima optimali parametro reikšmė
    geom_point(
      data = duomenys %>%
        filter(
          near(
            .data[[parametras]],
            dt_geriausias[[parametras]]
          )
        ),
      aes(y = macro_F1_vid),
      shape = 21,
      fill = "#FFD700",
      color = "black",
      size = 5
    ) +
    
    scale_color_manual(
      values = c(
        "Mokymo" = "#2878B5",
        "Validavimo" = "#2E8B57"
      )
    ) +
    
    labs(
      title = paste(pavadinimas, "įtaka Macro-F1"),
      subtitle = "Kiti hiperparametrai fiksuoti; paklaidos juostos ± SD",
      x = parametras,
      y = "Macro-F1",
      color = "Imtis",
      caption = "Geltonas taškas – pasirinkta optimali reikšmė"
    ) +
    
    theme_minimal(base_size = 12) +
    
    theme(
      legend.position = "bottom",
      plot.title = element_text(face = "bold")
    )
  
  # Grafiko išsaugojimas
  ggsave(
    filename = paste0(
      "grafikai/decision_tree/",
      parametras, "_itaka.png"
    ),
    plot = grafikas,
    width = 8,
    height = 5,
    dpi = 300
  )
  
  # Rezultatų išsaugojimas
  write.csv(
    duomenys,
    paste0(
      "rezultatai/decision_tree/",
      parametras, "_itaka.csv"
    ),
    row.names = FALSE
  )
  
  # Rezultatų išvedimas į Console
  print(
    as.data.frame(
      duomenys %>%
        select(
          all_of(parametras),
          macro_F1_train_vid,
          macro_F1_vid,
          macro_F1_sd,
          overfitting,
          lapai_vid
        )
    ),
    digits = 6
  )
  
  print(grafikas)
  
  return(grafikas)
}

# 10.3. HIPERPARAMETRŲ GRAFIKŲ BRAIŽYMAS ---------------------

cat("\n--- CP PARAMETRO ANALIZĖ ---\n")

g_cp <- dt_parametro_analize(
  "cp",
  "Medžio sudėtingumo parametro"
)


cat("\n--- MAXDEPTH PARAMETRO ANALIZĖ ---\n")

g_depth <- dt_parametro_analize(
  "maxdepth",
  "Maksimalaus medžio gylio"
)


cat("\n--- MINSPLIT PARAMETRO ANALIZĖ ---\n")

g_split <- dt_parametro_analize(
  "minsplit",
  "Minimalaus dalijamo mazgo dydžio"
)


cat("\n--- MINBUCKET PARAMETRO ANALIZĖ ---\n")

g_bucket <- dt_parametro_analize(
  "minbucket",
  "Minimalaus galutinio mazgo dydžio"
)
# 10.4. VIENODAI GERŲ KOMBINACIJŲ ANALIZĖ -------------------

dt_vienodai_geri <- dt_suvestine %>%
  filter(
    near(macro_F1_vid, dt_geriausias$macro_F1_vid),
    near(macro_F1_sd, dt_geriausias$macro_F1_sd),
    near(lapai_vid, dt_geriausias$lapai_vid)
  )

cat("\nVienodai gerų kombinacijų skaičius:",
    nrow(dt_vienodai_geri), "\n")

cat("\nProcentinė dalis:",
    round(
      nrow(dt_vienodai_geri) / nrow(dt_grid) * 100,
      2
    ), "%\n")

print(
  as.data.frame(
    dt_vienodai_geri %>%
      summarise(
        cp = paste(sort(unique(cp)), collapse = ", "),
        maxdepth = paste(sort(unique(maxdepth)),
                         collapse = ", "),
        minsplit = paste(sort(unique(minsplit)),
                         collapse = ", "),
        minbucket = paste(sort(unique(minbucket)),
                          collapse = ", ")
      )
  )
)

write.csv(
  dt_vienodai_geri,
  "rezultatai/decision_tree/vienodai_geros_kombinacijos.csv",
  row.names = FALSE
)
# 11. GALUTINIO MODELIO MOKYMAS -----------------------------

# 11.1. Galutinės mokymo imties paruošimas

# Patikrinama, ar mokymo ir testavimo imčių dydžiai teisingi
# ir ar nė vienas objektas nepriklauso abiem imtims
stopifnot(
  length(train_idx) == 3200,
  length(test_idx) == 800,
  length(intersect(train_idx, test_idx)) == 0
)

# Iš naujo nustatomi duomenų apdorojimo parametrai,
# naudojant visą mokymo imtį
# Atliekamas trūkstamų reikšmių užpildymas,
# ekstremalių išskirčių šalinimas ir normavimas
dt_final_grandine <- mokyti_grandine(mokymas)

# Išsaugomi apdoroti mokymo imties požymiai
dt_X_train <- dt_final_grandine$Xtr

# Atrenkamos likusių mokymo objektų klasių žymės
# Pašalintų išskirčių klasės taip pat pašalinamos
dt_y_train <- mokymas$class[dt_final_grandine$keep]

# Patikrinama, ar požymių ir klasių žymių skaičiai sutampa,
# išlaikyti visi požymiai ir neliko trūkstamų reikšmių
stopifnot(
  nrow(dt_X_train) == length(dt_y_train),
  ncol(dt_X_train) == length(pozymiai),
  sum(is.na(dt_X_train)) == 0
)

# Galutinės mokymo imties informacijos išvedimas
cat("\n--- GALUTINĖ MOKYMO IMTIS ---\n")

cat("Pradinis mokymo objektų skaičius:",
    nrow(mokymas), "\n")

cat("Pašalinta ekstremalių išskirčių:",
    nrow(mokymas) - nrow(dt_X_train), "\n")

cat("Galutinis mokymo objektų skaičius:",
    nrow(dt_X_train), "\n")

cat("Požymių skaičius:",
    ncol(dt_X_train), "\n")

cat("\nKlasių pasiskirstymas:\n")
print(table(dt_y_train))

cat("\nTrūkstamų reikšmių skaičius:",
    sum(is.na(dt_X_train)), "\n")

# 11.2. GALUTINIO SPRENDIMŲ MEDŽIO MOKYMAS ------------------

# Nustatoma atsitiktinė sėkla rezultatų atkuriamumui
set.seed(SEED)

# Sukuriamas ir apmokomas naujas sprendimų medis
# naudojant optimalią hiperparametrų kombinaciją
# Kartu matuojamas modelio mokymo laikas sekundėmis
dt_final_laikas <- system.time({
  
  dt_final_modelis <- mokyti_dt(
    dt_X_train,
    dt_y_train,
    dt_geriausias
  )
  
})[["elapsed"]]

# Apskaičiuojamas galutinių mazgų (lapų) skaičius
dt_final_lapai <- sum(
  dt_final_modelis$frame$var == "<leaf>"
)

# Apskaičiuojamas bendras medžio mazgų skaičius
dt_final_mazgai <- nrow(dt_final_modelis$frame)

# Apskaičiuojamas faktinis suformuoto medžio gylis
dt_final_gylis <- max(
  floor(log2(
    as.numeric(rownames(dt_final_modelis$frame))
  ))
)

# Galutinio modelio informacijos išvedimas
cat("\n--- GALUTINIS SPRENDIMŲ MEDIS ---\n")

cat("Modelio mokymo laikas:",
    dt_final_laikas, "s\n")

cat("Galutinių mazgų skaičius:",
    dt_final_lapai, "\n")

cat("Bendras mazgų skaičius:",
    dt_final_mazgai, "\n")

cat("Faktinis medžio gylis:",
    dt_final_gylis, "\n")

# Išvedama išmokyto sprendimų medžio struktūra
cat("\nMedžio struktūra:\n")
print(dt_final_modelis)

# 11.3. MOKYMO IMTIES KLASIFIKAVIMO KOKYBĖ -----------------

# Apskaičiuojamos mokymo objektų priklausymo
# Premium klasei tikimybės
dt_prob_train <- prognozuoti_dt(
  dt_final_modelis,
  dt_X_train
)

# Apskaičiuojami klasifikavimo kokybės rodikliai,
# lyginant tikrąsias klases su modelio prognozėmis
dt_train_metrikos <- metrikos(
  dt_y_train,
  dt_prob_train
)

# Mokymo imties rezultatų išvedimas
cat("\n--- GALUTINIO MODELIO MOKYMO REZULTATAI ---\n")

print(round(dt_train_metrikos, 6))

# Mokymo imties ir CV Macro-F1 rezultatų skirtumas
dt_final_train_cv_skirtumas <-
  dt_train_metrikos["macro_F1"] -
  dt_geriausias$macro_F1_vid

cat("\nMokymo ir CV Macro-F1 skirtumas:",
    round(dt_final_train_cv_skirtumas, 6), "\n")

# Mokymo imties kokybės rodiklių išsaugojimas CSV faile
write.csv(
  as.data.frame(t(dt_train_metrikos)),
  "rezultatai/decision_tree/galutinio_mokymo_metrikos.csv",
  row.names = FALSE
)
# 11.4. GALUTINIO MODELIO IŠSAUGOJIMAS ---------------------

# Sudaroma galutinio modelio informacijos lentelė
dt_final_info <- data.frame(
  
  # Optimalūs hiperparametrai
  cp = dt_geriausias$cp,
  maxdepth = dt_geriausias$maxdepth,
  minsplit = dt_geriausias$minsplit,
  minbucket = dt_geriausias$minbucket,
  
  # Mokymo imties informacija
  mokymo_n_pries = nrow(mokymas),
  mokymo_n_po = nrow(dt_X_train),
  pasalinta_isskirciu = nrow(mokymas) - nrow(dt_X_train),
  pozymiu_n = ncol(dt_X_train),
  
  # Klasių objektų skaičiai
  Ideal_n = sum(dt_y_train == "Ideal"),
  Premium_n = sum(dt_y_train == "Premium"),
  
  # Galutinio medžio struktūra
  lapai = dt_final_lapai,
  mazgai = dt_final_mazgai,
  faktinis_gylis = dt_final_gylis,
  
  # Modelio mokymo laikas
  mokymo_laikas_s = dt_final_laikas,
  
  # Klasifikavimo kokybės rodikliai
  mokymo_macro_F1 = unname(dt_train_metrikos["macro_F1"]),
  cv_macro_F1 = dt_geriausias$macro_F1_vid,
  mokymo_cv_skirtumas = unname(dt_final_train_cv_skirtumas)
)

# Galutinio modelio informacijos išvedimas
cat("\n--- GALUTINIO MODELIO INFORMACIJA ---\n")

print(dt_final_info)

# Modelio informacijos išsaugojimas CSV faile
write.csv(
  dt_final_info,
  "rezultatai/decision_tree/galutinio_modelio_info.csv",
  row.names = FALSE
)

# Išmokyto modelio ir apdorojimo grandinės išsaugojimas
# RDS formatas leidžia vėliau naudoti modelį jo nemokant iš naujo
saveRDS(
  list(
    modelis = dt_final_modelis,
    grandine = dt_final_grandine,
    parametrai = dt_geriausias,
    pozymiai = pozymiai,
    seed = SEED
  ),
  "rezultatai/decision_tree/galutinis_modelis.rds"
)

# Patikrinama, ar modelio failas sėkmingai sukurtas
cat("\nModelio failas sukurtas:",
    file.exists(
      "rezultatai/decision_tree/galutinis_modelis.rds"
    ), "\n")

# 12. GALUTINIO MODELIO TESTAVIMAS --------------------------

# 12.1. Testavimo imties paruošimas

# Atrenkami testavimo imties objektai pagal bendrus
# visų grupės narių testavimo indeksus
dt_test_duom <- duom[test_idx, ]

# Išsaugomos tikrosios testavimo objektų klasės
# Jos bus naudojamos tik klasifikavimo kokybei įvertinti
dt_y_test <- dt_test_duom$class

# Testavimo požymiams taikoma anksčiau iš mokymo
# imties nustatyta duomenų apdorojimo grandinė
# Nauji apdorojimo parametrai neskaičiuojami
dt_X_test <- taikyti_grandine(
  dt_final_grandine,
  dt_test_duom
)

# Patikrinama, ar išlaikyti visi testavimo objektai,
# požymiai ir ar neliko trūkstamų reikšmių
stopifnot(
  nrow(dt_X_test) == 800,
  length(dt_y_test) == 800,
  ncol(dt_X_test) == ncol(dt_X_train),
  identical(colnames(dt_X_test), colnames(dt_X_train)),
  sum(is.na(dt_X_test)) == 0,
  length(intersect(train_idx, test_idx)) == 0
)

# Testavimo imties informacijos išvedimas
cat("\n--- GALUTINĖ TESTAVIMO IMTIS ---\n")

cat("Pradinis testavimo objektų skaičius:",
    nrow(dt_test_duom), "\n")

cat("Galutinis testavimo objektų skaičius:",
    nrow(dt_X_test), "\n")

cat("Pašalintų objektų skaičius:",
    nrow(dt_test_duom) - nrow(dt_X_test), "\n")

cat("Požymių skaičius:",
    ncol(dt_X_test), "\n")

cat("\nKlasių pasiskirstymas:\n")
print(table(dt_y_test))

cat("\nTrūkstamų reikšmių skaičius:",
    sum(is.na(dt_X_test)), "\n")
# 12.2. TESTAVIMO OBJEKTŲ KLASIFIKAVIMAS --------------------

# Apskaičiuojamos testavimo objektų priklausymo
# Premium klasei tikimybės ir matuojamas prognozavimo laikas
dt_test_laikas <- system.time({
  
  dt_prob_test <- prognozuoti_dt(
    dt_final_modelis,
    dt_X_test
  )
  
  # Pagal 0.5 tikimybės slenkstį priskiriamos klasės
  dt_pred_test <- factor(
    ifelse(dt_prob_test >= 0.5, "Premium", "Ideal"),
    levels = KLASES
  )
  
})[["elapsed"]]

# Patikrinama, ar visiems objektams gautos prognozės
# ir ar tikimybių reikšmės patenka į intervalą [0, 1]
stopifnot(
  length(dt_prob_test) == 800,
  length(dt_pred_test) == 800,
  all(is.finite(dt_prob_test)),
  all(dt_prob_test >= 0 & dt_prob_test <= 1),
  !anyNA(dt_pred_test)
)

# Apskaičiuojamas vidutinis vieno objekto
# klasifikavimo laikas sekundėmis
dt_vieno_objekto_laikas <- dt_test_laikas / nrow(dt_X_test)

# Rezultatų išvedimas
cat("\n--- TESTAVIMO OBJEKTŲ KLASIFIKAVIMAS ---\n")

cat("Klasifikuotų objektų skaičius:",
    length(dt_pred_test), "\n")

cat("Bendras prognozavimo laikas:",
    dt_test_laikas, "s\n")

cat("Vidutinis vieno objekto prognozavimo laikas:",
    dt_vieno_objekto_laikas, "s\n")

cat("\nPrognozuotų klasių pasiskirstymas:\n")
print(table(dt_pred_test))

# Išvedamos unikalios priklausymo Premium klasei
# tikimybės ir jų pasikartojimo dažniai
cat("\nPrognozuojamų tikimybių pasiskirstymas:\n")
print(table(dt_prob_test))

# Suskaičiuojamos teisingos ir klaidingos prognozės
cat("\nTeisingai klasifikuota:",
    sum(dt_pred_test == dt_y_test), "\n")

cat("Klaidingai klasifikuota:",
    sum(dt_pred_test != dt_y_test), "\n")

# 13. TESTAVIMO KOKYBĖS RODIKLIAI --------------------------

# 13.1. Bendrieji klasifikavimo kokybės rodikliai

# Naudojant tikrąsias testavimo klases ir modelio
# prognozuotas tikimybes apskaičiuojami kokybės rodikliai
dt_test_metrikos <- metrikos(
  dt_y_test,
  dt_prob_test
)

# Išvedami visi apskaičiuoti klasifikavimo rodikliai
cat("\n--- GALUTINIO MODELIO TESTAVIMO REZULTATAI ---\n")

print(round(dt_test_metrikos, 6))

# Sudaroma pagrindinių klasifikavimo kokybės rodiklių lentelė
dt_test_bendri <- data.frame(
  rodiklis = c(
    "Accuracy",
    "Macro-F1",
    "Balanced Accuracy"
  ),
  reiksme = c(
    dt_test_metrikos["accuracy"],
    dt_test_metrikos["macro_F1"],
    dt_test_metrikos["balanced_accuracy"]
  ),
  row.names = NULL
)

# Pagrindinių rodiklių išvedimas
cat("\n--- BENDRIEJI TESTAVIMO RODIKLIAI ---\n")

print(dt_test_bendri)

# Bendrųjų rodiklių išsaugojimas CSV faile
write.csv(
  dt_test_bendri,
  "rezultatai/decision_tree/testavimas_bendri.csv",
  row.names = FALSE
)

# Apskaičiuojamas testavimo ir CV Macro-F1 skirtumas
dt_test_cv_skirtumas <-
  dt_test_metrikos["macro_F1"] -
  dt_geriausias$macro_F1_vid

cat("\nTestavimo ir CV Macro-F1 skirtumas:",
    round(dt_test_cv_skirtumas, 6), "\n")
# 13.2. ATSKIRŲ KLASIŲ KOKYBĖS RODIKLIAI -------------------

# Sudaroma atskirų klasių klasifikavimo kokybės lentelė
dt_test_klasiu <- data.frame(
  
  # Tiriamos klasės
  klase = c("Ideal", "Premium"),
  
  # Preciziškumas – kokia dalis klasei priskirtų
  # objektų iš tikrųjų priklauso tai klasei
  precision = c(
    dt_test_metrikos["precision_Ideal"],
    dt_test_metrikos["precision_Premium"]
  ),
  
  # Jautrumas – kokia dalis tikrųjų klasės objektų
  # buvo teisingai atpažinti
  recall = c(
    dt_test_metrikos["recall_Ideal"],
    dt_test_metrikos["recall_Premium"]
  ),
  
  # F1 – preciziškumo ir jautrumo harmoninis vidurkis
  F1 = c(
    dt_test_metrikos["F1_Ideal"],
    dt_test_metrikos["F1_Premium"]
  ),
  
  # Support – tikrasis kiekvienos klasės objektų skaičius
  support = c(
    sum(dt_y_test == "Ideal"),
    sum(dt_y_test == "Premium")
  ),
  
  row.names = NULL
)

# Patikrinama, ar išlaikyti visi testavimo objektai
stopifnot(
  sum(dt_test_klasiu$support) == 800
)

# Atskirų klasių kokybės rodiklių išvedimas
cat("\n--- ATSKIRŲ KLASIŲ TESTAVIMO RODIKLIAI ---\n")

print(dt_test_klasiu)

# Rezultatų išsaugojimas CSV faile
write.csv(
  dt_test_klasiu,
  "rezultatai/decision_tree/testavimas_klasiu.csv",
  row.names = FALSE
)
# 14. KLAIDŲ MATRICOS ANALIZĖ -------------------------------

# 14.1. Klaidų matricos sudarymas

# Sudaroma klaidų matrica:
# eilutės – tikrosios objektų klasės;
# stulpeliai – modelio prognozuotos klasės
dt_klaidu_matrica <- table(
  Tikroji = factor(dt_y_test, levels = KLASES),
  Prognozuota = factor(dt_pred_test, levels = KLASES)
)

# Klaidų matricos išvedimas
cat("\n--- KLAIDŲ MATRICA ---\n")
print(dt_klaidu_matrica)

# Apskaičiuojama teisingų ir klaidingų prognozių
# procentinė dalis kiekvienoje tikrojoje klasėje
dt_klaidu_proc <- prop.table(
  dt_klaidu_matrica,
  margin = 1
) * 100

cat("\n--- KLAIDŲ MATRICA PROCENTAIS ---\n")
print(round(dt_klaidu_proc, 2))

# Premium laikoma teigiama klase
# Ideal laikoma neigiama klase

# Teisingai klasifikuoti Premium objektai
dt_TP <- dt_klaidu_matrica["Premium", "Premium"]

# Teisingai klasifikuoti Ideal objektai
dt_TN <- dt_klaidu_matrica["Ideal", "Ideal"]

# Ideal objektai, klaidingai priskirti Premium klasei
dt_FP <- dt_klaidu_matrica["Ideal", "Premium"]

# Premium objektai, klaidingai priskirti Ideal klasei
dt_FN <- dt_klaidu_matrica["Premium", "Ideal"]

# Klaidų matricos elementų išvedimas
cat("\nTP:", dt_TP, "\n")
cat("TN:", dt_TN, "\n")
cat("FP:", dt_FP, "\n")
cat("FN:", dt_FN, "\n")

# Patikrinama, ar klaidų matricos rezultatai
# sutampa su anksčiau gautais testavimo rezultatais
stopifnot(
  sum(dt_klaidu_matrica) == 800,
  dt_TP + dt_TN == sum(dt_pred_test == dt_y_test),
  dt_FP + dt_FN == sum(dt_pred_test != dt_y_test)
)

# Klaidų matricos išsaugojimas
write.csv(
  as.data.frame(dt_klaidu_matrica),
  "rezultatai/decision_tree/klaidu_matrica.csv",
  row.names = FALSE
)

# Procentinės klaidų matricos išsaugojimas
write.csv(
  as.data.frame(dt_klaidu_proc),
  "rezultatai/decision_tree/klaidu_matrica_proc.csv",
  row.names = FALSE
)
# 14.2. KLAIDŲ MATRICOS VIZUALIZACIJA ----------------------

# Paruošiami klaidų matricos duomenys
dt_cm_duomenys <- as.data.frame(dt_klaidu_matrica)

# Pridedamos procentinės reikšmės
dt_cm_duomenys$procentai <- as.vector(dt_klaidu_proc)

# Sukuriamos objektų skaičiaus ir procentų etiketės
dt_cm_duomenys$etikete <- sprintf(
  "%d\n(%.1f %%)",
  dt_cm_duomenys$Freq,
  dt_cm_duomenys$procentai
)

# Sudaromas klaidų matricos grafikas
g_klaidu_matrica <- ggplot(
  dt_cm_duomenys,
  aes(
    x = Prognozuota,
    y = Tikroji,
    fill = procentai
  )
) +
  
  # Nubraižomi matricos langeliai
  geom_tile(
    color = "white",
    linewidth = 1.5,
    show.legend = FALSE
  ) +
  
  # Įrašomi objektų skaičiai ir procentai
  geom_text(
    aes(label = etikete),
    size = 6,
    fontface = "bold",
    color = "black"
  ) +
  
  # Parenkama spalvų skalė be legendos
  scale_fill_gradient(
    low = "#F0F5FA",
    high = "#6BAED6",
    limits = c(0, 100),
    guide = "none"
  ) +
  
  # Nustatoma klasių išdėstymo tvarka
  scale_y_discrete(limits = rev(KLASES)) +
  scale_x_discrete(position = "top") +
  
  labs(
    title = "Sprendimų medžio klaidų matrica",
    subtitle = "800 testavimo objektų | Accuracy = 92 %",
    x = "Prognozuota klasė",
    y = "Tikroji klasė"
  ) +
  
  coord_fixed() +
  
  theme_minimal(base_size = 12) +
  
  theme(
    legend.position = "none",
    panel.grid = element_blank(),
    plot.title = element_text(face = "bold")
  )

# Grafiko atvaizdavimas
print(g_klaidu_matrica)

# Grafiko išsaugojimas
ggsave(
  "grafikai/decision_tree/klaidu_matrica.png",
  plot = g_klaidu_matrica,
  width = 8,
  height = 6,
  dpi = 300
)

# 15. ROC KREIVĖ IR ROC-AUC --------------------------------

# 15.1. ROC kreivės taškų ir AUC skaičiavimas

# Sudaromas ROC objektas naudojant tikrąsias klases
# ir prognozuotas priklausymo Premium klasei tikimybes
# Ideal – neigiama klasė, Premium – teigiama klasė
dt_roc <- pROC::roc(
  response = dt_y_test,
  predictor = dt_prob_test,
  levels = c("Ideal", "Premium"),
  direction = "<",
  quiet = TRUE
)

# Apskaičiuojamas plotas po ROC kreive
dt_roc_auc <- as.numeric(pROC::auc(dt_roc))

# Sudaroma ROC kreivės taškų lentelė
dt_roc_taskai <- data.frame(
  
  # Klasifikavimo tikimybės slenkstis
  slenkstis = dt_roc$thresholds,
  
  # Klaidingai teigiamų prognozių dalis
  FPR = 1 - dt_roc$specificities,
  
  # Teisingai teigiamų prognozių dalis
  TPR = dt_roc$sensitivities
)

# Taškai surikiuojami pagal FPR ir TPR didėjimo tvarka
dt_roc_taskai <- dt_roc_taskai %>%
  arrange(FPR, TPR)

# ROC kreivės rezultatų išvedimas
cat("\n--- ROC KREIVĖS TAŠKAI ---\n")
print(dt_roc_taskai)

cat("\nROC-AUC:", round(dt_roc_auc, 6), "\n")

cat("ROC kreivės taškų skaičius:",
    nrow(dt_roc_taskai), "\n")

cat("Unikalių prognozuojamų tikimybių skaičius:",
    length(unique(dt_prob_test)), "\n")

# Patikrinama, ar ROC-AUC sutampa su anksčiau
# apskaičiuotu testavimo kokybės rodikliu
stopifnot(
  near(
    dt_roc_auc,
    unname(dt_test_metrikos["ROC_AUC"])
  )
)

# ROC kreivės taškų išsaugojimas
write.csv(
  dt_roc_taskai,
  "rezultatai/decision_tree/ROC_taskai.csv",
  row.names = FALSE
)
# 15.2. ROC KREIVĖS VIZUALIZACIJA --------------------------

# Sudaromas ROC kreivės grafikas
g_roc <- ggplot(
  dt_roc_taskai,
  aes(x = FPR, y = TPR)
) +
  
  # Atsitiktinio klasifikatoriaus atskaitos linija
  # Tokio klasifikatoriaus ROC-AUC lygus 0.5
  geom_abline(
    intercept = 0,
    slope = 1,
    linetype = "dashed",
    color = "gray50",
    linewidth = 0.8
  ) +
  
  # Nuspalvinamas plotas po ROC kreive
  geom_area(
    fill = "#2878B5",
    alpha = 0.12
  ) +
  
  # Nubraižoma ROC kreivė
  geom_line(
    color = "#2878B5",
    linewidth = 1.2
  ) +
  
  # Pažymimi visi ROC kreivės taškai
  geom_point(
    color = "#2878B5",
    size = 3
  ) +
  
  # Pažymimas tarpinis ROC kreivės taškas
  geom_point(
    data = dt_roc_taskai %>%
      filter(is.finite(slenkstis)),
    shape = 21,
    fill = "#FFD700",
    color = "black",
    size = 4
  ) +
  
  # Grafike pateikiama ROC-AUC reikšmė
  annotate(
    "text",
    x = 0.65,
    y = 0.25,
    label = sprintf("ROC-AUC = %.4f", dt_roc_auc),
    size = 5,
    fontface = "bold",
    color = "#2878B5"
  ) +
  
  # Nustatomos abiejų ašių ribos
  scale_x_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.2)
  ) +
  
  scale_y_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.2)
  ) +
  
  labs(
    title = "Sprendimų medžio ROC kreivė",
    subtitle = "Testavimo imtis: 800 objektų | Teigiama klasė: Premium",
    x = "FPR (1 - specifiškumas)",
    y = "TPR (jautrumas)",
    caption = "Punktyrinė linija – atsitiktinis klasifikavimas"
  ) +
  
  # Užtikrinamas vienodas abiejų ašių mastelis
  coord_fixed() +
  
  theme_minimal(base_size = 12) +
  
  theme(
    plot.title = element_text(face = "bold"),
    legend.position = "none"
  )

# Grafiko atvaizdavimas
print(g_roc)

# ROC kreivės grafiko išsaugojimas
ggsave(
  filename = "grafikai/decision_tree/ROC_kreive.png",
  plot = g_roc,
  width = 8,
  height = 6,
  dpi = 300
)
# 16. PR KREIVĖ IR PR-AUC ---------------------------------

# 16.1. PR kreivės taškų ir PR-AUC skaičiavimas

# Premium klasė laikoma teigiama klase
dt_teigiama <- dt_y_test == "Premium"

# Bendras teigiamos klasės objektų skaičius
dt_teigiamu_n <- sum(dt_teigiama)

# Unikalios prognozuotos tikimybės surikiuojamos
# mažėjimo tvarka
dt_pr_slenksciai <- sort(
  unique(dt_prob_test),
  decreasing = TRUE
)

# Pridedamas pradinis slenkstis, kai nė vienas
# objektas dar nepriskiriamas teigiamai klasei
dt_pr_slenksciai <- c(Inf, dt_pr_slenksciai)

# Kiekvienam slenksčiui apskaičiuojami PR kreivės taškai
dt_pr_taskai <- bind_rows(
  lapply(dt_pr_slenksciai, function(slenkstis) {
    
    # Nustatoma, kurie objektai priskiriami Premium klasei
    prognoze <- dt_prob_test >= slenkstis
    
    # Teisingai teigiamos prognozės
    TP <- sum(prognoze & dt_teigiama)
    
    # Klaidingai teigiamos prognozės
    FP <- sum(prognoze & !dt_teigiama)
    
    # Klaidingai neigiamos prognozės
    FN <- sum(!prognoze & dt_teigiama)
    
    # Apskaičiuojamas preciziškumas
    # Pradiniame kreivės taške naudojama
    # sutartinė Precision = 1 reikšmė
    precision <- if (TP + FP == 0) {
      1
    } else {
      TP / (TP + FP)
    }
    
    # Apskaičiuojamas jautrumas
    recall <- TP / (TP + FN)
    
    # Išsaugomi konkretaus slenksčio rezultatai
    data.frame(
      slenkstis = slenkstis,
      TP = TP,
      FP = FP,
      FN = FN,
      precision = precision,
      recall = recall
    )
  })
)

# PR-AUC apskaičiuojamas trapecijų metodu
dt_pr_auc <- sum(
  diff(dt_pr_taskai$recall) *
    (
      head(dt_pr_taskai$precision, -1) +
        tail(dt_pr_taskai$precision, -1)
    ) / 2
)

# Atsitiktinio klasifikatoriaus PR atskaitos reikšmė
# Lygi teigiamos klasės daliai testavimo imtyje
dt_pr_baseline <- mean(dt_teigiama)

# Patikrinama, ar PR-AUC patenka į intervalą [0, 1]
stopifnot(
  is.finite(dt_pr_auc),
  dt_pr_auc >= 0,
  dt_pr_auc <= 1
)

# Rezultatų išvedimas
cat("\n--- PR KREIVĖS TAŠKAI ---\n")
print(dt_pr_taskai)

cat("\nPR-AUC:", round(dt_pr_auc, 6), "\n")

cat("PR kreivės taškų skaičius:",
    nrow(dt_pr_taskai), "\n")

cat("Atsitiktinio klasifikatoriaus atskaita:",
    dt_pr_baseline, "\n")

# PR kreivės taškų išsaugojimas
write.csv(
  dt_pr_taskai,
  "rezultatai/decision_tree/PR_taskai.csv",
  row.names = FALSE
)
# 16.2. PR KREIVĖS VIZUALIZACIJA ---------------------------

# Sudaromas Precision-Recall kreivės grafikas
g_pr <- ggplot(
  dt_pr_taskai,
  aes(x = recall, y = precision)
) +
  
  # Atsitiktinio klasifikatoriaus atskaitos linija
  # Lygi Premium klasės objektų daliai testavimo imtyje
  geom_hline(
    yintercept = dt_pr_baseline,
    linetype = "dashed",
    color = "gray50",
    linewidth = 0.8
  ) +
  
  # Nuspalvinamas plotas po PR kreive
  geom_area(
    fill = "#2878B5",
    alpha = 0.12
  ) +
  
  # Nubraižoma PR kreivė
  geom_line(
    color = "#2878B5",
    linewidth = 1.2
  ) +
  
  # Pažymimi visi PR kreivės taškai
  geom_point(
    color = "#2878B5",
    size = 3
  ) +
  
  # Pažymimas taškas, atitinkantis modelio
  # klasifikavimo rezultatus naudojant 0.5 slenkstį
  geom_point(
    data = dt_pr_taskai %>%
      filter(
        near(recall, dt_test_metrikos["recall_Premium"]),
        near(precision, dt_test_metrikos["precision_Premium"])
      ),
    shape = 21,
    fill = "#FFD700",
    color = "black",
    size = 4
  ) +
  
  # Grafike pateikiama PR-AUC reikšmė
  annotate(
    "text",
    x = 0.5,
    y = 0.25,
    label = sprintf("PR-AUC = %.4f", dt_pr_auc),
    size = 5,
    fontface = "bold",
    color = "#2878B5"
  ) +
  
  # Nustatomos abiejų ašių ribos
  scale_x_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.2)
  ) +
  
  scale_y_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.2)
  ) +
  
  labs(
    title = "Sprendimų medžio PR kreivė",
    subtitle = "Testavimo imtis: 800 objektų | Teigiama klasė: Premium",
    x = "Recall (jautrumas)",
    y = "Precision (preciziškumas)",
    caption = "Punktyrinė linija – atsitiktinio klasifikatoriaus atskaita"
  ) +
  
  # Užtikrinamas vienodas abiejų ašių mastelis
  coord_fixed() +
  
  theme_minimal(base_size = 12) +
  
  theme(
    plot.title = element_text(face = "bold"),
    legend.position = "none"
  )

# Grafiko atvaizdavimas
print(g_pr)

# PR kreivės grafiko išsaugojimas
ggsave(
  filename = "grafikai/decision_tree/PR_kreive.png",
  plot = g_pr,
  width = 8,
  height = 6,
  dpi = 300
)

# Abiejų kreivių AUC rezultatų suvestinė
dt_auc_suvestine <- data.frame(
  rodiklis = c("ROC-AUC", "PR-AUC"),
  reiksme = c(dt_roc_auc, dt_pr_auc)
)

# AUC rezultatų išvedimas
print(dt_auc_suvestine)

# AUC rezultatų išsaugojimas bendrame CSV faile
write.csv(
  dt_auc_suvestine,
  "rezultatai/decision_tree/auc.csv",
  row.names = FALSE
)

# 17. SPRENDIMŲ MEDŽIO VIZUALIZACIJA -----------------------

# 17.1. Dalijimo ribos perskaičiavimas į originalią skalę

# Nustatomas pagrindiniame medžio mazge naudojamas požymis
dt_split_pozymis <- as.character(
  dt_final_modelis$frame$var[1]
)

# Iš modelio paimama tiksli normuota dalijimo riba
dt_split_norm <- dt_final_modelis$splits[1, "index"]

# Paimama normavimui naudota požymio mediana
# Mediana nustatyta tik iš galutinės mokymo imties
dt_split_mediana <- unname(
  dt_final_grandine$sc_med[dt_split_pozymis]
)

# Paimamas normavimui naudotas tarpkvartilinis plotis
dt_split_iqr <- unname(
  dt_final_grandine$sc_iqr[dt_split_pozymis]
)

# Normuota dalijimo riba perskaičiuojama
# į originalią požymio skalę
dt_split_originalus <-
  dt_split_norm * dt_split_iqr + dt_split_mediana

# Rezultatų išvedimas
cat("\n--- SPRENDIMŲ MEDŽIO DALIJIMO RIBA ---\n")

cat("Dalijimo požymis:",
    dt_split_pozymis, "\n")

cat("Normuota dalijimo riba:",
    dt_split_norm, "\n")

cat("Požymio mediana:",
    dt_split_mediana, "\n")

cat("Požymio IQR:",
    dt_split_iqr, "\n")

cat("Originali dalijimo riba:",
    dt_split_originalus, "\n")

# Išvedamos klasifikavimo taisyklės originalioje skalėje
cat("\n--- KLASIFIKAVIMO TAISYKLĖS ---\n")

cat("Ideal: table <",
    dt_split_originalus, "\n")

cat("Premium: table >=",
    dt_split_originalus, "\n")

# Sudaroma dalijimo ribos informacijos lentelė
dt_split_info <- data.frame(
  pozymis = dt_split_pozymis,
  normuota_riba = dt_split_norm,
  mediana = dt_split_mediana,
  IQR = dt_split_iqr,
  originali_riba = dt_split_originalus
)

# Rezultatų išsaugojimas CSV faile
write.csv(
  dt_split_info,
  "rezultatai/decision_tree/dalijimo_riba.csv",
  row.names = FALSE
)
# 17.2. GALUTINIO SPRENDIMŲ MEDŽIO VIZUALIZACIJA -----------

# Iš modelio paimama medžio mazgų informacija
dt_mazgai <- dt_final_modelis$frame

# Patikrinama, ar modelį sudaro šakninis ir du galutiniai mazgai
stopifnot(
  nrow(dt_mazgai) == 3,
  dt_final_lapai == 2
)

# Paimami kiekvieno mazgo objektų skaičiai
dt_root_n <- dt_mazgai["1", "n"]
dt_left_n <- dt_mazgai["2", "n"]
dt_right_n <- dt_mazgai["3", "n"]

# Paimamos klasių tikimybės iš modelio mazgų
dt_left_prob <- dt_mazgai$yval2[2, 4:5]
dt_right_prob <- dt_mazgai$yval2[3, 4:5]

# Sudaromos medžio mazgų etiketės
dt_medzio_etiketes <- data.frame(
  x = c(2, 1, 3),
  y = c(3, 1, 1),
  
  etikete = c(
    sprintf(
      paste0(
        "Šakninis mazgas\n",
        "%d objektai\n",
        "table < %.2f %%?"
      ),
      dt_root_n,
      dt_split_originalus
    ),
    
    sprintf(
      paste0(
        "Ideal\n",
        "%d objektų (%.2f %%)\n",
        "P(Ideal) = %.2f %%\n",
        "P(Premium) = %.2f %%"
      ),
      dt_left_n,
      dt_left_n / dt_root_n * 100,
      dt_left_prob[1] * 100,
      dt_left_prob[2] * 100
    ),
    
    sprintf(
      paste0(
        "Premium\n",
        "%d objektų (%.2f %%)\n",
        "P(Ideal) = %.2f %%\n",
        "P(Premium) = %.2f %%"
      ),
      dt_right_n,
      dt_right_n / dt_root_n * 100,
      dt_right_prob[1] * 100,
      dt_right_prob[2] * 100
    )
  ),
  
  spalva = c("#E5E7EB", "#C6DFF2", "#F8DFAD")
)

# Sudaromos medžio šakų koordinatės
dt_medzio_sakos <- data.frame(
  x = c(2, 2),
  y = c(2.65, 2.65),
  xend = c(1, 3),
  yend = c(1.45, 1.45)
)

# Kuriamas galutinio sprendimų medžio grafikas
g_final_medis <- ggplot() +
  
  # Nubraižomos medžio šakos
  geom_segment(
    data = dt_medzio_sakos,
    aes(x = x, y = y, xend = xend, yend = yend),
    linewidth = 0.9,
    color = "gray40"
  ) +
  
  # Pažymimos dalijimo sąlygos
  annotate(
    "text",
    x = 1.4,
    y = 2.15,
    label = "Taip",
    size = 4
  ) +
  
  annotate(
    "text",
    x = 2.6,
    y = 2.15,
    label = "Ne",
    size = 4
  ) +
  
  # Nubraižomi šakninis ir galutiniai mazgai
  geom_label(
    data = dt_medzio_etiketes,
    aes(x = x, y = y, label = etikete, fill = spalva),
    size = 4.5,
    lineheight = 1.2,
    fontface = "bold",
    label.padding = grid::unit(0.5, "lines"),
    show.legend = FALSE
  ) +
  
  # Naudojamos iš anksto nustatytos mazgų spalvos
  scale_fill_identity(guide = "none") +
  
  # Nustatomos grafiko ribos
  xlim(0.1, 3.9) +
  ylim(0.2, 3.8) +
  
  labs(
    title = "Galutinis sprendimų medis",
    subtitle = "Mokymo imtis: 3185 objektai | Faktinis gylis: 1",
    caption = "Dalijimo riba pateikta originalioje table skalėje"
  ) +
  
  # Pašalinamos nereikalingos ašys ir tinklelis
  theme_void(base_size = 12) +
  
  theme(
    plot.title = element_text(face = "bold", size = 16),
    plot.subtitle = element_text(size = 12),
    plot.caption = element_text(size = 10),
    legend.position = "none"
  )

# Grafiko atvaizdavimas
print(g_final_medis)

# Grafiko išsaugojimas PNG formatu
ggsave(
  filename = "grafikai/decision_tree/galutinis_medis.png",
  plot = g_final_medis,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)
# 18. POŽYMIŲ SVARBOS ANALIZĖ ------------------------------

# 18.1. Požymių svarbos skaičiavimas

# Iš galutinio sprendimų medžio paimamos
# algoritmo apskaičiuotos požymių svarbos reikšmės
dt_importance <- dt_final_modelis$variable.importance

# Sudaroma visų 19 požymių lentelė
dt_pozymiu_svarba <- data.frame(
  pozymis = pozymiai,
  svarba = 0
)

# Priskiriamos modelio apskaičiuotos svarbos reikšmės
# Požymiams, kuriems svarba neapskaičiuota, paliekamas 0
dt_pozymiu_svarba$svarba <- as.numeric(
  dt_importance[dt_pozymiu_svarba$pozymis]
)

dt_pozymiu_svarba$svarba[
  is.na(dt_pozymiu_svarba$svarba)
] <- 0

# Apskaičiuojama santykinė kiekvieno požymio svarba
# procentais nuo bendros visų požymių svarbos
dt_pozymiu_svarba$svarba_proc <-
  dt_pozymiu_svarba$svarba /
  sum(dt_pozymiu_svarba$svarba) * 100

# Nustatoma, kurie požymiai realiai panaudoti
# pagrindiniams sprendimų medžio dalijimams
dt_naudoti_pozymiai <- unique(
  dt_final_modelis$frame$var[
    dt_final_modelis$frame$var != "<leaf>"
  ]
)

# Pažymima, ar požymis panaudotas galutiniame medyje
dt_pozymiu_svarba$naudotas_dalijimui <-
  dt_pozymiu_svarba$pozymis %in% dt_naudoti_pozymiai

# Požymiai surikiuojami pagal svarbą mažėjimo tvarka
dt_pozymiu_svarba <- dt_pozymiu_svarba %>%
  arrange(desc(svarba))

# Rezultatų išvedimas
cat("\n--- POŽYMIŲ SVARBOS ANALIZĖ ---\n")

print(dt_pozymiu_svarba, row.names = FALSE)

cat("\nBendras požymių skaičius:",
    nrow(dt_pozymiu_svarba), "\n")

cat("Požymių su teigiama svarba skaičius:",
    sum(dt_pozymiu_svarba$svarba > 0), "\n")

cat("Požymių, panaudotų dalijimui, skaičius:",
    length(dt_naudoti_pozymiai), "\n")

cat("Bendra santykinė svarba:",
    sum(dt_pozymiu_svarba$svarba_proc), "%\n")

# Rezultatų išsaugojimas CSV faile
write.csv(
  dt_pozymiu_svarba,
  "rezultatai/decision_tree/pozymiu_svarba.csv",
  row.names = FALSE
)
# 18.2. POŽYMIŲ SVARBOS VIZUALIZACIJA ----------------------

# Paruošiami duomenys vizualizacijai
dt_svarba_grafikui <- dt_pozymiu_svarba

# Požymiai surikiuojami pagal santykinę svarbą
dt_svarba_grafikui$pozymis <- factor(
  dt_svarba_grafikui$pozymis,
  levels = rev(dt_svarba_grafikui$pozymis)
)

# Pagrindiniam dalijimui naudojamas požymis
# išskiriamas mėlyna spalva, kiti – pilka
dt_svarba_grafikui$spalva <- ifelse(
  dt_svarba_grafikui$naudotas_dalijimui,
  "#2878B5",
  "#9CA3AF"
)

# Sudaromas požymių svarbos grafikas
g_pozymiu_svarba <- ggplot(
  dt_svarba_grafikui,
  aes(
    x = pozymis,
    y = svarba_proc,
    fill = spalva
  )
) +
  
  # Nubraižomi požymių svarbos stulpeliai
  geom_col(
    width = 0.7,
    show.legend = FALSE
  ) +
  
  # Prie kiekvieno požymio pateikiama svarba procentais
  geom_text(
    aes(label = sprintf("%.2f %%", svarba_proc)),
    hjust = -0.15,
    size = 3.5
  ) +
  
  # Naudojamos iš anksto nustatytos spalvos
  scale_fill_identity(guide = "none") +
  
  # Paliekama vietos procentinėms etiketėms
  scale_y_continuous(
    limits = c(0, 42),
    breaks = seq(0, 40, 10)
  ) +
  
  # Stulpeliai išdėstomi horizontaliai
  coord_flip() +
  
  labs(
    title = "Sprendimų medžio požymių svarba",
    subtitle = "19 požymių | 6 požymiai su teigiama svarba",
    x = "Požymis",
    y = "Santykinė svarba (%)",
    caption = "Mėlyna spalva – pagrindiniam dalijimui naudotas požymis"
  ) +
  
  theme_minimal(base_size = 12) +
  
  theme(
    plot.title = element_text(face = "bold"),
    panel.grid.major.y = element_blank(),
    legend.position = "none"
  )

# Grafiko atvaizdavimas
print(g_pozymiu_svarba)

# Grafiko išsaugojimas PNG formatu
ggsave(
  filename = "grafikai/decision_tree/pozymiu_svarba.png",
  plot = g_pozymiu_svarba,
  width = 10,
  height = 8,
  dpi = 300,
  bg = "white"
)
# 19. KLAIDINGAI KLASIFIKUOTŲ OBJEKTŲ ANALIZĖ -------------

# 19.1. Klaidingai klasifikuotų objektų atrinkimas

# Testavimo požymiai grąžinami į originalią skalę
# Naudojami mokymo imtyje nustatyti normavimo parametrai
dt_X_test_originalus <- sweep(
  sweep(
    dt_X_test,
    2,
    dt_final_grandine$sc_iqr,
    "*"
  ),
  2,
  dt_final_grandine$sc_med,
  "+"
)

# Sudaroma visų testavimo objektų prognozių lentelė
dt_test_prognozes <- data.frame(
  
  # Originalūs objektų identifikatoriai
  id = dt_test_duom$id,
  
  # Tikrosios ir prognozuotos klasės
  tikroji_klase = dt_y_test,
  prognozuota_klase = dt_pred_test,
  
  # Modelio prognozuotos klasių tikimybės
  prob_Ideal = 1 - dt_prob_test,
  prob_Premium = dt_prob_test,
  
  # Tikimybė, priskirta modelio prognozuotai klasei
  pasitikejimas = pmax(
    dt_prob_test,
    1 - dt_prob_test
  ),
  
  # Pažymima, ar objektas klasifikuotas teisingai
  teisinga = dt_y_test == dt_pred_test,
  
  # Pridedami visi 19 apdorotų požymių originalioje skalėje
  as.data.frame(dt_X_test_originalus)
)

# Apskaičiuojamas table požymio atstumas
# iki sprendimų medžio dalijimo ribos
dt_test_prognozes$atstumas_iki_ribos <- abs(
  dt_test_prognozes$table - dt_split_originalus
)

# Atrenkami tik klaidingai klasifikuoti objektai
dt_klaidingi <- dt_test_prognozes %>%
  filter(!teisinga) %>%
  mutate(
    klaidos_tipas = paste(
      tikroji_klase,
      prognozuota_klase,
      sep = " -> "
    )
  )

# Atrenkami teisingai klasifikuoti objektai
dt_teisingi <- dt_test_prognozes %>%
  filter(teisinga)

# Patikrinama, ar objektų skaičiai sutampa
# su anksčiau sudaryta klaidų matrica
stopifnot(
  nrow(dt_test_prognozes) == 800,
  nrow(dt_klaidingi) == dt_FP + dt_FN,
  nrow(dt_teisingi) == dt_TP + dt_TN
)

# Rezultatų išvedimas
cat("\n--- KLAIDINGAI KLASIFIKUOTŲ OBJEKTŲ ANALIZĖ ---\n")

cat("Visų testavimo objektų skaičius:",
    nrow(dt_test_prognozes), "\n")

cat("Teisingai klasifikuotų objektų skaičius:",
    nrow(dt_teisingi), "\n")

cat("Klaidingai klasifikuotų objektų skaičius:",
    nrow(dt_klaidingi), "\n")

cat("\nKlaidų tipų pasiskirstymas:\n")
print(table(dt_klaidingi$klaidos_tipas))

# Išvedami pirmieji 10 klaidingai klasifikuotų objektų
cat("\n--- PIRMIEJI 10 KLAIDINGŲ OBJEKTŲ ---\n")

print(
  as.data.frame(
    dt_klaidingi %>%
      select(
        id,
        tikroji_klase,
        prognozuota_klase,
        table,
        prob_Ideal,
        prob_Premium,
        atstumas_iki_ribos
      ) %>%
      head(10)
  )
)

# Išsaugomos visų testavimo objektų prognozės
write.csv(
  dt_test_prognozes,
  "rezultatai/decision_tree/testavimo_prognozes.csv",
  row.names = FALSE
)

# Išsaugomi visi klaidingai klasifikuoti objektai
# kartu su jų požymių reikšmėmis
write.csv(
  dt_klaidingi,
  "rezultatai/decision_tree/klaidingi_objektai.csv",
  row.names = FALSE
)
# 19.2. TEISINGŲ IR KLAIDINGŲ OBJEKTŲ PALYGINIMAS ----------

# Sukuriama rezultatų grupė pagal klasifikavimo teisingumą
dt_test_prognozes$rezultatas <- ifelse(
  dt_test_prognozes$teisinga,
  "Teisingai",
  "Klaidingai"
)

# Apskaičiuojama visų 19 požymių aprašomoji statistika
# Atskirai kiekvienai tikrajai klasei ir prognozės rezultatui
dt_pozymiu_palyginimas <- bind_rows(
  lapply(pozymiai, function(p) {
    
    dt_test_prognozes %>%
      group_by(tikroji_klase, rezultatas) %>%
      summarise(
        
        # Objektų skaičius grupėje
        n = n(),
        
        # Tipinė požymio reikšmė
        mediana = median(.data[[p]]),
        
        # Požymio reikšmių sklaida
        IQR = IQR(.data[[p]]),
        
        # Mažiausia ir didžiausia požymio reikšmė
        minimumas = min(.data[[p]]),
        maksimumas = max(.data[[p]]),
        
        .groups = "drop"
      ) %>%
      mutate(pozymis = p, .before = 1)
  })
)

# Išvedama pagrindinio dalijimo požymio statistika
cat("\n--- TABLE POŽYMIO PALYGINIMAS ---\n")

print(
  as.data.frame(
    dt_pozymiu_palyginimas %>%
      filter(pozymis == "table")
  ),
  row.names = FALSE
)

# Išvedama šešių požymių, kuriems modelis
# priskyrė teigiamą svarbą, statistika
cat("\n--- SVARBIAUSIŲ POŽYMIŲ PALYGINIMAS ---\n")

print(
  as.data.frame(
    dt_pozymiu_palyginimas %>%
      filter(
        pozymis %in%
          dt_pozymiu_svarba$pozymis[
            dt_pozymiu_svarba$svarba > 0
          ]
      )
  ),
  row.names = FALSE
)

# Visų 19 požymių statistikos išsaugojimas
write.csv(
  dt_pozymiu_palyginimas,
  "rezultatai/decision_tree/klaidu_pozymiu_palyginimas.csv",
  row.names = FALSE
)
# 19.3. TABLE POŽYMIO PASISKIRSTYMO VIZUALIZACIJA ----------

# 19.3.1. Klasių persidengimo histograma

# Sudaroma table požymio pasiskirstymo histograma
# pagal tikrąsias testavimo objektų klases
g_table_pasiskirstymas <- ggplot(
  dt_test_prognozes,
  aes(x = table, fill = tikroji_klase)
) +
  
  # Histogramų stulpeliai persidengia,
  # kad būtų matomas klasių reikšmių persidengimas
  geom_histogram(
    binwidth = 0.5,
    boundary = 0.25,
    position = "identity",
    alpha = 0.55,
    color = "white"
  ) +
  
  # Pažymima sprendimų medžio klasifikavimo riba
  geom_vline(
    xintercept = dt_split_originalus,
    color = "#D64545",
    linetype = "dashed",
    linewidth = 1.2
  ) +
  
  # Viršuje pateikiama dalijimo ribos reikšmė
  annotate(
    "text",
    x = dt_split_originalus + 0.15,
    y = Inf,
    label = sprintf(
      "Riba = %.2f %%",
      dt_split_originalus
    ),
    color = "#D64545",
    hjust = 0,
    vjust = 1.5,
    size = 4
  ) +
  
  # Kiekvienai klasei priskiriama atskira spalva
  # Legenda išjungiama dėl ankstesnės grafikos klaidos
  scale_fill_manual(
    values = c(
      "Ideal" = "#2878B5",
      "Premium" = "#E69F00"
    ),
    guide = "none"
  ) +
  
  scale_x_continuous(
    breaks = seq(52, 62, 1)
  ) +
  
  labs(
    title = "Ideal ir Premium klasių persidengimas",
    subtitle = "Testavimo imtis: 800 objektų",
    x = "Table (%)",
    y = "Objektų skaičius",
    caption = paste(
      "Mėlyna – Ideal | Oranžinė – Premium",
      "Raudona linija – dalijimo riba",
      sep = "\n"
    )
  ) +
  
  theme_minimal(base_size = 12) +
  
  theme(
    plot.title = element_text(face = "bold"),
    legend.position = "none"
  )

# Grafiko atvaizdavimas
print(g_table_pasiskirstymas)

# Grafiko išsaugojimas
ggsave(
  filename = "grafikai/decision_tree/table_pasiskirstymas.png",
  plot = g_table_pasiskirstymas,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)
# 19.3.2. TEISINGŲ IR KLAIDINGŲ OBJEKTŲ BOXPLOTAI ---------

# Paruošiami duomenys grafikui
dt_klaidu_boxplot <- dt_test_prognozes %>%
  mutate(
    
    # Sudaromos keturios objektų grupės
    grupe = paste(tikroji_klase, rezultatas, sep = "\n"),
    
    # Nustatoma grupių atvaizdavimo tvarka
    grupe = factor(
      grupe,
      levels = c(
        "Ideal\nTeisingai",
        "Ideal\nKlaidingai",
        "Premium\nTeisingai",
        "Premium\nKlaidingai"
      )
    )
  )

# Sudaromas table požymio boxplotų grafikas
g_klaidu_boxplot <- ggplot(
  dt_klaidu_boxplot,
  aes(
    x = grupe,
    y = table,
    fill = tikroji_klase
  )
) +
  
  # Nubraižomos kiekvienos grupės dėžutės
  geom_boxplot(
    width = 0.5,
    alpha = 0.65,
    outlier.shape = NA,
    show.legend = FALSE
  ) +
  
  # Pažymimi atskiri testavimo objektai
  # Fiksuota sėkla užtikrina taškų išdėstymo atkuriamumą
  geom_point(
    position = position_jitter(
      width = 0.12,
      height = 0,
      seed = SEED
    ),
    size = 1.5,
    alpha = 0.3,
    color = "gray30"
  ) +
  
  # Pažymimi kiekvienos grupės vidurkiai
  stat_summary(
    fun = mean,
    geom = "point",
    shape = 23,
    size = 4,
    fill = "white"
  ) +
  
  # Pažymima sprendimų medžio dalijimo riba
  geom_hline(
    yintercept = dt_split_originalus,
    color = "#D64545",
    linetype = "dashed",
    linewidth = 1
  ) +
  
  # Pateikiama dalijimo ribos reikšmė
  annotate(
    "text",
    x = 4.45,
    y = dt_split_originalus + 0.15,
    label = sprintf(
      "Riba = %.2f %%",
      dt_split_originalus
    ),
    hjust = 1,
    color = "#D64545",
    size = 3.8
  ) +
  
  # Klasėms priskiriamos skirtingos spalvos
  scale_fill_manual(
    values = c(
      "Ideal" = "#2878B5",
      "Premium" = "#E69F00"
    ),
    guide = "none"
  ) +
  
  scale_y_continuous(
    breaks = seq(52, 62, 1)
  ) +
  
  labs(
    title = "Teisingai ir klaidingai klasifikuotų objektų palyginimas",
    subtitle = "Table požymio reikšmių pasiskirstymas",
    x = "Objektų grupė",
    y = "Table (%)",
    caption = paste(
      "Raudona linija – dalijimo riba",
      "Baltas rombas – vidurkis",
      sep = " | "
    )
  ) +
  
  theme_minimal(base_size = 12) +
  
  theme(
    plot.title = element_text(face = "bold"),
    legend.position = "none"
  )

# Grafiko atvaizdavimas
print(g_klaidu_boxplot)

# Grafiko išsaugojimas PNG formatu
ggsave(
  filename = "grafikai/decision_tree/klaidu_boxplot.png",
  plot = g_klaidu_boxplot,
  width = 11,
  height = 6,
  dpi = 300,
  bg = "white"
)
# 19.4. ATSTUMO IKI DALIJIMO RIBOS ANALIZĖ -----------------

# 19.4.1. Atstumų statistikos skaičiavimas

# Palyginami teisingai ir klaidingai klasifikuotų
# objektų atstumai iki dalijimo ribos
dt_atstumu_statistika <- dt_test_prognozes %>%
  group_by(tikroji_klase, rezultatas) %>%
  summarise(
    
    # Objektų skaičius grupėje
    n = n(),
    
    # Vidutinis atstumas iki ribos
    vidurkis = mean(atstumas_iki_ribos),
    
    # Tipinis atstumas iki ribos
    mediana = median(atstumas_iki_ribos),
    
    # Atstumų sklaida
    SD = sd(atstumas_iki_ribos),
    IQR = IQR(atstumas_iki_ribos),
    
    # Mažiausias ir didžiausias atstumas
    minimumas = min(atstumas_iki_ribos),
    maksimumas = max(atstumas_iki_ribos),
    
    .groups = "drop"
  )

# Atstumų statistikos išvedimas
cat("\n--- ATSTUMŲ IKI DALIJIMO RIBOS STATISTIKA ---\n")

print(
  as.data.frame(dt_atstumu_statistika),
  row.names = FALSE
)

# Klaidingi objektai suskirstomi pagal atstumą
# iki klasifikavimo ribos
dt_klaidu_atstumai <- dt_klaidingi %>%
  mutate(
    atstumo_grupe = cut(
      atstumas_iki_ribos,
      breaks = c(0, 0.5, 1, 2, 3, Inf),
      labels = c(
        "Iki 0.5",
        "0.5–1",
        "1–2",
        "2–3",
        "Daugiau nei 3"
      ),
      include.lowest = TRUE
    )
  )

# Suskaičiuojamos klaidos kiekviename atstumo intervale
dt_atstumu_grupes <- dt_klaidu_atstumai %>%
  group_by(atstumo_grupe, .drop = FALSE) %>%
  summarise(
    klaidu_n = n(),
    .groups = "drop"
  ) %>%
  mutate(
    klaidu_proc = klaidu_n / nrow(dt_klaidingi) * 100
  )

cat("\n--- KLAIDŲ PASISKIRSTYMAS PAGAL ATSTUMĄ ---\n")

print(dt_atstumu_grupes)

# Apskaičiuojama klaidų dalis iki 1 procentinio
# punkto atstumu nuo klasifikavimo ribos
dt_klaidos_arti_ribos <- sum(
  dt_klaidingi$atstumas_iki_ribos <= 1
)

cat("\nKlaidų skaičius iki 1 proc. punkto nuo ribos:",
    dt_klaidos_arti_ribos, "\n")

cat("Šių klaidų dalis:",
    round(
      dt_klaidos_arti_ribos / nrow(dt_klaidingi) * 100,
      2
    ), "%\n")

# Rezultatų išsaugojimas CSV failuose
write.csv(
  dt_atstumu_statistika,
  "rezultatai/decision_tree/atstumu_statistika.csv",
  row.names = FALSE
)

write.csv(
  dt_atstumu_grupes,
  "rezultatai/decision_tree/klaidu_atstumai.csv",
  row.names = FALSE
)
# 19.4.2. KLAIDŲ ATSTUMŲ VIZUALIZACIJA --------------------

# Sudaromas klaidų pasiskirstymo pagal atstumą grafikas
g_klaidu_atstumai <- ggplot(
  dt_atstumu_grupes,
  aes(x = atstumo_grupe, y = klaidu_n)
) +
  
  # Nubraižomi klaidų skaičiaus stulpeliai
  geom_col(
    fill = "#2878B5",
    width = 0.65
  ) +
  
  # Virš stulpelių pateikiamas klaidų skaičius
  # ir procentinė dalis nuo visų 64 klaidų
  geom_text(
    aes(
      label = sprintf(
        "%d\n(%.2f %%)",
        klaidu_n,
        klaidu_proc
      )
    ),
    vjust = -0.3,
    size = 4,
    fontface = "bold"
  ) +
  
  # Paliekama papildomos vietos etiketėms
  scale_y_continuous(
    breaks = seq(0, 25, 5),
    expand = expansion(mult = c(0, 0.2))
  ) +
  
  labs(
    title = "Klaidų pasiskirstymas pagal atstumą iki ribos",
    subtitle = sprintf(
      "%d klaidingi objektai | Dalijimo riba: %.2f %%",
      nrow(dt_klaidingi),
      dt_split_originalus
    ),
    x = "Atstumas iki ribos (procentiniais punktais)",
    y = "Klaidingų objektų skaičius",
    caption = "Atstumai apskaičiuoti pagal table požymį"
  ) +
  
  theme_minimal(base_size = 12) +
  
  theme(
    plot.title = element_text(face = "bold"),
    panel.grid.major.x = element_blank(),
    legend.position = "none"
  )

# Grafiko atvaizdavimas
print(g_klaidu_atstumai)

# Grafiko išsaugojimas PNG formatu
ggsave(
  filename = "grafikai/decision_tree/klaidu_atstumai.png",
  plot = g_klaidu_atstumai,
  width = 10,
  height = 6,
  dpi = 300,
  bg = "white"
)
# 19.5. PENKIŲ KLAIDINGAI KLASIFIKUOTŲ OBJEKTŲ ANALIZĖ ----

# 19.5.1. Penkių reprezentatyvių klaidų pavyzdžių atrinkimas

# Klaidingai klasifikuoti Ideal objektai
dt_klaidos_ideal <- dt_klaidingi %>%
  filter(tikroji_klase == "Ideal") %>%
  arrange(atstumas_iki_ribos, id)

# Klaidingai klasifikuoti Premium objektai
dt_klaidos_premium <- dt_klaidingi %>%
  filter(tikroji_klase == "Premium") %>%
  arrange(atstumas_iki_ribos, id)

# 1 pavyzdys – Ideal objektas arčiausiai dalijimo ribos
dt_pvz1 <- dt_klaidos_ideal %>%
  slice_head(n = 1)

# 2 pavyzdys – Ideal objektas toliausiai nuo ribos
dt_pvz2 <- dt_klaidos_ideal %>%
  slice_tail(n = 1)

# 3 pavyzdys – Premium objektas arčiausiai ribos
dt_pvz3 <- dt_klaidos_premium %>%
  slice_head(n = 1)

# 4 pavyzdys – Premium objektas toliausiai nuo ribos
dt_pvz4 <- dt_klaidos_premium %>%
  slice_tail(n = 1)

# Apskaičiuojama Premium klasės klaidingų objektų
# atstumo iki dalijimo ribos mediana
dt_premium_atstumo_mediana <- median(
  dt_klaidos_premium$atstumas_iki_ribos
)

# 5 pavyzdys – Premium objektas, kurio atstumas
# artimiausias klaidingų Premium objektų medianai
# Anksčiau atrinkti objektai neįtraukiami
dt_pvz5 <- dt_klaidos_premium %>%
  filter(!id %in% c(dt_pvz3$id, dt_pvz4$id)) %>%
  arrange(
    abs(atstumas_iki_ribos - dt_premium_atstumo_mediana),
    id
  ) %>%
  slice_head(n = 1)

# Sujungiami visi penki atrinkti objektai
dt_penki_pavyzdziai <- bind_rows(
  dt_pvz1,
  dt_pvz2,
  dt_pvz3,
  dt_pvz4,
  dt_pvz5
)

# Pridedami pavyzdžių numeriai
dt_penki_pavyzdziai$pavyzdys <- 1:5

# Patikrinama, ar atrinkti penki skirtingi objektai
stopifnot(
  nrow(dt_penki_pavyzdziai) == 5,
  length(unique(dt_penki_pavyzdziai$id)) == 5
)

# Išvedama pagrindinė informacija apie klaidas
cat("\n--- PENKI KLAIDŲ PAVYZDŽIAI ---\n")

print(
  as.data.frame(
    dt_penki_pavyzdziai %>%
      select(
        pavyzdys,
        id,
        tikroji_klase,
        prognozuota_klase,
        prob_Ideal,
        prob_Premium,
        table,
        atstumas_iki_ribos
      )
  ),
  row.names = FALSE
)

# Išvedamos bazinių požymių reikšmės
cat("\n--- PENKIŲ OBJEKTŲ BAZINIAI POŽYMIAI ---\n")

print(
  as.data.frame(
    dt_penki_pavyzdziai %>%
      select(
        pavyzdys,
        id,
        carat,
        depth,
        table,
        price,
        x,
        y,
        z
      )
  ),
  row.names = FALSE
)

# Išvedami svarbiausi išvestiniai požymiai
cat("\n--- SVARBIAUSI IŠVESTINIAI POŽYMIAI ---\n")

print(
  as.data.frame(
    dt_penki_pavyzdziai %>%
      select(
        pavyzdys,
        id,
        table_depth_ratio,
        carat_per_volume,
        length_width_ratio,
        depth_ratio,
        dimension_cv
      )
  ),
  row.names = FALSE
)

# Išsaugomi penki klaidų pavyzdžiai
# kartu su visais 19 požymių
write.csv(
  dt_penki_pavyzdziai,
  "rezultatai/decision_tree/penki_klaidu_pavyzdziai.csv",
  row.names = FALSE
)
# 19.5.3. PAPILDOMAS ID 3576 OBJEKTO TYRIMAS ----------------

# Atrenkamas objektas prieš galutinį imties apdorojimą
dt_3576_pries <- dt_test_duom %>%
  filter(id == 3576)

# Atrenkamas objektas po duomenų apdorojimo
dt_3576_po <- dt_test_prognozes %>%
  filter(id == 3576)

# Palyginamos visų 19 požymių reikšmės
dt_3576_palyginimas <- data.frame(
  pozymis = pozymiai,
  pries = as.numeric(
    unlist(dt_3576_pries[, pozymiai])
  ),
  po = as.numeric(
    unlist(dt_3576_po[, pozymiai])
  )
)

# Nustatoma, kurie požymiai pasikeitė
# NA atvejai pažymimi atskirai
dt_3576_palyginimas$pasikeite <- ifelse(
  is.na(dt_3576_palyginimas$pries),
  TRUE,
  abs(
    dt_3576_palyginimas$pries -
      dt_3576_palyginimas$po
  ) > 1e-8
)

cat("\n--- ID 3576 POŽYMIŲ PATIKRINIMAS ---\n")

print(dt_3576_palyginimas, row.names = FALSE)

cat("\nTrūkstamų reikšmių prieš apdorojimą:",
    sum(is.na(dt_3576_palyginimas$pries)), "\n")

cat("Pasikeitusių požymių skaičius:",
    sum(dt_3576_palyginimas$pasikeite), "\n")
# 19.5.4. ID 3576 PATIKRINIMAS ORIGINALIOJE DUOMENŲ AIBĖJE

# Įkeliama originali diamonds duomenų aibė
dt_originalus <- as.data.frame(ggplot2::diamonds)

# Ieškoma objekto pagal visus septynis bazinius požymius
# Klasės žymė paieškai sąmoningai nenaudojama
dt_3576_originalus <- dt_originalus %>%
  filter(
    near(carat, dt_3576_pries$carat),
    near(depth, dt_3576_pries$depth),
    near(table, dt_3576_pries$table),
    near(price, dt_3576_pries$price),
    near(x, dt_3576_pries$x),
    near(y, dt_3576_pries$y),
    near(z, dt_3576_pries$z)
  )

# Išvedami originalioje duomenų aibėje rasti objektai
cat("\n--- ID 3576 ORIGINALIOJE DUOMENŲ AIBĖJE ---\n")

print(dt_3576_originalus)

cat("\nSutampančių objektų skaičius:",
    nrow(dt_3576_originalus), "\n")

# Patikrinamos rastų objektų tikrosios klasės
cat("\nOriginalios klasių žymės:\n")
print(table(dt_3576_originalus$cut))

# Išvedama mūsų duomenų aibėje nurodyta klasė
cat("\nMūsų duomenų aibės klasė:",
    as.character(dt_3576_pries$class), "\n")
# 19.5.5. ID 3576 EKSTREMALIŲ IŠSKIRČIŲ PATIKRINIMAS -----

# Paimami mokymo imties požymiai prieš trūkstamų
# reikšmių užpildymą ir normavimą
dt_3576_train_raw <- as.matrix(
  isvestiniai(mokymas)[, pozymiai]
)

# Apskaičiuojamas pirmasis kvartilis
dt_3576_Q1 <- apply(
  dt_3576_train_raw,
  2,
  quantile,
  probs = 0.25,
  na.rm = TRUE
)

# Apskaičiuojamas trečiasis kvartilis
dt_3576_Q3 <- apply(
  dt_3576_train_raw,
  2,
  quantile,
  probs = 0.75,
  na.rm = TRUE
)

# Apskaičiuojamas tarpkvartilinis plotis
dt_3576_IQR <- dt_3576_Q3 - dt_3576_Q1

# Nustatomos ekstremalių išskirčių ribos
dt_3576_apatine <- dt_3576_Q1 - 3 * dt_3576_IQR
dt_3576_virsutine <- dt_3576_Q3 + 3 * dt_3576_IQR

# Sudaroma objekto požymių ir išskirčių ribų lentelė
dt_3576_isskirtys <- data.frame(
  pozymis = pozymiai,
  reiksme = as.numeric(
    unlist(dt_3576_pries[, pozymiai])
  ),
  Q1 = unname(dt_3576_Q1),
  Q3 = unname(dt_3576_Q3),
  IQR = unname(dt_3576_IQR),
  apatine_riba = unname(dt_3576_apatine),
  virsutine_riba = unname(dt_3576_virsutine)
)

# Patikrinama, ar požymio reikšmė nepatenka
# už ekstremalių išskirčių ribų
dt_3576_isskirtys$ekstremali_isskirtis <-
  dt_3576_isskirtys$reiksme <
  dt_3576_isskirtys$apatine_riba |
  dt_3576_isskirtys$reiksme >
  dt_3576_isskirtys$virsutine_riba

# Rezultatų išvedimas
cat("\n--- ID 3576 EKSTREMALIŲ IŠSKIRČIŲ ANALIZĖ ---\n")

print(dt_3576_isskirtys, row.names = FALSE)

cat("\nEkstremalių požymių skaičius:",
    sum(dt_3576_isskirtys$ekstremali_isskirtis), "\n")

# Atskirai išvedamas pagrindinis dalijimo požymis
cat("\n--- TABLE POŽYMIO IŠSKIRTIES PATIKRINIMAS ---\n")

print(
  dt_3576_isskirtys %>%
    filter(pozymis == "table"),
  row.names = FALSE
)

# Rezultatų išsaugojimas
write.csv(
  dt_3576_isskirtys,
  "rezultatai/decision_tree/ID3576_isskirtys.csv",
  row.names = FALSE
)
# 19.5.6. PANAŠIŲ OBJEKTŲ PAIEŠKA MOKYMO IMTYJE -----------

# Mokymo požymiai grąžinami į originalią skalę
dt_train_originalus <- sweep(
  sweep(
    dt_X_train,
    2,
    dt_final_grandine$sc_iqr,
    "*"
  ),
  2,
  dt_final_grandine$sc_med,
  "+"
)

# Sudaroma galutinės mokymo imties duomenų lentelė
dt_train_analizei <- data.frame(
  id = mokymas$id[dt_final_grandine$keep],
  klase = dt_y_train,
  as.data.frame(dt_train_originalus)
)

# Atrenkami objektai, kurių table reikšmė
# sutampa su ID 3576 objekto reikšme
dt_3576_panasiu_table <- dt_train_analizei %>%
  filter(near(table, dt_3576_pries$table))

# Išvedamas klasių pasiskirstymas
cat("\n--- MOKYMO OBJEKTAI, KURIŲ TABLE = 54 ---\n")

print(table(dt_3576_panasiu_table$klase))

# Apskaičiuojamos klasių proporcijos procentais
cat("\nKlasių proporcijos (%):\n")

print(
  round(
    prop.table(table(dt_3576_panasiu_table$klase)) * 100,
    2
  )
)

# Atrenkami Premium objektai su tokia pačia table reikšme
dt_3576_panasiu_premium <- dt_3576_panasiu_table %>%
  filter(klase == "Premium")

# Išvedami panašių Premium objektų baziniai požymiai
cat("\n--- PREMIUM OBJEKTAI, KURIŲ TABLE = 54 ---\n")

print(
  dt_3576_panasiu_premium %>%
    select(id, klase, carat, depth, table, price, x, y, z)
)

# Rezultatų išsaugojimas
write.csv(
  dt_3576_panasiu_table,
  "rezultatai/decision_tree/ID3576_panasus_objektai.csv",
  row.names = FALSE
)

# 20. TYRIMO ATKURIAMUMAS ---------------------------------

# 20.1. R APLINKOS IR BIBLIOTEKŲ VERSIJOS ----------------

# Išvedama informacija apie R aplinką
cat("\n--- R APLINKOS INFORMACIJA ---\n")

print(sessionInfo())

# Išsaugoma visa R sesijos informacija:
# R versija, operacinė sistema, bibliotekos ir jų versijos
capture.output(
  sessionInfo(),
  file = "rezultatai/decision_tree/sessionInfo.txt"
)

# Nurodomos pagrindinės individualiame
# sprendimų medžio tyrime naudojamos bibliotekos
dt_bibliotekos <- c(
  "rpart",
  "dplyr",
  "ggplot2",
  "pROC"
)

# Sudaroma bibliotekų versijų lentelė
dt_biblioteku_versijos <- data.frame(
  biblioteka = dt_bibliotekos,
  versija = sapply(
    dt_bibliotekos,
    function(p) {
      as.character(packageVersion(p))
    }
  ),
  row.names = NULL
)

# Išvedamos bibliotekų versijos
cat("\n--- NAUDOJAMŲ BIBLIOTEKŲ VERSIJOS ---\n")

print(
  dt_biblioteku_versijos,
  row.names = FALSE
)

# Išsaugomos bibliotekų versijos
write.csv(
  dt_biblioteku_versijos,
  "rezultatai/decision_tree/biblioteku_versijos.csv",
  row.names = FALSE
)

# Išvedama R versija
cat("\nR versija:", R.version.string, "\n")

# Išvedama naudojama atsitiktinė sėkla
cat("Atsitiktinė sėkla:", SEED, "\n")
# 20.2. DUOMENŲ SKAIDYMO INDEKSŲ IŠSAUGOJIMAS ------------

# 20.2.1. Mokymo ir testavimo imčių indeksai

# Sudaroma visų objektų skaidymo lentelė
dt_imciu_indeksai <- data.frame(
  indeksas = seq_len(nrow(duom)),
  id = duom$id,
  klase = duom$class,
  imtis = NA_character_
)

# Pažymimi mokymo objektai
dt_imciu_indeksai$imtis[train_idx] <- "Mokymo"

# Pažymimi testavimo objektai
dt_imciu_indeksai$imtis[test_idx] <- "Testavimo"

# Patikrinama, ar mokymo ir testavimo imtys
# neturi bendrų objektų
stopifnot(
  length(intersect(train_idx, test_idx)) == 0,
  length(train_idx) + length(test_idx) == nrow(duom),
  !anyNA(dt_imciu_indeksai$imtis)
)

# Išvedami imčių dydžiai
cat("\n--- MOKYMO IR TESTAVIMO IMTYS ---\n")

print(table(dt_imciu_indeksai$imtis))

# Patikrinamas klasių pasiskirstymas imtyse
cat("\n--- KLASIŲ PASISKIRSTYMAS IMTYSE ---\n")

print(
  table(
    dt_imciu_indeksai$imtis,
    dt_imciu_indeksai$klase
  )
)

# Patikrinamas imčių persidengimas
cat("\nBendrų mokymo ir testavimo objektų skaičius:",
    length(intersect(train_idx, test_idx)), "\n")

# Išsaugomi visų objektų skaidymo indeksai
write.csv(
  dt_imciu_indeksai,
  "rezultatai/decision_tree/imciu_indeksai.csv",
  row.names = FALSE
)

# Išsaugomi mokymo ir testavimo indeksai RDS formatu
saveRDS(
  list(
    seed = SEED,
    train_idx = train_idx,
    test_idx = test_idx
  ),
  "rezultatai/decision_tree/imciu_indeksai.rds"
)
# 20.2.2. KRYŽMINIO VALIDAVIMO INDEKSŲ IŠSAUGOJIMAS -------

# Patikrinama originalaus CV vektoriaus struktūra
stopifnot(
  length(fold_m) == nrow(mokymas),
  length(unique(fold_m)) == K_CV,
  all(fold_m %in% seq_len(K_CV))
)

# Sudaroma visų penkių CV dalių indeksų lentelė
dt_cv_indeksai <- bind_rows(
  lapply(seq_len(K_CV), function(i) {
    
    # Validavimo objektų indeksai mokymo imtyje
    val_idx <- which(fold_m == i)
    
    # Mokymo objektų indeksai
    tr_idx <- which(fold_m != i)
    
    # Sudaroma konkrečios CV iteracijos lentelė
    data.frame(
      fold = i,
      indeksas_mokymo_imtyje = c(tr_idx, val_idx),
      indeksas_duomenu_aibeje = train_idx[c(tr_idx, val_idx)],
      id = mokymas$id[c(tr_idx, val_idx)],
      klase = mokymas$class[c(tr_idx, val_idx)],
      paskirtis = c(
        rep("Mokymo", length(tr_idx)),
        rep("Validavimo", length(val_idx))
      )
    )
  })
)

# Patikrinami kiekvienos CV iteracijos imčių dydžiai
cat("\n--- CV IMČIŲ DYDŽIAI ---\n")

print(
  table(
    dt_cv_indeksai$fold,
    dt_cv_indeksai$paskirtis
  )
)

# Atrenkami validavimo objektai
dt_cv_val_indeksai <- dt_cv_indeksai %>%
  filter(paskirtis == "Validavimo")

# Patikrinamas klasių pasiskirstymas
# kiekvienoje validavimo imtyje
cat("\n--- VALIDAVIMO IMČIŲ KLASIŲ PASISKIRSTYMAS ---\n")

print(
  table(
    dt_cv_val_indeksai$fold,
    dt_cv_val_indeksai$klase
  )
)

# Patikrinama, kiek kartų kiekvienas objektas
# buvo naudojamas validavimui
cat("\n--- OBJEKTŲ NAUDOJIMO VALIDAVIMUI DAŽNIS ---\n")

print(
  table(table(dt_cv_val_indeksai$id))
)

# Patikrinama, ar testavimo objektai
# nepateko į kryžminio validavimo imtis
dt_cv_test_persidengimas <- length(
  intersect(
    dt_cv_indeksai$indeksas_duomenu_aibeje,
    test_idx
  )
)

cat("\nTestavimo objektų skaičius CV imtyse:",
    dt_cv_test_persidengimas, "\n")

# Atliekami papildomi korektiškumo patikrinimai
stopifnot(
  nrow(dt_cv_indeksai) == nrow(mokymas) * K_CV,
  nrow(dt_cv_val_indeksai) == nrow(mokymas),
  length(unique(dt_cv_val_indeksai$id)) == nrow(mokymas),
  all(table(dt_cv_val_indeksai$id) == 1),
  all(table(dt_cv_val_indeksai$fold,
            dt_cv_val_indeksai$klase) == 320),
  dt_cv_test_persidengimas == 0
)

# Išsaugoma išsami CV indeksų lentelė
write.csv(
  dt_cv_indeksai,
  "rezultatai/decision_tree/cv_indeksai.csv",
  row.names = FALSE
)

# Išsaugomi originalūs CV indeksai RDS formatu
saveRDS(
  list(
    seed = SEED,
    K_CV = K_CV,
    train_idx = train_idx,
    fold_m = fold_m
  ),
  "rezultatai/decision_tree/cv_indeksai.rds"
)

# Išvedamas bendras išsaugotų įrašų skaičius
cat("\nIšsaugotų CV įrašų skaičius:",
    nrow(dt_cv_indeksai), "\n")

cat("Visi CV indeksų patikrinimai sėkmingi.\n")
# 20.3. EKSPERIMENTŲ KONFIGŪRACIJOS IŠSAUGOJIMAS -----------

# Sudaroma pagrindinių tyrimo nustatymų lentelė
dt_konfiguracija <- data.frame(
  parametras = c(
    "Algoritmas",
    "Atsitiktine_sekla",
    "Duomenu_objektu_skaicius",
    "Pozymiu_skaicius",
    "Klasiu_skaicius",
    "Teigiama_klase",
    "Mokymo_imties_dalis",
    "Testavimo_imties_dalis",
    "Pradine_mokymo_imtis",
    "Galutine_mokymo_imtis",
    "Pasalintos_mokymo_isskirtys",
    "Testavimo_imtis",
    "CV_daliu_skaicius",
    "CV_stratifikacija",
    "Pagrindine_metrika",
    "Trukstamu_reiksmiu_pildymas",
    "Ekstremaliu_isskirciu_kriterijus",
    "Normavimo_metodas",
    "Klasiu_balansavimas",
    "Hiperparametru_kombinacijos",
    "CV_modeliu_mokymu_skaicius",
    "Dalijimo_kriterijus",
    "Vidinis_rpart_CV",
    "Klasifikavimo_tikimybes_slenkstis",
    "Geriausias_cp",
    "Geriausias_maxdepth",
    "Geriausias_minsplit",
    "Geriausias_minbucket",
    "Galutinis_medzio_gylis",
    "Galutinis_lapu_skaicius",
    "Galutinis_mazgu_skaicius",
    "Dalijimo_pozymis",
    "Dalijimo_riba_originalioje_skaleje"
  ),
  
  reiksme = as.character(c(
    "Decision Tree (rpart)",
    SEED,
    nrow(duom),
    length(pozymiai),
    length(KLASES),
    "Premium",
    1 - TEST_DALIS,
    TEST_DALIS,
    nrow(mokymas),
    nrow(dt_X_train),
    nrow(mokymas) - nrow(dt_X_train),
    nrow(dt_X_test),
    K_CV,
    "Taip",
    "Macro-F1",
    "Mokymo imties medianos",
    "3 x IQR",
    "Mediana ir IQR",
    "Netaikytas",
    nrow(dt_grid),
    nrow(dt_grid) * K_CV,
    "Gini",
    0,
    0.5,
    dt_geriausias$cp,
    dt_geriausias$maxdepth,
    dt_geriausias$minsplit,
    dt_geriausias$minbucket,
    dt_final_gylis,
    dt_final_lapai,
    dt_final_mazgai,
    dt_split_pozymis,
    dt_split_originalus
  ))
)

# Išvedama eksperimentų konfigūracija
cat("\n--- EKSPERIMENTŲ KONFIGŪRACIJA ---\n")

print(
  dt_konfiguracija,
  row.names = FALSE
)

# Išsaugoma konfigūracija CSV formatu
write.csv(
  dt_konfiguracija,
  "rezultatai/decision_tree/eksperimentu_konfiguracija.csv",
  row.names = FALSE
)

# Išsaugomas visas naudotas hiperparametrų tinklelis
write.csv(
  dt_grid,
  "rezultatai/decision_tree/hiperparametru_tinklelis.csv",
  row.names = FALSE
)

# Išsaugomas naudotų požymių sąrašas
write.csv(
  data.frame(
    numeris = seq_along(pozymiai),
    pozymis = pozymiai
  ),
  "rezultatai/decision_tree/naudoti_pozymiai.csv",
  row.names = FALSE
)

# Išsaugoma struktūrizuota tyrimo konfigūracija
saveRDS(
  list(
    seed = SEED,
    RNG_kind = RNGkind(),
    K_CV = K_CV,
    test_dalis = TEST_DALIS,
    klases = KLASES,
    pozymiai = pozymiai,
    train_idx = train_idx,
    test_idx = test_idx,
    fold_m = fold_m,
    hiperparametru_tinklelis = dt_grid,
    geriausi_hiperparametrai = dt_geriausias,
    galutinio_mokymo_keep = dt_final_grandine$keep,
    konfiguracija = dt_konfiguracija,
    bibliotekos = dt_biblioteku_versijos
  ),
  "rezultatai/decision_tree/tyrimo_konfiguracija.rds"
)

cat("\nEksperimentų konfigūracija išsaugota.\n")