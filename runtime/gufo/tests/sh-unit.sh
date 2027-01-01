#!/usr/bin/env bash
# =============================================================================
# Test unitaire du runtime gufo : ce qui dépend de l'ENVIRONNEMENT plutôt que
# d'une entrée, et qui, en cas de bug, casse SILENCIEUSEMENT ou coûte une
# série de mesures. Le .env généré (runtime.sh) et son rendu par le VRAI
# `docker compose config` quand il est là, la cohérence de
# gufo-llama-swap.yaml (noms, contexte annoncé, groupes), l'image épinglée à
# un seul endroit, ce que gufo ajoute au pilotage générique (modèle préchargé
# gardé par --restart, refus avant écriture) et les cibles de téléchargement.
#
# Jusqu'au 09/10/2026 c'était la section (i) du tests/sh-unit.sh du dépôt ;
# chaque runtime porte désormais ses tests (runtime/CONTRAT.md), et
# tests/sh-unit.sh, à la racine, vérifie le contrat puis lance ceux-ci.
#
# Tout passe par un faux `docker`, un faux `getent` et un faux `curl` : aucun
# démon, aucun conteneur, aucun réseau.
# Lancement : runtime/gufo/tests/sh-unit.sh
# =============================================================================
set -uo pipefail

TESTS_DIR="$(dirname "$(realpath "$0")")"
# Dossier du runtime, et racine du dépôt (lib/ générique).
RT_DIR="$(dirname "$TESTS_DIR")"
REPO_DIR="$(dirname "$(dirname "$RT_DIR")")"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
rc=0

SVC="$TMP/svc"
mkdir -p "$SVC/bin" "$SVC/repo/runtime/gufo" "$SVC/home/models" "$SVC/etat"
# runtime.sh lit l'image épinglée de gufo dans ce fichier dès qu'il est sourcé,
# et le pilotage générique cherche le compose à runtime/<nom>/docker-compose.yml.
cp "$RT_DIR/IMAGE" "$RT_DIR/docker-compose.yml" "$RT_DIR/gufo-llama-swap.yaml" "$SVC/repo/runtime/gufo/"

# Faux docker : journalise chaque appel (c'est lui qui prouve qu'aucun
# « compose restart » n'est émis) et lit l'état du conteneur dans des fichiers
# que le test pose. etat/image à 0 simule une image absente.
cat > "$SVC/bin/docker" <<EOF
#!/usr/bin/env bash
E="$SVC/etat"
EOF
cat >> "$SVC/bin/docker" <<'EOF'
printf '%s\n' "$*" >> "$E/docker.log"
case "$1" in
  info) exit 0 ;;
  image)
    [[ "$2" == "inspect" ]] || exit 1
    [[ "$(cat "$E/image" 2>/dev/null || echo 1)" == "1" ]] || exit 1
    exit 0 ;;
  inspect)
    case "$*" in
      *State.Running*)  cat "$E/running"  2>/dev/null || echo false ;;
      *State.Status*)   cat "$E/status"   2>/dev/null || echo running ;;
      *State.ExitCode*) cat "$E/exitcode" 2>/dev/null || echo 0 ;;
    esac
    exit 0 ;;
  compose | stop) exit 0 ;;
  logs) cat "$E/logs" 2>/dev/null; exit 0 ;;
  run)
    # download.sh : « gufo model install <id> » dans GUFO_MODELS_DIR. Le faux
    # installe un pipeline minimal (model_index.json, text_encoder/), ce que
    # heretic exige avant de monter son encodeur.
    gm=""; for a in "$@"; do [[ "$a" == GUFO_MODELS_DIR=* ]] && gm="${a#GUFO_MODELS_DIR=}"; done
    id="${@: -1}"
    mkdir -p "$gm/$id/text_encoder"; echo '{}' > "$gm/$id/model_index.json"
    exit 0 ;;
  pull) exit 0 ;;
esac
exit 1
EOF

cat > "$SVC/bin/getent" <<'EOF'
#!/usr/bin/env bash
[[ "$1" == "group" ]] || exit 2
case "$2" in
  render) echo "render:x:303:" ;;
  video)  echo "video:x:986:" ;;
  *) exit 2 ;;
esac
EOF

# Faux curl : /health (et le reste) répond selon un fichier d'état.
cat > "$SVC/bin/curl" <<EOF
#!/usr/bin/env bash
[[ "\$(cat "$SVC/etat/health" 2>/dev/null || echo ok)" == "ok" ]] || exit 7
exit 0
EOF
# Faux hf : journalise dépôt et révision ; pour l'encodeur Heretic, écrit un
# safetensors minimal (en-tête de deux tenseurs) que heretic indexe.
cat > "$SVC/bin/hf" <<EOF
#!/usr/bin/env bash
echo "hf \$*" >> "$SVC/etat/docker.log"
EOF
cat >> "$SVC/bin/hf" <<'EOF'
dir=""; prec=""; for a in "$@"; do [[ "$prec" == --local-dir ]] && dir="$a"; prec="$a"; done
if [[ " $* " == *" text_encoder/model.safetensors "* ]]; then
  mkdir -p "$dir/text_encoder"
  python3 -I - "$dir/text_encoder/model.safetensors" <<'PY'
import json, struct, sys
h = json.dumps({"a.weight": {"dtype": "BF16", "shape": [1], "data_offsets": [0, 2]},
                "b.weight": {"dtype": "BF16", "shape": [1], "data_offsets": [2, 4]},
                "__metadata__": {}}).encode()
open(sys.argv[1], "wb").write(struct.pack("<Q", len(h)) + h + b"\0" * 4)
PY
fi
exit 0
EOF
chmod +x "$SVC/bin/docker" "$SVC/bin/getent" "$SVC/bin/curl" "$SVC/bin/hf"

echo 1 > "$SVC/etat/image"
echo ok > "$SVC/etat/health"
echo true > "$SVC/etat/running"
echo running > "$SVC/etat/status"

# Le générique puis ce runtime seul, comme le fait le point d'entrée.
_run_svc() {  # $1 = appel bash ; $2 = env supplémentaire ; stdin fermé
  env -i HOME="$SVC/home" PATH="$SVC/bin:/usr/bin:/bin" SCRIPT_DIR="$SVC/repo" ${2:-} \
    bash -c "set -euo pipefail
      source '$REPO_DIR/lib/common.sh'
      source '$REPO_DIR/lib/svc.sh'
      RUNTIMES=(gufo); RT=gufo
      source '$RT_DIR/runtime.sh'
      $1" </dev/null 2>&1
}

# (a) Le .env généré et le compose versionné (runtime.sh, docker-compose.yml,
#     toujours derrière llama-swap). Le .env porte les valeurs machine (uid:gid
#     de l'hôte, gid NUMÉRIQUES, modèle préchargé) ; le compose rendu par le
#     vrai docker compose tourne sous l'utilisateur de l'hôte, lance llama-swap
#     et ne laisse aucune variable ; gufo-llama-swap.yaml est cohérent.
GENV="$(_run_svc 'generate_gufo_env qwen3.8-flash-next')"
for attendu in "GUFO_PRECHARGE=qwen3.8-flash-next" "COMPOSE_PROJECT_NAME=gufo" "GUFO_CONTENEUR=gufo-8009" \
               "GUFO_RESTART=unless-stopped" "GUFO_PORT=8009" "GUFO_SESSIONS=2" "GUFO_SESSIONS_FLASHNEXT=3" "GUFO_SESSIONS_DEEPSEEK=1" \
               "GUFO_CACHE=$SVC/home/.local/state/llm-setup/gufo-cache" \
               "GID_RENDER=303" "GID_VIDEO=986" "SVC_UID=$(id -u)" \
               "GUFO_SWAP_CONFIG=$SVC/repo/runtime/gufo/gufo-llama-swap.yaml"; do
  if grep -qxF -- "$attendu" <<<"$GENV"; then
    echo "[OK]   gufo env : $attendu"
  else
    echo "[FAIL] gufo env : ligne absente : $attendu"; rc=1
  fi
done
GENV_BANC="$(_run_svc 'generate_gufo_env qwen3.8-27b' "GUFO_PORT=8090 GUFO_RESTART=no GUFO_SESSIONS=1 GUFO_PROJET=gufo-banc GUFO_SWAP_CONFIG=/x/banc-debug.yaml")"
if grep -qx "GUFO_PORT=8090" <<<"$GENV_BANC" && grep -qx "GUFO_RESTART=no" <<<"$GENV_BANC" \
   && grep -qx "GUFO_SWAP_CONFIG=/x/banc-debug.yaml" <<<"$GENV_BANC" \
   && grep -qx "COMPOSE_PROJECT_NAME=gufo-banc" <<<"$GENV_BANC" && grep -qx "GUFO_PRECHARGE=qwen3.8-27b" <<<"$GENV_BANC"; then
  echo "[OK]   gufo env : réglages du banc (port, redémarrage, projet, préchargé, configuration llama-swap) surchargeables"
else
  echo "[FAIL] gufo env : les surcharges du banc ne passent pas"; rc=1
fi
# L'image de gufo n'est épinglée qu'à UN endroit, IMAGE : le .env
# la porte telle quelle, l'environnement la surcharge (bancs), et aucun autre
# fichier exécuté ne récrit une version en dur (trois endroits à tenir
# ensemble jusqu'au 06/10/2026).
GIMG="$(<"$RT_DIR/IMAGE")"
if [[ "$GIMG" =~ ^[^[:space:]]+:[^[:space:]:]+$ && "$GIMG" != *:latest ]] \
   && grep -qxF -- "GUFO_IMAGE=$GIMG" <<<"$GENV" \
   && grep -qx "GUFO_IMAGE=autre:1" <<<"$(_run_svc 'generate_gufo_env' "GUFO_IMAGE=autre:1")"; then
  echo "[OK]   gufo env : image = la ligne de IMAGE ($GIMG), surchargeable"
else
  echo "[FAIL] gufo env : image épinglée ('$GIMG') absente du .env ou non surchargeable"; rc=1
fi
# v0…, latest et edge compris : une version écrite autrement passait.
if en_dur="$(grep -rnE 'gufo-runtime:(v?[0-9]|latest|edge)' "$REPO_DIR/lib" "$REPO_DIR/tools" "$REPO_DIR/setup-llm.sh" \
               "$RT_DIR" --include='*.sh' --include='*.yml' --include='*.yaml' \
               --include='Dockerfile*' --include='*.py')"; then
  echo "[FAIL] gufo : version d'image écrite en dur hors de IMAGE :"; echo "$en_dur"; rc=1
else
  echo "[OK]   gufo : aucune version d'image en dur hors de IMAGE"
fi
# Noms acceptés par --start : courts et complets, tout le reste refusé.
if [[ "$(_run_svc '_gufo_nom 27b; _gufo_nom qwen4-35b-a3b')" == $'qwen3.8-27b\nqwen4-35b-a3b' ]] \
   && ! _run_svc '_gufo_nom routeur' >/dev/null && ! _run_svc '_gufo_nom ""' >/dev/null; then
  echo "[OK]   gufo : noms de modèle courts et complets reconnus, inconnus refusés"
else
  echo "[FAIL] gufo : résolution des noms de modèle"; rc=1
fi
if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
  GD="$SVC/gufo-data"; mkdir -p "$GD"
  sed "s|^GUFO_CACHE=.*|GUFO_CACHE=$GD/cache|" <<<"$GENV" > "$GD/.env"
  if out="$(docker compose --project-directory "$GD" --env-file "$GD/.env" -f "$SVC/repo/runtime/gufo/docker-compose.yml" config 2>&1)"; then
    if grep -qF "user: $(id -u):$(id -g)" <<<"$out" && grep -qF "container_name: gufo-8009" <<<"$out" \
       && grep -qF "/usr/local/bin/llama-swap" <<<"$out" && grep -qF "GUFO_PRECHARGE: qwen3.8-flash-next" <<<"$out" \
       && grep -qF "gufo-llama-swap.yaml" <<<"$out" && grep -qF "GUFO_CACHE: $GD/cache" <<<"$out" \
       && grep -qF "target: /etc/llama-swap/config.yaml" <<<"$out" \
       && grep -qx "      - ALL" <<<"$out" && grep -qF "no-new-privileges:true" <<<"$out" \
       && grep -qF "stop_grace_period: 3m0s" <<<"$out" && grep -qF 'max-size: 50m' <<<"$out" \
       && ! grep -q '\${' <<<"$out"; then
      echo "[OK]   gufo compose : llama-swap, utilisateur de l'hôte, préchargé, sans capability ni élévation, arrêt en 180 s, journaux tournants, aucune variable non résolue"
    else
      echo "[FAIL] gufo compose : rendu inattendu"; rc=1
    fi
  else
    echo "[FAIL] gufo compose : refusé par docker compose : $out"; rc=1
  fi
else
  echo "[SKIP] gufo compose : docker compose absent"
fi
# gufo-llama-swap.yaml : chaque modèle porte le même nom que son
# --served-model-name (sinon gufo répond 404), ne retire plus stop ni
# stop_sequences (gérés par gufo depuis #260), pose ses --sessions (GUFO_SESSIONS, Flash-Next
# GUFO_SESSIONS_FLASHNEXT, DeepSeek GUFO_SESSIONS_DEEPSEEK), annonce le --context de sa ligne de commande (capabilities.context, lu
# par le proxy), ses niveaux de réflexion (metadata.reasoning_efforts, parmi ceux du
# proxy) ; groupe exclusif ; chaque
# nom court de runtime.sh existe ; llama-swap épinglé par somme.
LSY="$(cat "$RT_DIR/gufo-llama-swap.yaml")"
# Section models: seule (coupée à routing:), et bloc d'un modèle sans ses
# lignes de commentaire : le dernier bloc englobait routing: et hooks:, et
# chaque bloc les commentaires placés au-dessus du modèle suivant (un
# « stripParams » ou un « --sessions » cité en commentaire faisait échouer le
# précédent).
LSY_MODELES="$(awk '/^models:/{f=1;next} /^routing:/{f=0} f' <<<"$LSY")"
bloc_de() { awk -v m="  \"$1\":" '$0==m{f=1;next} f&&/^  "/{f=0} f&&!/^[[:space:]]*#/' <<<"$LSY_MODELES"; }
GUFO_LLM="$(_run_svc 'printf "%s\n" "${GUFO_MODELES[@]}"' | sort -u)"
[[ $(wc -l <<<"$GUFO_LLM") -ge 6 ]] || { echo "[FAIL] gufo : GUFO_MODELES illisible : $GUFO_LLM"; rc=1; }
for m in $GUFO_LLM; do
  bloc="$(bloc_de "$m")"
  LSY_CTX="$(grep -oE -- '--context [0-9]+' <<<"$bloc" | head -1 | cut -d' ' -f2)"
  LSY_SES='${env.GUFO_SESSIONS}'; [[ $m == qwen3.8-flash-next ]] && LSY_SES='${env.GUFO_SESSIONS_FLASHNEXT}'
  [[ $m == deepseek-v4.1-flash ]] && LSY_SES='${env.GUFO_SESSIONS_DEEPSEEK}'
  if grep -qE -- "--served-model-name $m( |\$)" <<<"$bloc" && ! grep -q 'stripParams' <<<"$bloc" \
     && [[ -n "$LSY_CTX" ]] && grep -qE "^      context: $LSY_CTX$" <<<"$bloc" \
     && [[ $(grep -oF -- "--sessions $LSY_SES" <<<"$bloc" | wc -l) -eq 1 ]] && [[ $(grep -c -- '--sessions' <<<"$bloc") -eq 1 ]] \
     && grep -qE '^      reasoning_efforts: \[(none|minimal|low|medium|high|xhigh|max)(, (none|minimal|low|medium|high|xhigh|max))*\]$' <<<"$bloc"; then
    echo "[OK]   llama-swap : $m nommé comme gufo le sert, stop transmis, contexte annoncé ($LSY_CTX), sessions ($LSY_SES), niveaux de réflexion"
  else
    echo "[FAIL] llama-swap : bloc $m incohérent dans gufo-llama-swap.yaml"; rc=1
  fi
done
# Tous les modèles (LLM, voix, transcription, image, musique, décision) :
# nom = --served-model-name, chacun dans un groupe (sinon llama-swap le laisse
# coexister avec tout), --context annoncé quand il est posé, .gguf sous le parc
# (MODELS_BASE, dont MODELS_BASE/gufo), et un modèle de décision annoncé comme
# tel (sinon le proxy le propose au chat).
avant=$rc
for m in $(grep -oE '^  "[^"]+":' <<<"$LSY_MODELES" | tr -d ' ":'); do
  bloc="$(bloc_de "$m")"
  grep -qE -- "--served-model-name $m( |\$)" <<<"$bloc" \
    || { echo "[FAIL] llama-swap : $m servi sous un autre nom"; rc=1; }
  grep -qE "^            - \"$m\"$" <<<"$LSY" \
    || { echo "[FAIL] llama-swap : $m dans aucun groupe"; rc=1; }
  if grep -q -- '--context' <<<"$bloc"; then
    ctx="$(grep -oE -- '--context [^ ]+' <<<"$bloc" | cut -d' ' -f2)"
    if [[ ! "$ctx" =~ ^[0-9]+$ ]] || ! grep -qxF "      context: $ctx" <<<"$bloc"; then
      echo "[FAIL] llama-swap : $m, --context '$ctx' invalide ou non annoncé dans capabilities"; rc=1
    fi
  fi
  if [[ -n "$(grep -oE '[^ ]+\.gguf' <<<"$bloc" | grep -vE '^\$\{env\.MODELS_BASE\}/')" ]]; then
    echo "[FAIL] llama-swap : $m, fichier .gguf hors du parc"; rc=1
  fi
  if grep -q 'gufo serve decision' <<<"$bloc" && ! grep -qxF '      out: [decisions]' <<<"$bloc"; then
    echo "[FAIL] llama-swap : $m, modèle de décision sans out: [decisions]"; rc=1
  fi
done
[[ $rc -eq $avant ]] && echo "[OK]   llama-swap : $(grep -cE '^  "[^"]+":' <<<"$LSY_MODELES") modèles, chacun nommé comme gufo le sert, rangé dans un groupe, contexte et décision annoncés, fichiers sous le parc"
# Groupes : les gros (chaque LLM de GUFO_MODELES, les deux Qwen-Image, YuE2 et Clef-2)
# exclusifs, un à la fois ; la voix et la transcription persistantes, jamais
# déchargées par un gros modèle. Un LLM rangé par erreur dans « voix » y
# cohabiterait avec un autre gros modèle.
grp() { awk -v g="        $1:" '$0==g{f=1;next} f&&/^        [a-z]/{f=0} f' <<<"$LSY"; }
GROS_OK=1
for m in $GUFO_LLM Qwen-Image-2.1-heretic Qwen-Image-2.1-Turbo-heretic yue2-3b clef-2; do
  grep -qE "^            - \"$m\"$" <<<"$(grp gros)" \
    || { echo "[FAIL] llama-swap : $m hors du groupe gros"; GROS_OK=0; }
done
if ((GROS_OK)) && grep -q 'exclusive: true' <<<"$(grp gros)" && grep -q 'swap: true' <<<"$(grp gros)" \
   && grep -q 'persistent: true' <<<"$(grp voix)" && grep -q 'exclusive: false' <<<"$(grp voix)" \
   && grep -q 'persistent: true' <<<"$(grp transcription)"; then
  echo "[OK]   llama-swap : gros exclusifs (chaque LLM, les deux Qwen-Image, YuE2, Clef-2), voix et transcription persistantes"
else
  echo "[FAIL] llama-swap : groupes gros / voix / transcription mal réglés"; rc=1
fi
# Chaque dossier --cache-disk du yaml est créé par avant_demarrage (sinon
# docker le créerait en root sous le montage, ou gufo refuserait d'écrire).
GC="$SVC/cache-test"
_run_svc 'rt_gufo_avant_demarrage' "GUFO_CACHE=$GC GUFO_DATA=$SVC/data-test" >/dev/null
avant=$rc
for d in $(grep -oE -- '--cache-disk \$\{env\.GUFO_CACHE\}/[^ ]+' <<<"$LSY" | sed 's|.*}/||' | sort -u); do
  [[ -d "$GC/$d" ]] || { echo "[FAIL] gufo : dossier de cache $d du yaml non créé par avant_demarrage"; rc=1; }
done
[[ $rc -eq $avant ]] && echo "[OK]   gufo : chaque dossier --cache-disk du yaml est créé avant le démarrage"
# Les bancs n'écrivent jamais le fichier versionné : ils posent une copie
# (GUFO_SWAP_CONFIG) ; une interruption le laissait modifié avant le 02/12/2026.
if ecrit="$(grep -nE 'sed -i|>+ *"\$YAML"|cp [^#]*"\$YAML" *$' "$RT_DIR"/bench/*.sh "$RT_DIR"/bench/enquetes/*.sh)"; then
  echo "[FAIL] bancs : écriture possible du yaml versionné :"; echo "$ecrit"; rc=1
else
  echo "[OK]   bancs : le yaml versionné n'est jamais modifié (copie par GUFO_SWAP_CONFIG)"
fi
# journal.py : bilan d'un journal synthétique (fixtures/journal.log) aux
# valeurs calculées à la main (fixtures/journal.attendu) : sources du cache,
# ratés, part reprise, temps de prefill et de décode, premier token,
# acceptance, points de reprise des deux formats (disk_cache et
# component-cache-v1, refus capture_refused compris). Les chiffres de
# docs/GUFO.md en sortent : une régression du parsing les fausserait sans
# bruit. Sortie changée volontairement : mettre la référence à jour.
if diff <(python3 -I "$RT_DIR/bench/journal.py" "$RT_DIR/tests/fixtures/journal.log" | tail -n +2) \
        "$RT_DIR/tests/fixtures/journal.attendu" >/dev/null; then
  echo "[OK]   journal.py : bilan du journal synthétique conforme à la référence"
else
  echo "[FAIL] journal.py : bilan différent de tests/fixtures/journal.attendu"; rc=1
fi
# Second journal (fixtures/journal-etranger.*) : un client étranger
# (queue_depth 2, deux modèles nommés), un statut 500, une réponse d'un token
# à decode_tps=0 (le débit reste 100 tokens / 2 s = 50,0 t/s), un
# event=published en fin de ligne (compté). Puis un journal dont aucune
# requête n'a de prompt : bilan sans division par zéro.
if diff <(python3 -I "$RT_DIR/bench/journal.py" "$RT_DIR/tests/fixtures/journal-etranger.log" | tail -n +2) \
        "$RT_DIR/tests/fixtures/journal-etranger.attendu" >/dev/null; then
  echo "[OK]   journal.py : client étranger signalé, débit et événements justes"
else
  echo "[FAIL] journal.py : bilan différent de tests/fixtures/journal-etranger.attendu"; rc=1
fi
grep 'status=500' "$RT_DIR/tests/fixtures/journal-etranger.log" >"$TMP/vide.log"
if python3 -I "$RT_DIR/bench/journal.py" "$TMP/vide.log" | grep -q 'prompt repris 0.0 %'; then
  echo "[OK]   journal.py : journal sans prompt, pas de division par zéro"
else
  echo "[FAIL] journal.py : journal sans prompt mal traité"; rc=1
fi
# divergence.py : deux collectes synthétiques (fixtures/divergence-*.jsonl),
# référence calculée à la main (fixtures/divergence.attendu). Prompt 1
# identique, avec deux candidats sans texte (octets vides, 0,25 chacun)
# réunis par agreger à 0,5 comme le seul du candidat : KL nulle (sans la
# réunion, KL non nulle, l'erreur du 06/11/2026). Prompt 2 divergent en
# position 2 : KL 0,130812 puis 0,081093 (point de divergence compris),
# écart top-1/top-2 ln(0,6/0,4) = 0,405. Prompt 3 identique, top 20 qui ne
# couvre que la moitié de la masse (0,4 + 0,1 contre 0,8 + 0,1) : KL
# renormalisée 0,033269 (l'ancien calcul, non renormalisé, donnait -0,277).
# Moyenne 0,04903 sur 5 positions, préfixe moyen 1,3. Puis les refus :
# candidat aux prompts en plus, compare sans candidat, --tsv sans valeur.
if diff <(python3 -I "$RT_DIR/bench/enquetes/divergence.py" compare "$RT_DIR/tests/fixtures/divergence-ref.jsonl" \
            "$RT_DIR/tests/fixtures/divergence-cand.jsonl" | tail -n +2) \
        "$RT_DIR/tests/fixtures/divergence.attendu" >/dev/null; then
  echo "[OK]   divergence.py : KL, préfixe, écart et réunion des octets conformes à la référence"
else
  echo "[FAIL] divergence.py : sortie différente de tests/fixtures/divergence.attendu"; rc=1
fi
# Chaque refus doit venir de SON garde-fou (message attendu, code non nul,
# aucune trace Python) : un IndexError ou le texte d'usage sortaient aussi en
# erreur, et le test passait sur l'ancien code.
head -1 "$RT_DIR/tests/fixtures/divergence-ref.jsonl" >"$TMP/div-court.jsonl"
refus() {  # refus <motif attendu> <arguments de divergence.py...>
  local motif="$1" sortie; shift
  if sortie="$(python3 -I "$RT_DIR/bench/enquetes/divergence.py" "$@" 2>&1)"; then return 1; fi
  grep -q -- "$motif" <<<"$sortie" && ! grep -q Traceback <<<"$sortie"
}
DREF="$RT_DIR/tests/fixtures/divergence-ref.jsonl"; DCAND="$RT_DIR/tests/fixtures/divergence-cand.jsonl"
if refus "absents de la référence" compare "$TMP/div-court.jsonl" "$DCAND" \
   && refus "au moins un candidat" compare "$DREF" --image x \
   && refus "--tsv sans valeur" compare "$DREF" "$DCAND" --tsv \
   && refus "--image sans valeur" compare "$DREF" "$DCAND" --image --tsv f; then
  echo "[OK]   divergence.py : prompts en plus, absence de candidat et option sans valeur refusés par leur garde-fou"
else
  echo "[FAIL] divergence.py : un usage invalide passe sans erreur"; rc=1
fi
if grep -qE '^ADD --checksum=sha256:[0-9a-f]{64}' "$RT_DIR/Dockerfile.routeur"; then
  echo "[OK]   llama-swap : binaire vérifié par SHA-256"
else
  echo "[FAIL] llama-swap : binaire non épinglé par somme dans Dockerfile.routeur"; rc=1
fi

# (b) Le pilotage GÉNÉRIQUE (lib/svc.sh) appliqué à ce runtime. Seul ce que
#     gufo y ajoute par ses fonctions de contrat est testé ici : le modèle
#     préchargé de --start, que --restart sans argument garde (celui du .env
#     en place, et non le défaut) ; une image absente ou un modèle inconnu qui
#     arrêtent tout avant qu'un .env soit écrit ; les valeurs du banc, à part.
#     L'ordre du démarrage, « jamais compose restart », l'échec rapide sur un
#     conteneur sorti et la forme de l'étiquette sont prouvés pour tout
#     runtime par le test du contrat (tests/sh-unit.sh à la racine).
GENVF="$SVC/home/llm/gufo-test/.env"
: > "$SVC/etat/docker.log"
if out="$(_run_svc 'cmd_start 27b')" && grep -qx "GUFO_PRECHARGE=qwen3.8-27b" "$GENVF"; then
  echo "[OK]   --start : .env écrit dans GUFO_DATA, modèle préchargé posé"
else
  echo "[FAIL] --start 27b : $out"; rc=1
fi
: > "$SVC/etat/docker.log"
if _run_svc 'cmd_restart' >/dev/null && grep -qx "GUFO_PRECHARGE=qwen3.8-27b" "$GENVF"; then
  echo "[OK]   --restart : modèle préchargé du .env gardé (et non le défaut)"
else
  echo "[FAIL] --restart : modèle préchargé perdu"; rc=1
fi
if _run_svc 'cmd_restart flashnext' >/dev/null && grep -qx "GUFO_PRECHARGE=qwen3.8-flash-next" "$GENVF"; then
  echo "[OK]   --restart <modèle> : l'argument prime sur le .env"
else
  echo "[FAIL] --restart flashnext : modèle préchargé non changé"; rc=1
fi
if out="$(_run_svc 'cmd_start routeur')"; then
  echo "[FAIL] --start devrait refuser un modèle inconnu"; rc=1
elif grep -q "Modèle gufo inconnu" <<<"$out" && grep -qx "GUFO_PRECHARGE=qwen3.8-flash-next" "$GENVF"; then
  echo "[OK]   --start : modèle inconnu refusé, .env en place intact"
else
  echo "[FAIL] --start routeur : $out"; rc=1
fi
# Image absente, dans un GUFO_DATA neuf : rien ne doit y être écrit.
echo 0 > "$SVC/etat/image"
if out="$(_run_svc 'cmd_start' "GUFO_DATA=$SVC/neuf")"; then
  echo "[FAIL] --start devrait refuser sans image"; rc=1
elif grep -q -- "--setup image" <<<"$out" && [[ ! -e "$SVC/neuf" ]]; then
  echo "[OK]   --start : image absente refusée avant toute écriture (renvoie à --setup image)"
else
  echo "[FAIL] --start sans image : $out"; rc=1
fi
echo 1 > "$SVC/etat/image"
# Valeurs du banc : projet, conteneur et .env à part, sur le même pilotage.
: > "$SVC/etat/docker.log"
if _run_svc 'cmd_start 27b' "GUFO_PROJET=gufo-banc GUFO_CONTENEUR=gufo-banc GUFO_RESTART=no GUFO_SESSIONS=1 GUFO_ENV_FILE=$SVC/home/llm/gufo-test/banc.env" >/dev/null \
   && grep -qx "GUFO_CONTENEUR=gufo-banc" "$SVC/home/llm/gufo-test/banc.env" \
   && grep -qx "GUFO_PRECHARGE=qwen3.8-flash-next" "$GENVF" \
   && grep -q -- "--env-file $SVC/home/llm/gufo-test/banc.env" "$SVC/etat/docker.log"; then
  echo "[OK]   banc : banc.env à part, .env d'usage réel intact, compose lancé sur banc.env"
else
  echo "[FAIL] banc : les valeurs du banc débordent sur l'usage réel"; cat "$SVC/etat/docker.log"; rc=1
fi

# (c) Téléchargements : gufo-llama-swap.yaml ne charge rien hors de
#     MODELS_BASE/gufo (les poids partagés avec le runtime
#     llama-cpp-rocm-strix y sont liés en dur, voir download.sh), sans quoi
#     le runtime ne serait pas autonome : une machine sans l'autre runtime
#     n'aurait aucun moyen de les obtenir. Et chaque modèle chargé sous
#     MODELS_BASE/gufo/models/<id> (« gufo model install », depuis le
#     17/11/2026) est installé par une ligne gufo_model <id> de download.sh.
#     (Jusqu'au 17/11/2026 : chaque poids partagé chargé hors de
#     MODELS_BASE/gufo avait sa ligne du_parc, au même chemin.)
DLS="$(cat "$RT_DIR/download.sh")"
avant=$rc
while IFS= read -r chemin; do
  echo "[FAIL] gufo-llama-swap.yaml : $chemin chargé hors de MODELS_BASE/gufo"; rc=1
done < <(grep -oE '\$\{env\.MODELS_BASE\}/[^ ]+' <<<"$LSY" | sed 's|^\${env\.MODELS_BASE}/||' | grep -v '^gufo/')
n=0
while IFS= read -r id; do
  n=$((n + 1))
  grep -qE "^[[:space:]]+gufo_model $id( |$)" <<<"$DLS" \
    || { echo "[FAIL] download.sh : le modèle gufo $id (chargé par llama-swap) n'est installé par aucune cible"; rc=1; }
done < <(grep -oE '\$\{env\.MODELS_BASE\}/gufo/models/[^/ ]+' <<<"$LSY" | sed 's|.*/||' | sort -u)
while IFS= read -r lora; do
  grep -qE "^[[:space:]]+hf download [^ ]+ $lora( |$)" <<<"$DLS" \
    || { echo "[FAIL] download.sh : la LoRA $lora (chargée par llama-swap) n'est téléchargée par aucune cible"; rc=1; }
done < <(grep -oE -- '--lora [^ ]+' <<<"$LSY" | sed 's|.*/||' | sort -u)
((n > 0)) || { echo "[FAIL] gufo-llama-swap.yaml : aucun modèle sous MODELS_BASE/gufo/models"; rc=1; }
[[ $rc -eq $avant ]] && echo "[OK]   download.sh : rien chargé hors de MODELS_BASE/gufo, et les $n modèles gufo chargés par llama-swap ont tous leur ligne gufo_model (LoRA : hf download)"
if out="$(MODELS_BASE="$SVC/home/models" bash "$RT_DIR/download.sh" inconnu 2>&1 </dev/null)"; then
  echo "[FAIL] download.sh : cible inconnue acceptée"; rc=1
elif grep -q "download.sh 27b" <<<"$out"; then
  echo "[OK]   download.sh : cible inconnue refusée, usage affiché (27b compris)"
else
  echo "[FAIL] download.sh : usage sans la cible 27b : $out"; rc=1
fi

# (d) Cohérences entre fichiers. Chaque ${env.VAR} du yaml est passé au
#     conteneur par l'environment du compose (llama-swap ne lit que son
#     environnement : une variable oubliée devient une chaîne vide dans la
#     ligne de commande), et chaque variable de cet environment est dans le
#     .env généré. Chaque nom court de GUFO_MODELES désigne le même modèle
#     dans les bancs (bench/common.sh, sourcé par run.sh et agentic.sh).
CENV="$(awk '/^    environment:/{f=1;next} f&&!/^      [A-Z]/{f=0} f' "$RT_DIR/docker-compose.yml")"
avant=$rc
for v in $(grep -v '^[[:space:]]*#' <<<"$LSY" | grep -oE '\$\{env\.[A-Z_]+\}' | sed 's/^\${env\.//; s/}$//' | sort -u); do
  grep -qE "^      $v: \\\$\{$v:\?\}$" <<<"$CENV" \
    || { echo "[FAIL] cohérence : \${env.$v} du yaml absent de l'environment du compose"; rc=1; }
done
for v in $(sed -n 's/^      \([A-Z_]*\):.*/\1/p' <<<"$CENV"); do
  grep -qE "^$v=." <<<"$GENV" || { echo "[FAIL] cohérence : $v de l'environment du compose absent du .env"; rc=1; }
done
[[ $rc -eq $avant ]] && echo "[OK]   cohérence : chaque \${env.VAR} du yaml passé par le compose, et présent dans le .env"
avant=$rc
COURTS="$(_run_svc 'for k in "${!GUFO_MODELES[@]}"; do echo "$k ${GUFO_MODELES[$k]}"; done' | sort)"
while read -r k m; do
  [[ "$(DEPOT="$REPO_DIR" bash -c 'source "$DEPOT/runtime/gufo/bench/common.sh"; modele_gufo "$1"' _ "$k" 2>/dev/null)" == "$m" ]] \
    || { echo "[FAIL] cohérence : bench/common.sh ne donne pas $m pour le cas $k"; rc=1; }
done <<<"$COURTS"
for banc in run.sh agentic.sh remesure.sh; do
  grep -q 'bench/common.sh\|BENCH/common.sh' "$RT_DIR/bench/$banc" \
    || { echo "[FAIL] cohérence : bench/$banc ne source pas bench/common.sh"; rc=1; }
done
[[ $rc -eq $avant ]] && echo "[OK]   cohérence : les $(wc -l <<<"$COURTS") noms courts de GUFO_MODELES résolus par bench/common.sh (sourcé par run.sh, agentic.sh, remesure.sh)"

# (e) Téléchargements, avec faux docker et faux hf : ordre de « all », image
#     tirée = la ligne de IMAGE, chaque hf download à révision épinglée,
#     encodeur Heretic monté sur le pipeline installé (index des tenseurs
#     écrit), et Heretic refusé tant que son pipeline manque.
DLP="$SVC/dl"; mkdir -p "$DLP"
# Machine déjà peuplée par l'autre runtime : les fichiers partagés sont au
# parc, vers_parc n'a rien à lier (gufo_model les reprend par liens en dur).
mkdir -p "$DLP/qwen3.8-27b" "$DLP/qwen3.8-flash-next/MTP"
echo a > "$DLP/qwen3.8-27b/Qwen3.8-27B-UD-Q4_K_XL.gguf"
echo b > "$DLP/qwen3.8-flash-next/MTP/mtp-Qwen3.8-Flash-Next-shared-Q8_0.gguf"
echo c > "$DLP/qwen3.8-flash-next/mmproj-BF16.gguf"
: > "$SVC/etat/docker.log"
if out="$(env -i HOME="$SVC/home" PATH="$SVC/bin:/usr/bin:/bin" MODELS_BASE="$DLP" bash "$RT_DIR/download.sh" qwen-image-heretic 2>&1 </dev/null)"; then
  echo "[FAIL] download.sh : Heretic accepté sans son pipeline"; rc=1
elif grep -q "download.sh qwen-image d'abord" <<<"$out"; then
  echo "[OK]   download.sh : Heretic refusé tant que le pipeline qwen-image manque"
else
  echo "[FAIL] download.sh qwen-image-heretic sans pipeline : $out"; rc=1
fi
: > "$SVC/etat/docker.log"
if out="$(env -i HOME="$SVC/home" PATH="$SVC/bin:/usr/bin:/bin" MODELS_BASE="$DLP" bash "$RT_DIR/download.sh" all 2>&1 </dev/null)"; then
  ordre="$(sed -nE 's/^pull .*/image/p; s/^run .* model install (.*)/\1/p; s/^hf download ([^ ]+).*/\1/p' "$SVC/etat/docker.log" | tr '\n' ' ')"
  attendu="image qwen27-q4 harness-hub/Qwen3.8-27B-think-pi-adapted-GGUF flash-next-q4 --component dflash --component mtp inkling-2-mini qwen4-35b-a3b-q4 wolfiesch/Qwen4-35B-A3B-omp-v3-lora qwen4-35b-a3b-q8 nemochonk-nano-95b-a7b-q4 donghanasd/NemoChonk-Nano-95B-A7B-pi-adapted deepseek41 Qwen/Qwen3-TTS-12Hz-1.7B-CustomVoice Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign Qwen/Qwen3-TTS-12Hz-1.7B-Base qwen3-asr qwen-image-2.1 catplusplus/Qwen21_Text_Encoder_Heretic qwen-image-2.1-turbo catplusplus/Qwen21_Text_Encoder_Heretic yue2-3b clef-2-q4 "
  if [[ "$ordre" == "$attendu" ]] && grep -qx "pull $(<"$RT_DIR/IMAGE")" "$SVC/etat/docker.log" \
     && ! grep '^hf download' "$SVC/etat/docker.log" | grep -qvE -- '--revision [0-9a-f]{40}' \
     && grep -q '"a.weight"' "$DLP/gufo/Qwen-Image-2.1-heretic/text_encoder/model.safetensors.index.json" \
     && [[ -L "$DLP/gufo/Qwen-Image-2.1-Turbo-heretic/model_index.json" ]]; then
    echo "[OK]   download.sh all : ordre (image, LLM, voix, transcription, Qwen-Image puis chaque Heretic après son pipeline, YuE2, Clef-2), image de IMAGE, révisions HF épinglées, encodeur indexé"
  else
    echo "[FAIL] download.sh all : ordre « $ordre »"; rc=1
  fi
else
  echo "[FAIL] download.sh all en échec : $out"; rc=1
fi

# (f) Sous-commandes du runtime. --requetes : refusée si gufo ne tourne pas,
#     sinon les seules lignes event=completed du journal. --routeur-build :
#     .env régénéré puis docker compose build, rien lancé.
echo false > "$SVC/etat/running"
if out="$(_run_svc 'rt_gufo_commande --requetes')"; then
  echo "[FAIL] --requetes : acceptée alors que gufo ne tourne pas"; rc=1
elif grep -q "gufo ne tourne pas" <<<"$out"; then
  echo "[OK]   --requetes : refusée quand gufo ne tourne pas"
else
  echo "[FAIL] --requetes sans gufo : $out"; rc=1
fi
echo true > "$SVC/etat/running"
printf '%s\n' "[INFO] [http] request=r1 event=started path=/v1/chat/completions" \
  "[INFO] [http] request=r1 event=completed path=/v1/chat/completions status=200" >"$SVC/etat/logs"
out="$(_run_svc 'rt_gufo_commande --requetes')" || true
if [[ "$out" == *"event=completed"* && "$out" != *"event=started"* ]]; then
  echo "[OK]   --requetes : seules les lignes event=completed"
else
  echo "[FAIL] --requetes : $out"; rc=1
fi
: > "$SVC/etat/docker.log"
if _run_svc 'rt_gufo_commande --routeur-build 27b' "GUFO_ENV_FILE=$SVC/rb.env" >/dev/null \
   && grep -qx "GUFO_PRECHARGE=qwen3.8-27b" "$SVC/rb.env" \
   && grep -qE -- "--env-file $SVC/rb.env .* build$" "$SVC/etat/docker.log" && ! grep -qE ' up ' "$SVC/etat/docker.log"; then
  echo "[OK]   --routeur-build : .env généré puis docker compose build seul, rien lancé"
else
  echo "[FAIL] --routeur-build : $(cat "$SVC/etat/docker.log")"; rc=1
fi

[[ "$rc" -eq 0 ]] && echo "── sh-unit gufo : .env, compose llama-swap rendu par docker compose config, configuration llama-swap cohérente (LLM, voix, transcription, image, groupes), image épinglée à un seul endroit, noms de modèle, pilotage (modèle préchargé gardé, image absente et modèle inconnu refusés, valeurs du banc à part) et téléchargements (rien hors de MODELS_BASE/gufo, modèles gufo installés) conformes. ──"
exit "$rc"
