## 表格引擎_十三_系统架构图.nim
## 系统整体依赖图：让所有源码文件互相感知为一体的系统架构图
##
## 扫描源码文件的真实 import/include/use/Require 依赖,
## 生成系统依赖图（文本），证明整个代码体是一个互相依赖的整体。

import std/[os, strutils, sequtils]

type
  Node* = object
    module*: string
    deps*: seq[string]

var nodes: seq[Node] = @[]

const SKIP_DIRS = [".git", "nim-2.2.2", "ref-languages", "js", "下载", "node_modules", ".monkeycode", "target", "bin", "__pycache__", ".pytest_cache", ".cargo", ".rustup", ".zig-cache", "build", ".nimcache"]

proc scanDir*(dir: string, depth: int = 0) =
  if depth > 3: return
  for entry in walkDir(dir):
    if entry.kind == pcDir:
      if lastPathPart(entry.path) in SKIP_DIRS: continue
      scanDir(entry.path, depth + 1)
      continue
    let p = entry.path
    let ext = p.splitFile().ext.toLower()
    let isSource = ext == ".nim" or ext == ".c" or ext == ".rs" or ext == ".v"
    if not isSource: continue
    var deps: seq[string] = @[]
    var content = ""
    try: content = readFile(p)
    except: continue
    for line in content.splitLines():
      let t = line.strip()
      case ext:
      of ".nim":
        if t.startsWith("import"):
          let d = t.replace("import ", "").split(";")[0].split(",")[0].strip()
          if d.len > 0 and d[^1] != '.': deps.add(d)
      of ".c":
        if t.startsWith("#include"):
          let d = t.replace("#include ", "").strip().replace("\"", "").replace("<", "").replace(">", "")
          if d.len > 0: deps.add(d)
      of ".rs":
        if t.startsWith("use"):
          let d = t.replace("use ", "").split(";")[0].split(",")[0].strip()
          if d.len > 0: deps.add(d)
      of ".v":
        if t.startsWith("Require"):
          let d = t.replace("Require Import ", "").replace("Require ", "").split(".")[0].strip()
          if d.len > 0: deps.add(d)
    var name = p
    if name.startsWith("../"): name = name[3..^1]
    name = name.replace("/", "→")
    if not nodes.anyIt(it.module == name):
      nodes.add(Node(module: name, deps: deps))

proc render*(dirs: seq[string]): string =
  result = ""
  result.add("系统架构图 · 全源码依赖链\n")
  result.add("════════════════════════\n")
  var totalDeps = 0
  for d in dirs: scanDir(d)
  for n in nodes:
    if n.deps.len == 0:
      result.add("  ● " & n.module & "\n")
    else:
      for dep in n.deps:
        result.add("  " & n.module & " ——→ " & dep & "\n")
        totalDeps += 1
  result.add("══════════════════\n")
  result.add("模块总数: " & $nodes.len & "   依赖边: " & $totalDeps)

when isMainModule:
  var dirs: seq[string] = @[]
  for i in 1..paramCount():
    dirs.add(paramStr(i))
  if dirs.len == 0:
    echo "用法: 架构图 <目录> [目录...]    # 例: ./架构图 .. 或 ./架构图 .. encoding sim"
    quit(1)
  echo render(dirs)