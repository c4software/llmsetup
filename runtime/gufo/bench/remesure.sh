#!/usr/bin/env bash
# Remesure de gufo après une montée de version (étape 6 de la « Checklist de
# montée de version » de docs/GUFO.md) : banc HTTP (justesse d'abord : un
# sanity KO arrête tout ici, code 3), boucle agentique avec le cache disque
# (celui du banc, vidé avant chaque cas), en option la même boucle SANS
# cache disque, puis le
# bilan des journaux (bench/journal.py) contre la remesure précédente, et
# le runtime d'usage réel relancé s'il tournait au départ.
#
# Usage (sur la machine du service, machine libre : le runtime d'usage réel,
# gufo ou llama-server, est coupé pendant les bancs) :
#   runtime/gufo/bench/remesure.sh [cas...]   défaut : 27b flashnext
#   SANS_CACHE=1 …                            ajoute la boucle sans --cache-disk
#   TAG=…                                     dossier des journaux (défaut :
#                                             <date-heure>-<version de GUFO_IMAGE>,
#                                             l'heure depuis le 02/12/2026 : deux
#                                             remesures le même jour écrasaient
#                                             avant/)
#   DEBUG=0 / PI_SESSIONS=0 …                 sans gufo -v / sans transcript pi
#   nohup runtime/gufo/bench/remesure.sh > ~/llm/gufo-test/remesure.log 2>&1 &
#
# Boucles agentiques TOUJOURS en debug (gufo -v) et sessions pi gardées
# (<cas>.sessions/), par défaut depuis le 02/10/2026 : la boucle de #368 n'est
# apparue qu'une fois sur plusieurs séries, et la rejouer pour en avoir le
# transcript coûtait une seconde série (et ne la reproduit pas forcément).
#
# Cas : ceux de run.sh et agentic.sh (27b, flashnext, inkling, qwen4, qwen4q8,
# deepseek). DeepSeek V4, plus remesuré depuis le 28/09/2026 sauf demande, est
# retiré de gufo le 08/12/2026 (0.41.0) ; le cas deepseek sert depuis le
# 09/12/2026 DeepSeek V4.1 Flash (côté gufo seulement : le cas llama deepseek
# reste la V4 du service, autre modèle, pas de comparaison entre les deux).
#
# agentic.sh écrase GUFO_DATA/resultats/agentic/gufo-<cas>.* à chaque
# passage : ce script les copie avant (avant/) et après chaque série
# (avec-cache/, sans-cache/) dans resultats/agentic/<TAG>/. Le banc HTTP
# ajoute ses lignes à resultats/resultats.tsv (colonne date).
#
# SANS_CACHE=1 retire --cache-disk et --cache-disk-staging-bytes des lignes de
# commande (dans la macro gufo jusqu'à la 0.13.0) dans une COPIE de
# gufo-llama-swap.yaml (GUFO_DATA/banc-sans-cache.yaml, passée par
# GUFO_SWAP_CONFIG), le temps de la série : sert à vérifier une affirmation
# amont sur la reprise des préfixes partagés sans disque (#259, #267). Le
# fichier versionné n'est jamais touché (depuis le 02/12/2026 ; il était
# édité en place avant) ; agentic.sh pose -v sur sa propre copie.
#
# Le runtime d'usage réel est relancé par le trap de sortie, donc aussi
# quand une étape échoue ou que le script est interrompu (Ctrl-C) : le port
# n'est jamais laissé vide (revue du 02/12/2026 ; il ne l'était qu'en fin
# normale avant).
set -euo pipefail
DEPOT="$(realpath "$(dirname "$(realpath "$0")")/../../..")"
GUFO_DATA="${GUFO_DATA:-$HOME/llm/gufo-test}"
YAML="$DEPOT/runtime/gufo/gufo-llama-swap.yaml"
BENCH="$DEPOT/runtime/gufo/bench"
A="$GUFO_DATA/resultats/agentic"
(($# > 0)) || set -- 27b flashnext
DEBUG="${DEBUG:-1}"
export PI_SESSIONS="${PI_SESSIONS:-1}"

image="${GUFO_IMAGE:-$(<"$DEPOT/runtime/gufo/IMAGE")}"
TAG="${TAG:-$(date +%F-%H%M)-${image##*:}}"
S="$A/$TAG"

# Runtime d'usage réel en marche au départ ? (gufo ou llama-server, celui de
# runtime.conf.) Les bancs l'arrêtent ; il est relancé UNE fois, à la fin de
# ce script et non entre deux bancs (BANC_SANS_RELANCE). gufo reprend alors le
# modèle préchargé de son .env.
# reel - le runtime d'usage réel, sans les variables d'un essai (une image de
# test dans GUFO_IMAGE ne doit pas devenir celle du service relancé).
# gufo_reel : le gufo d'usage réel lancé sans être le runtime actif
# (LLM_RUNTIME=gufo ./setup-llm.sh --start) ; les bancs l'arrêtent aussi.
reel() { env -u LLM_RUNTIME -u GUFO_IMAGE -u GUFO_PRECHARGE -u GUFO_SWAP_CONFIG -u GUFO_CACHE "$DEPOT/setup-llm.sh" "$@"; }
gufo_reel() { env -u GUFO_IMAGE -u GUFO_PRECHARGE -u GUFO_SWAP_CONFIG -u GUFO_CACHE LLM_RUNTIME=gufo "$DEPOT/setup-llm.sh" "$@"; }
relance=0
relance_gufo=0
if reel --en-marche; then relance=1
elif gufo_reel --en-marche; then relance_gufo=1
fi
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
fin() {
  if ((relance)) && ! reel --en-marche; then
    echo "== $(date +%T) retour du runtime d'usage réel"
    reel --start 2>&1 | tail -2 || true
  elif ((relance_gufo)) && ! gufo_reel --en-marche; then
    echo "== $(date +%T) retour du gufo d'usage réel (lancé hors runtime actif)"
    gufo_reel --start 2>&1 | tail -2 || true
  fi
  return 0
}
trap fin EXIT

CAS=("$@")
echo "== $(date +%T) remesure $TAG (${image}), cas : ${CAS[*]}${SANS_CACHE:+, SANS_CACHE=$SANS_CACHE}"
if ((relance || relance_gufo)); then echo "   runtime d'usage réel relancé à la fin"; fi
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
