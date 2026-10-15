library(shiny)

# A source checkout can run without installing a second copy of its own package.
if (!requireNamespace("meta3level", quietly = TRUE)) {
  if (file.exists("../DESCRIPTION") && requireNamespace("pkgload", quietly = TRUE)) {
    pkgload::load_all("..", quiet = TRUE)
  } else stop("请先安装 meta3level；在源码目录运行也可安装 pkgload 后使用本项目。", call. = FALSE)
}

# runApp() uses this directory as its working directory.
helper <- normalizePath(file.path("..", "skills", "meta-analysis-agent", "scripts", "workflow.R"), mustWork = TRUE)
source(helper, local = TRUE, encoding = "UTF-8")
example_file <- normalizePath(file.path("..", "skills", "meta-analysis-agent", "assets", "example-correlations.csv"), mustWork = TRUE)
options(shiny.maxRequestSize = 30 * 1024^2)

ui <- fluidPage(
  tags$head(tags$title("元分析助手"), tags$meta(name = "viewport", content = "width=device-width, initial-scale=1"),
    tags$style(HTML("
      :root{--ink:#172b35;--dim:#62747c;--accent:#166e62;--line:#dce5e7;--paper:#fff;--bg:#f4f7f8}
      body{background:var(--bg);color:var(--ink);font-family:'Segoe UI','Microsoft YaHei',sans-serif;font-size:15px;line-height:1.65}
      .container-fluid{max-width:1160px;margin:auto;padding:30px 24px 48px}
      .brand{display:flex;align-items:center;justify-content:space-between;margin-bottom:24px}
      .brand h1{font-size:26px;font-weight:600;margin:0 0 4px;letter-spacing:.04em}.brand p{color:var(--dim);margin:0}
      .local-badge{background:#e8f1ed;color:#17675c;border-radius:6px;padding:6px 12px;font-size:13px}
      .guide{background:#e9f2ef;border-left:3px solid var(--accent);padding:16px 20px;margin:20px 0 24px;color:#26534a}
      .nav-tabs{border:0;display:flex;gap:6px;margin-bottom:24px;flex-wrap:wrap}.nav-tabs>li>a{border:0!important;color:var(--dim);padding:12px 20px;border-radius:7px;background:transparent}
      .nav-tabs>li.active>a,.nav-tabs>li.active>a:hover{background:var(--accent);color:white;font-weight:600}
      .panel-box{background:var(--paper);border:1px solid var(--line);border-radius:10px;padding:26px;margin-bottom:20px}
      h2{font-size:22px;margin-top:0;font-weight:600}h3{font-size:17px;font-weight:600;margin:8px 0 16px}
      .muted,.help-block{color:var(--dim)}.btn-primary{background:var(--accent);border-color:var(--accent)}.btn-primary:hover{background:#115b50;border-color:#115b50}
      .btn{border-radius:6px;padding:10px 18px;font-size:14px}.form-control{border:1px solid #cbd7dc;border-radius:6px;box-shadow:none;height:40px}
      label{font-weight:500}.shiny-input-container{width:100%!important}.checkbox label{font-weight:400}
      .facts{display:flex;gap:36px;flex-wrap:wrap;margin:18px 0}.fact strong{font-size:24px;display:block}.fact span{color:var(--dim)}
      .step-actions{display:flex;gap:12px;justify-content:flex-end;margin-top:24px;flex-wrap:wrap}
      .notice{padding:14px 18px;border-radius:6px;background:#f6f8f9;margin:14px 0}.warn{background:#fff4dc;color:#7b571b}
      .result-value{font-size:36px;font-weight:600;color:var(--accent);line-height:1.25}.result-ci{color:var(--dim);margin:6px 0 16px}
      .table{font-size:14px}.table>thead>tr>th{border-bottom:1px solid var(--line);font-weight:500;color:var(--dim)}
      pre{white-space:pre-wrap;word-break:break-word;background:#f6f8fa;border:1px solid var(--line);padding:16px;max-height:520px;overflow:auto}
      details{margin:16px 0}summary{cursor:pointer;color:var(--accent);font-weight:500}.footer{font-size:13px;color:var(--dim);margin-top:20px}
      .shiny-output-error-validation{padding:14px;border-radius:6px;background:#fff4dc;color:#7b571b}
      @media(max-width:650px){.container-fluid{padding:18px 14px}.brand{align-items:flex-start;gap:12px}.local-badge{white-space:nowrap}.panel-box{padding:18px}.nav-tabs>li>a{padding:9px 12px}.facts{gap:20px}}
    "))),
  div(class = "brand", div(h1("元分析助手"), p("从一张编码表，走到可理解、可复核的结果")), span(class = "local-badge", "本机运行 · 数据留在本机")),
  div(class = "guide", "第一次使用可以先点“加载示例数据”。我们会检查表格，确认每行代表什么，再给出适合的模型和解释。"),
  tabsetPanel(id = "stage",
    tabPanel("1 看数据", value = "data",
      div(class = "panel-box", h2("从你的编码表开始"), p(class = "muted", "一行一个效应量。可以保留中文列名；同一独立样本的多个效应，共用样本编号。"),
        fluidRow(column(7, fileInput("file", "选择编码表（CSV / TSV / Excel，最多 30 MB）", accept = c(".csv", ".tsv", ".xlsx", ".xls"), buttonLabel = "选择文件", placeholder = "尚未选择文件"), uiOutput("sheet_ui")),
          column(5, h3("暂时没有数据？"), p("用 18 个合成独立样本、36 个相关效应量，体验一次完整分析。"), actionButton("demo", "加载示例数据", class = "btn-primary"))),
        uiOutput("data_summary"), tableOutput("preview"), uiOutput("data_message"),
        tags$details(tags$summary("我的表格至少要有哪些列？"), tags$ul(tags$li("相关：样本编号、r、n。"), tags$li("独立两组 d：样本编号、d、两组样本量。"), tags$li("已有 g：样本编号、g、抽样方差 vi。"), tags$li("OR：样本编号、OR 和 log(OR) 的标准误；四格表等可用高级对话分析。"), tags$li("自定义效应：样本编号、yi、vi，还要说明效应定义。"))),
        div(class = "step-actions", actionButton("to_map", "下一步：确认列映射", class = "btn-primary")))),
    tabPanel("2 确认列", value = "mapping",
      div(class = "panel-box", h2("告诉我们这些列代表什么"), p(class = "muted", "自动选中的列只是候选。请按编码表实际含义确认；不会根据列位置猜测研究变量。"),
        selectInput("measure", "效应量类型", choices = c("相关系数 r" = "r", "独立两组 Cohen's d" = "d", "已计算的 Hedges' g" = "g", "优势比 OR" = "or", "自定义 yi / vi" = "custom")),
        uiOutput("mapping_fields"),
        checkboxInput("sample_ok", "我确认：样本编号代表独立样本；同一样本的多行共用编号", value = FALSE),
        selectInput("dependence", "这些效应是否有复杂的样本/对照依赖？", choices = c("按独立样本分组；允许一个样本有多个效应" = "nested", "每一行都是独立样本" = "independent", "有共享对照、重叠样本或重复测量，需要专门处理" = "complex")),
        textInput("direction", "效应方向说明（用于解释结果，可暂留空）", placeholder = "例如：负相关表示 X 越高，Y 越低；d 为实验组减对照组"),
        div(class = "notice", "文章编号不一定是样本编号：一篇文章的多个独立样本要分别编号；同一样本在多篇文章出现时要识别重叠。"),
        div(class = "step-actions", actionButton("to_plan", "下一步：查看分析方案", class = "btn-primary")))),
    tabPanel("3 定方案", value = "plan",
      div(class = "panel-box", h2("选择你要回答的问题"),
        fluidRow(column(6, selectInput("level", "分析模型", choices = c("根据有效数据推荐" = "auto", "三水平：一样本多个效应" = "three", "普通随机效应：按独立样本分析" = "single"))),
          column(6, selectInput("inference", "推断方式", choices = c("模型推断（默认）" = "model", "CR2：按研究聚类的稳健推断" = "CR2")))),
        p(class = "muted", "CR2 使用 Satterthwaite 系数检验和 HTZ 整体 F。它改变区间与检验，不改变点估计；样本很少时仍可能不稳定。"),
        uiOutput("moderator_ui"), uiOutput("reference_ui"),
        p(class = "muted", "每个调节变量单独拟合。这里的多个连续变量不会进入同一个互相调整的模型。"),
        checkboxInput("leave", "逐一删除效应量/样本，检查结果是否被某一条证据驱动", TRUE),
        checkboxInput("bias", "额外做小研究效应/发表偏倚诊断（不是直接证明发表偏倚）", FALSE),
        tags$details(tags$summary("普通模型的合并相关假设"), numericInput("rho", "如果同一样本有多个效应，先 GLS 合并时假定的 rho", value = .6, min = 0, max = .99, step = .1), p(class = "muted", "rho 是假定值；建议用其他合理值检查敏感性。三水平主模型不使用这个参数构造抽样协方差。")),
        actionButton("check_plan", "生成并核对方案"), uiOutput("plan_summary"),
        div(class = "step-actions", actionButton("run", "开始分析，查看结果", class = "btn-primary")))),
    tabPanel("4 读结果", value = "results",
      uiOutput("result_summary"),
      div(class = "panel-box", h3("查看与带走结果"),
        tabsetPanel(tabPanel("森林图", plotOutput("forest", height = "540px")),
          tabPanel("调节检验", tableOutput("moderators"), tableOutput("component_audit")),
          tabPanel("数据审计", tableOutput("retention"), tableOutput("removed")),
          tabPanel("完整输出", verbatimTextOutput("full_report")),
          tabPanel("代码与环境", verbatimTextOutput("code"), verbatimTextOutput("session"))),
        uiOutput("download_actions")))),
  div(class = "footer", "本地引导版 0.1 · 计算由 meta3level / metafor 完成。此界面不调用语言模型；复杂设计需要进一步分析设计。只支持在本机使用。")
)

server <- function(input, output, session) {
  state <- reactiveValues(data = NULL, source = NULL, sheet = 1, message = NULL, demo = FALSE, plan = NULL, result = NULL)
  invalidate_results <- function() {state$plan <- NULL; state$result <- NULL}
  guarded <- function(code) tryCatch(code, error = function(e) {showNotification(conditionMessage(e), type = "error", duration = NULL); NULL})
  observeEvent(input$demo, {
    state$data <- meta3level::m3read(example_file); state$source <- example_file; state$sheet <- 1; state$message <- NULL; state$demo <- TRUE
    state$sheets <- NULL
    invalidate_results(); updateCheckboxInput(session, "sample_ok", value = FALSE)
    updateSelectInput(session, "measure", selected = "r")
    updateSelectInput(session, "level", selected = "auto")
    updateTextInput(session, "direction", value = "")
  })
  observeEvent(input$file, {
    invalidate_results(); state$data <- NULL; state$demo <- FALSE; state$message <- NULL; state$source <- input$file$datapath
    state$sheets <- NULL; state$sheet <- 1
    updateCheckboxInput(session, "sample_ok", value = FALSE)
    inspected <- guarded(ma_inspect(input$file$datapath))
    # Shiny's temporary file retains the uploaded extension.
    if (is.null(inspected)) return()
    if (inspected$status == "choose_sheet") {state$message <- "请选择实际用于分析的工作表。"; state$sheets <- inspected$sheets}
    else {state$data <- inspected$data; state$sheet <- if (is.null(inspected$sheet)) 1 else inspected$sheet; state$sheets <- NULL}
  })
  output$sheet_ui <- renderUI({if (!is.null(state$sheets)) selectInput("sheet", "选择工作表", choices = c("请选择实际编码表" = "", state$sheets), selected = "")})
  observeEvent(input$sheet, {req(state$source, !is.null(state$sheets), nzchar(input$sheet)); inspected <- guarded(ma_inspect(state$source, sheet = input$sheet)); if (!is.null(inspected)) {state$data <- inspected$data; state$sheet <- input$sheet; state$message <- NULL; invalidate_results()}})
  output$data_summary <- renderUI({req(state$data); div(class = "facts", div(class = "fact", strong(nrow(state$data)), span("原始数据行")), div(class = "fact", strong(ncol(state$data)), span("数据列")), if (state$demo) div(class = "notice", "当前为合成示例，用于演示，不能作为真实研究结论。"))})
  output$preview <- renderTable({req(state$data); utils::head(state$data, 6)}, striped = TRUE, bordered = FALSE)
  output$data_message <- renderUI({if (!is.null(state$message)) div(class = "notice warn", state$message)})
  observeEvent(input$to_map, {if (is.null(state$data)) showNotification("先选择文件或加载示例数据。", type = "message") else updateTabsetPanel(session, "stage", selected = "mapping")})
  candidates <- function(preferred, optional = FALSE) {
    nm <- names(state$data); selected <- intersect(preferred, nm)
    if (length(selected)) selected[1] else if (optional) "" else nm[1]
  }
  output$mapping_fields <- renderUI({req(state$data); nm <- names(state$data); m <- input$measure
    tagList(fluidRow(column(6, selectInput("study", "独立样本编号列", nm, selected = candidates(c("studyID", "样本编号", "研究ID")))),
      column(6, selectInput("effect", "效应编号列（可自动按源行生成）", c("自动生成" = "", nm), selected = candidates(c("effectID", "效应编号"), TRUE)))),
      selectInput("value", "效应量数值列", nm, selected = candidates(switch(m, r = c("r", "相关系数"), d = "d", g = "g", or = c("OR", "or"), custom = "yi"))),
      if (m == "r") selectInput("n", "该效应对应的样本量 n", nm, selected = candidates(c("n", "N", "样本量"))),
      if (m == "d") fluidRow(column(6, selectInput("n1", "第一组样本量 n1", nm, selected = candidates("n1"))), column(6, selectInput("n2", "第二组样本量 n2", nm, selected = candidates("n2")))),
      if (m %in% c("g", "custom")) selectInput("vi", "抽样方差 vi（不是 SE）", nm, selected = candidates("vi")),
      if (m == "or") selectInput("se", "log(OR) 的标准误 SE（不是原始 OR 的 SE）", nm, selected = candidates(c("se", "logOR_se"))))
  })
  output$moderator_ui <- renderUI({req(state$data); nm <- names(state$data)
    tagList(selectInput("cont", "想检查的连续调节变量（可选，自动中心化）", choices = nm, selected = character(), multiple = TRUE),
      selectInput("group", "想比较的分类调节变量（可选）", choices = c("暂不比较" = "", nm), selected = ""))})
  output$reference_ui <- renderUI({req(state$data); if (!is.null(input$group) && nzchar(input$group)) selectInput("reference", "分类比较的参照组", unique(as.character(state$data[[input$group]])))})
  configuration <- reactive({req(state$data, input$study, input$value)
    cfg <- list(measure = input$measure, study = input$study, effect = if (nzchar(input$effect)) input$effect else NULL,
      value = input$value, study_is_independent_sample = isTRUE(input$sample_ok), dependence = input$dependence,
      direction = input$direction, level = input$level, inference = input$inference,
      rho = input$rho, cont = input$cont, groups = if (!is.null(input$group) && nzchar(input$group)) list(list(var = input$group, ref = input$reference)) else list(),
      leave = input$leave, bias = input$bias)
    for (name in switch(input$measure, r = "n", d = c("n1", "n2"), g = "vi", custom = "vi", or = "se")) cfg[[name]] <- input[[name]]
    cfg
  })
  # Clear stale output before check/run events in the same reactive flush.
  observeEvent(configuration(), {invalidate_results()}, ignoreInit = TRUE, priority = 100)
  observeEvent(input$to_plan, {req(state$data); updateTabsetPanel(session, "stage", selected = "plan")})
  observeEvent(input$check_plan, {req(state$data); state$plan <- guarded(ma_plan(state$data, configuration()))})
  output$plan_summary <- renderUI({p <- state$plan; if (is.null(p)) return(div(class = "notice", "确认列映射后，点击“生成并核对方案”。"))
    if (p$status != "ready") return(div(class = "notice warn", p$questions))
    div(class = "notice", h3(if (p$config$level == "three") "分析方案：三水平元分析" else "分析方案：普通随机效应元分析"),
      p(paste0("源数据 ", p$rows, " 行；保留 ", p$effects, " 个效应、", p$studies, " 个独立样本；移除 ", nrow(p$removed), " 行。")),
      p(if (p$config$level == "three") "至少一个样本有多个效应，使用样本/效应嵌套模型。" else "按独立样本建模；多个效应时先合并。"),
      tags$ul(lapply(p$assumptions, tags$li)), p(paste("推断：", if (p$config$inference == "CR2") "CR2 稳健推断" else "模型推断")),
      p(paste("连续调节：", if (length(p$config$cont)) paste(p$config$cont, collapse = "、") else "未选择")),
      p(paste("分类调节：", if (length(p$config$groups)) paste(vapply(p$config$groups, function(g) paste0(g$var, "（参照：", g$ref, "）"), character(1)), collapse = "、") else "未选择")),
      p(paste0("删除分析：", if (p$config$leave) "执行" else "不执行", "；偏倚诊断：", if (p$config$bias) "执行" else "不执行")),
      if (length(p$warnings)) tags$details(tags$summary("准备数据时的警告"), pre(paste(p$warnings, collapse = "\n"))))
  })
  observeEvent(input$run, {req(state$data)
    result <- guarded(withProgress(message = "正在检查并拟合模型", value = 0, {
      p <- ma_plan(state$data, configuration()); state$plan <- p
      if (p$status != "ready") stop(p$questions, call. = FALSE)
      incProgress(.2, detail = "拟合主模型和所选分析")
      out <- ma_run(plan = p); incProgress(.8, detail = "生成结果和审计记录"); out
    }))
    if (!is.null(result)) {state$result <- result; updateTabsetPanel(session, "stage", selected = "results")}
  })
  output$result_summary <- renderUI({x <- state$result
    if (is.null(x)) return(div(class = "panel-box", h2("结果还未生成"), p("先完成列映射，再点击“开始分析”。不会展示未经计算的结果。")))
    tab <- x$result$main$overall; model <- x$result$main$model
    value <- tab$estimate_reported[1]; lower <- tab$ci_lb_reported[1]; upper <- tab$ci_ub_reported[1]
    scale <- x$plan$config$measure; label <- switch(scale, r = "总体相关 r", d = "总体 Hedges' g", g = "总体 Hedges' g", or = "总体 OR", custom = "总体自定义效应")
    null <- if (scale == "or") 1 else 0
    div(class = "panel-box", h2("主模型已完成"), p(paste0(length(unique(model$meta3_data$studyID)), " 个独立样本；建模效应 ", model$k, " 个；合并前有效效应 ", x$plan$effects, " 个。")),
      h3(label), div(class = "result-value", formatC(value, digits = 3, format = "f")),
      div(class = "result-ci", paste0("95% 区间 [", formatC(lower, digits = 3, format = "f"), ", ", formatC(upper, digits = 3, format = "f"), "] · ", if (x$plan$config$inference == "CR2") "CR2 稳健推断" else "模型推断")),
      p(paste0("总 I² = ", formatC(tail(x$result$main$i2$I2_percent, 1), digits = 1, format = "f"), "%；这是模型估计的异质性比例，完整分解见统计输出。")),
      p(if (lower <= null && upper >= null) "区间跨过无效应值，目前证据不足以确定效应方向；这不等于证明没有效应。" else "区间未跨过无效应值。仍需结合效应大小、异质性和研究设计判断实际意义。"),
      if (nzchar(x$plan$config$direction)) p(paste("已记录的方向定义：", x$plan$config$direction)) else p(class = "muted", "方向含义尚未说明，暂不作“更好/更差”的解释。"),
      if (state$demo) div(class = "notice warn", "以上来自合成示例，不能作为真实研究结论。"),
      if (length(x$warnings)) tags$details(tags$summary(paste("执行产生", length(x$warnings), "类警告，点击查看")), pre(paste(x$warnings, collapse = "\n"))))
  })
  output$forest <- renderPlot({req(state$result); meta3level::m3plot(state$result$result, what = "forest")})
  output$moderators <- renderTable({req(state$result); x <- state$result$result; rows <- list()
    for (type in c("cont", "groups")) for (name in names(x[[type]])) {
      item <- x[[type]][[name]]; if (!inherits(item, "meta3_error")) rows[[length(rows) + 1]] <- cbind(variable = name, item$f_test)
    }
    if (length(rows)) do.call(rbind, rows) else data.frame(说明 = "未选择调节变量，或该组件未成功；完整输出保留失败信息。")
  }, digits = 4)
  output$component_audit <- renderTable({req(state$result); state$result$component_audit})
  output$retention <- renderTable({req(state$result); p <- state$result$plan; data.frame(项目 = c("原始行", "保留效应", "独立样本", "移除行"), 数量 = c(p$rows, p$effects, p$studies, nrow(p$removed)))})
  output$removed <- renderTable({req(state$result); d <- state$result$plan$removed; if (!nrow(d)) data.frame(说明 = "没有移除源数据行。") else d[, c(".agent_source_row", ".agent_reason"), drop = FALSE]})
  report <- reactive({req(state$result); paste(capture.output({print(state$result); meta3level::m3report(state$result$result)}), collapse = "\n")})
  script <- reactive({req(state$result); file <- if (state$demo) "example-correlations.csv" else input$file$name; ma_script(state$result$plan$config, file, state$sheet)})
  output$full_report <- renderText(report())
  output$code <- renderText(paste(script(), collapse = "\n"))
  output$session <- renderText({req(state$result); paste(state$result$session, collapse = "\n")})
  output$download_actions <- renderUI({req(state$result); div(class = "step-actions", downloadButton("download_script", "下载完整 R 代码"), downloadButton("download_report", "下载结果报告"))})
  output$download_script <- downloadHandler(filename = function() "meta-analysis.R", content = function(file) {writeLines(enc2utf8(script()), file, useBytes = TRUE)})
  output$download_report <- downloadHandler(filename = function() "meta-analysis-report.txt", content = function(file) {req(state$result); writeLines(enc2utf8(c(report(), "\n执行环境：", state$result$session)), file, useBytes = TRUE)})
}
shinyApp(ui, server)
