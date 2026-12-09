// ============================================================
//  ecnu-thesis.typ —— 华东师范大学学位论文 Typst 模板（非官方，自行实现）
//  v1.0
//  依据：《华东师范大学博士、硕士学位论文基本格式要求》
//        2021 年《华东师范大学全日制研究生手册》"培养要求与学位授予"
//        官方样张（研究生院 / 各院系转载件，出处见 README.md）
//  用法：typst compile main.typ
// ============================================================

// ---------- 字号（中文号数 → pt） ----------
#let zihao-yi      = 26pt    // 一号
#let zihao-xiaoyi  = 24pt    // 小一
#let zihao-er      = 22pt    // 二号
#let zihao-xiaoer  = 18pt    // 小二
#let zihao-xiaosan = 15pt    // 小三
#let zihao-san     = 16pt    // 三号
#let zihao-si      = 14pt    // 四号
#let zihao-xiaosi  = 12pt    // 小四
#let zihao-wu      = 10.5pt  // 五号
#let zihao-xiaowu  = 9pt     // 小五
#let zihao-liu     = 7.5pt   // 六号

// 封面论文题目字号：按字数分档（不含 |）。
// 阈值与 LaTeX 侧 ecnuthesis.sty 的 \ecnu@title@update 完全一致。
// 字数必须用 codepoints() 数：str.len() 在 Typst 里数的是字节（UTF-8 一个汉字 3 字节），
// 12 个汉字会被数成 36，按"超过 32 字"降到四号——v0.x 的封面题目一直是这样错的。
#let ecnu-title-size(title) = {
  let n = title.replace("|", "").codepoints().len()
  if n > 32 { zihao-si }
  else if n > 24 { zihao-san }
  else if n > 18 { zihao-xiaoer }
  else if n > 12 { zihao-xiaoyi }
  else { zihao-yi }
}

// 品牌色（与 LaTeX 侧 ecnuthesis.sty 的 definecolor 完全一致）
#let ecnu-red     = rgb("#9A1E33")   // 华师红
#let ecnu-red-lt  = rgb("#D696A5")   // 浅色
#let ecnu-red-dk  = rgb("#601220")   // 深色

// 1-99 的中文数字（章标题、目录用），与 LaTeX 侧 \chinese{} 一致
#let cn-num(n) = {
  let d = ("", "一", "二", "三", "四", "五", "六", "七", "八", "九")
  if n >= 1 and n <= 99 {
    if n < 10 { d.at(n) }
    else if n == 10 { "十" }
    else if n < 20 { "十" + d.at(n - 10) }
    else { d.at(calc.div-euclid(n, 10)) + "十" + (if calc.rem(n, 10) == 0 { "" } else { d.at(calc.rem(n, 10)) }) }
  } else { str(n) }
}

// ============================================================
//  字体
//  Typst 按"字形"回退：字体链里靠前的字体负责它有的字形。
//  Typst 没有"字体是否已安装"的探测接口（fontspec 那种 IfFontExistsTF
//  在 Typst 里不存在），所以这里提供候选链。
//  main.typ 使用 fonts.typ 的配置，可以按本机字库调整。
// ============================================================
#let default-fonts = (
  song:  ("SimSun", "Songti SC", "Noto Serif CJK SC", "FandolSong"),
  hei:   ("SimHei", "Heiti SC", "Noto Sans CJK SC", "FandolHei"),
  kai:   ("KaiTi", "Kaiti SC", "LXGW WenKai", "FandolKai"),
  latin: ("Times New Roman", "Nimbus Roman", "TeX Gyre Termes"),
  mono:  ("Consolas", "Courier New", "DejaVu Sans Mono"),
  // 数学字体首选 Termes Math：随 TeX Live / MiKTeX 安装，可用 --font-path 指向字体目录；
  // 没有时依次退到 STIX Two / XITS（Times 风格）、Cambria Math（Windows 自带）、Typst 内置的 New Computer Modern。
  math:  ("TeX Gyre Termes Math", "STIX Two Math", "XITS Math", "Cambria Math", "New Computer Modern Math"),
)

// ============================================================
//  行距：规范"行距 25 磅" = 基线间距 25pt
//  Typst 的行距 = 行框高度 + par.leading，而行框高度由字体的 ascender/descender
//  决定，随字体变化（同一行里中英混排时还取两者中较高的）。
//  这里用 text(top-edge/bottom-edge) 把行框固定成 1em（与字体无关），于是
//      leading = 25pt / 12pt - 1em = 1.08333em
//  对任何字体都得到 25pt 基线间距，纯中文行和中英混排行也完全一致，
//  不再需要按字体维护"自然行高"表。
// ============================================================
#let ecnu-leading(body-size: zihao-xiaosi, baseline: 25pt) = (baseline / body-size - 1.0) * 1em

// 带下划线的填空（显式宽高，避免在 auto 列中塌陷）。
// 盒高 1.3em、内容垂直居中：文字的行框是 1em，线落在基线下约 0.25em，不会贴着字底。
#let fillbox(width, content) = box(
  width: width, height: 1.3em,
  stroke: (bottom: 0.6pt),
  align(center + horizon, content),
)

// 三线表（自动加上下粗线、表头细分隔线）
#let three-line(columns: auto, head: (), body: (), caption: none) = {
  // 列数校验：表头与每一行的单元格数必须与列数一致，少写一格时直接报错并指出是第几行。
  let ncols = if type(columns) == int { columns } else { head.len() }
  assert(
    head.len() == ncols,
    message: "three-line: 表头列数（" + str(head.len()) + "）与 columns（" + str(ncols) + "）不一致",
  )
  // 版式与 LaTeX 侧（booktabs + 正文 25pt 行距）逐项一致：顶线/底线 1pt、中线 0.5pt，
  // 列内边距 6pt（\tabcolsep），数据行行距 25pt；表头与首末行靠规则线一侧多留白，
  // 相当于 booktabs 的 \aboverulesep / \belowrulesep。
  let rows = body.map(r => if type(r) == array { r } else { (r,) })
  let nrow = rows.len()
  let inset = (x: 6pt, y: 6.5pt)
  let head-cells = head.map(c => table.cell(inset: (x: 6pt, top: 10.3pt, bottom: 8.1pt), c))
  let cells = ()
  for (i, row) in rows.enumerate() {
    assert(
      row.len() == ncols,
      message: "three-line: 第 " + str(i + 1) + " 行的单元格数（" + str(row.len()) + "）与列数（" + str(ncols) + "）不一致",
    )
    for c in row {
      let top = if i == 0 { 10.3pt } else { 6.5pt }
      let bottom = if i == nrow - 1 { 8.1pt } else { 6.5pt }
      cells = cells + (table.cell(inset: (x: 6pt, top: top, bottom: bottom), c),)
    }
  }
  let t = table(
    columns: columns,
    stroke: none,
    align: center + horizon,
    inset: inset,
    table.hline(stroke: 1pt),
    table.header(..head-cells),
    table.hline(stroke: 0.5pt),
    ..cells,
    table.hline(stroke: 1pt),
  )
  // 传了 caption 就包成 figure(table(...))：于是表也能自动编号（表 2-1）、带题注、能被 tab-ref 引用
  if caption == none { t } else { figure(t, caption: caption, kind: table) }
}

// 全框线表格（答辩委员会名单等，官方样张用全框线而非三线表）
#let box-table(columns: auto, head: (), body: (), caption: none) = {
  let cells = ()
  for r in body {
    if type(r) == array { cells = cells + r } else { cells = cells + (r,) }
  }
  // 行高 22.75pt：行框 1em（固定 top/bottom-edge 的正文设置下为 10.5pt）+ 上下内边距 6.1pt
  let t = table(
    columns: columns,
    stroke: 0.5pt,
    align: center + horizon,
    inset: (x: 8pt, y: 6.1pt),
    table.header(..head),
    ..cells,
  )
  if caption == none { t } else { figure(t, caption: caption, kind: table) }
}

// 符号表
#let notation-entry(symbol, meaning) = ([#symbol], [meaning])
#let notation(title: [符 号 说 明], body, font: none) = {
  pagebreak(weak: true)
  let t = if font == none {
    text(size: zihao-san, weight: "bold")[#title]
  } else {
    text(font: font, size: zihao-san, weight: "bold")[#title]
  }
  align(center, t)
  v(0.5cm)
  body
}

// 图表的补充说明（font 留空时继承文档正文字体，跟随用户在 fonts: 里设定的字体）
// 必须紧跟在图/表之后。五号字、首行缩进 2 字符（官方样张每段都缩进），与 LaTeX 侧的
// \figsource / \tabnote 一致。不能包一层 block(...)：Typst 对 block 里的第一段不加首行缩进
//（即使 first-line-indent.all 为 true），直接用 align(...) 才会缩进。
#let fig-source(src, font: none) = align(left, text(size: zihao-wu, ..(if font == none { (:) } else { (font: font) }))[资料来源：#src])
#let tab-note(note, font: none) = align(left, text(size: zihao-wu, ..(if font == none { (:) } else { (font: font) }))[注：#note])

// 行内盒子，按基线对齐。Typst 把行内盒子的底边对齐到基线，而正文行框的 bottom-edge
// 是 -0.12em（见"行距"一节），盒子里的文字因此比同行文字高 0.12em（实测 1.44pt）。
// 盒子内把 bottom-edge 设回 baseline 即可对齐。交叉引用、目录点线都用它。
#let ibox(body) = box({ set text(bottom-edge: "baseline"); body })

// ============================================================
//  伪粗体
//  Windows 的 SimSun / SimHei / KaiTi 没有粗体字形，Typst 也不做伪粗，
//  weight: "bold" 对它们等于没加粗 —— "粗黑体"标题、封面题目、*强调* 全是常规字重。
//  fonts.typ 的 fake-bold 为 true 时，
//  模板用 text(stroke:) 把笔画加粗约 0.015em，观感与 LaTeX 侧 XeTeX 的伪粗一致。
//  用法：中文字体的粗体写成 text(font: song, size: 12pt, ..bk, [...])；
//  正文里的 *强调* 由 ecnu-strong 处理（中文伪粗，西文用 Times 的真粗体，不叠加描边）。
// ============================================================
#let fake-bold-stroke = 0.015em + black
#let cjk-run = regex("[\\u{2E80}-\\u{9FFF}\\u{F900}-\\u{FAFF}\\u{FF00}-\\u{FFEF}\\u{3000}-\\u{303F}]+")
#let ecnu-strong(it, fake: false) = {
  // Typst 0.14 的 strong 只有 body（没有 text 字段），body 里可以有任意内容；
  // 用正则 show 规则只给汉字描边，西文用 Times 的真粗体。正则必须写成字面量：show 不接受变量。
  set text(weight: "bold")
  if fake {
    show regex("[
\\u{2E80}-\\u{9FFF}\\u{F900}-\\u{FAFF}\\u{FF00}-\\u{FFEF}\\u{3000}-\\u{303F}]+"): set text(stroke: fake-bold-stroke)
  }
  it.body
}

// ============================================================
//  附录编号
//  Typst 的标题计数器只会一直加下去。"附录 A、B …"的起始章号记在 state 里，
//  读取用 .final()（全文终值），所以在任何位置求值结果都一样 —— 引用处重新求值
//  编号函数也不会出错。
// ============================================================
#let ecnu-appendix-start = state("ecnu-appendix-start", none)
// 章号 n 的"编号文字"：正文章是阿拉伯数字，附录章是字母
#let ecnu-chapter-code(n) = context {
  let s = ecnu-appendix-start.final()
  if s != none and n >= s { numbering("A", n - s + 1) } else { str(n) }
}
#let ecnu-heading-number = (..n) => context {
  let p = n.pos()
  let s = ecnu-appendix-start.final()
  let in-appx = s != none and p.at(0) >= s
  if p.len() == 1 {
    if in-appx { "附录 " + numbering("A", p.at(0) - s + 1) } else { "第" + cn-num(p.at(0)) + "章" }
  } else if in-appx {
    numbering("A", p.at(0) - s + 1) + "." + p.slice(1).map(str).join(".")
  } else { p.map(str).join(".") }
}

// 交叉引用助手：Typst 原生 @ref 已经给出"图 3-1""式 (2-1)"这类形式，
// 这里补上"第 N 章""第 N.N 节"这种中文论文常用的说法。
// 章引用：正文写"第二章"，附录写"附录 A"（原生 ref 对附录会写成"第 附录 A 章"）
#let chap-ref(label) = context {
  let p = counter(heading).at(locate(label))
  let s = ecnu-appendix-start.final()
  if s != none and p.first() >= s { [附录 #numbering("A", p.first() - s + 1)] }
  else { [第#cn-num(p.first())章] }
}
#let sec-ref(label) = [第 #ref(label, form: "normal") 节]
// 图 / 表 / 公式的引用助手，与 LaTeX 侧的 \figref \tabref \eqrefn 一一对应。
//
// 为什么不用原生 #ref()：Typst 的 #ref() 会把图表的 numbering 函数在"引用处"重新求值，
// 于是跨章引用会显示成引用处的章号 —— 第一章的图在第二章被引用，会显示成"图 2-1"。
// 正确做法：locate() 拿到被引对象的位置，再按该位置查计数器。
// 注意 counter(figure.where(kind: image)) 必须用类型谓词 image / table，用字符串 "image" 会恒为 0。
// pre: none 只输出编号（如"见表 5-1"→"见 5-1"）。
#let fig-ref(label, pre: "图") = context {
  let loc = locate(label)
  let ch = counter(heading).at(loc).at(0, default: 1)
  let k = counter(figure.where(kind: image)).at(loc).first()
  let num = ibox[#ecnu-chapter-code(ch)-#str(k)]
  if pre == none { num } else { ibox[#pre~#num] }
}
#let tab-ref(label, pre: "表") = context {
  let loc = locate(label)
  let ch = counter(heading).at(loc).at(0, default: 1)
  let k = counter(figure.where(kind: table)).at(loc).first()
  let num = ibox[#ecnu-chapter-code(ch)-#str(k)]
  if pre == none { num } else { ibox[#pre~#num] }
}
#let eqref(label, pre: "式") = context {
  let loc = locate(label)
  let ch = counter(heading).at(loc).at(0, default: 1)
  let k = counter(math.equation).at(loc).first()
  let num = ibox[(#ecnu-chapter-code(ch)-#str(k))]
  if pre == none { num } else { ibox[#pre~#num] }
}
// 代码清单的引用（#ecnu-code 的题注按章编号"代码 3-1"）
#let code-ref(label, pre: "代码") = context {
  let loc = locate(label)
  let ch = counter(heading).at(loc).at(0, default: 1)
  let k = counter(figure.where(kind: raw)).at(loc).first()
  ibox[#pre~#ecnu-chapter-code(ch)-#str(k)]
}

// ============================================================
//  中英双语题注（可选）
//  中文题注进"插图清单"，英文题注紧排在中文题注之下、不进清单。
//  图号自动计算。例：
//    #ecnu-figure(image("fig.png"), caption: [中文题注], caption-en: [English caption], lab: "fig:x")
// ============================================================
// lab：图表标签名（如 "fig:result"）。带英文题注的图被包在 block 里，外层写的 <fig:x>
// 会挂到 block 上而不是 figure 上，#fig-ref 就会数错编号；用 lab 把标签挂到 figure 本身。
#let ecnu-figure(body, caption: none, caption-en: none, source: none, kind: image, lab: none, ..args) = {
  // 把译题排在原生题注里：表的双语题注都在上方，图的都在下方。
  // 清单仍读取原生 caption 的中文内容，定位和编号也由 figure 自己维护。
  show figure.caption: cap => {
    cap
    if caption-en != none {
      context {
        let loc = cap.location()
        let ch = counter(heading).at(loc).first()
        let num = counter(figure.where(kind: kind)).at(loc).first()
        block(above: 13.4pt, align(center, text(size: zihao-wu, lang: "en")[
          #if kind == table [Table] else [Figure] #ecnu-chapter-code(ch)-#num#h(0.7em)#caption-en
        ]))
      }
    }
    if source != none and kind != table { block(above: 4pt, width: 100%, fig-source(source)) }
  }
  let contents = if source != none and (kind == table or caption == none) {
    stack(dir: ttb, spacing: 4pt, align(center, body), block(width: 100%, fig-source(source)))
  } else { body }
  [#figure(contents, caption: caption, kind: kind, ..args)#if lab != none { label(lab) }]
}

// ============================================================
//  封面纵向间距（pt）
//  中文封面按 生命科学学院硕士 Word 样张的整页校准，英文封面按相同的页面分区排版。
//  校准时逐项测量成品 PDF 的文字基线，
//  直到与样张目标的偏差小于 0.5pt。LaTeX 侧 ecnuthesis.sty 里有一一对应的同名长度，
//  两套模板的封面因此逐元素对齐。手动改封面间距时改这里即可。
// ============================================================
// 前置页纵向间距（pt）。目标位置同样取自 2020 年研究生手册样张的逐元素实测
// （声明页第 9 页、答辩委员会第 10 页、摘要第 11–12 页、目录第 13 页），
// LaTeX 侧 ecnuthesis.sty 的 \ecnu@fm@* 一一对应。
//   页顶 → 标题 的数值让标题基线落在：声明/答辩委员会页 95pt，摘要/目录页 90pt。
//   声明页：五号字、行距 18pt；目录/清单条目：统一 17.8pt 行距（见 outline-pitch）。
#let outline-pitch = 17.8pt
// 条目块的下间距 = 行距 − 行框(12pt)，使相邻条目基线间距恰为 17.8pt
#let outline-entry-below = outline-pitch - 12pt
#let fm = (
  d-top: 16.8,     // 页顶 → 原创性声明 标题
  d-p1: 10.3,       // → 第一段（首行基线在标题下 21.5pt）
  d-sig1: 13.5,     // → 作者签名
  d-date1: 13.0,    // → 日期
  d-t2: 59.7,      // → 著作权使用声明 标题
  d-p2: 10.3,       // → 第二段
  d-belong: 13.5,   // → 本学位论文属于
  d-i1: 13.0,       // → （　　）1.
  d-i2: 13.3,       // → （　　）2.
  d-sig2: 13.7,     // → 导师签名 本人签名
  d-date2: 12.7,    // → 年 月 日
  d-note: 36.8,    // → 涉密说明
  b-top: 23.0,    // 本科生两页声明（无官方样张，两套统一）：页顶 → 标题
  b-p: 6.0,       // → 第一段
  b-sign: 36.0,   // → 签名行
  b-date: 5.0,    // → 日期
  c-top: 38.8,     // 答辩委员会：页顶 → 标题
  c-table: 19.2,    // → 表格
  a-top: 4.8,     // 摘要：页顶 → 标题
  a-p: 36.6,       // → 摘要正文
  a-kw: 56.2,      // → 关键词（空一行）
  e-top: 4.8,    // 英文摘要：页顶 → 标题
  e-p: 8.1,       // → 正文
  e-kw: 38.0,     // → Keywords
  t-top: 3.9,     // 目录/清单：页顶 → 标题
  t-first: 6.2,    // → 第一个条目
)

#let cv = (
  top: 11.0,      // 页顶 → 首行（首行行顶落在 2.54cm）
  a: 13.0,         // 首行 → 分类号行
  gutter: 13.0,    // 分类号行 → 密级行
  b: 75.2,        // 密级行 → 校徽
  c: 33.5,        // 校徽 → East China Normal University
  d: 17.5,         // → 学位论文
  e: 19.2,         // → MASTER'S DISSERTATION
  f: 46.0,        // → 论文题目
  g: 40.1,        // → 信息栏
  info-y: 9.8,    // 信息栏行内边距（单行节距 31.2pt）
  h: 72.4,        // → 日期
)
#let ecv = (
  top: 13.6,      // 页顶 → 首行
  a: 24.2,        // → University code
  b: 138.2,        // → East China Normal University
  c: 82.1,        // → Title:
  d: 20.4,        // → 英文题目
  e: 12.0,         // → 题目下的横线
  f: 96.7,        // → 信息栏
  row-y: 9.4,    // 信息栏行内边距（单行节距 31.2pt）
  rule: 4.5,      // 填空线在文字下的内边距
  g: 83.4,        // → 日期
)

// ============================================================
//  主函数
// ============================================================
#let ecnu-thesis(
  title: "", title-en: "",
  author: "", author-en: "",
  student-id: "",
  department: "", department-en: "",
  major: "", major-en: "",
  direction: "", direction-en: "",
  category: "", category-en: "",
  field: "", field-en: "",
  advisor: "", advisor-en: "",
  clc: "", secret: "",
  degree: "硕士",
  deg-type: "academic",
  entrance: "fulltime",   // fulltime 全日制 / parttime 非全日制 / employed 在职攻读
  equivalent: false,
  blind: false,
  // 最小报告骨架模式：省略封面（中/英）、声明、答辩委员会等学位论文专属部件
  minimal: false,
  // 供自定义主文件选择章节使用。
  profile: "generic",
  year: 2026, month: 5, month-en: "May",
  // 版式开关（在 meta.typ 设置）
  toc-style: "official",     // official："1（第一章）引言 / 1.1（第一节）题名"；simple："第一章 引言 / 1.1 题名"
  abstract-title: "内容摘要",
  citation: "super",         // super 上标 [1] | inline 行内 [1]
  list-all-refs: false,      // 仅用于 ecnu-bibliography(full:)，见 main.typ
  version: "1.0",
  fonts: default-fonts,
  cover-mark: none,
  baseline: 25pt,
  leading: none,             // 直接给 par.leading 覆盖默认的 25pt 基线间距
  body-size: zihao-xiaosi,
  committee: none,
  abstract: none, keywords: (),
  abstract-en: none, keywords-en: (),
  doc,
) = {
  let song = fonts.song
  let hei = fonts.hei
  let kai = if "kai" in fonts { fonts.kai } else { default-fonts.kai }
  let latin = fonts.latin
  let mono = if "mono" in fonts { fonts.mono } else { default-fonts.mono }
  let math-fonts = if "math" in fonts { fonts.math } else { default-fonts.math }
  // 伪粗体：中文字体没有粗体字形时用描边加粗（见文件头"伪粗体"一节）。
  // bk 是中文粗体的命名参数组，写成 text(font: song, size: 12pt, ..bk, [...])。
  let fake-bold = "fake-bold" in fonts and fonts.fake-bold
  let bk = if fake-bold { (weight: "bold", stroke: fake-bold-stroke) } else { (weight: "bold",) }
  // 正文字体链：西文优先（否则西文会被中文字体的西文字形接管），再接中文字体
  let cjk = if "body" in fonts { fonts.body } else { latin + song }
  let lead = if leading != none { leading } else { ecnu-leading(body-size: body-size, baseline: baseline) }
  // 标题里的 | 是封面手动断行符，声明页与 PDF 元数据里要去掉
  let title-plain = title.replace("|", "")
  let official-toc = toc-style != "simple"

  // 注意 "#degree" 与后面的汉字之间不能留空格：Typst 会把中日韩文字之间的空格原样印出来
  let header-text = if deg-type == "professional" {
    "华东师范大学" + degree + "专业学位论文"
  } else {
    "华东师范大学" + degree + "学位论文"
  }
  let deg-title = if deg-type == "professional" {
    degree + "专业学位论文"
  } else if degree == "学士" { "学士学位论文" } else { degree + "学位论文" }
  // 官方《2021 年研究生手册》封面左上角的几种情形（学士为本科生毕业论文封面写法）
  let doctype = if equivalent {
    [#year 年度同等学力申请#(degree + "学位论文")]
  } else if deg-type == "professional" {
    if entrance == "employed" {
      [#year 年度在职攻读#(degree + "专业学位学位论文")（在职攻读专业学位人员）]
    } else if entrance == "parttime" {
      [#year 届#(degree + "专业学位研究生学位论文")（非全日制研究生）]
    } else {
      [#year 届#(degree + "专业学位研究生学位论文")]
    }
  } else if degree == "学士" {
    [#year 届本科生学士学位论文]
  } else {
    [#year 届研究生#(degree + "学位论文")]
  }
  // 官方样张：全大写（"DOCTORAL DISSERTATION"）
  let deg-title-en = if deg-type == "professional" {
    "MASTER'S DEGREE THESIS (PROFESSIONAL)"
  } else if degree == "学士" { "BACHELOR'S THESIS" }
  else if degree == "硕士" { "MASTER'S DISSERTATION" } else { "DOCTORAL DISSERTATION" }
  let doctype-en = if deg-type == "professional" {
    [Thesis for Master's Degree (Professional) in #year]
  } else {
    [Dissertation for #if degree == "学士" [bachelor's] else if degree == "硕士" [master's] else [doctoral] degree in #year]
  }
  let author-shown = if blind { "" } else { author }
  let advisor-shown = if blind { "" } else { advisor }
  let author-en-shown = if blind { "" } else { author-en }
  let advisor-en-shown = if blind { "" } else { advisor-en }
  // 封面信息栏（官方样张：四号宋体加粗）
  // 宋体没有原生粗体时，按字段自身字号描边，对齐 Word 封面题名与信息栏的字重。
  let cover-bold(size) = if fake-bold {
    (weight: "bold", stroke: (size * 0.04) + black)
  } else { (weight: "bold",) }
  let info-row(label, value) = (
    text(font: song, size: zihao-si, ..cover-bold(zihao-si), label),
    box(width: 7.2cm, stroke: (bottom: 0.45pt), inset: (bottom: 2pt), align(left, text(font: song, size: zihao-si, ..cover-bold(zihao-si), value))),
  )

  // ================= 封面（中文） =================
  // 版式：各元素的纵向位置参照 生命科学学院硕士 Word 封面，
  // 与 LaTeX 侧完全一致。用 stack(spacing: 0pt) 串起来，元素之间只有显式的 v()，
  // 不受 block 默认间距影响。
  if not minimal {
    {
      set page(margin: (x: 2.5cm, y: 2cm), header: none, footer: none)
      set text(font: cjk, size: zihao-si, lang: "zh")
      set par(leading: 0.55em, first-line-indent: (amount: 0pt, all: false))
      // 论文题目：字号按字数分档；多行时逐行画下划线；标题里的 | 指定手动断行点。
      // underline() 默认 evade: true，会绕开笔画把线画成一段一段的，而且默认位置贴着基线、
      // 切进字的下半部分。这里关掉 evade，并把线放到基线下 0.39em、粗 0.4pt，
      // 与 LaTeX 侧 \CJKunderline 的实测位置（26pt 字基线下 10.2pt）一致。
      let tsize = ecnu-title-size(title)
      let info-rows = if deg-type == "professional" {
        (info-row([院　　　系：], department), info-row([专业学位类别：], category),
         info-row([专业学位领域：], field), info-row([指导教师：], advisor-shown),
         info-row([学位申请人：], author-shown))
      } else {
        (info-row([院　　系：], department), info-row([专　　业：], major),
         info-row([研究方向：], direction), info-row([指导教师：], advisor-shown),
         info-row([学位申请人：], author-shown))
      }
      stack(dir: ttb, spacing: 0pt,
        // 首行行顶落在 2.54cm（Word 默认上边距）处
        v(cv.top * 1pt),
        doctype,
        v(cv.a * 1pt),
        grid(
          columns: (1fr, auto),
          row-gutter: cv.gutter * 1pt,
          [分类号：#fillbox(3.6cm, clc)],
          [学校代码：#fillbox(3cm, "10269")],
          [密　级：#fillbox(3.6cm, secret)],
          [学　　号：#fillbox(3cm, student-id)],
        ),
        v(cv.b * 1pt),
        align(center, if cover-mark == none {
          grid(
            columns: (auto, auto), column-gutter: 4mm, align: horizon,
            image("assets/ecnu-emblem.svg", height: 24mm),
            image("assets/ecnu-name.svg", height: 17mm),
          )
        } else { cover-mark }),
        v(cv.c * 1pt),
        align(center, text(size: 18pt, weight: "bold", "East China Normal University")),
        v(cv.d * 1pt),
        align(center, text(font: hei, size: zihao-er, ..bk, deg-title)),
        v(cv.e * 1pt),
        align(center, text(size: 16pt, weight: "bold", deg-title-en)),
        v(cv.f * 1pt),
        align(center)[
          #text(font: song, size: tsize, ..cover-bold(tsize))[论文题目：]
          #text(font: song, size: tsize, ..cover-bold(tsize),
            underline(stroke: 0.4pt, offset: 0.39em, evade: false, title.split("|").join(linebreak())))
        ],
        v(cv.g * 1pt),
        align(center, table(
          columns: (auto, auto), align: (right, left), stroke: none,
          inset: (x: 0.4em, y: cv.info-y * 1pt),
          ..info-rows.flatten(),
        )),
        v(cv.h * 1pt),
        align(center, text(font: song, size: zihao-si, [#year 年 #month 月])),
      )
      pagebreak()
    }
  }

  // ================= 封面（英文） =================
  // 字段与题名字体取自样张，两端对齐题名、填表和日期区。
  if not minimal {
    {
      set page(margin: (x: 2.5cm, y: 2cm), header: none, footer: none)
      set text(font: latin, size: zihao-wu, lang: "en")
      set par(leading: 0.6em, first-line-indent: (amount: 0pt, all: false))
      // 填空线：文字在线上方，线在基线下约 4pt（box 底边留内边距；不留的话线正好切过文字底部）。
      let en-row(label, value, width: 9.1cm) = (
        label,
        box(width: width, stroke: (bottom: 0.6pt), inset: (bottom: ecv.rule * 1pt), align(left, value)),
      )
      let en-rows = if deg-type == "professional" {
        (en-row([Department/School:], department-en), en-row([Category:], category-en),
         en-row([Field:], field-en), en-row([Supervisor:], advisor-en-shown),
         en-row([Candidate:], author-en-shown))
      } else {
        (en-row([Department/School:], department-en), en-row([Major:], major-en),
         en-row([Research direction:], direction-en), en-row([Supervisor:], advisor-en-shown),
         en-row([Candidate:], author-en-shown))
      }
      stack(dir: ttb, spacing: 0pt,
        v(ecv.top * 1pt),
        grid(columns: (1fr, auto), doctype-en, [Student ID: #student-id]),
        v(ecv.a * 1pt),
        align(right)[University code: 10269],
        v(ecv.b * 1pt),
        // 官方样张：East China Normal University 与 Title 均为 16pt Times New Roman Bold
        align(center, text(size: 16pt, weight: "bold", "East China Normal University")),
        v(ecv.c * 1pt),
        align(center, text(size: zihao-wu, weight: "bold", "Title:")),
        v(ecv.d * 1pt),
        align(center, text(size: 16pt, weight: "bold", title-en)),
        v(ecv.e * 1pt),
        line(length: 100%, stroke: 0.5pt),
        v(ecv.f * 1pt),
        align(center, text(size: 12pt, weight: "bold")[
          #table(
            columns: (10em, auto), align: (right, left), stroke: none,
            inset: (x: 0.6em, y: ecv.row-y * 1pt),
            ..en-rows.flatten(),
          )
        ]),
        v(ecv.g * 1pt),
        align(center, text(size: zihao-wu, [#month-en #year])),
      )
      pagebreak()
    }
  }

  // ================= 声明页 =================
  // 版式按官方样张（2020 年研究生手册样张第 9 页扫描件）校准：五号字、行距 18pt，各段之间是 fm 表里的
  // 显式间距；文字是研究生院的官方文本，不要改动。stack(spacing: 0pt) 保证只有显式 v()。
  if not minimal {
    if degree == "学士" {
      // 本科生：诚信承诺 + 使用授权说明（各一页）。没有官方扫描件可量，
      // 两套模板用同一组数值：小四、行距 22pt，标题行顶 2.54cm。
      for (title, paras, sign-l, sign-r, date-right) in (
        ([华东师范大学学位论文诚信承诺],
         ([本毕业论文是本人在导师指导下独立完成的，内容真实、可靠。本人在撰写毕业论文过程中不存在请人代写、抄袭或者剽窃他人作品、伪造或者篡改数据以及其他学位论文作假行为。],
          [本人清楚知道学位论文作假行为将会导致行为人收到不授予/撤销学位、开除学籍等处理（处分）决定。本人如果被查证在撰写本论文过程中存在学位论文作假行为，愿意接受学校依法作出的处理（处分）决定。]),
         [承诺人签名：], none, false),
        ([华东师范大学学位论文使用授权说明],
         ([本论文的研究成果归华东师范大学所有，本论文的研究内容不得以其它单位的名义发表。本学位论文作者和指导教师完全了解华东师范大学有关保留、使用学位论文的规定，即：学校有权保留并向国家有关部门或机构送交论文的复印件和电子版，允许论文被查阅和借阅；本人授权华东师范大学可以将论文的全部或部分内容编入有关数据库进行检索、交流，可以采用影印、缩印或其他复制手段保存论文和汇编本学位论文。],
          [保密的毕业论文（设计）在解密后应遵守此规定。]),
         [作者签名：], [导师签名：], true),
      ) {
        set page(margin: (x: 3.17cm, y: 2.54cm), header: none, footer: none)
        set text(font: cjk, size: zihao-xiaosi, lang: "zh", top-edge: 0.8em, bottom-edge: -0.2em)
        set par(leading: 10pt, first-line-indent: (amount: 2em, all: true), justify: true)
        set align(left)
        stack(dir: ttb, spacing: 0pt,
          v(fm.b-top * 1pt),
          align(center, text(font: hei, size: zihao-si, ..bk, title)),
          v(fm.b-p * 1pt),
          paras.join(parbreak()),
          v(fm.b-sign * 1pt),
          grid(columns: (1fr, 1fr), sign-l, if sign-r == none { none } else { sign-r }),
          v(fm.b-date * 1pt),
          if date-right { align(right)[日期：　　　年　　月　　日#h(1em)] } else { [日期：　　　年　　月　　日] },
        )
        pagebreak()
      }
    } else {
      {
        set page(margin: (x: 3.17cm, y: 2.54cm), header: none, footer: none)
        set text(font: cjk, size: zihao-wu, lang: "zh", top-edge: 0.8em, bottom-edge: -0.2em)
        set par(leading: 7.5pt, first-line-indent: (amount: 2em, all: true), justify: true)
        set align(left)
        let label = body => text(font: song, ..bk, body)
        stack(dir: ttb, spacing: 0pt,
          v(fm.d-top * 1pt),
          align(center, text(font: hei, size: zihao-si, ..bk, [华东师范大学学位论文原创性声明])),
          v(fm.d-p1 * 1pt),
          [郑重声明：本人呈交的学位论文《#title-plain》，是在华东师范大学攻读硕士/博士（请勾选）学位期间，在导师的指导下进行的研究工作及取得的研究成果。除文中已经注明引用的内容外，本论文不包含其他个人已经发表或撰写过的研究成果。对本文的研究做出重要贡献的个人和集体，均已在文中作了明确说明并表示谢意。],
          v(fm.d-sig1 * 1pt),
          label[作者签名：#box(width: 3.8cm, stroke: (bottom: 0.45pt))],
          v(fm.d-date1 * 1pt),
          label[日期：　　　年　　月　　日],
          v(fm.d-t2 * 1pt),
          align(center, text(font: hei, size: zihao-si, ..bk, [华东师范大学学位论文著作权使用声明])),
          v(fm.d-p2 * 1pt),
          [《#title-plain》系本人在华东师范大学攻读学位期间在导师指导下完成的硕士/博士（请勾选）学位论文，本论文的著作权归本人所有。本人同意华东师范大学根据相关规定保留和使用本学位论文，并向主管部门和学校指定的相关机构送交学位论文的印刷版和电子版；允许学位论文进入华东师范大学图书馆及数据库被查阅、借阅；同意学校将学位论文加入全国博士、硕士学位论文共建单位数据库进行检索，将学位论文的标题和摘要汇编出版，采用影印、缩印或者其它方式合理复制学位论文。],
          v(fm.d-belong * 1pt),
          [本学位论文属于（请勾选）],
          v(fm.d-i1 * 1pt),
          [（　　）1. 经华东师范大学相关部门审查核定的“内部”或“涉密”学位论文\*，于　　　年　　月　　日解密，解密后适用上述授权。],
          v(fm.d-i2 * 1pt),
          [（　　）2. 不保密，适用上述授权。],
          v(fm.d-sig2 * 1pt),
          grid(columns: (1fr, auto), label[导师签名：#box(width: 3.8cm, stroke: (bottom: 0.45pt))], label[本人签名：#box(width: 3.8cm, stroke: (bottom: 0.45pt))]),
          v(fm.d-date2 * 1pt),
          align(right)[　　　　年　　月　　日#h(2em)],
          v(fm.d-note * 1pt),
          [\*“涉密”学位论文应是已经华东师范大学学位评定委员会办公室或保密委员会审定过的学位论文（需附获批的《华东师范大学研究生申请学位论文“涉密”审批表》方为有效），未经上述部门审定的学位论文均为公开学位论文。此声明栏不填写的，默认为公开学位论文，均适用上述授权）。],
        )
        pagebreak()
      }
    }
  }

  // ================= 答辩委员会 =================
  // 官方样张（2020 年研究生手册样张第 10 页）：黑体四号居中标题，下面是全框线表，表宽 13.4cm、行高 22.75pt。
  // 表格内容由使用者传入（box-table），这里只负责标题与表格的位置和外框宽度。
  if not minimal and committee != none {
    {
      set page(margin: (x: 3.17cm, y: 2.54cm), header: none, footer: none)
      set text(font: cjk, size: zihao-wu, lang: "zh", top-edge: 0.8em, bottom-edge: -0.2em)
      set par(first-line-indent: (amount: 0pt, all: false))
      set align(left)
      stack(dir: ttb, spacing: 0pt,
        v(fm.c-top * 1pt),
        align(center, text(font: hei, size: zihao-si, ..bk,
          // Typst 的标识符可以含汉字，#deg-title答辩… 会被当成一个变量名；用字符串拼接。
          [#(author-shown + (if author-shown != "" { " " } else { "" }) + deg-title + "答辩委员会成员名单")])),
        v(fm.c-table * 1pt),
        align(center, box(width: 13.4cm, committee)),
      )
      pagebreak()
    }
  }


  // ================= PDF 元数据（归档 / 检索用） =================
  set document(
    title: title-plain,
    author: if blind { "" } else { author },
    keywords: keywords,
  )

  // ================= 正文页面设置 =================
  // 页眉：文字基线在页顶下 53.17pt，底线在 56.66pt；页码基线在页底上 39.4pt。
  // 与 LaTeX 侧（geometry: headheight=15pt, headsep=0.55cm, footskip=1.15cm）逐点一致。
  // Typst 把页眉内容的底边固定在"上边距 × 0.7"处、页脚内容的顶边固定在
  // "下边距 × 0.7"处，这里用只含 place 的零高块做锚点，
  // 再按目标坐标显式定位，不受页眉自身高度影响。
  let page-top = 2.54cm
  let page-bottom = 2.54cm
  // Typst 把页眉内容的底边固定在"上边距 × 0.7"处、页脚内容的顶边固定在
  // "下边距 × 0.3"处，这里用只含 place 的零高块做锚点，
  // 再按目标坐标显式定位，不受页眉自身高度影响。
  let header-anchor = page-top * 0.7
  let footer-anchor = 29.7cm - page-bottom * 0.7
  let edge = (top-edge: 0.88em, bottom-edge: -0.12em)
  set page(
    paper: "a4",
    margin: (top: page-top, bottom: page-bottom, left: 3.17cm, right: 3.17cm),
    header: {
      // 官方规定脚注"每页单独排序"：页眉在每页正文之前排版，在这里清零脚注计数器
      counter(footnote).update(0)
      set text(size: zihao-xiaowu, font: latin + song, ..edge)
      set par(first-line-indent: (amount: 0pt, all: false), justify: false)
      block(width: 100%, above: 0pt, below: 0pt, {
        place(top + center, dy: 53.17pt - 0.88em - header-anchor, header-text)
        place(top + left, dy: 56.41pt - header-anchor, line(length: 100%, stroke: 0.5pt))
      })
    },
    footer: context {
      set text(size: zihao-wu, font: latin + song, ..edge)
      let side = if calc.even(counter(page).get().first()) { left } else { right }
      block(width: 100%, above: 0pt, below: 0pt,
        place(top + side, dy: 29.7cm - 39.4pt - 0.88em - footer-anchor, counter(page).display()))
    },
  )
  // 行框固定为 1em，行距 = 1em + leading = 25pt（见文件头"行距"一节的说明）
  set text(font: cjk, size: body-size, lang: "zh", region: "cn",
           top-edge: 0.88em, bottom-edge: -0.12em)
  set par(leading: lead, first-line-indent: (amount: 2em, all: true), justify: true)

  // ---------- 标题样式 ----------
  // 标题由模板自己排版，而不是用 Typst 的默认形式，原因有三：
  //   1) 编号里的阿拉伯数字/字母用 Times 粗体，与 LaTeX 侧一致（xeCJK 的 \heiti 只管汉字）；
  //   2) 编号与标题之间空 1em（Typst 默认 0.3em），与 LaTeX 侧的 \quad 一致；
  //   3) 伪粗体只描汉字：text(stroke:) 会连 Times 的真粗体一起加粗。
  // 编号必须在"这个标题的位置"查计数器：counter(heading).at(it.location()) 返回的是
  // 标题自己的号（Typst 先步进计数器再套 show 规则）。
  // 上/下间距按 LaTeX 侧（ctex 的 beforeskip/afterskip）实测对齐。
  set heading(numbering: ecnu-heading-number)
  // 下标 = 级别 - 1。四级标题：官方只规定到三级；用宋体小四加粗与三级（黑体）区分。
  let heading-style = (
    (size: zihao-san, above: 0pt, below: 21pt, align: center),
    (size: zihao-si, above: 13pt, below: 7.2pt, align: left),
    (size: zihao-xiaosi, above: 9pt, below: 5.2pt, align: left),
    (size: zihao-xiaosi, above: 7pt, below: 3.2pt, align: left),
  )
  show heading: it => {
    let st = heading-style.at(calc.min(it.level, 4) - 1)
    if it.level == 1 {
      // 图、表、公式均按章编号（1-1、2-1 …），每章重新计数
      counter(figure).update(0)
      // Typst 按 kind 分别计数，只清总计数器不够
      counter(figure.where(kind: image)).update(0)
      counter(figure.where(kind: table)).update(0)
      counter(figure.where(kind: raw)).update(0)
      counter(math.equation).update(0)
    }
    // 附录章的"附录 A"与标题之间，LaTeX 侧是 \quad 加中西文间距，实测 1.5em
    let lead = if it.numbering == none { none } else { context {
      let p = counter(heading).at(it.location())
      let s = ecnu-appendix-start.final()
      let in-appx = s != none and p.first() >= s
      let gap = if it.level == 1 and in-appx { 1.5em } else { 1em }
      [#numbering(it.numbering, ..p)#h(gap)]
    } }
    if it.level == 1 {
      pagebreak(weak: true)
      // 章标题在页顶的位置与 LaTeX 侧（ctex 的 beforeskip=24pt）一致：标题基线在页顶下 109pt。
      // block 的 above 是弱间距，在页顶会被丢弃，所以这里用显式的 v()。
      v(23pt, weak: false)
    }
    set align(st.align)
    set text(font: latin + if it.level == 4 { song } else { hei }, size: st.size, weight: "bold")
    show regex("[\\u{2E80}-\\u{9FFF}\\u{F900}-\\u{FAFF}\\u{FF00}-\\u{FFEF}\\u{3000}-\\u{303F}]+"): set text(stroke: if fake-bold { fake-bold-stroke } else { none })
    block(above: st.above, below: st.below, if lead == none { it.body } else { lead + it.body })
  }

  // ---------- 图表题注：五号宋体，表题在上、图题在下 ----------
  // 题注里的编号（"3-1"）用 Times：font 链西文在前
  show figure.caption: set text(size: zihao-wu, font: latin + song)
  show figure.where(kind: table): set figure.caption(position: top)
  // 代码清单（#ecnu-code）：题注在上，编号"代码 3-1"（figure 的 kind 取 raw，单独计数）
  show figure.where(kind: raw): set figure.caption(position: top)
  // 编号与标题之间空 1em，与 LaTeX 侧的 labelsep=quad 一致
  set figure.caption(separator: h(1em))
  // gap：图/表与题注的间距。图下沿到题注基线 21.2pt、表题基线到顶线 13.3pt，与 LaTeX 侧
  //（caption skip=6pt 加 booktabs 规则间距）一致；代码清单题注到首行 21pt。
  set figure(gap: 12pt)
  show figure.where(kind: raw): set figure(gap: 8pt)
  // 图、表、公式按"章-序号"编号；附录章用字母（图 A-1）
  set figure(numbering: n => context {
    let ch = counter(heading).get().at(0, default: 1)
    ecnu-chapter-code(ch) + "-" + str(n)
  })
  // 数学字体：Termes Math（Times 度量）优先，与 LaTeX 侧同一套。
  // Typst 的 text() 没有 math: 参数，只能用 show 规则改。
  show math.equation: set text(font: math-fonts)
  // 行间公式与正文的间距。Typst 默认按 block.spacing(1.2em) 留白，比 LaTeX 的
  // \abovedisplayskip/\belowdisplayskip 大一倍；这里收到与 LaTeX 侧一致：
  // 上一行基线到公式基线 25pt，公式基线到下一行基线 34pt（含分式和 Σ 上下限的公式，按 Termes Math 实测；
  // 换成别的数学字体时字框高度略有不同，偏差在 4pt 以内）。
  show math.equation.where(block: true): set block(above: 7.1pt, below: 8.9pt)
  set math.equation(numbering: n => context {
    let ch = counter(heading).get().at(0, default: 1)
    "(" + ecnu-chapter-code(ch) + "-" + str(n) + ")"
  })
  // 引用标注：super = 上标 [1]（GB/T 7714-2015 顺序编码制）；inline = 行内 [1]
  if citation == "super" { show cite: it => super(it) }
  // 正文 *强调*：中文用伪粗体，西文用 Times 的真粗体
  show strong: it => ecnu-strong(it, fake: fake-bold)

  // ---------- 脚注：小五，分隔线为版心宽的 40%（LaTeX 默认 \footnoterule） ----------
  // 字号要作用在 footnote.entry 上：footnote 自带的 0.85em 设置在里层，
  // show footnote: set text(size:) 会被它盖掉（实测 12pt 正文下仍是 10.2pt）。
  show footnote.entry: set text(size: zihao-xiaowu, font: latin + song)
  set footnote.entry(indent: 0pt, separator: line(length: 40%, stroke: 0.4pt), gap: 4.7pt)

  // ---------- 列表：与 LaTeX 侧的 enumerate/itemize 对齐 ----------
  // 标签缩进 1.25em、标签与正文 0.5em（LaTeX 侧 enumerate/itemize 默认的 leftmargini/labelsep），
  // 条目基线间距 35pt（LaTeX 侧 \itemsep 10pt），列表与前后段落之间空 26pt（\topsep）。
  // tight: false 才会在条目之间应用 spacing。
  set enum(indent: 1.25em, body-indent: 0.5em, spacing: 23pt, tight: false)
  set list(indent: 1.25em, body-indent: 0.5em, spacing: 23pt, tight: false)
  show enum: set block(above: 26pt, below: 26pt)
  show list: set block(above: 26pt, below: 26pt)

  // ---------- 代码块：小五等宽、行距 12pt、浅灰底、左侧华师红竖线 ----------
  show raw.where(block: true): it => block(
    width: 100%,
    fill: rgb("#f7f7f7"),
    stroke: (left: 1.4pt + ecnu-red),
    inset: (x: 6pt, y: 5pt),
    above: 13pt,
    below: 13pt,
    {
      set par(leading: 3pt, spacing: 3pt, first-line-indent: (amount: 0pt, all: false))
      set text(size: zihao-xiaowu, font: mono + song)
      align(left, it)
    },
  )
  show raw.where(block: false): set text(font: mono)

  // ---------- 目录条目：序号 + 标题 + 点线 + 页码 ----------
  // 官方样张（2020 手册第 47 页，逐行量取）：各级行首都不缩进；编号与标题之间不留空隙
  //（"1（第一章）引言""1.1（第一节）题名"）；点线是 Times 小四的句点、点距约 5.7pt；
  // 页码 Times 小四（比章条目的四号小）；"结论"与"参考文献"之间空一行。
  // 字体：目录标题黑体三号加粗；章=黑体四号，节=黑体小四，三级=宋体小四（样张批注）。
  // 编号里的数字同样用 Times（font 链西文在前），与 LaTeX 侧一致。
  // 点线/页码放在行内盒子里：盒子按"盒底 = 基线"对齐，而正文行框的 bottom-edge 是 -0.12em，
  // 盒子里的文字会被抬高 0.12em（实测 1.44pt），所以盒子内要把 bottom-edge 设回 baseline。
  // 点线盒与页码分开写：repeat() 后面如果紧跟内容，repeat 不会撑满剩余宽度（实测只剩几个点）。
  let toc-leader = box(width: 1fr, {
    set text(font: latin, size: zihao-xiaosi, weight: "regular", bottom-edge: "baseline")
    repeat(gap: 0.22em)[.]
  })
  let toc-pagenum(num) = text(font: latin, size: zihao-xiaosi, weight: "regular", num)
  // 第一个不带章号的一级条目（参考文献）之前空一行
  let ecnu-backmatter = state("ecnu-toc-backmatter", true)
  let heading-entry(it) = {
    // 条目统一 17.8pt 行距（官方样张实测）：行框是 1em，所以 below = 行距 - 字号
    let size = if it.level == 1 { zihao-si } else { zihao-xiaosi }
    let bold = it.level <= 2
    set text(size: size, font: latin + if bold { hei } else { song }, weight: if bold { "bold" } else { "regular" })
    show regex("[\\u{2E80}-\\u{9FFF}\\u{F900}-\\u{FAFF}\\u{FF00}-\\u{FFEF}\\u{3000}-\\u{303F}]+"): set text(stroke: if bold and fake-bold { fake-bold-stroke } else { none })
    // 行框用绝对长度固定（基线离行顶 10.56pt、离行底 1.44pt，与字号无关），
    // 于是相邻条目无论字号是否相同，基线间距都只由 below 决定。
    set text(top-edge: 10.56pt, bottom-edge: -1.44pt)
    // 结尾部分（参考文献/作者简历/后记）不带章号，在目录里与章同级（官方样张如此）
    let label = if it.element.numbering == none { none } else {
      context {
        let p = counter(heading).at(it.element.location())
        let s = ecnu-appendix-start.final()
        let in-appx = s != none and p.at(0) >= s
        let first = if in-appx { numbering("A", p.at(0) - s + 1) } else { str(p.at(0)) }
        // cjk-latin-spacing: none —— 关掉 Typst 在"阿拉伯数字 ↔ 汉字"之间自动加的空隙，
        // 否则官方写法"1（第一章）"会被排成"1 （第一章）"，与 LaTeX 侧不一致
        set text(cjk-latin-spacing: none)
        if p.len() == 1 {
          // 附录条目"附录 A 补充材料"：字母与标题之间空 1em（LaTeX 侧同）
          if in-appx { [附录 #first#h(1em)] }
          else if official-toc { [#first（第#cn-num(p.at(0))章）] }
          else { [第#cn-num(p.at(0))章#h(1em)] }
        } else if official-toc {
          // 1.1（第一节）题名 / 2.1.1（一、）题名（附录同样：A.1（第一节））
          let num = (first, ..p.slice(1).map(str)).join(".")
          if p.len() == 2 { [#num（第#cn-num(p.at(1))节）] }
          else { [#num（#cn-num(p.at(p.len() - 1))、）] }
        } else {
          [(first, ..p.slice(1).map(str)).join(".")#h(1em)]
        }
      }
    }
    let num = context counter(page).at(it.element.location()).first()
    if it.level == 1 and it.element.numbering == none {
      context {
        if ecnu-backmatter.get() { ecnu-backmatter.update(false); v(outline-pitch, weak: false) }
      }
    }
    // above: 0pt —— block 默认的上间距（auto）会取 block.spacing(1.2em)，
    // 与下面条目的 below 取较大者，行距就不再是 17.8pt。
    block(width: 100%, inset: 0pt, above: 0pt, below: outline-entry-below)[
      #link(it.element.location())[
        #if label != none { label }
        #it.element.body
        #toc-leader#toc-pagenum(num)
      ]
    ]
  }
  // 图表清单：题注在清单页重新渲染时"当前章"已不是图表所在章，
  // 所以编号按图表自身位置算，并覆盖 figure.caption 的显示规则。
  // 必须用类型谓词（image、table），用字符串 "image" 会恒为 0。
  // 清单里不同章的图表之间空开一点（LaTeX 侧 ctex 会往 .lof/.lot 写 \addvspace{10pt}）。
  // 用 state 记上一个条目所在的章；每张清单开始前把 state 清掉，否则附表清单会拿插图清单的末章来比。
  let list-chapter = state("ecnu-list-chapter", none)
  let figure-entry(prefix, kind) = it => {
    set text(size: zihao-xiaosi, font: latin + song, weight: "regular", top-edge: 10.56pt, bottom-edge: -1.44pt)
    let num = context counter(page).at(it.element.location()).first()
    context {
      let ch = counter(heading).at(it.element.location()).at(0, default: 1)
      let prev = list-chapter.get()
      if prev != none and prev != ch { v(10pt, weak: false) }
      list-chapter.update(ch)
    }
    let body = context {
      let loc = it.element.location()
      let ch = counter(heading).at(loc).at(0, default: 1)
      // counter(figure) 是图+表的总计数器，按 kind 取各自的计数器，否则表会被算进图的序号
      let k = counter(figure.where(kind: kind)).at(loc).first()
      let lab = prefix + ecnu-chapter-code(ch) + "-" + str(k)
      // 清单条目用小四（与目录三级条目一致，LaTeX 侧同）：题注自带的五号设置在里层，要在规则里改
      show figure.caption: cap => {
        set text(size: zihao-xiaosi)
        [#lab#cap.separator#cap.body]
      }
      it.element.caption
    }
    block(width: 100%, inset: 0pt, above: 0pt, below: outline-entry-below)[
      #link(it.element.location())[
        #body
        #toc-leader#toc-pagenum(num)
      ]
    ]
  }

  // ================= 前置部分（罗马数字页码） =================
  // 摘要、目录、图表清单的纵向位置同样按官方样张校准（fm 表）。
  counter(page).update(1)
  set page(numbering: "I")

  if abstract != none {
    // 官方样张批注：摘要标题"黑体，小三号"；关键词标签"黑体，四号"，关键词"宋体，小四号"
    stack(dir: ttb, spacing: 0pt,
      v(fm.a-top * 1pt),
      align(center, text(font: hei, size: zihao-xiaosan, ..bk, abstract-title)),
      v(fm.a-p * 1pt),
      abstract,
      v(fm.a-kw * 1pt),
      par(first-line-indent: (amount: 0pt, all: false))[
        #text(font: hei, size: zihao-si, ..bk)[关键词：]#text(font: song, size: zihao-xiaosi, keywords.join("；"))
      ],
    )
    pagebreak()
  }

  if abstract-en != none {
    // 官方样张批注：英文摘要"字体全部为 Times New Roman"；Keywords 粗体，关键词斜体
    set text(lang: "en")
    stack(dir: ttb, spacing: 0pt,
      v(fm.e-top * 1pt),
      align(center, text(font: latin, size: 15pt, weight: "bold", [ABSTRACT])),
      v(fm.e-p * 1pt),
      { set text(font: latin); abstract-en },
      v(fm.e-kw * 1pt),
      par(first-line-indent: (amount: 0pt, all: false))[
        #text(font: latin, weight: "bold")[Keywords: ]#text(font: latin, style: "italic")[#keywords-en.join("; ")]
      ],
    )
    pagebreak()
    set text(lang: "zh")
  }

  // 目录（官方样张列到三级标题；标题黑体三号加粗，条目统一 17.8pt 行距）
  {
    show outline.entry: heading-entry
    stack(dir: ttb, spacing: 0pt,
      v(fm.t-top * 1pt),
      align(center, text(font: hei, size: zihao-san, ..bk, [目　录])),
      v(fm.t-first * 1pt),
      // 各级行首都不缩进（官方样张）
      outline(title: none, depth: 3, indent: 0pt),
    )
    pagebreak()
  }

  // 插图/附表清单（规范：理工科学术型和专业学位型必须）；没有图/表时整页跳过。
  // 用 query 数全文里的图/表个数：counter(...).final() 对带 where 过滤的计数器返回 0，不可用。
  context {
    let n-img = query(figure.where(kind: image)).len()
    let n-tab = query(figure.where(kind: table)).len()
    if n-img > 0 {
      show outline.entry: figure-entry("图", image)
      stack(dir: ttb, spacing: 0pt,
        v(fm.t-top * 1pt),
        align(center, text(font: hei, size: zihao-san, ..bk, [插 图 清 单])),
        v(fm.t-first * 1pt),
        list-chapter.update(none),
        outline(title: none, depth: 1, target: figure.where(kind: image)),
      )
      pagebreak()
    }
    if n-tab > 0 {
      show outline.entry: figure-entry("表", table)
      stack(dir: ttb, spacing: 0pt,
        v(fm.t-top * 1pt),
        align(center, text(font: hei, size: zihao-san, ..bk, [附 表 清 单])),
        v(fm.t-first * 1pt),
        list-chapter.update(none),
        outline(title: none, depth: 1, target: figure.where(kind: table)),
      )
      pagebreak()
    }
  }


  // ================= 主体部分（阿拉伯数字页码） =================
  counter(page).update(1)
  set page(numbering: "1")
  doc
}

// ============================================================
//  双盲送审时，"作者简历及科研成果""后记"里必然出现作者姓名，
//  所以双盲版本整段替换成提示语 —— 这是双盲送审最容易漏的一处。
// ============================================================
#let ecnu-blind-note = [（双盲送审期间，本节内容已隐去。）]

// 参考文献：Typst 内置的 GB/T 7714-2015 顺序编码制样式
//   #ecnu-bibliography(path: "refs.bib")
// path 可以是单个字符串，也可以是字符串数组（多文献库，Typst 会合并连续编号）。
// bibliography() 只能调用一次（拆两次会各算各的编号）。
// full: true 把 .bib 里的全部条目都列出来（示例演示用）；false 只列正文引用过的。
// 单章编译的坑：Typst 的相对路径按"书写这个路径的文件"解析，
// 调用方自己传的路径相对调用方文件；跨文件引用请用 ecnu-refs（基准是 typst/）。
#let ecnu-refs = ("refs.bib",)
#let ecnu-bibliography(
  path: "refs.bib",
  title: [参考文献],
  full: false,
) = {
  pagebreak(weak: true)
  heading(level: 1, numbering: none)[#title]
  // 条目之间空 23pt：相邻条目的基线间距 35pt，与 LaTeX 侧（gbt7714）一致
  show bibliography: set par(spacing: 23pt)
  bibliography(path, style: "gb-7714-2015-numeric", title: none, full: full)
}

// 带题注的代码清单：按章编号（代码 3-1），题注在上，进不了图表清单但能被引用。
// 与 LaTeX 侧 listings 的 \caption 一致。不带题注的代码块直接写三个反引号即可。
//   #ecnu-code(```python ...````, caption: [两阶段调度器的核心循环]) <code:x>
//   #code-ref(<code:x>)   -> 代码 3-1
#let ecnu-code(body, caption: none, lab: none) = {
  let fig = figure(body, caption: caption, kind: raw, supplement: [代码])
  if lab == none { fig } else { [#fig#label(lab)] }
}

// 附录：自动编号为"附录 A""附录 B"……；附录里的节、图、表、公式按 A.1 / 图 A-1 编号。
//   #ecnu-appendix([内容], title: [补充实验数据])
// title 可以是标题数组（一次生成多个附录），body 对应传数组，一一对应。
// lab: 给附录章标题挂的标签（如 "app:a"），供 #chap-ref(<app:a>) 引用。
// （参数名不能叫 label：函数体内会遮蔽 Typst 内置的 label()。）
#let ecnu-appendix(body, title: none, blind: false, lab: none) = {
  // 首次进入附录时记下起始章号；之后（含引用处）用 .final() 读取
  context {
    // 章号先在 context 里取成普通数值，再交给 update 的 lambda（lambda 里不能再用 context）
    let next = counter(heading).get().first() + 1
    ecnu-appendix-start.update(s => if s == none { next } else { s })
  }
  let titles = if type(title) == array { title } else { (title,) }
  let bodies = if type(body) == array and type(title) == array { body } else { (body,) }
  for (i, t) in titles.enumerate() {
    if lab != none and i == 0 { [#heading(level: 1)[#t]#label(lab)] } else { heading(level: 1)[#t] }
    if blind { ecnu-blind-note } else { bodies.at(i, default: bodies.first()) }
  }
}

// 作者简历及在学期间所取得的科研成果（博士必须，硕士可选）
#let ecnu-achievements(body, title: [作者简历及在学期间所取得的科研成果], blind: false) = {
  pagebreak(weak: true)
  heading(level: 1, numbering: none)[#title]
  if blind { ecnu-blind-note } else { body }
}

// 后记（含致谢）。官方规定"字体应和论文正文有所区别"，这里用楷体。
#let ecnu-acknowledgement(body, title: [后记], blind: false, kai: default-fonts.kai) = {
  pagebreak(weak: true)
  heading(level: 1, numbering: none)[#title]
  if blind { ecnu-blind-note } else {
    set text(font: kai)
    body
  }
}

// ============================================================
//  统一统计图组件：ecnu-barchart
//   与 LaTeX 侧 \ECNUbarchart 同一视觉规范：同一品牌色（ecnu-red）、
//   同一标签字号（五号 10.5pt）、同一直角柱、同等柱间距。
//   用法：
//     #ecnu-barchart(data: ((label: "甲", value: 12), (label: "乙", value: 30)))
//     #ecnu-barchart(data: ..., height: 5cm, unit: "%")
//   不依赖 cetz/其他包 —— 纯 Typst 盒子绘制，任何环境都能编译。
// ============================================================
#let ecnu-barchart(
  data: (),
  height: 5cm,
  bar-width: 1.1cm,
  gap: 0.6cm,
  color: ecnu-red,
  label-size: 10.5pt,
  unit: "",
  show-values: true,
) = {
  assert(data.len() > 0, message: "ecnu-barchart: data 不能为空")
  let max = data.map(d => d.value).fold(0, (a, b) => calc.max(a, b))
  // 数值行占的高度（约为字号的一点二倍，与 LaTeX 侧 hbox 留白接近）
  let vh = label-size * 1.2
  // 每列总高 = 数值行 + 最高柱 + 余量
  let total = vh + height + 2pt

  // 柱体列用 place 显式定位：柱底统一落在列框底部，数值紧贴各自柱顶。
  // 注意：Typst 的 block/box 没有 align 参数，居中要用 align(center, ...) 函数形式。
  let cols = data.map(d => {
    let h = if max > 0 { height * d.value / max } else { 0pt }
    block(width: bar-width, height: total)[
      #place(top + left, dx: 0pt, dy: total - h,
        block(width: bar-width, height: h, fill: color))
      #if show-values [
        #place(top + left, dx: 0pt, dy: total - h - vh,
          box(width: bar-width)[#align(center, text(size: label-size, str(d.value) + unit))])
      ]
    ]
  })

  // 标签行：与柱体同宽同间距，保证标签与柱子一一对应
  let labels = data.map(d =>
    box(width: bar-width)[#align(center, text(size: label-size, d.label))]
  )

  stack(
    dir: ttb,
    spacing: 3pt,
    stack(dir: ltr, spacing: gap, ..cols),
    stack(dir: ltr, spacing: gap, ..labels),
  )
}

// 模板版本号
#let ecnu-version = "1.0"
