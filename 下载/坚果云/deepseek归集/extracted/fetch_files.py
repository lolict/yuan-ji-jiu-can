#!/usr/bin/env python3
"""下载 FILE 图片（files.deepseeksvc.com 端点，ty=p&fmt=jpeg → PIL 轻量化 jpg）"""
import json, os, time, urllib.request, io
from PIL import Image

DIR = "/home/z/my-project/agents/6ac14e5651f216afc2704a5d/ds_scrape"
OUT = "/home/z/my-project/shared/02_AI交付区/DeepSeek分享抓取-20261116"
IMG = f"{OUT}/images"
FIL = f"{OUT}/files"
os.makedirs(IMG, exist_ok=True)
os.makedirs(FIL, exist_ok=True)
# 清理上次误存的 HTML
for old in os.listdir(IMG):
    os.remove(os.path.join(IMG, old))

UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36")

manifest = {}
for SID in ["1y5a4l4o24k64k8npg", "lu921nlitzuch3a90y"]:
    d = json.load(open(f"{DIR}/api_{SID}.json"))
    msgs = d["data"]["biz_data"]["messages"]
    idx = 0
    for m in msgs:
        for f in (m.get("fragments") or []):
            if f["type"] != "FILE":
                continue
            for fl in f.get("files", []):
                idx += 1
                sp = fl.get("signed_path")
                if not sp:
                    print(f"  !! no signed_path: {fl.get('file_name')}")
                    continue
                name = fl.get("file_name") or f"file_{idx}"
                is_img = fl.get("is_image")
                ok, info = False, ""
                raw = None
                for attempt in range(3):
                    try:
                        u = f"https://files.deepseeksvc.com/api{sp}&ty=p&fmt=jpeg" if is_img \
                            else f"https://files.deepseeksvc.com/api{sp}&ty=p&fmt=png"
                        req = urllib.request.Request(u, headers={
                            "User-Agent": UA,
                            "Referer": "https://chat.deepseek.com/",
                        })
                        with urllib.request.urlopen(req, timeout=60) as r:
                            raw = r.read()
                        break
                    except Exception as e:
                        info = f"{type(e).__name__}: {e}"
                        time.sleep(2)
                if not raw:
                    print(f"  !! FAIL {name}: {info}")
                    continue
                if is_img:
                    try:
                        im = Image.open(io.BytesIO(raw))
                        if im.mode not in ("RGB", "L"):
                            im = im.convert("RGB")
                        base = f"{SID[:6]}_{idx:02d}"
                        dst = f"{IMG}/{base}.jpg"
                        im.save(dst, "JPEG", quality=82, optimize=True)
                        manifest[f"{SID}/{fl['id']}"] = {
                            "rel": f"images/{base}.jpg", "orig": name,
                            "size": os.path.getsize(dst), "w": im.width, "h": im.height}
                        ok, info = True, f"{len(raw)}B -> {os.path.getsize(dst)}B {im.size}"
                    except Exception as e:
                        print(f"  !! PIL fail {name}: {e}")
                        continue
                else:
                    dst = f"{FIL}/{SID[:6]}_{name}"
                    open(dst, "wb").write(raw)
                    manifest[f"{SID}/{fl['id']}"] = {"rel": f"files/{SID[:6]}_{name}", "orig": name,
                                                     "size": os.path.getsize(dst)}
                    ok, info = True, f"{len(raw)} bytes"
                print(f"  [{SID[:6]} #{idx}] {'OK ' if ok else 'FAIL'} {name[:48]} : {info}")

json.dump(manifest, open(f"{DIR}/img_manifest_1116.json", "w"), ensure_ascii=False, indent=1)
print(f"\nmanifest: {len(manifest)} files")
