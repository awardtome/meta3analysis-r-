library(testthat)
root <- normalizePath("..", mustWork = TRUE)
if (!requireNamespace("meta3level", quietly = TRUE)) pkgload::load_all(root, quiet = TRUE)
source(file.path(root, "skills/meta-analysis-agent/scripts/workflow.R"), local = TRUE, encoding = "UTF-8")
demo <- meta3level::m3read(file.path(root, "skills/meta-analysis-agent/assets/example-correlations.csv"))
cfg <- list(measure = "r", study = "studyID", effect = "effectID", value = "r", n = "n",
  study_is_independent_sample = TRUE, dependence = "nested", level = "auto", inference = "model", leave = FALSE, bias = FALSE)

test_that("unresolved sample independence blocks fitting", {
  unknown <- cfg; unknown$study_is_independent_sample <- FALSE
  plan <- ma_plan(demo, unknown)
  expect_identical(plan$status, "needs_input")
  expect_error(ma_run(plan = plan), "独立样本")
  complex <- cfg; complex$dependence <- "complex"
  expect_identical(ma_plan(demo, complex)$status, "needs_native_model")
})
test_that("plan follows actual independent sample structure", {
  expect_identical(ma_plan(demo, cfg)$config$level, "three")
  single <- demo[!duplicated(demo$studyID), ]
  expect_identical(ma_plan(single, cfg)$config$level, "single")
  wrong <- cfg; wrong$dependence <- "independent"
  expect_error(ma_plan(demo, wrong), "不一致")
})
test_that("OR precision cannot be fabricated", {
  raw <- data.frame(studyID = 1:5, OR = seq(1.2, 2, length.out = 5))
  option <- list(measure = "or", study = "studyID", value = "OR", study_is_independent_sample = TRUE)
  expect_identical(ma_plan(raw, option)$status, "needs_input")
  raw$se <- rep(.2, 5); option$se <- "se"
  expect_identical(ma_plan(raw, option)$status, "ready")
})

test_that("all supported effect mappings preserve the intended scale", {
  raw <- data.frame(studyID = 1:12, d = seq(-.3, .4, length.out = 12), g = seq(-.2, .5, length.out = 12),
    yi = seq(-.1, .6, length.out = 12), OR = exp(seq(-.3, .4, length.out = 12)), n1 = 50, n2 = 60, vi = .04, se = .2)
  smd_reference <- metafor::escalc(measure = "SMD", m1i = raw$d, m2i = rep(0, nrow(raw)),
    sd1i = rep(1, nrow(raw)), sd2i = rep(1, nrow(raw)), n1i = raw$n1, n2i = raw$n2)
  base <- list(study = "studyID", study_is_independent_sample = TRUE, leave = FALSE, bias = FALSE)
  for (measure in c("d", "g", "custom", "or")) {
    option <- base; option$measure <- measure
    option$value <- switch(measure, d = "d", g = "g", custom = "yi", or = "OR")
    if (measure == "d") {option$n1 <- "n1"; option$n2 <- "n2"; option$design <- "independent_groups"}
    if (measure %in% c("g", "custom")) option$vi <- "vi"
    if (measure == "or") option$se <- "se"
    plan <- ma_plan(raw, option)
    expected <- switch(measure, d = smd_reference$yi,
      g = raw$g, custom = raw$yi, or = log(raw$OR))
    expect_equal(plan$data$yi, as.numeric(expected), tolerance = 1e-8)
    expect_equal(plan$data$vi, if (measure == "or") raw$se^2 else if (measure %in% c("g", "custom")) raw$vi else smd_reference$vi)
    fitted <- ma_run(plan = plan)
    expect_true(all(is.finite(fitted$result$main$overall$estimate_reported)))
  }
})
test_that("removed original rows and reasons survive preparation", {
  raw <- demo; raw$r[2] <- 1; raw$n[5] <- 3
  plan <- suppressWarnings(ma_plan(raw, cfg))
  expect_equal(plan$removed$.agent_source_row, c(2L, 5L))
  expect_equal(plan$effects, nrow(raw) - 2L)
  expect_match(plan$removed$.agent_reason[1], "相关系数")
  expect_match(plan$removed$.agent_reason[2], "样本量")
  expect_equal(raw, within(demo, {r[2] <- 1; n[5] <- 3}))
})
test_that("CR2 and model retain estimates but selected inference reaches output", {
  ordinary <- ma_run(demo, cfg)
  robust_cfg <- cfg; robust_cfg$inference <- "CR2"
  robust <- ma_run(demo, robust_cfg)
  expect_equal(ordinary$result$main$model$beta, robust$result$main$model$beta)
  expect_identical(robust$result$main$model$meta3_inference, "CR2")
  expect_true(all(is.finite(robust$result$main$overall$ci_lb_reported)))
})
test_that("moderator audit uses actual fitted sample sizes", {
  raw <- demo; raw$age[1] <- NA
  option <- cfg; option$cont <- "age"; option$groups <- list(list(var = "design", ref = "横断面"))
  fitted <- ma_run(raw, option)
  expect_equal(fitted$component_audit$effects, c(nrow(raw) - 1L, nrow(raw)))
  expect_true(all(fitted$component_audit$status == "已拟合"))
})
test_that("downloaded code reproduces numerical results from the original file", {
  plan <- ma_plan(demo, cfg)
  script <- tempfile(fileext = ".R")
  file <- file.path(root, "skills/meta-analysis-agent/assets/example-correlations.csv")
  writeLines(ma_script(plan$config, file), script, useBytes = TRUE)
  env <- new.env(parent = globalenv())
  invisible(capture.output(sys.source(script, envir = env)))
  expected <- ma_run(plan = plan)$result$main$model
  expect_equal(env$result$main$model$beta, expected$beta)
  expect_equal(env$result$main$model$ci.lb, expected$ci.lb)
})
test_that("Excel with multiple sheets waits for sheet selection", {
  skip_if_not_installed("openxlsx")
  file <- tempfile(fileext = ".xlsx")
  openxlsx::write.xlsx(list(编码 = demo, 说明 = data.frame(note = "说明页")), file)
  expect_identical(ma_inspect(file)$status, "choose_sheet")
  expect_equal(ma_inspect(file, sheet = "编码")$rows, nrow(demo))
})
