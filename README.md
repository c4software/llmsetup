# LLM Setup

LLM Setup sert des modèles de langage sur une machine Strix Halo (silentchuck :
Ryzen AI Max+ 395, 124 Go unifiés, CachyOS/Arch), avec un seul point d'entrée,
`./setup-llm.sh`, et **un moteur au choix**. Chaque moteur est un *runtime* :
un dossier autonome de `runtime/`, toujours lancé dans un conteneur par
`docker compose`, qui respecte un contrat commun.

| Runtime | Moteur |
|---|---|
| [`llama-cpp-rocm-strix`](runtime/llama-cpp-rocm-strix/) (défaut) | `llama-server` en router mode natif, image ROCm construite localement ([halo-box/strix-llama.cpp](https://github.com/halo-box/strix-llama.cpp) en HIP seul) : tout le parc, `models.ini` généré, réglage de la spéculation, bancs |
| [`gufo`](runtime/gufo/) | [gufo](https://github.com/gufo-org/gufo) derrière llama-swap : Qwen3.8-27B, Flash-Next, Inkling 2 Mini, Qwen4-35B-A3B, NemoChonk, DeepSeek V4.1 Flash, voix, transcription, image, musique, décision |

Un seul runtime tient le port `:8009` à la fois (un GPU) : démarrer l'un
arrête l'autre, et les clients ne changent pas d'adresse.

```mermaid
flowchart LR
    clients["Clients (pi, omp, llm-proxy)"] -->|":8009"| runtimes
    cli["./setup-llm.sh + lib/svc.sh"] -->|"bascule exclusive (runtime.conf)"| runtimes

    subgraph runtimes["Un seul conteneur actif (docker compose)"]
        llama["llama-cpp-rocm-strix (llama-server router + models.ini)"]
        gufo["gufo (llama-swap + LLM / TTS / ASR / Image / Musique / Décision)"]
    end

    llama --> models[("Parc ~/models (:ro)")]
    gufo --> models
    llama --> cache[("Caches (~/.local/state/llm-setup/)")]
    gufo --> cache
```

## Sommaire

Sur cette page : [Prérequis](#prérequis) · [Commandes communes](#commandes-communes) ·
[Commun ou propre à un moteur](#ce-qui-est-commun-ce-qui-ne-lest-pas) ·
[Outils côté client](#outils-côté-client-tools) · [Tests](#tests)

**Utiliser un moteur**

| Document | Pour |
|---|---|
| [`runtime/llama-cpp-rocm-strix/README.md`](runtime/llama-cpp-rocm-strix/README.md) | Installer et lancer `llama-cpp-rocm-strix`, ses sous-commandes, ses mesures, son parc |
| [`runtime/gufo/README.md`](runtime/gufo/README.md) | Installer et lancer `gufo`, choisir un modèle, ses bancs et ses données |
| [`docs/GUFO.md`](docs/GUFO.md) | État courant de `gufo` : réglages actifs, tickets suivis, montée de version |

**Comparer et retrouver une mesure**

| Document | Pour |
|---|---|
| [`docs/HISTORIQUE-LORA-GUFO.md`](docs/HISTORIQUE-LORA-GUFO.md) | LoRA essayées sur `gufo` : lesquelles servent, pour quel usage, avec graphes |
| [`docs/HISTORIQUE-MESURES-GUFO.md`](docs/HISTORIQUE-MESURES-GUFO.md) | Qualité des modèles sur `gufo`, essai par essai (corrections et revues de code) |
| [`docs/HISTORIQUE-GUFO.md`](docs/HISTORIQUE-GUFO.md) | Journal daté de `gufo` : versions, enquêtes, mesures, tickets clos |
| [`docs/HISTORIQUE.md`](docs/HISTORIQUE.md) | Journal daté de `llama-cpp-rocm-strix` : mesures, campagnes, choix |
| [`docs/SECTIONS-RETIREES.md`](docs/SECTIONS-RETIREES.md) | Modèles et méthodes retirés de `llama-cpp-rocm-strix` |

**Modifier le dépôt**

| Document | Pour |
|---|---|
| [`AGENTS.md`](AGENTS.md) | Contraintes, procédures, tests et règles de documentation |
| [`ARCHITECTURE.md`](ARCHITECTURE.md) | Socle générique : `setup-llm.sh`, `lib/`, invariants |
| [`runtime/CONTRAT.md`](runtime/CONTRAT.md) | Ce qu'un runtime doit fournir, et comment en ajouter un |
| [`runtime/llama-cpp-rocm-strix/ARCHITECTURE.md`](runtime/llama-cpp-rocm-strix/ARCHITECTURE.md) | Modules, scripts Python, formules spéculatives, journaux et invariants |
| [`runtime/llama-cpp-rocm-strix/AMONT.md`](runtime/llama-cpp-rocm-strix/AMONT.md) | Provenance du Dockerfile, écarts amont et resynchronisation |

## Prérequis

- Arch/CachyOS, `paru`, bash 4.3 ou plus, python3 (stdlib seule), curl.
- **docker et son démon activé au boot** (`systemctl enable --now docker`) :
  docker relance le conteneur au redémarrage de la machine.
- Utilisateur dans les groupes `docker`, `render` et `video`.
- Le reste dépend du runtime (voir son README).

## Commandes communes

Elles visent le **runtime actif** : celui de `runtime.conf` (fichier local,
écrit par `--runtime`), à défaut `llama-cpp-rocm-strix`.

| Commande | Rôle |
|---|---|
| `--runtime` | Les runtimes présents, l'actif, celui qui tourne |
| `--runtime <nom> [args]` | **Bascule** : `<nom>` devient l'actif et démarre (arrête l'autre). Prérequis vérifiés avant ; retour à l'ancien si le démarrage échoue |
| `--setup [args]` | Installe le runtime actif (dépendances, image, poids) |
| `--start [args]` | Démarre (commande par défaut) : `.env` régénéré, autre runtime arrêté, conteneur recréé, attente de `/health` |
| `--stop` | Arrête le conteneur |
| `--restart [args]` | `--stop` puis `--start` ; jamais `docker compose restart` |
| `--status` | Runtime actif, état du conteneur, réponse de `/health` |
| `--logs [-f] [--tail N]` | Journaux du conteneur |
| `--en-marche` | Pour les scripts : code 0 si le conteneur du runtime actif tourne, 1 sinon, sans rien afficher |
| `--help`, `-h` | Ces commandes, puis l'aide du runtime actif |

`LLM_RUNTIME=<nom> ./setup-llm.sh <commande>` vise un runtime pour **une**
commande, sans rien mémoriser (installer avant de basculer, lire son aide) :

```bash
./setup-llm.sh --runtime                       # où en est-on ?
LLM_RUNTIME=gufo ./setup-llm.sh --setup image  # installer gufo, le service tourne toujours
LLM_RUNTIME=gufo ./setup-llm.sh --help         # ses commandes
./setup-llm.sh --runtime gufo                  # basculer
./setup-llm.sh --runtime llama-cpp-rocm-strix  # revenir
```

Les **sous-commandes d'un runtime** (`--bench`, `--spec-tune`, `--preload`,
`--image-build`… pour `llama-cpp-rocm-strix` ; `--requetes`,
`--routeur-build` pour `gufo`) ne s'exécutent que sous ce runtime : demandées
sous un autre, elles sont refusées en le nommant.

## Ce qui est commun, ce qui ne l'est pas

| À la racine | Rôle |
|---|---|
| `setup-llm.sh`, `lib/` | Point d'entrée et pilotage générique : aucun moteur n'y est nommé (hormis `RUNTIME_DEFAUT`) |
| `runtime/CONTRAT.md` | Ce qu'un runtime doit fournir |
| `prompts/` | Prompts de mesure, partagés pour comparer deux runtimes à requêtes identiques |
| `bench-agentic/` | Client pi en conteneur jetable : la boucle agentique réelle, jouée contre n'importe quel runtime |
| `tests/sh-unit.sh` | Vérifie le contrat et le pilotage, puis lance les tests de chaque runtime |
| `docs/` | Journaux datés et documents de travail |
| `tools/` | Outils côté client (ci-dessous) |
| `runtime.conf`, `*.conf`, `logs/` | Choix et mesures propres à la machine, non versionnés |

Tout le reste est dans le dossier d'un runtime : son image, ses poids, ses
réglages, ses mesures, ses outils, ses tests. **Les mesures ne sont pas
communes** : chaque moteur expose autre chose, chacun a ses bancs.

## Outils côté client (tools/)

| Fichier | Rôle |
|---|---|
| `gufo-media.ts` | Extension pi / omp pour gufo : outils `image_generation`, `modifier_image`, `parler` et commandes directes `/image`, `/image-edit`, `/parler` |

`tools/gufo-media.ts` passe par le proxy (`LLM_PROXY_URL`, défaut
`http://llmproxy`, préfixe `silentchuck/`) ; une image décharge le LLM de la
conversation (groupe « gros » de `runtime/gufo/gufo-llama-swap.yaml`). À
copier dans `~/.pi/agent/extensions/` et `~/.omp/agent/extensions/`. Détail des
outils, commandes directes et variables (`LLM_PROXY_KEY`, `GUFO_*`) en tête de
[`tools/gufo-media.ts`](tools/gufo-media.ts).

Les commandes du dépôt, elles, visent le service local sur
`http://localhost:8009` (`SERVER_PORT` de `lib/common.sh`, `silentchuck:8009`
pour qui l'appelle d'ailleurs). Les outils propres à un moteur sont dans son
runtime (`runtime/llama-cpp-rocm-strix/tools/`, `runtime/gufo/tools/`).

## Tests

```bash
./tests/sh-unit.sh             # contrat, pilotage, puis les tests de chaque runtime
./tests/sh-unit.sh --contrat   # contrat et pilotage seuls (écriture d'un runtime)
```

Sans GPU, sans démon docker, sans réseau.
