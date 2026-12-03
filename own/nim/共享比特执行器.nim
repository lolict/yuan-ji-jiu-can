## 共享比特执行器.nim — 加载共享比特文件并执行（数值实现）

import std/[strutils, os, options]

type
  共享比特块 = object
    块号: int
    刻度数据: seq[int]
    表头: int
    尺子标: int
    士兵标: int
    同数组: int
    异数组: int
    频率: int
    梯度: int

  共享比特程序 = object
    块: seq[共享比特块]
    总刻度: int

proc 从文本加载*(文本: string): 共享比特程序 =
  var 块清单: seq[共享比特块] = @[]
  var 总刻度 = 0
  var 行清单 = 文本.splitLines()
  var i = 0
  while i < 行清单.len and not 行清单[i].startsWith("["):
    i += 1
  while i < 行清单.len and 行清单[i].startsWith("["):
    let 行 = 行清单[i]
    var 块号 = 0
    var 表头 = 0
    var 士兵 = 0
    var 尺子 = 0
    let 块段 = 行.split("[")[1].split("]")[0]
    块号 = parseInt(块段)
    let 段 = 行.split("]")[1]
    for 部分 in 段.split(" "):
      if 部分.startsWith("H="):
        表头 = parseInt(部分.split("=")[1])
      elif 部分.startsWith("S="):
        士兵 = parseInt(部分.split("=")[1])
      elif 部分.startsWith("R="):
        尺子 = parseInt(部分.split("=")[1])
    i += 1
    var 同数组 = 0
    var 异数组 = 0
    var 频率 = 0
    var 梯度 = 0
    if i < 行清单.len and 行清单[i].startsWith("  同="):
      for 部分 in 行清单[i].split(" "):
        if 部分.startsWith("同="):
          同数组 = parseInt(部分.split("=")[1])
        elif 部分.startsWith("异="):
          异数组 = parseInt(部分.split("=")[1])
        elif 部分.startsWith("频="):
          频率 = parseInt(部分.split("=")[1])
        elif 部分.startsWith("梯="):
          梯度 = parseInt(部分.split("=")[1])
    i += 1
    var 刻度数据: seq[int] = @[]
    if i < 行清单.len and 行清单[i].startsWith("  刻度:"):
      let 刻度段 = 行清单[i].split("  刻度:")[1]
      for 项 in 刻度段.split(","):
        if 项.len > 0:
          刻度数据.add(parseInt(项.strip()))
    总刻度 += 刻度数据.len
    块清单.add(共享比特块(
      块号: 块号, 刻度数据: 刻度数据,
      表头: 表头, 尺子标: 尺子, 士兵标: 士兵,
      同数组: 同数组, 异数组: 异数组, 频率: 频率, 梯度: 梯度))
    i += 1
  共享比特程序(块: 块清单, 总刻度: 总刻度)

proc 执行块*(块: 共享比特块): tuple[结果: int, 执行步数: int] =
  var 结果 = 0
  var 执行步数 = 0
  let 长官 = 块.表头
  let 士兵 = 块.士兵标
  for 刻度 in 块.刻度数据:
    结果 += 长官 * 刻度 + 士兵
    执行步数 += 1
  # 频率=递归: 重复执行频率次
  结果 = 结果 * max(块.频率, 1)
  (结果: 结果, 执行步数: 执行步数)

proc 执行程序*(程序: 共享比特程序): tuple[总结果: int, 总步数: int] =
  var 总结果 = 0
  var 总步数 = 0
  for 块 in 程序.块:
    let 块结果 = 执行块(块)
    总结果 += 块结果.结果
    总步数 += 块结果.执行步数
  (总结果: 总结果, 总步数: 总步数)

proc 从文件加载*(路径: string): Option[共享比特程序] =
  if not os.fileExists(路径):
    return none[共享比特程序]()
  let 文本 = readFile(路径)
  if 文本.len == 0:
    return none[共享比特程序]()
  some(从文本加载(文本))

when isMainModule:
  echo "=== 共享比特执行器 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  + ", name
    else: inc(fail); echo "  x ", name

  var 程序 = 共享比特程序(块: @[], 总刻度: 0)
  程序.块.add(共享比特块(
    块号: 0, 刻度数据: @[3, 7, 12],
    表头: 10, 尺子标: 42, 士兵标: 0,
    同数组: 3, 异数组: 0, 频率: 1, 梯度: 1))
  程序.块.add(共享比特块(
    块号: 1, 刻度数据: @[5, 9],
    表头: 9, 尺子标: 42, 士兵标: 5,
    同数组: 2, 异数组: 0, 频率: 1, 梯度: 1))
  程序.总刻度 = 5

  let 块0结果 = 执行块(程序.块[0])
  check("执行块0: 10*3+10*7+10*12=220", 块0结果.结果 == 220)
  check("执行块0: 3步", 块0结果.执行步数 == 3)

  let 块1结果 = 执行块(程序.块[1])
  check("执行块1: 9*5+5+9*9+5=136", 块1结果.结果 == 136)
  check("执行块1: 2步", 块1结果.执行步数 == 2)

  let 程序结果 = 执行程序(程序)
  check("执行程序: 220+136=356", 程序结果.总结果 == 356)
  check("执行程序: 3+2=5步", 程序结果.总步数 == 5)

  check("代数: 长官10指挥士兵0", 程序.块[0].表头 == 10 and 程序.块[0].士兵标 == 0)
  check("代数: 长官9指挥士兵5", 程序.块[1].表头 == 9 and 程序.块[1].士兵标 == 5)

  var 序列化文本 = "SH 21320\nT 5\nB 2\n"
  序列化文本.add("[0] H=10 S=0 R=42\n")
  序列化文本.add("  同=3 异=0 频=1 梯=1\n")
  序列化文本.add("  刻度: 3,7,12\n")
  序列化文本.add("[1] H=9 S=5 R=42\n")
  序列化文本.add("  同=2 异=0 频=1 梯=1\n")
  序列化文本.add("  刻度: 5,9\n")
  let 加载程序 = 从文本加载(序列化文本)
  check("加载: 2个块", 加载程序.块.len == 2)
  let 加载执行 = 执行程序(加载程序)
  check("加载执行: 结果=356", 加载执行.总结果 == 356)
  check("加载执行: 步数=5", 加载执行.总步数 == 5)

  let 路径 = "/tmp/opencode/test_exec.chain"
  writeFile(路径, 序列化文本)
  let 文件加载 = 从文件加载(路径)
  check("文件加载: 成功", 文件加载.isSome())
  if 文件加载.isSome():
    let 文件执行 = 执行程序(文件加载.get())
    check("文件执行: 结果=356", 文件执行.总结果 == 356)

  var 高频块 = 共享比特块(
    块号: 2, 刻度数据: @[1],
    表头: 2, 尺子标: 0, 士兵标: 0,
    同数组: 1, 异数组: 0, 频率: 3, 梯度: 1)
  let 高频结果 = 执行块(高频块)
  check("频率: 递归3次→结果×3=6", 高频结果.结果 == 6 and 高频结果.执行步数 == 1)

  echo "=== ", pass, " pass / ", fail, " fail ==="
  if fail > 0: quit(1)