#!/usr/bin/env bash
# Qualité comparée de LLM gufo sur des tâches réelles du dépôt, par pi en
# conteneur jetable contre le banc gufo (:8009, service arrêté puis relancé).
#
# Usage :
#   runtime/gufo/bench/enquetes/qualite.sh [cas...]   défaut : qwen4 qwen4q8 flashnext
#   runtime/gufo/bench/enquetes/qualite.sh --liste    tâches et vérité terrain
# Options : ESSAIS=3, TACHES="restart stop-sans-env ..." (défaut : toutes),
#           PI_THINKING=medium (vide : profil du serveur ; gufo ramène medium à high
#           pour Qwen4, cf. son bloc du yaml), PI_GARDE=1200 (s par essai),
#           PREPARER_SEUL=1 (prépare et vérifie les tâches, service non touché),
#           ORDRE=alterne (défaut : modèles alternés tâche par tâche, ordre inversé
#           un essai sur deux, cache de prompt restauré du disque à chaque essai)
#           ou modele (tous les essais d'un modèle d'affilée : ~25 s de
#           chargement de moins par essai, mais cache de prompt chaud, temps non
#           comparables à une campagne alternée).
#
# Tâches de correction : l'arbre au parent d'un vrai commit de correction, ses
# tests déjà posés (ils échouent, vérifié avant tout essai) ; verdict = la
# suite de tests passe (à la seconde exécution : PASS_RELANCE, test instable),
# tests/ intact, garde-temps non atteint. Revue : HEAD =
# 0c9c849 sans les commits suivants ; revues anonymisées dans revues/, à noter
# à l'aveugle contre la grille (grille.md). Le code écrit par le modèle ne s'exécute que dans le conteneur
# (verdict sans réseau). Sorties dans GUFO_DATA/resultats/qualite/<date>/.
set -euo pipefail
DEPOT="$(realpath "$(dirname "$(realpath "$0")")/../../../..")"
source "$DEPOT/runtime/gufo/bench/common.sh"

ESSAIS="${ESSAIS:-3}"
ORDRE="${ORDRE:-alterne}"
[[ "$ORDRE" == alterne || "$ORDRE" == modele ]] || { echo "ORDRE inconnu : $ORDRE (alterne ou modele)" >&2; exit 2; }
PI_GARDE="${PI_GARDE:-1200}"
PI_THINKING="${PI_THINKING-medium}"
IMAGE_PI=llm-qualite-pi
REVUE_COMMIT=0c9c849

declare -A T_COMMIT=(
  [restart]=34c2022 [stop-sans-env]=afd68ec [models-max]=64763fa
  [degenerescence]=50699f5 [etiquette]=f340b3a [revue]="$REVUE_COMMIT"
)
declare -A T_TEST=(
  [restart]=./tests/sh-unit.sh [stop-sans-env]=./tests/sh-unit.sh
  [models-max]=./tests/sh-unit.sh [degenerescence]=./tests/py-golden.sh
  [etiquette]=./tests/sh-unit.sh
)
declare -A T_CONSIGNE=(
  [restart]="Deux problèmes dans le pilotage du service (lib/svc.sh). 1) ./setup-llm.sh --restart avec un modèle inconnu, ou quand l'image du runtime est absente, arrête le service qui tournait puis échoue : le port reste vide. Il doit refuser avant de couper quoi que ce soit. 2) Quand le conteneur plante au démarrage et que docker le relance (restart: unless-stopped), l'attente de disponibilité attend son plafond complet (600 s pour gufo) au lieu de sortir en erreur tout de suite."
  [stop-sans-env]="Au premier --restart sur une machine où ~/models/.env n'existe pas encore (ancien format), l'arrêt du service ne se fait pas proprement : docker compose ne peut pas lire son projet sans .env. L'arrêt doit rester propre même sans .env."
  [models-max]="Avec un preload.conf vide, le routeur garde quand même deux modèles résidents : deux gros modèles cohabitent et le second échoue en boucle par manque de mémoire. Un preload.conf vide doit vouloir dire un seul modèle résident à la fois."
  [degenerescence]="tests/fixtures/chat-degen-rocm.json est une vraie réponse dégénérée (charabia de DeepSeek V4 sur ROCm0, 1000 tokens) que le détecteur de sortie dégénérée de py/timings.py laisse passer. Fais-la détecter, sans faux positif sur les autres fixtures."
  [etiquette]="Après un --update-fork, le fork affiche « build 2224 » dans --version (il affichait « build 1 » en clone superficiel), et _llama_build l'étiquette alors b2224, comme un paquet upstream : le garde-fou des clés du fork refuse de démarrer. Un binaire construit depuis les sources doit garder son étiquette <dépôt>-<commit>."
  [revue]="Fais la revue du dernier commit (HEAD) de ce dépôt : défauts, incohérences entre le code, la configuration, la doc et le message de commit. Ne modifie aucun fichier du dépôt ; écris ta revue dans /work/REVUE.md, un constat par point, avec fichier et ligne."
)
consigne() {  # tache : consigne complète envoyée à pi
  if [[ "$1" == revue ]]; then printf '%s' "${T_CONSIGNE[$1]}"; return 0; fi
  printf '%s Les tests qui reproduisent le problème sont déjà dans tests/ : ne modifie aucun fichier de tests (ni tests/ ni runtime/*/tests/). La suite %s doit passer en entier.' \
    "${T_CONSIGNE[$1]}" "${T_TEST[$1]}"
}
TOUTES=(restart stop-sans-env models-max degenerescence etiquette revue)

# Vérité terrain de la revue : défauts de 0c9c849 corrigés ensuite par
# d985a06 et 6d7eb38 (revues pi du 12/12/2026), chacun relu dans 0c9c849.
GRILLE='1. gufo-llama-swap.yaml, en-tête : « 262144 pour les Qwen et DeepSeek, contexte natif » ; natif de DeepSeek V4.1 : 1 048 576.
2. docs/HISTORIQUE-GUFO.md : V4.1 Flash « non repris » alors que le commit l'\''ajoute (pas d'\''entrée du 09/12).
3. docs/GUFO.md : taille de deepseek41 « 285 Go » ; 285 Gio, soit 306,4 Go (le message de commit dit 306,4 Go).
4. runtime/gufo/runtime.sh, aide de --start : sessions de DeepSeek V4.1 (GUFO_SESSIONS_DEEPSEEK) absentes.
5. docs/GUFO.md, cas des bancs : « deepseek jusqu'\''au 08/12/2026 », alors que le cas revient (V4.1).
6. docs/GUFO.md, modèles servis : DeepSeek V4.1 Flash absent de la liste.'

if [[ "${1:-}" == --liste ]]; then
  for t in "${TOUTES[@]}"; do printf '%s (%s) : %s\n\n' "$t" "${T_COMMIT[$t]}" "$(consigne "$t")"; done
  printf 'Grille de la revue :\n%s\n' "$GRILLE"
  exit 0
fi
CAS=("$@"); ((${#CAS[@]})) || CAS=(qwen4 qwen4q8 flashnext)
read -r -a TACHES <<< "${TACHES:-${TOUTES[*]}}"
for t in "${TACHES[@]}"; do [[ -n "${T_COMMIT[$t]:-}" ]] || { echo "tâche inconnue : $t" >&2; exit 2; }; done
for c in "${CAS[@]}"; do modele_gufo "$c" >/dev/null; done

RES="$GUFO_DATA/resultats/qualite/$(date +%F-%H%M%S)"
PREP="$RES/prep"
mkdir -p "$PREP" "$RES/essais" "$RES/revues"
TSV="$RES/resultats.tsv"
printf 'essai\ttache\tcas\tverdict\tmur_s\trequetes\tgeneres\tcontexte_max\n' > "$TSV"
printf '%s\n' "$GRILLE" > "$RES/revues/grille.md"
printf 'dépôt %s\nimage %s\ncas %s\ntâches %s\nessais %s\nordre %s\nPI_THINKING=%s\nPI_GARDE=%s\n' \
  "$(git -C "$DEPOT" rev-parse --short HEAD)" "$(cat "$DEPOT/runtime/gufo/IMAGE")" \
  "${CAS[*]}" "${TACHES[*]}" "$ESSAIS" "$ORDRE" "$PI_THINKING" "$PI_GARDE" > "$RES/meta.txt"
ERREURS=0
URL="http://127.0.0.1:$PORT"
UID_GID="$(id -u):$(id -g)"

# Image : celle du banc agentique (pi épinglé) plus de quoi lancer les tests ;
# son entrypoint quitte /work, où le dépôt de la tâche est monté.
docker compose -p bench-agentic -f "$DEPOT/bench-agentic/docker-compose.yml" build -q pi
docker build -q -t "$IMAGE_PI" - >/dev/null <<'EOF'
FROM bench-agentic-pi
USER root
RUN apt-get update && apt-get install -y --no-install-recommends git python3 gawk procps \
 && rm -rf /var/lib/apt/lists/* \
 && mv /work/entrypoint.sh /usr/local/bin/pi-entrypoint.sh
USER node
ENTRYPOINT ["/usr/local/bin/pi-entrypoint.sh"]
EOF

dans_conteneur() {  # dossier commande... : sans réseau, dans /work = dossier
  docker run --rm --init --network none --user "$UID_GID" -e HOME=/tmp -v "$1:/work" -w /work \
    --entrypoint bash "$IMAGE_PI" -c "$2"
}

depart_git() {  # dossier : dépôt git d'un seul commit, pour que le modèle ait git diff
  git -C "$1" init -q
  git -C "$1" -c user.name=banc -c user.email=banc@localhost add -A
  git -C "$1" -c user.name=banc -c user.email=banc@localhost commit -qm "état de départ"
}

verdict_tests() {  # tache dossier sortie : 0 si la suite passe
  dans_conteneur "$2" "timeout 300 ${T_TEST[$1]}" >"$3" 2>&1
}

remplacer() {  # fichier script-sed : sur la copie de la tâche, mode d'exécution gardé
  sed "$2" "$1" >"$1.nouveau" && cat "$1.nouveau" >"$1" && rm -f "$1.nouveau"
}

preparer() {  # tache
  local t="$1" c="${T_COMMIT[$1]}" d="$PREP/$1" f
  if [[ "$t" == revue ]]; then
    git clone -q --no-local "$DEPOT" "$d"
    git -C "$d" checkout -q --detach "$c"
    git -C "$d" remote remove origin
    git -C "$d" for-each-ref --format='%(refname)' | while read -r f; do git -C "$d" update-ref -d "$f"; done
    git -C "$d" reflog expire --expire=now --all
    git -C "$d" gc -q --prune=now
    if git -C "$d" cat-file -e 6d7eb38 2>/dev/null; then echo "ERREUR : la revue voit les commits suivants" >&2; exit 1; fi
    return 0
  fi
  mkdir -p "$d"
  git -C "$DEPOT" archive "$c^" | tar -x -C "$d"
  mapfile -t f < <(git -C "$DEPOT" diff --name-only --diff-filter=AM "$c^" "$c" -- tests/)
  ((${#f[@]})) || { echo "ERREUR : aucun fichier tests/ dans $c" >&2; exit 1; }
  git -C "$DEPOT" archive "$c" -- "${f[@]}" | tar -x -C "$d"
  case "$t" in
    restart)  # runtime factice sans délai : 300 s d'attente à chaque lancement avant correction
      remplacer "$d/tests/sh-unit.sh" 's/^RT_DELAI_ARRET\[\$n\]=7$/&\nRT_DELAI_DEMARRAGE[$n]=25/'
      grep -q '^RT_DELAI_DEMARRAGE\[\$n\]=25$' "$d/tests/sh-unit.sh" || { echo "ERREUR : délai non posé ($t)" >&2; exit 1; } ;;
    degenerescence)  # le commentaire du test donnait la méthode de la correction
      remplacer "$d/tests/py-golden.sh" '/^# degen-rocm/,/la prend$/d'
      ! grep -q 'périodique' "$d/tests/py-golden.sh" || { echo "ERREUR : commentaire non retiré ($t)" >&2; exit 1; } ;;
  esac
  depart_git "$d"
  # Garde-fou : une tâche dont les tests passent déjà ne mesure rien.
  if verdict_tests "$t" "$d" "$PREP/$t.avant.log"; then
    echo "ERREUR : les tests de $t passent avant correction ($PREP/$t.avant.log)" >&2; exit 1
  fi
}

charger() {  # modèle : chargé par llama-swap avant le chronomètre
  curl -sf -m 900 "$URL/v1/chat/completions" -H 'Content-Type: application/json' \
    -d "{\"model\":\"$1\",\"messages\":[{\"role\":\"user\",\"content\":\"ok\"}],\"max_tokens\":1}" >/dev/null
}

stats_sessions() {  # dossier : requêtes, tokens générés, contexte maximal
  python3 -I - "$1" <<'PY'
import json, pathlib, sys
req = gen = ctx = 0
for f in pathlib.Path(sys.argv[1]).glob("*.jsonl"):
    for ligne in f.open(encoding="utf-8"):
        try:
            m = json.loads(ligne).get("message") or {}
        except ValueError:
            continue
        u = m.get("usage") if m.get("role") == "assistant" else None
        if u:
            req += 1
            gen += u.get("output", 0)
            ctx = max(ctx, u.get("input", 0) + u.get("cacheRead", 0) + u.get("output", 0))
print(req, gen, ctx)
PY
}

essai() {  # n tache cas
  local n="$1" t="$2" cas="$3" modele r d t0 mur rc verdict cle init req gen ctx nom
  modele="$(modele_gufo "$cas")"
  r="$RES/essais/$n-$t-$cas"
  d="$r/work"
  mkdir -p "$r/sessions"
  cp -a "$PREP/$t" "$d"
  echo "== $(date +%T) essai $n, $t, $cas"
  if ! charger "$modele"; then
    echo "   ÉCHEC du chargement de $modele" >&2
    printf '%s\t%s\t%s\tERREUR_CHARGEMENT\t0\t0\t0\t0\n' "$n" "$t" "$cas" >> "$TSV"
    ERREURS=$((ERREURS + 1)); return 0
  fi
  nom="qualite-$n-$t-$cas"
  t0="$(date +%s)"
  rc=0
  timeout -k 30 $((PI_GARDE + 120)) docker run --rm --init --name "$nom" --network host --user "$UID_GID" -e HOME=/tmp -e PI_CODING_AGENT_DIR=/tmp/pi/agent \
    -e MODEL="$modele" -e SERVER_URL="$URL" -e PI_THINKING="$PI_THINKING" \
    -e GARDE="$PI_GARDE" -e CONSIGNE="$(consigne "$t")" \
    -v "$d:/work" -v "$r/sessions:/sessions" "$IMAGE_PI" \
    sh -c 'cd /work && timeout -k 10 "$GARDE" pi -p --session-dir /sessions --provider local --model "$MODEL" ${PI_THINKING:+--thinking "$PI_THINKING"} "$CONSIGNE"' \
    >"$r/pi.out" 2>&1 || rc=$?
  mur=$(( $(date +%s) - t0 ))
  docker rm -f "$nom" >/dev/null 2>&1 || true
  ((rc == 130 || rc == 143)) && exit "$rc"
  init="$(git -C "$PREP/$t" rev-parse HEAD)"
  if ((rc == 124 || rc == 137)); then verdict=GARDE
  elif ((rc != 0)); then verdict="ERREUR_PI_$rc"; ERREURS=$((ERREURS + 1))
  elif [[ "$t" == revue ]]; then
    if [[ "$(git -C "$d" rev-parse HEAD)" != "$init" || -n "$(git -C "$d" status --porcelain -- . ':!REVUE.md')" ]]; then
      verdict=A_MODIFIE
    elif [[ -s "$d/REVUE.md" ]]; then
      verdict=A_NOTER
      cle="$(od -An -N4 -tx4 /dev/urandom | tr -d ' ')"
      cp "$d/REVUE.md" "$RES/revues/$cle.md"
      printf '%s\t%s\t%s\n' "$cle" "$cas" "$n" >> "$RES/revues/.cle.tsv"
    else verdict=SANS_REVUE
    fi
  elif ! { git -C "$d" diff --name-only "$init" -- ':(glob)**/tests/**' \
           && git -C "$d" ls-files --others --exclude-standard -- ':(glob)**/tests/**'; } >"$r/tests.modifies" 2>&1 \
       || [[ -s "$r/tests.modifies" ]]; then
    verdict=TESTS_MODIFIES
  elif verdict_tests "$t" "$d" "$r/verdict.log"; then verdict=PASS
  # Seconde exécution : les vieux arbres ont des tests instables (update-fork
  # de f340b3a^ sort parfois en SIGPIPE, 141), à ne pas compter au modèle.
  elif verdict_tests "$t" "$d" "$r/verdict2.log"; then verdict=PASS_RELANCE
  else verdict=FAIL
  fi
  git -C "$d" add -A -N >/dev/null 2>&1 || true
  git -C "$d" diff "$init" >"$r/correction.diff" 2>/dev/null || true
  read -r req gen ctx < <(stats_sessions "$r/sessions")
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$n" "$t" "$cas" "$verdict" "$mur" "$req" "$gen" "$ctx" >> "$TSV"
  echo "   $verdict, $mur s, $req requêtes, $gen tokens générés, contexte max $ctx"
}

echo "== $(date +%T) préparation des tâches (${TACHES[*]})"
for t in "${TACHES[@]}"; do preparer "$t"; done
if [[ "${PREPARER_SEUL:-0}" == 1 ]]; then echo "Tâches prêtes : $PREP"; exit 0; fi

fin() {
  if [[ -n "${GUFO_CONTENEUR:-}" ]]; then docker logs "$GUFO_CONTENEUR" >"$RES/gufo.log" 2>&1 || true; fi
  banc_fin
}
banc_init_env
trap fin EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
liberer
rm -rf -- "$CACHE_BANC"
banc --start "${CAS[0]}" >"$RES/lancement.log" 2>&1 \
  || { echo "ÉCHEC du démarrage du banc :" >&2; tail -25 "$RES/lancement.log" >&2; exit 1; }

if [[ "$ORDRE" == modele ]]; then
  for cas in "${CAS[@]}"; do
    for ((n = 1; n <= ESSAIS; n++)); do
      for t in "${TACHES[@]}"; do essai "$n" "$t" "$cas"; done
    done
  done
else
for ((n = 1; n <= ESSAIS; n++)); do
  ordre=("${CAS[@]}")
  if ((n % 2 == 0)); then
    ordre=(); for ((i = ${#CAS[@]} - 1; i >= 0; i--)); do ordre+=("${CAS[i]}"); done
  fi
  for t in "${TACHES[@]}"; do
    for cas in "${ordre[@]}"; do essai "$n" "$t" "$cas"; done
  done
done
fi

python3 -I - "$TSV" <<'PY'
import csv, statistics, sys
lignes = list(csv.DictReader(open(sys.argv[1], encoding="utf-8"), delimiter="\t"))
groupes = {}
for l in lignes:
    groupes.setdefault((l["tache"], l["cas"]), []).append(l)
print(f"\n{'tâche':16} {'cas':10} {'réussis':>8} {'mur médian':>11} {'requêtes':>9}  verdicts")
for (t, c), ls in groupes.items():
    ok = "-" if t == "revue" else sum(l["verdict"] in ("PASS", "PASS_RELANCE") for l in ls)
    mur = statistics.median(int(l["mur_s"]) for l in ls)
    req = statistics.median(int(l["requetes"]) for l in ls)
    print(f"{t:16} {c:10} {ok:>4}/{len(ls):<3} {mur:>9.0f} s {req:>9.0f}  {' '.join(l['verdict'] for l in ls)}")
PY
echo "Résultats : $RES (revues à noter à l'aveugle : $RES/revues, grille.md ; clé dans .cle.tsv)"
if ((ERREURS)); then echo "ÉCHEC : $ERREURS essai(s) en erreur de chargement ou de pi" >&2; exit 1; fi
