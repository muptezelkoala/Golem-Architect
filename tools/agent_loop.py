#!/usr/bin/env python3
"""Otomatik iki rollü geliştirme döngüsü (MİMAR -> GELİŞTİRİCİ, gerekirse TEŞHİS).

Her rol ayrı `claude -p` çağrısıdır (temiz bağlam). Sabitler tools/agent_config.json,
rol talimatları .agent/prompts/*.md. Ayrıntı: docs/STAGE_TEMPLATE.md "Otomatik döngü".

  py -3 tools/agent_loop.py --dry-run        mimar çalışır, TASK.md yazılır; geliştirici yok; build tek başına
  py -3 tools/agent_loop.py [--max-tasks N]  döngü (temiz çalışma ağacı ister)
  .agent/STOP dosyası varsa döngü durur.

Yalnız standart kütüphane, Python 3.10+.
"""
from __future__ import annotations

import argparse
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CFG_PATH = ROOT / "tools" / "agent_config.json"


# ---------------------------------------------------------------- yardımcılar
def now() -> str:
    return datetime.now().strftime("%Y-%m-%d %H:%M")


def say(msg: str) -> None:
    print(f"[agent {datetime.now().strftime('%H:%M:%S')}] {msg}", flush=True)


def load_cfg() -> dict:
    with open(CFG_PATH, encoding="utf-8") as f:
        return json.load(f)


def rp(rel: str) -> Path:
    return ROOT / rel


def read(rel: str) -> str:
    p = rp(rel)
    return p.read_text(encoding="utf-8") if p.exists() else ""


def append(rel: str, text: str) -> None:
    p = rp(rel)
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p, "a", encoding="utf-8", newline="\n") as f:
        f.write(text)


def write(rel: str, text: str) -> None:
    p = rp(rel)
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding="utf-8", newline="\n")


KEEP_ENV = {"CLAUDE_CODE_OAUTH_TOKEN", "CLAUDE_CODE_USE_BEDROCK", "CLAUDE_CODE_USE_VERTEX"}


def child_env() -> dict[str, str]:
    """Bir Claude oturumunun içinden başlatılınca host değişkenlerini çocuk `claude`ya geçirme."""
    env = dict(os.environ)
    if "CLAUDE_CODE_ENTRYPOINT" in env or "CLAUDE_CODE_CHILD_SESSION" in env:
        for k in list(env):
            if (k.startswith("CLAUDE_CODE_") and k not in KEEP_ENV) or k == "ANTHROPIC_BASE_URL":
                env.pop(k)
    return env


def run(cmd: list[str], timeout: int | None = None, inp: str | None = None,
        env: dict[str, str] | None = None) -> tuple[int, str]:
    try:
        r = subprocess.run(cmd, cwd=ROOT, input=inp, capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=timeout, env=env)
        return r.returncode, (r.stdout or "") + (r.stderr or "")
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        return 124, out + f"\n[agent] TIMEOUT {timeout}s"


def git(*args: str) -> tuple[int, str]:
    return run(["git", *args])


def find_claude(cfg: dict) -> str:
    cand = os.environ.get("CLAUDE_BIN") or shutil.which(cfg.get("claude_bin", "claude"))
    if cand:
        return cand
    appdata = os.environ.get("APPDATA", "")
    hits = glob.glob(os.path.join(appdata, "Claude", "claude-code", "*", "*", "claude.exe"))

    def ver(p: str) -> tuple:
        v = Path(p).parent.parent.name
        return tuple(int(x) if x.isdigit() else 0 for x in v.split("."))

    if hits:
        return sorted(hits, key=ver)[-1]
    sys.exit("claude bulunamadı: PATH'e ekleyin ya da CLAUDE_BIN ayarlayın")


def find_bash() -> str:
    b = shutil.which("bash")
    if b and "system32" not in b.lower() and "windowsapps" not in b.lower():
        return b
    for base in (os.environ.get("ProgramFiles", r"C:\Program Files"), os.environ.get("ProgramW6432", "")):
        p = os.path.join(base, "Git", "bin", "bash.exe")
        if base and os.path.exists(p):
            return p
    sys.exit("Git Bash bulunamadı (build komutu bash ister)")


# ---------------------------------------------------------------- döngü
class Loop:
    def __init__(self, cfg: dict, dry: bool):
        self.cfg = cfg
        self.dry = dry
        self.P = cfg["paths"]
        self.claude = find_claude(cfg)
        self.waits = 0
        self.fix_rounds: dict[str, int] = {}
        rp(self.P["tmp"]).mkdir(parents=True, exist_ok=True)

    # ---- durum
    def stopped(self) -> bool:
        return rp(self.P["stop"]).exists()

    def lock_path(self) -> Path:
        return rp(self.P.get("lock", ".agent/LOCK"))

    def locked(self) -> bool:
        return self.lock_path().exists()

    def take_lock(self) -> bool:
        if self.locked():
            say("LOCK var (başka döngü çalışıyor): " + self.lock_path().read_text(encoding="utf-8", errors="replace").strip())
            return False
        write(self.P.get("lock", ".agent/LOCK"), f"pid {os.getpid()} · {now()}\n")
        return True

    def drop_lock(self) -> None:
        self.lock_path().unlink(missing_ok=True)

    def log(self, task: str, tag: str, model: str, attempts: str, esc: str, result: str) -> None:
        clean = lambda s: str(s).replace("|", "/").replace("\n", " ").strip()
        line = " | ".join(clean(x) for x in (now(), task, tag, model, attempts, esc, result))
        if not read(self.P["log"]):
            append(self.P["log"], "# Otomatik döngü günlüğü\n\nzaman | görev | etiket | model | deneme | yükseltme | sonuç\n---|---|---|---|---|---|---\n")
        append(self.P["log"], line + "\n")
        say("LOG " + line)

    def subst(self, text: str, extra: str = "", **kw: str) -> str:
        m = {
            "{task}": self.P["task"], "{queue}": self.P["queue"], "{review}": self.P["review"],
            "{state_file}": self.cfg["state_file"], "{stage_file}": self.cfg["active_stage_file"],
            "{extra}": extra,
        }
        for k, v in kw.items():
            m["{" + k + "}"] = v
        for k, v in m.items():
            text = text.replace(k, v)
        return text

    # ---- claude
    def call(self, role: str, model_key: str, prompt: str) -> tuple[bool, str]:
        c = self.cfg["claude"]
        model = self.cfg["models"][model_key]
        cmd = [self.claude, "-p", "--model", model, "--output-format", c["output_format"],
               "--permission-mode", c["permission_mode"]]
        tools = c["allowed_tools"].get(role, [])
        if tools:
            cmd += ["--allowedTools", *tools]
        cmd += c.get("extra_args", [])
        ul = self.cfg["usage_limit"]
        while True:
            say(f"{role} -> {model}")
            rc, out = run(cmd, timeout=c["timeout_sec"], inp=prompt, env=child_env())
            text, is_err = out, rc != 0
            try:
                j = json.loads(out.strip().splitlines()[-1]) if out.strip() else {}
                text = str(j.get("result", out))
                is_err = is_err or bool(j.get("is_error"))
            except (json.JSONDecodeError, IndexError):
                pass
            write(f"{self.P['tmp']}/{role}_last.txt", out)
            low = out.lower()
            if is_err and ("not logged in" in low or "/login" in low):
                say("Claude Code oturumu yok: bir terminalde `claude` çalıştırıp /login yapın (ya da `claude setup-token`).")
                return False, text.strip()
            if is_err and any(p in low for p in ul["patterns"]):
                self.waits += 1
                if self.waits > ul["max_waits"]:
                    self.log("-", "-", model, "-", "-", f"kullanım limiti: bekleme sınırı ({ul['max_waits']}) aşıldı")
                    sys.exit(3)
                self.log("-", "-", model, "-", "-", f"kullanım limiti: bekleme #{self.waits} ({ul['wait_sec'] // 60} dk)")
                if not self.sleep(ul["wait_sec"]):
                    sys.exit(0)
                continue
            return (not is_err), text.strip()

    def sleep(self, sec: int) -> bool:
        end = time.time() + sec
        while time.time() < end:
            if self.stopped():
                say("STOP bulundu, bekleme kesildi")
                return False
            time.sleep(min(60, max(1, end - time.time())))
        return True

    # ---- git
    def snapshot(self) -> dict[str, str]:
        _, out = git("status", "--porcelain=v1", "-uall")
        snap = {}
        for ln in out.splitlines():
            if len(ln) < 4:
                continue
            path = ln[3:].split(" -> ")[-1].strip().strip('"')
            p = rp(path)
            snap[path] = hashlib.sha1(p.read_bytes()).hexdigest() if p.is_file() else "-"
        return snap

    def changed_since(self, before: dict[str, str]) -> list[str]:
        after = self.snapshot()
        return sorted(k for k in set(before) | set(after) if before.get(k) != after.get(k))

    def revert(self) -> None:
        git("checkout", "--", ".", ":(exclude).agent")
        git("clean", "-fd", "-e", ".agent")

    def tree_clean(self) -> bool:
        _, out = git("status", "--porcelain")
        return out.strip() == ""

    # ---- build
    def build(self) -> tuple[bool, str]:
        b = self.cfg["build"]
        cmd = list(b["command"])
        if cmd and cmd[0] == "bash":
            cmd[0] = find_bash()
        say("build: " + " ".join(b["command"]))
        t0 = time.time()
        rc, out = run(cmd, timeout=b["timeout_sec"])
        scanned = out
        for lg in b.get("scan_logs", []):
            p = rp(lg)
            if p.exists() and p.stat().st_mtime >= t0 - 1:
                scanned += "\n" + p.read_text(encoding="utf-8", errors="replace")
        hits = [ln for ln in scanned.splitlines()
                if any(re.search(r"\b" + re.escape(pat) + r"\b", ln) for pat in b["fail_patterns"])]
        ok = rc == 0 and not hits
        tail = "\n".join(out.splitlines()[-40:])
        if hits:
            tail += "\n--- hata satırları ---\n" + "\n".join(hits[:30])
        write(f"{self.P['tmp']}/build_tail.txt", f"exit {rc}, {time.time() - t0:.0f} s\n{tail}\n")
        return ok, f"exit {rc}, {len(hits)} hata satırı, {time.time() - t0:.0f} s"

    # ---- görev
    def parse_task(self) -> dict:
        t = read(self.P["task"])
        d = {"title": "", "status": "", "tag": "", "complexity": "", "area": "", "queue_item": ""}
        for ln in t.splitlines():
            if ln.startswith("# ") and not d["title"]:
                d["title"] = ln[2:].strip()
            m = re.match(r"^(status|tag|complexity|area|queue_item):\s*(.+)$", ln.strip())
            if m and not d[m.group(1)]:
                d[m.group(1)] = m.group(2).strip()
        d["tag"] = "[VISUAL]" if "VISUAL" in d["tag"].upper() else "[AUTO]"
        d["complexity"] = "high" if "high" in d["complexity"].lower() else "low"
        return d

    def dev_model(self, task: dict) -> str:
        r = self.cfg["routing"]["developer"]
        if task["tag"] == "[VISUAL]":
            return r["VISUAL"]
        return r["AUTO_high"] if task["complexity"] == "high" else r["AUTO_low"]

    def open_visual_areas(self) -> set[str]:
        areas = set()
        for ln in read(self.P["review"]).splitlines():
            if ln.startswith("- [ ]"):
                parts = [x.strip() for x in ln[5:].split("|")]
                if len(parts) >= 2:
                    areas.add(parts[1].lower())
        return areas

    def architect(self) -> dict | None:
        tpl = read(f"{self.P['prompts_dir']}/architect.md")
        extra = ""
        for round_ in range(2):
            rp(self.P["task"]).unlink(missing_ok=True)
            before = self.snapshot()
            ok, text = self.call("architect", self.cfg["routing"]["architect"], self.subst(tpl, extra))
            stray = [p for p in self.changed_since(before)
                     if p not in self.cfg["claude"]["architect_writable"] and not p.startswith(self.P["tmp"])]
            if stray:
                say("UYARI mimar izin dışı dosyalara dokundu: " + ", ".join(stray))
                if not self.dry:
                    self.revert()
            if not ok or not rp(self.P["task"]).exists():
                say("mimar başarısız: " + text[:300])
                return None
            task = self.parse_task()
            if task["status"].lower().startswith("none"):
                return task
            area = task["area"].lower()
            if task["tag"] == "[VISUAL]" and area in self.open_visual_areas() and round_ == 0:
                extra = (f"- DİKKAT: '{area}' alanında REVIEW'da açık [VISUAL] var; bu alanda [VISUAL] açma, "
                         "sıradaki [AUTO] görevi seç.")
                continue
            if task["tag"] == "[VISUAL]" and area in self.open_visual_areas():
                task["status"] = "none (aynı alanda açık VISUAL)"
            return task
        return None

    def develop(self, task: dict) -> tuple[bool, str, int, bool]:
        tpl = read(f"{self.P['prompts_dir']}/developer.md")
        base = self.dev_model(task)
        r = self.cfg["routing"]
        escalated, model, extra = False, base, ""
        n = self.cfg["max_attempts"]
        for attempt in range(1, n + 1):
            if self.stopped():
                return False, model, attempt - 1, escalated
            if base == "sonnet" and attempt > r["sonnet_fail_escalate_after"]:
                model, escalated = r["escalate_to"], True
            ok, text = self.call("developer", model, self.subst(tpl, extra))
            say(f"geliştirici deneme {attempt}: {text[-200:]}")
            built, summary = self.build() if ok else (False, "claude hatası")
            if built:
                return True, model, attempt, escalated
            git("diff", "--output=" + f"{self.P['tmp']}/failed.diff")
            self.revert()
            extra = (f"- Önceki deneme ({attempt}) başarısız: {summary}. Build çıktısının sonu: "
                     f"`{self.P['tmp']}/build_tail.txt`. Önceki fark: `{self.P['tmp']}/failed.diff`. "
                     "Çalışma ağacı geri alındı; baştan, daha küçük ve güvenli uygula.")
        return False, model, n, escalated

    def diagnose(self, task: dict, attempts: int) -> None:
        tpl = read(f"{self.P['prompts_dir']}/diagnose.md")
        before = self.snapshot()
        ok, text = self.call("diagnose", self.cfg["routing"]["diagnose"], self.subst(
            tpl, attempts=str(attempts), failed_diff=f"{self.P['tmp']}/failed.diff",
            build_tail=f"{self.P['tmp']}/build_tail.txt"))
        stray = [p for p in self.changed_since(before) if p not in self.cfg["claude"]["diagnose_writable"]]
        if stray:
            say("UYARI teşhis izin dışı dosyalara dokundu, geri alınıyor: " + ", ".join(stray))
            self.revert()
        say("teşhis: " + text[-300:])
        if rp(self.P["queue"]).exists():
            git("add", self.P["queue"])
            git("commit", "-m", f"{self.cfg['git']['commit_prefix']}teşhis: {task['title']}")

    def mark_queue(self, task: dict) -> None:

        item = task.get("queue_item", "")
        q = read(self.P["queue"])
        if item and ("- [ ] " + item) in q:
            write(self.P["queue"], q.replace("- [ ] " + item, "- [x] " + item, 1))

    def commit(self, task: dict) -> str:
        git("add", "-A")
        rc, out = git("commit", "-m", f"{self.cfg['git']['commit_prefix']}{task['title']}")
        if rc != 0:
            say("commit başarısız: " + out[-300:])
            return ""
        _, sha = git("rev-parse", "--short", "HEAD")
        if self.cfg["git"].get("push"):
            git("push")
        return sha.strip()

    # ---- denetçi
    def review(self, task: dict, sha: str, dry_note: str = "") -> str:
        """Commit sonrası DENETÇİ rolü: yalnız .agent/QUEUE.md'ye düzeltme maddesi yazabilir."""
        tpl = read(f"{self.P['prompts_dir']}/review.md")
        key = task.get("title") or "-"
        rounds = self.fix_rounds.get(key, 0)
        max_rounds = int(self.cfg["claude"].get("review_max_fix_rounds", 2))
        if rounds >= max_rounds:
            append(self.P["review"], f"- [!] {now()[:10]} | kullanıcı kararı | {key} | "
                                      f"{rounds} düzeltme turu sonrası hâlâ sorun bildirdi, denetim durduruldu\n")
            self.log(key, task.get("tag") or "-", self.cfg["models"][self.cfg["routing"]["review"]], "-", "-",
                     f"denetim: {rounds} tur sonrası kullanıcı kararı (REVIEW.md)")
            return "kullanıcı kararı"
        extra = dry_note or (f"Denetlenen commit: {sha} (`git show {sha}`). Bu commit az önce yapıldı.")
        q_before = read(self.P["queue"])
        before = self.snapshot()
        ok, text = self.call("review", self.cfg["routing"]["review"],
                             self.subst(tpl, extra, review_round=str(rounds + 1)))
        writable = set(self.cfg["claude"].get("review_writable", [self.P["queue"]]))
        stray = [p for p in self.changed_since(before)
                 if p not in writable and not p.startswith(self.P["tmp"])]
        if stray:
            say("UYARI denetçi izin dışı dosyalara dokundu, geri alınıyor: " + ", ".join(stray))
            self.revert()
        q_after = read(self.P["queue"])
        added = len([ln for ln in q_after.splitlines()
                     if ln.startswith("- [ ] düzeltme:") and ln not in q_before.splitlines()])
        say("denetim: " + text.replace("\n", " ")[-300:])
        self.log(key, task.get("tag") or "-", self.cfg["models"][self.cfg["routing"]["review"]], "-", "-",
                 "denetim: OK" if added == 0 else f"denetim: {added} düzeltme maddesi")
        if added:
            self.fix_rounds[key] = rounds + 1
            if self.dry:
                write(self.P["queue"], q_before)
                say("dry-run: denetçi yolu çalıştı, QUEUE geri alındı (commit yok)")
                return f"{added} madde (dry-run)"
            git("add", self.P["queue"])
            git("commit", "-m", f"{self.cfg['git']['commit_prefix']}denetim: {key} ({added} düzeltme)")
            if self.cfg["git"].get("push"):
                git("push")
            return f"{added} madde"
        return "OK"

    # ---- ana akış
    def dry_run(self) -> int:
        say(f"DRY-RUN · claude: {run([self.claude, '--version'])[1].strip()}")
        task = self.architect()
        if not task:
            ok, summary = self.build()
            say(f"build tek başına: {'GEÇTİ' if ok else 'KALDI'} ({summary})")
            self.log("-", "-", self.cfg["models"]["opus"], "-", "-",
                     f"dry-run: mimar başarısız, build {'geçti' if ok else 'kaldı'}")
            return 1
        dm = self.cfg["models"][self.dev_model(task)]
        say(f"TASK: {task['title']} | {task['tag']} | complexity {task['complexity']} | area {task['area']} | "
            f"status {task['status']} | geliştirici modeli {dm}")
        ok, summary = self.build()
        say(f"build tek başına: {'GEÇTİ' if ok else 'KALDI'} ({summary})")
        self.log(task["title"] or "-", task["tag"], dm, "0", "yok",
                 f"dry-run: TASK yazıldı, geliştirici çalışmadı, build {'geçti' if ok else 'kaldı'}")
        _, head = git("rev-parse", "--short", "HEAD")
        rev = self.review(task, head.strip(), dry_note=(
            f"Denetlenen commit: {head.strip()} (`git show {head.strip()} --stat`). DRY-RUN: yalnız çağrı yolunu doğrula; "
            "yeni düzeltme maddesi açma, `REVIEW: OK` yaz."))
        say(f"denetçi yolu: {rev}")
        return 0

    def loop(self, max_tasks: int) -> int:
        if self.cfg["git"]["require_clean_tree"] and not self.tree_clean():
            say("Çalışma ağacı temiz değil (commit edilmemiş/izlenmeyen dosyalar). Döngü geri alma yaptığı için başlamaz.")
            return 2
        self.log("-", "-", "-", "-", "-", f"döngü başladı (--max-tasks {max_tasks})")
        for i in range(1, max_tasks + 1):
            if self.stopped():
                say("STOP bulundu, çıkılıyor")
                break
            say(f"tur {i}/{max_tasks}")
            task = self.architect()
            if task is None:
                self.log("-", "-", self.cfg["models"]["opus"], "-", "-", "mimar başarısız")
                break
            if task["status"].lower().startswith("none"):
                self.log(task["title"] or "-", task["tag"], self.cfg["models"]["opus"], "0", "yok",
                         "uygun görev yok: " + task["status"])
                break
            ok, mk, attempts, esc = self.develop(task)
            model = self.cfg["models"][mk]
            if ok:
                self.mark_queue(task)
                if task["tag"] == "[VISUAL]":
                    append(self.P["review"], ("" if read(self.P["review"]) else
                           "# Görsel onay kuyruğu\n\n`- [ ]` bekliyor · `- [x]` onaylı · `- [!]` reddedildi (nedeni satır sonuna)\n\n")
                           + f"- [ ] {now()[:10]} | {task['area'].lower() or '-'} | {task['title']} | commit: (bkz. LOG)\n")
                self.log(task["title"], task["tag"], model, attempts, "var" if esc else "yok", "başarılı")
                sha = self.commit(task)
                say(f"commit {sha}")
                if sha:
                    rev = self.review(task, sha)
                    say(f"denetim sonucu: {rev}")
            else:
                self.log(task["title"], task["tag"], model, attempts, "var" if esc else "yok",
                         "başarısız, geri alındı" + (" (STOP)" if self.stopped() else ", teşhis"))
                git("add", self.P["log"])
                git("commit", "-m", f"{self.cfg['git']['commit_prefix']}log: {task['title']} başarısız")
                if self.stopped():
                    break
                self.diagnose(task, attempts)
        say(f"bitti · kullanım limiti beklemesi: {self.waits}")
        return 0


def main() -> int:
    for s in (sys.stdout, sys.stderr):
        try:
            s.reconfigure(encoding="utf-8")
        except (AttributeError, ValueError):
            pass
    cfg = load_cfg()
    ap = argparse.ArgumentParser(description="Otomatik MİMAR/GELİŞTİRİCİ döngüsü")
    ap.add_argument("--max-tasks", type=int, default=cfg["max_tasks_default"])
    ap.add_argument("--dry-run", action="store_true", help="mimar + build; geliştirici yok, commit yok")
    a = ap.parse_args()
    if sys.version_info < (3, 10):
        sys.exit("Python 3.10+ gerekli")
    lp = Loop(cfg, a.dry_run)
    if lp.stopped():
        say(".agent/STOP var; döngü başlamadı (dosyayı silin)")
        return 0
    if not lp.take_lock():
        return 4
    try:
        return lp.dry_run() if a.dry_run else lp.loop(a.max_tasks)
    finally:
        lp.drop_lock()


if __name__ == "__main__":
    sys.exit(main())
