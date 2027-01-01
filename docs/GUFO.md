# gufo : état courant et suivi

[gufo](https://github.com/gufo-org/gufo) est un moteur d'inférence HIP (MIT)
spécialisé Strix Halo (`gfx1151`), intégré comme runtime du dépôt
(`runtime/gufo/`, contrat dans [`runtime/CONTRAT.md`](../runtime/CONTRAT.md)),
exclusif avec le service `llama-cpp-rocm-strix` sur `:8009`.

- Installation, modèles servis, pilotage et bancs :
  [`runtime/gufo/README.md`](../runtime/gufo/README.md).
- Journal daté (évaluation initiale, releases, enquêtes, mesures et tickets
  clos) : [`docs/HISTORIQUE-GUFO.md`](HISTORIQUE-GUFO.md).

## État et verdict

État au 01/01/2027 :

- **En service** : image épinglée dans [`runtime/gufo/IMAGE`](../runtime/gufo/IMAGE),
  derrière `llama-swap` (`runtime/gufo/gufo-llama-swap.yaml`, seul endroit où
  sont décrites les lignes de commande).
- **Verdict** : bien configuré (`--cache-disk`, sessions dimensionnées), gufo
  exécute la boucle agentique en ~30 % de temps en moins que le service sur le
  27B et Flash-Next, avec un prefill ×1,7 à ×3. Il ne remplace pas le service :
  GGUF imposés (pas de quants libres ni de fine-tunes hors format), pas de
  spéculatif n-gram, et un seul gros modèle en mémoire à la fois (bascule de
  30 à 65 s via `llama-swap`).
- **Usage courant (code)** : `qwen4-35b-a3b` (Q4) pour le code courant (le plus
  rapide), `code-qwen4-35b-a3b-lora-high` (le même avec une LoRA, `high` par défaut) pour coder sous omp ou pi,
  `qwen4-35b-a3b-q8` pour une revue où la fiabilité prime ;
  `qwen3.8-flash-next`, `qwen3.8-27b` (et `qwen3.8-27b-lora` pour coder sous pi), `inkling-2-mini`,
  `nemochonk-nano-95b-a7b` (MTP, images ; 16/16 en agentique, plus lent que
  Qwen4 sur le code) et `deepseek-v4.1-flash` (experts lus sur le SSD)
  disponibles à la demande, plus TTS, ASR, Qwen-Image, YuE2 (musique) et Clef-2 (décision) sur le même `llama-swap` (détail et graphes dans
  `runtime/gufo/README.md`).

## Paramètres de gufo et leur origine

Dernière confrontation à la doc amont et à `gufo serve llm --help` :
**31/12/2026 (`v0.46.0`)**. Aucun défaut d'option posée ici n'a changé ; les
options sans usage ici (`--cache-disk-max-age`, `--cache-events`,
`--no-download`, `--steering-*`, `--tp-*`) ne
sont pas posées.

| Paramètre | `gufo-llama-swap.yaml` | Défaut gufo | Origine |
|---|---|---|---|
| `--context` | `262144` (27B, Flash-Next, DeepSeek V4.1) ; `524288` (Inkling, Qwen4, NemoChonk) | contexte natif | nous (explicite pour rester aligné sur `capabilities.context`) |
| `--sessions` | `2` (27B, Inkling, Qwen4, NemoChonk), `3` (Flash-Next), `1` (DeepSeek V4.1) | `1` | 2 évite l'éviction par les requêtes annexes ; 3 pour les sous-agents sur Flash-Next ; 1 sur DeepSeek pour maximiser son cache d'experts |
| `--think`, `--reasoning-effort` | `off` ; `on` et `medium` (27B, avec ou sans LoRA) ; `on` et `high` (`code-qwen4-35b-a3b-lora-high`) | `xhigh` (Qwen) / `high` (DeepSeek, NemoChonk) | nous (équivalent nothink, activable par requête côté client ; 27B en `medium` car sans réflexion il peut boucler en agentique, désactivable par requête ; `high` pour la LoRA, niveau où elle a été mesurée ; NemoChonk ne coupe jamais la réflexion, `off` vaut `low`) |
| `--reasoning-budget` | `32768` (Qwen, NemoChonk), `512` (Inkling), non posé (DeepSeek V4.1) | `-1` (illimité) | nous (borne les requêtes qui activent la réflexion ; `512` car Inkling réfléchit même en `--think off`) |
| `--cache-disk` | activé, 16 Gio par modèle (dossier dédié sous `GUFO_CACHE`) | désactivé | nous (survit aux bascules et redémarrages ; dossiers créés par `rt_gufo_avant_demarrage`) |
| `--lora` | LoRA omp-v3 (`code-qwen4-35b-a3b-lora-high`), think-pi-adapted (`qwen3.8-27b-lora`) et pi-adapted (`nemochonk-nano-95b-a7b-lora`), échelle 1 | aucune | nous (omp-v3 : réflexion bien plus courte sous omp et pi, décode -13 à -15 % ; think-pi-adapted : revues du 27B plus courtes sous pi ; pi-adapted : un peu moins d'appels d'outils pour NemoChonk ; analyse dans [`HISTORIQUE-LORA-GUFO.md`](HISTORIQUE-LORA-GUFO.md)) |
| `--expert-cache-bytes` | `90 Gio` (DeepSeek V4.1 seul) | défaut gufo | nous (compromis débit / marge mémoire ~9 Gio) |
| échantillonnage, `--max-tokens`, spéculatif | non posés (défauts gufo) | profil officiel, `-1` (EOS), adaptatif | gufo (surchargeable par requête) |

Contraintes actives :

- **Configuration stable** : modifier `--sessions` ou les paramètres d'un
  modèle invalide son cache disque.
- **Un seul modèle par client agentique** : tous les rôles (principal et tâches
  annexes) doivent viser le même LLM, sinon chaque requête annexe déclenche une
  bascule.
- **Marge mémoire** : Flash-Next + TTS + ASR occupent ~116 Gio (9 Gio de
  marge) ; Qwen-Image partage le groupe exclusif des LLM et coûte une bascule
  dans les deux sens.
- **Contournement actif** : `ttl: 60` sur la transcription (`qwen3-asr-1.7b`)
  pour éviter l'occupation GPU à 100 % au repos au-delà de 8 files matérielles
  (gufo#272).

## Suivi en amont

Suivi en lecture seule par [`runtime/gufo/tools/gufo-amont.sh`](../runtime/gufo/tools/gufo-amont.sh)
(compte `c4software`). Les lignes `| #NNN |` de la section « À surveiller »
ci-dessous sont la liste lue par le script. Une PR mergée y reste jusqu'à la
montée dans une version qui la contient ; les tickets clos ou abandonnés en
sortent (leur bilan reste dans `docs/HISTORIQUE-GUFO.md`).

### À surveiller

| Ticket | Sujet | État |
|---|---|---|

Aucun ticket suivi en ce moment.

### Checklist de montée de version

À dérouler dans l'ordre à chaque nouvelle release de gufo :

- **Étapes 1 à 3 en lecture seule** : rien n'est appliqué (image, réglage,
  contournement, modèles à remesurer) sans question posée à l'utilisateur et
  réponse reçue, une question par décision.
- **Validation en debug d'emblée** : `remesure.sh` active `-v` et garde les
  sessions pi par défaut (appel direct `agentic.sh` : `DEBUG=1 PI_SESSIONS=1`)
  afin qu'un incident rare laisse toujours son transcript.

1. **Ce qui a changé** (lecture) :
   - `runtime/gufo/tools/gufo-amont.sh` (releases, images, commits, tickets
     suivis) ;
   - `runtime/gufo/tools/gufo-amont.sh release <tag>` et `CHANGELOG.md` amont ;
   - `runtime/gufo/tools/gufo-amont.sh ticket <n> 3` pour chaque ticket suivi
     qui a bougé et chaque PR touchant le cache, le serveur ou nos modèles.
2. **Documentation, poids et CLI** (lecture) :
   - `runtime/gufo/tools/gufo-amont.sh diff <version épinglée> <nouvelle>` :
     diff de doc (attention : l'API GitHub tronque à 300 fichiers, compléter
     par le `CHANGELOG` si signalé) et diff complet des fichiers de poids
     (`models.lock.json`, `model-identities.json` ; un poids changé impose
     `--setup <modèle>` et remesure) ;
   - comparer `docker run --rm --entrypoint gufo <image> serve llm --help`
     entre l'image épinglée et la nouvelle sur `silentchuck` ;
   - confronter au tableau « Paramètres de gufo et leur origine ».
3. **Contournements encore utiles ?** (lecture) : `ttl: 60` sur la
   transcription (#272), `capabilities.context` de `llama-swap`, GGUF refusés.
4. **Questions à l'utilisateur** : monter ou non ; modèles à remesurer ;
   chaque réglage ou contournement à changer ; machine libre (les bancs coupent
   le service sur `:8009`).
5. **Appliquer ce qui a été accepté** : éditer `runtime/gufo/IMAGE` (et
   `runtime/gufo/gufo-llama-swap.yaml` si convenu), lancer `./tests/sh-unit.sh`
   et `bash -n`, commiter avec la raison, pousser ; sur `silentchuck`,
   `git pull --ff-only` puis `LLM_RUNTIME=gufo ./setup-llm.sh --setup image`
   (et `--setup <modèle>` si des poids ont changé).
6. **Remesurer** (un GPU, en séquence) :
   `nohup runtime/gufo/bench/remesure.sh <cas...> > ~/llm/gufo-test/remesure.log 2>&1 &`
   (`SANS_CACHE=1` optionnel). Enchaîne `run.sh` (**justesse d'abord** : arrêt
   en code 3 si `sanity` KO), `agentic.sh`, archivage des journaux dans
   `GUFO_DATA/resultats/agentic/<date-heure>-<version>/`, bilan `journal.py` et
   relance du runtime qui servait.
7. **Lire les journaux** : pas seulement les débits — vérifier l'absence de
   ligne `ATTENTION` de `journal.py` (client étranger, erreur),
   `event=capture_refused`, `cache_miss_reason`, premier token des petites
   requêtes et acceptance du spéculatif.
8. **Documenter et répondre** : ajouter l'entrée de release en tête de
   `docs/HISTORIQUE-GUFO.md` ; mettre à jour ici la date de confrontation des
   paramètres et le tableau « À surveiller » ; rédiger toute réponse à un
   ticket amont et la **montrer à l'utilisateur avant publication**.
9. **Vérifier l'usage réel** : `remesure.sh` relance le runtime qui servait ;
   vérifier `/v1/models` et une requête avec `stop` par le proxy (plus voix /
   transcription si touchés).
