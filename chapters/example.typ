#import "../ecnu-thesis.typ": *

= 正文示例
== 研究问题
在此介绍研究背景，说明本文拟回答的问题。引用他人的论述时，在相应语句后标注文献。例如，关于文档结构与排版的说明可参见 Lamport 的著作#cite(<lamport1994>)。

== 材料与方法
=== 符号与公式
在此说明材料与方法。以算术平均值为例，#tab-ref(<tab:symbols>) 列出符号，#eqref(<eq:mean>) 给出定义。

#figure(
  kind: table,
  three-line(
    columns: (auto, auto),
    head: ([符号], [含义]),
    body: (([$n$], [观测值的个数]), ([$x_i$], [第 $i$ 个观测值])),
  ),
  caption: [符号说明],
) <tab:symbols>

$ overline(x) = frac(1,n) sum_(i=1)^n x_i . $ <eq:mean>

=== 结果展示
#fig-ref(<fig:values>) 展示三个示例值。正式写作时，在此描述图中值得关注的差异，并说明其意义。

#ecnu-figure(
  ecnu-barchart(data: ((label: "甲", value: 2), (label: "乙", value: 4), (label: "丙", value: 6)), height: 2.3cm),
  caption: [三个观测值的示例],
  caption-en: [Three illustrative observations],
  lab: "fig:values",
)
