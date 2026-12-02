#!/usr/bin/env bash
# Variantes de la table n-gram (engram) de Flash-Next UD-Q4_K_XL comparées par
# divergence.py : chaque table est posée à la place du shard 4/4, gufo la
# sert le temps d'une collecte (run.sh, MESURE=divergence), puis toutes sont
# comparées à la première. Rien de versionné ne change ; le shard d'origine
# est restauré par trap, puis le runtime d'usage réel relancé s'il tournait
# (les deux par le trap, donc aussi sur erreur ou interruption).
#
# Usage (sur la machine du service, machine libre) :
#   runtime/gufo/bench/table-ngram.sh <table>...
#   tables : iq4_nl (celle livrée dans le shard 4, sans téléchargement),
#            q8_0 (54,4 Go), bf16 (102,4 Go, sans perte) ; une table peut
#            être répétée, la première est la référence. Conseillé :
#            bf16 bf16 q8_0 iq4_nl (la seconde bf16 donne le plancher de bruit)
#   TAG=…  dossier des collectes (défaut <date-heure>-<version de GUFO_IMAGE>)
#   MESURE=agentique …  au lieu de la divergence, la boucle pi (agentic.sh,
#            debug, sessions pi gardées) deux fois par table, cache disque
#            froid puis chaud (une table change l'identité du cache) :
#            débit et justesse en usage réel. Conseillé : iq4_nl q8_0 bf16
#            (la livrée d'abord, témoin de la même session)
#
# Origine (06/11/2026) : la révision Unsloth Dynamic 3.1 (d96201194f10, celle
# de download.sh) range la table, 160 x 320 001 536 valeurs, dans son propre
# shard et publie dans engram/ des tables de rechange (README de ce dossier) ;
# gufo lit IQ4_NL, Q8_0 et BF16 (src/models/qwen38_flash_next/ngram.cpp, pas
# Q5_1), par lecture directe sur le disque, hors RAM. A/B du jour en Q8_0 :
# débits et 16/16 inchangés, d'où cette mesure de qualité.
#
# Tables dans MODELS_BASE/gufo/models/flash-next-q4/engram/ (gufo/qwen3.8-flash-next
# avant le 17/11/2026, gufo model install), vérifiées par leur
# SHA-256 publié (révision d96201) puis numérotées 4 sur 4 par le set_split.py
# d'Unsloth (deux valeurs d'en-tête, split.no et split.count) ; un fichier
# <table>.ok marque une table vérifiée et numérotée. Collectes dans
# GUFO_DATA/resultats/divergence/<TAG>/, bilan ajouté à
# GUFO_DATA/resultats/divergence.tsv ; en MESURE=agentique, journaux dans
# GUFO_DATA/resultats/agentic/<TAG>-ngram/<n>-<table>/{froid,chaud}/ et bilan
# par journal.py.
set -euo pipefail
DEPOT="$(realpath "$(dirname "$(realpath "$0")")/../../..")"
BENCH="$DEPOT/runtime/gufo/bench"
GUFO_DATA="${GUFO_DATA:-$HOME/llm/gufo-test}"
# ~/models en dur, comme lib/common.sh qui l'impose au service : un
# MODELS_BASE de l'environnement ferait échanger le shard dans un dossier
# que gufo ne lit pas.
M="$HOME/models/gufo/models/flash-next-q4"
S="$M/UD-Q4_K_XL/Qwen3.8-Flash-Next-UD-Q4_K_XL-00004-of-00004.gguf"
REV=d96201194f103c906994f283f504209dc8d2a10c
declare -A SHA=(
  [q8_0]=e3d76a2747c1fe53e3420d1bb7fd9593aafd03035fee4926317db80ad5c5296a
  [bf16]=fd191dd766b7b9616bc648dad1d9dec7bff7cf0a6d27cb2c9edcde9be2aef966
)
declare -A NOM=([q8_0]=Q8_0 [bf16]=BF16)

usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2; }
(($# > 0)) || usage
for t in "$@"; do
  [[ "$t" == iq4_nl || -n "${SHA[$t]:-}" ]] || { echo "table inconnue : $t" >&2; usage; }
done

image="${GUFO_IMAGE:-$(<"$DEPOT/runtime/gufo/IMAGE")}"
TAG="${TAG:-$(date +%F-%H%M)-${image##*:}}"
MESURE="${MESURE:-divergence}"
case "$MESURE" in
  divergence) D="$GUFO_DATA/resultats/divergence/$TAG" ;;
  agentique) D="$GUFO_DATA/resultats/agentic/$TAG-ngram" ;;
  *) echo "MESURE inconnue : $MESURE (divergence ou agentique)" >&2; exit 2 ;;
esac
mkdir -p "$D"

fichier() { echo "$M/engram/Qwen3.8-Flash-Next-engram-${NOM[$1]}.gguf_file"; }

preparer() {  # preparer <table> : téléchargée, vérifiée, numérotée 4 sur 4
  local f; f="$(fichier "$1")"
  # Le témoin seul ne suffit pas : une table supprimée sans lui donnerait
  # un lien cassé au moment de la poser.
  if [[ -f "$f.ok" && -f "$f" ]]; then return 0; fi
  hf download unsloth/Qwen3.8-Flash-Next-GGUF --revision "$REV" \
    --include "engram/${f##*/}" --include "engram/set_split.py" --local-dir "$M"
  echo "${SHA[$1]}  $f" | sha256sum -c -
  python3 -I "$M/engram/set_split.py" "$f" 4 4
  touch "$f.ok"
}

# La bascule : gufo charge Flash-Next par le shard 1, qui désigne les shards 2
# à 4 par leur nom ; le shard 4 ne contient que la table (tenseurs identiques
# d'une table à l'autre hors type, README d'engram/ chez Unsloth). Poser une
# table de rechange = garder le shard d'origine sous S.iq4nl et mettre sous
# le nom S un lien symbolique RELATIF vers la table d'engram/ : il reste sous
# MODELS_BASE, donc valable aussi dans le conteneur, qui monte ce dossier.
# gufo n'ouvre ses fichiers qu'au démarrage : chaque pose a lieu entre deux
# démarrages (run.sh lance un gufo de banc neuf par collecte), jamais sous un
# serveur en marche.
#
# restaure - l'original sous son nom. Ne supprime qu'un lien, jamais un vrai
# fichier, et ne renomme S.iq4nl que si le nom est libre : sans effet sur un
# état déjà propre, donc appelée avant chaque pose, à la fin et par le trap
# EXIT (une exécution interrompue laisse l'original en place ; le service
# d'usage réel n'est relancé qu'après).
restaure() {
  if [[ -L "$S" ]]; then rm -f "$S"; fi
  if [[ -f "$S.iq4nl" && ! -e "$S" ]]; then mv "$S.iq4nl" "$S"; fi
  return 0
}

# poser <table> - la table que servira le prochain démarrage de gufo : part
# toujours de l'état propre (restaure), rien de plus pour iq4_nl (celle du
# shard d'origine), sinon l'original de côté et le lien vers engram/.
poser() {
  restaure
  [[ "$1" == iq4_nl ]] && return 0
  mv "$S" "$S.iq4nl"
  ln -s "../engram/$(basename "$(fichier "$1")")" "$S"
}

# État de départ attendu : le shard d'origine, aucun lien laissé par une
# exécution interrompue sans trap (sinon restaure s'en charge plus bas).
[[ -f "$S" || -f "$S.iq4nl" ]] || { echo "ERREUR : shard 4 introuvable : $S" >&2; exit 1; }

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
export BANC_SANS_RELANCE=1
# fin - à toute sortie, y compris sur erreur ou Ctrl-C : le shard d'origine
# d'abord, puis le runtime d'usage réel relancé s'il tournait au départ
# (revue du 02/12/2026 : seule la fin normale le relançait).
fin() {
  restaure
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

echo "== $(date +%T) tables : $* ($image), mesure $MESURE, résultats dans $D"
for t in $(printf '%s\n' "$@" | sort -u); do
  [[ "$t" == iq4_nl ]] || preparer "$t"
done

n=0; collectes=()
# Le compte de divergence.py lui-même (blocs non vides entre les « ==== ») :
# un grep -c sur un fichier sans séparateur sortait en 1 et tuait le script.
attendus=$(python3 -I - "$DEPOT/prompts/divergence.txt" <<'PY'
import sys
print(sum(1 for b in open(sys.argv[1], encoding="utf-8").read().split("\n====\n") if b.strip()))
PY
)
# agentique <n> <table> : la boucle pi, cache froid puis chaud ; les journaux
# de agentic.sh (écrasés à chaque passage) copiés après chaque série. Froid :
# cache du banc vidé par agentic.sh ; chaud : CACHE_CHAUD=1, le cache que la
# série froide de la même table vient d'écrire (02/12/2026 ; avant, les deux
# partaient du cache de l'usage réel, déjà chaud pour iq4_nl).
agentique() {
  local serie A="$GUFO_DATA/resultats/agentic" chaud
  for serie in froid chaud; do
    echo "== $(date +%T) table $2, boucle agentique ($serie)"
    chaud=0
    if [[ "$serie" == chaud ]]; then chaud=1; fi
    CACHE_CHAUD=$chaud DEBUG=1 PI_SESSIONS=1 "$BENCH/agentic.sh" gufo flashnext
    mkdir -p "$D/$1-$2/$serie"
    cp -a "$A"/gufo-flashnext.* "$D/$1-$2/$serie/"
  done
}

for t in "$@"; do
  n=$((n + 1))
  sortie="$D/$n-$t.jsonl"
  echo "== $(date +%T) mesure $n : table $t"
  poser "$t"
  ls -l "$S"
  if [[ "$MESURE" == agentique ]]; then
    agentique "$n" "$t"
    continue
  fi
  MESURE=divergence DIVERGENCE_SORTIE="$sortie" SUFFIXE="-ngram-$t" \
    "$BENCH/run.sh" gufo flashnext
  if [[ ! -f "$sortie" ]] || (($(wc -l <"$sortie") != attendus)); then
    echo "ERREUR : collecte $n incomplète ($sortie), arrêt" >&2
    exit 1
  fi
  collectes+=("$sortie")
done
restaure
echo "== $(date +%T) shard 4 d'origine en place : $(ls -l "$S")"

if [[ "$MESURE" == agentique ]]; then
  echo "== $(date +%T) bilan des journaux"
  n=0
  for t in "$@"; do
    n=$((n + 1))
    for serie in froid chaud; do
      echo "-- table $t, $serie"
      python3 "$BENCH/journal.py" "$D/$n-$t/$serie/gufo-flashnext.log"
      grep -h "Résumé" "$D/$n-$t/$serie/gufo-flashnext.out" 2>/dev/null || true
    done
  done
else
  echo "== $(date +%T) comparaison à la collecte 1"
  python3 "$BENCH/divergence.py" compare "${collectes[@]}" \
    --tsv "$GUFO_DATA/resultats/divergence.tsv" --image "$image"
fi

fin
echo "== $(date +%T) FIN"
