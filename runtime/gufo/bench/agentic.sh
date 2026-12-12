#!/usr/bin/env bash
# Boucle agentique réelle (scénarios pi de bench-agentic/, même image, même
# scenarios.sh) jouée contre gufo ou contre le service, sans rien écrire dans
# logs/bench-agentic.log. Sorties pi et journal gufo dans
# GUFO_DATA/resultats/agentic/.
#
# Usage :
#   runtime/gufo/bench/agentic.sh gufo  <cas>...   gufo sur :8009 ; le runtime qui
#                                                  servait est arrêté, et relancé
#                                                  à la sortie (trap)
#   runtime/gufo/bench/agentic.sh llama <cas>...   la section équivalente du runtime
#                                                  llama-cpp-rocm-strix, lancé s'il
#                                                  ne tourne pas
#   PASSES=N …                                     nombre de passes (défaut 3)
#   PI_SESSIONS=1 …                                garde les sessions pi (JSONL,
#                                                  appels d'outils compris) dans
#                                                  <label>.sessions/ à côté du .out
#   PI_CONSIGNE=texte …                            texte ajouté au prompt système
#                                                  de pi (scenarios.sh), par
#                                                  exemple "$(cat prompts/pi-consigne-edit.txt)" ;
#                                                  image pi à reconstruire si
#                                                  scenarios.sh a changé
#   PI_THINKING=low …                              pi lancé avec --thinking low
#                                                  (ou minimal, medium…) : le
#                                                  raisonnement vient du client,
#                                                  le yaml de gufo reste en
#                                                  --think off
#   PI_GARDE=secondes …                            garde-temps par scénario de
#                                                  scenarios.sh (défaut 300 :
#                                                  au-delà, FAIL et suite)
#   DEBUG=1 …                                      gufo en journal debug : -v ajouté
#                                                  à la macro gufo d'une COPIE de
#                                                  la configuration llama-swap
#                                                  (GUFO_DATA/banc-debug.yaml,
#                                                  GUFO_SWAP_CONFIG) ; le fichier
#                                                  versionné n'est jamais touché.
#                                                  Part de GUFO_SWAP_CONFIG s'il est
#                                                  posé (remesure.sh SANS_CACHE=1)
#   CACHE_CHAUD=1 …                                garde le cache disque du banc
#                                                  tel que la série précédente l'a
#                                                  laissé (table-ngram.sh, série
#                                                  « chaud ») ; sinon il est vidé
#                                                  avant chaque cas
#
# Cas gufo : 27b, flashnext, inkling, qwen4, qwen4q8, deepseek (modèles de runtime/gufo/gufo-llama-swap.yaml,
# gufo lancé derrière llama-swap, le modèle du cas préchargé)
# Cas llama : 27b, flashnext, flashnext-large-ub, deepseek
#
# Cache disque : celui du banc (GUFO_DATA/cache-banc), vidé avant chaque cas
# depuis le 02/12/2026 : chaque série part froide, donc comparable d'une
# remesure à l'autre. Avant, le banc partait du cache de l'usage réel, tel
# que l'usage l'avait laissé (préfixes de pi déjà là ou non) : les séries
# antérieures n'ont pas ce départ maîtrisé.
# Réglage gufo de ce banc : celui du compose (cache disque ; staging relevé
# de la seconde série du 24/09/2026 à la 0.30.0, qui l'ignore), 1 session (SESSIONS=N pour changer), port
# 8009 (celui du service, exclusifs), sans redémarrage automatique. Le
# runtime d'usage réel (gufo ou llama-server) est arrêté au départ et relancé
# à la fin s'il tournait.
# Sans cache disque, gufo ne reprend pas le préfixe commun des nouvelles
# conversations et perd son avance (docs/GUFO.md). Le /metrics de gufo n'a pas
# les compteurs de cache ni de secondes : pour gufo, les colonnes prompt, cache,
# prefill et décode de pi sont incomplètes, les vraies valeurs sont dans son
# journal (event=completed, une ligne par requête).
set -euo pipefail
DEPOT="$(realpath "$(dirname "$(realpath "$0")")/../../..")"
GUFO_DATA="${GUFO_DATA:-$HOME/llm/gufo-test}"
PORT=8009
# gufo du banc : compose de runtime/gufo/, lancé par le point d'entrée
# (LLM_RUNTIME=gufo ./setup-llm.sh --start <cas>) sur le même port que l'usage
# réel (ils sont exclusifs), sans redémarrage automatique, avec projet,
# conteneur et .env séparés de ceux de l'usage réel.
export GUFO_DATA GUFO_PORT=$PORT GUFO_RESTART=no GUFO_SESSIONS="${SESSIONS:-1}" \
  GUFO_SESSIONS_FLASHNEXT="${SESSIONS:-1}" GUFO_SESSIONS_DEEPSEEK="${SESSIONS:-1}" \
  GUFO_PROJET=gufo-banc GUFO_CONTENEUR=gufo-banc GUFO_ENV_FILE="$GUFO_DATA/banc.env"
# Cache disque propre au banc (02/12/2026) : le banc écrivait dans celui de
# l'usage réel (run.sh y laissait ses prompts aléatoires juste avant la
# boucle agentique) et en partait dans l'état où l'usage l'avait laissé.
CACHE_BANC="$GUFO_DATA/cache-banc"
export GUFO_CACHE="$CACHE_BANC"
PASSES="${PASSES:-3}"
RES="$GUFO_DATA/resultats/agentic"
mkdir -p "$RES"
ECHECS=()
STOPPE=0
RELANCE=0
RELANCE_GUFO=0
LLAMA_LANCE=0

# Trois façons d'appeler le point d'entrée :
#   banc   le runtime gufo, avec les valeurs du banc exportées plus haut
#          (projet, conteneur et .env à part) ;
#   reel   le runtime ACTIF de la machine (runtime.conf), tel qu'il sert en
#          usage réel : sans LLM_RUNTIME et sans aucune valeur du banc, qui
#          sinon repartirait avec lui s'il s'agit de gufo ;
#   llama  le runtime llama-cpp-rocm-strix, pour les cas « llama ».
# GUFO_IMAGE et GUFO_PRECHARGE aussi : un banc lancé sur une image de test
# (GUFO_IMAGE=…) relançait sinon le service d'usage réel sur elle, .env compris.
SANS_BANC=(env -u LLM_RUNTIME -u GUFO_PORT -u GUFO_RESTART -u GUFO_SESSIONS -u GUFO_SESSIONS_FLASHNEXT -u GUFO_SESSIONS_DEEPSEEK
           -u GUFO_PROJET -u GUFO_CONTENEUR -u GUFO_ENV_FILE -u GUFO_SWAP_CONFIG
           -u GUFO_IMAGE -u GUFO_PRECHARGE -u GUFO_CACHE)
banc()  { LLM_RUNTIME=gufo "$DEPOT/setup-llm.sh" "$@"; }
reel()  { "${SANS_BANC[@]}" "$DEPOT/setup-llm.sh" "$@"; }
llama() { "${SANS_BANC[@]}" LLM_RUNTIME=llama-cpp-rocm-strix "$DEPOT/setup-llm.sh" "$@"; }
# gufo_reel : le gufo d'usage réel quand il n'est pas le runtime actif
# (lancé par LLM_RUNTIME=gufo ./setup-llm.sh --start) : arrêté par le filet
# de liberer, il est relancé à la sortie comme le runtime actif.
gufo_reel() { "${SANS_BANC[@]}" LLM_RUNTIME=gufo "$DEPOT/setup-llm.sh" "$@"; }

# liberer - une fois par exécution : note si le runtime d'usage réel tournait
# (il sera relancé à la sortie), puis l'arrête. Le port et le GPU sont au banc.
liberer() {
  if ((STOPPE)); then return 0; fi
  if reel --en-marche; then RELANCE=1
  elif gufo_reel --en-marche; then RELANCE_GUFO=1
  fi
  reel --stop || true
  # Filet : un gufo d'usage réel lancé sans être le runtime actif
  # (LLM_RUNTIME=gufo ./setup-llm.sh --start) tiendrait le port du banc.
  gufo_reel --stop >/dev/null 2>&1 || true
  STOPPE=1
}
YAML="${GUFO_SWAP_CONFIG:-$DEPOT/runtime/gufo/gufo-llama-swap.yaml}"

fin() {
  banc --stop >/dev/null 2>&1 || true
  # Rendre la machine comme on l'a trouvée : le runtime d'usage réel relancé
  # s'il tournait au départ (gufo reprend le modèle préchargé de son .env),
  # sinon le llama-server lancé pour un cas « llama » arrêté.
  # BANC_SANS_RELANCE=1 (remesure.sh, qui enchaîne plusieurs bancs et relance
  # lui-même à la fin) : rien n'est relancé ici.
  if [[ "${BANC_SANS_RELANCE:-0}" != 1 ]]; then
    if ((RELANCE)); then
      reel --en-marche || reel --start || true
    elif ((RELANCE_GUFO)); then
      gufo_reel --en-marche || gufo_reel --start || true
    elif ((LLAMA_LANCE)); then
      llama --stop >/dev/null 2>&1 || true
    fi
  fi
  return 0
}
trap fin EXIT

modele_gufo() {  # cas -> modèle de gufo-llama-swap.yaml
  case "$1" in
    27b) echo qwen3.8-27b ;;
    flashnext) echo qwen3.8-flash-next ;;
    inkling) echo inkling-2-mini ;;
    qwen4) echo qwen4-35b-a3b ;;
    qwen4q8) echo qwen4-35b-a3b-q8 ;;
    deepseek) echo deepseek-v4.1-flash ;;
    *) echo "cas inconnu : $1" >&2; return 2 ;;
  esac
}

section() {  # cas -> section du models.ini
  case "$1" in
    27b*) echo qwen3.8-27b-dflash-nothink ;;
    flashnext-large-ub) echo qwen3.8-flash-next-mtp-nothink-large-ub ;;
    flashnext*) echo qwen3.8-flash-next-mtp-nothink ;;
    deepseek*) echo deepseek-v4-flash ;;
    *) echo "cas inconnu : $1" >&2; return 2 ;;
  esac
}

pi_run() {  # modèle url sortie ; garde-temps : une boucle infinie ne bloque pas le GPU
  local opts=() ses="${3%.out}.sessions"
  if [[ "${PI_SESSIONS:-0}" == 1 ]]; then
    rm -rf "$ses"; mkdir -p "$ses"
    opts=(-v "$ses:/sessions" -e PI_SESSIONS=/sessions)
  fi
  if [[ -n "${PI_CONSIGNE:-}" ]]; then opts+=(-e "PI_CONSIGNE=$PI_CONSIGNE"); fi
  if [[ -n "${PI_THINKING:-}" ]]; then opts+=(-e "PI_THINKING=$PI_THINKING"); fi
  if [[ -n "${PI_GARDE:-}" ]]; then opts+=(-e "PI_GARDE=$PI_GARDE"); fi
  # ${opts[@]+…} : un tableau vide sous set -u casse bash 4.3.
  MODEL="$1" PASSES="$PASSES" SERVER_URL="$2" \
    timeout 3600 docker compose -f "$DEPOT/bench-agentic/docker-compose.yml" run --rm -T \
    ${opts[@]+"${opts[@]}"} pi >"$3" 2>&1 || true
  grep -v $'^TSV\t' "$3" | grep -E 'PASS|FAIL|Résumé|mur' || true
}

run_gufo() {
  local cas="$1" label="gufo-$1" nom_modele
  modele_gufo "$cas" >/dev/null || return 1
  liberer
  # Les journaux de la série précédente partent d'abord : un démarrage raté
  # ne laisse rien, au lieu de laisser remesure.sh recopier les anciens
  # comme s'ils étaient ceux de cette version.
  rm -rf "$RES/$label.out" "$RES/$label.log" "$RES/$label.sessions"
  # Départ froid : le cache du banc seul, jamais celui de l'usage réel
  # (avant_demarrage recrée ses sous-dossiers au --start).
  if [[ "${CACHE_CHAUD:-0}" != 1 ]]; then rm -rf -- "$CACHE_BANC"; fi
  if ! banc --start "$cas" >"$RES/$label.lancement.log" 2>&1; then
    echo "ÉCHEC du démarrage de $label :"; tail -25 "$RES/$label.lancement.log"
    # Le journal de gufo, s'il a eu le temps d'en écrire un : le diagnostic,
    # dans <label>.echec.log et jamais dans <label>.log. Si le démarrage a
    # échoué avant que compose ait recréé gufo-banc, ce journal est celui du
    # cas précédent : sous le nom .log, remesure.sh l'aurait copié et
    # journal.py l'aurait présenté comme la série de ce cas.
    docker logs "$GUFO_CONTENEUR" >"$RES/$label.echec.log" 2>&1 || true
    banc --stop >/dev/null 2>&1 || true
    return 1
  fi
  nom_modele="$(modele_gufo "$cas")"
  echo "=== $label : pi, $PASSES passes"
  pi_run "$nom_modele" "http://127.0.0.1:$PORT" "$RES/$label.out"
  docker logs "$GUFO_CONTENEUR" >"$RES/$label.log" 2>&1
  banc --stop >/dev/null
}

run_llama() {
  local cas="$1" label="llama-$1" sec
  sec="$(section "$cas")"
  # Le llama-server doit tenir le port : le lancer s'il ne tourne pas (le
  # pilotage arrête alors gufo, banc ou usage réel, noté par liberer).
  if ! llama --en-marche; then
    liberer
    banc --stop >/dev/null 2>&1 || true
    llama --start
    LLAMA_LANCE=1
  fi
  echo "=== $label : pi, $PASSES passes"
  pi_run "$sec" "http://127.0.0.1:8009" "$RES/$label.out"
}

moteur="${1:-}"; shift || true
[[ "$moteur" == gufo || "$moteur" == llama ]] && (($# > 0)) \
  || { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
if [[ "${DEBUG:-0}" == 1 ]]; then
  # -v existe dans toutes les versions de gufo : « Verbose logging » jusqu'en
  # 0.3.0, raccourci de --log-level debug depuis 0.4.0. Posé sur une copie,
  # que le compose du banc monte à la place du fichier versionné.
  mkdir -p "$GUFO_DATA"
  sed 's/^\(    gufo serve llm \)--host/\1-v --host/' "$YAML" >"$GUFO_DATA/banc-debug.yaml"
  grep -q 'gufo serve llm -v --host' "$GUFO_DATA/banc-debug.yaml" \
    || { echo "ERREUR : -v non posé dans $GUFO_DATA/banc-debug.yaml" >&2; exit 2; }
  export GUFO_SWAP_CONFIG="$GUFO_DATA/banc-debug.yaml"
fi
# Un cas qui ne démarre pas n'arrête pas les suivants ; le script sort en
# erreur à la fin en le nommant (il sortait en 0, et remesure.sh n'en savait
# rien).
for cas in "$@"; do
  case "$moteur" in
    gufo) run_gufo "$cas" || ECHECS+=("$cas") ;;
    llama) run_llama "$cas" ;;
  esac
done
if ((${#ECHECS[@]} > 0)); then
  echo "ÉCHEC : cas non mesurés (démarrage) : ${ECHECS[*]}" >&2
  exit 1
fi
