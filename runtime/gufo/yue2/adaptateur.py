"""TEMPORAIRE, le temps que gufo-org/gufo#1233 (YuE2) soit mergée et livrée
sur la capacité `audio_generation` : présente le contrat des routes média de
gufo 0.42.0 (#1832), celui de l'onglet Musique de llm-proxy, devant le
`gufo serve music` de la PR, dont l'API est plus ancienne. Lancé par
llama-swap (modèle « musique » de gufo-llama-swap.yaml), il joint gufo par
/upstream/yue2-3b du même llama-swap, qui charge YuE2 à la demande.

  POST /v1/audio/music {model, prompt, lyrics, duration, seed,
       response_format}, Prefer: wait
    -> POST de la PR {model, prompt, lyrics | instrumental, seconds,
       response_format, gufo.seed} (202), sondage du job, puis le WAV (200)
  GET  /v1/models  le modèle servi, sans charger YuE2
  DELETE /v1/audio/music/{id}  relayé

Python standard. Usage : adaptateur.py <port> <url de gufo> <modèle>
"""
import json
import sys
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = int(sys.argv[1])
GUFO = sys.argv[2].rstrip("/")
MODELE = sys.argv[3]
SONDE = 2.0
CHAMPS = {"model", "prompt", "lyrics", "duration", "seed", "response_format"}


def gufo(method: str, path: str, body=None, timeout=30):
    """(statut, en-têtes, octets) d'une requête à gufo ; les erreurs HTTP
    sont rendues telles quelles, pas levées."""
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(GUFO + path, data=data, method=method,
                                 headers={"content-type": "application/json"} if data else {})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.status, dict(r.headers), r.read()
    except urllib.error.HTTPError as e:
        return e.code, dict(e.headers), e.read()


class Adaptateur(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        sys.stderr.write("adaptateur : " + (fmt % args) + "\n")

    def _send(self, code: int, body: bytes, kind="application/json"):
        self.send_response(code)
        self.send_header("content-type", kind)
        self.send_header("content-length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _error(self, code: int, message: str, param=None, kind="invalid_request_error"):
        err = {"message": message, "type": kind}
        if param:
            err["param"] = param
        self._send(code, json.dumps({"error": err}).encode())

    def do_GET(self):
        if self.path == "/v1/models":
            return self._send(200, json.dumps(
                {"object": "list", "data": [{"id": MODELE, "object": "model",
                                             "owned_by": "gufo-pr1233"}]}).encode())
        if self.path == "/health":
            return self._send(200, b'{"status":"ok"}')
        self._error(404, "unknown route")

    def do_DELETE(self):
        if not self.path.startswith("/v1/audio/music/"):
            return self._error(404, "unknown route")
        self.rfile.read(int(self.headers.get("content-length") or 0))
        status, _, body = gufo("DELETE", self.path)
        self._send(status, body)

    def do_POST(self):
        if self.path != "/v1/audio/music":
            return self._error(404, "unknown route")
        try:
            req = json.loads(self.rfile.read(int(self.headers.get("content-length") or 0)) or b"{}")
        except ValueError:
            return self._error(400, "invalid JSON")
        if not isinstance(req, dict):
            return self._error(400, "the body must be a JSON object")
        inconnu = sorted(set(req) - CHAMPS)
        if inconnu:
            return self._error(400, f"unknown field '{inconnu[0]}'", inconnu[0])
        if req.get("model", MODELE) != MODELE:
            return self._error(404, "unknown music model", "model")
        corps = {"model": MODELE, "response_format": req.get("response_format") or "wav"}
        for cle in ("prompt", "lyrics"):
            if req.get(cle):
                corps[cle] = req[cle]
        if not req.get("lyrics"):
            corps["instrumental"] = True
        if req.get("duration") is not None:
            corps["seconds"] = req["duration"]
        if req.get("seed") is not None:
            corps["gufo"] = {"seed": req["seed"]}
        status, _, body = gufo("POST", "/v1/audio/music", corps)
        if status != 202:
            return self._send(status, body)     # 400 avec param, 404, 429, 503
        job = json.loads(body)["id"]
        self.log_message("job %s créé", job)
        try:
            while True:
                time.sleep(SONDE)
                status, _, body = gufo("GET", f"/v1/audio/music/{job}")
                etat = json.loads(body) if status == 200 else {}
                statut = etat.get("status")
                if statut == "completed":
                    status, headers, wav = gufo("GET", f"/v1/audio/music/{job}/content",
                                                timeout=300)
                    if status != 200:
                        return self._send(status, wav)
                    self.log_message("job %s terminé (%d octets)", job, len(wav))
                    return self._send(200, wav, "audio/wav")
                if statut in ("failed", "cancelled", "canceled", "expired") or status != 200:
                    err = etat.get("error") or {}
                    code = 409 if statut in ("cancelled", "canceled") else (
                        400 if err.get("code") == "invalid_input" else 500)
                    return self._error(code, err.get("message") or f"music job {statut or status}",
                                       err.get("param"), err.get("code") or "server_error")
        except (BrokenPipeError, ConnectionResetError):
            gufo("DELETE", f"/v1/audio/music/{job}")
            self.log_message("client parti : job %s supprimé", job)


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", PORT), Adaptateur).serve_forever()
