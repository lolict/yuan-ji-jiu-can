## 表格引擎_二十三_智慧字体.nim
## 智慧字体 (.wfont) — PUA 码位 + 呼唤名 + 笔画/范畴活载（数值实现）
##
## 格式规范 (格式注册.chain):
##   gttx://字|<PUA码位>|<呼唤名>|<笔画>|<范畴>
##   字形存 PUA 私人码位 (U+E000 起, 8 段 454 码位)
##   呼唤名寻址, 笔画/范畴活载
##
## 用途: 智慧字体 = 容器本体, 不是图片不是编码表;
##       字=容器, 笔画=容器内部结构, 范畴=容器自分类标记。

import std/[strutils]

type
  WFontChar* = object
    码位*: int        # PUA 私有码位
    呼唤名*: string   # 寻址名 (已注册清单)
    笔画*: int        # 笔画数 (容器内部结构)
    范畴*: int        # 容器自分类 (0-7 对应进制入口)

proc newChar*(码位, 呼唤名, 笔画, 范畴: string): WFontChar =
  ## 构造智慧字体字符 (码位/呼唤名字符串化, 编译期即定)
  result = WFontChar()
  result.码位 = parseInt(码位)
  result.呼唤名 = 呼唤名
  result.笔画 = parseInt(笔画)
  result.范畴 = parseInt(范畴)

proc fromCodepoint*(cp: int): WFontChar =
  ## 码位 → 呼唤名 (按进制入口段推导, 不查表)
  if cp < 0xE000 or cp > 0xE1C5:
    result = WFontChar(码位: -1, 呼唤名: "", 笔画: 0, 范畴: -1)
    return
  let local = cp - 0xE000
  var seg = 0
  if local < 10: seg = 0
  elif local < 34: seg = 1
  elif local < 40: seg = 2
  elif local < 168: seg = 3
  elif local < 328: seg = 4
  elif local < 370: seg = 5
  elif local < 394: seg = 6
  elif local < 454: seg = 7
  else: seg = -1
  result = WFontChar(码位: cp, 呼唤名: "", 笔画: 0, 范畴: seg)

proc seek*(cp: int, 笔画, 范畴: int): WFontChar =
  ## 寻址: 码位 + 自分类 → 字符 (呼唤名由活载填)
  var ch = fromCodepoint(cp)
  if ch.码位 == -1:
    return ch
  ch.笔画 = 笔画
  ch.范畴 = 范畴
  ch

proc render*(ch: WFontChar): string =
  "U+" & $(ch.码位) & " 范畴=" & $(ch.范畴) & " 笔画=" & $(ch.笔画) & " " & ch.呼唤名

when isMainModule:
  echo "=== 智慧字体 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 构造 (码位用十进制: 0xE000=57344, 0xE028=57480)
  let a = newChar("57344", "数字.零", "3", "0")
  check("构造: 码位=57344 (U+E000)", a.码位 == 57344)
  check("构造: 呼唤名=数字.零", a.呼唤名 == "数字.零")
  check("构造: 笔画=3", a.笔画 == 3)
  check("构造: 范畴=0 (数字段)", a.范畴 == 0)

  # 2. 码位 → 段推导 (不查表)
  check("段推导: U+E000 → 数字段(0)", fromCodepoint(0xE000).范畴 == 0)
  check("段推导: U+E00A → 声母段(1)", fromCodepoint(0xE00A).范畴 == 1)
  check("段推导: U+E022 → 韵母段(2)", fromCodepoint(0xE022).范畴 == 2)
  check("段推导: U+E028 → 韵尾段(3)", fromCodepoint(0xE028).范畴 == 3)
  check("段推导: U+E0A8 → 声调段(4)", fromCodepoint(0xE0A8).范畴 == 4)
  check("段推导: U+E148 → 颜色段(5)", fromCodepoint(0xE148).范畴 == 5)
  check("段推导: U+E172 → 声母大写(6)", fromCodepoint(0xE172).范畴 == 6)
  check("段推导: U+E18A → 韵母声调(7)", fromCodepoint(0xE18A).范畴 == 7)

  # 3. 越界
  check("越界: U+DFFF → -1", fromCodepoint(0xDFFF).码位 == -1)
  check("越界: U+E1C6 → -1", fromCodepoint(0xE1C6).码位 == -1)

  # 4. 寻址
  let b = seek(0xE028, 5, 3)
  check("寻址: 码位保留", b.码位 == 0xE028)
  check("寻址: 范畴=3 (韵尾段)", b.范畴 == 3)
  check("寻址: 笔画=5", b.笔画 == 5)

  # 5. 渲染
  check("渲染: 含码位和呼唤名", render(a).contains("U+" & $(a.码位)) and render(a).contains("数字.零"))

  # 6. 呼唤名 = 容器本体: 字不是图片不是编码表
  check("本体: 呼唤名非空即容器", a.呼唤名.len > 0 and a.呼唤名 != "")

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)