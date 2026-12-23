"""只取两个要用的导出模板。整包 1.3 GB，这里按需分段读。"""
import io, os, re, subprocess, zipfile
U = "https://godot-releases.nbg1.your-objectstorage.com/4.8-stable/Godot_v4.8-stable_export_templates.tpz"
D = os.path.expanduser("~/.local/share/godot/export_templates/4.8.stable"); WANT = ["windows_release_x86_64.exe", "linux_release.x86_64"]


class Remote(io.RawIOBase):
    def __init__(s): s.n = int(re.findall(r"(?i)content-length: (\d+)", subprocess.run(["curl", "-sIL", U], capture_output=True, text=True).stdout)[-1]); s.p = 0
    def seekable(s): return True
    def readable(s): return True
    def tell(s): return s.p
    def seek(s, o, w=0): s.p = [o, s.p + o, s.n + o][w]; return s.p
    def readinto(s, b):
        e = min(s.n, s.p + len(b)) - 1
        if e < s.p: return 0
        d = subprocess.run(["curl", "-sfL", "-r", f"{s.p}-{e}", U], capture_output=True, check=True).stdout; b[:len(d)] = d; s.p += len(d); return len(d)


os.makedirs(D, exist_ok=True); need = [w for w in WANT if not os.path.exists(f"{D}/{w}")]
if need:
    z = zipfile.ZipFile(io.BufferedReader(Remote(), 8 << 20))
    for w in need:
        with open(f"{D}/{w}.part", "wb") as f: f.write(z.read("templates/" + w))
        os.chmod(f"{D}/{w}.part", 0o755); os.rename(f"{D}/{w}.part", f"{D}/{w}")
print("导出模板：", " ".join(f"{w} {os.path.getsize(f'{D}/{w}') >> 20}MB" for w in WANT))
