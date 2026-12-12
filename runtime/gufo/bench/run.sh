#!/usr/bin/env bash
# Banc HTTP gufo contre le service llm-setup : mêmes requêtes aux deux moteurs
# (mesure.py : justesse, conditions du --bench, spec-refactor, prefill long avec
# aiguille, reprise de cache au tour 2). Résultats dans GUFO_DATA/resultats/.
#
# Usage :
#   runtime/gufo/bench/run.sh gufo  <cas>...   gufo sur :8009 ; le runtime qui
#                                              servait est arrêté, et relancé
#                                              à la sortie (trap)
#   runtime/gufo/bench/run.sh llama <cas>...   la section équivalente du runtime
#                                              llama-cpp-rocm-strix, lancé s'il
#                                              ne tourne pas
#
# Cas gufo : 27b, flashnext, inkling, qwen4, qwen4q8, deepseek (modèles de runtime/gufo/gufo-llama-swap.yaml,
# gufo lancé derrière llama-swap, le modèle du cas préchargé)
# Cas llama : 27b, flashnext, flashnext-large-ub, deepseek
#
# MESURE=divergence DIVERGENCE_SORTIE=<f.jsonl> … (gufo seulement) : au lieu
# de mesure.py, divergence.py collecte (glouton, 20 meilleurs logprobs, jeu
# prompts/divergence.txt) dans ce fichier ; appelé par table-ngram.sh.
# SUFFIXE=… s'ajoute à l'étiquette (gufo-<cas><suffixe>) des lignes de
# chargements.tsv et des journaux, pour distinguer des variantes de poids.
# Dans resultats.tsv et chargements.tsv, l'étiquette porte aussi la version
# de gufo servie (gufo-<cas><suffixe>@<tag de l'image>, depuis le
# 02/12/2026) : deux versions mesurées le même jour se distinguent ; les
# fichiers de journaux gardent gufo-<cas><suffixe>.
# Un cas qui ne démarre pas n'arrête pas les suivants, mais le script sort
# en erreur à la fin en les nommant (code 1). Justesse d'abord : un sanity KO
# arrête les mesures de ce cas (mesure.py sort en 3) et le script sort en 3,
# ce qui arrête remesure.sh avant la boucle agentique.
# Le temps de chargement ne compte plus la construction de l'image du
# routeur (pull_policy: build, au premier lancement après une montée de
# version) : --routeur-build la fait avant le chrono (02/12/2026).
#
# Réglage gufo de ce banc : celui du compose (cache disque compris), 1 session
# (SESSIONS=N), port 8009 (celui du service, exclusifs), sans redémarrage
# automatique. Le runtime d'usage réel (gufo ou llama-server) est arrêté au
# départ et relancé à la fin s'il tournait. Chaque requête a un préfixe aléatoire, le cache disque ne sert donc pas ici ; les mesures du
# 24/09/2026 ont été faites sans lui (la seule différence, les écritures de
# points de reprise, n'entre pas dans le premier token).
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
RES="$GUFO_DATA/resultats"
mkdir -p "$RES"
# Version de gufo que le banc sert : celle de GUFO_IMAGE s'il est posé, sinon
# la ligne de IMAGE (ce que runtime.sh met dans le .env du banc).
VERSION="${GUFO_IMAGE:-$(<"$DEPOT/runtime/gufo/IMAGE")}"
VERSION="${VERSION##*:}"
ECHECS=()
FAUX=()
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
    # Le journal de gufo, s'il a eu le temps d'en écrire un : le diagnostic,
    # dans <label>.echec.log et jamais dans <label>.log. Si le démarrage a
    # échoué avant que compose ait recréé gufo-banc, ce journal est celui du
    # cas précédent : sous le nom .log, remesure.sh l'aurait copié et
    # journal.py l'aurait présenté comme la série de ce cas.
    docker logs "$GUFO_CONTENEUR" >"$RES/$label.echec.log" 2>&1 || true
    banc --stop >/dev/null 2>&1 || true
    return 1
  fi
  t1=$(date +%s.%N)
  printf '%s\t%s\tchargement %.1f s\n' "$(date +%FT%T)" "$etiq" \
    "$(awk -v a="$t0" -v b="$t1" 'BEGIN{print b-a}')" | tee -a "$RES/chargements.tsv"
  nom_modele="$(modele_gufo "$cas")"
  if [[ "${MESURE:-}" == divergence ]]; then
    python3 "$DEPOT/runtime/gufo/bench/divergence.py" collecte "http://localhost:$PORT" \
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
