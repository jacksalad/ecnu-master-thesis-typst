// 各字段可用一组按优先级排列的字体名称，单项也保留逗号。
// 用 typst fonts 查看本机名称。命令行可传 --input fonts=linux 或 --input fonts=macos。
#let presets = (
  windows: (
    song: ("SimSun",), hei: ("SimHei",), kai: ("KaiTi",),
    latin: ("Times New Roman",), mono: ("Consolas",), math: ("Cambria Math",),
    fake-bold: true,
  ),
  macos: (
    song: ("Songti SC",), hei: ("Heiti SC",), kai: ("Kaiti SC",),
    latin: ("Times New Roman",), mono: ("Menlo",), math: ("New Computer Modern Math",),
    fake-bold: false,
  ),
  linux: (
    song: ("Noto Serif CJK SC",), hei: ("Noto Sans CJK SC",), kai: ("FandolKai",),
    latin: ("Libertinus Serif",), mono: ("DejaVu Sans Mono",), math: ("New Computer Modern Math",),
    fake-bold: false,
  ),
)
#let fonts = presets.at(sys.inputs.at("fonts", default: "windows"))
