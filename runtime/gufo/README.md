# Runtime gufo : gufo derrière llama-swap, et ses bancs

> Runtime du dépôt ([contrat](../CONTRAT.md)) ; ce dossier s'appelait
> `runtime-gufo/` jusqu'au découpage du 09/10/2026. **Les chemins cités sont
> relatifs à ce dossier**, sauf `docs/`, `prompts/`, `bench-agentic/` et
> `tools/gufo-media.ts`, à la racine du dépôt. « Le service », dans ce
> document, est le runtime
> [`llama-cpp-rocm-strix`](../llama-cpp-rocm-strix/README.md).

[gufo](https://github.com/gufo-org/gufo) est un moteur HIP spécialisé
Strix Halo, évalué contre le service le 24/09/2026 : verdict, paramètres et
tickets amont dans [`docs/GUFO.md`](../../docs/GUFO.md), mesures datées dans
[`docs/HISTORIQUE-GUFO.md`](../../docs/HISTORIQUE-GUFO.md). En
résumé : bien configuré, il fait le même travail agentique en 30 % de temps
en moins sur le 27B et Flash-Next, mais il ne sert qu'un modèle par
processus et n'accepte que ses propres GGUF. Il ne s'intègre pas au routeur
du service : c'est un runtime à part, qui **prend le port** `:8009` quand on
y bascule, les deux étant exclusifs.

## Mise en route, depuis un clone

Sur la machine du service (silentchuck), un Strix Halo (gfx1151) : l'image
et ses noyaux HIP ne visent que lui. Prérequis : ceux du README racine
(docker activé au boot, groupes `docker`, `render` et `video`), plus le CLI
`hf` de Hugging Face, dont `download.sh` se sert pour les voix et l'encodeur
Heretic (le reste passe par `gufo model install`, dans l'image).
L'installation se fait sans basculer (`LLM_RUNTIME=gufo` vise ce runtime
pour une commande), le service continuant de tourner :

```bash
export LLM_RUNTIME=gufo                # pour les --setup qui suivent
./setup-llm.sh --setup image           # l'image de gufo (8,3 Go)
./setup-llm.sh --setup flashnext       # Flash-Next UD-Q4_K_XL, tête MTP et mmproj (115 Go)
./setup-llm.sh --setup 27b             # Qwen3.8-27B (déjà là si le service est installé), drafter DFlash 2 Q4_K_M et mmproj
./setup-llm.sh --setup deepseek        # DeepSeek IQ2XXS + DSpark (93 Go), si voulu
./setup-llm.sh --setup inkling         # Inkling 2 Mini UD-Q4_K_XL + DFlash2 et mmproj (18,6 Go), si voulu
./setup-llm.sh --setup tts             # synthèse vocale, trois variantes (13,5 Go), si voulu
./setup-llm.sh --setup asr             # transcription (4,7 Go), si voulu
./setup-llm.sh --setup qwen-image      # génération d'images (33 Go, licence non commerciale), si voulu
./setup-llm.sh --setup qwen-image-heretic  # son encodeur « abliterated » (16,3 Go), la variante 40 étapes servie
./setup-llm.sh --setup qwen-image-turbo    # Qwen-Image-2.1-Turbo, 8 étapes (32,5 Go, même licence), si voulu
./setup-llm.sh --setup qwen-image-turbo-heretic  # le même encodeur monté sur Turbo, la variante Turbo servie
unset LLM_RUNTIME
./setup-llm.sh --runtime gufo          # BASCULE : arrête le service, démarre gufo (Flash-Next préchargé)
./setup-llm.sh --runtime gufo 27b      # la même, 27B préchargé
./setup-llm.sh --restart deepseek      # change le modèle préchargé ; sans argument, garde celui en place
./setup-llm.sh --runtime llama-cpp-rocm-strix   # retour au service
```

Pour un essai sans rien mémoriser : `LLM_RUNTIME=gufo ./setup-llm.sh --start`
arrête le service et lance gufo, `./setup-llm.sh --start` reprend le service.

### Ce que fait le démarrage

`--runtime gufo`, `--start` et `--restart` passent par le pilotage commun
(`lib/svc.sh`) et les fonctions de `runtime.sh`, dans cet ordre :

1. **Vérification, avant de toucher à quoi que ce soit** (`rt_gufo_check`) :
   docker présent, `docker-compose.yml` du dépôt présent, image de `IMAGE`
   présente (sinon le message renvoie à `--setup image`), gid numériques de
   `render` et `video`. Avec `--runtime`, si le démarrage échoue ensuite,
   l'ancien runtime est remis.
2. **Les dossiers** que le compose monte (`GUFO_DATA`, le cache disque et ses
   sous-dossiers par modèle), créés pour ne pas l'être en root par docker ;
   puis **le `.env`**, généré dans `~/llm/gufo-test/.env` (jamais à éditer :
   réécrit à chaque démarrage), avec le modèle préchargé et le chemin de la
   configuration llama-swap (`GUFO_SWAP_CONFIG` : `gufo-llama-swap.yaml` du
   dépôt, une copie pour les bancs). `--restart` vérifie l'étape 1 et calcule
   ce `.env` AVANT d'arrêter quoi que ce soit (depuis le 02/12/2026) : un
   modèle inconnu ou une image absente laissent le service en marche.
3. **`docker compose up`** de ce compose : il construit l'image « routeur »
   (`Dockerfile.routeur` : l'image de gufo plus le binaire llama-swap épinglé
   par SHA-256) ; llama-swap écoute sur `:8009` et lance gufo selon
   `gufo-llama-swap.yaml`.
4. **Attente** de `/health` de llama-swap, puis du chargement du modèle
   préchargé (Flash-Next par défaut, environ 100 s à froid). Un conteneur
   sorti, ou relancé en boucle par docker (configuration invalide), fait
   échouer l'attente tout de suite, sans attendre les 600 s.
5. **Au redémarrage de la machine**, docker relance le dernier runtime
   démarré (`restart: unless-stopped`) ; l'autre, arrêté volontairement par
   le pilotage, ne repart pas. L'arrêt laisse 180 s à gufo avant SIGKILL
   (`stop_grace_period`, `RT_DELAI_ARRET[gufo]`), pour une écriture du cache
   disque en cours. Le conteneur tourne sans capability ni élévation
   (`cap_drop: ALL`, `no-new-privileges`), journaux tournants (5 x 50 Mo).

La version de gufo ne bouge jamais seule : éditer la ligne de `IMAGE`, puis
`--setup image` et `--restart` (checklist de `docs/GUFO.md`).

gufo démarre **toujours derrière llama-swap** (la voie que gufo recommande) :
le client choisit `qwen3.8-27b`, `qwen3.8-flash-next`, `deepseek-v4-flash`
ou `inkling-2-mini` (depuis gufo 0.37.0, mesuré le 26/11 et le 02/12/2026) par le champ `model`, comme avec le routeur du service, et llama-swap arrête
un gufo pour lancer l'autre. Un seul modèle est chargé à la fois (aucune
paire ne tient dans 124 Gio) ; l'argument de `--start` ne choisit que le
modèle préchargé (Flash-Next par défaut). Mesuré sur bigchuck le
25/09/2026, entre le 27B et Flash-Next : bascule vers le 27B 64,6 s, retour vers Flash-Next 31,4 s,
relais sans coût (décode vu du client 47,4 t/s contre 47,6 mesurés par
gufo). Les clients agentiques doivent faire pointer tous leurs rôles
(principal et tâches annexes, le « Haiku » de Claude Code) sur le même
modèle, sinon chaque requête annexe déclenche une bascule.

Au-delà du texte, le même llama-swap sert les autres modèles de gufo, sous
les routes OpenAI habituelles :

| Modèle (`model`) | Route | Chargement |
|---|---|---|
| `qwen3-tts-12hz-1.7b-customvoice`, `-voice-design`, `-base` | `/v1/audio/speech`, `/v1/audio/voices` | groupe « voix » : une variante à la fois, À CÔTÉ du modèle de texte, jamais déchargée par lui ni sur inactivité (ttl retiré le 25/10/2026) |
| `qwen3-asr-1.7b` | `/v1/audio/transcriptions` | groupe « transcription » : à côté de tout, jamais déchargé par un autre modèle ; déchargé après 60 s sans requête (gufo-org/gufo#272) |
| `Qwen-Image-2.1-heretic` (encodeur de texte « abliterated »), `Qwen-Image-2.1-Turbo-heretic` (8 étapes, `steps` absent ou 8, même encodeur) | `/v1/images/generations`, `/v1/images/edits` | groupe « gros » avec les LLM : une image décharge le LLM en cours, et l'inverse |

Le flux WebSocket de la synthèse (`/v1/audio/speech/stream`) n'est pas une
route de llama-swap : `/upstream/<modèle>/v1/audio/speech/stream`. Mesuré le
25/09/2026 : synthèse 2,5 fois le temps réel, transcription fidèle en 3 s,
image 1024² en 90 s ; Flash-Next, voix et transcription ensemble laissent
14 Gio libres (détail dans `docs/HISTORIQUE-GUFO.md`).

Par le proxy (`http://llmproxy`), les mêmes modèles sont préfixés
`silentchuck/` (`bigchuck/` avant le 09/10/2026) ; pour pi et omp, `tools/gufo-media.ts` (racine du dépôt) ajoute les outils
`image_generation` et `parler`.

Le 27B tourne avec les fichiers du parc, que ce runtime partage avec le
service (liens en dur, même inode) : `--setup 27b` ne retélécharge rien
s'ils sont là.
`./setup-llm.sh --status` dit qui tient le port, `--requetes` suit les
requêtes de gufo, `--routeur-build` construit l'image du routeur sans rien
lancer (les bancs, pour ne pas chronométrer ce build dans un chargement).

## Le dossier

| Fichier | Rôle |
|---|---|
| `runtime.sh` | Le runtime vu par le pilotage (contrat) : déclarations, `.env` généré, fonctions `rt_gufo_*` ; l'ancien module gufo de `lib/` |
| `docker-compose.yml` | Le conteneur, versionné : image gufo + llama-swap, périphériques GPU, utilisateur de l'hôte, volumes, `restart: ${GUFO_RESTART}`. Aucune valeur machine : tout vient du `.env` |
| `Dockerfile.routeur` | L'image : celle de gufo plus le binaire llama-swap, épinglé par version et SHA-256 ; construite par compose |
| `IMAGE` | L'image de gufo épinglée, une ligne (`ghcr.io/gufo-org/toolboxes/gufo-runtime:<version>`) : SEUL endroit à éditer pour changer de version. Défaut de `GUFO_IMAGE` pour `runtime.sh`, `download.sh`, `bench/remesure.sh` et `tools/gufo-amont.sh` ; `Dockerfile.routeur` la reçoit du `.env` |
| `gufo-llama-swap.yaml` | La SEULE description des lignes de commande de gufo, modèle par modèle, versionnée, sans valeur machine (`${env.VAR}`) : réglages et leur origine, groupe exclusif, préchargement |
| `download.sh image\|27b\|flashnext\|deepseek\|inkling\|tts\|asr\|qwen-image\|qwen-image-heretic\|qwen-image-turbo\|qwen-image-turbo-heretic\|all` | Image et poids de gufo (`./setup-llm.sh --setup <quoi>`). Depuis le 17/11/2026, 27B, Flash-Next, DeepSeek, Inkling 2 Mini (depuis le 26/11/2026), transcription et Qwen-Image par `gufo model install` (révisions et SHA-256 de l'extension de l'image épinglée), dans `MODELS_BASE/gufo/models/<id>` ; les fichiers déjà présents sont repris par liens en dur, sans téléchargement ; la cible du 27B, la tête MTP et le mmproj de Flash-Next, partagés avec le service, y sont reliés en dur aux chemins du parc. Voix et encodeur Heretic en `hf download` |
| `bench/run.sh gufo\|llama <cas>...` | Banc HTTP (`bench/mesure.py`) : justesse, `--bench`, `spec-refactor`, prefill long avec aiguille, cache au tour 2. Justesse jugée sur la réponse seule depuis le 02/12/2026 (le code trouvé seulement dans la réflexion est KO, noté), `cache_t2` KO sans token repris ; un sanity faux arrête les mesures du cas, `run.sh` sort alors en 3 ; étiquette des lignes `gufo-<cas><suffixe>@<version>` ; un cas qui ne démarre pas fait sortir en erreur à la fin. `GUFO_IMAGE` et `GUFO_PRECHARGE` ne valent que pour le banc, jamais pour le service relancé (de même pour `agentic.sh`, `remesure.sh`, `table-ngram.sh`) |
| `bench/agentic.sh gufo\|llama <cas>...` | Boucle pi de `bench-agentic/`, contre gufo ou le service, sans toucher `logs/` ; cache disque du banc vidé avant chaque cas (`CACHE_CHAUD=1` pour le garder) |
| `tools/gufo-amont.sh` | Suivi de gufo en amont, en lecture seule (`gh api`) : releases, images publiées, commits, état des tickets suivis (PR mergée ou non, vrai dernier commentaire) ; `ticket <n> [k]`, `diff <de> [à]` (doc, avec un avertissement quand l'API tronque à 300 fichiers, puis les `models.lock.json` et `model-identities.json` changés, par les arbres git, avec leur diff), `release [tag]`, `commits [date]`, `images [n]`. À la racine (`tools/`) avant le 09/10/2026 : **une autorisation locale sur l'ancien chemin (`.claude/settings.local.json`) est à mettre à jour** |
| `tests/sh-unit.sh` | Tests du runtime, sans GPU ni démon (aussi lancés par `./tests/sh-unit.sh` à la racine) |
| `bench/remesure.sh [cas...]` | Remesure après une montée de version (checklist de `docs/GUFO.md`) : `run.sh` puis `agentic.sh` sur gufo (défaut 27b flashnext), `SANS_CACHE=1` pour la même boucle sans `--cache-disk` (sur une copie de `gufo-llama-swap.yaml`, `GUFO_DATA/banc-sans-cache.yaml` ; le fichier versionné n'est jamais modifié, de même que pour le `-v` de `DEBUG=1` d'`agentic.sh`, posé dans `GUFO_DATA/banc-debug.yaml`), journaux agentiques rangés dans `resultats/agentic/<date-heure>-<version>/` (l'heure depuis le 02/12/2026) (`avant/`, `avec-cache/`, `sans-cache/`), bilan par `bench/journal.py`, runtime d'usage réel (gufo ou le service) relancé une fois à la fin s'il tournait, par le trap de sortie (donc aussi sur erreur ou Ctrl-C) ; sortie en erreur si un cas n'a pas démarré ; arrêt en code 3 avant la boucle agentique si le sanity du banc HTTP est faux |
| `bench/capture.py <sortie.jsonl> [port]` | Relais d'enregistrement : écoute sur `:8019`, transmet à `:8009` et garde le corps de chaque requête JSON (les autres sont relayées sans être gardées), pour avoir l'enveloppe exacte d'un client (prompt système, outils, paramètres) |
| `bench/rejeu.py <session> <motif> <N> <sortie> <bras>...` | Rejoue N fois par bras la requête qu'une session pi envoie après un résultat d'outil donné, avec l'enveloppe capturée (`nom=capture.jsonl[,champ=valeur...]`, par exemple `presence_penalty=0.0` ou `reasoning_effort=low`), bras alternés ; décompte par bras des outils appelés (tous, joints par `+`), du texte émis et du `newText` (`docs/HISTORIQUE-GUFO.md`, gufo#388) |
| `bench/table-ngram.sh <table>...` | Variantes de la table n-gram (engram) de Flash-Next UD-Q4_K_XL (`iq4_nl` livrée, `q8_0`, `bf16` sans perte, publiées par Unsloth dans `engram/` de la révision d96201) : chaque table posée à la place du shard 4/4 (téléchargée, vérifiée par SHA-256, numérotée par `set_split.py`), une collecte `run.sh` (`MESURE=divergence`) par table, comparaison à la première ; shard d'origine restauré par trap, runtime d'usage réel relancé s'il tournait. Collectes dans `resultats/divergence/<date-heure>-<version>/`, bilan dans `resultats/divergence.tsv`. Conseillé : `bf16 bf16 q8_0 iq4_nl`. `MESURE=agentique` : la boucle pi à la place, cache froid puis chaud par table (`resultats/agentic/<date-heure>-<version>-ngram/`), conseillé `iq4_nl q8_0 bf16` |
| `bench/divergence.py collecte\|compare …` | Collecte : jeu `prompts/divergence.txt` en glouton, 256 tokens, 20 meilleurs logprobs par token, sans cache (`cache_persist: false` et, depuis le 02/12/2026, `cache_prompt: false` : sans lui la requête relisait les points de reprise du disque). Compare à une référence, tant que le contexte est le même : prompts identiques, préfixe identique moyen, KL par token sur le top 20 (moyenne, 99e centile, max), écart top-1/top-2 aux divergences ; arrêt sur une réponse sans logprobs, réponses dégénérées signalées. Référence : `tests/fixtures/divergence-*.jsonl` et `divergence.attendu` (valeurs calculées à la main) |
| `bench/journal.py <journal>...` | Bilan d'un journal gufo : sources du cache et ratés, prompt repris, temps en prefill et en décode, premier token des petites requêtes, acceptance, points de reprise écrits ou refusés ; « ATTENTION » si le journal trahit un client étranger (`queue_depth` > 1, plusieurs modèles) ou une erreur (statut autre que 200). Références : `tests/fixtures/journal.*` et `journal-etranger.*`, vérifiés par `tests/sh-unit.sh` |

Le `.env` est généré à chaque `--start` (contenu par `runtime.sh`, écriture par le pilotage) dans
`GUFO_DATA`, comme celui du service dans `~/models`. Il porte `COMPOSE_FILE`
et le modèle préchargé, d'où l'usage à la main :

```bash
cd ~/llm/gufo-test && docker compose ps     # ou logs -f
```

Noms exposés par gufo : `qwen3.8-27b`, `qwen3.8-flash-next`, `deepseek-v4-flash`
ou `inkling-2-mini`, plus les voix, la transcription et l'image (via le
proxy : `silentchuck/<nom>`), distinct des sections du service.

## Où vont les données

Les poids propres à gufo (`--setup <quoi>`) vont avec le parc, dans
`~/models/gufo` (`MODELS_BASE/gufo`), depuis le 09/10/2026 : un seul dossier
de modèles à copier d'une machine à l'autre (en gardant les liens en dur,
`cp -a` ou `rsync -H`). Depuis le 17/11/2026, ceux que gufo propose sont
dans son sous-dossier `models/` (`GUFO_MODELS_DIR` de `gufo model`, blobs
nommés par leur SHA-256 et `installed.json`). Le `--cleanup` du service
épargne ce dossier parce que ce runtime le **réserve** (`RT_PARC_RESERVE`,
contrat) : aucun de ses modèles ne le référence, il le verrait sinon orphelin. Avant cette date ils étaient dans `GUFO_DATA/models`.

Le cache disque de gufo (16 Gio au plus par modèle, chacun dans son
sous-dossier : `flash-next/` depuis gufo 0.14.0, où Flash-Next ne partage
plus son dossier, puis le 27B, DeepSeek et Inkling) est dans `GUFO_CACHE`, par défaut
`~/.local/state/llm-setup/gufo-cache`, à côté de celui du service
(`GUFO_DATA/cache` avant le 09/10/2026). Il se reconstruit seul : inutile de
le copier d'une machine à l'autre.

Le reste est hors du dépôt et hors de `~/models`, dans `GUFO_DATA`, par
défaut `~/llm/gufo-test` :

- `.env` (usage réel) et `banc.env` (bancs) : générés ;
- `cache-banc/` : cache disque des bancs depuis le 02/12/2026 (`GUFO_CACHE`
  posé par `run.sh` et `agentic.sh`), jamais celui de l'usage réel ; vidé
  par `agentic.sh` avant chaque cas, sauf `CACHE_CHAUD=1` ;
- `banc-debug.yaml`, `banc-sans-cache.yaml` : copies de la configuration
  llama-swap pour les bancs ;
- `resultats/` : sorties des bancs ; un démarrage raté laisse son
  diagnostic dans `<étiquette>.echec.log`, jamais dans `<étiquette>.log`.

Variables : `GUFO_DATA`, `GUFO_CACHE`, `MODELS_BASE` (téléchargement seul), `GUFO_IMAGE`, `GUFO_SESSIONS` (27B, DeepSeek et
Inkling, défaut 2 ; `SESSIONS` pour les bancs, défaut 1), `GUFO_SESSIONS_FLASHNEXT`
(défaut 3 ; `SESSIONS` aussi pour les bancs), `PASSES` (banc agentique). Les bancs posent
eux-mêmes `GUFO_PROJET=gufo-banc`, `GUFO_CONTENEUR=gufo-banc`,
`GUFO_RESTART=no` et leur `.env`.

## Règles

- Un seul runtime à la fois sur `:8009` : démarrer l'un arrête l'autre
  (pilotage générique, plus de refus de `--start`). Le dernier lancé repart
  seul au démarrage de la machine.
- Les bancs arrêtent le runtime d'usage réel au départ (gufo ou le service)
  et le relancent à la fin **s'il tournait** (`--en-marche`) ; sur une
  machine où rien ne servait, ils ne relancent rien.
- Sur une machine qui ne sert que gufo, en faire le runtime actif une fois
  (`./setup-llm.sh --runtime gufo`) : sans `runtime.conf`, les commandes
  visent le service.
- Garder la configuration de gufo stable : la changer (`GUFO_SESSIONS`…) rend
  son cache disque inutilisable.
- `stop` et `stop_sequences` : gérés par gufo depuis le 25/09/2026
  (gufo-org/gufo#260), transmis tels quels ; llama-swap ne les retire plus.
- Modifier `gufo-llama-swap.yaml` demande un `--restart` (lu au
  démarrage) ; `tests/sh-unit.sh` en vérifie la cohérence (noms, `stop` transmis,
  groupe exclusif).
