#!/usr/bin/env python3
"""
构建两条 DeepSeek 分享对话的 Markdown（边界锚点版）
- 按 parent_id 消息树重排（单根单链）
- 每条消息 / 每类片段均有锚点，类型边界起止标注
- 消息头提供 ↑上一条 / ↓下一条 / 父消息 内链跳转
- 图片以相对路径引用 images/，附件引用 files/
"""
import json, datetime, hashlib, collections, os

DIR = "/home/z/my-project/agents/6ac14e5651f216afc2704a5d/ds_scrape"
OUT = "/home/z/my-project/shared/02_AI交付区/DeepSeek分享抓取-20261116"
SIDS = ["1y5a4l4o24k64k8npg", "lu921nlitzuch3a90y"]

MANIFEST = json.load(open(f"{DIR}/img_manifest_1116.json"))
TYPE_LABEL = {"REQUEST": "用户输入", "THINK": "思考", "RESPONSE": "回答",
              "TOOL_SEARCH": "联网检索", "TOOL_OPEN": "网页打开", "FILE": "附件", "TIP": "提示"}
# TIP 为界面噪声（免责声明），跳过
SKIP_TYPES = {"TIP"}


def ts(m):
    try:
        return datetime.datetime.fromtimestamp(float(m["inserted_at"])).strftime("%Y-%m-%d %H:%M:%S")
    except Exception:
        return ""


def esc_anchor(s):
    import re
    return re.sub(r"[^0-9a-zA-Z\-]", "", s)


for SID in SIDS:
    d = json.load(open(f"{DIR}/api_{SID}.json"))
    biz = d["data"]["biz_data"]
    msgs = biz["messages"]
    title = biz.get("title") or "Shared Conversation"

    # ---- 树重排 ----
    idset = {str(m["message_id"]) for m in msgs}
    children = collections.defaultdict(list)
    roots = []
    for m in msgs:
        p = m.get("parent_id")
        p = str(p) if p is not None and str(p) in idset else None
        if p is None:
            roots.append(m)
        else:
            children[p].append(m)
    order = []
    stack = list(reversed(roots))
    while stack:
        node = stack.pop()
        order.append(node)
        for k in reversed(children[str(node["message_id"])]):
            stack.append(k)
    covered = len(order)

    # ---- 统计 ----
    n_user = sum(1 for m in order if m["role"] == "USER")
    n_bot = covered - n_user
    type_cnt = collections.Counter()
    total_chars = 0
    img_cnt = 0
    for m in order:
        for f in (m.get("fragments") or []):
            if f["type"] not in SKIP_TYPES:
                type_cnt[f["type"]] += 1
            if f["type"] == "FILE":
                img_cnt += sum(1 for fl in f.get("files", []) if fl.get("is_image"))
            if f.get("content"):
                total_chars += len(f["content"])
    first_ts, last_ts = ts(order[0]), ts(order[-1])
    n_incomplete = sum(1 for m in order if m.get("incomplete_message"))
    n_nonfin = sum(1 for m in order if m.get("status") != "FINISHED")

    # ---- 构建 MD ----
    L = []
    L.append(f"# {title}")
    L.append("")
    L.append(f"> **来源**：https://chat.deepseek.com/share/{SID}  ")
    L.append(f"> **抓取时间**：{datetime.datetime.now().strftime('%Y-%m-%d %H:%M')} · JSON 接口直连  ")
    L.append(f"> **消息**：{covered} 条（用户 {n_user} / 助手 {n_bot}）· 树覆盖率 {covered}/{len(msgs)} · 截断 {n_incomplete} 条 · 非完成态 {n_nonfin} 条  ")
    L.append(f"> **时间跨度**：{first_ts} ~ {last_ts}  ")
    L.append(f"> **分片**：{dict(type_cnt)} · 正文约 {total_chars} 字符 · 图片 {img_cnt} 张")
    L.append("")
    L.append("## 锚点导航说明")
    L.append("")
    L.append("- 每条消息边界锚点：`msg-序号`（树序），片段类型边界锚点：`msg-序号-类型-段号`。")
    L.append("- 每条消息头部提供 `↑上一条` / `↓下一条` / `父消息` 跳转链；类型边界以 `⟨类型·开始⟩` / `⟨类型·结束⟩` 标注。")
    L.append("- 思考（THINK）片段默认折叠，可点击展开。")
    L.append("")
    L.append("---")
    L.append("")

    # 预生成每条消息的锚点
    anchors = []
    for i, m in enumerate(order):
        anchors.append(f"msg-{i:04d}")

    for i, m in enumerate(order):
        aid = anchors[i]
        frags = [f for f in (m.get("fragments") or []) if f["type"] not in SKIP_TYPES]
        when = ts(m)
        is_user = m["role"] == "USER"
        prev_a = anchors[i - 1] if i > 0 else None
        next_a = anchors[i + 1] if i < len(order) - 1 else None
        # 父消息 = 树序上一条（单链情况下 parent 即 prev）
        nav = []
        if prev_a:
            nav.append(f"[↑ 上一条](#{prev_a})")
        if next_a:
            nav.append(f"[↓ 下一条](#{next_a})")
        nav_s = " ｜ ".join(nav) if nav else "（首条）"

        role_txt = "👤 用户" if is_user else "🤖 助手"
        L.append(f'<a id="{aid}"></a>')
        L.append(f"## {role_txt} · 第 {i+1} 条 · {when}")
        L.append("")
        L.append(f"`⟨消息·开始⟩ {aid}` ｜ {nav_s}")
        L.append("")
        seg = 0
        for f in frags:
            t = f["type"]
            if t == "REQUEST" and f.get("content"):
                seg += 1
                fa = f"{aid}-request-{seg}"
                L.append(f'<a id="{fa}"></a>')
                L.append(f"**⟨用户输入·开始⟩** [锚:{fa}](#{fa})")
                L.append("")
                L.append(f["content"])
                L.append("")
                L.append(f"**⟨用户输入·结束⟩** [返回消息头]({ aid })")
                L.append("")
            elif t == "THINK" and f.get("content"):
                seg += 1
                fa = f"{aid}-think-{seg}"
                el = f.get("elapsed_secs")
                el_s = f" · 耗时 {float(el):.1f}s" if el else ""
                L.append(f'<a id="{fa}"></a>')
                L.append(f"**⟨思考·开始⟩** [锚:{fa}](#{fa}){el_s}")
                L.append("")
                L.append("<details><summary>🧠 展开思考过程</summary>")
                L.append("")
                L.append(f["content"].strip())
                L.append("")
                L.append("</details>")
                L.append("")
                L.append(f"**⟨思考·结束⟩** [返回消息头]({aid})")
                L.append("")
            elif t == "RESPONSE" and f.get("content"):
                seg += 1
                fa = f"{aid}-resp-{seg}"
                L.append(f'<a id="{fa}"></a>')
                L.append(f"**⟨回答·开始⟩** [锚:{fa}](#{fa})")
                L.append("")
                L.append(f["content"].strip())
                L.append("")
                L.append(f"**⟨回答·结束⟩** [返回消息头]({aid})")
                L.append("")
            elif t == "TOOL_SEARCH":
                seg += 1
                fa = f"{aid}-search-{seg}"
                qs = [q.get("query", "") for q in (f.get("queries") or []) if q.get("query")]
                res = f.get("results") or []
                L.append(f'<a id="{fa}"></a>')
                L.append(f"**⟨联网检索·开始⟩** [锚:{fa}](#{fa})")
                L.append("")
                L.append(f"> 🔍 {f.get('content') or '联网搜索'}" + (f"｜查询词：{'；'.join(qs[:8])}" if qs else ""))
                if res:
                    for r0 in res[:10]:
                        u0 = r0.get("url") or ""
                        t0 = r0.get("title") or u0
                        L.append(f"> - [{t0}]({u0})" if u0 else f"> - {t0}")
                    if len(res) > 10:
                        L.append(f"> - …另有 {len(res)-10} 条结果")
                L.append("")
                L.append(f"**⟨联网检索·结束⟩** [返回消息头]({aid})")
                L.append("")
            elif t == "TOOL_OPEN":
                seg += 1
                fa = f"{aid}-open-{seg}"
                r0 = f.get("result") or {}
                L.append(f'<a id="{fa}"></a>')
                L.append(f"**⟨网页打开·开始⟩** [锚:{fa}](#{fa})")
                L.append("")
                if r0.get("url"):
                    L.append(f"> 🔗 打开网页：[{r0.get('title') or r0['url']}]({r0['url']})")
                else:
                    L.append(f"> 🔗 打开网页：（详情略）")
                L.append("")
                L.append(f"**⟨网页打开·结束⟩** [返回消息头]({aid})")
                L.append("")
            elif t == "FILE":
                for fl in f.get("files", []):
                    seg += 1
                    fa = f"{aid}-file-{seg}"
                    ent = MANIFEST.get(f"{SID}/{fl['id']}")
                    L.append(f'<a id="{fa}"></a>')
                    L.append(f"**⟨附件·开始⟩** [锚:{fa}](#{fa})")
                    L.append("")
                    if ent:
                        L.append(f"![{ent['orig']}]({ent['rel']})")
                        L.append("")
                        L.append(f"> 📎 附件：`{ent['orig']}` → 本地 `{ent['rel']}`（{ent.get('size', 0)//1024} KB）")
                    else:
                        L.append(f"> 📎 附件：`{fl.get('file_name')}`（未成功下载）")
                    L.append("")
                    L.append(f"**⟨附件·结束⟩** [返回消息头]({aid})")
                    L.append("")
        L.append(f"`⟨消息·结束⟩ {aid}`")
        L.append("")
        L.append("---")
        L.append("")

    text = "\n".join(L)
    dst = f"{OUT}/DeepSeek分享对话_{SID}.md"
    open(dst, "w", encoding="utf-8").write(text)

    # ---- 完整性自检 ----
    seq = [hashlib.sha256(json.dumps(
        [{"t": f["type"], "c": (f.get("content") or "")[:200]} for f in (m.get("fragments") or [])],
        ensure_ascii=False, sort_keys=True).encode()).hexdigest()[:12] for m in order]
    print(f"===== {SID} =====")
    print(f"msgs={len(msgs)} covered={covered} lost={len(msgs)-covered}")
    print(f"user={n_user} bot={n_bot} time=[{first_ts} ~ {last_ts}]")
    print(f"types={dict(type_cnt)} chars={total_chars} imgs={img_cnt}")
    print(f"truncated={n_incomplete} nonfinished={n_nonfin}")
    print(f"MD -> {dst} ({os.path.getsize(dst)} bytes)")
    print("full_hash =", hashlib.sha256("\n".join(seq).encode()).hexdigest()[:16])
    print()

    # user_msgs 副本（校对用）
    with open(f"{DIR}/user_msgs_{SID}.txt", "w", encoding="utf-8") as fp:
        for i, m in enumerate(order):
            if m["role"] != "USER":
                continue
            body = "\n".join(f["content"] for f in (m.get("fragments") or [])
                             if f["type"] == "REQUEST" and f.get("content"))
            fp.write(f"--- R{i} [{ts(m)}] ---\n{body}\n\n")
    print("user msgs dumped")
