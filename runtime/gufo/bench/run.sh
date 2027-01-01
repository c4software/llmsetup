#!/usr/bin/env bash
# Banc HTTP gufo contre le service (mesure.py : justesse, --bench, spec-refactor,
# prefill long, cache au tour 2). Résultats dans GUFO_DATA/resultats/.
#
# Usage :
#   runtime/gufo/bench/run.sh gufo  <cas>...   gufo sur :8009 (service arrêté/relancé)
#   runtime/gufo/bench/run.sh llama <cas>...   section équivalente de llama-cpp-rocm-strix
#
# Cas gufo : 27b, 27blora, flashnext, inkling, qwen4, qwen4omp, qwen4q8, nemochonk, nemochonklora, deepseek
# Cas llama : 27b, flashnext, flashnext-large-ub, deepseek
# Options : SESSIONS=N, SUFFIXE=…, MESURE=divergence DIVERGENCE_SORTIE=<f.jsonl>
# Codes : 0 OK, 1 échec démarrage, 3 sanity KO (arrête remesure.sh).
set -euo pipefail
DEPOT="$(realpath "$(dirname "$(realpath "$0")")/../../..")"
source "$DEPOT/runtime/gufo/bench/common.sh"
banc_init_env
RES="$GUFO_DATA/resultats"
mkdir -p "$RES"
VERSION="${GUFO_IMAGE:-$(<"$DEPOT/runtime/gufo/IMAGE")}"
VERSION="${VERSION##*:}"
ECHECS=()
FAUX=()
trap banc_fin EXIT

run_gufo() {
  local cas="$1" label="gufo-$1${SUFFIXE:-}" t0 t1 nom_modele etiq rc=0
  etiq="$label@$VERSION"
  modele_gufo "$cas" >/dev/null || return 1
  liberer
  banc --routeur-build "$cas" >"$RES/$label.routeur.log" 2>&1 \
    || { echo "ÉCHEC de la construction du routeur :"; tail -15 "$RES/$label.routeur.log"; return 1; }
  t0=$(date +%s.%N)
  if ! banc --start "$cas" >"$RES/$label.lancement.log" 2>&1; then
    echo "ÉCHEC du démarrage de $label :"; tail -25 "$RES/$label.lancement.log"
    # Diagnostic dans .echec.log (jamais .log) pour ne pas polluer le bilan.
    docker logs "$GUFO_CONTENEUR" >"$RES/$label.echec.log" 2>&1 || true
    banc --stop >/dev/null 2>&1 || true
    return 1
  fi
  t1=$(date +%s.%N)
  printf '%s\t%s\tchargement %.1f s\n' "$(date +%FT%T)" "$etiq" \
    "$(awk -v a="$t0" -v b="$t1" 'BEGIN{print b-a}')" | tee -a "$RES/chargements.tsv"
  nom_modele="$(modele_gufo "$cas")"
  if [[ "${MESURE:-}" == divergence ]]; then
    python3 "$DEPOT/runtime/gufo/bench/enquetes/divergence.py" collecte "http://localhost:$PORT" \
      "$nom_modele" "$DEPOT/prompts/divergence.txt" "${DIVERGENCE_SORTIE:?}" || true
  else
    python3 "$DEPOT/runtime/gufo/bench/mesure.py" "http://localhost:$PORT" "$nom_modele" "$etiq" "$RES" "$DEPOT/prompts" || rc=$?
    if ((rc == 3)); then FAUX+=("$1"); fi
  fi
  printf '%s\t%s\tmémoire utilisée %s Mio\n' "$(date +%FT%T)" "$etiq" \
    "$(free -m | awk '/^Mem/{print $3}')" | tee -a "$RES/chargements.tsv"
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
  local rc=0
  python3 "$DEPOT/runtime/gufo/bench/mesure.py" "http://localhost:8009" "$sec" "$label" "$RES" "$DEPOT/prompts" || rc=$?
  if ((rc == 3)); then FAUX+=("$1"); fi
  printf '%s\t%s\tmémoire utilisée %s Mio\n' "$(date +%FT%T)" "$label" \
    "$(free -m | awk '/^Mem/{print $3}')" | tee -a "$RES/chargements.tsv"
}

moteur="${1:-}"; shift || true
[[ "$moteur" == gufo || "$moteur" == llama ]] && (($# > 0)) \
  || { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
for cas in "$@"; do
  case "$moteur" in
    gufo) run_gufo "$cas" || ECHECS+=("$cas") ;;
    llama) run_llama "$cas" ;;
  esac
done
if ((${#ECHECS[@]} > 0)); then
  echo "ÉCHEC : cas non mesurés (démarrage) : ${ECHECS[*]}" >&2
fi
if ((${#FAUX[@]} > 0)); then
  echo "JUSTESSE KO (sanity) : ${FAUX[*]} : chiffres de ces cas sans valeur" >&2
  exit 3
fi
if ((${#ECHECS[@]} > 0)); then exit 1; fi
