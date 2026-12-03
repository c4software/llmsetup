# Runtime llama-cpp-rocm-strix

> Runtime par défaut du dépôt ([contrat](../CONTRAT.md)). Ce document était le
> README du dépôt jusqu'au découpage en runtimes du 09/10/2026 : il décrit ce
> moteur et lui seul. **Les chemins cités sont relatifs à ce dossier**
> (`lib/models.sh`, `py/`, `tools/`, `tests/`, `Dockerfile.rocm-strix`), sauf
> `docs/`, `prompts/`, `bench-agentic/`, `logs/` et les `.conf`, restés à la
> racine du dépôt ; `lib/svc.sh` et `lib/common.sh` du dépôt portent le
> pilotage commun à tous les runtimes. Les commandes s'entendent avec ce
> runtime actif (`./setup-llm.sh --runtime llama-cpp-rocm-strix`, ou
> `LLM_RUNTIME=llama-cpp-rocm-strix` pour une commande).

Ce runtime pilote un `llama-server` en router mode natif sur une machine Strix
Halo (bigchuck : Ryzen AI Max+ 395, 124 Go unifiés, CachyOS/Arch), par
`./setup-llm.sh`, sur une image ROCm construite localement (ce dossier) qui
embarque [halo-box/strix-llama.cpp](https://github.com/halo-box/strix-llama.cpp)
en HIP seul. Depuis le 18/09/2026 c'est le seul moteur llama.cpp du dépôt, pour
le service comme pour les outils hors service (`llama-bench` des courbes de
batch, `llama-server` jetable de `tools/spec-isolate.sh`, via `docker run`) :
le fork Vulkan de l'hôte a été retiré, l'image n'expose que `ROCm0`, et il n'y
a plus de choix de backend (`--bench-devices` et `bench-devices.conf` retirés).

Ce qu'il gère :

- téléchargement des GGUF depuis Hugging Face (`hf`, mises à jour par etags) ;
- génération de `~/models/models.ini` (jamais édité : les réglages et leurs
  justifications vivent dans `lib/models.sh`, pilotés par les `.conf` locaux) ;
- préchargement always-on ou chargement à la demande (LRU) ;
- mesure des perfs par l'API du serveur (`--bench`, `--bench-sanity`) et
  réglage de la spéculation par mesure : drafter (`spec-draft-n-max`,
  calibration α) et n-gram (`spec-ngram-map-k-size-m`) ;
- construction et suivi du moteur (image), service en conteneur.

Historique et campagnes de mesure détaillées :
[docs/HISTORIQUE.md](../../docs/HISTORIQUE.md). Sections retirées du parc
(commentaires métier et corps ini à recopier dans `lib/models.sh`), méthodes et
procédures disparues :
[docs/SECTIONS-RETIREES.md](../../docs/SECTIONS-RETIREES.md).

## Prérequis

- Prérequis communs du dépôt (Arch/CachyOS, `paru`, bash 4.3+, python3 stdlib,
  curl, `docker` activé au boot, groupes `docker`, `render` et `video`) : voir
  le [README du dépôt](../../README.md).
- `hf` (`python-huggingface-hub`, `python-hf-xet`) ; `gum` optionnel (menus).
- **Aucun paquet llama.cpp, ggml ni ROCm sur l'hôte** depuis le 18/09/2026 : le
  service et les outils tournent dans l'image, qui embarque son propre ROCm.
  `--setup` n'en installe plus et ne désinstalle rien (liste et commande de
  retrait manuel dans [docs/HISTORIQUE.md](../../docs/HISTORIQUE.md),
  « `--setup` allégé »).

## Installation

```bash
./setup-llm.sh --setup        # dépendances, GGUF, préchargement, models.ini + .env du service
./setup-llm.sh --image-build  # moteur conteneurisé (40 à 60 min à froid)
./setup-llm.sh --start        # monte le conteneur et ATTEND que /health réponde
```

Le service ensuite :

```bash
./setup-llm.sh --status            # docker compose ps + réponse de /health
./setup-llm.sh --logs -f           # journaux du conteneur
./setup-llm.sh --restart           # stop puis start (.env régénéré, conteneur recréé)
./setup-llm.sh --stop
```

À la main, sans passer par le dépôt (même conteneur, mêmes journaux) :

```bash
cd ~/models && docker compose ps
cd ~/models && docker compose logs -f
```

Le service est décrit par `docker-compose.yml` (versionné, variables machine
obligatoires `${VAR:?}`) et par `~/models/.env` (généré par `lib/compose.sh`,
non versionné, réécrit à chaque `--start`). Ce `.env` porte `COMPOSE_FILE`, ce
qui permet l'usage manuel depuis `~/models` sans `-f`. Détail des variables et
du durcissement : [`ARCHITECTURE.md`](ARCHITECTURE.md) et
[`docker-compose.yml`](docker-compose.yml).

## Moteur conteneurisé

Le moteur est une **image docker** construite localement : ROCm 10.0 gfx1151,
un runtime ROCr/HIP retained-PM4 recompilé, et `halo-box/strix-llama.cpp` en
HIP seul. Le Dockerfile est vendorisé dans ce dossier depuis la PR 133 de
[`kyuz0/amd-strix-halo-toolboxes`](https://github.com/kyuz0/amd-strix-halo-toolboxes),
mergée le 18/09/2026 ; l'amont ne publie pas d'image pour ce Dockerfile, d'où
le build local. Provenance, écarts exacts et resynchronisation dans
[`AMONT.md`](AMONT.md).

Tout tient en **deux fichiers** : `Dockerfile.rocm-strix` (qui porte les
révisions épinglées) et `docker-compose.yml` (bloc `build` pointant sur ce
dossier par `RUNTIME_DIR` du `.env`).

```bash
./setup-llm.sh --image-build          # 40 à 60 min à froid
cd ~/models && docker compose build   # exactement la même chose, à la main
```

- **C'est le moteur du service et des outils hors service**, mais construire ne
  redémarre rien : une image neuve n'est servie qu'au prochain
  `./setup-llm.sh --restart` (qui régénère le `.env` et recrée le conteneur).
- **Un seul tag**, `llm-rocm-strix:latest`. L'image ne contient que le moteur
  et son runtime (`~/models` est monté en lecture seule au même chemin absolu).
  Après un build, l'image remplacée perd son tag : la retirer à la main par
  `docker image prune` (**sans `-a`**, qui toucherait aux images des autres
  outils de la machine).
- **Révisions et série de mesures** : `ARG ENGINE_REV` et
  `ARG ROCM_SYSTEMS_REV` dans `Dockerfile.rocm-strix` fixent ce qui est
  construit (ce qui a été compilé se lit dans `/opt/strix/versions.txt` dans
  l'image) et fournissent l'étiquette `_llama_build` de toutes les mesures, de
  forme `strix-<engine7>+r<rocm7>` (colonne `build` des journaux). **Une image
  = une série de mesures** : un changement de révision ouvre une nouvelle série
  non comparable à la précédente, d'où le bump à la main, commité avec sa
  raison. Détail et retour arrière : [`AMONT.md`](AMONT.md) et
  [`ARCHITECTURE.md`](ARCHITECTURE.md).

## Sous-commandes

Les commandes de mesure sont détaillées dans la section [Mesurer](#mesurer), et
les commandes communes du cycle de vie dans le [README du dépôt](../../README.md).

| Commande | Rôle |
|---|---|
| `--setup` | Installe `curl` et `hf`, vérifie docker et l'image, télécharge les GGUF manquants, choisit le préchargement, génère `models.ini` et `.env` |
| `--update [modèle]` | Comme `--setup`, mais laisse `hf` comparer les etags : seul ce qui a bougé est retéléchargé |
| `--cleanup [--yes]` | Supprime les dossiers et GGUF orphelins (dry-run par défaut) |
| `--preload` | Re-sélectionne les modèles always-on et régénère `models.ini` |
| `--image-build [--no-cache]` | Raccourci vers `cd ~/models && docker compose build` (voir [Moteur conteneurisé](#moteur-conteneurisé)) |
| `--list-devices` | Affiche l'étiquette du moteur et les devices de l'image ; alerte si `ROCm0` manque |
| `--bench [modèle\|all] [n]` | Mesure prefill, décode médian et acceptance MTP sur le serveur tel qu'il tourne |
| `--bench-parallel [modèle] [n] [passes]` | Débit agrégé et décode par requête sous `n` requêtes simultanées contre 1 requête |
| `--bench-cache [modèle]` | Efficacité du cache de prompt sur le pattern agentic (`cache-ram` / `ctx-checkpoints` / `cache-reuse`) |
| `--bench-sanity [modèle\|all]` | Contrôle de justesse du backend (`prompts/bench-sanity.txt`) ; 1re étape bloquante de `tools/qualif-modele.sh` |
| `--bench-agentic [modèle] [passes] [N]` | Boucle réelle de tool calls avec pi (`bench-agentic/`), seul ou à `N` boucles simultanées |
| `--bench-load [modèle\|all]` | Temps de chargement + 1er token après restart, puis TTFT à chaud (base pour `preload.conf` et `--models-max`) |
| `--bench-prefill [modèle] [tailles] [passes]` | Prefill à froid en profondeur tel que servi (défaut `1000,4000,16000,32000,65000` tokens, 2 passes) |
| `--spec-test [modèle] [n] [prompt]` | Décode réel via l'API (spéculation incluse), journalise, calibre et persiste `spec-draft-n-max` dès 2 valeurs |
| `--spec-tune [modèle] [k1,k2,..] [n]` | Boucle automatique sur plusieurs n-max avec restart entre chaque, retient le meilleur mesuré |
| `--spec-ab <modèle> <n> <prompt\|-> <variante>...` | A/B de réglages spéculatifs (`clé=val;clé=val` ou `base`) avec restart et `--spec-test`, rien d'écrit dans les `.conf` |
| `--spec-ngram-tune [modèle] [n] [prompt]` | Règle `spec-ngram-map-k-size-m` : courbe `t_forward(batch)` puis arbitrage réel sur `spec-refactor.txt` |
| `--start` | Commande commune : `.env` régénéré dans `~/models`, conteneur recréé, attente de `/health` sur le port 8009 |
| `--stop` | Commande commune : arrête le conteneur (SIGINT, jusqu'à 180 s pour décharger les préchargés) |
| `--restart` | Commande commune : `--stop` puis `--start` (jamais `docker compose restart`) |
| `--status` | Commande commune : `docker compose ps` et réponse de `/health` |
| `--logs [-f] [--tail N]` | Commande commune : journaux du conteneur |
| `--migrate-off-systemd` | **Temporaire** : débranche l'ancienne unité systemd user (stop, disable, suppression, `daemon-reload`) et vérifie que le port 8009 est libre (idempotente) |
| `--help` | Aide, liste des modèles et des clés de téléchargement |

## Workflow typique

```bash
./setup-llm.sh --setup                # première mise en place
./setup-llm.sh --update               # 1. modèles (etags)
./setup-llm.sh --image-build          # 2. moteur du service, après un bump de
                                      #    révision dans le Dockerfile
./setup-llm.sh --restart              # 3. appliquer
./setup-llm.sh --bench all            # 4. perfs de tous les modèles présents : régressions
./setup-llm.sh --bench-sanity <m>     # le moteur répond-il juste ?
./setup-llm.sh --spec-tune            # règle spec-draft-n-max d'un modèle à drafter
./setup-llm.sh --spec-ngram-tune      # règle la longueur de draft n-gram
./setup-llm.sh --spec-ab <m> 4 - base "spec-ngram-map-k-min-hits=1"   # compare des réglages
./setup-llm.sh --bench-parallel <m>   # ce que vaut parallel = N
./setup-llm.sh --bench-cache <m>      # part du prompt repayée à chaque tour (agentic)
./setup-llm.sh --bench-load <m>       # coût d'une bascule LRU
./setup-llm.sh --bench-agentic <m> 3  # vraie boucle de tool calls (pi), PASS/FAIL et t/s réels
./setup-llm.sh --bench-agentic <m> 2 3  # les mêmes à 3 boucles simultanées : débit de tâches
```

## Mesurer

Le script ne mesure jamais les GGUF directement : tout passe par l'API du
serveur tel qu'il tourne (`/v1/chat/completions`), donc avec les réglages réels
du `models.ini` (quantisation du cache KV, flash-attn, spéculation incluse). Un
chiffre de bench est un chiffre de production, pas un `llama-bench` sur les
poids nus, et toute mesure dépendant d'un paramètre de modèle lit l'état réel
du serveur (`/v1/models`), jamais le script ni le ini.

`--bench` envoie n passes (défaut 3) par modèle, toutes avec le même prompt :

- la passe 1 porte un long contexte réaliste (`prompts/bench-context.txt`, un
  cahier des charges, plus la tâche `prompts/bench-task.txt`). Le serveur doit
  le calculer entièrement : c'est la mesure de prefill. La taille qui fait foi
  est le `n=` affiché sur la passe, pas une taille visée ;
- les passes suivantes resoumettent le même contexte, servi par le prompt
  cache : le temps est dominé par la génération, c'est la mesure de décode (et
  d'acceptance le cas échéant). Le récap donne la médiane hors passe 1.

La mesure est passive : rien n'est écrit, pas de restart, pas de purge de
cache. Si la passe 1 a été partiellement servie par le cache, le prefill est
marqué `*` au récap : non comparable, jamais corrigé. Chaque `--bench` est
journalisé dans `logs/bench.log` avec le build et le mode d'alimentation de
l'APU (colonne `ec_mode`, lue sur le contrôleur embarqué : `balanced`,
`performance`, ou `inconnu` si le sysfs se tait, jamais bloquant), et comparé
au run précédent du même modèle, GGUF et device : un écart de plus de 5 % est
signalé, le changement de build rappelé. La référence est cherchée d'abord
parmi les runs du même mode EC ; à défaut, le dernier run sert quand même de
référence avec la mention « mode EC différent : X contre Y, écart non
comparable ». Mesuré le 16/09/2026, `balanced` coûte 10 à 13 % de décode (3 %
sur un dense) : au-dessus du seuil de 5 %, il inventerait une régression à lui
seul.

Comparabilité : les chiffres dépendent des prompts de `prompts/`. Modifier
`bench-context.txt` ou `bench-task.txt` invalide la comparaison avec les
tableaux antérieurs ; ne jamais les toucher au détour d'un autre changement.

**Garde mémoire.** Avant de charger un modèle (`--bench`, `--bench-sanity`,
`--bench-cache`, `--bench-parallel`, `--spec-test`, `--spec-ab`), le script
vérifie la mémoire disponible et décharge par l'API les plus gros résidents si
besoin (sans restart, en épargnant les préchargés tant qu'un autre peut
partir ; `BENCH_NO_UNLOAD=1` désactive la garde, `BENCH_ROOM_MARGE_PCT` règle
la marge). Motif (OOM sur 124 Go) et déroulé : [`ARCHITECTURE.md`](ARCHITECTURE.md),
« Garde mémoire avant chargement ».

Chaque mesure écrit son journal TSV dans `logs/` (avec le build) et se lit
seule ; la procédure d'ajout d'un modèle (`AGENTS.md`, skill `ajout-modele`)
dit laquelle lancer selon le rôle du modèle.

| Commande | Question | Méthode |
|---|---|---|
| `--bench-sanity` | Le backend produit-il un texte juste ? | Recopie exacte d'un code (`prompts/bench-sanity.txt`), trivial pour ne tester que le backend ; complète le garde-fou anti-charabia de `timings.py` (mot dominant, mots distincts, répétition périodique de caractères), qui ne voit pas un texte propre et faux |
| `--bench-parallel` | Que vaut `parallel = N` ? | Salves de 1 puis `n` requêtes simultanées (défaut : le `parallel` du modèle ; `spec-test.txt`, 400 tokens), débit agrégé et décode médian par requête ; `parallel` réel lu sur `/v1/models`, au-delà les requêtes font la queue |
| `--bench-cache` | Combien du prompt est repayé à chaque tour ? | Quatre requêtes : contexte froid, tour suivant, édition au premier tiers (préfixe commun 2/3, au-dessus du seuil `slot-prompt-similarity 0.5`), requête identique ; part servie du cache (`cache_n`) et prefill |
| `--bench-agentic` | Que vaut le modèle en boucle agentic, seul puis à `N` boucles ? | Conteneur pi (`bench-agentic/`, réseau hôte) en direct sur `:8009` : appel froid puis `passes` passes de 5 scénarios de tool calls ; delta de `/metrics?model=` (prompt, cache, généré, prefill, décode), PASS et temps mur (détails ci-dessous) |
| `--bench-load` | Que coûte un modèle à la demande ? | Restart du service, première requête chronométrée (chargement + 1er token), puis TTFT à chaud |
| `--bench-prefill` | Que vaut le prefill à froid sur un gros prompt ? | Par taille, `passes` requêtes à contenu unique (`cache_prompt` false), `timings` (`prompt_n`, `prompt_ms`), médianes sur les passes saines (passe exclue si part du cache servie ou réponse vide) ; ubatch et mode EC en colonne. Départage moteurs et micro-lots, invisible au `--bench` de 1,4 k tokens |
| `--spec-test` | Que rend la spéculation en décode réel ? | Une requête par passe via l'API, décode et acceptance médians, journal `logs/spec-tests.log` et calibration du n-max dès 2 valeurs mesurées ; prompt par défaut `spec-test.txt`, un autre prompt est journalisé à part et ne calibre pas |
| `--spec-ab` | Ce réglage vaut-il mieux que celui-là ? | Chaque variante (`clé=val;clé=val` sur le corps ini, ou `base`) est appliquée au ini, le service redémarré, `--spec-test` mesuré ; bilan comparé, rien d'écrit dans les `.conf` |

Précisions sur `--bench-agentic [modèle] [passes] [N]` :

- En mode solo (`N` = 1), le bilan donne par scénario `PASS/passes` et les
  médianes (temps mur, prompt et part du cache, générés, prefill et décode t/s
  réels).
- Avec `N` > 1 (orchestrateur + sous-agents), chaque passe joue la suite seule
  puis par `N` conteneurs pi simultanés : facteur de débit de tâches
  `(N x solo) / parallèle` et décode agrégé lu sur `/metrics` autour de la
  salve.
- Garde-temps de 5 min par scénario (`PI_GARDE`, depuis le 03/10/2026) :
  au-delà, le scénario est FAIL et le banc continue, pour qu'une boucle
  d'appels d'outils qui finit par s'en sortir ne soit plus comptée PASS.

`--spec-ngram-tune` règle en mesurant : il cherche la longueur de draft n-gram
(courbe `t_forward(batch)` par `llama-bench` service arrêté, pour localiser la
marche de noyau ggml, puis arbitrage réel des candidats sur
`prompts/spec-refactor.txt`, écrit dans `spec-ngram.conf`). Depuis le
18/09/2026 cette courbe est tracée par le `llama-bench` de l'image, donc par le
moteur qui sert : les `size-m` retenus avant cette date l'ont été sur le fork
Vulkan et n'ont pas été re-tracés. Formules, garde-fous et limites :
[`ARCHITECTURE.md`](ARCHITECTURE.md). Méthodes détaillées et exemples mesurés :
[docs/HISTORIQUE.md](../../docs/HISTORIQUE.md) (la méthode de l'ancien
`--bench-devices` est archivée dans
[docs/SECTIONS-RETIREES.md](../../docs/SECTIONS-RETIREES.md)).

## Parc au 22/09/2026, moteur conteneurisé ROCm0

Une ligne par section servie du `models.ini`, dans l'ordre d'émission. Toutes
les mesures viennent du `--bench` du dépôt, 3 passes, le 18/09/2026, sur la
série `strix-8c1c282+r7dda3ac` (moteur halo-box/strix-llama.cpp `8c1c282`,
runtime ROCr retained-PM4 `7dda3ac`), device `ROCm0`, mode EC `performance`.
Réglages communs à tout le parc, posés une fois dans les flags globaux :
`fit off`, `load-mode none`, cache K et V `f16`. Il n'y a plus de colonne
Device : l'image n'expose qu'un device, et plus aucune section ne déclare le
sien.

Lecture des colonnes : *micro-lot* = `ubatch-size` servi (le défaut du moteur
est 2048 ; seules les deux sections Flash-Next en sortent) ; *acceptance* vide
= pas de spéculation ; *cache long* = part du prompt restaurée au tour suivant
sur un prompt de 20 000 tokens, la seule mesure de cache qui ait un sens ici
(`--bench-cache` travaille sur 1 400 tokens, cf. les règles apprises plus
bas) ; *agentic* = score du `--bench-agentic` du 18/09/2026, `n/j` = non joué ;
*Prefill 32 k* = médiane de `--bench-prefill` à 32 000 tokens à froid (cache
refusé), la seule colonne de prefill qui départage moteurs et micro-lots,
remplie au fil des qualifications ; la dernière colonne compare au dernier
`--bench` du même modèle sur l'ancien moteur (fork `strix-0007bc6`, Vulkan0),
deux séries distinctes, un ordre de grandeur, pas une comparaison à la
décimale.

| Modèle (section) | Quant et taille | Réglage spéculatif | Micro-lot | Prefill t/s | Prefill 32 k | Décode t/s | Acceptance | Cache long | Agentic | Contre le fork Vulkan0 (prefill / décode) |
|---|---|---|---|---|---|---|---|---|---|---|
| ornith-1.5-9b-mtp-nothink | Q8_0, 9,79 Go (GGUF fusionné tiers protoLabsAI, tête MTP nextn distillée) | spec-type `ngram-map-k,draft-mtp`, size-m 7, min-hits 2, tête MTP embarquée, n-max 3, parallel 1 | 2048 | 1134 | 1 143 (22/09) | 41,7 | 0,565 | 97 à 98 % | 14/16 | 828 / 39,5, soit +37 % et +5,6 % |
| ornith-1.5-35b-a3b-mtp | Q4_K_M, 21,7 Go | spec-type `ngram-map-k,draft-mtp`, size-m 7, min-hits 2, tête MTP embarquée, n-max 4, parallel 1 | 2048 | 1306 | 965 (22/09) | 75,9 | 0,615 | 97 % | 16/16 | 1073 / 76,2, soit +22 % et -0,4 % |
| lfm2.5-2.6b | Q8_0, 2,87 Go (+ drafter DSpark 0,36 Go) | spec-type `draft-dspark`, drafter DSpark officiel Liquid AI Q8_0, n-max 3, parallel 1 | 2048 | 3749 | 3 120 (22/09) | 120,3 | 0,505 | 97 % | 16/16 | 2875 / 108,8, soit +30 % et +10,6 % |
| qwen3-coder-next | UD-Q4_K_XL, 47 Go (+ drafter DFlash 0,51 Go) | spec-type `draft-dflash`, drafter DFlash z-lab Q8_0 (conversion transmutator), n-max 7, parallel 1 | 2048 | 1022 | 740 (22/09) | 56,0 | 0,515 | 97 % | 16/16 | 727 / 52,2, soit +41 % et +7,3 % |
| qwen3.8-27b-dflash-nothink | UD-Q4_K_XL, 17 Go (+ drafter DFlash 2 z-lab 2,0 Go) | spec-type `ngram-map-k,draft-dflash`, size-m 47, min-hits 2, n-max 7, parallel 1 | 2048 | 270 | 224 (22/09) | 37,1 | 0,675 | 97 à 98 % | 16/16 | 302 / 32,2, soit -11 % et +15 % |
| muse-glimmer-30b-dflash | UD-Q4_K_XL, 15,9 Go (+ drafter DFlash 2 3,0 Go) | spec-type `ngram-map-k,draft-dflash`, size-m 7, min-hits 2, n-max 7, `reasoning_strength` low et reasoning-budget 4096, parallel 1 | 2048 | 346 | 260 (22/09) | 31,6 | 0,625 | 100 % | n/j | 277 / 40,5, soit +25 % et -22 % (décode très bruité, cf. `lib/models.sh`) |
| deepseek-v4-flash | UD-IQ3_XXS, 104 Go (+ drafter DSpark 10,9 Go) | spec-type `ngram-map-k,draft-dspark`, size-m 7, min-hits 2, drafter DSpark unsloth Q8_0, n-max 3, reasoning-budget 6144 (soft 0,6 / 0,85, grâce 192), parallel 1 | 2048 | 131 | 89 (22/09) | 26,3 | 0,685 | 100 % | n/j | 196 / 28,8, soit -33 % et -8,7 % |
| qwen3.8-flash-next-mtp-nothink | Signal-3.8-Flash-Next (fine-tune agentionai) AP-Q4_K_XL, 94,2 Gio (+ tête MTP shared Q8_0 unsloth 2,8 Go et mmproj BF16) | spec-type `draft-mtp,ngram-mod`, tête MTP shared sans renommage, n-max 3, `lazy-mode on-direct`, ctx 262144, batch 16384, parallel 1 | 4096 | 627 à 669 (court, cf. note) | 977 (ub 4096, 22/09) | 46,7 | 0,455 | 79 % | 16/16 | 364 / 52,4, soit +76 % et -11 % (même quant des deux côtés) |
| qwen3.8-flash-next-mtp-nothink-large-ub | même GGUF, même tête MTP, même mmproj | identique à la section de base, `ubatch-size` 16384 (gros prefills à froid, 22/09/2026) | 16384 | 540 (court, cf. note) | 1 099 (ub 16384, 22/09) | 45,6 | 0,455 | 18 % | 15/15 | n/j (pas de série fork) |

Notes de prefill sur les deux sections Flash-Next : sur `ub 4096`, 627 à 669
t/s sur prompt court (`--bench`), 965 à 980 t/s à froid de 5 à 42 k tokens (le
835 t/s du 18/09 était servi en partie par le cache, cf. `docs/HISTORIQUE.md`
22/09) ; sur `large-ub` (`ub 16384`), 540 t/s au `--bench` (prompt court) et
1 090 à 1 110 t/s à froid de 20 à 40 k tokens.

Ce que la bascule a changé au bilan : sur les huit sections ayant une série
fork, le prefill monte sur six (+22 à +76 %, Flash-Next en tête avec son batch
de 16384) et recule sur deux, `deepseek-v4-flash` (-33 %) et
`qwen3.8-27b-dflash-nothink` (-11 %) ; le décode, lui, bouge peu (-9 à +11 %),
sauf `muse-glimmer-30b-dflash` (-22 %, série bien trop bruitée pour conclure,
cf. `lib/models.sh`) et Flash-Next (-11 %, mais son réglage spéculatif a changé
en même temps que le moteur). Le 27B échange 11 % de prefill contre 15 % de
décode : ce compromis n'est pas tranché, il demande un `--bench-agentic`
comparé, pas un `--bench`.

Composition du parc, pour mémoire : tout modèle qui dispose d'un drafter le
sert à un slot. `parallel 4` ne subsistait qu'à l'endroit où la concurrence
était réelle (`ornith-1.5-35b-a3b-parallel`, 2 à 3 slots au journal du service,
144 à 146 t/s agrégés à 4 requêtes au `--bench-parallel` du 18/09/2026) ; cette
section a été retirée le 22/09/2026 (usage mono-utilisateur), il n'y a plus de
multi-slot dans le parc. Est arrivée le même jour la variante
`qwen3.8-flash-next-mtp-nothink-large-ub` (`ubatch-size` 16384, gros prefills à
froid). Ont quitté le parc : la section thinking du 27B (13/09/2026),
`laguna-s-2.1` et `qwen3.5-9b`, remplacée par `ornith-1.5-9b-mtp-nothink`
(15/09/2026), `gpt-oss` (16/09/2026) et `lfm2.5-8b-a1b-nothink` (18/09/2026,
échec de la boucle agentic sur les deux moteurs). Est arrivée le 16/09/2026
`muse-glimmer-30b-dflash`, concurrent direct du 27B. Les cinq sections nothink
déclarent `reasoning = off`, option native de llama-server, depuis le
17/09/2026. Justifications et mesures complètes : commentaires de
`lib/models.sh` et [docs/HISTORIQUE.md](../../docs/HISTORIQUE.md).

### Avant : les deux moteurs précédents

Le parc a connu trois moteurs, donc trois séries de mesures non comparables à
la décimale : le paquet Arch `llama-cpp` (`bNNNNN`, 21/08 au 05/09/2026), le
fork Vulkan `strix-llama.cpp` sur l'hôte (`strix-0007bc6`, Vulkan0, 12 au
17/09/2026) et l'image ROCm du 18/09/2026. La table du fork et ses écarts
contre le paquet vivent dans [docs/HISTORIQUE.md](../../docs/HISTORIQUE.md)
(« Résultats mesurés », « Récapitulatif par modèle », « Paquet Arch contre
fork : mesures » et « Passage au fork »). L'image garde la dorsale du fork
(drafters DFlash/DSpark, graphe MTP `qwen4exp`, `ngram-on-disk` devenu alias
déprécié de `lazy-mode on`). Les essais écartés après mesure (speculative
prefill lossy à cache de prompt à 0 %, draft adaptatif à -2 % sous le fixe,
drafter DFlash de gpt-oss refusé au chargement, d'où la
[PR #62](https://github.com/halo-box/strix-llama.cpp/pull/62) pour les futurs
drafters à biais) et la contrepartie du découpage des mat-vec batchés
([issue #50](https://github.com/halo-box/strix-llama.cpp/issues/50)) y sont
détaillés.

### Règles apprises sur ce moteur

- **Les points de reprise du cache de prompt sont pris aux frontières de
  micro-lot.** Un `ubatch-size` géant annule donc le cache de prompt : sur
  Flash-Next à `ubatch` 16384, un tour suivant à 20k tokens ne restaurait que
  18 % du contexte, contre 79 % à 4096, pour 8 % de prefill en moins. C'est
  aussi pourquoi `--bench-cache` est **aveugle sur cette section** : son prompt
  de 1 399 tokens tient dans un seul micro-lot, aucun point de reprise n'est
  pris, l'outil affiche 0 % et ne mesure rien. Sur cette section, la seule
  mesure valable est un prompt long.
- **`batch-size` / `ubatch-size` 16384 est une erreur de segmentation**
  (code 139) dès un prompt de 8k tokens sur tous les modèles sauf Flash-Next,
  et coûte environ 33 Gio de tampons. `generate_models_ini` refuse toute valeur
  au-delà de 4096 hors liste blanche (`INI_BIG_BATCH_OK`), y compris quand elle
  vient d'une surcharge `--spec-ab`. Monter le micro-lot ailleurs a été mesuré
  et écarté : sur le 27B, `ubatch` 4096 perd sur les trois axes à la fois
  (cache long 90 % contre 97, prefill -15 %, décode -20 %).
- **`lazy-mode on-direct` est obligatoire avec `load-mode none`** sur
  Flash-Next : c'est lui qui laisse sur disque la table n-gram
  `per_layer_token_embd` de 28,8 Go, que `load-mode none` chargerait sinon
  entièrement en mémoire.
- **`--load-mode mmap` est disqualifié** : DeepSeek met plus de 13 minutes à
  charger. `none` partout.
- **DeepSeek est servi seul** : 9 Gio libres une fois chargé, 206 s de
  chargement. Aucun autre modèle ne tient à côté, la garde mémoire des
  `--bench` évince le reste avant de le charger.
- **`GGML_CUDA_ENABLE_UNIFIED_MEMORY` est interdit** sur ce runtime : chaque
  allocation passerait par `hipMallocManaged` et la sortie se corrompt. La
  variable n'est plus exportée nulle part dans le dépôt, et un test de
  `tests/sh-unit.sh` interdit sa présence dans `docker-compose.yml`.
- **`seccomp=unconfined` est exigé par ROCr**, dont les ioctl du KFD sortent du
  profil seccomp par défaut de docker. C'est le seul assouplissement du
  conteneur, et il est compensé : `cap_drop: [ALL]`, `no-new-privileges`,
  aucun `privileged`, aucun accès à `docker.sock`, `~/models` monté en lecture
  seule et un seul volume inscriptible hors du parc
  (`~/.local/state/llm-setup/cache`).

![Prefill : fork Vulkan0 contre moteur conteneurisé ROCm0](../../docs/graphs/prefill.svg)

![Décode : fork Vulkan0 contre moteur conteneurisé ROCm0](../../docs/graphs/decode.svg)

![Écart du moteur conteneurisé, en % du fork Vulkan0](../../docs/graphs/ecarts.svg)

Ces trois figures sont générées par `python3 py/perf_graphs.py` depuis
`docs/perfs.tsv` (deux séries : fork Vulkan0 et moteur conteneurisé ROCm0) : à
régénérer, avec le TSV mis à jour, dès que la table ci-dessus change.

## Fichiers de configuration

À côté du script, locaux et non versionnés (propres à la machine) :

| Fichier | Rôle |
|---|---|
| `preload.conf` | Modèles préchargés, un par ligne |
| `spec-nmax.conf` | Modèle = `spec-draft-n-max` retenu par les mesures |
| `spec-ngram.conf` | Modèle = `spec-ngram-map-k-size-m` retenu par les mesures |
| `logs/spec-tests.log` | Journal TSV des runs `--spec-test` |
| `logs/bench.log` | Journal TSV des `--bench` (build et mode EC ; comparé au run précédent, cf. [Mesurer](#mesurer)) |
| `logs/bench-parallel.log` | Journal TSV des `--bench-parallel` |
| `logs/bench-agentic.log` | Journal TSV des `--bench-agentic` (une ligne par scénario, colonne `N` en queue = boucles simultanées) |
| `logs/bench-cache.log` | Journal TSV des `--bench-cache` |
| `logs/bench-load.log` | Journal TSV des `--bench-load` |
| `logs/bench-prefill.log` | Journal TSV des `--bench-prefill` (une ligne par requête, ubatch et mode EC en colonne) |
| `logs/spec-batch.log` / `.tsv` | Journal des balayages `tools/bench-spec-batch.sh` |
| `logs/spec-isolate/<tag>/` | Sorties de `tools/spec-isolate.sh` : `serveur.log`, `mesures.tsv`, `gen-*.txt` |
| `logs/qualif/<tag>/` | Sorties de `tools/qualif-modele.sh` : un journal par étape (`01-sanity.log` … `07-agentic.log`, dont `04b-prefill.log`) et `resume.md` (tableau de perfs) |

Versionnés, dans ce dossier (ils décrivent ce qu'on construit, pas la
machine) :

| Fichier | Rôle |
|---|---|
| `Dockerfile.rocm-strix` | Copie vendorisée du Dockerfile amont (PR 133) et révisions épinglées (`ARG ENGINE_REV`, `ARG ROCM_SYSTEMS_REV`) ; écarts et resynchronisation dans [`AMONT.md`](AMONT.md) |
| `patches/` | Les deux patchs que le build applique au moteur |

Côté `~/models/` : `models.ini` et `.env`, tous deux générés (ne jamais les
éditer : relancer `--preload` ou `--setup` pour le ini, `--start` pour le
`.env`). Le routeur ne lit `models.ini` qu'au démarrage : toute modification
demande un `--restart`.

## Ajouter un modèle

Tout se passe dans `lib/models.sh` : un bloc de deux appels, à la position
voulue dans le ini (l'ordre de déclaration est l'ordre d'émission), puis
`./setup-llm.sh --setup` télécharge le GGUF, régénère `models.ini` et propose
le redémarrage. Rien d'autre à toucher.

```bash
# Mon-Modele 7B : pourquoi ce repo et ce quant (taille, reco amont, date)
download_hf mon-modele-7b "org/Mon-Modele-7B-GGUF" \
  MON_MODELE_7B_PATH="Mon-Modele-7B-UD-Q4_K_XL.gguf"

# Mon-Modele 7B : justification des réglages (sampling officiel, cache,
#   contraintes) ; ce commentaire est la connaissance métier du modèle
llama_model mon-modele-7b "
model            = $MON_MODELE_7B_PATH
ctx-size         = 32768
cache-ram        = 2048
temp             = 0.7
top-k            = 20
parallel         = 4"
```

- `download_hf <dossier> <repo> VAR=<fichier>` déclare le fichier (chemin,
  inventaire pour `--cleanup`, téléchargement) ; `download_hf_shards` pour un
  modèle en shards (shard 00001 et sous-dossier de quant) ;
- `llama_model <section> "<corps ini>"` déclare la section ; deux sections
  peuvent partager le même `*_PATH` (Flash-Next et sa variante `-large-ub`
  depuis le 22/09/2026 ; Ornith du 15 au 22/09/2026 ; Qwen3.8-27B jusqu'au
  13/09/2026 ; lfm2.5 le 15/09/2026), et les garde-fous de préchargement en
  dérivent ;
- `groupe "; --- titre ---"` avant le premier `llama_model` d'une famille.

La suite (justesse, spéculation, mesures, récap partageable) est la procédure
en sept étapes de la skill locale `.claude/skills/ajout-modele/SKILL.md`,
résumée dans `AGENTS.md`.

## Outils (tools/)

| Fichier | Rôle |
|---|---|
| `bench-spec-batch.sh` | Courbe brute `t_forward(batch)` par `llama-bench` dans l'image, hors service (pour régler, préférer `--spec-ngram-tune`) |
| `spec-isolate.sh` | Test isolé d'un réglage spéculatif sur un `llama-server` jetable dans l'image avant déclaration dans `lib/models.sh` |
| `qualif-modele.sh` | Qualification enchaînée (étapes 3, 5, 6 et 7 de la skill `ajout-modele`) d'un modèle déjà déclaré et servi |
| `bench-depth.sh` | Prefill et décode selon la profondeur de contexte (`llama-bench -d` de l'image) avec tour simulé |
| `py/perf_graphs.py` | Régénère les trois SVG de `docs/graphs/` depuis `docs/perfs.tsv` (barres pleines, fond blanc, sans dépendance ni service) |

Détails d'usage et variables :

- `bench-spec-batch.sh` : variables `DEV=ROCm0`, `IMAGE`, `BATCHES`, `REPS`,
  `DEPTH`, `FA`. Analyse par `py/batch_curve.py`, journal
  `logs/spec-batch.log` + `spec-batch.tsv`.
- `spec-isolate.sh <tag> -- <args llama-server...>` : monte un serveur jetable
  sur `PORT` (8099, publié sur `127.0.0.1`, conteneur nommé supprimé par trap
  via `docker rm -f`), mesure acceptance, prefill, décode et sanité
  (`py/spec_isolate_bench.py`), puis relance le service. Variables : `PORT`,
  `NP` (salve simultanée en plus), `PASSES`, `PROMPTS`, `MAX_TOKENS`, `OUT`,
  `IMAGE` (autre image docker, pour mesurer un patch sans toucher au moteur
  servi). Refuse de démarrer si un `--bench*` / `--spec*` ou un conteneur
  `bench-agentic-*` tourne. Sorties dans `logs/spec-isolate/<tag>/` ; à
  confirmer ensuite sur le service par `--spec-ab`.
- `qualif-modele.sh <section>` : enchaîne `--bench-sanity`, `--spec-ab` sur
  `spec-refactor.txt` puis `spec-test.txt`, `--bench`, `--bench-prefill
  4000,32000`, `--bench-cache`, `--bench-load` et `--bench-agentic` (une étape
  à la fois, un seul GPU), lit drafter et `size-m` réels dans `status.args` de
  `/v1/models`, et écrit `logs/qualif/<tag>/resume.md` plus un journal par
  étape. Options : `--passes`, `--size-m`, `--sans-agentic`, `--sans-cache`,
  `--sans-load`, `--sans-prefill`, `--tag`. Une étape en échec n'arrête pas les
  suivantes (code de retour non nul), **sauf la justesse** : un moteur qui
  répond faux arrête la qualification. Refuse de démarrer si un `--bench*` /
  `--spec*`, un `spec-isolate.sh` ou un conteneur `bench-agentic-*` tourne.
  N'écrit ni `lib/models.sh` ni les `.conf` ; ne joue ni le test isolé ni
  `--spec-tune`.
- `bench-depth.sh` : variables `DEV` (`ROCm0`), `DEPTHS` (`0,16384,32768`),
  `PP` (`2048`), `TG` (`128`), `REPS` (`2`), `CTK`/`CTV` (`f16`), `FA`
  (`auto`), `PROFILE_PP` / `PROFILE_GEN` (`2000` / `3000`, tour simulé),
  `IMAGE`, `OUT` / `TSV`. Journal `logs/bench-depth.log` + `.tsv`.
- `python3 py/perf_graphs.py [<tsv> [<dossier>]]` : à relancer après toute
  modification de `docs/perfs.tsv`.

Les scripts shell visent le service de la machine où ils tournent,
`http://localhost:8009` (`SERVER_PORT`, `SVC_URL`, `SPEC_TEST_URL`) : ils se
lancent sur la machine du service.

## FAQ

**Un modèle échoue au chargement, ROCm0 a disparu.**
`--list-devices` demande ses devices à l'image du service et alerte si `ROCm0`
manque : c'est le device de tout le ini, sans lui rien ne charge. Reconstruire
l'image (`--image-build`) et vérifier `/dev/kfd`, `/dev/dri` et les groupes
`render` et `video` de l'hôte.

**Je peux éditer models.ini ?**
Non, il est régénéré par `--setup`, `--preload` et `--spec-*`. Éditer les
fichiers `.conf` ou `lib/models.sh`.

**Pourquoi `parallel = 1` sur les modèles spéculatifs ?**
Par choix mesuré, pas par interdit. La contrainte « `-np` supérieur à 1 et
`--mmproj` non supportés avec MTP » (citée ici jusqu'au 15/09/2026) venait
d'une doc unsloth de juin/juillet 2026 et n'existe pas dans la dorsale
`strix-llama.cpp` servie (vérifié le 15/09/2026 sur `0007bc6` : tous les slots
sont draftés en un appel, `draft-dflash` et `draft-dspark` sont
multi-séquences, `draft-mtp` est vectorisé par séquence ; `mmproj` et drafter
cohabitent aussi sur Flash-Next depuis le 17/09/2026, cf. `lib/models.sh`).

La campagne du 15/09/2026 (`--bench-parallel`, `tools/spec-isolate.sh NP=N`,
`--bench-agentic <m> 2 N`, mesurée sur ggml-vulkan et non rejouée sur l'image)
a montré que le rendement en charge suit `parallel x (n-max + 1)` contre le
seuil des 8 colonnes du noyau mat-vec : au-delà, l'agrégé retombe sous x1
(27B DFlash np 2 x0,89, Coder-Next np 2/4), le MTP multi-slot s'effondre même
sous le seuil, et en boucle agentic réelle DeepSeek à 2 boucles n'apporte que
x1,16 de tâches pour une latence doublée. D'où `parallel = 1` sur tout modèle à
drafter ; détail chiffré par modèle et retrait des variantes `-parallel` dans
`lib/models.sh` et [docs/HISTORIQUE.md](../../docs/HISTORIQUE.md) (« Multi-slot
et drafters » et « Variantes -parallel retirées »).
