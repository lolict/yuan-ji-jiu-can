NIM ?= nim
NIMCACHE ?= /tmp/opencode/nimcache

all: bin/引擎 bin/嵌套共享 bin/嵌套相遇 bin/容器自分类 bin/表格集成 bin/表格引擎十

bin/引擎: 主.nim 表.nim 边界.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/引擎 主.nim

bin/验: 验.nim 边界.nim 表.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/验 验.nim

bin/嵌套共享: 表格引擎_六_嵌套共享.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/嵌套共享 表格引擎_六_嵌套共享.nim

bin/嵌套相遇: 表格引擎_七_嵌套相遇.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/嵌套相遇 表格引擎_七_嵌套相遇.nim

bin/容器自分类: 表格引擎_八_容器自分类.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/容器自分类 表格引擎_八_容器自分类.nim

bin/表格集成: 表格引擎_九_表格集成.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/表格集成 表格引擎_九_表格集成.nim

bin/表格引擎十: 表格引擎_十_CLI_总入口.nim 表格引擎_八_容器自分类.nim 表格引擎_九_表格集成.nim
	mkdir -p bin
	$(NIM) c --hints:off --nimcache:$(NIMCACHE) -d:release -o:bin/表格引擎十 表格引擎_十_CLI_总入口.nim

# ── Coq 形式化桥（表格引擎_十一）──
COQ ?= coqc
Formal: 表格引擎_十一_Formal.v
	$(COQ) 表格引擎_十一_Formal.v

# ── 总验收：全家族连跑 ──
验: bin/验 bin/嵌套共享 bin/嵌套相遇 bin/容器自分类 bin/表格集成 bin/表格引擎十
	@echo "═══ 表格引擎_六 嵌套共享 ═══"
	./bin/嵌套共享
	@echo "═══ 表格引擎_七 嵌套相遇 ═══"
	./bin/嵌套相遇
	@echo "═══ 表格引擎_八 容器自分类 ═══"
	./bin/容器自分类
	@echo "═══ 表格引擎_九 表格集成 ═══"
	./bin/表格集成
	@echo "═══ 表格引擎_十 CLI 总入口 ═══"
	./bin/表格引擎十 验

.PHONY: all 验