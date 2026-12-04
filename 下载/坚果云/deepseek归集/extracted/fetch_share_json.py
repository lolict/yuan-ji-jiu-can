#!/usr/bin/env python3
"""抓取三条新分享链接（复用已验证方法：GET /api/v0/share/content + Chrome UA + Referer）"""
import json, time, urllib.request

DIR = "/home/z/my-project/agents/6ac14e5651f216afc2704a5d/ds_scrape"
SIDS = ["opt24v180x0jtidm03", "o2bcwu2f2fstm6klcd", "d6tfsxi3zvc3oo4k4e"]
UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")

for SID in SIDS:
    dst = f"{DIR}/api_{SID}.json"
    url = f"https://chat.deepseek.com/api/v0/share/content?share_id={SID}"
    ok, info = False, ""
    for attempt in range(3):
        try:
            req = urllib.request.Request(url, headers={
                "User-Agent": UA,
                "Referer": f"https://chat.deepseek.com/share/{SID}",
                "Accept": "application/json",
            })
            with urllib.request.urlopen(req, timeout=30) as r:
                body = r.read()
            d = json.loads(body)
            nmsg = len(d["data"]["biz_data"]["messages"])
            open(dst, "wb").write(body)
            ok, info = True, f"OK {nmsg} msgs, {len(body)} bytes, title={d['data']['biz_data'].get('title')}"
            break
        except Exception as e:
            info = f"{type(e).__name__}: {e}"
            time.sleep(2)
    print(f"{SID}: " + ("SUCCESS " if ok else "FAILED ") + info)
