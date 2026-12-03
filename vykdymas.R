# 4 DARBAS. KLASIFIKAVIMAS (Ideal vs Premium), A02 aibe
#
# Etapai: 2) duomenu analize ir pirminis apdorojimas
#         3) algoritmu parinkimas
#         4) testavimas su standartiniais parametrais (CV)
#         5) geriausiu algoritmu atranka
#
# Testavimo aibe (20 %) siame faile NENAUDOJAMA.
#
# Apdorojimo logika:
#  A) PRIES dalijima daroma tik tai, kas nepriklauso nuo duomenu
#     statistikos (tipu taisymas, aiskiu klaidu atkurimas pagal
#     originalia ggplot2::diamonds baze).
#  B) Viskas, kas naudoja statistikas (medianu pildymas, 3 x IQR
#     salinimas, robust scaling), mokoma TIK mokymo dalyje
#     (CV metu - tik tos iteracijos mokymo dalyje).
# -------


library(dplyr)
library(ggplot2)
library(class)
library(e1071)
library(rpart)
library(randomForest)
library(pROC)

SEED <- 42
K_CV <- 5
TEST_DALIS <- 0.20
KLASES <- c("Ideal", "Premium")   # Premium = teigiama klasė

dir.create("rezultatai", showWarnings = FALSE)


# 1. DUOMENŲ NUSKAITYMAS IR TIPŲ TVARKYMAS --------------------

duom <- read.csv("A02.csv", na.strings = c(""), stringsAsFactors = FALSE)

duom$id <- seq_len(nrow(duom))
duom$price <- as.numeric(gsub("[^0-9.]", "", as.character(duom$price)))
duom$depth <- suppressWarnings(as.numeric(duom$depth))
duom$class <- factor(duom$class, levels = KLASES)


# 2. KLAIDINGŲ REIKŠMIŲ ATKŪRIMAS -----------------------------
# Atitikmuo ieškomas originalioje ggplot2::diamonds bazėje

BAZINIAI <- c("carat", "depth", "table", "price", "x", "y", "z")

IZVESTINIAI <- c(
  "volume_xyz", "area_xy", "area_xz", "area_yz", "mean_dimension",
  "price_per_carat", "length_width_ratio", "depth_ratio",
  "table_depth_ratio", "carat_per_volume", "price_per_volume",
  "dimension_cv"
)

pozymiai <- c(BAZINIAI, IZVESTINIAI)

originalas <- ggplot2::diamonds %>%
  mutate(class = as.character(cut)) %>%
  filter(class %in% KLASES) %>%
  as.data.frame()
originalas <- originalas[, c(BAZINIAI, "class")]

dmin <- min(originalas$depth); dmax <- max(originalas$depth)
pmin <- min(originalas$price); pmax <- max(originalas$price)

blogas <- list(
  carat = function(v) !is.na(v) & v <= 0,
  y     = function(v) !is.na(v) & v <= 0,
  depth = function(v) !is.na(v) & (v < dmin | v > dmax),
  price = function(v) !is.na(v) & (v < pmin | v > pmax)
)

atkurti <- function(d, pozymis) {
  
  raktai <- c(setdiff(BAZINIAI, pozymis), "class")
  
  for (i in which(blogas[[pozymis]](d[[pozymis]]))) {
    
    ok <- rep(TRUE, nrow(originalas))
    
    for (k in raktai) {
      v <- d[[k]][i]
      if (is.na(v)) { ok[] <- FALSE; break }
      if (k == "class") {
        ok <- ok & originalas$class == as.character(v)
      } else {
        ok <- ok & abs(originalas[[k]] - v) < 1e-6
      }
    }
    
    kand <- unique(originalas[[pozymis]][ok])
    
    if (length(kand) == 1) {
      d[[pozymis]][i] <- kand
    } else if (length(kand) > 1 && pozymis == "price") {
      d[[pozymis]][i] <- mean(kand)
    }
  }
  
  d
}

for (p in c("carat", "y", "depth", "price")) {
  duom <- atkurti(duom, p)
}


# 3. IŠVESTINIAI POŽYMIAI -------------------------------------

isvestiniai <- function(d) {
  
  # z = 0 atkuriamas pagal depth formulę
  d$z <- ifelse(!is.na(d$z) & d$z <= 0 & !is.na(d$depth),
                d$depth * (d$x + d$y) / 200, d$z)
  
  d$volume_xyz <- d$x * d$y * d$z
  d$area_xy <- d$x * d$y
  d$area_xz <- d$x * d$z
  d$area_yz <- d$y * d$z
  d$mean_dimension <- (d$x + d$y + d$z) / 3
  
  d$price_per_carat <- d$price / d$carat
  d$length_width_ratio <- d$x / d$y
  d$depth_ratio <- d$z / ((d$x + d$y) / 2)
  d$table_depth_ratio <- d$table / d$depth
  d$carat_per_volume <- d$carat / d$volume_xyz
  d$price_per_volume <- d$price / d$volume_xyz
  
  m <- d$mean_dimension
  d$dimension_cv <- sqrt(((d$x - m)^2 + (d$y - m)^2 + (d$z - m)^2) / 3) / m
  
  for (v in IZVESTINIAI) {
    d[[v]][!is.finite(d[[v]])] <- NA
  }
  
  d
}

duom <- isvestiniai(duom)
duom <- duom[, c("id", "class", pozymiai)]


# 4. DUOMENŲ ANALIZĖ ------------------------------------------

# Klasių dažniai ir disbalansas
dazniai <- table(duom$class)
print(dazniai)
cat("imb =", round(max(dazniai) / min(dazniai), 3), "\n")
cat("minority % =", round(min(dazniai) / max(dazniai) * 100, 2), "\n")
cat("Mažumos klasės dalis % =",
    round(min(dazniai) / sum(dazniai) * 100, 2), "\n")

# Trūkstamos reikšmės
na_lent <- data.frame(
  pozymis = pozymiai,
  NA_kiekis = colSums(is.na(duom[, pozymiai])),
  procentas = round(colMeans(is.na(duom[, pozymiai])) * 100, 2)
) %>% filter(NA_kiekis > 0)
print(na_lent)
write.csv(na_lent, "rezultatai/klasifikavimas_NA.csv", row.names = FALSE)

# Aprašomoji statistika pagal klasę
apr <- duom %>%
  group_by(class) %>%
  summarise(across(all_of(pozymiai),
                   list(med = ~median(.x, na.rm = TRUE),
                        iqr = ~IQR(.x, na.rm = TRUE))),
            .groups = "drop")
write.csv(apr, "rezultatai/klasifikavimas_aprasomoji_pagal_klase.csv",
          row.names = FALSE)

# Stipriai koreliuojantys požymiai
kor <- cor(duom[, pozymiai], use = "pairwise.complete.obs",
           method = "spearman")
poros <- which(abs(kor) >= 0.90 & upper.tri(kor), arr.ind = TRUE)
kor_lent <- data.frame(
  pozymis_1 = rownames(kor)[poros[, 1]],
  pozymis_2 = colnames(kor)[poros[, 2]],
  spearman = kor[poros]
)
print(kor_lent)
write.csv(kor_lent, "rezultatai/klasifikavimas_koreliacijos.csv",
          row.names = FALSE)


# 5. DALIJIMAS: 80 % MOKYMAS / 20 % TESTAVIMAS ----------------

set.seed(SEED)

test_idx <- unlist(lapply(KLASES, function(k) {
  idx <- which(duom$class == k)
  sample(idx, size = round(length(idx) * TEST_DALIS))
}))
train_idx <- setdiff(seq_len(nrow(duom)), test_idx)

# 5 stratifikuotos kryžminės patikros dalys
fold <- integer(nrow(duom))
for (k in KLASES) {
  idx <- intersect(which(duom$class == k), train_idx)
  fold[idx] <- sample(rep(seq_len(K_CV), length.out = length(idx)))
}

# Indeksai bendri visiems grupės nariams
indeksai <- data.frame(
  id = duom$id,
  aibe = ifelse(seq_len(nrow(duom)) %in% train_idx, "train", "test"),
  fold = fold
)
write.csv(indeksai, "rezultatai/klasifikavimas_indeksai.csv",
          row.names = FALSE)

mokymas <- duom[train_idx, ]
fold_m <- fold[train_idx]

# Požymių informatyvumas (vieno požymio ROC-AUC)
vieno_auc <- sapply(pozymiai, function(p) {
  ok <- !is.na(mokymas[[p]])
  as.numeric(auc(roc(mokymas$class[ok], mokymas[[p]][ok],
                     levels = KLASES, direction = "auto", quiet = TRUE)))
})
vieno_auc_lent <- data.frame(pozymis = pozymiai,
                             AUC = round(vieno_auc, 4)) %>%
  arrange(desc(AUC))
print(head(vieno_auc_lent, 5))
write.csv(vieno_auc_lent, "rezultatai/klasifikavimas_pozymiu_AUC.csv",
          row.names = FALSE)


# 6. PIRMINIS APDOROJIMAS -------------------------------------
# Parametrai apskaičiuojami tik iš mokymo dalies:
# medianos, 3 x IQR išskirtys, robust scaling

paruosti_baze <- function(df, med) {
  for (v in c("carat", "depth", "price")) {
    df[[v]][is.na(df[[v]])] <- med[[v]]
  }
  isvestiniai(df)
}

uzpildyti <- function(X, med_all) {
  for (j in seq_len(ncol(X))) {
    X[is.na(X[, j]), j] <- med_all[j]
  }
  X
}

mokyti_grandine <- function(tr) {
  
  med <- sapply(c("carat", "depth", "price"),
                function(v) median(tr[[v]], na.rm = TRUE))
  
  X1 <- as.matrix(paruosti_baze(tr, med)[, pozymiai])
  med_all <- apply(X1, 2, median, na.rm = TRUE)
  X1 <- uzpildyti(X1, med_all)
  
  # Išskirtys nustatomos iš reikšmių prieš užpildymą
  Xraw <- as.matrix(isvestiniai(tr)[, pozymiai])
  Q1 <- apply(Xraw, 2, quantile, 0.25, na.rm = TRUE)
  Q3 <- apply(Xraw, 2, quantile, 0.75, na.rm = TRUE)
  keep <- rowSums(
    sweep(Xraw, 2, Q1 - 3 * (Q3 - Q1), "<") |
      sweep(Xraw, 2, Q3 + 3 * (Q3 - Q1), ">"),
    na.rm = TRUE
  ) == 0
  
  X2 <- X1[keep, , drop = FALSE]
  sc_med <- apply(X2, 2, median)
  sc_iqr <- apply(X2, 2, IQR)
  sc_iqr[sc_iqr == 0] <- 1
  
  list(
    med = med, med_all = med_all,
    sc_med = sc_med, sc_iqr = sc_iqr,
    keep = keep,
    Xtr = sweep(sweep(X2, 2, sc_med, "-"), 2, sc_iqr, "/")
  )
}

taikyti_grandine <- function(p, df) {
  X <- as.matrix(paruosti_baze(df, p$med)[, pozymiai])
  X <- uzpildyti(X, p$med_all)
  sweep(sweep(X, 2, p$sc_med, "-"), 2, p$sc_iqr, "/")
}


# 7. KLASIFIKAVIMO ALGORITMAI ---------------------------------
# Kiekvienas grąžina Premium klasės tikimybę

modeliai <- list(
  
  kNN = function(Xtr, ytr, Xte) {
    pred <- class::knn(Xtr, Xte, cl = ytr, k = 1, prob = TRUE)
    p <- attr(pred, "prob")
    ifelse(pred == "Premium", p, 1 - p)
  },
  
  NaiveBayes = function(Xtr, ytr, Xte) {
    m <- e1071::naiveBayes(as.data.frame(Xtr), ytr)
    predict(m, as.data.frame(Xte), type = "raw")[, "Premium"]
  },
  
  SprendimuMedis = function(Xtr, ytr, Xte) {
    d <- data.frame(Xtr, klase = ytr)
    m <- rpart::rpart(klase ~ ., data = d, method = "class")
    predict(m, as.data.frame(Xte), type = "prob")[, "Premium"]
  },
  
  AtsitiktinisMiskas = function(Xtr, ytr, Xte) {
    m <- randomForest::randomForest(x = as.data.frame(Xtr), y = ytr)
    predict(m, as.data.frame(Xte), type = "prob")[, "Premium"]
  },
  
  LogistineRegresija = function(Xtr, ytr, Xte) {
    d <- data.frame(Xtr, klase = ytr)
    m <- suppressWarnings(glm(klase ~ ., data = d, family = binomial))
    suppressWarnings(predict(m, as.data.frame(Xte), type = "response"))
  },
  
  SVM_RBF = function(Xtr, ytr, Xte) {
    m <- e1071::svm(x = Xtr, y = ytr, kernel = "radial",
                    probability = TRUE)
    pr <- predict(m, Xte, probability = TRUE)
    attr(pr, "probabilities")[, "Premium"]
  }
)


# 8. KOKYBĖS MATAI --------------------------------------------

metrikos <- function(y, prob) {
  
  pred <- factor(ifelse(prob >= 0.5, "Premium", "Ideal"), levels = KLASES)
  y <- factor(y, levels = KLASES)
  
  tp <- sum(pred == "Premium" & y == "Premium")
  tn <- sum(pred == "Ideal" & y == "Ideal")
  fp <- sum(pred == "Premium" & y == "Ideal")
  fn <- sum(pred == "Ideal" & y == "Premium")
  
  dal <- function(a, b) if (b == 0) 0 else a / b
  
  prec_P <- dal(tp, tp + fp); rec_P <- dal(tp, tp + fn)
  prec_I <- dal(tn, tn + fn); rec_I <- dal(tn, tn + fp)
  
  f1_P <- dal(2 * prec_P * rec_P, prec_P + rec_P)
  f1_I <- dal(2 * prec_I * rec_I, prec_I + rec_I)
  
  c(
    accuracy = (tp + tn) / length(y),
    macro_F1 = (f1_P + f1_I) / 2,
    balanced_accuracy = (rec_P + rec_I) / 2,
    precision_Premium = prec_P, recall_Premium = rec_P,
    F1_Premium = f1_P,
    precision_Ideal = prec_I, recall_Ideal = rec_I,
    F1_Ideal = f1_I,
    ROC_AUC = as.numeric(auc(roc(y, prob, levels = KLASES,
                                 direction = "<", quiet = TRUE)))
  )
}


# 9. TESTAVIMAS: 5 DALIŲ KRYŽMINĖ PATIKRA ---------------------

cv_rezultatai <- list()

for (vardas in names(modeliai)) {
  
  cat("CV:", vardas, "\n")
  
  for (f in seq_len(K_CV)) {
    
    tr <- which(fold_m != f)
    va <- which(fold_m == f)
    
    p <- mokyti_grandine(mokymas[tr, ])
    ytr <- mokymas$class[tr][p$keep]
    Xva <- taikyti_grandine(p, mokymas[va, ])
    
    set.seed(SEED)
    laikas <- system.time({
      prob <- modeliai[[vardas]](p$Xtr, ytr, Xva)
    })[["elapsed"]]
    
    cv_rezultatai[[length(cv_rezultatai) + 1]] <- data.frame(
      algoritmas = vardas, dalis = f,
      t(metrikos(mokymas$class[va], prob)),
      laikas_s = laikas,
      pasalinta_isskirciu = sum(!p$keep)
    )
  }
}

cv_visi <- bind_rows(cv_rezultatai)
write.csv(cv_visi, "rezultatai/klasifikavimas_cv_dalys.csv",
          row.names = FALSE)

suvestine <- cv_visi %>%
  group_by(algoritmas) %>%
  summarise(
    across(c(macro_F1, balanced_accuracy, accuracy, ROC_AUC,
             recall_Ideal, recall_Premium),
           list(vid = mean, sd = sd)),
    laikas_vid_s = mean(laikas_s),
    .groups = "drop"
  ) %>%
  arrange(desc(macro_F1_vid))

print(as.data.frame(suvestine), digits = 4)
write.csv(suvestine, "rezultatai/klasifikavimas_cv_suvestine.csv",
          row.names = FALSE)


# 10. GERIAUSIŲ ALGORITMŲ ATRANKA (pagal macro-F1) ------------

geriausi <- suvestine %>%
  slice_head(n = 3) %>%
  select(algoritmas, macro_F1_vid, macro_F1_sd,
         balanced_accuracy_vid, ROC_AUC_vid, laikas_vid_s)

print(as.data.frame(geriausi), digits = 4)
write.csv(geriausi, "rezultatai/klasifikavimas_atrinkti_algoritmai.csv",
          row.names = FALSE)