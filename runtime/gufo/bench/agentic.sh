#!/usr/bin/env bash
# Boucle agentique pi (bench-agentic/) contre gufo ou le service, sans écrire
# dans logs/bench-agentic.log. Sorties dans GUFO_DATA/resultats/agentic/.
#
# Usage :
#   runtime/gufo/bench/agentic.sh gufo  <cas>...   gufo sur :8009 (service arrêté/relancé)
#   runtime/gufo/bench/agentic.sh llama <cas>...   section équivalente de llama-cpp-rocm-strix
#
# Cas gufo : 27b, 27blora, flashnext, inkling, qwen4, qwen4omp, qwen4q8, nemochonk, nemochonklora, deepseek
# Cas llama : 27b, flashnext, flashnext-large-ub, deepseek
# Options : PASSES=3, SESSIONS=1, DEBUG=1 (gufo -v via copie yaml),
#           CACHE_CHAUD=1 (ne vide pas cache-banc), PI_SESSIONS=1,
#           PI_CONSIGNE=…, PI_THINKING=…, PI_GARDE=300.
set -euo pipefail
DEPOT="$(realpath "$(dirname "$(realpath "$0")")/../../..")"
source "$DEPOT/runtime/gufo/bench/common.sh"
banc_init_env
PASSES="${PASSES:-3}"
RES="$GUFO_DATA/resultats/agentic"
mkdir -p "$RES"
ECHECS=()
YAML="${GUFO_SWAP_CONFIG:-$DEPOT/runtime/gufo/gufo-llama-swap.yaml}"
trap banc_fin EXIT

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
  rm -rf "$RES/$label.out" "$RES/$label.log" "$RES/$label.sessions"
  if [[ "${CACHE_CHAUD:-0}" != 1 ]]; then rm -rf -- "$CACHE_BANC"; fi
  if ! banc --start "$cas" >"$RES/$label.lancement.log" 2>&1; then
    echo "ÉCHEC du démarrage de $label :"; tail -25 "$RES/$label.lancement.log"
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
