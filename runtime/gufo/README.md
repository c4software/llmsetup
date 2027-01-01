# Runtime gufo : gufo derrière llama-swap, et ses bancs

> Runtime du dépôt ([contrat](../CONTRAT.md)). **Les chemins cités sont
> relatifs à ce dossier**, sauf `docs/`, `prompts/`, `bench-agentic/` et
> `tools/gufo-media.ts`, à la racine du dépôt. « Le service », dans ce
> document, est le runtime
> [`llama-cpp-rocm-strix`](../llama-cpp-rocm-strix/README.md).

[gufo](https://github.com/gufo-org/gufo) est un moteur HIP spécialisé Strix
Halo, évalué contre le service le 24/09/2026 : verdict, paramètres et tickets
amont dans [`docs/GUFO.md`](../../docs/GUFO.md), mesures datées dans
[`docs/HISTORIQUE-GUFO.md`](../../docs/HISTORIQUE-GUFO.md). En résumé : bien
configuré, il fait le même travail agentique en 30 % de temps en moins sur le
27B et Flash-Next, mais il ne sert qu'un modèle par processus et n'accepte que
ses propres GGUF. C'est un runtime à part, qui **prend le port** `:8009` quand
on y bascule, les deux étant exclusifs.

## Mise en route, depuis un clone

Sur la machine du service (silentchuck), un Strix Halo (gfx1151) : l'image et
ses noyaux HIP ne visent que lui. Prérequis : ceux du README racine (docker
activé au boot, groupes `docker`, `render` et `video`), plus le CLI `hf` de
Hugging Face, dont `download.sh` se sert pour les voix et l'encodeur Heretic
(le reste passe par `gufo model install`, dans l'image). L'installation se fait
sans basculer (`LLM_RUNTIME=gufo` vise ce runtime pour une commande), le
service continuant de tourner :

```bash
export LLM_RUNTIME=gufo                # pour les --setup qui suivent
./setup-llm.sh --setup image           # l'image de gufo (8,3 Go)
./setup-llm.sh --setup flashnext       # Flash-Next UD-Q4_K_XL, drafter DFlash2, mmproj et tête MTP (115 Go)
./setup-llm.sh --setup 27b             # Qwen3.8-27B (déjà là si le service est installé), drafter DFlash 2 Q4_K_M et mmproj
./setup-llm.sh --setup 27blora         # LoRA think-pi-adapted (319 Mo) pour coder sous pi, en plus de 27b, si voulu
./setup-llm.sh --setup inkling         # Inkling 2 Mini UD-Q4_K_XL + DFlash2 et mmproj (18,6 Go), si voulu
./setup-llm.sh --setup qwen4           # Qwen4-35B-A3B UD-Q4_K_XL (tête MTP incluse), drafter DFlash2 et mmproj (37,4 Go), si voulu
./setup-llm.sh --setup qwen4omp        # LoRA omp-v3 (50 Mo) pour coder sous omp ou pi, en plus de qwen4, si voulu
./setup-llm.sh --setup qwen4q8         # le même en UD-Q8_K_XL (63,4 Go), servi à côté du Q4, si voulu
./setup-llm.sh --setup nemochonk       # NemoChonk-Nano-95B-A7B UD-Q4_K_XL, tête MTP et mmproj (~57 Go), si voulu
./setup-llm.sh --setup nemochonklora   # LoRA pi-adapted (34 Mo) pour NemoChonk sous pi, en plus de nemochonk, si voulu
./setup-llm.sh --setup deepseek        # DeepSeek V4.1 Flash 1214 UD-IQ2_XXS (table Engram comprise), DSpark et mmproj (306,4 Go), si voulu
./setup-llm.sh --setup tts             # synthèse vocale, trois variantes (13,5 Go), si voulu
./setup-llm.sh --setup asr             # transcription (4,7 Go), si voulu
./setup-llm.sh --setup qwen-image      # génération d'images (33 Go, licence non commerciale), si voulu
./setup-llm.sh --setup qwen-image-heretic  # son encodeur « abliterated » (16,3 Go), la variante 40 étapes servie
./setup-llm.sh --setup qwen-image-turbo    # Qwen-Image-2.1-Turbo, 8 étapes (32,5 Go, même licence), si voulu
./setup-llm.sh --setup qwen-image-turbo-heretic  # le même encodeur monté sur Turbo, la variante Turbo servie
./setup-llm.sh --setup yue2            # YuE2 3B, génération de musique (7,8 Go, poids CC BY-NC 4.0), si voulu
./setup-llm.sh --setup clef2           # Clef-2 Q4_K_M, modèle de décision, et mmproj (33,9 Go), si voulu
unset LLM_RUNTIME
./setup-llm.sh --runtime gufo          # BASCULE : arrête le service, démarre gufo (Flash-Next préchargé)
./setup-llm.sh --runtime gufo 27b      # la même, 27B préchargé
./setup-llm.sh --restart inkling       # change le modèle préchargé ; sans argument, garde celui en place
./setup-llm.sh --runtime llama-cpp-rocm-strix   # retour au service
```

Pour un essai sans rien mémoriser : `LLM_RUNTIME=gufo ./setup-llm.sh --start`
arrête le service et lance gufo, `./setup-llm.sh --start` reprend le service.

Le démarrage passe par le pilotage commun (`lib/svc.sh`,
[contrat](../CONTRAT.md)) et `runtime.sh` : vérifications préalables
(`rt_gufo_check`), création des dossiers montés, génération du `.env`,
`docker compose up` (`docker-compose.yml` et `Dockerfile.routeur`), attente de
`/health` puis du modèle préchargé. La version de gufo ne bouge jamais seule :
éditer la ligne de `IMAGE`, puis `--setup image` et `--restart` (checklist de
`docs/GUFO.md`).

### Modèles servis

gufo démarre **toujours derrière llama-swap** (la voie que gufo recommande) :
le client choisit `qwen3.8-27b`, `qwen3.8-27b-lora`, `qwen3.8-flash-next`,
`inkling-2-mini`, `qwen4-35b-a3b`, `code-qwen4-35b-a3b-lora-high`, `qwen4-35b-a3b-q8`, `nemochonk-nano-95b-a7b`, `nemochonk-nano-95b-a7b-lora`
ou `deepseek-v4.1-flash`
(experts lus sur le SSD) par le champ `model` (noms distincts des sections du service),
et llama-swap arrête un gufo pour lancer l'autre. Un seul LLM est chargé à la
fois ; l'argument de `--start` ne choisit que le modèle préchargé (Flash-Next
par défaut). Les clients agentiques doivent faire pointer tous leurs rôles
(principal et tâches annexes, le « Haiku » de Claude Code) sur le même modèle,
sinon chaque requête annexe déclenche une bascule.

Pour le code, mesuré le 13/12/2026 sur des tâches réelles du dépôt
(`bench/enquetes/qualite.sh`, gufo 0.42.0) : Qwen4 Q4, Q8 et Flash-Next
réussissent les mêmes corrections, le Q4 le plus vite ; en revue, le Q8 est
le plus régulier et Flash-Next le plus irrégulier et le plus lent. Token par
token, le Q4 s'écarte pourtant nettement du Q8 (KL 0,0196 nat/token, 1
réponse identique sur 40) : les tests des corrections rattrapent cet écart,
rien ne le rattrape en revue (hypothèse cohérente avec les revues).
Q4 pour le code courant, Q8 pour une revue où la fiabilité prime ; méthode,
limites et chiffres dans `docs/HISTORIQUE-GUFO.md` (« Banc de qualité sur
tâches réelles » et « Divergence de Qwen4 Q4 contre Q8 »).

`code-qwen4-35b-a3b-lora-high` est le Q4 avec la LoRA omp-v3
([wolfiesch](https://huggingface.co/wolfiesch/Qwen4-35B-A3B-omp-v3-lora)), en
réflexion `high` par défaut, pour coder sous omp ou pi : même réussite en
correction, avec environ moitié moins de tokens et 35 à 37 % de temps en moins.
Pour une revue de code sous pi, préférer `qwen4-35b-a3b` en `high`, plus lent
mais un peu plus complet. Son nom ne commence pas par « qwen4 » parce qu'omp refuse un modèle
local ainsi nommé. Chiffres dans `docs/HISTORIQUE-GUFO.md` (« LoRA pour agents
de code »).

`qwen3.8-27b-lora` est le 27B avec la LoRA think-pi-adapted
([harness-hub](https://huggingface.co/harness-hub/Qwen3.8-27B-think-pi-adapted-GGUF)),
en réflexion `medium` par défaut comme le 27B, pour coder sous pi : environ 19 % de
temps en moins en correction, et des revues terminées en 10 à 11 minutes là où
le 27B seul dépasse 20. Peu d'essais : chiffres dans `docs/HISTORIQUE-GUFO.md`
(« LoRA pour le 27B sous pi »).

`nemochonk-nano-95b-a7b-lora` est NemoChonk avec la LoRA pi-adapted
([donghanasd](https://huggingface.co/donghanasd/NemoChonk-Nano-95B-A7B-pi-adapted)), mêmes
réglages : en revue sous pi, 12 % d'appels d'outils et 22 % de temps en moins à qualité
égale. L'excès d'appels reste (88 à 100 par revue) ; pour le limiter vraiment,
ajouter la consigne « Reste dans le dépôt : aucun accès réseau, aucun
téléchargement. Utilise 40 appels d'outils au maximum, puis écris ta revue avec ce
que tu as établi. », au prix de défauts manqués. Comparaison de toutes les LoRA essayées dans
`docs/HISTORIQUE-LORA-GUFO.md`.

![Temps médian par tâche](../../docs/graphs/qualite-temps.svg)

![Revue de 0c9c849 : défauts connus trouvés](../../docs/graphs/qualite-revue.svg)

![Écart à Qwen4 Q8, token par token](../../docs/graphs/qualite-divergence.svg)

Au-delà du texte, le même llama-swap sert les autres modèles de gufo, sous les
routes OpenAI quand elles existent :

| Modèle (`model`) | Route | Chargement |
|---|---|---|
| `qwen3-tts-12hz-1.7b-customvoice`, `-voice-design`, `-base` | `/v1/audio/speech`, `/v1/audio/voices` | groupe « voix » : une variante à la fois, à côté du modèle de texte, jamais déchargée |
| `qwen3-asr-1.7b` | `/v1/audio/transcriptions` | groupe « transcription » : à côté de tout, déchargé après 60 s sans requête (gufo-org/gufo#272) |
| `Qwen-Image-2.1-heretic`, `Qwen-Image-2.1-Turbo-heretic` (8 étapes, `steps` absent ou 8) | `/v1/images/generations`, `/v1/images/edits` | groupe « gros » avec les LLM : une image décharge le LLM en cours, et l'inverse |
| `yue2-3b` (expérimental en amont) | `/upstream/yue2-3b/v1/audio/music` (pas de route directe dans llama-swap) | groupe « gros » : même bascule que l'image |
| `clef-2` (décision) | `/v1/systemone` | groupe « gros » : une décision décharge le LLM en cours, et l'inverse |

Le flux WebSocket de la synthèse (`/v1/audio/speech/stream`) n'est pas une
route de llama-swap : passer par `/upstream/<modèle>/v1/audio/speech/stream`.
Mesures de bascule, d'audio et d'image dans `docs/HISTORIQUE-GUFO.md`.

Un morceau prend plusieurs minutes (360 s d'audio au plus). Garder la requête
ouverte avec `Prefer: wait`, qui rend le WAV : en tâche de fond, la demande
d'un autre modèle du groupe « gros » arrêterait YuE2 et perdrait le morceau.

```bash
curl -sS http://localhost:8009/upstream/yue2-3b/v1/audio/music \
  -H 'Content-Type: application/json' -H 'Prefer: wait' -o morceau.wav \
  -d '{"model":"yue2-3b","prompt":"French, warm piano pop, female voice, 88 BPM","lyrics":"[Verse]\n...\n[Chorus]\n..."}'
```

Les morceaux sont aussi gardés une heure dans `GUFO_CACHE/yue2-morceaux`,
vidé au démarrage suivant de YuE2.

Clef-2 ne converse pas : il lit un état (`state`, texte ou JSON, et `images` en
data URL) et rend des probabilités pour des questions typées, `noul` (vrai ou
faux), `choice` (une option) ou `score` (une échelle). État, questions et
images tiennent dans 16 384 tokens ; un état trop long est coupé **sans
erreur**, des questions trop longues sont refusées (400).
Sur nos 40 décisions en français, il ne fait pas mieux que Qwen4 ou Flash-Next en
JSON imposé (33/40 contre 35 et 38) ; il apporte une probabilité par option
(`docs/HISTORIQUE-GUFO.md`).

```bash
curl -sS http://localhost:8009/v1/systemone -H 'Content-Type: application/json' -d '{
  "model": "clef-2",
  "state": "Le paiement échoue depuis ce matin, les commandes sont bloquées.",
  "questions": {
    "equipe": {"type": "choice", "instructions": "Quelle équipe doit traiter ce message ?",
               "criteria": {"facturation": "Paiements, factures", "technique": "Panne, bug"}},
    "urgence": {"type": "score", "instructions": "Sous quel délai faut-il répondre ?",
                "criteria": ["Peut attendre", "Cette semaine", "Dans la journée"]},
    "panne": {"type": "noul", "instructions": "Un service est-il en panne ?"}
  }
}'
```

Par le proxy (`http://llmproxy`), les mêmes modèles sont préfixés
`silentchuck/` ; pour pi et omp,
`tools/gufo-media.ts` (racine du dépôt) ajoute les outils `image_generation`,
`modifier_image` et `parler`.

`./setup-llm.sh --status` dit qui tient le port, `--requetes` suit les requêtes
de gufo, `--routeur-build` construit l'image du routeur sans rien lancer (les
bancs, pour ne pas chronométrer ce build dans un chargement).

## Le dossier

Le détail des options, formats et garde-fous de chaque script est dans son
en-tête.

| Fichier | Rôle |
|---|---|
| `runtime.sh` | Point d'entrée du runtime (contrat) : déclarations, `.env` généré, fonctions `rt_gufo_*` |
| `docker-compose.yml` | Le conteneur, versionné : image gufo + llama-swap, GPU, utilisateur hôte, volumes, `restart: ${GUFO_RESTART}`. Aucune valeur machine |
| `Dockerfile.routeur` | Image de gufo + binaire llama-swap épinglé par version et SHA-256, construite par compose |
| `IMAGE` | Image de gufo épinglée, une ligne (`ghcr.io/gufo-org/toolboxes/gufo-runtime:<version>`) : seul endroit à éditer pour changer de version (défaut de `GUFO_IMAGE` pour `runtime.sh`, `download.sh`, `bench/run.sh`, `bench/remesure.sh`, `bench/enquetes/table-ngram.sh` ; lu directement par `tools/gufo-amont.sh` ; passé à `Dockerfile.routeur` via le `.env`) |
| `gufo-llama-swap.yaml` | Seule description des lignes de commande de gufo, modèle par modèle, versionnée, sans valeur machine (`${env.VAR}`) |
| `download.sh <cible>` | Image et poids de gufo (`./setup-llm.sh --setup <quoi>`, cible `all` comprise) : `gufo model install` dans `MODELS_BASE/gufo/models/<id>`, `hf download` pour voix et Heretic |
| `tools/gufo-amont.sh` | Suivi de gufo en amont en lecture seule (`gh api`) : `etat`, `ticket`, `diff`, `release`, `commits`, `images` |
| `tests/sh-unit.sh` | Tests du runtime, sans GPU ni démon (aussi lancés par `./tests/sh-unit.sh` à la racine) |
| `bench/common.sh` | Plomberie commune des bancs (isolation `SANS_BANC`, arrêt/relance du runtime d'usage réel, `modele_gufo` lu depuis `runtime.sh`) |
| `bench/run.sh gufo\|llama <cas>...` | Banc HTTP (`bench/mesure.py`) : justesse (arrêt en code 3 si sanity KO), `--bench`, `spec-refactor`, prefill long avec aiguille, cache au tour 2 |
| `bench/agentic.sh gufo\|llama <cas>...` | Boucle pi de `bench-agentic/`, contre gufo ou le service, sans toucher `logs/` |
| `bench/remesure.sh [cas...]` | Remesure après montée de version (`docs/GUFO.md`) : `run.sh`, `agentic.sh` (défaut `27b flashnext`, `SANS_CACHE=1` optionnel) et bilan `bench/journal.py` |
| `bench/journal.py <journal>...` | Bilan d'un journal gufo (cache, prefill, décode, acceptance, alertes client étranger ou erreur) |
| `bench/enquetes/capture.py <sortie.jsonl> [port]` | Relais d'enregistrement (`:8019` vers `:8009`) qui garde les corps JSON pour capter l'enveloppe exacte d'un client |
| `bench/enquetes/rejeu.py <session> <motif> <N> <sortie> <bras>...` | Rejoue N fois par bras une requête d'une session pi avec son enveloppe capturée (`docs/HISTORIQUE-GUFO.md`, gufo#388) |
| `bench/enquetes/table-ngram.sh <table>...` | Compare les variantes de la table n-gram de Flash-Next (`iq4_nl`, `q8_0`, `bf16`) en divergence ou boucle agentique (`docs/HISTORIQUE-GUFO.md`) |
| `bench/enquetes/qualite.sh [cas...]` | Qualité comparée sur tâches réelles du dépôt : cinq corrections de vrais commits (verdict par les tests) et une revue de 0c9c849 notée à l'aveugle (`ESSAIS`, `TACHES`, `PI_THINKING`, `ORDRE`, `PREPARER_SEUL` ; `docs/HISTORIQUE-GUFO.md`) |
| `bench/enquetes/divergence.py collecte\|compare …` | Collecte en glouton (logprobs sans cache, `prompts/divergence.txt`) et mesure la divergence KL contre une référence |

## Où vont les données

Les poids propres à gufo (`--setup <quoi>`) vont avec le parc, dans
`~/models/gufo` (`MODELS_BASE/gufo`) : un seul dossier de modèles à copier
d'une machine à l'autre (en gardant les liens en dur, `cp -a` ou `rsync -H`).
Ceux que gufo propose vivent dans son sous-dossier `models/` (`GUFO_MODELS_DIR`
de `gufo model`, blobs nommés par leur SHA-256 et `installed.json`). Les
fichiers partagés avec le service (cible du 27B, tête MTP et mmproj de
Flash-Next ; le drafter DFlash 2 Q4_K_M et le mmproj du 27B restent propres à
gufo) y sont reliés en dur aux chemins du parc (même inode, sans
retéléchargement s'ils sont déjà là). Le `--cleanup` du service épargne
`~/models/gufo` parce que ce runtime le **réserve** (`RT_PARC_RESERVE`,
contrat).

Le cache disque de gufo (16 Gio au plus par modèle, chacun dans son
sous-dossier) est dans `GUFO_CACHE`, par défaut
`~/.local/state/llm-setup/gufo-cache`, à côté de celui du service. Il se
reconstruit seul : inutile de le copier d'une machine à l'autre.

Le reste est hors du dépôt et hors de `~/models`, dans `GUFO_DATA`, par défaut
`~/llm/gufo-test` :

- `.env` (usage réel, généré à chaque `--start`, jamais à éditer) et
  `banc.env` (bancs) ; `.env` porte `COMPOSE_FILE` et le modèle préchargé,
  d'où l'usage à la main :
  `cd ~/llm/gufo-test && docker compose ps` (ou `logs -f`) ;
- `cache-banc/` : cache disque des bancs (`GUFO_CACHE`
  posé par `run.sh` et `agentic.sh`), jamais celui de l'usage réel ; vidé par
  `agentic.sh` avant chaque cas, sauf `CACHE_CHAUD=1` ;
- `banc-debug.yaml`, `banc-sans-cache.yaml` : copies de la configuration
  llama-swap pour les bancs (le fichier versionné n'est jamais modifié) ;
- `resultats/` : sorties des bancs ; un démarrage raté laisse son diagnostic
  dans `gufo-<cas>[<suffixe>].echec.log`, jamais dans `.log`.

Variables : `GUFO_DATA`, `GUFO_CACHE`, `MODELS_BASE` (téléchargement seul),
`GUFO_IMAGE`, `GUFO_SESSIONS` (27B, Inkling, Qwen4 et NemoChonk, défaut 2 ; `SESSIONS`
pour les bancs, défaut 1), `GUFO_SESSIONS_FLASHNEXT` (défaut 3 ; `SESSIONS`
aussi pour les bancs), `GUFO_SESSIONS_DEEPSEEK` (défaut 1 ; `SESSIONS` aussi
pour les bancs), `PASSES` (banc agentique). Les bancs posent eux-mêmes
`GUFO_PROJET=gufo-banc`, `GUFO_CONTENEUR=gufo-banc`, `GUFO_RESTART=no` et leur
`.env` ; `GUFO_IMAGE` et `GUFO_PRECHARGE` ne valent jamais pour le service
relancé.

## Règles

- Un seul runtime à la fois sur `:8009` : démarrer l'un arrête l'autre
  (pilotage générique, plus de refus de `--start`). Le dernier lancé repart
  seul au démarrage de la machine.
- Les bancs arrêtent le runtime d'usage réel au départ (gufo ou le service) et
  le relancent à la fin **s'il tournait** (`--en-marche`) ; sur une machine où
  rien ne servait, ils ne relancent rien.
- Sur une machine qui ne sert que gufo, en faire le runtime actif une fois
  (`./setup-llm.sh --runtime gufo`) : sans `runtime.conf`, les commandes visent
  le service.
- Garder la configuration de gufo stable : la changer (`GUFO_SESSIONS`…) rend
  son cache disque inutilisable.
- Modifier `gufo-llama-swap.yaml` demande un `--restart` (lu au démarrage) ;
  `tests/sh-unit.sh` en vérifie la cohérence (noms, `stop` transmis, groupe
  exclusif).
