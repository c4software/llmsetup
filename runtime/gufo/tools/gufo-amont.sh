#!/usr/bin/env bash
# gufo-amont.sh - suivi de gufo en amont (gufo-org/gufo), en LECTURE SEULE.
#
# Rien n'est écrit, ni ici ni sur GitHub : uniquement des GET de l'API par
# `gh api` (gh connecté requis, portée read:packages pour les images). Chemin
# fixe et lecture seule : c'est ce script que l'agent lance (et que
# .claude/settings.local.json autorise) au lieu de commandes gh improvisées.
#
# Usage :
#   runtime/gufo/tools/gufo-amont.sh [etat]          releases et commits depuis la version
#                                       épinglée (7 jours si sa release est
#                                       introuvable), images publiées, état
#                                       des tickets suivis
#   runtime/gufo/tools/gufo-amont.sh ticket <n> [k]  ticket ou PR n : titre, état, corps et
#                                       ses k derniers commentaires (défaut tous) ;
#                                       pour une PR, aussi ses reviews et ses
#                                       commentaires de ligne
#   runtime/gufo/tools/gufo-amont.sh release [tag]   notes d'une release (défaut la dernière)
#   runtime/gufo/tools/gufo-amont.sh commits [date]  commits de la branche principale depuis
#                                       date (AAAA-MM-JJ, défaut : 7 jours)
#   runtime/gufo/tools/gufo-amont.sh images [n]      n dernières images gufo-runtime
#                                       taguées (défaut 10) ; les versions sans
#                                       tag (builds intermédiaires,
#                                       attestations), majoritaires, sont
#                                       écartées
#   runtime/gufo/tools/gufo-amont.sh diff <de> [à]   documentation changée entre deux
#                                       révisions (tag ou commit, à = dernière
#                                       release) : liste, puis le détail des
#                                       fichiers de réglage (CHANGELOG.md,
#                                       docs/cli.md, docs/install.md,
#                                       docs/internal/server.md et cache.md,
#                                       guides docs/models/*.md, et README,
#                                       QUALITY, EXPERIMENTS, BENCHMARKS de
#                                       docs/internal/models/*/). Chemins
#                                       amont depuis la 0.32.0 (#1090) ; les
#                                       anciens (docs/SERVER.md, docs/CLI.md,
#                                       docs/models/*/) restent pour comparer
#                                       des versions antérieures. L'API de
#                                       comparaison s'arrête à 300 fichiers,
#                                       atteints dès 0.38.1...0.39.0 : un
#                                       avertissement le dit (doc incomplète,
#                                       compléter sur GitHub). Puis les
#                                       fichiers de poids (02/12/2026) :
#                                       src/models/*/models.lock.json (ce que
#                                       télécharge `gufo model install`) et
#                                       artifacts/model-identities.json,
#                                       comparés par les arbres git des deux
#                                       révisions, sans cette limite, avec
#                                       leur diff
#
# Tickets suivis : les « | #NNN | » du tableau de la section « À surveiller »
# de docs/GUFO.md (et d'elle seule), seule liste à tenir ; les tickets ouverts
# par l'utilisateur gh connecté sont ajoutés. Dans l'état, une PR fermée dit si
# elle a été mergée, et le dernier commentaire est le vrai dernier même
# au-delà de 100 ; un ticket illisible (supprimé, transféré) n'arrête pas la
# liste ; une PR suivie montre aussi sa dernière review et son nombre de
# commentaires de ligne (une réponse de mainteneur peut n'être que là).
# Image épinglée : la ligne de runtime/gufo/IMAGE. Une version s'écrit avec
# ou sans son « v » (0.39.0 comme dans IMAGE, ou v0.39.0, le tag amont).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
REPO="gufo-org/gufo"
PAQUET="toolboxes%2Fgufo-runtime"
DOC="$SCRIPT_DIR/docs/GUFO.md"

command -v gh >/dev/null 2>&1 || { echo "ERREUR : gh introuvable" >&2; exit 2; }

_image_epinglee() { cat "$SCRIPT_DIR/runtime/gufo/IMAGE"; }

# _tag <version> : le tag amont (0.39.0 -> v0.39.0) ; un commit ou un tag
# déjà en v passe tel quel.
_tag() {
  if [[ "$1" =~ ^[0-9]+\.[0-9]+ ]]; then echo "v$1"; else echo "$1"; fi
}

# Nos tickets : ouverts seulement. Un ticket suivi qui se ferme reste visible
# (fermé) tant que sa ligne est dans le tableau de docs/GUFO.md, qui la retire.
_tickets_suivis() {
  local moi
  { sed -n '/^### À surveiller/,/^### /s/^| #\([0-9]\{1,\}\) |.*/\1/p' "$DOC"
    if moi="$(gh api user -q .login 2>/dev/null)"; then
      gh api "repos/$REPO/issues?creator=$moi&state=open&per_page=100" -q '.[].number' \
        || echo "AVERTISSEMENT : tickets ouverts de $moi illisibles, non ajoutés" >&2
    else
      echo "AVERTISSEMENT : gh api user en échec, nos tickets ouverts ne sont pas ajoutés" >&2
    fi
  } | sort -un
}

images() {
  gh api "orgs/gufo-org/packages/container/$PAQUET/versions?per_page=100" \
    -q "[.[] | select(.metadata.container.tags | length > 0)][0:${1:-10}][]"' | "\(.created_at)  \(.name[7:19])  \(.metadata.container.tags | join(","))"'
}

commits() {
  local depuis="${1:-$(date -d '7 days ago' +%F)}"
  gh api "repos/$REPO/commits?since=${depuis}T00:00:00Z&per_page=100" --paginate \
    -q '.[] | "\(.sha[0:7])  \(.commit.author.date[0:16])  \(.commit.message | split("\n")[0])"'
}

release() {
  if [[ -n "${1:-}" ]]; then
    gh release view "$(_tag "$1")" -R "$REPO"
  else
    gh release view -R "$REPO"
  fi
}

# _poids <révision> : « chemin sha » des fichiers de poids de cette révision.
_poids() {
  gh api "repos/$REPO/git/trees/$1?recursive=1" \
    -q '.tree[] | select(.path | test("(^|/)(models\\.lock|model-identities)\\.json$")) | "\(.path) \(.sha)"' \
    | sort
}

# _brut <révision> <chemin> : contenu du fichier à cette révision.
_brut() {
  gh api "repos/$REPO/contents/$2?ref=$1" -H "Accept: application/vnd.github.raw" 2>/dev/null || true
}

diff() {
  local de="${1:?révision de départ (tag ou commit)}" a="${2:-}" f s1 s2 n=0
  [[ -n "$a" ]] || a="$(gh release view -R "$REPO" --json tagName -q .tagName)"
  de="$(_tag "$de")"; a="$(_tag "$a")"
  echo "== Documentation changée, $de...$a"
  # Un seul appel : avertissement de troncature, liste, puis détail.
  gh api "repos/$REPO/compare/$de...$a" -q '
    (if (.files | length) >= 300 then
       "ATTENTION : \(.files | length) fichiers, la comparaison de l API est tronquée à 300 : la liste et le détail ci-dessous peuvent manquer des fichiers (voir le CHANGELOG et GitHub)\n"
     else empty end),
    (.files[] | select(.filename | test("\\.md$"))
      | "\(.status)  \(.filename)  +\(.additions) -\(.deletions)"),
    "",
    (.files[] | select(.filename | test("^(docs/SERVER|docs/CLI|CHANGELOG)\\.md$|^docs/models/[^/]+/(README|QUALITY|EXPERIMENTS)\\.md$|^docs/(cli|install)\\.md$|^docs/internal/(server|cache)\\.md$|^docs/models/[^/]+\\.md$|^docs/internal/models/[^/]+/(README|QUALITY|EXPERIMENTS|BENCHMARKS)\\.md$"))
      | "######## \(.filename)\n\(if .patch then .patch
          elif .status == "renamed" then "(renommé depuis \(.previous_filename), contenu inchangé)"
          else "(diff trop gros, voir GitHub)" end)\n")'
  echo "== Fichiers de poids changés, $de...$a (arbres git, sans limite)"
  while read -r f s1 s2; do
    if [[ "$s1" == "$s2" ]]; then continue; fi
    n=$((n + 1))
    if [[ "$s1" == - ]]; then echo "######## ajouté  $f"
    elif [[ "$s2" == - ]]; then echo "######## retiré  $f"
    else echo "######## changé  $f"
    fi
    # Le côté absent (ajouté, retiré) reste vide : gh écrirait le 404 sur stdout.
    command diff -u --label "$de" --label "$a" \
      <(if [[ "$s1" != - ]]; then _brut "$de" "$f"; fi) \
      <(if [[ "$s2" != - ]]; then _brut "$a" "$f"; fi) || true
    echo
  done < <(join -a1 -a2 -e - -o 0,1.2,2.2 <(_poids "$de") <(_poids "$a"))
  if ((n == 0)); then echo "aucun"; fi
}

ticket() {
  local n="${1:?numéro de ticket}" k="${2:-0}"
  [[ "$n" =~ ^[0-9]+$ && "$k" =~ ^[0-9]+$ ]] \
    || { echo "ERREUR : ticket <numéro> [nombre de commentaires], entiers attendus" >&2; exit 2; }
  gh api "repos/$REPO/issues/$n" \
    -q '"#\(.number) \(.state) \(if .pull_request then "(PR" + (if .pull_request.merged_at then ", mergée " + .pull_request.merged_at[0:10] else "" end) + ")" else "" end) par \(.user.login), \(.created_at[0:10])\n\(.title)\nétiquettes : \([.labels[].name] | join(", "))\n\n\(.body // "")"'
  echo
  gh api "repos/$REPO/issues/$n/comments?per_page=100" --paginate \
    -q '.[] | "──── \(.user.login) \(.created_at[0:16])\n\(.body)\n"' \
    | if ((k > 0)); then awk -v k="$k" '
        /^──── /{ n++ } { l[n] = l[n] $0 "\n" }
        END { for (i = (n > k ? n - k + 1 : 1); i <= n; i++) printf "%s", l[i] }'
      else cat; fi
  # Une PR : les reviews (une réponse de mainteneur peut n'être que là) et
  # les commentaires de ligne, qui ne sont pas des commentaires du ticket.
  local est_pr
  est_pr="$(gh api "repos/$REPO/issues/$n" -q '.pull_request != null')"
  if [[ "$est_pr" == true ]]; then
    echo "════ reviews"
    gh api "repos/$REPO/pulls/$n/reviews?per_page=100" --paginate \
      -q '.[] | "──── \(.user.login) \(.state) \(.submitted_at[0:16])\n\(.body // "")\n"' 2>/dev/null \
      || echo "(reviews illisibles)"
    echo "════ commentaires de ligne"
    gh api "repos/$REPO/pulls/$n/comments?per_page=100" --paginate \
      -q '.[] | "──── \(.user.login) \(.created_at[0:16]) \(.path):\(.line // .original_line // "?")\n\(.body)\n"' 2>/dev/null \
      || echo "(commentaires de ligne illisibles)"
  fi
}

etat() {
  local img n tag date_ep
  img="$(_image_epinglee)"
  tag="$(_tag "${img##*:}")"
  date_ep="$(gh release view "$tag" -R "$REPO" --json publishedAt -q '.publishedAt[0:10]' 2>/dev/null || true)"
  # Toutes les releases jusqu'à l'épinglée comprise (au plus 30) : un retard
  # de plus de 5 versions était tronqué.
  echo "== Releases jusqu'à l'épinglée ($tag)"
  # awk lit tout (pas d'exit : gh recevrait SIGPIPE, fatal sous pipefail) et
  # compare la colonne du tag comme texte (les « . » d'une regex valent tout).
  gh release list -R "$REPO" -L 30 | awk -F'\t' -v t="$tag" '!f { print } $3 == t { f = 1 }'
  echo
  echo "== Images gufo-runtime taguées (épinglée : ${img##*/})"
  # Un 403 (portée read:packages absente) n'arrête plus l'état.
  images 6 || echo "(images illisibles : portée read:packages du jeton gh ?)"
  echo
  if [[ -n "$date_ep" ]]; then
    echo "== Commits depuis la release épinglée ($tag, $date_ep)"
    commits "$date_ep"
  else
    echo "== Commits des 7 derniers jours (release $tag introuvable)"
    commits
  fi
  echo
  echo "== Tickets suivis (docs/GUFO.md + les nôtres) : état, maj, commentaires, dernier auteur"
  local ligne nb pr
  for n in $(_tickets_suivis); do
    # « nombre de commentaires<TAB>PR ou non<TAB>ligne affichée » ; une PR dit
    # si elle est mergée.
    if ! ligne="$(gh api "repos/$REPO/issues/$n" -q '"\(.comments)\t\(.pull_request != null)\t#\(.number)  \(.state)\(if .pull_request then (if .pull_request.merged_at then " (PR mergée)" else " (PR)" end) else "" end)  \(.updated_at[0:16])  \(.comments) comm.  \(.title[0:90])"' 2>/dev/null)"; then
      echo "#$n  illisible (supprimé, transféré ou droits ?)"
      continue
    fi
    nb="${ligne%%$'\t'*}"; ligne="${ligne#*$'\t'}"
    pr="${ligne%%$'\t'*}"; ligne="${ligne#*$'\t'}"
    echo "$ligne"
    # Dernier commentaire : sur la dernière page de 100, pas sur la première.
    if ((nb > 0)); then
      gh api "repos/$REPO/issues/$n/comments?per_page=100&page=$(( (nb + 99) / 100 ))" \
        -q 'if length > 0 then "        dernier : \(.[-1].user.login) \(.[-1].created_at[0:16])" else empty end' \
        || echo "        dernier : illisible"
    fi
    if [[ "$pr" == true ]]; then
      gh api "repos/$REPO/pulls/$n/reviews?per_page=100" \
        -q 'if length > 0 then "        review : \(length), dernière \(.[-1].user.login) \(.[-1].state) \(.[-1].submitted_at[0:16])" else empty end' 2>/dev/null \
        || echo "        review : illisible"
      gh api "repos/$REPO/pulls/$n/comments?per_page=100" \
        -q 'if length > 0 then "        commentaires de ligne : \(length)\(if length == 100 then " ou plus" else "" end), dernier \(.[-1].user.login) \(.[-1].created_at[0:16])" else empty end' 2>/dev/null \
        || echo "        commentaires de ligne : illisibles"
    fi
  done
}

cmd="${1:-etat}"; shift || true
case "$cmd" in
  etat|ticket|release|commits|images|diff) "$cmd" "$@" ;;
  *) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//' >&2; exit 2 ;;
esac
