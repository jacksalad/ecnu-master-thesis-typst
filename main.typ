#import "ecnu-thesis.typ": *
#import "meta.typ": meta
#import "fonts.typ": fonts

#show: ecnu-thesis.with(
  ..meta,
  fonts: fonts,
  committee: box-table(
    columns: (1fr, 1fr, 1fr, 1fr),
    head: ([姓名], [职称], [单位], [备注]),
    body: (
      ([委员姓名], [职称], [工作单位], [主席]),
      ([委员姓名], [职称], [工作单位], [委员]),
    ),
  ),
  abstract: [在此简述研究问题、研究方法与主要结论。定稿时，将这段文字和下方关键词替换为论文的实际内容。],
  keywords: ("关键词一", "关键词二", "关键词三"),
  abstract-en: [State the research question, describe the approach, and summarize the main findings. Replace this paragraph and the keywords with the English abstract of your thesis.],
  keywords-en: ("First keyword", "Second keyword", "Third keyword"),
)

#include "chapters/example.typ"
#ecnu-bibliography(path: "refs.bib")
// 如需附录，取消下一行的注释并填写内容。
// #ecnu-appendix([在此填写附录。], title: [补充材料], blind: meta.blind)
#ecnu-acknowledgement([在此感谢对研究和论文写作给予帮助的个人与单位。], title: [致谢], blind: meta.blind, kai: fonts.kai)
