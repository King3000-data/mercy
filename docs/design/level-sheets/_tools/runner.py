# Sequential, resumable generator for the MERCY level sheets (one Codex image generation at a time).
# Usage: python runner.py [--only <id-prefix>] [--max N]
# Stop cleanly: create _tools/STOP. Quota (HTTP 429 / usage limit) stops the run and records it in state.
import os, sys, re, glob, time, json, shutil, subprocess, datetime
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import plan, build_docs, post

CODEX = [r"node", os.path.expanduser(r"~/AppData/Roaming/npm/node_modules/@openai/codex/bin/codex.js")]
GEN = os.path.expanduser("~/.codex/generated_images")
SCR = os.path.expanduser(r"~/AppData/Local/hermes/cache/scratch/levelsheets")
RAW = os.path.join(SCR, "raw"); LOGS = os.path.join(SCR, "logs")
STOP = os.path.join(plan.ROOT, "_tools", "STOP")
QUOTA_RE = re.compile(r"(429|usage limit|rate limit|too many requests|quota|try again (at|in))", re.I)

def raw_path(jid): return os.path.join(RAW, jid.replace("/", "__") + ".png")

def gen(job, st):
    prompt = plan.prompt_for(job)
    args = CODEX + ["exec", "--skip-git-repo-check", "-c", "model_reasoning_effort=\"low\""]
    if job.get("ref"):
        rp = raw_path(job["ref"])
        if not os.path.exists(rp):
            return "noref", ""
        args += ["-i", rp]
    before = time.time()
    log = os.path.join(LOGS, job["id"].replace("/", "__") + ".log")
    try:
        r = subprocess.run(args, input=prompt, cwd=SCR, capture_output=True, text=True,
                           encoding="utf-8", errors="replace", timeout=900)
        out = (r.stdout or "") + "\n" + (r.stderr or "")
    except subprocess.TimeoutExpired:
        out = "TIMEOUT"
    with open(log, "w", encoding="utf-8") as f:
        f.write(prompt + "\n\n=====\n" + out)
    m = re.search(r"session id:\s*([0-9a-f-]{36})", out)
    cands = []
    if m:
        cands = glob.glob(os.path.join(GEN, m.group(1), "*.png"))
    if not cands:
        cands = [p for p in glob.glob(os.path.join(GEN, "*", "*.png")) if os.path.getmtime(p) > before]
    if cands:
        src = max(cands, key=os.path.getmtime)
        shutil.copy2(src, raw_path(job["id"]))
        return "ok", src
    tail = out[-1500:]
    if QUOTA_RE.search(tail):
        return "quota", tail
    return "fail", tail

def main():
    os.makedirs(RAW, exist_ok=True); os.makedirs(LOGS, exist_ok=True)
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    mx = int(sys.argv[sys.argv.index("--max") + 1]) if "--max" in sys.argv else 10**6
    done = 0
    st = plan.load_state(merge=False)
    st.pop("_quota", None); plan.save_state(st)
    for job in plan.all_jobs():
        st = plan.load_state(merge=False)
        merged = plan.load_state()
        if os.path.exists(STOP):
            print("STOP file found; exiting"); break
        if not job["id"].startswith(only): continue
        s = merged.get(job["id"], {})
        if s.get("status") in ("generated", "ok", "failed"): continue
        if done >= mx: break
        print(f"== {job['id']} {datetime.datetime.now():%H:%M:%S}", flush=True)
        res, info = gen(job, st)
        if res == "noref":
            print("   skip (reference not generated yet)"); continue
        if res == "quota":
            st[job["id"]] = dict(s, status="planned", note="quota hit")
            st["_quota"] = dict(time=datetime.datetime.now().isoformat(timespec="seconds"), msg=info[-600:])
            plan.save_state(st); build_docs.build()
            print("QUOTA HIT:\n" + info[-600:]); sys.exit(3)
        if res == "fail":
            tries = s.get("tries", 0) + 1
            st[job["id"]] = dict(s, status="failed" if tries >= 2 else "planned", tries=tries, note="no image: " + info[-200:].replace("\n", " "))
            print("   FAIL", info[-300:])
        else:
            post.finish(job, raw_path(job["id"]))
            st[job["id"]] = dict(status="generated", src=info, when=datetime.datetime.now().isoformat(timespec="seconds"),
                                 redo=s.get("redo", 0), note=s.get("note", "") if s.get("status") == "redo" else "")
            print("   ok", flush=True)
            done += 1
        plan.save_state(st); build_docs.build()
    print("DONE", done)

if __name__ == "__main__":
    main()
