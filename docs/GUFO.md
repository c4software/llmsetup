# gufo : état courant et suivi

Document de travail sur [gufo](https://github.com/gufo-org/gufo), moteur
d'inférence spécialisé Strix Halo, évalué le 24/09/2026 face au moteur du
service puis servi à sa place sur `:8009` (les deux ne tiennent pas ensemble
en mémoire). Depuis le 09/10/2026 c'est un **runtime** du dépôt
(`runtime/gufo/`, contrat dans `runtime/CONTRAT.md`), au même rang que le
service, qui est le runtime `llama-cpp-rocm-strix` : on bascule de l'un à
l'autre par `./setup-llm.sh --runtime <nom>`. Pilotage et bancs sont versionnés
dans `runtime/gufo/`, sans intégration au routeur du service. Le détail daté
(évaluation, releases, tickets, mesures) est dans le journal
[`docs/HISTORIQUE-GUFO.md`](HISTORIQUE-GUFO.md) ; ce document n'en garde que
la synthèse et ce qui sert au travail courant.

État au 02/12/2026 :

- **Verdict** : bien configuré, gufo fait le même travail agentique que le
  service en 30 % de temps en moins sur le 27B et Flash-Next, sans le
  remplacer (section « Verdict »).
- **En service** : image épinglée par la ligne de `runtime/gufo/IMAGE`, seul
  endroit où la version courante est écrite (historique des montées dans
  « Versions : synthèse » et `docs/HISTORIQUE-GUFO.md`), remesurée à chaque
  montée ; derrière llama-swap, en `--think off` avec `--reasoning-budget`
  (32 768 pour les Qwen, 512 pour Inkling, depuis le 26/11/2026), 2 sessions
  (3 pour Flash-Next, depuis le 26/11/2026), cache disque 16 Gio par dossier
  (un par modèle : Flash-Next, le 27B, DeepSeek depuis la 0.30.0, Inkling
  depuis son ajout), plus de staging (ignoré par tous les modèles depuis la
  0.30.0) ; réglages dans « Paramètres de gufo et leur origine ».
- **Tickets** : les ouverts qui bougent encore sont dans le tableau
  « À surveiller ». Notre ticket #388 (boucle d'appels d'outils de
  Flash-Next) a été fermé le 03/10/2026 ; sa synthèse est dans « Ticket #388 ».

## Ce qu'est gufo

- Moteur HIP écrit à la main pour gfx1151, licence MIT. Testé au commit
  `9cad139` (image `ghcr.io/gufo-org/toolboxes/gufo-runtime:latest` du 24/09,
  ROCm 7.2.3 embarqué, `gufo diagnose` en PASS sur bigchuck), remesuré au
  commit `d9a84f1` le 26/09/2026 (les deux premières mesures précèdent toute
  release : la v0.1.0 n'est publiée que le 28/09/2026), puis suivi de release
  en release (sur silentchuck depuis la v0.11.0 ; « Versions : synthèse »).
- Pas un llama.cpp : noyaux spécialisés par modèle et par forme de matrice,
  en partie adaptés de llama.cpp / ggml (MIT, cf. leur
  `THIRD_PARTY_NOTICES.md`) et de ds4 (antirez) pour DeepSeek.
- Modèles de texte servis ici : Qwen3.8-27B, Qwen3.8-Flash-Next, DeepSeek V4
  Flash (trois à l'évaluation ; DeepSeek retiré le 08/12/2026, gufo 0.41.0
  ne le proposant plus), Inkling 2 Mini depuis la 0.37.0, Qwen4-35B-A3B
  à l'essai depuis la 0.40.0 (son Q8 servi à côté du Q4 depuis le
  12/12/2026, 0.42.0), DeepSeek V4.1 Flash depuis le 09/12/2026 (0.41.0,
  experts lus sur le SSD) ; plus de l'audio, de l'image et de la vidéo.
- Un modèle par processus, pas de routeur, pas de n-gram ; budget de
  raisonnement depuis la 0.18.0 (#524), absent à l'évaluation ; API OpenAI compatible (`timings` au format llama.cpp dans le
  flux, `/metrics` sans compteur de cache ni de secondes).
- GGUF imposés. Refusés au chargement : notre Flash-Next Signal AP-Q4_K_XL
  (tenseur `output_hc_down.weight` en `IQ4_NL`) et notre DeepSeek UD-IQ3_XXS
  unsloth (format de stockage des experts). Seul le 27B (UD-Q4_K_XL + DFlash 2
  Q8_0 à l'évaluation ; drafter DFlash 2 Q4_K_M de gufo depuis le 24/10/2026)
  passe avec la cible du parc.

## Évaluation du 24/09/2026 : synthèse

Face à l'image `llm-rocm-strix`, série `strix-8c1c282+r7dda3ac`, sur les trois
modèles de texte de gufo. Protocole, tableaux complets, cache et sessions
réelles dans le journal (« Évaluation face au service »).

- **Banc HTTP**, 27B à fichiers identiques : prefill 547 contre 263 t/s
  (+108 %), décode en prose 48,9 contre 35,7 t/s (+37 %). Flash-Next et
  DeepSeek sur des quants différentes (gufo refuse les nôtres) : prefill
  +69 % et +212 %.
- **Boucle agentique pi**, 16/16 partout. Avec cache disque : 27B 40 contre
  57 s par passe, Flash-Next 31 contre 44 s, soit 30 % de temps en moins,
  90 % du prompt repris. Sans cache disque : 27B 56 contre 57 s, Flash-Next
  39 contre 44 s, gufo ne reprenant pas le préfixe commun d'une nouvelle
  conversation (14 débuts sur 16 recalculés).
- **Cache, ce qui conditionne le réglage** : le préfixe commun de deux
  conversations ne se reprend qu'avec `--cache-disk` ; le staging par défaut
  refuse les points de reprise trop gros (27B le 24/09, en silence à
  l'époque ; sessions réelles de Flash-Next le 26/09, journalisé depuis
  #279), d'où 8 Gio ; `--sessions 2` évite qu'une requête
  annexe évince la conversation (7 Gio de plus sur Flash-Next), la
  troisième session (25/11/2026) sert les sous-agents lancés en parallèle ; changer la
  configuration du serveur vide le cache disque, la fixer une fois pour
  toutes.
- **Sessions réelles** (Claude Code via le proxy, omp, pi) : 86 à 93 % du
  prompt repris ; la reprise « un tour en retard » de Claude Code venait de
  llm-proxy, corrigé le 24/09/2026.
- **Récupérer ses optimisations dans le service** : légalement possible
  (MIT), techniquement coûteux, voie proposée et non lancée (profiler le 27B
  sur les deux moteurs, puis ticket chez halo-box/strix-llama.cpp) ; tableau
  dans le journal.

## Verdict

Bien configuré (`--cache-disk`, staging relevé), gufo fait le même travail
agentique en 30 % de temps en moins que le service sur le 27B (fichiers
identiques) comme sur Flash-Next (quant de base contre le fine-tune Signal),
et il gagne nettement sur les prompts neufs (prefill ×1,7 à ×3). C'est le
premier moteur qui bat le service sur son propre terrain.

Il ne le remplace pas pour autant, faute de :

- quants libres : le fine-tune Signal de Flash-Next et notre quant DeepSeek
  sont refusés, DeepSeek passe en IQ2XXS (comptage à 26k raté le 24/09,
  juste le 29/09 : justesse non établie sur une seule mesure) ;
- routeur : un modèle par processus, donc pas de bascule entre modèles, de
  WebUI ni de préchargement, et tout l'outillage du dépôt (`models.ini`,
  `--spec-tune`, `qualif-modele.sh`) serait à refaire ;
- n-gram : le service décode le code répété 58 % plus vite sur Flash-Next
  (banc HTTP) ; en agentique, gufo gagne quand même ;
- budget de raisonnement (absent à l'évaluation, livré en 0.18.0 par #524 et
  posé depuis le 26/11/2026), et stabilité (quatre releases en quatre jours,
  v0.1.0 le 28/09 à v0.4.0 le 01/10/2026, deux contributeurs principaux ;
  la v0.4.0 régresse en boucle d'outils, #368, la v0.5.0 corrige le
  ralentissement mais pas la boucle de répétition de Flash-Next, qui
  n'est pas une régression : vue aussi en 0.2.0 le 03/10/2026, #388 ;
  nouveaux modèles et quants gelés en amont jusqu'à un produit stable, cf.
  #299).

Pistes, par ordre de faisabilité :

1. Gufo à la place du service pour un seul modèle, le 27B de préférence
   (mêmes fichiers, gain mesuré), lancé par `./setup-llm.sh --runtime gufo 27b` (`--gufo 27b` jusqu'au 09/10/2026) ; les
   autres modèles du parc ne sont alors plus servis.
2. Gufo en second moteur à côté du service, sur un autre port. Points durs :
   la mémoire partagée (27B gufo environ 45 Gio) et deux points d'entrée.
3. Attendre un routeur ou un aiguillage multi-modèle en amont (rien de suivi à
   ce jour).

## Routeur : basculer entre le 27B et Flash-Next par le client

gufo ne sert qu'un modèle par processus et renvoie à llama-swap
(https://github.com/mostlygeek/llama-swap, MIT) pour exposer plusieurs
processus sous une même URL. Le runtime gufo le fait toujours :
llama-swap (v282 depuis le 12/12/2026, v257 avant, épinglé par SHA-256, dans une image dérivée de celle de gufo,
sans socket docker) écoute sur `:8009` et lance `gufo serve llm` pour le modèle
demandé (lignes de commande dans `runtime/gufo/gufo-llama-swap.yaml`). Le
client choisit `qwen3.8-27b`, `qwen3.8-flash-next`, `inkling-2-mini`,
`qwen4-35b-a3b` (à l'essai depuis la 0.40.0), `qwen4-35b-a3b-q8` (depuis le
12/12/2026) ou `deepseek-v4.1-flash` (depuis le 09/12/2026) par le champ
`model` (`deepseek-v4-flash`, IQ2XXS d'antirez, jusqu'au 08/12/2026),
comme avec le routeur llama-server du service.

Mesures du 25/09/2026 (relais sans coût, bascules de 31,4 à 70,4 s, premier
token en 0,3 s sur un modèle déjà chargé) : tableau dans le journal
(« Routeur llama-swap, audio et image »).

Limites :

- un seul modèle à la fois (100 Gio + 45 Gio ne tiennent pas) : chaque
  bascule coûte 30 à 65 s, les fichiers ne restant pas tous en cache ;
- les rôles d'un client agentique (principal, tâches annexes) doivent viser le
  même modèle, sinon chaque requête annexe déclenche une bascule ;
- les autres modèles du parc restent sur le service : llama-swap ne peut pas
  piloter le routeur llama-server (autre image) sans la socket docker, que le
  dépôt s'interdit, et les deux ne tiennent pas ensemble en mémoire.

## Audio et image, derrière le même llama-swap

gufo sert aussi la synthèse vocale (Qwen3-TTS 12Hz 1.7B, trois variantes), la
transcription (Qwen3-ASR 1.7B) et la génération d'images (Qwen-Image-2.1, BF16,
licence non commerciale), sous les routes OpenAI audio et images. Mêmes
`gufo-llama-swap.yaml` et même démarrage : la voix et la
transcription sont chargées À CÔTÉ du modèle de texte (groupes persistants),
Qwen-Image partage le groupe exclusif des LLM.

Mesures du 25/09/2026 dans le journal : synthèse 2,5 fois le temps réel,
transcription en 3,2 s, image 1024² en 90,2 s, Flash-Next + voix +
transcription à 110 Gio.

Limites : 14 Gio de marge seulement avec Flash-Next, la voix et la
transcription chargés (DeepSeek laisse un peu plus, le 27B beaucoup plus) ;
une image coûte la bascule du LLM dans les deux sens ; le flux WebSocket de la
synthèse passe par `/upstream/<modèle>/`, pas par une route de llama-swap ;
voix et transcription plafonnées à 2 files matérielles (`GPU_MAX_HW_QUEUES=1`,
intégré par gufo depuis la 0.2.0 / #317, posé dans le yaml avant) et
transcription déchargée après 60 s sans requête (`ttl: 60`, voix aussi
jusqu'au 25/10/2026), sinon le GPU reste occupé à 100 % au repos au-delà de
8 files (#272, section « Suivi en amont »).

Depuis les clients, par le proxy (`http://llmproxy`, modèles préfixés
`silentchuck/`, `bigchuck/` avant le 09/10/2026) : llm-proxy relaie la
synthèse, la génération et l'édition d'image, route les corps multipart
(transcription, édition) d'après leur champ `model` et sert
`GET /v1/audio/voices` (commit bcaf63e du proxy). Pour pi et omp, l'extension
`tools/gufo-media.ts` ajoute trois outils (`image_generation`, qui écrit un
PNG dans le dossier de travail, `modifier_image` et `parler`, lecture par
`pw-play`, voix intégrée ou décrite par VoiceDesign) et leurs commandes
directes (`/image`, `/image-edit`, `/parler`). Vérifié le 25/09/2026 :
`parler` sous pi en 10,6 s pour tout le tour, `image_generation` (alors nommé
`generer_image`) 512² en 20 étapes sous omp en 90 s pour tout le tour (bascule
vers Qwen-Image, puis retour à Flash-Next pour la réponse).

Variante 40 étapes servie : `Qwen-Image-2.1-heretic` (encodeur de texte
« abliterated »), seule variante servie du 25/09 au 08/11/2026, sans gain
constaté ni banc de régression ; essai détaillé dans le journal. Depuis le
08/11/2026, `Qwen-Image-2.1-Turbo-heretic` à côté (checkpoint officiel
distillé, toujours 8 étapes, même encodeur Heretic, `--setup
qwen-image-turbo` puis `qwen-image-turbo-heretic`, 32,5 Go) : 1024² en
19,8 s chargé, 36,8 s en venant de Flash-Next (08/11/2026, silentchuck).

## Suivi en amont

Tickets et commentaires publiés sous le compte c4software. Suivi par
`runtime/gufo/tools/gufo-amont.sh` (lecture seule, `gh api`, choix du 28/09/2026) :
releases, images publiées, commits récents, état des tickets du tableau
ci-dessous (ses `| #NNN |` sont la liste suivie) et de ceux que nous avons
ouverts ; `ticket <n> [k]` lit un ticket ou une PR et ses commentaires.
Autorisé dans `.claude/settings.local.json`, pour que l'agent n'improvise
plus de commandes `gh`.

### À surveiller

Tickets ouverts et vivants seulement : un ticket fermé, ou ouvert mais
qui ne bouge plus, sort du tableau, ce qu'il a changé reste dans le journal
et dans « Tickets : synthèse » (#388, fermé le 03/10/2026, a sa synthèse
plus bas ; #200, #228 et #239, ouverts mais immobiles, retirés le
14/10/2026 ; #299, fermée le 07/11/2026, retirée le 08/11/2026 ;
l'extension strycast-qwen35moe, abandonnée le 09/11/2026 à la demande de
l'utilisateur ; #861, mergée le 11/11/2026 et livrée en 0.34.0, retirée le
12/11/2026 ; #524, suivie pour un budget de réflexion par requête sur Chat
Completions et Responses que rien en amont ne porte, abandonnée le
18/11/2026 à la demande de l'utilisateur ; #1810, fermé sans suite le
11/12/2026, et #1066, fermé le 11/12/2026 une fois livré en 0.42.0, retirés
le 12/12/2026).

| Ticket | Sujet | État (date de chaque constat dans la colonne) |
|---|---|---|
| #1233 | Génération de musique YuE2 3B (PR de francescobozzo, ouverte le 14/11) : premier fournisseur de `audio_generation` (`POST /v1/audio/music`, route expérimentale de la 0.42.0, #1832, livrée sans modèle) ; chanson de 72 s en 45,5 s sur Linux gfx1151, 47,0 s pour 79,8 s sous Windows après les poids 12 bits sans perte (20/11) | Suivie à la demande de l'utilisateur (12/12) : à réécrire sur `audio_generation` avant merge (ordre de fedeizzo, #1066, 09/12). Une fois livrée : `gufo model install`, et son modèle dans le groupe « gros » de `gufo-llama-swap.yaml` (YuE2 résident à côté de Flash-Next et de la transcription ne tient pas, constaté le 12/12). Essai de la PR le 12/12 (journal, « Release v0.42.0 ») : manifeste refusé par `gufo model install`, chansons 1,15 à 1,19× plus vite que le temps réel, jugées convaincantes ; commentaire publié. ACE-Step 1.5 XL (extension `ace_step` 0.1.0 de D3rPapst, au registre le 11/12) écarté pour l'instant : testé sous Windows seulement, compilé dans le binaire `gufo`, pas un module |

Constat du 29/09/2026 (v0.2.0), non revu depuis : rien n'est suivi en amont
sur d'autres quants (notre `IQ4_NL`), plusieurs modèles par serveur (« HTTP
model replacement not implemented »), un budget de raisonnement (livré
depuis par la 0.18.0, #524).

### Tickets : synthèse

Historique complet dans le journal.

- **#259 et #267, cache entre conversations** : #259 (le nôtre, ouvert le
  24/09/2026) fermé le 07/10/2026 par #473 (plafond de 1 Gio du staging retiré
  en 0.9.1) ; #267 fermé le 03/10/2026 par #386 (préfixe partagé appris en RAM
  en 0.7.0 ; #369 déjà en 0.5.0). Staging de 8 Gio gardé jusqu'au passage de
  chaque modèle au cache par composants, qui l'ignore (Flash-Next 0.14.0, 27B
  0.20.0, DeepSeek 0.30.0 le 06/11/2026 par #1003) : contournement clos
  (historique détaillé dans `docs/HISTORIQUE-GUFO.md` et
  `runtime/gufo/gufo-llama-swap.yaml`).
- **#239, n-gram** : ouvert, deux commentaires de notre part le 24/09/2026,
  conception à pool persistant à suivre à part. Résultat négatif en
  glouton, puis jugé « worth experimenting » par le mainteneur (25/09) ;
  porte le pool persistant de #263 depuis le 28/09. Le 05/10/2026, un tiers
  mesure sur llama.cpp une cascade n-gram CPU puis MTP avec de vrais
  transcripts d'agent : n-gram seul au niveau du sans-spéculation (27,1 %
  d'acceptance), cascade 10 à 20 % plus lente que le MTP seul (pool
  persistant non mesuré). Retiré du tableau le 14/10/2026, immobile.
- **#228, ROCm 10** : verdict gufo, rester sur ROCm 7.2.3 (décode -5 % en
  ROCm 10) ; baisse attribuée le 06/10/2026 à clang 23 et non aux
  bibliothèques ROCm 10, PR #459 mergée le 07/10/2026 et livrée en 0.9.1
  (image toujours en clang 22) ; clang 23 change le texte glouton de
  Flash-Next, portes de qualité à repasser avant d'y passer. Ouvert,
  retiré du tableau le 14/10/2026, immobile.
- **#200, runtime HRX + noyaux Loom** : ouvert depuis août, +3,6 % de
  prefill 27B ; dernier commentaire le 29/08/2026, retiré du tableau le
  14/10/2026.
- **#272, GPU occupé à 100 % au repos** : le nôtre, du 25/09/2026, fermé par
  #317 en v0.2.0. Cause : plus de 8 files de calcul matérielles ouvertes,
  tous processus confondus. De notre contournement (`GPU_MAX_HW_QUEUES=1`,
  `ttl: 60`), seul `ttl: 60` reste, sur la transcription seule depuis le
  25/10/2026 (retiré des voix).
- **#368, régression de la v0.4.0 sur les requêtes avec outils** : le nôtre,
  du 01/10/2026, fermé (ralentissement corrigé par #373 en 0.5.0).
- **#299, Qwen3.6-35B-A3B (`qwen35moe`)** : PR de slimsami ouverte le
  27/09/2026, suivie pour Ornith-1.5-35B-A3B (même architecture). Mise en
  attente par le mainteneur le 30/09 (pas de nouveau modèle avant un produit
  stable) ; slimsami bascule vers son fork Strycast fin octobre, puis publie
  le 06/11 une extension externe (35B et Ornith 1.5 122B, Q4_K_M compris) ;
  PR fermée le 07/11/2026 par fedeizzo au profit de cette extension, suivie
  dans « À surveiller » du 08/11 au 09/11/2026, puis abandonnée à la demande
  de l'utilisateur (entrée au registre officiel le 09/11, non intégrée).
  Chiffres annoncés dans le journal.
- **#1810, mode spéculatif `dmtp`** : fork de WojciechLyskawa (Qwen4 Q4 :
  98,7 → 122,0 t/s en code court, 68,4 → 87,8 à 16k), suivi du 08/12 au
  12/12/2026 à la demande de l'utilisateur, l'acceptance limitant Qwen4 en
  usage réel. Fermé sans suite le 11/12/2026 par francescobozzo, non mergé :
  réimplémenté sur main, `dmtp` reste derrière DFlash2 à tout nombre
  d'utilisateurs (Qwen4 UD-Q4_K_XL, sampling par défaut : 124,6 contre
  134,3 t/s à 1, 217,3 contre 228,2 à 8, -5 à -10 %). Le drafter DMTP ne
  devine pas mieux (3,87 tokens acceptés par cycle contre 3,95 : premier
  token meilleur, 79 % contre 75 %, suite moins bonne) et coûte 1,7 ms de
  plus par cycle ; le gain du fork venait d'un DFlash2 plus faible que celui
  de main. À revoir seulement si un drafter DMTP mieux entraîné paraît.
- **#1066, capacités d'extension (upscale Real-ESRGAN)** : fermé le
  11/12/2026, livré en 0.42.0 (#1832) sous forme de modalités
  expérimentales `frame-postprocess` (`/v1/images/upscale`,
  `/v1/videos/upscale`, `/v1/videos/interpolate`), `audio-generation`
  (`/v1/audio/music`, `/v1/audio/sound-effects`) et `object-generation`
  (`/v1/3d/generations`). D3rPapst publie le 11/12 `upscale-gufo-extension`
  0.2.0 sur ce contrat (`gufo serve frame-postprocess`, 1920×1088 en 92 ms
  sur gfx1151, facteurs entiers seulement, un poids par processus). Noté
  sans essai (choix de l'utilisateur du 12/12/2026, après ceux des 17 et
  18/11). Suivi tel qu'il était tenu dans « À surveiller » :
  - **Suivie à la demande de l'utilisateur** (08/11) : proposition d'extension
    pour la musique, le bruitage depuis une vidéo et le post-traitement image et
    vidéo (interpolation, upscale Real-ESRGAN ×4 en 62 ms par image en
    `realesr-general-x4v3`, déjà utilisé sur son fork). Gufo n'a aucun upscale ;
    en attendant, le chat de llm-proxy agrandit par une retouche de
    Qwen-Image-2.1-Turbo (`upscale_model`, 1024² vers 2048² en 182 s le 08/11,
    l'image est redessinée). Une fois livrée : un vrai super-résolveur dans le
    groupe d'images de `gufo-llama-swap.yaml` (poids à convertir, pas fournis
    par gufo), et le bouton *Agrandir* du proxy à rebrancher dessus.
  - **Évolution** : pas de réponse de mainteneur au 08/11 ; le 14/11, D3rPapst
    répond avec `upscale-gufo-extension` (Real-ESRGAN natif HIP, proposée au
    registre par `gufo-org/gufo-extension#12`, appelée par `/v1/images/edits`
    faute de capacité dédiée, côtés multiples de 32, 4 MP au plus).
    `gufo-org/gufo-extension#12` mergée le 17/11 par fedeizzo : extension au
    registre (`gufo extension install upscale`, 0.1.0) ; capacité
    `image_upscale` toujours sans avis de mainteneur au 18/11 (aucun sur #1066
    ni sur #12). Choix de l'utilisateur le 17/11, maintenu le 18/11 : ni essai
    ni réponse pour l'instant.
- **#388** : section « Ticket #388 » plus bas.

### Versions : synthèse

Contenu, choix, mesures et lecture détaillée de chaque version dans
`docs/HISTORIQUE-GUFO.md` (les deux tableaux de remesure y sont aussi,
« Mesures d'une version à l'autre »). Les six versions sans entrée dans le
journal (`v0.15.1`, `v0.24.0`, `v0.27.0`, `v0.38.1`, `v0.39.0`, `v0.40.0`) sont
détaillées sous le tableau.

| Version | Date | Décision | À retenir |
|---|---|---|---|
| image `d9a84f1` | 26/09/2026 | déployée | prefill court de Flash-Next +5 % (#255), décode en prose du 27B -11 % avec l'acceptance ; staging automatique de #279 insuffisant, 8 Gio gardés |
| v0.1.1 (`b0f8673`) | 28/09/2026 | retenue, première image épinglée | gain dans le cache (un tiers de tokens recalculés en moins), pas dans le moteur ; cache disque toujours indispensable |
| v0.2.0 (`992113b`) | 29/09/2026 | retenue | échantillonnage officiel par défaut (#282), macro `qwen` réduite à `--think off` et macro `deepseek` retirée ; #272 corrigé (#317) ; DeepSeek remis en `--think off` après mesure |
| v0.3.0 (`fd1710b`) | 30/09/2026 | non montée | ni noyau, ni cache, ni serveur |
| v0.4.0 (`6aa87fc`) | 01/10/2026 | montée (`7c98484`) puis annulée (`b758eb7`) | 20 à 40 % de temps en plus sur les requêtes avec outils, boucle de 43 min sur Flash-Next (#368) |
| v0.5.0 (`23cacbb`) | 02/10/2026 | non retenue le 02/10, retenue le 03/10/2026 | ralentissement de #368 corrigé ; cache surtout en RAM (#348) ; boucle de Flash-Next toujours là, mais pas une régression (#388) |
| v0.6.0 (`cb46d63`) | 03/10/2026 | non montée, sautée | préfixes en cours partagés entre requêtes concurrentes (#382), sortie sur perte du contexte GPU (#390) |
| v0.7.0 (`aedc129`) | 04/10/2026 | retenue | 16/16 ; préfixe partagé appris en RAM sans `--cache-disk` (#386, ferme #267 : 90 à 91,8 % sans disque, disque gardé) ; `--cache-ram-bytes` explicite (#384), `/slots` et métriques (#389, #403) ; Flash-Next agentique 48,1 t/s |
| v0.7.1 (`96a4647`) | 05/10/2026 | retenue | Flash-Next seul, 16/16 : prefill long +4 à +6 % (#421), agentique 50,7 t/s, 31,8 s/passe ; baisse du prefill court due aux écritures disque, dans les deux versions |
| v0.8.0 (`e03bb91`) | 05/10/2026 | retenue | `/v1/responses` compatible OpenAI / Codex (#434), seul changement ; Flash-Next seul, 16/16, au niveau de la 0.7.1 |
| v0.8.1 (`543300e`) | 06/10/2026 | retenue | outils en syntaxe native sans enveloppe JSON (#441), #446, #447 ; Flash-Next seul (2 séries), 16/16, au niveau de la 0.8.0 ; reprise 91,2 puis 98,4 %, une boucle de vérification sur `creation` (88,7 s, PASS) |
| v0.9.0 (`2e35aaf`) | 07/10/2026 | retenue | points de reprise Flash-Next sans copie (#445), prefill long (#463), #466, #449, `--trace` (#458), `--max-pending-per-client` à 16 (#467) ; Flash-Next 107 Gio (111), 16/16 ; 27B 16/16, agentique identique à la 0.7.0 |
| v0.9.1 (`dea22ce`) | 08/10/2026 | retenue | prefill Flash-Next par blocs de 4 096 (#470, +4 %, 1 481 t/s à 52k), #459 (clang 23), staging sans plafond de 1 Gio (#473, 10,6 Gio résolus sur le 27B, 8 Gio gardés) ; 27B et Flash-Next 16/16 ; écritures lentes non reproduites à l'essai croisé |
| v0.10.0 (`3020d24`) | 09/10/2026 | retenue | prefill et rattrapage MTP Flash-Next (#485, +5 à +7 %, 1 583 t/s à 52k), `/v1/messages` (#469), DeepSeek (#482), RFC cache (#488, #489) ; Flash-Next 16/16 puis 15/16 (boucle sur `creation`, forme de #388) ; 27B 16/16, au niveau de la 0.9.1 |
| v0.11.0 (`e3c0d4c`) | 10/10/2026 | retenue | première livraison de la refonte du cache (#493 à #517), #476, noyaux décode Flash-Next (#518 : +6 à +8 %, 52,7 t/s agentique), #506 ; **mesurée sur silentchuck** (contre 0.10.0 sur cette machine), 27B et Flash-Next 16/16 |
| v0.12.0 (`88090af`) | 11/10/2026 | retenue | snapshots Flash-Next dans la marge device (#549, ferme #487), arguments d'outils en flux (#534), adaptateur inactif (#536), `/v1/messages` (#510, #512, #530) ; 27B et Flash-Next 16/16, 27B identique, Flash-Next agentique 55,7 t/s |
| v0.13.0 (`fcf8bf7`) | 12/10/2026 | retenue | 128 lecteurs n-gram Flash-Next (#551, 133 threads contre 37, gain non lisible ici), `--stall-timeout-ms` (#541, non posée), #557, #544 ; Flash-Next seul, 16/16, reprise 99,1 % sur disque chaud |
| v0.14.0 (`6cdc73c`) | 13/10/2026 | retenue | Flash-Next au cache par composants (#573), repli `hipMallocManaged` (#460) ; **yaml changé** : `GUFO_CACHE/flash-next`, staging retiré de Flash-Next ; Flash-Next seul, 16/16, 1er token petites requêtes 154 ms (256), prefill 52k 1 532 t/s (limites BIOS changées le 13/10) |
| v0.15.0 (`89d6185`) | 14/10/2026 | retenue | correctif #588 (#589, pages sans compactage hôte), prefill large Flash-Next (#571) ; Flash-Next seul, 16/16, 1 601 t/s à 52k (+4,5 %), chargement 79 s (98), reprise 99,1 % sur nouveau format chaud |
| v0.15.1 (`f711612`) | 15/10/2026 | retenue | correctifs du cache Flash-Next (#596, #602) ; Flash-Next et 27B 16/16, au niveau de la 0.15.0 ; sans entrée dans le journal, **détail ci-dessous** |
| v0.17.0 (`2af314b`) | 17/10/2026 | retenue | 0.16.0 sautée ; MTP Flash-Next à vocabulaire réduit (#603 : code +10 à +20 %, agentique 57,0 t/s), #615, #610, #623, #621, #625, #622, mmproj résident (#616, 904 Mo) ; Flash-Next seul, 16/16 |
| v0.17.1 (`a8ed7af`) | 18/10/2026 | retenue | attention en profondeur (#626, prefill +3 à +4 %, 1 667 t/s à 52k), prompt lookup MTP (#613, décode code +16 %, acceptance agentique 92,3 %), #633, #636 ; Flash-Next seul, 16/16 |
| v0.18.0 (`6c682a2`) | 19/10/2026 | montée | blocages Flash-Next (#653), cache disque hors cache de pages (#477, #637), état récurrent dédoublé (#650, 27B), outils non stricts (#643), `--reasoning-budget` (#524, non posé alors), #638 ; Flash-Next seul, 16/16, au niveau de la 0.17.1 |
| v0.19.0 (`7b27845`) | 20/10/2026 | montée | petite tête MTP multi-sessions (#655), brouillons gloutons tarifés (#664), q8_1 (#667), wave64 27B (#660), `/props` (#669) ; Flash-Next (agentique 59,5 t/s, reprise 98,6 %) et 27B (42,7 t/s, reprise 98,4 %, chargement 43 s au banc) 16/16 |
| v0.20.0 (`0c03748`) | 21/10/2026 | montée | 27B au cache par composants (#540, **yaml changé** : `GUFO_CACHE/qwen3.8-27b`, staging retiré de sa ligne ; mémoire 64 398 Mio contre 82 160 ; décode en code 67,1 à 67,4 t/s quand l'acceptance tient, contre 66,1 à 67,3), #676, #680, #681, #683, #609 ; les trois modèles 16/16, DeepSeek chargement 172 à 287 s (72) |
| v0.21.0 (`7110c79`) | 22/10/2026 | montée | capture DFlash2 27B en mémoire épinglée (#688, +2 % prefill, 515 t/s à 52k), décode échantillonné Flash-Next (#699), `--enable-yarn` (#350, sans objet à 262144) ; format instantanés changé (deux Qwen à froid), 27B et Flash-Next 16/16 |
| v0.22.0 (`7b1bf04`) | 23/10/2026 | montée | DFlash2 27B accéléré (#705, prefill +1 à 2 %, 523 à 524,5 t/s à 52k), #707, #714, #703, #677, Windows (#711, #713, #729) ; cache disque 27B invalidé, 27B et Flash-Next 16/16, Flash-Next agentique 61,0 t/s |
| v0.23.0 (`1fafd5a`) | 24/10/2026 | montée | sélecteur Flash-Next (#742, Clang 23+ seul, sans effet en Clang 22), petite tête greedy (#733, #739), `mapped_file` (#734, #738), EmbeddingGemma 2 (#700, #751) ; Flash-Next 16/16 au niveau de la 0.22.0 ; le soir, 27B passé au drafter Q4_K_M et à la vision (mmproj BF16, +0,9 Gio), 16/16 |
| v0.24.0 (`0f1bc87`) | 25/10/2026 | montée | champs llama.cpp neutres (#732), #750, #736, EmbeddingGemma 2 (#759, #770) ; Flash-Next seul, 16/16, chargement 148,6 s ; sans entrée dans le journal, **détail ci-dessous** |
| v0.26.0 (`78d7418`) | 28/10/2026 | montée (0.25.0 sautée) | ROCm 10.1 / Clang 24 (#847 : prefill 27B -4 à -6 %, 494 t/s à 52k, bissecté ; prefill court Flash-Next +6 %), #758 retiré par #850, #708, #845 (RSS TTS 197 Mio, ASR 188 Mio), #795, #827, `--cache-ram-bytes off`, `detail: low` 512² (#774) ; 27B et Flash-Next 16/16 |
| v0.27.0 (`de15fdb`) | 29/10/2026 | montée | Flash-Next (#740, #788), 27B (#779), `cache_persist: false` (#811), logprobs (#814) ; 27B et Flash-Next 16/16 ; sans entrée dans le journal, **détail ci-dessous** |
| v0.28.1 (`12effe3`) | 01/11/2026 | montée (0.28.0 incluse) | 0.28.0 : #874 (27B), Qwen-Image poids depuis fichiers (#830), embeddings (#869, #870) ; 0.28.1 : chaînes MTP arrêtées sous 0,85 (#882, +11 % annoncé, gain en acceptance 92,0 % et réponses courtes 80-82 t/s), lignes prefill (#875) ; `--help` identique, `SERVER.md` embeddings/décompte sans usage ici ; 27B (52k 494, 6,5k 553, 64 734 Mio, chargement 29,3 s, 4 reprises disque sans raté) et Flash-Next (court 1 577, 16 scénarios 72,6 s contre 76,7, reprise 98,4 %) 16/16 |
| v0.29.0 (`883f67b`) | 04/11/2026 | montée | modèles en extensions compilées (#911 à #942), 27B (#988, #995), Flash-Next prefill fusionné (#895, #890, #894, +3,4 à +4,3 %), passes 4 096 (#954), format instantané 19 (#877, cache froid puis 98,5 / 97,9 % à chaud), `--api-key` retiré (#957) ; 27B et Flash-Next 16/16 |
| v0.31.0 (`be7bd3b`) | 06/11/2026 | montée (0.30.0 comprise) | DeepSeek au cache par composants (#1003, #1014, **yaml changé** : `GUFO_CACHE/deepseek-v4-flash`, staging retiré), Flash-Next (#963, #1016, poids Dynamic 3.1 `d96201194f10` #1031), outils sans `items` (#1012) ; les trois 16/16 ; 27B 64 623 Mio, chargement 30,4 s ; Flash-Next 110 117 Mio, chargement 99,5 s, 1re série 74,7 s ; DeepSeek code +15 % |
| v0.32.0 (`c40862f`) | 08/11/2026 | montée | prefill par couches (#1079, #1042, #1080, #1039), `--prefill-chunk` déprécié (#1095), expert partagé Flash-Next (#1048), outils stricts (#1059, #1052), budget (#1064), extensions chargeables (#1077) ; 27B (65 307 Mio, chargement 32,8 s, cache froid puis chaud) et Flash-Next (109 644 Mio, chargement 96,4 s, cache conservé) 16/16 |
| v0.33.0 (`77dff82`) | 09/11/2026 | montée | calibrage expert partagé Flash-Next (#1112, Windows), cache (#1104, #1117), options d'extension image (#1050) ; 27B (cache conservé) et Flash-Next (cache froid) 16/16 ; strycast-qwen35moe abandonnée |
| v0.34.0 (`2845939`) | 12/11/2026 | montée | recul MTP (#912), live frontier (#1154), outils (#1146, #1128, #1168), options `--draft-*` dépréciées (#1124), `serve image --lora` (#861) ; 27B (cache froid) et Flash-Next (cache chaud, 2 séries) 16/16 ; 27B requalifié sur Dynamic 3.1 (`ce331efc`, #1167, 16,45 Gio) |
| v0.35.0 (`0260e11`) | 17/11/2026 | montée | tête MTP Flash-Next en Q4_K (#1209), points 27B dans le prefill (#1224), fins de réponse écrites et éviction par lignée (#1183), multipart strict RFC 7578 (#1176, vérifié par llm-proxy) ; 27B, Flash-Next et DeepSeek 16/16 |
| v0.36.0 (`4a7d8c6`) | 23/11/2026 | montée | Flash-Next MoE wave32 / WMMA Q8 / graphes HIP (#1321, agentique 70,5 t/s) et passes 14K (#1265, 52k 1 810 t/s), cache sur pages de session (#1308, 27B 59 977 Mio, agentique 47,3 t/s), restaurations parallèles / SDMA (#1271, #1291), RAM rendue (#1275), DeepSeek KV partagé (#1264) ; les trois 16/16 |
| v0.37.0 (`684b716`) | 25/11/2026 | montée le 26/11 | Inkling 2 Mini (#1340, **ajouté** en groupe « gros », DSpark et mmproj, `--think off`), serveur HTTP Rust (#1366), grammaire bornée (#1388, #1387), tête MTP arrondie pareil seule et en lot (#1397) ; 27B et Flash-Next 16/16 (Inkling mesuré ensuite le 26/11) |
| v0.38.1 (`512920a`) | 30/11/2026 | montée (0.38.0 comprise) | Flash-Next décode solo (#1459, #1433, #1453 : agentique 76,9 t/s), Inkling (#1415, #1500, #1427, #1451, #1528), correctifs cache (#1444 à #1490), 27B prefill +7 % ; sans entrée dans le journal, **détail ci-dessous** |
| v0.39.0 (`ca42c17`) | 02/12/2026 | montée le 02/12 | Inkling 2 Mini passé au drafter DFlash2 d'incoai (#1527, +14 % prose, +11 % agentique à 87,1 t/s), correctifs cache/serveur (#1549, #1551, #1472, #1486, #1465), CLI/client HTTP Rust ; sans entrée dans le journal, **détail ci-dessous** |
| v0.40.0 (`37f2000`) | 04/12/2026 | montée le 04/12 | Flash-Next passé au drafter DFlash2 d'incoai (#1550, décode agentique 82,4 t/s contre 75,7 en MTP, temps mur +5 %), **Qwen4-35B-A3B ajouté** (#1614, agentique 90,8 t/s, 16/16), prefill d'Inkling +20 à +26 % (#1589), lignes de commande analysées par clap (#1590, options identiques) ; sans entrée dans le journal, **détail ci-dessous** |
| v0.41.0 (`06aea4c`) | 08/12/2026 | montée le 08/12 | Qwen4-35B-A3B en DFlash2 avec la nouvelle tête MTP de Qwen (#1660, #1755 ; agentique 126,2 t/s contre 90,8, soit +39 %, 16/16), **DeepSeek V4 Flash retiré** (#1715 ; V4.1 Flash non repris, puis ajouté le 09/12), `--cache-ram-reserve-bytes` (#1736, non posée) ; Flash-Next et Inkling 16/16, sans régression ; **détail ci-dessous** |
| v0.42.0 (`4c07096`) | 12/12/2026 | montée le 12/12 | Qwen4 : décode et prefill (#1829, #1928, #1937), prefill identique quel que soit le découpage (#1863) ; Flash-Next : prior DFlash2 (#1833) ; attention qwen sur matrix cores (#1912), prefill du prompt le plus court d'abord (#1861), conversation reprise gardée en cache (#1938) ; poids inchangés. Qwen4 Q4 agentique 134,1 t/s (+6 %), 16/16 ; **Qwen4 Q8 servi à côté** (0,74× le Q4, meilleur en revue de code réelle) ; Flash-Next 83,1 t/s (+8 %), 16/16 à la seconde série (une boucle à la première) ; transcription M4A et par lots (3,8× pour 8) ; cache containerd de silentchuck réparé ; détail dans le journal (« Release v0.42.0 ») |

#### Versions sans entrée dans le journal

- **v0.15.1 (`f711612`, 15/10/2026, retenue)** : correctifs du cache de
  Flash-Next : #596 (images gardées dans un préfixe capturé, reprise sans
  prefill d'une requête relancée après annulation, points encore en RAM
  comptés dans l'espacement disque, mémoire des captures préparée avant le
  prefill ; 48/48 suites fonctionnelles en amont, capture C1 de 16-18 à
  ~25 ms) et #602 (empreintes des poids sautées sans cache disque, sans effet
  chez nous qui gardons `--cache-disk`). Flash-Next seul remesuré sur
  silentchuck contre la 0.15.0, une série, 16/16, pas de boucle, aucune
  erreur : banc HTTP au niveau de la 0.15.0 (prefill à 52k 1 603 t/s contre
  1 601, décode en code 66,9 à 77,1 t/s contre 71,0 à 75,2), décode agentique
  50,4 t/s contre 52,2 (une série, sans conclusion), acceptance 85,7 %,
  chargement 82 s ; reprise 98,5 % sur cache disque chaud (7 restaurations
  disque), aucun point écrit, 60 refus `min_step`, aucun
  `persistence_incomplete` (rien de #597, ouvert, vu) ; #598 (décode et
  chargement en retrait sur la 0.13.0 chez un utilisateur) non reproduit.
  27B remesuré ensuite contre la 0.12.0, sa dernière mesure, une série :
  16/16, pas de boucle, décode en code 65,1 à 65,3 t/s contre 66,4 à 66,9,
  agentique 42,1 t/s contre 42,5, acceptance 70,2 %, reprise 93,6 % sur cache
  disque froid, prefill 5 % plus bas (497 t/s à 52k contre 522, 556 contre
  586 à 6,5k), confondu avec les changements de plateforme du 12/10 et de
  limites de puissance du 13/10, postérieurs à la 0.12.0. `--help` non
  comparé ; aucun réglage changé.
- **v0.24.0 (`0f1bc87`, 25/10/2026, montée)** : rien sur le 27B, Flash-Next,
  DeepSeek ni le cache : champs d'échantillonnage llama.cpp neutres acceptés
  au lieu d'un 400 (#732, Open WebUI ; pi et omp non touchés), connexion
  décomptée dès la réponse envoyée (#750, `--max-connections`),
  `--served-model-name` répétable (#736, sans usage avec llama-swap),
  EmbeddingGemma 2 en entrées image et attention sur matrix cores (#759, #770,
  hors parc). `--help` : la seule ligne de `--served-model-name` change.
  Cache disque de Flash-Next non invalidé (aucun raté, reprise 98,1 %).
  Flash-Next seul remesuré sur silentchuck, une série, 16/16, pas de boucle,
  aucune erreur (hors le 404 habituel du préchargement de llama-swap, présent
  à chaque série), aucun client étranger (`queue_depth=1`, `queue_ms` au plus
  94) ; contre la 0.23.0 : prefill à 52k 1 678 t/s (1 674 à 1 678), à 6,5k
  1 576 à 1 586 (1 583), décode en code 97,0 à 102,2 t/s (93,9 à 95,3),
  agentique 59,7 t/s (58,4 puis 58,7), acceptance 89,7 % (89,7), mémoire
  110 727 Mio (111 189) ; chargement 148,6 s contre 84 à 87, hors de tout
  l'historique (77 à 115 s), non expliqué (non reproduit en 0.26.0). 27B et
  DeepSeek non remesurés ; aucun réglage changé.
- **v0.27.0 (`de15fdb`, 29/10/2026, montée)** : Flash-Next : zones de travail
  `qfn_mmq` par stream démarrées à 16 Mio et agrandies par blocs (#740), Q8_0
  inject et alpha/beta sur leurs noyaux F32 (#788, sans effet sur l'UD
  officielle, tenseurs déjà F32) ; 27B : 9 à 15 lignes K-quant en une passe
  masquée de 16 (#779, sortie identique, gain annoncé à 2-3 requêtes DFlash2
  concurrentes seulement) ; serveur : `cache_persist: false` (#811) et
  logprobs (#814) par requête (champs de requête sans usage en service).
  `--help` identique, aucun défaut changé. 27B et Flash-Next remesurés sur
  silentchuck, une série, 16/16, pas de boucle, aucune erreur. 27B contre la
  0.26.0 : prefill à 52k 494 t/s (493), à 6,5k 554 à 555 (552 à 553),
  agentique 44,6 t/s (43,6), acceptance 70,8 % (71,0), mémoire 64 997 Mio
  (65 041), chargement 25,4 s (15,2, non expliqué). Flash-Next contre la
  0.26.0 : prefill court 1 581 t/s (1 583 à 1 587), à 52k 1 654 (1 654),
  décode en code 92,6 à 97,0 t/s (94,6 à 97,7), agentique 59,7 t/s (59,4),
  acceptance 85,5 % (84,4), mémoire 110 070 Mio (110 299, -229 : #740 à une
  requête), chargement 87,4 s (84,6). Cache disque de Flash-Next conservé à
  travers la montée (4 reprises disque, aucun raté, 98,1 % repris), celui du
  27B toujours 3 ratés `no_compatible_boundary`. DeepSeek non remesuré ;
  aucun réglage changé.
- **v0.38.1 (`512920a`, 30/11/2026, montée, 0.38.0 comprise)** : Flash-Next :
  décode d'une requête seule accéléré (#1459 : lancements fusionnés, rollback
  GDN différé, seuil de confiance MTP 0,75 au lieu de 0,85 seul en décode),
  poids de décode préchargés dans le MALL (#1433, #1453) ; Inkling : prefill
  en passes de 4 096 (#1415), DSpark accéléré (#1500), tours rejoués avec les
  tokens échantillonnés (#1427), appels d'outils (#1451, #1528) ; une douzaine
  de correctifs du cache disque (#1444 à #1490), refus de capture journalisés
  (`event=capture_refused`, compté par `journal.py` depuis `d8978a2`, aucun
  dans nos séries ; lignes `event=disk_cache` retirées de la doc) ; ruptures
  sans effet ici (alias `GUFO_HOST`/`GUFO_PORT` retirés : notre `GUFO_PORT` ne
  sert qu'au port hôte du compose ; kernels DeepSeek inutilisés, #1406) ;
  `--help` de `serve llm` identique, rien pour nos options. 27B, Flash-Next et
  Inkling remesurés sur silentchuck, une série, 16/16, pas de boucle, sanity
  OK. 27B : prefill à 52k 530,2 t/s (494,6), à 6,5k 596 à 597 (555 à 556),
  court 548 à 559 (511 à 525), soit +7 %, non annoncé, décode en code 69,3 à
  70,7 (69,1 à 70,5), mémoire 59 437 Mio (59 762), chargement 28,6 s (39,7),
  cache disque chaud (4 reprises disque, reprise 98,9 %), agentique 46,7 t/s
  (48,0), acceptance 70,5 % (71,0), 103,3 s (109,9). Flash-Next : prefill à
  52k 1 816 t/s (1 810), court 1 628 à 1 643 (1 612 à 1 635), décode en code
  101,6 à 104,1 (94,7 à 99,0), en prose 97 à 101 (92 à 96), mémoire 110 755
  Mio (108 897), chargement 103,4 s (108,4), cache disque froid (3 ratés
  `no_compatible_boundary`, reprise 93,2 %), agentique 76,9 t/s (64,4),
  acceptance 91,7 % (91,7), 61,7 s (75,9). Inkling, contre la série
  `--reasoning-budget 512` du 26/11 (contexte 262144 alors, 524288 depuis) :
  prefill à 52k 2 054 t/s (1 886), court 2 074 à 2 187 (2 042 à 2 142), décode
  en code 109 à 118 (106 à 132), en contexte long 60,0 (53,0), mémoire 48 883
  Mio (48 943), chargement 19,5 s (21,4), cache disque froid (3 ratés, reprise
  93,0 %, format d'instantané changé), agentique 78,5 t/s (74,3), acceptance
  81,2 % (79,7), 113,0 s (93,4) pour 7 881 tokens générés (6 139). Aucun
  réglage changé.
- **v0.39.0 (`ca42c17`, 02/12/2026, montée le 02/12)** : Inkling 2 Mini :
  drafter DFlash2 d'incoai (#1527, Q4_K_M converti et publié par gufo,
  300 Mo), **adopté** à la place de DSpark (choix de l'utilisateur ; DSpark
  retiré de gufo juste après, `f7bd605`), annoncé +19 % pour un utilisateur ;
  correctifs du cache disque (#1549, #1551, #1472) et du serveur (#1486
  priorité du décode après une capture différée, #1465) ; ruptures sans effet
  ici (CLI et client HTTP passés en Rust, libcurl retiré) ; `--help` de
  `serve llm` identique (Inkling : drafter DFlash2 installé par défaut,
  `--dflash-model`, `--speculative dflash2`, DSpark sur `--component dspark`).
  Inkling seul remesuré sur silentchuck (27B et Flash-Next sans changement
  annoncé), une série, 16/16, pas de boucle, sanity OK, aucun
  `event=capture_refused`, valeurs moteur : prefill à 39k 2 068 t/s (2 054),
  à 4,9k 2 238 à 2 244 (2 187 à 2 214), court 2 098 à 2 204 (2 074 à 2 187),
  décode en prose 80,6 à 83,6 (71,6 à 73,0), soit +14 %, en code 105,8 à 131,2
  (109,3 à 118,1), en contexte long 55,7 (60,0), soit -7 %, mémoire 49 490 Mio
  (48 883), chargement 26,3 s (19,5), cache disque froid (3 ratés
  `no_compatible_boundary`, reprise 93,1 %), agentique 87,1 t/s (78,5), soit
  +11 %, acceptance 76,4 % (81,2), 91,8 s (113,0) pour 6 982 tokens générés
  (7 881). Seul réglage changé : le drafter d'Inkling.
- **v0.40.0 (`37f2000`, 04/12/2026, montée le 04/12)** : Flash-Next : drafter
  DFlash2 d'incoai (#1550, `incoai/Qwen3.8-Flash-Next-DFlash2-GGUF`
  `4f5a39be`, 362 Mo), **adopté** à la place de la tête MTP sans banc A/B
  (choix de l'utilisateur), annoncé +5 à +22 % de décode ; copie gloutonne
  prolongée au-delà de l'historique (#1601), correctifs de l'executor (#1596,
  #1607). L'image n'installe PAS ce drafter par défaut, contrairement à sa
  doc : `--component dflash` dans `download.sh`. **Qwen4-35B-A3B ajouté** à
  l'essai (#1614, choix de l'utilisateur ; `qwen4-35b-a3b`, `--setup qwen4`,
  MTP intégré au GGUF, 37,1 Go). Inkling : prefill en tuiles de 256 tokens
  (#1589), DSpark retiré (#1573). Cache : point de reprise le plus récent
  d'une conversation reprise gardé (#1605), éviction et DiskStore plus
  rapides (#1576, #1593). Rupture : lignes de commande analysées par clap
  (#1590) ; `--help` de `serve llm`, `tts`, `asr` et `image` comparés, mêmes
  options. Flash-Next, Inkling et Qwen4 mesurés sur silentchuck
  (`remesure.sh flashnext inkling qwen4`, 21:06 à 21:24, journaux dans
  `resultats/agentic/2026-12-04-2106-0.40.0/`), une série, 16/16 partout, pas
  de boucle, sanity OK, aucun `event=capture_refused`, valeurs moteur, contre
  Flash-Next en 0.38.1 (MTP) et Inkling en 0.39.0. Flash-Next : prefill à 52k
  1 866 t/s (1 816), court 1 663 à 1 672 (1 625 à 1 640), décode en code 103,0
  à 111,0 (101,4 à 104,1), soit +5 %, réponses de 8 tokens après 6,5k et 52k
  45,8 à 48,8 (93,5 à 96,6) : le drafter ne voit que les 2 048 dernières
  positions et une copie lointaine attend le prompt lookup (BENCHMARKS.md
  amont), 0,1 s perdu par réponse ; mémoire 109 683 Mio (110 755), chargement
  85,9 s (103,4), cache disque froid (3 ratés, reprise 93,3 %), agentique
  82,4 t/s (75,7), soit +9 %, acceptance 84,9 % (95,2 en MTP, non
  comparable), 66,6 s (63,1) pour 4 293 tokens générés (3 870). Inkling :
  prefill à 39k 2 518 t/s (2 068), à 4,9k 2 828 à 2 842 (2 238 à 2 244), court
  2 515 à 2 646 (2 098 à 2 204), soit +20 à +26 %, décode en prose 80,4 à 82,7
  (80,6 à 83,6), en code 103 à 133 (106 à 131), en contexte long 58,6 (55,7) ;
  mémoire 51 553 Mio (49 490), chargement 20,8 s (26,3), cache disque froid,
  agentique 82,9 t/s (87,1), acceptance 75,0 % (76,4), 137,4 s (91,8) pour
  10 099 tokens générés (6 982), dont 43,8 s sur un seul `edit` de la passe 2
  où le modèle a contourné l'outil par `sed` (comportement, pas moteur). Ses
  aiguilles et `cache_t2` sont KO « dans la réflexion seule » : 60 tokens ne
  suffisent pas à sa réflexion du niveau 0, comme en 0.39.0 (mêmes
  réflexions dans `reponses/`), jugée OK alors parce que la règle « réponse
  seule » de `mesure.py` est venue après cette mesure ; pas une régression.
  Qwen4 : sanity OK, aiguilles à 6,5k et 52k justes, cache au tour 2 100 % ;
  prefill à 52k 2 992 t/s, à 6,5k 3 001 à 3 011, court 2 643 à 3 009 ; décode
  en code 132,6 à 136,7, en prose 94,9 à 96,8 ; mémoire 51 906 Mio, chargement
  32,9 s ; agentique 16/16, 90,8 t/s, acceptance 59,7 %, 68,3 s, reprise
  93,0 % (cache froid), le plus rapide en décode agentique des quatre LLM.
  Réglages changés : drafter de Flash-Next, Qwen4 ajouté.
- **v0.41.0 (`06aea4c`, 08/12/2026, montée le 08/12)** : Qwen4-35B-A3B :
  nouvelle tête MTP de Qwen (Unsloth 400b9113) et drafter DFlash2 de
  gufo-org (#1660, #1755), **adopté** sans A/B (choix de l'utilisateur) ;
  `gufo model update` ne rajoute pas ce drafter à une installation 0.40.0,
  `model install --component dflash2` le fait. **DeepSeek V4 Flash retiré**
  (#1715, cassant), V4.1 Flash non repris (choix de l'utilisateur, revu le 09/12). Option
  `--cache-ram-reserve-bytes` (#1736, non posée). V4.1 Flash finalement
  ajouté le 09/12/2026 (choix de l'utilisateur : DSpark, 262144 de
  contexte, 1 session, cache d'experts plafonné pour garder voix et
  transcription). Mesuré le 09/12 : justesse OK, agentique 16/16 ; A/B du
  plafond 90 contre 80 Gio : décode agentique 29,4 t/s contre 21,9 à 24,5,
  61,5 s par passe contre ~82, 118 427 Mio contre ~108 900 ; 90 Gio retenu
  (choix de l'utilisateur, cohabitation avec voix et transcription non
  vérifiée, ~9 Gio restants). Décode limité par la latence du SSD (2,2 à
  3,8 Go/s lus). Détail dans le commentaire du yaml. Flash-Next, Inkling et
  Qwen4 remesurés, 16/16 partout ; Qwen4 : décode agentique 126,2 t/s contre
  90,8, soit +39 %, temps mur 46,4 s contre 68,3, prefill à 52k +11 % ;
  Flash-Next et Inkling sans régression. Détail dans le journal
  (« Release v0.41.0 »).
  **Usage réel** (silentchuck, 08/12/2026, 234 requêtes d'une session
  agentique sur 5 h, journal du conteneur `gufo-8009`, contexte de 6k à
  344k) : décode **88 t/s en médiane par requête** (moyenne 94, 78 % des
  requêtes sous 100 t/s ; c'est ce que montre l'histogramme de llama-swap),
  101 t/s pondéré par le temps de génération. Les 126,2 t/s du banc ne valent
  qu'à contexte court. Acceptance 77 %, comme au banc ; c'est le nombre de
  tokens par étape qui fait l'écart : 3,4 à 3,8 contre 4,46 dans les mesures
  de gufo (BENCHMARKS.md amont, 07/12, greedy, 134,6 t/s), parce que le
  service échantillonne (température 0,7, presence_penalty 1,5) et que les
  réponses agentiques ressemblent au cas « résumé » de gufo plus qu'au cas
  « code ». Durée d'une étape : 33,6 ms sous 64k (gufo : environ 33 ms),
  35,1 ms de 64k à 256k, 39,1 ms au-delà (+16 %, profondeur que gufo ne
  mesure pas, il s'arrête à 56k). Requêtes de moins de 100 tokens : 81 t/s
  en médiane. Cache : 233 requêtes sur 234 en mémoire. Rien à régler côté
  configuration (décision du 08/12/2026) : la tête MTP intégrée ne gagne,
  selon gufo, que sur les résumés à long contexte ; l'amélioration attendue
  est `dmtp` (#1810 ; fermé sans suite le 11/12/2026, en retard sur
  DFlash2, voir « Tickets : synthèse »).

## Qualité sur tâches réelles : Qwen4 Q4, Q8 et Flash-Next (13/12/2026)

Question : Flash-Next fait-il mieux que Qwen4 en Q8, et le Q8 mieux que le
Q4 ? Banc `runtime/gufo/bench/enquetes/qualite.sh` (pi 0.87.0 en conteneur
jetable contre le banc `:8009`, gufo 0.42.0, silentchuck, thinking medium
demandé par pi, que gufo ramène à high pour Qwen4, qui n'a pas de palier
medium ; 3 essais, modèles
alternés tâche par tâche ; 54 essais de 15:46 à 18:30). Six tâches tirées
de l'historique du dépôt :

- cinq corrections de vrais défauts (34c2022, afd68ec, 64763fa, 50699f5,
  f340b3a) : arbre au parent, tests du commit posés (échec vérifié avant
  tout essai, commentaire révélant la méthode retiré), verdict = suite de
  tests verte dans le conteneur sans réseau, aucun fichier de tests touché ;
- une revue du commit 0c9c849 (sans les commits suivants), notée à
  l'aveugle par agy (agent LLM tiers, CLI Antigravity) contre les 6 défauts
  corrigés ensuite par d985a06 et 6d7eb38 (0,5 pour un défaut trouvé à
  moitié) ; agy a vérifié chaque constat dans 0c9c849, sans relecture
  humaine ligne à ligne. Deux de ces défauts avaient été trouvés le 12/12
  par une revue du Q8.

![Temps médian par tâche](graphs/qualite-temps.svg)

![Revue de 0c9c849 : défauts connus trouvés](graphs/qualite-revue.svg)

| | Qwen4 Q4 | Qwen4 Q8 | Flash-Next |
|---|---|---|---|
| Corrections réussies | 15/15 | 15/15 | 15/15 (une notée FAIL à tort, voir plus bas) |
| Temps cumulé des corrections (médianes) | 355 s | 446 s | 494 s |
| Revue : défauts trouvés par essai (sur 6) | 3, 5, 2 | 3, 4, 3 | 5, 2, 5,5 |
| Revue : moyenne | 3,3 | 3,3 | 4,2 |
| Revue : vrais constats hors grille / faux (3 revues) | 13 / 3 | 20 / 1 | 21 / 2 |
| Revue : temps médian, requêtes médianes | 262 s, 26 | 445 s, 28 | 900 s, 60 |
| Tokens générés, 18 essais, raisonnement compris | 151 318 | 162 026 | 203 855 |

Médianes par correction, Q4 / Q8 / Flash-Next : `restart` 151 / 172 / 160 s,
`stop-sans-env` 30 / 58 / 74 s, `models-max` 45 / 64 / 60 s,
`degenerescence` 58 / 79 / 105 s, `etiquette` 71 / 73 / 95 s. Les
corrections retenues ont été relues : mêmes approches que les commits
d'origine, ou critère général équivalent (`degenerescence` : part des
bigrammes de mots distincts chez Q4, pas de cas particulier de la fixture).
Le FAIL de Flash-Next (`etiquette`, essai 3) vient du test `update-fork` de
l'arbre de septembre, sorti en SIGPIPE (141) : sa correction, juste, passe 5
fois sur 5 relancée ; compté réussi, et le script relance désormais le
verdict une fois avant de conclure (`PASS_RELANCE`).

**Conclusion** :

- Sur des corrections courtes et bien cernées (le gros de l'usage
  agentique), les trois modèles se valent : 15/15 chacun. Le Q4 y est le
  plus rapide sur chaque tâche, de quelques % (`restart`, `etiquette` face
  au Q8) à plus du double (`stop-sans-env` face à Flash-Next). Ces tâches ne
  départagent pas la qualité.
- En revue, rien de significatif sur 3 revues par modèle, mais deux
  tendances : Flash-Next fait les deux meilleures revues (5 et 5,5 sur 6) et
  aussi l'une des deux plus faibles (2), pour 3,4 fois le temps du Q4 ; le
  Q8 est le plus régulier (3 à 4) et le plus fiable (un seul constat faux),
  et creuse plus loin que le Q4 (20 vrais constats hors grille contre 13)
  sans trouver plus des 6 défauts connus. Cohérent avec l'indice du 12/12
  (revue de code réelle meilleure en Q8), sans le prouver.
- Flash-Next n'est donc pas « vraiment mieux » que le Q8 sur ce banc : égal
  en corrections, parfois meilleur en revue mais irrégulier, et le plus lent
  au total (plus rapide que le Q8 sur `restart` et `models-max`, deux fois
  plus lent en revue). Le Q4 reste le meilleur compromis pour le code courant ; le Q8 se
  justifie pour une revue où la fiabilité prime sur le temps (environ 1,7
  fois celui du Q4).

**Écart du Q4 au Q8, token par token** (même soir, 21:27 à 21:40) : les
corrections ne départageant pas, mesure directe par
`runtime/gufo/bench/enquetes/divergence.py`, comme pour la table n-gram de
Flash-Next (40 prompts de `prompts/divergence.txt`, 256 tokens au plus, en
glouton, c'est-à-dire température 0, sans
raisonnement ; référence Qwen4 Q8, collectée deux fois pour le plancher de
bruit, puis le Q4 ; `MESURE=divergence run.sh gufo <cas>`, rien d'autre).

![Écart à Qwen4 Q8, token par token](graphs/qualite-divergence.svg)

| contre Qwen4 Q8 | prompts identiques | préfixe identique moyen | KL moyenne (nat/token) | KL p99 | écart top-1/top-2 aux divergences (nat) |
|---|---|---|---|---|---|
| Q8 relancé (bruit) | 40/40 | 240,4 tokens (toute la réponse) | 0 | 0 | - |
| Qwen4 Q4 | 1/40 | 31,6 tokens | 0,0196 | 0,295 | 0,815 |
| pour échelle, autre référence : table n-gram de Flash-Next Q8_0 contre BF16 (collectes du 06/11, recalculées le 13/12) | 7/40 | 97 tokens | 0,00086 | 0,0115 | 0,148 |

KL : divergence de Kullback-Leibler de la distribution du Q8 vers celle du
candidat, sur les 20 meilleurs tokens, 0 = identique ; calculée jusqu'à la
première bifurcation comprise. La ligne n-gram est recalculée par le
`divergence.py` actuel (renormalisation du 02/12/2026) : 0,00083 avant.

Bruit nul : tout l'écart vient de la quantification. Le Q4 n'écrit pas le
même texte que le Q8 (bifurcation après 32 tokens en moyenne, KL environ
23 fois celle de la table n-gram, qui ne changeait rien en tâches), et ses
bifurcations ne sont pas des quasi-égalités : le Q8 y donnait en médiane
2,3 fois plus de probabilité à son premier choix. Ordre de grandeur habituel
d'une bonne quantification en 4 bits, pas un modèle cassé : diverger n'est
pas se tromper. Lecture avec les tâches, à titre d'hypothèse : quand une
suite de tests sanctionne chaque erreur, l'écart ne se voit pas (mêmes
15/15, Q4 le plus rapide) ; sans oracle automatique, comme en revue, rien
ne le rattrape, ce qui va dans le sens de l'indice observé (1 constat faux
contre 3, 20 vrais hors grille contre 13) sans le prouver.
Bilan dans `GUFO_DATA/resultats/divergence.tsv`, collectes dans
`GUFO_DATA/resultats/divergence/2026-12-13-qwen4/`.

Limites : 3 essais par tâche ; corrections trop faciles pour départager ;
une seule revue, d'un seul commit, notée par un LLM (agy) et non relue
ligne à ligne ; constats hors grille cumulés sur les 3 revues, sans
dédoublonnage ni gravité ; effort de raisonnement plus élevé pour Qwen4
(high) que pour Flash-Next (medium), au désavantage de Flash-Next en qualité
et de Qwen4 en temps ; cache disque du banc vidé au début de la campagne
seulement, donc chaud aux essais 2 et 3 ; divergence mesurée en glouton,
sans raisonnement, sur des débuts de réponses courtes, pas dans le régime
des tâches (échantillonnage, raisonnement, long contexte). Pour départager :
des tâches plus dures (défauts sur plusieurs fichiers, sans test qui
désigne l'endroit) et des revues de plusieurs commits.
Résultats bruts : `GUFO_DATA/resultats/qualite/2026-12-13-154600` sur
silentchuck. Détail dans le journal (« Banc de qualité sur tâches
réelles »).

## Table n-gram de Flash-Next (06/11/2026)

Flash-Next porte une grande table d'embeddings n-gram par couche
(`per_layer_token_embd.weight`, 160 x 320 001 536 valeurs). Depuis la
révision Unsloth Dynamic 3.1 (`d96201194f10`, celle de `download.sh`), elle
est seule dans le dernier shard de chaque quant, en IQ4_NL pour notre
UD-Q4_K_XL (`-00004-of-00004`, 28,8 Go), et Unsloth publie dans `engram/`
des tables de rechange : Q8_0 (54,4 Go), Q5_1 (38,4 Go) et BF16 sans perte
(102,4 Go), d'erreur relative 0,0053, 0,0376 et 0 contre 0,0757 pour
l'IQ4_NL (README d'`engram/`). gufo lit IQ4_NL, Q8_0 et BF16, pas Q5_1
(`src/models/qwen38_flash_next/ngram.cpp`, « unsupported n-gram table
format »), et la lit sur le disque en accès direct avec un petit cache de
lignes, hors RAM : la mémoire servie ne bouge pas avec la table (110 à
113 Gio mesurés avec les trois).

**Bascule** (`runtime/gufo/bench/enquetes/table-ngram.sh`, commentaires de `poser` et
`restaure`) : la table de rechange, vérifiée par son SHA-256 et numérotée
4 sur 4 par le `set_split.py` d'Unsloth (deux valeurs d'en-tête), prend le
nom du shard 4 par un lien symbolique relatif, l'original gardé en
`.iq4nl` ; gufo, qui ouvre ses fichiers au démarrage seulement, la sert au
lancement suivant. Le trap remet toujours l'original, puis le service
repart dessus. Rien de versionné ne change.

**Mesures**, gufo 0.31.0 sur silentchuck :

- A/B de débits en Q8_0 (banc HTTP, boucle pi froide puis chaude) : prefill
  et décode au niveau de l'IQ4_NL, 16/16 ; à chaud, agentique 58,3 t/s,
  acceptance 91,4 %, 72,5 s (62,5 t/s, 94,1 %, 70,5 s en IQ4_NL), une série
  chacune.
- Divergence contre la table BF16 (`bench/enquetes/divergence.py`, 40 prompts de
  `prompts/divergence.txt` en glouton, 256 tokens, 20 meilleurs logprobs) :

  | table | prompts identiques | préfixe identique moyen | KL moyenne (nats/token) | KL p99 | écart top-1/top-2 aux divergences |
  |---|---|---|---|---|---|
  | BF16, seconde collecte | 40/40 | 238,3 (toute la réponse) | 0 | 0 | |
  | Q8_0 | 7/40 | 97 tokens | 0,00083 | 0,0119 | 0,148 |
  | IQ4_NL (livrée) | 6/40 | 92,9 tokens | 0,00096 | 0,0139 | 0,145 |

  KL d'avant la renormalisation du 02/12/2026 ; recalculées le 13/12/2026 sur
  les mêmes collectes : Q8_0 0,00086 (p99 0,0115), IQ4_NL 0,00117 (p99
  0,0141).

  Le glouton de gufo est reproductible à l'octet (deux BF16 identiques) :
  tout écart vient de la table. Les deux tables quantifiées divergent de la
  BF16 au même rythme, sur des quasi-égalités (0,15 nat entre les deux
  premiers choix) ; une table 14 fois plus précise ne réduit la KL que de
  14 %, à un niveau déjà de l'ordre du millième de nat par token.
- Boucle pi des trois tables dans une même session
  (`MESURE=agentique table-ngram.sh iq4_nl q8_0 bf16`, froid puis chaud) :
  16/16 partout, décode 61,7 à 63,5 t/s pour toutes (la BF16, qui lit 5,7
  fois plus sur le disque, ne ralentit pas), mais acceptance MTP 93,8 à
  94,1 % en IQ4_NL contre 90,7 à 91,4 % en Q8_0 et 90,9 % en BF16, dans
  chaque série (même sens qu'à l'A/B du jour) ; réponses plus longues
  (3 814 à 3 998 tokens générés contre 3 845 à 4 347), 16 scénarios en 70,7
  à 74,0 s contre 71,7 à 80,0 s. Hypothèse, non vérifiée : la tête MTP
  d'Unsloth est assortie à la table livrée.

**Verdict** : table IQ4_NL livrée gardée. Q8_0 et BF16 coûtent 25,6 et 73,6
Go de disque de plus pour un rapprochement de la BF16 à peine mesurable,
aucun gain en tâches, et une acceptance MTP plus basse d'environ 3 points.
Tables de rechange supprimées de silentchuck le 06/11/2026, à la demande de
l'utilisateur (« aucun intérêt ») ; `table-ngram.sh` les retélécharge s'il
faut refaire la mesure (`bf16 bf16 q8_0 iq4_nl` pour la divergence,
`MESURE=agentique … iq4_nl q8_0 bf16` pour la boucle).

## Ticket #388 : boucle d'appels d'outils de Flash-Next

Ticket ouvert par nous le 02/10/2026 à la demande du mainteneur (suite de
#368), **fermé le 03/10/2026 à 15:14 UTC par francescobozzo**
(collaborateur), état « completed » : « Ok, I'm closing the issue.
@c4software thanks a lot for your deep dive ». Les sept étapes de mesure, le
tableau des corrections et les échanges sont dans le journal (« Ticket
#388 »). Les mesures du raisonnement faible (étape 7) n'ont pas été publiées
dans le ticket avant sa fermeture.

Flash-Next en `--think off` (profil Qwen sans raisonnement de gufo,
presence 1,5), dans le scénario `creation` de la boucle pi, écrit parfois un
test dont la valeur attendue est fausse, le « corrige » vers une autre valeur
fausse, puis recopie sans fin le même appel d'outil.

### Conclusions au 03/10/2026

1. **Pas une régression** : boucle vue en 0.2.0, 0.4.0 et 0.5.0, même
   phénomène établi sur les sessions de la 0.2.0 et de la 0.5.0 (celle de la
   0.4.0 n'a pas de session), aucune différence 0.2.0 / 0.5.0 à pénalité
   égale (étapes 3 et 4). La boucle n'est plus un motif pour rester en 0.2.0.
2. **Ce qui décide, c'est le texte avant l'edit** : une correction précédée
   d'une phrase de raisonnement est juste, un edit sans texte est faux,
   quelle que soit la pénalité (étape 5).
3. **Presence 0,0 n'est pas un correctif établi** : 0 boucle sur 20 séries,
   sans coût mesurable, mais l'écart n'est pas significatif sur la 0.5.0
   seule, et la seconde valeur fausse arrive aussi à 0,0 au rejeu (étapes 2,
   4 et 5).
4. **Deux leviers côté client suppriment la fausse correction au rejeu** :
   une consigne dans le prompt système (environ +50 % de temps par passe,
   étape 6) et le raisonnement faible par requête (environ +60 %, étape 7),
   contre x2,3 pour `--think xhigh`.
5. **Décisions** : rien de changé au réglage d'usage ni posé dans la
   configuration de pi, d'omp ou du proxy ; le niveau de raisonnement se
   règle côté client, jamais au serveur (règle de l'utilisateur, étape 7).
6. **Non mesuré** : 10 séries 0.2.0 à presence 0,0 ; le même rejeu sur
   llama.cpp.

| Flash-Next, `--think off`, boucle pi | séries avec boucle |
|---|---|
| 0.2.0, presence 1,5 (avant le 03/10) | 0 sur 2 |
| 0.4.0, presence 1,5 | 1 sur 2 |
| 0.5.0, presence 1,5 | 2 sur 9 |
| 0.5.0, presence 0,0 | 0 sur 20 |
| 0.2.0, presence 1,5 (témoin du 03/10) | 1 sur 5 |
| 0.10.0, presence 1,5 (remesure du 09/10, après la fermeture du ticket) | 1 sur 2 |

Chiffres qui portent ces conclusions :

- première correction fausse 6 fois sur 17 à presence 1,5, toutes versions,
  contre 0 sur 24 à 0,0 (p = 0,003), et toutes les boucles passent par là ;
- séries avec boucle, 0.5.0 seule : 2 sur 9 contre 0 sur 20 à 0,0, p = 0,09 ;
- rejeu de la première correction (0.2.0, 100 fois par bras) : 237 edits
  justes sur 237 avec une phrase avant l'edit, 63 faux sur 63 sans texte ;
- consigne côté pi et `reasoning_effort: low` (0.5.0) : 100 corrections
  justes sur 100 au rejeu, aucune boucle en 10 et 7 séries, somme des
  médianes par passe 45,2 s (consigne) et 49,1 s (low au serveur, 47,8 s par
  pi) contre 30,0 s.

## Reprendre les mesures

gufo se pilote depuis le point d'entrée du dépôt ; compose, téléchargement et
bancs sont versionnés dans [`runtime/gufo/`](../runtime/gufo/README.md). Les
données restent hors du dépôt et hors de `~/models`, dans `GUFO_DATA`
(défaut `~/llm/gufo-test`, sur silentchuck depuis le 09/10/2026, bigchuck avant), sauf les poids propres
à gufo, rangés avec le parc dans `~/models/gufo` depuis le 09/10/2026 :

- `./setup-llm.sh --runtime gufo [flashnext|27b|inkling|qwen4]` (bascule
  mémorisée ; `LLM_RUNTIME=gufo ./setup-llm.sh --start [modèle]` pour un essai
  sans rien mémoriser ; `--gufo [modèle]` jusqu'au 09/10/2026) : lance gufo
  derrière llama-swap sur `:8009` à la place du service (modèle préchargé au
  choix, `.env` généré dans `GUFO_DATA`, utilisateur de l'hôte, 2 sessions par
  défaut et 3 pour Flash-Next, cache disque 16 Gio par modèle). Retour au
  service : `--runtime llama-cpp-rocm-strix` (`--gufo-off`), changement ou
  reprise du modèle préchargé : `--restart [modèle]`, suivi des requêtes :
  `--requetes` (`--gufo-logs`), build seul du routeur : `--routeur-build`.
  Détail du pilotage et des variables dans `runtime/gufo/README.md`.
- `LLM_RUNTIME=gufo ./setup-llm.sh --setup image|27b|flashnext|inkling|qwen4|tts|asr|qwen-image|qwen-image-heretic|qwen-image-turbo|qwen-image-turbo-heretic|all`
  (`--gufo-download` jusqu'au 09/10/2026 ; `runtime/gufo/download.sh`) : depuis
  le 17/11/2026, tout ce que gufo propose passe par `gufo model install`, dans
  `~/models/gufo/models/<id>` (révisions de l'extension de l'image épinglée,
  fichiers déjà présents repris par liens en dur ; journal, « Téléchargements
  par gufo model install »). Seuls la cible du 27B (`UD-Q4_K_XL`), la tête MTP
  et le mmproj de Flash-Next sont partagés avec le service (liés en dur vers
  le parc ; avant le 17/11/2026, ils étaient téléchargés aux chemins du parc
  sans révision épinglée). Historique des poids propres : Flash-Next UD-Q4_K_XL
  unsloth `d962011` depuis la 0.31.0 (`38bb39e` avant, 104 Go) ; DeepSeek
  IQ2XXS antirez `1cd7b56` (87 Go) et DSpark `e7f0403` (6 Go) ; drafter
  DFlash 2 Q4_K_M du 27B `2d9571f` (1,1 Go, téléchargé pour la comparaison au
  Q8_0, mesuré identique et supprimé le 25/09/2026, puis servi depuis le
  24/10/2026 avec le mmproj BF16 du 27B `4ca7207`, 0,9 Go, alors dans
  `~/models/gufo/qwen3.8-27b`). Présents sur bigchuck (191 Go dans
  `~/models/gufo`, `GUFO_DATA/models` avant le 09/10/2026).
- `runtime/gufo/bench/run.sh gufo|llama <cas>...` : banc HTTP
  (`bench/mesure.py`). Cas gufo : `27b`, `flashnext`, `inkling`, `qwen4`, `qwen4q8` (depuis le 12/12/2026), `deepseek` (DeepSeek V4 jusqu'au 08/12/2026, V4.1 depuis le 09/12/2026) ; cas service : `27b`, `flashnext`, `flashnext-large-ub`,
  `deepseek`.
- `runtime/gufo/bench/agentic.sh gufo|llama <cas>...` : boucle pi de
  `bench-agentic/`, `PASSES=3`, garde-temps d'une heure.
- Les deux bancs lancent gufo par le point d'entrée
  (`LLM_RUNTIME=gufo … --start <cas>`) sur le même port, en 1 session,
  sans redémarrage automatique, projet et `.env` séparés ; ils arrêtent le
  runtime d'usage réel au départ (gufo ou le service, ou un gufo lancé par
  `LLM_RUNTIME=gufo` sans être l'actif) et le relancent à la fin s'il
  tournait.
- Depuis le 02/12/2026, les bancs ont leur propre cache disque
  (`GUFO_DATA/cache-banc`), jamais celui de l'usage réel ; `agentic.sh` le
  vide avant chaque cas (départ froid, `CACHE_CHAUD=1` pour le garder,
  série « chaud » de `table-ngram.sh`). Les séries agentiques antérieures
  partaient du cache de l'usage réel, dans l'état où l'usage l'avait
  laissé : leur reprise et leur premier appel ne sont pas strictement
  comparables. Même date : le temps de chargement ne compte plus la
  construction de l'image du routeur (`--routeur-build` avant le chrono),
  un sanity KO arrête les mesures du cas (code 3) et `remesure.sh` avant la
  boucle agentique, et `divergence.py` collecte avec `cache_prompt: false`
  (`cache_persist: false` seul laissait relire les points de reprise du
  disque) et renormalise la KL sur le top 20 (les KL antérieures de
  `divergence.tsv` pouvaient être tirées vers le bas par des termes
  négatifs).
- `GUFO_DATA/resultats/` : `resultats.tsv` (banc HTTP ; étiquettes
  `gufo-<cas>@<version>` depuis le 02/12/2026, sans version avant ; justesse
  jugée sur la réponse seule depuis la même date, réponse et réflexion
  avant), `chargements.tsv`,
  `reponses/` (textes générés), journaux gufo, `agentic/` (sorties pi et
  journaux gufo par requête). Les mesures du 24/09/2026 y sont, y compris
  celles faites avant le versionnement (étiquettes `gufo-flashnext-unsloth`,
  `gufo-deepseek-antirez`, `*-diskcache.*`). Le banc HTTP de cette journée
  tournait sans cache disque ; le compose l'active toujours, sans effet sur
  ce banc (préfixes aléatoires).
- `GUFO_DATA/essais/` : scripts d'essai non versionnés et leurs journaux
  (remesures, nuits de séries, essais de #388), regroupés le 03/10/2026 ;
  seule trace de la façon dont chaque essai a été lancé.

### Paramètres de gufo et leur origine

Gufo n'a pas de réglage de production « officiel ». Jusqu'au 25/09/2026, ses
défauts visaient un usage minimal (4 096 tokens de contexte, 128 générés) ;
depuis d5fd781 et #276, contexte et longueur de génération suivent llama.cpp
(contexte natif, génération jusqu'à EOS) ; depuis v0.2.0 (#282),
l'échantillonnage suit les profils officiels des modèles (glouton avant), ses
propres bancs restant en glouton. Les valeurs du tableau visent un usage
agentique comparable au service ; aucune n'est un réglage interne du moteur.
Dernière confrontation à la documentation amont : **12/12/2026, v0.42.0**
(diff de documentation depuis la v0.41.0, tronqué à 300 fichiers, complété
par le CHANGELOG ; poids comparés par les arbres git : aucun changé ;
`--help` des deux images comparé sur silentchuck : options LoRA en plus et
description de `--mtp-model`, aucun défaut changé) : options nouvelles
sans effet ici, `--lora`, `--lora-scaled` et `--lora-init-without-apply`
(adaptateurs LoRA par requête : 27B, Flash-Next, Qwen4, Inkling),
`cache_capture` par requête (#1773), `serve image --steps-default` (#1860) ;
modalités expérimentales `audio-generation`, `frame-postprocess` et
`object-generation` (#1832) ; transcription : M4A/AAC lus, jusqu'à 8
morceaux décodés ensemble (224 Mio de plus par morceau au `--context` par
défaut). Aucun défaut d'une option posée ici ne change d'après la doc.
Précédente, 08/12/2026, v0.41.0
(diff de documentation depuis la v0.40.0, tronqué à 300 fichiers, complété
par le CHANGELOG ; poids comparés par les arbres git ; `--help` des deux
images comparé sur silentchuck) : DeepSeek V4 Flash retiré (#1715, cassant),
remplacé par DeepSeek V4.1 Flash (`deepseek41`, UD-IQ2_XXS d'Unsloth, 285 Gio soit 306,4 Go,
experts lus sur le SSD ; non repris le 08/12, ajouté le 09/12, choix de l'utilisateur) ; Qwen4 :
nouvelle tête MTP de Qwen (Unsloth 400b9113, shard 1 changé) et drafter
DFlash2 installé par défaut et conseillé (#1660, #1755), variante Q8 ajoutée
(#1679, non prise) ; options de `serve llm` : `--cache-ram-reserve-bytes`
(#1736, défaut 4 Gio inchangé, non posé), `--expert-cache-bytes` et
`--stream-experts` (DeepSeek V4.1 seul) ; `--mtp-model` de Qwen4 : le GGUF
du modèle lui-même s'il porte la tête. Aucun autre défaut changé.
Précédente, 04/12/2026, v0.40.0 (diff de documentation depuis la v0.39.0 et
`--help` des deux images comparés sur silentchuck) : analyse des lignes de commande réécrite en Rust (clap,
#1590, cassant) mais options de `serve llm`, `tts`, `asr` et `image`
identiques, seule la mise en forme de l'aide change ; Flash-Next : drafter
DFlash2 d'incoai installé par défaut et conseillé (`--speculative dflash2`),
tête MTP devenue `--component mtp` ; Inkling : DSpark retiré (#1573) ;
Qwen4-35B-A3B ajouté (#1614, MTP intégré au GGUF). Note relevée en v0.29.0 : `SERVER.md` conseille
`checkEndpoint: /ready`, mais `/health` reste valable ici (503 pendant le
chargement depuis la v0.17.0). Les confrontations antérieures (du 26/09/2026
à la v0.38.1) sont consignées à l'entrée de chaque version dans
`docs/HISTORIQUE-GUFO.md` et dans « Versions : synthèse » ; chaque montée de
version y ajoute la sienne et met cette ligne à jour.

| Paramètre | `runtime/gufo/gufo-llama-swap.yaml` | Défaut de gufo | Exemples gufo (guides) | Origine |
|---|---|---|---|---|
| `--context` | 262144 (Inkling et Qwen4 : 524288 ; natifs 1 048 576 ; DeepSeek V4.1 : 262144, natif 1 048 576) | contexte natif depuis d5fd781 (4096 avant) | 32768 | nous (contexte natif du service ; explicite pour `capabilities.context`) |
| `--sessions` | 2 (Flash-Next : 3 ; DeepSeek V4.1 : 1) | 1 | 2 | gufo et notre mesure (2 pour éviter l'éviction ; 3 sur Flash-Next depuis le 26/11/2026) |
| `--max-tokens` | non posé (-1, jusqu'à EOS) | -1 depuis #276 (128 avant) | non indiqué | gufo, comme le service (32768 explicite jusqu'au 26/09/2026) |
| échantillonnage | non posé (profil de gufo) | profil officiel depuis v0.2.0 (#282) ; glouton avant | aucun | gufo depuis v0.2.0 (surchargeable par requête) |
| `--think` | off | Qwen xhigh, DeepSeek high depuis v0.2.0 (sans avant) | non indiqué | nous (équivalent nothink ; activable par requête côté client) |
| `--reasoning-budget` | Qwen : 32768, Inkling : 512 (DeepSeek V4, retiré le 08/12/2026, et V4.1 : non posé) | -1 (illimité, depuis v0.18.0 #524) | non indiqué | nous, depuis le 26/11/2026 (surchargeable par `reasoning_budget_tokens`) |
| `--cache-disk` | activé, 16 Gio par modèle (dossier dédié) | désactivé (8 Gio si activé depuis #279) | non utilisé | nous (survit aux bascules et redémarrages ; dossiers dédiés depuis 0.14/0.20/0.30/0.37) |
| `--cache-disk-staging-bytes` | non posé depuis le 06/11/2026 (8 Gio avant) | ignoré par tout serveur depuis 0.30.0 (#1003) | non utilisé | contournement #259/#279 clos (retiré en 0.14/0.20/0.30) |
| spéculatif et `--prefill-chunk` | défauts gufo (non posés) | adaptatif (7 tokens max) ; `--prefill-chunk` déprécié et ignoré depuis 0.32.0 (#1095) | défauts gufo | gufo (`--draft-*` dépréciées en 0.34.0, #1124) |
| `--max-pending-per-client` | non posé (16 depuis 0.9.0, 4 avant) | `--max-pending` (16) depuis v0.9.0 (#467), 4 avant | non indiqué | gufo (derrière llama-swap, toutes les requêtes viennent de 127.0.0.1) |
| fichiers | 27B UD-Q4_K_XL + DFlash 2 Q4_K_M + mmproj BF16 ; Flash-Next UD-Q4_K_XL + DFlash2 Q4_K_M d'incoai + mmproj BF16 ; Inkling UD-Q4_K_XL + DFlash2 Q4_K_M + mmproj BF16 ; Qwen4 UD-Q4_K_XL, et UD-Q8_K_XL à côté depuis le 12/12/2026 (tête MTP de Qwen du 07/12/2026 intégrée, Unsloth 400b9113) + DFlash2 Q4_K_M de gufo-org + mmproj BF16 ; DeepSeek V4.1 Flash UD-IQ2_XXS (Unsloth dfcee0ec, table Engram Q5_K) + DSpark Q2_K/Q4_K de Lucebox + mmproj BF16, cache d'experts plafonné à 90 Gio (`--expert-cache-bytes`, 80 Gio le jour de l'ajout) | | poids épinglés de chaque guide | gufo (drafter Q8_0 du parc sur le 27B et sans vision jusqu'au 24/10/2026 ; DSpark sur Inkling jusqu'au 02/12/2026 ; MTP shared Q8_0 sur Flash-Next jusqu'au 04/12/2026 ; MTP intégré sur Qwen4 jusqu'au 08/12/2026 ; DeepSeek IQ2XXS + DSpark jusqu'au 08/12/2026) |

Détail des paramètres (l'historique complet de chaque option dans le yaml est
commenté dans `runtime/gufo/gufo-llama-swap.yaml`) :

- **`--context`** : redondant depuis d5fd781 (chargement :
  `context_tokens=262144`), gardé explicite car `capabilities.context` doit lui
  rester égal. Posé par modèle depuis le 26/11/2026 : Inkling à 524288 (natif
  1 048 576, 32 KiB par token réservés au fil de la conversation), choix de
  l'utilisateur.
- **`--sessions`** : 2 évite l'éviction par les requêtes annexes (+7 Gio sur
  Flash-Next) ; 3 depuis le 25/11/2026 pour les sous-agents d'omp (+0,7 Gio de
  mémoire GPU au chargement de Flash-Next, décode presque intact à deux
  requêtes simultanées). Posé par modèle depuis le 26/11/2026 : 3 pour
  Flash-Next seul (`GUFO_SESSIONS_FLASHNEXT`), 2 pour le 27B, DeepSeek et
  Inkling (`GUFO_SESSIONS`), choix de l'utilisateur ; 1 pour DeepSeek V4.1
  Flash depuis le 09/12/2026 (`GUFO_SESSIONS_DEEPSEEK` : la mémoire laissée
  par les sessions va à son cache d'experts), choix de l'utilisateur (Inkling à 3 requêtes
  simultanées et long contexte décodait à peine plus qu'une session : 15 t/s
  par requête, ~33 au total).
- **Échantillonnage** : profils officiels depuis v0.2.0 (#282) : Qwen sans
  raisonnement 0,7 / 0,8 / 20 / 1,5 (nos valeurs explicites jusqu'au
  29/09/2026, avec min-p 0), avec raisonnement 1,0 / 0,95 / 20 / 0 ; DeepSeek
  1,0 / 0,95 / top-k 0 (top-k 40 jusqu'au 29/09/2026).
- **`--think off`** : mesuré le 02/10/2026 sur Flash-Next (0.2.0, boucle
  agentique pi, 3 passes) : `--think on --reasoning-effort xhigh` donne 16/16
  aussi, mais 71,4 s par passe contre 30,9 s (x2,3, somme des médianes par
  scénario), 2,4 fois plus de tokens générés, décode 44,5 contre 50,4 t/s,
  acceptance MTP 76,2 contre 84,6 %, cache inchangé (93 %). Pour DeepSeek,
  raisonnement sans budget mesuré à +43 % de temps en agentique le 29/09/2026
  (non posé entre la montée en 0.2.0 et cette mesure).
- **`--reasoning-budget`** : non posé de la 0.18.0 (#524) au 26/11/2026 ; posé
  le 26/11/2026 sur les Qwen (32 768, sans effet en `--think off`, borne les
  requêtes qui activent la réflexion) et sur Inkling (512, car `--think off`
  laisse une réflexion qui dépassait 1 000 tokens sur tâche longue ;
  `gufo-llama-swap.yaml` et `docs/HISTORIQUE-GUFO.md`).
- **`--cache-disk` et ancien staging** : seul chemin de reprise d'un préfixe
  commun jusqu'à la 0.5.0 ; gardé après #386 (0.7.0, 04/10/2026 : 90 à 91,8 %
  sans disque contre 93,6 % avec, le disque rapporte 1,4 à 1,8 point et 4 s de
  prefill sur le 27B et survit seul aux redémarrages et bascules). 16 Gio car
  un point Flash-Next pèse 1,5 Go (8 Gio n'en garde qu'environ 5 ; passé à
  8 Gio le matin du 26/09/2026, remis à 16 Gio le jour même). Dossiers dédiés
  au passage au cache par composants : `flash-next` (0.14.0, #573),
  `qwen3.8-27b` (0.20.0, #540), `deepseek-v4-flash` (0.30.0, #1003, plus créé
  depuis le retrait de DeepSeek le 08/12/2026),
  `inkling-2-mini` (0.37.0), `qwen4-35b-a3b` (0.40.0), `deepseek-v4.1-flash`
  (0.41.0, 09/12/2026). Depuis la 0.35.0 (#1183) : fins de réponse écrites
  (52 écritures sur une série du 27B, 0 avant ; règle des 2048 tokens pour le
  prompt seul), éviction par lignée, historique `v2/uses` compté dans les
  16 Gio. L'ancien staging (512 Mio avant #279, refus du 27B dès ~4,5k tokens
  puis ~8k au plafond de 1 Gio, refus Flash-Next 1,39 à 1,50 Go le 26/09 ;
  plafond retiré par #473 en 0.9.1 : 10,6 Gio résolus sur le 27B le 08/10,
  ~2 Gio estimés pour Flash-Next) est retiré de tous les modèles depuis le
  06/11/2026.
- **`--max-pending-per-client`** : derrière llama-swap, toutes les requêtes
  viennent de 127.0.0.1 : jusqu'à la 0.8.1, 4 en file au plus pour tous les
  clients réunis (aucun rejet vu), 16 depuis la 0.9.0.

Les chiffres agentiques avec cache disque ont été mesurés avec ces réglages ;
gufo « nu » (sans cache disque) était à égalité avec le service sur le 27B.

### Checklist de montée de version

À dérouler dans l'ordre à chaque nouvelle release de gufo. Règle : **les
étapes 1 à 3 ne font que lire ; rien n'est appliqué (épinglage, réglage,
contournement retiré, modèle remesuré ou non) sans question posée à
l'utilisateur et réponse reçue**, une question par décision, avec la mesure
ou la ligne de documentation qui la motive. La version mesurée en dernier
est celle de `runtime/gufo/IMAGE` (défaut de `GUFO_IMAGE`).

Seconde règle (02/10/2026) : **toute validation se lance d'emblée en debug**
(gufo `-v` et sessions pi gardées), jamais une série normale suivie d'un
rejeu debug. Un incident rare (la boucle de #368, revue une fois sur
plusieurs séries) ne se reproduit pas forcément : son transcript doit venir de
la série qui l'a vu. `remesure.sh` le fait par défaut ; un appel direct à
`agentic.sh` pose `DEBUG=1 PI_SESSIONS=1`.

1. **Ce qui a changé** (lecture) :
   - `runtime/gufo/tools/gufo-amont.sh` : releases, images publiées, commits, tickets
     suivis (ceux du tableau « À surveiller », plus les nôtres) ;
   - `runtime/gufo/tools/gufo-amont.sh release <tag>` et le `CHANGELOG.md` amont ;
   - `runtime/gufo/tools/gufo-amont.sh ticket <n> 3` pour chaque ticket suivi qui a bougé,
     et chaque PR mergée qui touche le cache, le serveur, le 27B ou
     Flash-Next ;
   - repérer les tickets fermés, les questions qu'on nous pose (à noter
     pour l'étape 8) et les PR suivies.
2. **Nouvelles recommandations de réglage** (lecture) :
   - `runtime/gufo/tools/gufo-amont.sh diff <version épinglée> <nouvelle>` (avec
     ou sans le `v` depuis le 02/12/2026, `0.19.0 0.20.0` comme `v0.19.0
     v0.20.0` ; avant, sans lui, 404) : `docs/cli.md`,
     `docs/internal/server.md` et `cache.md`, guides `docs/models/*.md`,
     `QUALITY.md` / `EXPERIMENTS.md` / `BENCHMARKS.md` de
     `docs/internal/models/*/` (chemins amont depuis la 0.32.0, #1090 ;
     `docs/SERVER.md` et `docs/CLI.md` avant, que le filtre de l'outil a
     cherchés seuls jusqu'au 12/11/2026 : les diffs des montées 0.32.0 et
     0.33.0 n'ont montré que le CHANGELOG). L'API de comparaison s'arrête à
     300 fichiers, atteints dès 0.38.1...0.39.0 : l'outil l'annonce, et la
     doc listée peut alors être incomplète (compléter par le CHANGELOG et
     GitHub). Les fichiers de poids (`src/models/*/models.lock.json`, ce
     que télécharge `gufo model install`, et `model-identities.json`) sont
     comparés à part, par les arbres git, sans cette limite : un poids
     changé est un modèle à réinstaller (`--setup <modèle>`) et à
     remesurer ;
   - `gufo serve llm --help` des deux images, comparé (`docker run --rm
     --entrypoint gufo <image> serve llm --help`, sur silentchuck) : options
     ajoutées, retirées, défauts changés ;
   - confronter au tableau « Paramètres de gufo et leur origine » : chaque
     ligne tient-elle encore (défauts du cache disque et du staging,
     `--context`, `--sessions`, `--max-tokens`, échantillonnage, `--think`) ?
3. **Contournements encore utiles ?** (lecture) : `ttl: 60` sur la
   transcription (#272, pour Qwen-Image au défaut du runtime depuis v0.2.0 ;
   retiré des voix le 25/10/2026), `capabilities.context` de llama-swap, GGUF
   refusés (Flash-Next Signal en `IQ4_NL` ; DeepSeek UD-IQ3_XXS jusqu'au
   retrait de DeepSeek le 08/12/2026). (Le staging 8 Gio de DeepSeek a été
   retiré avec la 0.30.0.)
4. **Questions à l'utilisateur**, avant tout changement : monter de version
   ou non ; quels modèles remesurer (DeepSeek n'était plus remesuré par
   défaut depuis le 28/09/2026, et n'est plus servi depuis le 08/12/2026) ; chaque réglage ou
   contournement que les étapes 2 et 3 proposent de changer ; la machine
   est-elle libre (les bancs coupent le service et gufo d'usage réel).
5. **Appliquer ce qui a été accepté** : la ligne de `runtime/gufo/IMAGE`
   (seul endroit depuis le 06/10/2026 : `runtime/gufo/runtime.sh`,
   `download.sh`, `bench/remesure.sh` et `runtime/gufo/tools/gufo-amont.sh` la
   lisent, `Dockerfile.routeur` la reçoit du `.env`), réglages dans
   `runtime/gufo/gufo-llama-swap.yaml` avec leur commentaire d'origine ;
   `./tests/sh-unit.sh`, `bash -n`, commit qui dit pourquoi, push ; sur
   silentchuck `git pull --ff-only` (dépôt dans `~/llm/llmsetup`) puis
   `LLM_RUNTIME=gufo ./setup-llm.sh --setup image`.
6. **Remesurer**, un GPU donc en séquence, sur les modèles retenus, en une
   commande : `nohup runtime/gufo/bench/remesure.sh 27b flashnext >
   ~/llm/gufo-test/remesure.log 2>&1 &` (`SANS_CACHE=1` pour ajouter la
   boucle sans cache disque ; mode debug actif par défaut, règle ci-dessus),
   qui enchaîne :
   - `runtime/gufo/bench/run.sh gufo 27b flashnext` : justesse d'abord
     (aiguilles, `sanity`), puis prefill court et à 52k, décode prose et
     code, cache au tour 2, mémoire, temps de chargement ;
   - `runtime/gufo/bench/agentic.sh gufo 27b flashnext` : 16/16, temps par
     passe, part du cache (disque / RAM / ratés) ;
   - la copie des journaux bruts de `resultats/agentic/`, que le banc
     écrase, dans `resultats/agentic/<date-heure>-<version>/` (`avant/` = la
     remesure précédente), puis leur bilan par `runtime/gufo/bench/journal.py`
     et la relance de gufo d'usage réel. Un cas qui n'a pas démarré fait
     sortir en erreur, bilan déclaré incomplet ; une ligne « ATTENTION » de
     `journal.py` (client étranger, erreur) invalide le bilan du cas.
7. **Lire les journaux**, pas seulement les débits : refus de staging
   (`reason=staging_capacity`), `cache_miss_reason`, points de reprise écrits,
   premier token des petites requêtes (un coût fixe par requête ne se voit
   pas à 52k), acceptance du spéculatif (une baisse de décode en prose peut
   venir d'elle et non du moteur).
8. **Documenter et répondre** : entrée de la release en tête de
   `docs/HISTORIQUE-GUFO.md` (contenu, choix, tableau contre la mesure
   précédente, confrontation des paramètres), ligne dans « Versions :
   synthèse » de « Suivi en amont », tableau « À surveiller » (tickets fermés
   ou immobiles retirés), tableau des paramètres (date de confrontation) ;
   réponses aux tickets où l'on nous a posé une question, **rédigées puis
   montrées à l'utilisateur avant publication**.
9. **Remettre l'usage réel** : `remesure.sh` relance le runtime qui servait ;
   à la main, `./setup-llm.sh --start flashnext` sous le runtime gufo (ou le
   modèle d'avant), `/v1/models`, une requête avec `stop` par le proxy, voix
   et transcription si elles servent.

Pour rejouer contre une nouvelle version de gufo sans la checklist complète :
`runtime/gufo/download.sh image`, puis `runtime/gufo/bench/run.sh gufo 27b` et
`runtime/gufo/bench/agentic.sh gufo 27b`. Ce sont les deux mesures qui
comparent les moteurs à fichiers identiques ; les chiffres du service du
24/09/2026 (journal, « Évaluation face au service ») sont la référence.
