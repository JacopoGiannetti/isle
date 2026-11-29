#!/usr/bin/env python3
"""Una generazione su fal.ai: mette in coda, aspetta, scarica i file del risultato.

Uso: python3 scripts/fal.py <modello> <input.json> <cartella uscita>
La chiave si legge da FAL_KEY o dal file indicato in FAL_ENV_FILE (default: il .env del backend di Cherry),
e non viene mai stampata. Stampa l'URL di ogni file scaricato (serve per passare un'immagine a un modello video).
"""
import json
import os
import sys
import time
import urllib.request

model, input_path, out_dir = sys.argv[1], sys.argv[2], sys.argv[3]


def load_key():
    if os.environ.get("FAL_KEY"):
        return os.environ["FAL_KEY"]
    path = os.environ.get("FAL_ENV_FILE", os.path.expanduser("~/Documents/WORKSPACE/Cherry/backend/.env"))
    for line in open(path):
        if line.startswith("FAL_KEY="):
            return line.split("=", 1)[1].strip().strip('"').strip("'")
    sys.exit("FAL_KEY non trovata")


HEADERS = {"Authorization": f"Key {load_key()}", "Content-Type": "application/json"}


def call(url, body=None):
    req = urllib.request.Request(url, data=json.dumps(body).encode() if body is not None else None,
                                 headers=HEADERS, method="POST" if body is not None else "GET")
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read())


submitted = call(f"https://queue.fal.run/{model}", json.load(open(input_path)))
status_url, response_url = submitted["status_url"], submitted["response_url"]
print("in coda", submitted["request_id"], flush=True)
start = time.time()
while True:
    state = call(status_url)
    if state["status"] == "COMPLETED":
        break
    if state["status"] in ("FAILED", "ERROR", "CANCELLED"):
        sys.exit(f"fal: {state}")
    if time.time() - start > 1800:
        sys.exit("fal: più di 30 minuti, mi fermo")
    time.sleep(5)
result = call(response_url)
os.makedirs(out_dir, exist_ok=True)


def media(obj):
    """Tutti gli URL di file nel risultato (images[], video, image...)."""
    if isinstance(obj, dict):
        if isinstance(obj.get("url"), str) and obj["url"].startswith("http"):
            yield obj["url"]
        for v in obj.values():
            yield from media(v)
    elif isinstance(obj, list):
        for v in obj:
            yield from media(v)


for i, url in enumerate(media(result)):
    ext = os.path.splitext(url.split("?")[0])[1] or ".bin"
    dest = os.path.join(out_dir, f"{model.replace('/', '_')}-{int(start)}-{i}{ext}")
    urllib.request.urlretrieve(url, dest)
    print("FILE", dest, url, flush=True)
