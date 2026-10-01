# meta3level 重构审查

审查日期：2026-10-01。上游基线为 0.6.2，提交
`a66f83b2b1577cacb24029d09dc4a84748091ebe`。本副本版本为
`0.6.2.9000`，保留原有 18 个公开函数及默认模型推断。

## 发现与修复

| 问题 | 影响 | 处理 |
|---|---|---|
| `m3fit()` 的额外参数未保存在审计设置中 | 带 `dfs`、控制参数等的模型与导出脚本可能不同 | 保存参数并用于审计脚本和方差成分约束模型 |
| 三水平模型在 metafor 内部删除缺失调节值，保存的数据仍包含这些行 | 模型行、森林图标签、审计数据及聚类向量可能不一致 | 拟合前统一清理公式所需的行，保存实际拟合数据 |
| 字符型调节名称直接拼成公式 | 带空格或 `+` 等符号的列名被解释为 R 表达式 | 使用语言对象构造字面列名公式；表达式仍通过公式传入 |
| `m3ftest()` 对 z 模型只警告，仍将卡方值返回为 F | 输出标签错误 | 明确报错，要求 t/F 模型 |
| spline 自由度先转整数 | `1.5` 被静默截断为 `1` | 转换前校验有限的正整数 |
| 审计字符串只处理引号和反斜杠 | 含控制字符的路径或列名可能产生非法脚本 | 使用 R 原生字符串转义 |
| 审计 leave-one-effect-out 使用 `interaction()` 的字符串名称 | 含分隔符的不同研究/效应 ID 可能碰撞 | 按原始行索引逐一删除 |
| 方差检验约束一个分量时将另一个已固定分量重新放开 | 全模型与约束模型不再构成正确的嵌套比较 | 保留原固定值；对已固定的目标分量返回“不定义检验” |
| 无截距的单一斜率可被 `m3effect()` 提取为总体效应 | 系数含义容易被误报 | 拒绝无截距模型，要求使用系数或分类组效应结果 |
| 只有常规模型 F 推断 | 不能直接运行研究聚类 CR2/HTZ 分析 | 新增可选 `inference = "CR2"`，缺少依赖或不能估计时明确失败 |

## 结构变化

`R/inference.R` 集中处理模型行筛选、三水平/普通模型分派、CR2 接入和
推断标签。调节、PET-PEESE、完整流程和删除分析共用这一层。
`R/workflow.R` 将三个重复的调节规格运行器合并为共同实现。
`R/aggregation.R` 将可复用的研究内 GLS 合并从发表偏倚模块中独立出来。
审计脚本直接生成拟合调用与推断辅助函数，避免文本替换误改字面列名。

CR2 通过 `metafor::robust()` 的公开 clubSandwich 接口实现：按 `studyID`
聚类，使用 CR2 协方差、Satterthwaite 系数检验与置信区间、HTZ 整体 F。
它不改变点估计、REML/ML 方差估计或似然。metafor 的 robust 模型也用于
预测及绘图，避免表格使用稳健标准误而图形使用普通标准误。
原始系数表保存在 `model$meta3_model_coefficients` 中。

完整流程中的主模型、连续/分类调节、spline、PET-PEESE 和删除分析使用
所选推断方式；研究级选择模型仍使用各自的模型推断。CR2 的低分母自由度
会警告，失败会形成错误或由 `keep = TRUE` 保存为可检查的组件错误。

## 用法

```r
library(meta3level)

# 默认调用保留原有推断
ordinary <- m3run(dat, cont = "age", bias = FALSE, leave = FALSE)

# 在相同数据上使用稳健推断
robust <- m3run(dat, cont = "age", inference = "CR2",
               bias = FALSE, leave = FALSE)
robust$cont[[1]]$f_test

# 高级参数和推断设置会进入原生复现代码
model <- m3fit(dat, mods = ~ age, dfs = "contain", inference = "CR2")
m3code(model, file = "audit.R")
```

CR2 为可选依赖：`install.packages("clubSandwich")`。
`m3fit()` 的新 `inference` 参数必须按名称提供，以维持旧版 dots 的位置行为。
`subset` 和冲突的 `test` 参数不允许通过 dots 覆盖；先筛选数据，并通过
`f` / `inference` 选择推断。

## 验证记录

原版基线：65 项测试通过。新增测试直接比较 clubSandwich 的 CR2/HTZ
结果，并运行不依赖本包分析封装的审计脚本，比较其数值。测试包含三水平
和普通模型、完整流程、分类组效应、spline、PET-PEESE、逐效应量/逐研究
删除、缺失和转换后非有限调节值、特殊列名及字符串转义。

最终结果：79 项测试、391 个断言通过，0 失败、0 错误、0 跳过。测试中
20 条预期警告与原版基线一致，涉及少量研究和输入边界等既有情况。
四个公开示例（相关、独立组 d、OR、普通元分析）均执行成功。
仓库检查通过：34 个 R 文件可解析，31 个 Markdown 文件的本地链接有效，
18 个公开函数均有说明。R CMD check 使用 `--no-manual --no-vignettes`，
结果为 `Status: OK`（0 ERROR、0 WARNING、0 NOTE）；安装、加载、代码、
Rd 帮助和完整测试通过。未编译 LaTeX 手册。

所有 R 执行通过 RStudio MCP 完成；R 4.5.1、metafor 4.8.0、
clubSandwich 0.6.2。日志位于工作区的
`meta3level-refactor-validation-20261001/final/`：
`meta3level.Rcheck/00check.log`、`repository-and-examples.log`、
`build-session.rds` 和 `examples-results.rds`。
基线及最终测试明细分别保存在工作区的
`meta3level-refactor-baseline-tests.rds` 和 `meta3level-refactor-tests.rds`。

## 保留的统计边界

- 三水平接口仍使用对角抽样方差 `V = vi`。CR2 不会自动构造共享被试、
  共享对照等设计下的抽样协方差矩阵。需要完整协方差建模时应直接使用
  metafor 的矩阵 `V` 接口。
- 普通模型的研究内合并仍假定 `rho`，它不是估计得到的相关。
- 自由度极低、类别仅由少数研究支持时，稳健检验也可能不稳定。
- 发表偏倚诊断及 PET-PEESE 需要结合效应量定义和研究设计解释。
- 独立 Agent Skill 的原生模板仍默认使用普通推断；其统计参考文件已增加
  显式 CR2 接入方法，不能将默认模板误称为默认 CR2 工作流。
- 0.6.2 的静态 Word/PDF 说明书为旧版资料；开发版新增参数以当前 R 帮助、
  README 和本记录为准。

## 复核依据

- [metafor robust 接口](https://wviechtb.github.io/metafor/reference/robust.html)
- [metafor rma.mv 的 t/F 与自由度说明](https://wviechtb.github.io/metafor/reference/rma.mv.html)
- [clubSandwich Wald_test](https://jepusto.github.io/clubSandwich/reference/Wald_test.html)
