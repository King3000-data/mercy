"""Generate an Elias reference mesh with Microsoft TRELLIS.2 (MIT) via its free Hugging Face Space.
Run: py -3.12 run_trellis2.py [seed]   -> trellis2_elias_<seed>.glb next to this file.
"""
import os, sys, shutil, time
from gradio_client import Client, handle_file

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "..", "..", "docs", "character-bible", "elias", "model_target_approved.png")
seed = int(sys.argv[1]) if len(sys.argv) > 1 else 16

c = Client("microsoft/TRELLIS.2")
try:
    c.predict(api_name="/start_session")
except Exception as e:
    print("start_session:", e)
t = time.time()
pre = c.predict(handle_file(os.path.abspath(SRC)), api_name="/preprocess_image")
print("preprocessed", pre, round(time.time() - t, 1), "s")
shutil.copy(pre if isinstance(pre, str) else pre["path"], os.path.join(HERE, "trellis2_input.png"))
glb = c.predict(handle_file(pre if isinstance(pre, str) else pre["path"]), seed, "1024",
                decimation_target=200000, texture_size=2048, api_name="/generate_glb")
path = glb if isinstance(glb, str) else glb.get("path") or glb.get("value")
out = os.path.join(HERE, f"trellis2_elias_{seed}.glb")
shutil.copy(path, out)
print("wrote", out, os.path.getsize(out), "bytes", round(time.time() - t, 1), "s")
