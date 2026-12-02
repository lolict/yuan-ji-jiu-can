## 表格引擎_二十一_田字格数据库.nim
## 田字格数据库 (.field 格式) — 每格挂一个容器引用（数值实现）
##
## 格式规范 (格式注册.chain 注册):
##   gttx://格|<容器ref>|<行>|<列>|<态>|<值>
##   态三值: 0=空 1=有 2=乙
##   容器ref = ContainerRef 数值布局
##
## 用途: 任意含比特的格式 (3D文档/字体/表格行) 的格子化承载层,
##       让共享比特在格子里被清点、定位、共享。

import std/[strutils, math]

type
  CellState* = enum
    空 = 0
    有 = 1
    乙 = 2

  CellRef* = object
    kind*: int          # 容器种类
    octant*: int        # 卦限
    namespace*: int     # 上层路径
    entity*: int        # 实体编码

  FieldCell* = object
    cref*: CellRef
    row*: int
    col*: int
    state*: CellState
    value*: int

  FieldDB* = object
    cells*: seq[FieldCell]

proc newRef*(kind, entity: int): CellRef =
  result.kind = kind
  result.octant = 0
  result.namespace = 0
  result.entity = entity

proc place*(db: var FieldDB, cRef: CellRef, row, col: int, state: CellState, value: int): bool =
  ## 放格: 同格已有态=有则覆盖为乙(双层), 否则放置
  for i, c in db.cells:
    if c.row == row and c.col == col:
      if c.state == 有:
        # 乙层叠加: 保留原ref的entity, 乙层实体取新ref
        db.cells[i].state = 乙
        db.cells[i].cref = cRef
        return true
      else:
        # 恢复: 空/乙 → 有
        db.cells[i].state = 有
        db.cells[i].cref = cRef
        db.cells[i].value = value
        return true
  db.cells.add(FieldCell(cref: cRef, row: row, col: col, state: state, value: value))
  true

proc count*(db: FieldDB, state: CellState): int =
  var n = 0
  for c in db.cells:
    if c.state == state:
      n += 1
  n

proc has*(db: FieldDB, row, col: int): bool =
  for c in db.cells:
    if c.row == row and c.col == col:
      return true
  false

proc locate*(db: FieldDB, cRef: CellRef): seq[tuple[row, col: int]] =
  ## 定位: 该容器ref的格子坐标清单
  result = @[]
  for c in db.cells:
    if c.cref.entity == cRef.entity and c.cref.kind == cRef.kind:
      result.add((c.row, c.col))

proc sharedBits*(db: FieldDB): int =
  ## 共享比特清点: 全场有/乙格的比特位总数 (每格 entity 低 16 位)
  var n = 0
  for c in db.cells:
    if c.state != 空:
      n += c.cref.entity and 0xFFFF
  n

proc renderField*(db: FieldDB): string =
  ## 渲染: 行优先的格子矩阵 (有=#/乙=*空=.)
  var maxRow = 0
  var maxCol = 0
  for c in db.cells:
    if c.row > maxRow: maxRow = c.row
    if c.col > maxCol: maxCol = c.col
  var lines: seq[string] = @[]
  for r in 0..maxRow:
    var line = ""
    for c2 in 0..maxCol:
      var ch = "."
      for c in db.cells:
        if c.row == r and c.col == c2:
          if c.state == 有:
            ch = "#"
          elif c.state == 乙:
            ch = "*"
      line.add(ch)
    lines.add(line)
  join(lines, "\n")

when isMainModule:
  echo "=== 田字格数据库 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  var db = FieldDB()

  # 1. 放格: 容器挂格子
  check("放格: (0,0) 有", place(db, newRef(0, 15), 0, 0, 有, 15))
  check("放格: (0,1) 有", place(db, newRef(0, 7), 0, 1, 有, 7))
  check("放格: (1,0) 有", place(db, newRef(1, 42), 1, 0, 有, 42))
  check("放格数 = 3", db.cells.len == 3)

  # 2. 清点三态
  check("清点: 有 = 3", count(db, 有) == 3)
  check("清点: 空 = 0", count(db, 空) == 0)
  check("清点: 乙 = 0", count(db, 乙) == 0)

  # 3. 乙层叠加 (同格再放 → 乙)
  check("乙层: 再放 (0,0) → 乙", place(db, newRef(0, 99), 0, 0, 乙, 99))
  check("清点: 有 = 2", count(db, 有) == 2)
  check("清点: 乙 = 1", count(db, 乙) == 1)

  # 4. 定位
  let loc = locate(db, newRef(1, 42))
  check("定位: (1,0) 找到", loc.len == 1 and loc[0][0] == 1 and loc[0][1] == 0)
  let loc2 = locate(db, newRef(9, 9))
  check("定位: 不存在 → 空清单", loc2.len == 0)

  # 5. 共享比特清点（乙层格 ref 被替换, 99 取代 15）
  check("共享比特: 7+42+99 = 148", sharedBits(db) == 148)

  # 6. 渲染矩阵
  let view = renderField(db)
  check("渲染: 2行2列", view.splitLines().len == 2 and view.splitLines()[1].len == 2)
  check("渲染: (0,0)=乙(*)", view.splitLines()[0][0] == '*')
  check("渲染: (1,0)=有(#)", view.splitLines()[1][0] == '#')

  # 7. 空格检测
  check("has: (0,2) 空", not has(db, 0, 2))
  check("has: (0,0) 有", has(db, 0, 0))

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)