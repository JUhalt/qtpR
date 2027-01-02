# Does the function of the package give the same as the code of this study? From the repository: Rscript studies/sim27-converted-results/report/agree.R
suppressMessages(pkgload::load_all(".", quiet = TRUE)); e <- new.env(); for (d in c("sim24-selection-line", "sim25-rounded-results", "sim26-hidden-grids", "sim27-converted-results")) sys.source(file.path("studies", d, "functions.R"), e)
set.seed(7); dif <- c(0, 0, 0); n <- c(tested = 0, skipped = 0, "too few" = 0); ty <- names(e$TYPED)
for (k in 1:(4 * length(ty))) { R <- sample(2:6, 1); L <- sample(c(12, 20, 30), 1); f <- ty[(k - 1) %% length(ty) + 1]; se <- if (grepl("^r typed|half of the corr|r exact", f)) e$sizes(list(200, 60:600, c(100, 300))[[k %% 3 + 1]]) else e$uniform(.03, .15)
  P <- e$hidden_programs(1, R, L, sample(c(0, .1, .2), 1), .1, se, f, sample(c(1, .3), 1)); N <- R * L; src <- if (k %% 2) seq_len(N) else rep(seq_len(ceiling(N / 2)), each = 2)[seq_len(N)]
  b <- e$final_test(P$Y, P$S, P$g, matrix(src, R, L, byrow = TRUE)); a <- check_significance_line(as.vector(t(P$Y)), as.vector(t(P$S)), rep(seq_len(R), each = L), src)
  stopifnot(a$above + a$below == b$n, a$hidden == b$hidden); dif[3] <- max(dif[3], abs(a$shift - b$shift)); if (b$hidden) { n[2] <- n[2] + 1; next }; stopifnot(is.na(a$p) == !b$can); if (!b$can) { n[3] <- n[3] + 1; next }
  n[1] <- n[1] + 1; dif[1:2] <- pmax(dif[1:2], c(abs(a$p - pnorm(-b$zs)), if (is.na(a$power)) 0 else abs(a$power - b$power))) }
print(n); cat(sprintf("largest difference: p %.1e, stated chance %.1e, shift %.1e\n", dif[1], dif[2], dif[3]))
