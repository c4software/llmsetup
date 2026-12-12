# runtime/gufo/bench/common.sh - plomberie commune aux bancs gufo (sourcé par
# run.sh, agentic.sh, remesure.sh et enquetes/table-ngram.sh ; requiert DEPOT).

GUFO_DATA="${GUFO_DATA:-$HOME/llm/gufo-test}"
PORT="${PORT:-8009}"

# Nettoyage des variables de banc avant d'appeler le runtime d'usage réel
# (runtime.conf) ou llama : sans cela, le service relancé hériterait du projet,
# de l'image ou du cache du banc.
SANS_BANC=(env -u LLM_RUNTIME -u GUFO_PORT -u GUFO_RESTART -u GUFO_SESSIONS
           -u GUFO_SESSIONS_FLASHNEXT -u GUFO_SESSIONS_DEEPSEEK
           -u GUFO_PROJET -u GUFO_CONTENEUR -u GUFO_ENV_FILE -u GUFO_SWAP_CONFIG
           -u GUFO_IMAGE -u GUFO_PRECHARGE -u GUFO_CACHE)
banc()      { LLM_RUNTIME=gufo "$DEPOT/setup-llm.sh" "$@"; }
reel()      { "${SANS_BANC[@]}" "$DEPOT/setup-llm.sh" "$@"; }
llama()     { "${SANS_BANC[@]}" LLM_RUNTIME=llama-cpp-rocm-strix "$DEPOT/setup-llm.sh" "$@"; }
# gufo d'usage réel lancé hors runtime actif (LLM_RUNTIME=gufo ./setup-llm.sh --start).
gufo_reel() { "${SANS_BANC[@]}" LLM_RUNTIME=gufo "$DEPOT/setup-llm.sh" "$@"; }

# Liste des modèles gufo (court -> nom llama-swap) : lue depuis GUFO_MODELES de
# runtime/gufo/runtime.sh (seule source de vérité).
eval "$(sed -n '/^declare -A GUFO_MODELES=(/,/^)/p' "$DEPOT/runtime/gufo/runtime.sh")"

modele_gufo() {  # cas -> modèle de gufo-llama-swap.yaml
  [[ -n "${1:-}" && -n "${GUFO_MODELES[$1]:-}" ]] || { echo "cas inconnu : ${1:-}" >&2; return 2; }
  echo "${GUFO_MODELES[$1]}"
}

section() {  # cas -> section du models.ini (pour les cas « llama »)
  case "$1" in
    27b*) echo qwen3.8-27b-dflash-nothink ;;
    flashnext-large-ub) echo qwen3.8-flash-next-mtp-nothink-large-ub ;;
    flashnext*) echo qwen3.8-flash-next-mtp-nothink ;;
    deepseek*) echo deepseek-v4-flash ;;
    *) echo "cas inconnu : $1" >&2; return 2 ;;
  esac
}

# banc_init_env - exporte les variables du conteneur de banc (gufo-banc,
# banc.env, cache-banc séparé de l'usage réel).
banc_init_env() {
  export GUFO_DATA GUFO_PORT="$PORT" GUFO_RESTART=no \
    GUFO_SESSIONS="${SESSIONS:-1}" \
    GUFO_SESSIONS_FLASHNEXT="${SESSIONS:-1}" \
    GUFO_SESSIONS_DEEPSEEK="${SESSIONS:-1}" \
    GUFO_PROJET=gufo-banc GUFO_CONTENEUR=gufo-banc \
    GUFO_ENV_FILE="$GUFO_DATA/banc.env"
  CACHE_BANC="$GUFO_DATA/cache-banc"
  export GUFO_CACHE="$CACHE_BANC"
  STOPPE=0
  RELANCE=0
  RELANCE_GUFO=0
  LLAMA_LANCE=0
}

# banc_noter_reel - note si un runtime d'usage réel tourne avant les bancs.
banc_noter_reel() {
  RELANCE=0
  RELANCE_GUFO=0
  if reel --en-marche; then RELANCE=1
  elif gufo_reel --en-marche; then RELANCE_GUFO=1
  fi
}

# liberer - une fois par exécution : note le runtime d'usage réel puis l'arrête.
liberer() {
  if ((STOPPE)); then return 0; fi
  banc_noter_reel
  reel --stop || true
  gufo_reel --stop >/dev/null 2>&1 || true
  STOPPE=1
}

# banc_relancer_reel [bavard=0] - relance le runtime d'usage réel s'il tournait.
banc_relancer_reel() {
  local bavard="${1:-0}"
  if ((RELANCE)) && ! reel --en-marche; then
    if ((bavard)); then
      echo "== $(date +%T) retour du runtime d'usage réel"
      reel --start 2>&1 | tail -2 || true
    else
      reel --start || true
    fi
  elif ((RELANCE_GUFO)) && ! gufo_reel --en-marche; then
    if ((bavard)); then
      echo "== $(date +%T) retour du gufo d'usage réel (lancé hors runtime actif)"
      gufo_reel --start 2>&1 | tail -2 || true
    else
      gufo_reel --start || true
    fi
  fi
  return 0
}

# banc_fin - trap EXIT pour run.sh et agentic.sh.
banc_fin() {
  banc --stop >/dev/null 2>&1 || true
  if [[ "${BANC_SANS_RELANCE:-0}" != 1 ]]; then
    if ((RELANCE || RELANCE_GUFO)); then
      banc_relancer_reel 0
    elif ((LLAMA_LANCE)); then
      llama --stop >/dev/null 2>&1 || true
    fi
  fi
  return 0
}
