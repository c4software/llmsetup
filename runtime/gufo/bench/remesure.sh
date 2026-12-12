#!/usr/bin/env bash
# Remesure complète après une montée de version de gufo (docs/GUFO.md) :
# banc HTTP (arrêt en code 3 si sanity KO), boucle agentique (cache disque,
# plus sans cache si SANS_CACHE=1), bilan journal.py, puis relance du runtime
# d'usage réel par trap.
#
# Usage :
#   runtime/gufo/bench/remesure.sh [cas...]   défaut : 27b flashnext
#   Options : SANS_CACHE=1, TAG=…, DEBUG=0, PI_SESSIONS=0
#   nohup runtime/gufo/bench/remesure.sh > ~/llm/gufo-test/remesure.log 2>&1 &
set -euo pipefail
DEPOT="$(realpath "$(dirname "$(realpath "$0")")/../../..")"
BENCH="$DEPOT/runtime/gufo/bench"
source "$BENCH/common.sh"
YAML="$DEPOT/runtime/gufo/gufo-llama-swap.yaml"
A="$GUFO_DATA/resultats/agentic"
(($# > 0)) || set -- 27b flashnext
DEBUG="${DEBUG:-1}"
export PI_SESSIONS="${PI_SESSIONS:-1}"

image="${GUFO_IMAGE:-$(<"$DEPOT/runtime/gufo/IMAGE")}"
TAG="${TAG:-$(date +%F-%H%M)-${image##*:}}"
S="$A/$TAG"

banc_noter_reel
echec=0
export BANC_SANS_RELANCE=1

copie() {  # copie <sous-dossier> <cas>... : journaux agentiques des cas
  local d="$S/$1" c
  shift
  mkdir -p "$d"
  for c in "$@"; do
    cp -a "$A/gufo-$c".* "$d/" 2>/dev/null || true
  done
}

bilan() {  # bilan <sous-dossier> : journal.py sur ses journaux gufo
  local c
  for c in "${CAS[@]}"; do
    [[ -f "$S/$1/gufo-$c.log" ]] && python3 "$BENCH/journal.py" "$S/$1/gufo-$c.log"
  done
  return 0
}

# fin - à toute sortie : le runtime d'usage réel relancé s'il tournait au
# départ et ne tourne pas déjà.
fin() { banc_relancer_reel 1; }
trap fin EXIT

CAS=("$@")
echo "== $(date +%T) remesure $TAG (${image}), cas : ${CAS[*]}${SANS_CACHE:+, SANS_CACHE=$SANS_CACHE}"
if ((RELANCE || RELANCE_GUFO)); then echo "   runtime d'usage réel relancé à la fin"; fi
copie avant "${CAS[@]}"

echo "== $(date +%T) banc HTTP"
rc=0
"$BENCH/run.sh" gufo "${CAS[@]}" || rc=$?
# Justesse d'abord : un sanity KO (code 3) arrête tout avant la boucle
# agentique, dont les chiffres seraient sans valeur.
if ((rc == 3)); then
  echo "== $(date +%T) JUSTESSE KO au banc HTTP : boucle agentique non lancée" >&2
  exit 3
fi
if ((rc != 0)); then echec=1; fi

echo "== $(date +%T) boucle agentique, cache disque"
DEBUG="$DEBUG" "$BENCH/agentic.sh" gufo "${CAS[@]}" || echec=1
copie avec-cache "${CAS[@]}"

if [[ "${SANS_CACHE:-0}" == 1 ]]; then
  echo "== $(date +%T) boucle agentique, SANS cache disque"
  sans="$GUFO_DATA/banc-sans-cache.yaml"
  sed '/--cache-disk /d; /--cache-disk-staging-bytes /d' "$YAML" >"$sans"
  if grep -q -- '--cache-disk' "$sans"; then
    echo "ERREUR : --cache-disk encore présent dans $sans" >&2; exit 2
  fi
  GUFO_SWAP_CONFIG="$sans" DEBUG="$DEBUG" "$BENCH/agentic.sh" gufo "${CAS[@]}" || echec=1
  copie sans-cache "${CAS[@]}"
fi

echo "== $(date +%T) bilan des journaux (avant = remesure précédente)"
for sous in avant avec-cache sans-cache; do
  [[ -d "$S/$sous" ]] || continue
  echo "-- $sous"
  bilan "$sous"
done

fin
echo "== $(date +%T) FIN, journaux dans $S"
# Un cas non démarré (run.sh, agentic.sh) n'a laissé aucun journal : le dire,
# et sortir en erreur, au lieu d'un bilan qui l'omet sans bruit.
if ((echec)); then
  echo "== ATTENTION : au moins un cas n'a pas démarré (voir plus haut), bilan incomplet" >&2
  exit 1
fi
