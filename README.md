# 华东师范大学硕士学位论文模板 · Typst

一份可以直接编译的非官方硕士论文骨架。模板排好中英文封面、声明、答辩委员会、摘要、目录和图表清单。正文使用小四字号、25 磅行距。PDF 第 10 页展示三级标题、带编号的均值公式、三线表、双语图题和参考文献引用。[查看示例 PDF](main.pdf)

## 编译与预览

使用 Typst CLI，在本目录运行与你的字体环境对应的命令。默认配置面向装有宋体、黑体、楷体和 Times New Roman 的 Windows。本示例已用 Typst 0.14.0 编译。

| 字体配置 | 编译命令 |
| --- | --- |
| Windows | `typst compile main.typ` |
| macOS | `typst compile --input fonts=macos main.typ` |
| Linux | `typst compile --input fonts=linux main.typ` |

编译结果写入 `main.pdf`。边写边预览可用 `typst watch main.typ`，macOS 和 Linux 同样传入表中的 `--input` 参数。Typst 读取 `refs.bib`，使用内置的 GB/T 7714—2015 顺序编码样式（`gb-7714-2015-numeric`）生成参考文献。

**检查字体。** 运行 `typst fonts` 查看本机实际可用的字体名，与 [fonts.typ](fonts.typ) 对照。Linux 预设使用 Noto Serif/Sans CJK SC、FandolKai 和 DejaVu Sans Mono。若出现 `unknown font family` 或中文缺字，可修改该预设，或在编译时使用 `--font-path 字体目录`。预设中的 `fake-bold` 供没有独立粗体字形的中文字体使用。

## 换成自己的论文

| 要改的内容 | 文件和位置 |
| --- | --- |
| 封面与论文信息 | [meta.typ](meta.typ)。中文和英文成对填写，例如 `title` 与 `title-en`、`advisor` 与 `advisor-en` |
| 委员会、摘要、关键词、致谢 | [main.typ](main.typ)。`ecnu-thesis.with` 接收前置页内容，文末的 `ecnu-acknowledgement` 接收致谢 |
| 正文章节 | [chapters/example.typ](chapters/example.typ)。模板按章重置公式与图表编号 |
| 引文和文献表 | [refs.bib](refs.bib)。正文写 `#cite(<条目键>)`，文末的 `ecnu-bibliography` 汇总引用 |
| 字体与全局版式 | [fonts.typ](fonts.typ) 管理字体，[ecnu-thesis.typ](ecnu-thesis.typ) 管理排版 |

新增章节时，创建 `chapters/method.typ`，以 `= 研究方法` 开始，在主文件的 `#ecnu-bibliography` 前加入 `#include "chapters/method.typ"`。章节内使用模板的图表辅助函数时，和示例一样在文件首行写 `#import "../ecnu-thesis.typ": *`。

### 常用设置

- **公式字体**　在 `meta.typ` 中设置 `math-font: "word"`（默认，Cambria Math）或 `math-font: "latex"`（New Computer Modern Math）。也可以直接填写本机可用的 OpenType 数学字体族名，例如 `math-font: "DejaVu Math TeX Gyre"`。行内和行间公式会一起切换。找不到指定字体时，Typst 会提示字体缺失并使用内置的 New Computer Modern Math。
- **英文封面**　`title-en` 中的长题名自动换行，每行下划线与该行文字等宽。院系、导师等信息留空时仍保留填写横线。
- **专业学位**　在 `meta.typ` 中设 `deg-type: "professional"`，填写 `category`、`field` 及对应的 `-en` 字段。学术学位使用 `"academic"`。
- **长题目和目录**　中文 `title` 可以用 `|` 指定封面断行。默认的 `toc-style: "numeric"` 在目录中使用 `1`、`1.1`、`1.1.1`。如需中文章号，选择 `"simple"`。如需样张中的双编号，选择 `"official"`。
- **图表与公式**　带双语图题时，给 `ecnu-figure` 传入 `caption`、`caption-en` 和 `lab`；正文用 `#fig-ref(<图标签>)`。三线表见 `three-line`，表格和公式分别用 `tab-ref`、`eqref` 引用。图表清单会自动列出题名和页码。
- **盲审**　`blind: true` 会隐去封面作者、导师和 PDF 作者字段。学号、委员会名单、正文和自引由作者按本次送审要求核对。

## 二次开发

从 `ecnu-thesis` 的 `set page` 和 `show heading` 入手修改版心与标题。`ecnu-leading` 将字号换算为目标基线间距。中文封面、英文封面和前置页的纵向间距分别放在 `cv`、`ecv` 和 `fm` 三组参数中。改题注优先看 `ecnu-figure` 和 `show figure.caption`，以便正文题注和清单条目各自保持正确。

中文封面默认并排显示校徽和书法校名，两者垂直居中。若需换用获准使用的组合图，可将图片保存为 `local-assets/school-mark.svg`，并在 `main.typ` 的 `ecnu-thesis.with(…)` 中加入以下参数。

```typ
cover-mark: image("local-assets/school-mark.svg", height: 24mm),
```

改完后，重新编译默认示例，并用一个带 `|` 的长题目检查封面断行。点击目录、插图清单和附表清单中的条目，核对跳转目标与印刷页码。

## 来源与许可

模板代码和使用文档采用 [MIT 许可证](LICENSE)。学位声明依据华东师范大学学位论文样张，正式提交时请核对所在院系当期版本。校徽取自学校的《标志形态ABC》，书法校名矢量图取自 modern-ecnu-thesis。两项学校标识随模板提供给华东师范大学师生排版学位论文。字体由本机和 Typst 提供。
