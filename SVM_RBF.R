# ============================================================
# 4 DARBAS. KLASIFIKAVIMAS
# Individualus tyrimas – SVM (RBF branduolys)
# ============================================================


# 1. BIBLIOTEKOS IR BENDRI DUOMENYS ---------------------------

library(dplyr)
library(ggplot2)
library(e1071)
library(pROC)

# Paleidžiamas bendras grupės kodas
source("vykdymas.R")

# Atsitiktinė sėkla
set.seed(SEED)

# Sukuriami rezultatų ir grafikų aplankai
dir.create("rezultatai/svm", recursive = TRUE, showWarnings = FALSE)
dir.create("grafikai/svm", recursive = TRUE, showWarnings = FALSE)


# 2. PRADINIO SVM REZULTATAI (STANDARTINIAI PARAMETRAI) --------

# Paimami bendrame tyrime gauti SVM rezultatai
# (cost = 1, gamma = 1/19, RBF branduolys)
svm_pradinis <- cv_visi %>%
  filter(algoritmas == "SVM_RBF")

cat("\n--- PRADINIO MODELIO CV REZULTATAI ---\n")
print(svm_pradinis)

cat("\nMacro-F1 vidurkis:", mean(svm_pradinis$macro_F1), "\n")
cat("Macro-F1 standartinis nuokrypis:", sd(svm_pradinis$macro_F1), "\n")


# 3. HIPERPARAMETRŲ PAIEŠKOS TINKLELIS ------------------------

# cost – baudos už klaidas dydis, gamma – RBF branduolio plotis
# Į tinklelį įtraukta ir pradinė reikšmė gamma = 1/19
svm_grid <- expand.grid(
  cost = c(1, 5, 10, 50, 100, 500, 1000, 5000),
  gamma = c(0.001, 0.002, 0.003, 0.005, 0.007, 0.01, 1 / 19)
)

# Kiekvienai kombinacijai suteikiamas ID
svm_grid$kombinacija <- seq_len(nrow(svm_grid))

cat("\n--- PARAMETRŲ PAIEŠKOS TINKLELIS ---\n")
cat("Parametrų kombinacijų skaičius:", nrow(svm_grid), "\n")
cat("Bendras modelių mokymų skaičius:", nrow(svm_grid) * K_CV, "\n")

write.csv(svm_grid, "rezultatai/svm/parametru_tinklelis.csv",
          row.names = FALSE)


# 4. SVM MOKYMO IR PROGNOZAVIMO FUNKCIJOS ----------------------

mokyti_svm <- function(Xtr, ytr, parametrai) {
  
  modelis <- e1071::svm(
    x = Xtr,
    y = ytr,
    kernel = "radial",
    cost = parametrai$cost,
    gamma = parametrai$gamma,
    probability = TRUE
  )
  
  return(modelis)
}

# Grąžinama Premium klasės tikimybė
prognozuoti_svm <- function(modelis, X) {
  
  pr <- predict(modelis, X, probability = TRUE)
  
  return(attr(pr, "probabilities")[, "Premium"])
}


# 5. KRYŽMINĖS VALIDACIJOS DUOMENŲ PARUOŠIMAS ------------------

# Užpildymas, išskirtys ir normavimas nustatomi tik mokymo dalyje
svm_cv_duomenys <- vector("list", K_CV)

for (f in seq_len(K_CV)) {
  
  tr <- which(fold_m != f)
  va <- which(fold_m == f)
  
  p <- mokyti_grandine(mokymas[tr, ])
  
  svm_cv_duomenys[[f]] <- list(
    Xtr = p$Xtr,
    ytr = mokymas$class[tr][p$keep],
    Xva = taikyti_grandine(p, mokymas[va, ]),
    yva = mokymas$class[va]
  )
  
  cat("Paruošta CV dalis:", f,
      "| Mokymas:", nrow(p$Xtr),
      "| Validavimas:", length(va), "\n")
}


# 6. HIPERPARAMETRŲ PARINKIMAS KRYŽMINE VALIDACIJA -------------

svm_cv_rezultatai <- vector("list", nrow(svm_grid) * K_CV)

eilute <- 1
svm_pradzia <- Sys.time()

for (i in seq_len(nrow(svm_grid))) {
  
  param <- svm_grid[i, ]
  
  for (f in seq_len(K_CV)) {
    
    d <- svm_cv_duomenys[[f]]
    
    set.seed(SEED)
    
    # Mokymo laikas matuojamas atskirai
    laikas <- system.time({
      modelis <- mokyti_svm(d$Xtr, d$ytr, param)
    })[["elapsed"]]
    
    # Mokymo ir validavimo prognozės
    prob_tr <- prognozuoti_svm(modelis, d$Xtr)
    prob_va <- prognozuoti_svm(modelis, d$Xva)
    
    met_tr <- metrikos(d$ytr, prob_tr)
    met_va <- metrikos(d$yva, prob_va)
    
    svm_cv_rezultatai[[eilute]] <- data.frame(
      kombinacija = param$kombinacija,
      cost = param$cost,
      gamma = param$gamma,
      dalis = f,
      macro_F1_train = unname(met_tr["macro_F1"]),
      macro_F1 = unname(met_va["macro_F1"]),
      accuracy = unname(met_va["accuracy"]),
      balanced_accuracy = unname(met_va["balanced_accuracy"]),
      ROC_AUC = unname(met_va["ROC_AUC"]),
      recall_Ideal = unname(met_va["recall_Ideal"]),
      recall_Premium = unname(met_va["recall_Premium"]),
      
      # Atraminių vektorių skaičius ir dalis nuo mokymo imties
      atraminiai = modelis$tot.nSV,
      atraminiai_dalis = modelis$tot.nSV / nrow(d$Xtr),
      laikas_s = laikas
    )
    
    eilute <- eilute + 1
  }
  
  cat("Atlikta:", i, "/", nrow(svm_grid), "\n")
}

svm_cv_visi <- bind_rows(svm_cv_rezultatai)

cat("\nVykdymo laikas:\n")
print(Sys.time() - svm_pradzia)

write.csv(svm_cv_visi, "rezultatai/svm/cv_visi_rezultatai.csv",
          row.names = FALSE)


# 7. CV SUVESTINĖ IR GERIAUSIO DERINIO ATRANKA -----------------

svm_suvestine <- svm_cv_visi %>%
  group_by(kombinacija, cost, gamma) %>%
  summarise(
    macro_F1_train_vid = mean(macro_F1_train),
    macro_F1_vid = mean(macro_F1),
    macro_F1_sd = sd(macro_F1),
    accuracy_vid = mean(accuracy),
    balanced_accuracy_vid = mean(balanced_accuracy),
    ROC_AUC_vid = mean(ROC_AUC),
    recall_Ideal_vid = mean(recall_Ideal),
    recall_Premium_vid = mean(recall_Premium),
    atraminiai_vid = mean(atraminiai),
    atraminiai_dalis_vid = mean(atraminiai_dalis),
    laikas_vid_s = mean(laikas_s),
    
    # Mokymo ir validavimo skirtumas (persimokymo požymis)
    overfitting = macro_F1_train_vid - macro_F1_vid,
    .groups = "drop"
  ) %>%
  arrange(desc(macro_F1_vid), macro_F1_sd)

write.csv(svm_suvestine, "rezultatai/svm/cv_suvestine.csv",
          row.names = FALSE)

cat("\n--- TOP 10 PARAMETRŲ KOMBINACIJŲ ---\n")
print(as.data.frame(head(svm_suvestine, 10)), digits = 5)

svm_geriausias <- svm_suvestine[1, ]

cat("\n--- GERIAUSIA PARAMETRŲ KOMBINACIJA ---\n")
print(as.data.frame(svm_geriausias), digits = 5)

write.csv(svm_geriausias, "rezultatai/svm/geriausi_parametrai.csv",
          row.names = FALSE)

# 8. PRADINIŲ IR PARINKTŲ NUSTATYMŲ PALYGINIMAS (CV) -----------

svm_palyginimas <- data.frame(
  modelis = c("Pradinis", "Parinktas"),
  cost = c(1, svm_geriausias$cost),
  gamma = c(1 / 19, svm_geriausias$gamma),
  macro_F1_vid = c(mean(svm_pradinis$macro_F1),
                   svm_geriausias$macro_F1_vid),
  macro_F1_sd = c(sd(svm_pradinis$macro_F1),
                  svm_geriausias$macro_F1_sd),
  balanced_accuracy_vid = c(mean(svm_pradinis$balanced_accuracy),
                            svm_geriausias$balanced_accuracy_vid)
)

cat("\n--- PRADINIŲ IR PARINKTŲ NUSTATYMŲ PALYGINIMAS ---\n")
print(svm_palyginimas, digits = 5)

write.csv(svm_palyginimas, "rezultatai/svm/modeliu_palyginimas.csv",
          row.names = FALSE)

# 8.1. PERSIMOKYMO ANALIZĖ ------------------------------------

# Geriausio derinio mokymo ir validavimo Macro-F1 pagal CV dalis
svm_best_cv <- svm_cv_visi %>%
  filter(kombinacija == svm_geriausias$kombinacija)

svm_persimokymas <- data.frame(
  dalis = rep(svm_best_cv$dalis, 2),
  imtis = rep(c("Mokymo", "Validavimo"), each = nrow(svm_best_cv)),
  macro_F1 = c(svm_best_cv$macro_F1_train, svm_best_cv$macro_F1)
)

g_persimokymas <- ggplot(svm_persimokymas,
                         aes(x = dalis, y = macro_F1, color = imtis)) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  scale_x_continuous(breaks = 1:K_CV) +
  scale_color_manual(values = c("Mokymo" = "#2878B5",
                                "Validavimo" = "#2E8B57")) +
  labs(title = "SVM persimokymo analizė",
       subtitle = "Parinkta hiperparametrų kombinacija",
       x = "CV dalis", y = "Macro-F1", color = "Imtis") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom",
        plot.title = element_text(face = "bold"))

print(g_persimokymas)
ggsave("grafikai/svm/persimokymo_analize.png", g_persimokymas,
       width = 8, height = 5, dpi = 300)

cat("\nMokymo ir validavimo skirtumas:",
    round(svm_geriausias$overfitting, 4), "\n")

write.csv(svm_persimokymas, "rezultatai/svm/persimokymo_analize.csv",
          row.names = FALSE)


# 8.2. HIPERPARAMETRŲ ŠILUMOS ŽEMĖLAPIS (cost x gamma) --------

g_sildymas <- ggplot(svm_suvestine,
                     aes(x = factor(signif(gamma, 3)), y = factor(cost),
                         fill = macro_F1_vid)) +
  geom_tile(color = "white") +
  geom_text(aes(label = sprintf("%.3f", macro_F1_vid)), size = 3) +
  scale_fill_gradient(low = "#F3F4F6", high = "#2878B5") +
  labs(title = "SVM validavimo Macro-F1 pagal cost ir gamma",
       x = "gamma", y = "cost", fill = "Macro-F1") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))

print(g_sildymas)
ggsave("grafikai/svm/sildymo_zemelapis.png", g_sildymas,
       width = 9, height = 6, dpi = 300)


# 8.3. VIENO HIPERPARAMETRO ĮTAKOS ANALIZĖ --------------------

# Keičiamas vienas parametras, kitas paliekamas optimalus
svm_parametro_analize <- function(parametras, kitas, pavadinimas) {
  
  duomenys <- svm_suvestine %>%
    filter(near(.data[[kitas]], svm_geriausias[[kitas]])) %>%
    arrange(.data[[parametras]])
  
  grafikas <- ggplot(duomenys,
                     aes(x = factor(signif(.data[[parametras]], 3)),
                         group = 1)) +
    geom_errorbar(aes(ymin = macro_F1_vid - macro_F1_sd,
                      ymax = macro_F1_vid + macro_F1_sd),
                  width = 0.12, color = "#2E8B57") +
    geom_line(aes(y = macro_F1_train_vid, color = "Mokymo"),
              linewidth = 1) +
    geom_point(aes(y = macro_F1_train_vid, color = "Mokymo"),
               size = 3) +
    geom_line(aes(y = macro_F1_vid, color = "Validavimo"),
              linewidth = 1) +
    geom_point(aes(y = macro_F1_vid, color = "Validavimo"),
               size = 3) +
    geom_point(
      data = duomenys %>%
        filter(near(.data[[parametras]], svm_geriausias[[parametras]])),
      aes(y = macro_F1_vid),
      shape = 21, fill = "#FFD700", color = "black", size = 5
    ) +
    scale_color_manual(values = c("Mokymo" = "#2878B5",
                                  "Validavimo" = "#2E8B57")) +
    labs(title = paste(pavadinimas, "įtaka Macro-F1"),
         subtitle = "Kitas hiperparametras fiksuotas; paklaidos juostos ± SD",
         x = parametras, y = "Macro-F1", color = "Imtis",
         caption = "Geltonas taškas – pasirinkta optimali reikšmė") +
    theme_minimal(base_size = 12) +
    theme(legend.position = "bottom",
          plot.title = element_text(face = "bold"))
  
  ggsave(paste0("grafikai/svm/", parametras, "_itaka.png"), grafikas,
         width = 8, height = 5, dpi = 300)
  
  write.csv(duomenys, paste0("rezultatai/svm/", parametras, "_itaka.csv"),
            row.names = FALSE)
  
  print(as.data.frame(
    duomenys %>%
      select(all_of(parametras), macro_F1_train_vid, macro_F1_vid,
             macro_F1_sd, overfitting, atraminiai_vid)
  ), digits = 5)
  
  print(grafikas)
  
  return(grafikas)
}

cat("\n--- COST PARAMETRO ANALIZĖ ---\n")
g_cost <- svm_parametro_analize("cost", "gamma", "Baudos parametro (cost)")

cat("\n--- GAMMA PARAMETRO ANALIZĖ ---\n")
g_gamma <- svm_parametro_analize("gamma", "cost", "Branduolio parametro (gamma)")


# 8.4. ATRAMINIŲ VEKTORIŲ ANALIZĖ -----------------------------

# Atraminių vektorių dalis pagal gamma, skirtingiems cost
g_sv <- ggplot(svm_suvestine,
               aes(x = factor(signif(gamma, 3)), y = atraminiai_dalis_vid,
                   color = factor(cost), group = factor(cost))) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 2) +
  labs(title = "Atraminių vektorių dalis nuo mokymo imties",
       x = "gamma", y = "Atraminių vektorių dalis", color = "cost") +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))

print(g_sv)
ggsave("grafikai/svm/atraminiai_vektoriai.png", g_sv,
       width = 8, height = 5, dpi = 300)

cat("\nGeriausio derinio atraminių vektorių dalis:",
    round(svm_geriausias$atraminiai_dalis_vid * 100, 1), "%\n")


# 8.5. BRANDUOLIŲ PALYGINIMAS ---------------------------------

# Branduolių palyginimas su standartiniais cost ir gamma
branduoliai <- c("linear", "polynomial", "radial", "sigmoid")

svm_branduoliu_rez <- list()

for (br in branduoliai) {
  
  for (f in seq_len(K_CV)) {
    
    d <- svm_cv_duomenys[[f]]
    
    set.seed(SEED)
    
    modelis <- e1071::svm(x = d$Xtr, y = d$ytr, kernel = br,
                          cost = 1, gamma = 1 / ncol(d$Xtr),
                          probability = TRUE)
    
    prob_va <- prognozuoti_svm(modelis, d$Xva)
    met_va <- metrikos(d$yva, prob_va)
    
    svm_branduoliu_rez[[length(svm_branduoliu_rez) + 1]] <- data.frame(
      branduolys = br, dalis = f,
      macro_F1 = unname(met_va["macro_F1"]),
      balanced_accuracy = unname(met_va["balanced_accuracy"]),
      ROC_AUC = unname(met_va["ROC_AUC"])
    )
  }
}

svm_branduoliu_visi <- bind_rows(svm_branduoliu_rez)

svm_branduoliu_suv <- svm_branduoliu_visi %>%
  group_by(branduolys) %>%
  summarise(macro_F1_vid = mean(macro_F1),
            macro_F1_sd = sd(macro_F1),
            balanced_accuracy_vid = mean(balanced_accuracy),
            ROC_AUC_vid = mean(ROC_AUC),
            .groups = "drop") %>%
  arrange(desc(macro_F1_vid))

cat("\n--- BRANDUOLIŲ PALYGINIMAS ---\n")
print(as.data.frame(svm_branduoliu_suv), digits = 5)

write.csv(svm_branduoliu_suv, "rezultatai/svm/branduoliu_palyginimas.csv",
          row.names = FALSE)

g_branduoliai <- ggplot(svm_branduoliu_visi,
                        aes(x = branduolys, y = macro_F1,
                            fill = branduolys)) +
  geom_boxplot(width = 0.5, alpha = 0.6, outlier.shape = NA) +
  geom_jitter(width = 0.08, size = 2) +
  labs(title = "SVM branduolių palyginimas",
       subtitle = "5 dalių CV, standartiniai parametrai",
       x = "Branduolys", y = "Macro-F1") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold"))

print(g_branduoliai)
ggsave("grafikai/svm/branduoliu_palyginimas.png", g_branduoliai,
       width = 8, height = 5, dpi = 300)


# 8.6. PRADINIO IR PARINKTO MODELIO STABILUMAS -----------------

svm_boxplot <- data.frame(
  modelis = rep(c("Pradinis", "Parinktas"), each = K_CV),
  macro_F1 = c(svm_pradinis$macro_F1, svm_best_cv$macro_F1)
)

svm_boxplot$modelis <- factor(svm_boxplot$modelis,
                              levels = c("Pradinis", "Parinktas"))

g_boxplot <- ggplot(svm_boxplot,
                    aes(x = modelis, y = macro_F1, fill = modelis)) +
  geom_boxplot(width = 0.45, alpha = 0.6, outlier.shape = NA) +
  geom_jitter(width = 0.08, size = 2.5) +
  stat_summary(fun = mean, geom = "point", shape = 23,
               size = 4, fill = "white") +
  scale_fill_manual(values = c("Pradinis" = "#9CA3AF",
                               "Parinktas" = "#2878B5")) +
  labs(title = "SVM CV rezultatų stabilumas",
       subtitle = "Pradinių ir parinktų parametrų palyginimas",
       x = "Modelis", y = "Macro-F1") +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none",
        plot.title = element_text(face = "bold"))

print(g_boxplot)
ggsave("grafikai/svm/cv_boxplot.png", g_boxplot,
       width = 7, height = 5, dpi = 300)


# 8.7. VIENODAI GERŲ KOMBINACIJŲ ANALIZĖ -----------------------

svm_vienodai_geri <- svm_suvestine %>%
  filter(near(macro_F1_vid, svm_geriausias$macro_F1_vid),
         near(macro_F1_sd, svm_geriausias$macro_F1_sd))

cat("\nVienodai gerų kombinacijų skaičius:",
    nrow(svm_vienodai_geri), "\n")

write.csv(svm_vienodai_geri,
          "rezultatai/svm/vienodai_geros_kombinacijos.csv",
          row.names = FALSE)

# 9. GALUTINIS MODELIS: MOKYMAS VISA MOKYMO IMTIMI -------------

# Apdorojimo parametrai nustatomi iš naujo, visoje mokymo imtyje
p_gal <- mokyti_grandine(mokymas)

ytr_gal <- mokymas$class[p_gal$keep]

# Testavimo imčiai taikomos išmoktos transformacijos
test_duom <- duom[test_idx, ]
Xte <- taikyti_grandine(p_gal, test_duom)
yte <- test_duom$class

set.seed(SEED)
svm_galutinis <- mokyti_svm(p_gal$Xtr, ytr_gal, svm_geriausias)

prob_te <- prognozuoti_svm(svm_galutinis, Xte)

# Klasės prognozė (slenkstis 0,5)
pred_te <- factor(ifelse(prob_te >= 0.5, "Premium", "Ideal"),
                  levels = KLASES)
write.csv(
  data.frame(id = test_duom$id, class = yte, P_Premium = prob_te),
  "rezultatai/svm/testavimo_prognozes.csv", row.names = FALSE
)

# 10. TESTAVIMO KOKYBĖS MATAI ----------------------------------

met_te <- metrikos(yte, prob_te)

# Bendri rodikliai
svm_bendri <- data.frame(
  rodiklis = c("Accuracy", "Macro-F1", "Balanced Accuracy"),
  reiksme = unname(met_te[c("accuracy", "macro_F1",
                            "balanced_accuracy")])
)

# Kiekvienos klasės rodikliai
svm_klasiu <- data.frame(
  klase = KLASES,
  precision = unname(met_te[c("precision_Ideal", "precision_Premium")]),
  recall = unname(met_te[c("recall_Ideal", "recall_Premium")]),
  F1 = unname(met_te[c("F1_Ideal", "F1_Premium")]),
  objektu_skaicius = as.vector(table(yte)[KLASES])
)

cat("\n--- BENDRI TESTAVIMO RODIKLIAI ---\n")
print(svm_bendri, digits = 5)

cat("\n--- KLASIŲ RODIKLIAI ---\n")
print(svm_klasiu, digits = 5)

write.csv(svm_bendri, "rezultatai/svm/testavimas_bendri.csv",
          row.names = FALSE)
write.csv(svm_klasiu, "rezultatai/svm/testavimas_klasiu.csv",
          row.names = FALSE)


# 11. KLAIDŲ MATRICA -------------------------------------------

svm_matrica <- table(Tikroji = yte, Prognozuota = pred_te)

cat("\n--- KLAIDŲ MATRICA ---\n")
print(svm_matrica)

write.csv(as.data.frame(svm_matrica),
          "rezultatai/svm/klaidu_matrica.csv", row.names = FALSE)


# 12. ROC IR PR KREIVĖS (TESTAVIMO DUOMENYS) -------------------

# ROC kreivė ir ROC-AUC
svm_roc <- roc(yte, prob_te, levels = KLASES,
               direction = "<", quiet = TRUE)

roc_auc <- as.numeric(auc(svm_roc))

roc_duom <- data.frame(
  FPR = 1 - svm_roc$specificities,
  TPR = svm_roc$sensitivities
) %>% arrange(FPR, TPR)

g_roc <- ggplot(roc_duom, aes(x = FPR, y = TPR)) +
  geom_line(color = "#2878B5", linewidth = 1) +
  geom_abline(linetype = "dashed", color = "grey50") +
  labs(
    title = "SVM ROC kreivė (testavimo imtis)",
    subtitle = sprintf("ROC-AUC = %.4f", roc_auc),
    x = "FPR (1 - specifiškumas)",
    y = "TPR (jautrumas)"
  ) +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))

print(g_roc)

ggsave("grafikai/svm/roc_kreive.png", g_roc,
       width = 6, height = 5, dpi = 300)

# PR kreivė (teigiama klasė – Premium)
ord <- order(prob_te, decreasing = TRUE)
teigiami <- (yte[ord] == "Premium")

# Slenksčiai imami ties kiekviena skirtinga tikimybės reikšme
riba <- c(which(diff(prob_te[ord]) != 0), length(ord))

tp <- cumsum(teigiami)[riba]
fp <- cumsum(!teigiami)[riba]

precision <- tp / (tp + fp)
recall <- tp / sum(teigiami)

# Pradinis kreivės taškas (recall = 0, precision = 1)
pr_duom <- data.frame(
  recall = c(0, recall),
  precision = c(1, precision)
)

# PR-AUC skaičiuojamas trapecijų metodu
pr_auc <- sum(
  diff(pr_duom$recall) *
    (head(pr_duom$precision, -1) + tail(pr_duom$precision, -1)) / 2
)

g_pr <- ggplot(pr_duom, aes(x = recall, y = precision)) +
  geom_line(color = "#2E8B57", linewidth = 1) +
  scale_y_continuous(limits = c(0, 1)) +
  labs(
    title = "SVM PR kreivė (testavimo imtis)",
    subtitle = sprintf("PR-AUC = %.4f", pr_auc),
    x = "Recall (jautrumas)",
    y = "Precision (preciziškumas)"
  ) +
  theme_minimal(base_size = 12) +
  theme(plot.title = element_text(face = "bold"))

print(g_pr)

ggsave("grafikai/svm/pr_kreive.png", g_pr,
       width = 6, height = 5, dpi = 300)

cat("\nROC-AUC:", round(roc_auc, 4), "\n")
cat("PR-AUC:", round(pr_auc, 4), "\n")

write.csv(
  data.frame(rodiklis = c("ROC-AUC", "PR-AUC"),
             reiksme = c(roc_auc, pr_auc)),
  "rezultatai/svm/auc.csv", row.names = FALSE
)


# 13. KLAIDINGAI KLASIFIKUOTŲ OBJEKTŲ PAVYZDŽIAI ---------------

klaidos <- which(pred_te != yte)

cat("\nKlaidingai klasifikuotų objektų skaičius:",
    length(klaidos), "\n")

# Originalūs (nenormuoti) požymiai, ID ir prognozė
svm_klaidos <- data.frame(
  test_duom[klaidos, c("id", "class", pozymiai)],
  prognozuota = pred_te[klaidos],
  P_Premium = prob_te[klaidos]
)

# Rikiuojama pagal pasitikėjimą klaida (didžiausias pirmiau)
svm_klaidos <- svm_klaidos %>%
  mutate(pasitikejimas = abs(P_Premium - 0.5)) %>%
  arrange(desc(pasitikejimas)) %>%
  select(-pasitikejimas)

cat("\n--- KLAIDINGAI KLASIFIKUOTŲ OBJEKTŲ PAVYZDŽIAI ---\n")
print(head(svm_klaidos, 10), digits = 4)

write.csv(svm_klaidos, "rezultatai/svm/klaidingi_objektai.csv",
          row.names = FALSE)

# 14. TYRIMO ATKURIAMUMAS ---------------------------------

# 14.1. R aplinkos ir paketų versijos ----------------------

capture.output(
  sessionInfo(),
  file = "rezultatai/svm/sessionInfo.txt"
)

svm_bibliotekos <- c(
  "dplyr", "ggplot2", "e1071", "pROC"
)

svm_biblioteku_versijos <- data.frame(
  biblioteka = svm_bibliotekos,
  versija = sapply(
    svm_bibliotekos,
    function(p) as.character(packageVersion(p))
  ),
  row.names = NULL
)

cat("\n--- NAUDOJAMŲ BIBLIOTEKŲ VERSIJOS ---\n")
print(svm_biblioteku_versijos, row.names = FALSE)

write.csv(
  svm_biblioteku_versijos,
  "rezultatai/svm/biblioteku_versijos.csv",
  row.names = FALSE
)

cat("\nR versija:", R.version.string, "\n")
cat("Atsitiktinė sėkla:", SEED, "\n")


# 14.2. Mokymo ir testavimo imčių indeksai -----------------

svm_imciu_indeksai <- data.frame(
  indeksas = seq_len(nrow(duom)),
  id = duom$id,
  klase = duom$class,
  imtis = NA_character_
)

svm_imciu_indeksai$imtis[train_idx] <- "Mokymo"
svm_imciu_indeksai$imtis[test_idx] <- "Testavimo"

stopifnot(
  length(intersect(train_idx, test_idx)) == 0,
  length(train_idx) + length(test_idx) == nrow(duom),
  !anyNA(svm_imciu_indeksai$imtis)
)

cat("\n--- MOKYMO IR TESTAVIMO IMTYS ---\n")
print(table(svm_imciu_indeksai$imtis))

print(
  table(svm_imciu_indeksai$imtis, svm_imciu_indeksai$klase)
)

write.csv(
  svm_imciu_indeksai,
  "rezultatai/svm/imciu_indeksai.csv",
  row.names = FALSE
)

saveRDS(
  list(seed = SEED, train_idx = train_idx, test_idx = test_idx),
  "rezultatai/svm/imciu_indeksai.rds"
)


# 14.3. Kryžminio validavimo indeksai ----------------------

stopifnot(
  length(fold_m) == nrow(mokymas),
  length(unique(fold_m)) == K_CV,
  all(fold_m %in% seq_len(K_CV))
)

svm_cv_indeksai <- bind_rows(
  lapply(seq_len(K_CV), function(i) {
    
    val_idx <- which(fold_m == i)
    tr_idx <- which(fold_m != i)
    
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

svm_cv_val <- svm_cv_indeksai %>%
  filter(paskirtis == "Validavimo")

# Kiekvienas objektas validavimui naudojamas tik vieną kartą,
# o testavimo objektai į CV nepatenka
stopifnot(
  nrow(svm_cv_indeksai) == nrow(mokymas) * K_CV,
  all(table(svm_cv_val$id) == 1),
  length(intersect(svm_cv_indeksai$indeksas_duomenu_aibeje, test_idx)) == 0
)

cat("\n--- CV IMČIŲ DYDŽIAI ---\n")
print(table(svm_cv_indeksai$fold, svm_cv_indeksai$paskirtis))

write.csv(
  svm_cv_indeksai,
  "rezultatai/svm/cv_indeksai.csv",
  row.names = FALSE
)

saveRDS(
  list(seed = SEED, K_CV = K_CV, train_idx = train_idx, fold_m = fold_m),
  "rezultatai/svm/cv_indeksai.rds"
)


# 14.4. Eksperimento konfigūracija -------------------------

svm_konfiguracija <- data.frame(
  parametras = c(
    "Algoritmas", "Branduolys", "Atsitiktine_sekla",
    "Duomenu_objektu_skaicius", "Pozymiu_skaicius",
    "Teigiama_klase", "Testavimo_imties_dalis",
    "Pradine_mokymo_imtis", "Galutine_mokymo_imtis",
    "Pasalintos_mokymo_isskirtys", "Testavimo_imtis",
    "CV_daliu_skaicius", "Pagrindine_metrika",
    "Trukstamu_reiksmiu_pildymas",
    "Ekstremaliu_isskirciu_kriterijus", "Normavimo_metodas",
    "Klasiu_balansavimas", "Hiperparametru_kombinacijos",
    "CV_modeliu_mokymu_skaicius", "Klasifikavimo_slenkstis",
    "Geriausias_cost", "Geriausias_gamma",
    "Atraminiu_vektoriu_skaicius_galutiniame"
  ),
  reiksme = as.character(c(
    "SVM (e1071)", "radial (RBF)", SEED,
    nrow(duom), length(pozymiai),
    "Premium", TEST_DALIS,
    nrow(mokymas), nrow(p_gal$Xtr),
    nrow(mokymas) - nrow(p_gal$Xtr), nrow(Xte),
    K_CV, "Macro-F1",
    "Mokymo imties medianos",
    "3 x IQR", "Mediana ir IQR",
    "Netaikytas", nrow(svm_grid),
    nrow(svm_grid) * K_CV, 0.5,
    svm_geriausias$cost, svm_geriausias$gamma,
    svm_galutinis$tot.nSV
  ))
)

cat("\n--- EKSPERIMENTŲ KONFIGŪRACIJA ---\n")
print(svm_konfiguracija, row.names = FALSE)

write.csv(
  svm_konfiguracija,
  "rezultatai/svm/eksperimentu_konfiguracija.csv",
  row.names = FALSE
)

saveRDS(
  list(
    seed = SEED,
    K_CV = K_CV,
    test_dalis = TEST_DALIS,
    klases = KLASES,
    pozymiai = pozymiai,
    train_idx = train_idx,
    test_idx = test_idx,
    fold_m = fold_m,
    hiperparametru_tinklelis = svm_grid,
    geriausi_hiperparametrai = svm_geriausias,
    galutinio_mokymo_keep = p_gal$keep,
    konfiguracija = svm_konfiguracija,
    bibliotekos = svm_biblioteku_versijos
  ),
  "rezultatai/svm/tyrimo_konfiguracija.rds"
)

cat("\nEksperimentų konfigūracija išsaugota.\n")