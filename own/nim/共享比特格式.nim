## 共享比特格式.nim — 共享比特的落盘序列化 (自有文件格式)（数值实现）
##
## 用户定义（本文件只实现其数值化，无新增语义）:
##   共享比特 = 自有文件格式, 不是传统二进制
##   序列化: 内存结构 → 文件
##   反序列化: 文件 → 内存结构
##   格式: 表头(长官/士兵/尺子) + 块(刻度数据/同异数组/频率梯度)
##   不兼容传统二进制, 自有格式独立存在

import std/[strutils, os, options]

type
  共享比特块* = object
    块号*: int
    刻度数据*: seq[int]
    表头*: int
    尺子标*: int
    士兵标*: int
    同数组*: int
    异数组*: int
    频率*: int
    梯度*: int

  共享比特程序* = object
    块*: seq[共享比特块]
    总刻度*: int
    格式标记*: int    # 0x5348 = "SH" (Shared Bit)

const SH标记 = 0x5348  # "SH" = Shared Bit

proc mapSeq*[T, R](s: seq[T], f: proc(x: T): R): seq[R] =
  ## 映射辅助
  var r: seq[R] = @[]
  for v in s: r.add(f(v))

proc 序列化*(程序: 共享比特程序): string =
  ## 序列化: 共享比特程序 → 文本格式 (自有格式, 非二进制)
  var 行: seq[string] = @[]
  行.add("SH " & $(SH标记))  # 格式标记
  行.add("T " & $(程序.总刻度))  # 总刻度
  行.add("B " & $(程序.块.len))  # 块数
  for v in 程序.块:
    行.add("[" & $(v.块号) & "] H=" & $(v.表头) & " S=" & $(v.士兵标) & " R=" & $(v.尺子标))
    行.add("  同=" & $(v.同数组) & " 异=" & $(v.异数组) & " 频=" & $(v.频率) & " 梯=" & $(v.梯度))
    var 刻度字符串: seq[string] = @[]
    for v2 in v.刻度数据:
      刻度字符串.add($(v2))
    行.add("  刻度: " & join(刻度字符串, ","))
  join(行, "\n")

proc 反序列化*(文本: string): 共享比特程序 =
  ## 反序列化: 文本格式 → 共享比特程序
  var 块清单: seq[共享比特块] = @[]
  var 总刻度 = 0
  var 行清单 = 文本.splitLines()
  var i = 0
  # 跳过格式标记和总刻度
  while i < 行清单.len and not 行清单[i].startsWith("["):
    i += 1
  while i < 行清单.len and 行清单[i].startsWith("["):
    let 行 = 行清单[i]
    # 解析 [块号] H=表头 S=士兵 R=尺子
    var 块号 = 0
    var 表头 = 0
    var 士兵 = 0
    var 尺子 = 0
    # 找 [数字]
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
    # 跳到下一行: 同异频梯
    i += 1
    var 同数组 = 0
    var 异数组 = 0
    var 频率 = 0
    var 梯度 = 0
    if i < 行清单.len and 行清单[i].startsWith("  同="):
      let 同段 = 行清单[i].split(" ")
      for 部分 in 同段:
        if 部分.startsWith("同="): 同数组 = parseInt(部分.split("=")[1])
        elif 部分.startsWith("异="): 异数组 = parseInt(部分.split("=")[1])
        elif 部分.startsWith("频="): 频率 = parseInt(部分.split("=")[1])
        elif 部分.startsWith("梯="): 梯度 = parseInt(部分.split("=")[1])
    # 跳到下一行: 刻度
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
      同数组: 同数组, 异数组: 异数组,
      频率: 频率, 梯度: 梯度))
    i += 1
  共享比特程序(块: 块清单, 总刻度: 总刻度, 格式标记: SH标记)

proc 落盘*(程序: 共享比特程序, 路径: string): bool =
  ## 写入文件
  writeFile(路径, 序列化(程序))
  fileExists(路径)

proc 读盘*(路径: string): Option[共享比特程序] =
  ## 从文件读取
  if not fileExists(路径):
    return none[共享比特程序]()
  let 文本 = readFile(路径)
  if 文本.len == 0:
    return none[共享比特程序]()
  some(反序列化(文本))

when isMainModule:
  echo "=== 共享比特格式·落盘序列化 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  + ", name
    else: inc(fail); echo "  x ", name

  # 1. 构造共享比特程序
  var 程序 = 共享比特程序(块: @[], 总刻度: 0, 格式标记: SH标记)
  程序.块.add(共享比特块(块号: 0, 刻度数据: @[3, 7, 12],
    表头: 10, 尺子标: 42, 士兵标: 0, 同数组: 3, 异数组: 0, 频率: 1, 梯度: 1))
  程序.块.add(共享比特块(块号: 1, 刻度数据: @[5, 9],
    表头: 9, 尺子标: 42, 士兵标: 12, 同数组: 2, 异数组: 0, 频率: 1, 梯度: 1))
  程序.总刻度 = 5

  # 2. 序列化
  let 文本 = 序列化(程序)
  check("序列化: 含格式标记SH", 文本.contains("SH 21320"))
  check("序列化: 含总刻度5", 文本.contains("T 5"))
  check("序列化: 含2个块", 文本.contains("B 2"))
  check("序列化: 含块0刻度3,7,12", 文本.contains("3,7,12"))

  # 3. 反序列化
  let 读回 = 反序列化(文本)
  check("反序列化: 2个块", 读回.块.len == 2)
  check("反序列化: 总刻度=5", 读回.总刻度 == 5)
  check("反序列化: 块0刻度=[3,7,12]", 读回.块[0].刻度数据 == @[3, 7, 12])
  check("反序列化: 块1刻度=[5,9]", 读回.块[1].刻度数据 == @[5, 9])
  check("反序列化: 块0表头=10", 读回.块[0].表头 == 10)
  check("反序列化: 块0尺子=42", 读回.块[0].尺子标 == 42)
  check("反序列化: 块0士兵=0", 读回.块[0].士兵标 == 0)

  # 4. 落盘/读盘
  let 路径 = "/tmp/opencode/test_shared.chain"
  let 写入成功 = 落盘(程序, 路径)
  check("落盘: 写入成功", 写入成功)
  let 读出 = 读盘(路径)
  check("读盘: 读出成功", 读出.isSome())
  if 读出.isSome():
    let 读出程序 = 读出.get()
    check("读盘: 2个块", 读出程序.块.len == 2)
    check("读盘: 块0刻度还原", 读出程序.块[0].刻度数据 == @[3, 7, 12])
    check("读盘: 总刻度=5", 读出程序.总刻度 == 5)

  # 5. 往返一致
  check("往返: 序列化→反序列化→序列化 一致", 序列化(读回) == 文本)

  # 6. 格式标记
  check("格式: SH标记=0x5348", SH标记 == 0x5348)

  echo "=== ", pass, " pass / ", fail, " fail ==="
  if fail > 0: quit(1)