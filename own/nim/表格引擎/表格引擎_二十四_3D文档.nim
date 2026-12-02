## 表格引擎_二十四_3D文档.nim
## 3D 文档 · 多模态 (.3d) — 模态/容器/xyz/内容ref（数值实现）
##
## 格式规范 (格式注册.chain):
##   gttx://3D|<模态>|<容器ref>|<x>|<y>|<z>|<内容ref>
##   模态=视/听/触任选, 坐标三维, 内容指向容器ref
##
## 用途: 3D 空间里的每个点挂一个模态+一个容器,
##       让表格引擎的规则在三维里被定位、共享。

import std/[strutils]

type
  Modal3D* = enum
    视 = 0
    听 = 1
    触 = 2
    嗅 = 3
    味 = 4

  Point3D* = object
    x*: int
    y*: int
    z*: int

  Doc3D* = object
    模态*: Modal3D
    容器*: int        # 容器ref (entity 低32位)
    位置*: Point3D
    内容*: int        # 内容指向的容器ref

proc newDoc*(模态: Modal3D, 容器, x, y, z, 内容: int): Doc3D =
  Doc3D(模态: 模态, 容器: 容器, 位置: Point3D(x: x, y: y, z: z), 内容: 内容)

proc distance3D*(a, b: Point3D): int =
  ## 三维欧氏距离 (整数近似: sqrt 不可整数 → 用曼哈顿)
  abs(a.x - b.x) + abs(a.y - b.y) + abs(a.z - b.z)

proc at*(doc: Doc3D, p: Point3D): bool =
  ## 查询: 文档位置是否在查询点
  doc.位置.x == p.x and doc.位置.y == p.y and doc.位置.z == p.z

proc near*(doc: Doc3D, p: Point3D, 半径: int): bool =
  ## 查询: 文档位置在半径内
  distance3D(doc.位置, p) <= 半径

proc inBox*(doc: Doc3D, minX, maxX, minY, maxY, minZ, maxZ: int): bool =
  ## 查询: 文档在盒内
  doc.位置.x >= minX and doc.位置.x <= maxX and
  doc.位置.y >= minY and doc.位置.y <= maxY and
  doc.位置.z >= minZ and doc.位置.z <= maxZ

proc render*(doc: Doc3D): string =
  "模态=" & $doc.模态 & " 容器=" & $doc.容器 & " 位置=(" & $doc.位置.x & "," & $doc.位置.y & "," & $doc.位置.z & ") 内容=" & $doc.内容

when isMainModule:
  echo "=== 3D 文档 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 构造
  let a = newDoc(视, 15, 0, 0, 0, 99)
  check("构造: 视模态", a.模态 == 视)
  check("构造: 容器=15", a.容器 == 15)
  check("构造: 位置 (0,0,0)", a.位置.x == 0 and a.位置.y == 0 and a.位置.z == 0)
  check("构造: 内容=99", a.内容 == 99)

  # 2. 三种模态共存
  let a视 = newDoc(视, 1, 1, 2, 3, 10)
  let a听 = newDoc(听, 2, 1, 2, 3, 20)
  let a触 = newDoc(触, 3, 1, 2, 3, 30)
  check("多模态: 视≠听≠触", a视.模态 != a听.模态 and a听.模态 != a触.模态)
  check("同位置不同模态共存", a视.位置 == a听.位置 and a听.位置 == a触.位置)

  # 3. 三维距离
  let p1 = Point3D(x: 0, y: 0, z: 0)
  let p2 = Point3D(x: 3, y: 4, z: 0)
  check("距离: (0,0,0)→(3,4,0) = 7", distance3D(p1, p2) == 7)
  check("距离: 反向同法", distance3D(p2, p1) == 7)
  check("距离: 自身=0", distance3D(p1, p1) == 0)

  # 4. 查询
  check("at: 命中", a视.at(a视.位置))
  check("at: 未命中", not a视.at(p1))
  check("near: 半径内", a视.near(Point3D(x: 1, y: 2, z: 3), 1))
  check("near: 半径外", not a视.near(Point3D(x: 10, y: 0, z: 0), 1))
  check("box: 在盒内", a视.inBox(0, 5, 0, 5, 0, 5))
  check("box: 不在盒内", not a视.inBox(10, 20, 10, 20, 10, 20))

  # 5. 渲染
  let r = render(a)
  check("渲染: 含模态", "模态=" in r)
  check("渲染: 含容器", "容器=15" in r)

  # 6. 内容指向容器 (三维文档的第四维)
  check("内容指向: 容器=15, 内容=99", a.容器 == 15 and a.内容 == 99)

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)