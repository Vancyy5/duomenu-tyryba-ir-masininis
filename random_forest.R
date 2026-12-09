# 1. Bibliotekos ir bendras grupės paruošimas

library(randomForest)
library(dplyr)
library(ggplot2)
library(pROC)

source("vykdymas.R", encoding = "UTF-8")




# 2. Individualaus tyrimo aplankai ir imčių patikra

dir.create("rezultatai/random_forest",
           recursive = TRUE, showWarnings = FALSE)

dir.create("grafikai/random_forest",
           recursive = TRUE, showWarnings = FALSE)

stopifnot(
  nrow(duom) == 4000L,
  length(pozymiai) == 19L,
  length(train_idx) == 3200L,
  length(test_idx) == 800L,
  length(intersect(train_idx, test_idx)) == 0L,
  all(fold_m %in% 1:5)
)

cat("Mokymo objektų:", length(train_idx), "\n")
cat("Testavimo objektų:", length(test_idx), "\n")

print(table(
  CV_dalis = fold_m,
  Klase = mokymas$class
))





# 3. Pradinio atsitiktinio miško CV rezultatai

rf_pradinis <- cv_visi %>%
  filter(algoritmas == "AtsitiktinisMiskas")

stopifnot(
  nrow(rf_pradinis) == 5L,
  setequal(rf_pradinis$dalis, 1:5)
)

print(rf_pradinis, row.names = FALSE, digits = 5)

rf_pradine_suvestine <- suvestine %>%
  filter(algoritmas == "AtsitiktinisMiskas")

print(
  as.data.frame(rf_pradine_suvestine),
  row.names = FALSE,
  digits = 6
)

write.csv(
  rf_pradinis,
  "rezultatai/random_forest/pradinio_modelio_cv_dalys.csv",
  row.names = FALSE
)

write.csv(
  rf_pradine_suvestine,
  "rezultatai/random_forest/pradinio_modelio_suvestine.csv",
  row.names = FALSE
)




# 4. Hiperparametrų paieškos tinklelis

rf_grid <- expand.grid(
  ntree = c(200L, 500L, 1000L),
  mtry = c(2L, 4L, 8L, 19L),
  nodesize = c(1L, 5L, 15L)
)

rf_grid$kombinacija <- seq_len(nrow(rf_grid))

rf_grid$pradinis <- with(
  rf_grid,
  ntree == 500L & mtry == 4L & nodesize == 1L
)

stopifnot(
  nrow(rf_grid) == 36L,
  sum(rf_grid$pradinis) == 1L
)

cat("Parametrų derinių:", nrow(rf_grid), "\n")
cat("CV modelių mokymų:", nrow(rf_grid) * K_CV, "\n")

print(head(rf_grid, 10), row.names = FALSE)

write.csv(
  rf_grid,
  "rezultatai/random_forest/parametru_tinklelis.csv",
  row.names = FALSE
)




# 5. Duomenų paruošimas kiekvienai CV daliai

rf_cv_duomenys <- vector("list", K_CV)
rf_cv_apdorojimas <- vector("list", K_CV)

for (f in seq_len(K_CV)) {

  rf_tr <- which(fold_m != f)
  rf_va <- which(fold_m == f)

  # Apdorojimas išmokomas tik šios dalies mokymo imtyje
  rf_ap <- mokyti_grandine(mokymas[rf_tr, ])

  rf_cv_duomenys[[f]] <- list(
    Xtr = rf_ap$Xtr,
    ytr = mokymas$class[rf_tr][rf_ap$keep],
    Xva = taikyti_grandine(rf_ap, mokymas[rf_va, ]),
    yva = mokymas$class[rf_va],
    id_va = mokymas$id[rf_va]
  )

  rf_d <- rf_cv_duomenys[[f]]

  stopifnot(
    all(is.finite(rf_d$Xtr)),
    all(is.finite(rf_d$Xva)),
    ncol(rf_d$Xtr) == 19L,
    nrow(rf_d$Xtr) == length(rf_d$ytr),
    nrow(rf_d$Xva) == 640L,
    all(table(rf_d$yva) == 320L),
    !any(rf_d$id_va %in% duom$id[test_idx])
  )

  rf_cv_apdorojimas[[f]] <- data.frame(
    dalis = f,
    mokymo_pries = length(rf_tr),
    pasalinta_mokymo = sum(!rf_ap$keep),
    mokymo_po = nrow(rf_d$Xtr),
    validavimo_n = nrow(rf_d$Xva)
  )
}

rf_cv_apdorojimas <- bind_rows(rf_cv_apdorojimas)

print(rf_cv_apdorojimas, row.names = FALSE)

write.csv(
  rf_cv_apdorojimas,
  "rezultatai/random_forest/cv_apdorojimas.csv",
  row.names = FALSE
)




# 6. Atsitiktinio miško hiperparametrų tyrimas

rf_cv_rezultatai <- vector("list", nrow(rf_grid) * K_CV)
rf_eilute <- 1L
rf_pradzia <- Sys.time()

for (i in seq_len(nrow(rf_grid))) {

  rf_param <- rf_grid[i, ]

  for (f in seq_len(K_CV)) {

    rf_d <- rf_cv_duomenys[[f]]

    set.seed(SEED)

    rf_laikas <- system.time({

      # Naujas modelis kiekvienam deriniui ir CV daliai
      rf_modelis <- randomForest::randomForest(
        x = as.data.frame(rf_d$Xtr),
        y = rf_d$ytr,
        ntree = rf_param$ntree,
        mtry = rf_param$mtry,
        nodesize = rf_param$nodesize,
        importance = FALSE
      )

      rf_prob_tr <- predict(
        rf_modelis,
        as.data.frame(rf_d$Xtr),
        type = "prob"
      )[, "Premium"]

      rf_prob_va <- predict(
        rf_modelis,
        as.data.frame(rf_d$Xva),
        type = "prob"
      )[, "Premium"]

    })[["elapsed"]]

    rf_met_tr <- metrikos(rf_d$ytr, rf_prob_tr)
    rf_met_va <- metrikos(rf_d$yva, rf_prob_va)

    rf_cv_rezultatai[[rf_eilute]] <- data.frame(
      kombinacija = rf_param$kombinacija,
      ntree = rf_param$ntree,
      mtry = rf_param$mtry,
      nodesize = rf_param$nodesize,
      pradinis = rf_param$pradinis,
      dalis = f,
      macro_F1_train = unname(rf_met_tr["macro_F1"]),
      t(rf_met_va),
      laikas_s = rf_laikas
    )

    rf_eilute <- rf_eilute + 1L
  }

  cat(
    "Atlikta:", i, "/", nrow(rf_grid),
    "|", round(100 * i / nrow(rf_grid), 1), "%\n"
  )
}

rf_cv_visi <- bind_rows(rf_cv_rezultatai)

stopifnot(
  nrow(rf_cv_visi) == 180L,
  all(table(rf_cv_visi$kombinacija) == K_CV),
  all(is.finite(rf_cv_visi$macro_F1))
)

write.csv(
  rf_cv_visi,
  "rezultatai/random_forest/cv_visi_rezultatai.csv",
  row.names = FALSE
)

cat("\nRezultatų eilučių:", nrow(rf_cv_visi), "\n")
cat("Tyrimo trukmė:\n")
print(Sys.time() - rf_pradzia)

# Patikriname, ar standartinis derinys atkartojo pradinį modelį
rf_pradinis_pat <- rf_cv_visi %>%
  filter(pradinis) %>%
  arrange(dalis)

rf_pradinis_senas <- rf_pradinis %>%
  arrange(dalis)

print(data.frame(
  dalis = rf_pradinis_pat$dalis,
  pradinis_macro_F1 = rf_pradinis_senas$macro_F1,
  pakartotas_macro_F1 = rf_pradinis_pat$macro_F1
), row.names = FALSE)





# 7. CV rezultatų suvestinė ir parametrų pasirinkimas

rf_suvestine <- rf_cv_visi %>%
  group_by(
    kombinacija, ntree, mtry, nodesize, pradinis
  ) %>%
  summarise(
    macro_F1_vid = mean(macro_F1),
    macro_F1_sd = sd(macro_F1),
    macro_F1_train_vid = mean(macro_F1_train),
    accuracy_vid = mean(accuracy),
    balanced_accuracy_vid = mean(balanced_accuracy),
    ROC_AUC_vid = mean(ROC_AUC),
    recall_Ideal_vid = mean(recall_Ideal),
    recall_Premium_vid = mean(recall_Premium),
    laikas_vid_s = mean(laikas_s),
    .groups = "drop"
  ) %>%
  mutate(
    train_val_skirtumas = macro_F1_train_vid - macro_F1_vid
  ) %>%
  arrange(
    desc(macro_F1_vid),
    macro_F1_sd,
    ntree,
    desc(nodesize),
    mtry
  )

rf_geriausias <- rf_suvestine %>%
  slice_head(n = 1)

rf_top10 <- rf_suvestine %>%
  slice_head(n = 10)

write.csv(
  rf_suvestine,
  "rezultatai/random_forest/cv_suvestine.csv",
  row.names = FALSE
)

write.csv(
  rf_top10,
  "rezultatai/random_forest/top10_parametru.csv",
  row.names = FALSE
)

write.csv(
  rf_geriausias,
  "rezultatai/random_forest/geriausi_parametrai.csv",
  row.names = FALSE
)

cat("\n--- TOP 10 DERINIŲ ---\n")

print(
  as.data.frame(
    rf_top10 %>%
      select(
        kombinacija, ntree, mtry, nodesize,
        macro_F1_vid, macro_F1_sd,
        macro_F1_train_vid, train_val_skirtumas
      )
  ),
  row.names = FALSE,
  digits = 6
)

cat("\n--- PASIRINKTAS DERINYS ---\n")

print(
  as.data.frame(rf_geriausias),
  row.names = FALSE,
  digits = 6
)









# 8. Pasirinkimo užfiksavimas ir galutinio modelio mokymas

rf_pasirinkimas <- list(
  parametrai = as.data.frame(rf_geriausias),
  seed = SEED,
  klases = KLASES,
  slenkstis = 0.5,
  ivesties_md5 = tools::md5sum(c(
    "A02.csv",
    "vykdymas.R",
    "rezultatai/klasifikavimas_indeksai.csv"
  ))
)

saveRDS(
  rf_pasirinkimas,
  "rezultatai/random_forest/pasirinkimas_pries_testa.rds"
)

# Apdorojimas išmokomas visa 80 % mokymo imtimi
rf_galutinis_apdorojimas <- mokyti_grandine(mokymas)

rf_Xtrain <- rf_galutinis_apdorojimas$Xtr
rf_ytrain <- mokymas$class[rf_galutinis_apdorojimas$keep]

stopifnot(
  all(is.finite(rf_Xtrain)),
  nrow(rf_Xtrain) == length(rf_ytrain),
  all(table(rf_ytrain) > 0L)
)

set.seed(SEED)

rf_galutinis_modelis <- randomForest::randomForest(
  x = as.data.frame(rf_Xtrain),
  y = rf_ytrain,
  ntree = rf_geriausias$ntree,
  mtry = rf_geriausias$mtry,
  nodesize = rf_geriausias$nodesize,
  importance = TRUE
)

saveRDS(
  list(
    modelis = rf_galutinis_modelis,
    apdorojimas = rf_galutinis_apdorojimas,
    pasirinkimas = rf_pasirinkimas,
    pozymiai = pozymiai
  ),
  "rezultatai/random_forest/galutinis_modelis.rds"
)

cat("Mokymo objektų prieš apdorojimą:", nrow(mokymas), "\n")
cat("Mokymo objektų po apdorojimo:", length(rf_ytrain), "\n")

print(table(rf_ytrain))

cat("Galutinis modelis išmokytas. Testas dar nevertintas.\n")





# 9. Galutinio modelio testavimas

# Patikriname, ar po pasirinkimo nepasikeitė įvesties failai
stopifnot(
  identical(
    tools::md5sum(names(rf_pasirinkimas$ivesties_md5)),
    rf_pasirinkimas$ivesties_md5
  )
)

rf_test <- duom[test_idx, ]

# Testui taikomas jau išmoktas apdorojimas
rf_Xtest <- taikyti_grandine(
  rf_galutinis_apdorojimas,
  rf_test
)

stopifnot(
  nrow(rf_Xtest) == 800L,
  all(is.finite(rf_Xtest)),
  identical(colnames(rf_Xtest), colnames(rf_Xtrain)),
  all(table(rf_test$class) == 400L)
)

# Abiejų klasių įverčiai
rf_test_prob <- predict(
  rf_galutinis_modelis,
  as.data.frame(rf_Xtest),
  type = "prob"
)

rf_prob_Premium <- rf_test_prob[, "Premium"]

stopifnot(
  length(rf_prob_Premium) == 800L,
  all(is.finite(rf_prob_Premium)),
  all(rf_prob_Premium >= 0 & rf_prob_Premium <= 1)
)

rf_test_pred <- factor(
  ifelse(
    rf_prob_Premium >= rf_pasirinkimas$slenkstis,
    "Premium",
    "Ideal"
  ),
  levels = KLASES
)

# Bendri ir klasių rodikliai
rf_test_metrikos <- metrikos(
  rf_test$class,
  rf_prob_Premium
)

rf_test_suvestine <- data.frame(
  testavimo_n = nrow(rf_test),
  t(rf_test_metrikos)
)

rf_test_klases <- data.frame(
  klase = KLASES,
  objektu_sk = as.integer(table(rf_test$class)),
  precision = unname(rf_test_metrikos[
    paste0("precision_", KLASES)
  ]),
  recall = unname(rf_test_metrikos[
    paste0("recall_", KLASES)
  ]),
  F1 = unname(rf_test_metrikos[
    paste0("F1_", KLASES)
  ])
)

# Visos prognozės – vėlesnei klaidų analizei
rf_test_prognozes <- data.frame(
  id = rf_test$id,
  tikroji_klase = rf_test$class,
  prognozuota_klase = rf_test_pred,
  prob_Ideal = rf_test_prob[, "Ideal"],
  prob_Premium = rf_prob_Premium,
  klaida = rf_test_pred != rf_test$class
)

write.csv(
  rf_test_suvestine,
  "rezultatai/random_forest/testavimo_suvestine.csv",
  row.names = FALSE
)

write.csv(
  rf_test_klases,
  "rezultatai/random_forest/testavimo_klasiu_rodikliai.csv",
  row.names = FALSE
)

write.csv(
  rf_test_prognozes,
  "rezultatai/random_forest/testavimo_prognozes.csv",
  row.names = FALSE
)

print(rf_test_suvestine, row.names = FALSE, digits = 6)
print(rf_test_klases, row.names = FALSE, digits = 6)

cat("Klaidingų prognozių:", sum(rf_test_prognozes$klaida), "\n")




# 10. Klaidų matrica

rf_klaidu_matrica <- table(
  Tikroji = rf_test$class,
  Prognozuota = rf_test_pred
)

print(rf_klaidu_matrica)

stopifnot(
  sum(rf_klaidu_matrica) == 800L,
  sum(rf_klaidu_matrica) -
    sum(diag(rf_klaidu_matrica)) == 66L
)

write.csv(
  data.frame(
    tikroji_klase = rownames(rf_klaidu_matrica),
    as.data.frame.matrix(rf_klaidu_matrica)
  ),
  "rezultatai/random_forest/klaidu_matrica.csv",
  row.names = FALSE
)

rf_matrica_grafikui <- as.data.frame(rf_klaidu_matrica)

g_rf_matrica <- ggplot(
  rf_matrica_grafikui,
  aes(x = Prognozuota, y = Tikroji, fill = Freq)
) +
  geom_tile(color = "white", linewidth = 1) +
  geom_text(aes(label = Freq), size = 6) +
  scale_fill_gradient(
    low = "#F8E8F0",
    high = "#D65E92"
  ) +
  scale_y_discrete(limits = rev(KLASES)) +
  coord_equal() +
  labs(
    title = "Atsitiktinio miško klaidų matrica",
    subtitle = "800 testavimo objektų; slenkstis = 0,5",
    x = "Prognozuota klasė",
    y = "Tikroji klasė",
    fill = "Objektų skaičius"
  ) +
  theme_minimal(base_size = 12)

print(g_rf_matrica)

ggsave(
  "grafikai/random_forest/klaidu_matrica.png",
  g_rf_matrica,
  width = 7,
  height = 5,
  dpi = 300,
  bg = "white"
)








# 11. ROC kreivė ir ROC-AUC

rf_roc <- pROC::roc(
  response = rf_test$class,
  predictor = rf_prob_Premium,
  levels = KLASES,
  direction = "<",
  quiet = TRUE
)

rf_roc_auc <- as.numeric(pROC::auc(rf_roc))

rf_roc_taskai <- data.frame(
  slenkstis = rf_roc$thresholds,
  FPR = 1 - rf_roc$specificities,
  TPR = rf_roc$sensitivities
) %>%
  arrange(FPR, TPR)

write.csv(
  rf_roc_taskai,
  "rezultatai/random_forest/ROC_taskai.csv",
  row.names = FALSE
)

g_rf_roc <- ggplot(
  rf_roc_taskai,
  aes(x = FPR, y = TPR)
) +
  geom_path(color = "#2878B5", linewidth = 1) +
  geom_abline(
    intercept = 0,
    slope = 1,
    linetype = "dashed",
    color = "grey60"
  ) +
  coord_equal(xlim = c(0, 1), ylim = c(0, 1)) +
  labs(
    title = "Atsitiktinio miško ROC kreivė",
    subtitle = "Testavimo imtis; teigiama klasė – Premium",
    x = "Klaidingai teigiamų dalis (1 − specifiškumas)",
    y = "Jautrumas",
    caption = sprintf("ROC-AUC = %.6f", rf_roc_auc)
  ) +
  theme_minimal(base_size = 12)

print(g_rf_roc)

ggsave(
  "grafikai/random_forest/ROC_kreive.png",
  g_rf_roc,
  width = 7,
  height = 6,
  dpi = 300,
  bg = "white"
)

cat("ROC-AUC:", rf_roc_auc, "\n")




# 12. PR kreivė ir PR-AUC trapecijų metodu
# Teigiama klasė – Premium

rf_tvarka <- order(rf_prob_Premium, decreasing = TRUE)

rf_prob_rikiuotos <- rf_prob_Premium[rf_tvarka]
rf_teigiami <- rf_test$class[rf_tvarka] == "Premium"

# Vienodus įverčius turintys objektai įtraukiami kartu
rf_grupiu_galai <- c(
  which(diff(rf_prob_rikiuotos) != 0),
  length(rf_prob_rikiuotos)
)

rf_tp_kaup <- cumsum(rf_teigiami)[rf_grupiu_galai]
rf_teigiamu_n <- sum(rf_teigiami)

rf_pr_taskai <- data.frame(
  slenkstis = c(
    Inf,
    rf_prob_rikiuotos[rf_grupiu_galai]
  ),
  recall = c(
    0,
    rf_tp_kaup / rf_teigiamu_n
  ),
  precision = c(
    1,
    rf_tp_kaup / rf_grupiu_galai
  )
)

# Pradinio taško susitarimas: recall = 0, precision = 1
# Plotas tarp gretimų taškų apskaičiuojamas trapecijomis
rf_pr_auc <- sum(
  diff(rf_pr_taskai$recall) *
    (
      head(rf_pr_taskai$precision, -1) +
        tail(rf_pr_taskai$precision, -1)
    ) / 2
)

stopifnot(
  all(diff(rf_pr_taskai$recall) >= 0),
  tail(rf_pr_taskai$recall, 1) == 1,
  is.finite(rf_pr_auc),
  rf_pr_auc >= 0,
  rf_pr_auc <= 1
)

write.csv(
  rf_pr_taskai,
  "rezultatai/random_forest/PR_taskai.csv",
  row.names = FALSE
)

rf_auc_suvestine <- data.frame(
  teigiama_klase = "Premium",
  ROC_AUC = rf_roc_auc,
  PR_AUC = rf_pr_auc
)

write.csv(
  rf_auc_suvestine,
  "rezultatai/random_forest/kreiviu_AUC.csv",
  row.names = FALSE
)

# Papildome jau išsaugotą testavimo suvestinę
rf_test_suvestine$PR_AUC <- rf_pr_auc

write.csv(
  rf_test_suvestine,
  "rezultatai/random_forest/testavimo_suvestine.csv",
  row.names = FALSE
)

g_rf_pr <- ggplot(
  rf_pr_taskai,
  aes(x = recall, y = precision)
) +
  geom_path(color = "#2878B5", linewidth = 1) +
  geom_hline(
    yintercept = mean(rf_test$class == "Premium"),
    linetype = "dashed",
    color = "grey60"
  ) +
  coord_cartesian(xlim = c(0, 1), ylim = c(0, 1)) +
  labs(
    title = "Atsitiktinio miško PR kreivė",
    subtitle = "Testavimo imtis; teigiama klasė – Premium",
    x = "Jautrumas (recall)",
    y = "Preciziškumas (precision)",
    caption = sprintf(
      "PR-AUC = %.6f; trapecijų metodas",
      rf_pr_auc
    )
  ) +
  theme_minimal(base_size = 12)

print(g_rf_pr)

ggsave(
  "grafikai/random_forest/PR_kreive.png",
  g_rf_pr,
  width = 7,
  height = 6,
  dpi = 300,
  bg = "white"
)

print(rf_auc_suvestine, row.names = FALSE, digits = 6)





# 13. Penkių klaidingai klasifikuotų objektų analizė

# Grąžiname modelio požymius į originalius vienetus
rf_Xtest_vienetais <- sweep(
  sweep(
    rf_Xtest,
    2,
    rf_galutinis_apdorojimas$sc_iqr,
    "*"
  ),
  2,
  rf_galutinis_apdorojimas$sc_med,
  "+"
)

rf_klaidos <- cbind(
  rf_test_prognozes,
  as.data.frame(rf_Xtest_vienetais)
) %>%
  filter(klaida) %>%
  mutate(
    prognozuotos_klases_ivertis = pmax(
      prob_Ideal, prob_Premium
    )
  ) %>%
  arrange(desc(prognozuotos_klases_ivertis), id)

stopifnot(nrow(rf_klaidos) == 66L)

# Po du didelio įverčio klaidos atvejus iš kiekvienos
# tikrosios klasės, tada papildome iki penkių objektų
rf_pavyzdziu_id <- unique(c(
  head(rf_klaidos$id[rf_klaidos$tikroji_klase == "Ideal"], 2),
  head(rf_klaidos$id[rf_klaidos$tikroji_klase == "Premium"], 2),
  rf_klaidos$id
))

rf_pavyzdziu_id <- head(rf_pavyzdziu_id, 5)

rf_5_klaidos <- rf_klaidos[
  match(rf_pavyzdziu_id, rf_klaidos$id),
]

write.csv(
  rf_klaidos,
  "rezultatai/random_forest/visos_klaidos_su_pozymiais.csv",
  row.names = FALSE
)

write.csv(
  rf_5_klaidos,
  "rezultatai/random_forest/penki_klaidu_pavyzdziai.csv",
  row.names = FALSE
)

rf_interpretavimo_pozymiai <- c(
  "carat", "price", "table", "depth",
  "length_width_ratio", "table_depth_ratio"
)

print(
  rf_5_klaidos %>%
    select(
      id, tikroji_klase, prognozuota_klase,
      prob_Premium,
      all_of(rf_interpretavimo_pozymiai)
    ),
  row.names = FALSE,
  digits = 6
)

# Mokymo klasių profiliai originaliais vienetais
rf_Xtrain_vienetais <- sweep(
  sweep(
    rf_Xtrain,
    2,
    rf_galutinis_apdorojimas$sc_iqr,
    "*"
  ),
  2,
  rf_galutinis_apdorojimas$sc_med,
  "+"
)

rf_klasiu_profiliai <- bind_rows(lapply(KLASES, function(k) {
  bind_rows(lapply(rf_interpretavimo_pozymiai, function(v) {

    rf_q <- quantile(
      rf_Xtrain_vienetais[rf_ytrain == k, v],
      probs = c(0.25, 0.5, 0.75)
    )

    data.frame(
      klase = k,
      pozymis = v,
      Q1 = unname(rf_q[1]),
      mediana = unname(rf_q[2]),
      Q3 = unname(rf_q[3])
    )
  }))
}))

write.csv(
  rf_klasiu_profiliai,
  "rezultatai/random_forest/mokymo_klasiu_profiliai.csv",
  row.names = FALSE
)

print(rf_klasiu_profiliai, row.names = FALSE, digits = 6)







# 14. Požymių svarba pagal OOB permutacijas

rf_svarba <- randomForest::importance(
  rf_galutinis_modelis,
  type = 1,
  scale = FALSE
)

rf_svarba <- data.frame(
  pozymis = rownames(rf_svarba),
  rf_svarba,
  row.names = NULL
) %>%
  arrange(desc(MeanDecreaseAccuracy))

print(
  head(rf_svarba, 10),
  row.names = FALSE,
  digits = 6
)

write.csv(
  rf_svarba,
  "rezultatai/random_forest/pozymiu_svarba.csv",
  row.names = FALSE
)

g_rf_svarba <- ggplot(
  rf_svarba,
  aes(
    x = reorder(pozymis, MeanDecreaseAccuracy),
    y = MeanDecreaseAccuracy
  )
) +
  geom_col(fill = "#2878B5") +
  coord_flip() +
  labs(
    title = "Atsitiktinio miško požymių svarba",
    subtitle = "OOB permutacijų svarba, apskaičiuota mokymo duomenimis",
    x = NULL,
    y = "Vidutinis OOB tikslumo sumažėjimas"
  ) +
  theme_minimal(base_size = 12)

print(g_rf_svarba)

ggsave(
  "grafikai/random_forest/pozymiu_svarba.png",
  g_rf_svarba,
  width = 9,
  height = 7,
  dpi = 300,
  bg = "white"
)






# 15. Pradinio ir parinkto modelio CV palyginimas

rf_parinkto_cv <- rf_cv_visi %>%
  filter(kombinacija == rf_geriausias$kombinacija)

rf_cv_palyginimas <- bind_rows(
  data.frame(
    modelis = "Pradinis",
    dalis = rf_pradinis$dalis,
    macro_F1 = rf_pradinis$macro_F1
  ),
  data.frame(
    modelis = "Parinktas",
    dalis = rf_parinkto_cv$dalis,
    macro_F1 = rf_parinkto_cv$macro_F1
  )
)

rf_cv_palyginimas$modelis <- factor(
  rf_cv_palyginimas$modelis,
  levels = c("Pradinis", "Parinktas")
)

write.csv(
  rf_cv_palyginimas,
  "rezultatai/random_forest/cv_modeliu_palyginimas.csv",
  row.names = FALSE
)

g_rf_cv <- ggplot(
  rf_cv_palyginimas,
  aes(x = modelis, y = macro_F1, fill = modelis)
) +
  geom_boxplot(
    width = 0.4,
    alpha = 0.6,
    outlier.shape = NA
  ) +
  geom_point(
    position = position_jitter(
      width = 0.06, height = 0, seed = SEED
    ),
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
      "Parinktas" = "#2878B5"
    )
  ) +
  labs(
    title = "Atsitiktinio miško CV rezultatų palyginimas",
    subtitle = "Tie patys penki validavimo poaibiai",
    x = NULL,
    y = "Macro-F1",
    caption = "Taškai – CV dalys; balti rombai – vidurkiai"
  ) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "none")

print(g_rf_cv)

ggsave(
  "grafikai/random_forest/cv_modeliu_palyginimas.png",
  g_rf_cv,
  width = 7,
  height = 5,
  dpi = 300,
  bg = "white"
)




# 16. Aplinkos ir paketų versijos

writeLines(
  capture.output(sessionInfo()),
  "rezultatai/random_forest/sessionInfo.txt"
)

rf_paketai <- c(
  "randomForest", "dplyr", "ggplot2",
  "pROC", "class", "e1071", "rpart"
)

rf_versijos <- data.frame(
  paketas = rf_paketai,
  versija = vapply(
    rf_paketai,
    function(p) as.character(packageVersion(p)),
    character(1)
  )
)

write.csv(
  rf_versijos,
  "rezultatai/random_forest/paketu_versijos.csv",
  row.names = FALSE
)

print(rf_versijos, row.names = FALSE)





# 17. Mokymo ir validavimo rezultatų palyginimas

rf_cv_issaugoti <- read.csv(
  "rezultatai/random_forest/cv_visi_rezultatai.csv"
)

rf_parinkti_parametrai <- read.csv(
  "rezultatai/random_forest/geriausi_parametrai.csv"
)

rf_persimokymas <- rf_cv_issaugoti %>%
  filter(
    kombinacija == rf_parinkti_parametrai$kombinacija
  ) %>%
  arrange(dalis) %>%
  select(dalis, macro_F1_train, macro_F1) %>%
  mutate(skirtumas = macro_F1_train - macro_F1)

stopifnot(
  nrow(rf_persimokymas) == 5L,
  all(is.finite(as.matrix(rf_persimokymas)))
)

write.csv(
  rf_persimokymas,
  "rezultatai/random_forest/persimokymo_analize.csv",
  row.names = FALSE
)

rf_persimokymas_grafikui <- bind_rows(
  data.frame(
    dalis = rf_persimokymas$dalis,
    imtis = "Mokymo",
    macro_F1 = rf_persimokymas$macro_F1_train
  ),
  data.frame(
    dalis = rf_persimokymas$dalis,
    imtis = "Validavimo",
    macro_F1 = rf_persimokymas$macro_F1
  )
)

g_rf_persimokymas <- ggplot(
  rf_persimokymas_grafikui,
  aes(
    x = dalis,
    y = macro_F1,
    color = imtis,
    group = imtis
  )
) +
  geom_line(linewidth = 1) +
  geom_point(size = 3) +
  scale_x_continuous(breaks = 1:5) +
  scale_color_manual(
    values = c(
      "Mokymo" = "#D65E92",
      "Validavimo" = "#2878B5"
    )
  ) +
  labs(
    title = "Atsitiktinio miško mokymo ir validavimo rezultatai",
    subtitle = "Parinktas modelis: ntree = 1000, mtry = 2, nodesize = 15",
    x = "CV dalis",
    y = "Macro-F1",
    color = "Imtis"
  ) +
  theme_minimal(base_size = 12)

print(g_rf_persimokymas)

ggsave(
  "grafikai/random_forest/persimokymo_analize.png",
  g_rf_persimokymas,
  width = 8,
  height = 5,
  dpi = 300,
  bg = "white"
)

print(rf_persimokymas, row.names = FALSE, digits = 6)

cat(
  "\nVidutinis mokymo ir validavimo skirtumas:",
  mean(rf_persimokymas$skirtumas),
  "\n"
)





# 18. Atskirų hiperparametrų įtakos analizė
# Naudojami išsaugoti CV rezultatai. Modeliai nemokomi.

rf_itakos_cv <- read.csv(
  "rezultatai/random_forest/cv_visi_rezultatai.csv"
)

rf_itakos_best <- read.csv(
  "rezultatai/random_forest/geriausi_parametrai.csv"
)

stopifnot(nrow(rf_itakos_best) == 1L)

rf_parametru_itaka <- bind_rows(lapply(
  c("ntree", "mtry", "nodesize"),
  function(p) {

    kiti <- setdiff(c("ntree", "mtry", "nodesize"), p)
    atranka <- rep(TRUE, nrow(rf_itakos_cv))

    for (q in kiti) {
      atranka <- atranka &
        rf_itakos_cv[[q]] == rf_itakos_best[[q]][1]
    }

    rf_itakos_cv[atranka, ] %>%
      group_by(reiksme = .data[[p]]) %>%
      summarise(
        CV_daliu = n(),
        mokymo_F1 = mean(macro_F1_train),
        validavimo_F1 = mean(macro_F1),
        SD = sd(macro_F1),
        .groups = "drop"
      ) %>%
      mutate(
        parametras = p,
        skirtumas = mokymo_F1 - validavimo_F1,
        pasirinkta = reiksme == rf_itakos_best[[p]][1]
      )
  }
))

stopifnot(
  nrow(rf_parametru_itaka) == 10L,
  all(rf_parametru_itaka$CV_daliu == 5L)
)

write.csv(
  rf_parametru_itaka,
  "rezultatai/random_forest/parametru_itaka.csv",
  row.names = FALSE
)

rf_itaka_grafikui <- bind_rows(
  rf_parametru_itaka %>%
    mutate(imtis = "Mokymo", F1 = mokymo_F1),
  rf_parametru_itaka %>%
    mutate(imtis = "Validavimo", F1 = validavimo_F1)
)

g_rf_parametru_itaka <- ggplot(
  rf_itaka_grafikui,
  aes(
    x = factor(reiksme),
    y = F1,
    color = imtis,
    group = imtis
  )
) +
  geom_line(linewidth = 0.8) +
  geom_point(size = 2.5) +
  geom_errorbar(
    data = rf_itaka_grafikui %>%
      filter(imtis == "Validavimo"),
    aes(ymin = F1 - SD, ymax = F1 + SD),
    width = 0.12
  ) +
  geom_point(
    data = rf_itaka_grafikui %>%
      filter(imtis == "Validavimo", pasirinkta),
    shape = 21,
    size = 4,
    stroke = 1,
    fill = "white",
    color = "black"
  ) +
  facet_wrap(
    ~parametras,
    scales = "free_x",
    nrow = 1
  ) +
  scale_color_manual(
    values = c(
      "Mokymo" = "#D65E92",
      "Validavimo" = "#2878B5"
    )
  ) +
  labs(
    title = "Atsitiktinio miško parametrų įtaka",
    subtitle = "Keičiamas vienas parametras, kiti paliekami ties pasirinktomis reikšmėmis",
    x = "Parametro reikšmė",
    y = "Vidutinis macro-F1",
    color = "Imtis",
    caption = paste(
      "Paklaidos – validavimo ± SD;",
      "baltas taškas – pasirinkta reikšmė"
    )
  ) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom")

print(g_rf_parametru_itaka)

ggsave(
  "grafikai/random_forest/parametru_itaka.png",
  g_rf_parametru_itaka,
  width = 11,
  height = 5,
  dpi = 300,
  bg = "white"
)

print(
  as.data.frame(rf_parametru_itaka),
  row.names = FALSE,
  digits = 6
)





# 19. Pradinio ir parinkto modelių kokybės palyginimas

rf_palyg_cv <- read.csv(
  "rezultatai/random_forest/cv_visi_rezultatai.csv"
)

rf_palyg_best <- read.csv(
  "rezultatai/random_forest/geriausi_parametrai.csv"
)

rf_palyg_duomenys <- bind_rows(
  rf_palyg_cv %>%
    filter(ntree == 500, mtry == 4, nodesize == 1) %>%
    mutate(modelis = "Pradinis"),

  rf_palyg_cv %>%
    filter(kombinacija == rf_palyg_best$kombinacija[1]) %>%
    mutate(modelis = "Parinktas")
)

stopifnot(
  nrow(rf_palyg_best) == 1L,
  all(table(rf_palyg_duomenys$modelis) == 5L)
)

rf_kokybes_palyginimas <- rf_palyg_duomenys %>%
  group_by(modelis) %>%
  summarise(
    macro_F1 = mean(macro_F1),
    balanced_accuracy = mean(balanced_accuracy),
    ROC_AUC = mean(ROC_AUC),
    .groups = "drop"
  )

write.csv(
  rf_kokybes_palyginimas,
  "rezultatai/random_forest/modeliu_kokybes_palyginimas.csv",
  row.names = FALSE
)

rf_kokybe_grafikui <- bind_rows(
  rf_kokybes_palyginimas %>%
    transmute(modelis, rodiklis = "Macro-F1", reiksme = macro_F1),

  rf_kokybes_palyginimas %>%
    transmute(
      modelis,
      rodiklis = "Balansuotas tikslumas",
      reiksme = balanced_accuracy
    ),

  rf_kokybes_palyginimas %>%
    transmute(modelis, rodiklis = "ROC-AUC", reiksme = ROC_AUC)
)

rf_kokybe_grafikui$modelis <- factor(
  rf_kokybe_grafikui$modelis,
  levels = c("Pradinis", "Parinktas")
)

rf_kokybe_grafikui$rodiklis <- factor(
  rf_kokybe_grafikui$rodiklis,
  levels = c("Macro-F1", "Balansuotas tikslumas", "ROC-AUC")
)

g_rf_kokybe <- ggplot(
  rf_kokybe_grafikui,
  aes(x = rodiklis, y = reiksme, fill = modelis)
) +
  geom_col(
    position = position_dodge(width = 0.8),
    width = 0.7
  ) +
  geom_text(
    aes(label = sprintf("%.4f", reiksme)),
    position = position_dodge(width = 0.8),
    vjust = -0.5,
    size = 3.5
  ) +
  scale_fill_manual(
    values = c(
      "Pradinis" = "#9CA3AF",
      "Parinktas" = "#2878B5"
    )
  ) +
  scale_y_continuous(
    limits = c(0, 1),
    breaks = seq(0, 1, 0.2),
    expand = expansion(mult = c(0, 0.06))
  ) +
  labs(
    title = "Pradinio ir parinkto atsitiktinio miško palyginimas",
    subtitle = "Rodiklių vidurkiai tose pačiose penkiose CV dalyse",
    x = NULL,
    y = "CV vidurkis",
    fill = "Modelis"
  ) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom")

print(g_rf_kokybe)

ggsave(
  "grafikai/random_forest/modeliu_kokybes_palyginimas.png",
  g_rf_kokybe,
  width = 9,
  height = 5,
  dpi = 300,
  bg = "white"
)

print(
  rf_kokybes_palyginimas,
  row.names = FALSE,
  digits = 6
)
