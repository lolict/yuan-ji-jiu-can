## 表格引擎_二十二_共享比特.nim
## 共享比特容器 (.shared) — 转化器 + 容器本体（数值实现）
##
## 格式规范 (格式注册.chain):
##   .shared = 容器头部 + 比特流
##   转化器: 读任意含比特的格式 → 输出 .shared 容器
##
## 用户定义: 共享比特=把任意含比特的格式转换成共享容器, 让共享比特成为主流。
##   容器是格式本体, 转换器是进入主流的通道。
##
## 命名规则: 全部从用户体系词汇表取名, 不自造。

type
  SharedRef* = object
    种类*: int          # 容器种类
    实体*: int          # 载体实体
    贡献者*: int        # 首个贡献者 (0=我)

  SharedContainer* = object
    头部*: SharedRef    # 容器头部
    比特流*: seq[int]   # 比特流 (只认 0/1)

proc convert*(bits: seq[int], 贡献者: int): SharedContainer =
  ## 转化器: 任意比特序列 → .shared 容器
  var clean: seq[int] = @[]
  for b in bits:
    if b == 0 or b == 1:
      clean.add(b)
  SharedContainer(头部: SharedRef(种类: 0, 实体: clean.len, 贡献者: 贡献者), 比特流: clean)

proc convertFromString*(s: string, 贡献者: int): SharedContainer =
  ## 转化器: 0/1 字符串 → .shared (跳过非比特字符)
  var clean: seq[int] = @[]
  for c in s:
    if c == '1':
      clean.add(1)
    elif c == '0':
      clean.add(0)
  SharedContainer(头部: SharedRef(种类: 0, 实体: clean.len, 贡献者: 贡献者), 比特流: clean)

proc merge*(a, b: SharedContainer): SharedContainer =
  ## 共享: 两个容器比特流拼接, 贡献者取先者
  SharedContainer(头部: SharedRef(种类: a.头部.种类, 实体: a.头部.实体 + b.头部.实体,
                                   贡献者: a.头部.贡献者),
                  比特流: a.比特流 & b.比特流)

proc commonBits*(a, b: SharedContainer): int =
  ## 找共同: 按位置逐位相同计数 (公约数身份)
  var n = 0
  for i in 0..<min(a.比特流.len, b.比特流.len):
    if a.比特流[i] == b.比特流[i] and a.比特流[i] == 1:
      n += 1
  n

proc render*(c: SharedContainer): string =
  var t = ""
  for b in c.比特流:
    t.add($(b))
  t

when isMainModule:
  echo "=== 共享比特容器 · 验收 ==="
  var pass = 0
  var fail = 0
  proc check(name: string, ok: bool) =
    if ok: inc(pass); echo "  ✔ ", name
    else: inc(fail); echo "  ✘ ", name

  # 1. 转化器: 任意位序列 → 容器
  let c1 = convert(@[1, 0, 1, 1], 0)
  check("转化: 4 比特 → 实体=4", c1.头部.实体 == 4 and c1.比特流.len == 4)
  check("转化: 比特流 [1,0,1,1]", c1.比特流 == @[1, 0, 1, 1])

  # 2. 转化器: 字符串 (跳过非法字符)
  let c2 = convertFromString("10x1 0y", 1)
  check("转化字符串: 跳过非法 → [1,0,1,0]", c2.比特流 == @[1, 0, 1, 0])
  check("转化字符串: 贡献者=1", c2.头部.贡献者 == 1)

  # 3. 空输入 → 空容器
  let c0 = convert(@[], 0)
  check("空输入: 实体=0", c0.头部.实体 == 0 and c0.比特流.len == 0)

  # 4. 共享: 拼接
  let merged = merge(c1, c2)
  check("共享: 拼接 8 比特", merged.比特流.len == 8)
  check("共享: 实体累加", merged.头部.实体 == 8)
  check("共享: 贡献者取先者", merged.头部.贡献者 == 0)
  check("共享: 流完整", merged.比特流 == @[1, 0, 1, 1, 1, 0, 1, 0])

  # 5. 找共同: 位对齐计数 (同为1的位数)
  check("共同: c1 与 merged → 3 (位置0,2,3)", commonBits(c1, merged) == 3)
  check("共同: 反向 同法", commonBits(merged, c1) == 3)

  # 6. 渲染往返
  check("渲染: 往返一致", render(c1) == "1011" and convertFromString(render(c1), 0).比特流 == c1.比特流)

  # 7. 两种来源融合 (数值源 + 字符串源)
  let cMix = merge(convert(@[1, 1], 0), convertFromString("00", 2))
  check("融合: 数值源+字符串源 = [1,1,0,0]", cMix.比特流 == @[1, 1, 0, 0])

  echo "=== ", pass, " 过 / ", fail, " 红 ==="
  if fail > 0: quit(1)