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

État au 14/10/2026 :

- **Verdict** : bien configuré, gufo fait le même travail agentique que le
  service en 30 % de temps en moins sur le 27B et Flash-Next, sans le
  remplacer (section « Verdict »).
- **En service** : image épinglée par la ligne de `runtime/gufo/IMAGE`, seul
  endroit où la version courante est écrite (historique des montées dans
  « Versions : synthèse »), remesurée à chaque montée ; derrière llama-swap,
  en `--think off`, 2 sessions (3 pour Flash-Next, depuis le 26/11/2026),
  cache disque 16 Gio par dossier (un par modèle : Flash-Next, le 27B,
  DeepSeek depuis la 0.30.0, Inkling depuis son ajout), plus de
  staging (ignoré par tous les modèles depuis la 0.30.0) ;
  réglages dans « Paramètres de gufo et leur origine ».
- **Tickets** : les ouverts qui bougent encore sont dans le tableau
  « À surveiller ». Notre
  ticket #388 (boucle d'appels d'outils de Flash-Next) a été fermé le
  03/10/2026 ; sa synthèse est dans « Ticket #388 ».
- **Cache en 0.7.0** : #386 (préfixe partagé repris sans `--cache-disk`)
  vérifié le 04/10/2026, reprise sans disque de 90 à 91,8 % ; le disque
  rapporte encore 1,4 à 1,8 point et survit seul aux bascules de modèle,
  `--cache-disk` et staging 8 Gio gardés. Décode agentique de Flash-Next
  revenu à 48,1 t/s (44,7 à 46,4 en 0.5.0, 50,4 en 0.2.0).
- **0.7.1** : Flash-Next 16/16, décode agentique 50,7 t/s, prefill long à
  +4 à +6 % (#421) ; 27B non remesuré. Baisse du prefill court vue au banc
  HTTP : écritures lentes du cache disque (NVMe), dans les deux versions,
  pas la 0.7.1 (journal, « Prefill court en baisse au banc »).
- **0.8.0** : `/v1/responses` compatible avec les clients OpenAI (#434),
  rien d'autre ; Flash-Next 16/16, au niveau de la 0.7.1.
- **0.8.1** : appels d'outils en syntaxe native (#441) ; Flash-Next 16/16 sur
  deux séries, débits au niveau de la 0.8.0. Première série à 91,2 % de
  reprise (points de reprise disque de la 0.8.0 inutilisables, préfixe
  changé), 98,4 % à la seconde. Une boucle de vérification sur `creation`
  (forme de #388, 88,7 s, PASS).
- **0.9.0** : points de reprise de Flash-Next sans copie (#445), prefill à
  long contexte (#463) ; Flash-Next 16/16 sur deux séries, débits au niveau
  de la 0.8.1 (prefill 52k 1 424 puis 1 416 t/s, gain annoncé par #445 non
  vu à notre banc), mémoire 107 Gio au lieu de 111. Première série à 93,1 %
  de reprise (points de reprise disque de la 0.8.1 presque tous
  inutilisables, alors que le format disque est annoncé inchangé), 98,6 % à
  la seconde. `--max-pending-per-client` vaut désormais `--max-pending` par
  défaut (16 au lieu de 4). 27B remesuré le même jour, première fois depuis
  la 0.7.0 : 16/16, boucle agentique identique (décode 42,5 t/s, reprise
  93,4 %), prefill 1 à 2 % plus bas sur une série.
- **0.9.1** : prefill de Flash-Next par blocs de 4 096 tokens (#470),
  noyaux de prefill sans spill sous clang 23 (#459), staging automatique
  sans plafond de 1 Gio (#473). 16/16 sur le 27B (une série) et Flash-Next
  (deux séries), prefill long de Flash-Next à +4 % (1 481 et 1 480 t/s à
  52k contre 1 424 et 1 416), mémoire inchangée, 27B au niveau de la 0.9.0.
  Première série de Flash-Next à 91,5 % de reprise (cache disque froid),
  99,2 % à la seconde. Staging au défaut essayé sur le 27B (10,6 Gio
  résolus, aucun refus, aucune écriture exercée) ; 8 Gio gardés.
  Écritures du cache disque de Flash-Next à 2,3 à 3,2 s à la première série
  (115 à 127 ms en 0.9.0), non reproduites à l'essai croisé 0.9.0 / 0.9.1
  du même jour (94 à 155 ms dans les deux versions) : pas la version, pas
  de ticket.
- **0.10.0** : prefill et rattrapage MTP de Flash-Next (#485), outils et
  streaming sur `/v1/messages` (#469, non essayé), tuiles IQ2 de DeepSeek
  pour les lots de 2 à 31 tokens (#482, non mesuré). Flash-Next seul
  remesuré, deux séries : prefill long à +5 à +7 % (1 583 et 1 559 t/s à
  52k contre 1 481 et 1 480), décode et mémoire inchangés, `--help`
  identique à la 0.9.1. 16/16 à la première série (reprise 93,6 %, cache
  disque froid), **15/16 à la seconde** : boucle d'appels d'outils sur
  `creation` jusqu'au garde-temps de 300 s, forme de #388 (toutes
  versions), retenue quand même par l'utilisateur. Écritures du cache
  disque normales (119 à 164 ms), Flash-Next mesuré sans le 27B avant lui.
  27B remesuré après la décision (une série) : 16/16, pas de boucle, au
  niveau de la 0.9.1 (prefill 499,9 t/s à 52k, décode agentique 43,3 t/s,
  reprise 93,6 %).
- **0.11.0** : première livraison de la refonte du cache de continuation
  (#493 à #517), noyaux de décodage de Flash-Next (#518), images dans les
  résultats d'outils (#506, non essayé). **Mesurée sur silentchuck**, contre
  les séries 0.10.0 du 09/10 au soir sur cette machine (pas contre les
  chiffres de bigchuck des lignes précédentes), une série par modèle, 16/16
  sur les deux, pas de boucle. Flash-Next : décode à +6 à +8 % (71,5 à
  72,5 t/s en code contre 66,0 à 67,5, 52,7 t/s en agentique contre 48,6),
  prefill long à +1,4 à +2,7 % (1 606 t/s à 52k), dans la dispersion des
  séries. 27B au niveau de la 0.10.0 (prefill 522,5 t/s à 52k, décode
  agentique 43,8 t/s). Cache disque de la 0.10.0 relu sans rejet, écriture
  au nouveau format exercée par le 27B seul (3 points, 231 à 236 ms) ;
  `--help` identique, aucun réglage changé.
- **0.12.0** : snapshots de Flash-Next gardés dans la marge du device
  (#549, panne `generation_failed` puis segfault à l'arrêt quand la GTT est
  pleine), arguments des appels d'outils diffusés au fil de l'eau (#534),
  adaptateur de continuation de Flash-Next livré inactif (#536), images et
  `count_tokens` sur `/v1/messages` (#510, #512, non essayés). Mesurée sur
  silentchuck contre la 0.11.0 de la veille, une série, 27B puis Flash-Next,
  16/16 sur les deux, pas de boucle. 27B identique (prefill 522,3 t/s à 52k,
  décode agentique 42,5 t/s). Flash-Next : prefill long 1 à 2 % plus bas
  (1 589 t/s à 52k, dans la dispersion des séries), décode en code plus
  dispersé (68,1 à 73,9 t/s) mais décode agentique à 55,7 t/s, sans
  conclusion. Cache disque : le 27B reprend tout (98,8 %), Flash-Next
  recalcule ses trois débuts de conversation (93,5 %) et écrit en 103 à
  124 ms ; `--help` identique, aucun réglage changé.
- **0.13.0** (retenue le 12/10/2026) :
  128 lecteurs n-gram pour Flash-Next (#551, annoncé 6 à 7 % de prefill à
  5k-8k et 1 % à 65k), option `--stall-timeout-ms` (#541, sortie en
  `device_lost` quand la génération ne progresse plus, désactivée par défaut,
  non posée), `cache_prompt` sur les routes de complétion brutes (#557).
  Flash-Next seul remesuré sur silentchuck contre la 0.12.0 de la veille, une
  série, mesuré seul, 16/16, pas de boucle. Prefill long à +0,2 à +0,6 %
  (1 599 t/s à 52k), dans la dispersion : le gain de #551 ne se lit pas dans
  nos bancs (les lecteurs sont là, 133 threads contre 37). Décode en code
  70,2 à 71,7 t/s, agentique 53,1 t/s, acceptance 85,7 %. Reprise 99,1 % sans
  raté sur cache disque chaud, aucune écriture. 27B non remesuré.
- **0.14.0** (retenue le 13/10/2026) :
  Flash-Next servi par le nouveau cache par composants (#573 ; le 27B et
  DeepSeek gardent l'ancien), repli `hipMallocManaged` (#460). Flash-Next
  supprime désormais les `*.kvc` des autres modèles dans son dossier et
  ignore `--cache-disk-staging-bytes` : **yaml changé**, dossier
  `GUFO_CACHE/flash-next` pour lui, staging retiré de sa ligne. Flash-Next
  seul remesuré sur silentchuck, une série, 16/16, pas de boucle, aucune
  erreur. Premier token des petites requêtes 154 ms contre 256 ms. Prefill
  à 52k 1 532 t/s : 4 % sous la référence du 12/10, mais les limites de
  puissance du BIOS ont été changées le 13/10, et +0,7 % contre la série
  0.13.0 du même soir. Reprise 93,7 % sur cache disque froid (nouveau
  dossier), 21 points publiés. 27B non remesuré.
- **0.15.0** (retenue le 14/10/2026) : correctif de la régression amont de
  la 0.14.0 (#588, corrigée par #589 : pages du cache de Flash-Next
  épinglées sans compactage de la RAM de l'hôte), noyaux de prefill large
  de Flash-Next (#571). Aucun réglage changé. Flash-Next seul remesuré sur
  silentchuck, une série, 16/16, pas de boucle, aucune erreur. Prefill à 52k
  1 601 t/s (+4,5 % contre la 0.14.0, au niveau de la référence du 12/10),
  décode inchangé (agentique 52,2 t/s), chargement 79 s contre 98 s. Reprise
  99,1 % sur cache disque chaud du nouveau format. 27B non remesuré.
- **0.15.1** (retenue le 15/10/2026) : correctifs du cache de Flash-Next
  (#596 : images gardées dans un préfixe capturé, reprise après annulation,
  points résidents comptés dans l'espacement disque, mémoire des captures
  préparée avant le prefill ; #602 : empreintes sautées sans cache disque,
  sans effet chez nous). Aucun réglage changé. Flash-Next seul remesuré sur
  silentchuck contre la 0.15.0, une série, 16/16, pas de boucle, aucune
  erreur. Banc HTTP au niveau de la 0.15.0 (prefill à 52k 1 603 t/s, décode
  en code 66,9 à 77,1 t/s), décode agentique 50,4 t/s contre 52,2 (une
  série, sans conclusion), chargement 82 s. Reprise 98,5 % sur cache disque
  chaud, aucun point écrit (60 refus `min_step`, comme les 46 de la 0.15.0),
  aucun `persistence_incomplete` : rien de #597 vu. 27B remesuré ensuite,
  une série : 16/16, pas de boucle, décode en code 65,1 à 65,3 t/s (66,4 à
  66,9 en 0.12.0), agentique 42,1 t/s (42,5), acceptance 70,2 % ; prefill
  5 % plus bas (497 t/s à 52k contre 522), non attribuable à gufo : la
  plateforme (12/10 au soir) et les limites de puissance du BIOS (13/10)
  ont changé depuis la 0.12.0, sa dernière mesure.
- **0.17.0** (retenue le 17/10/2026, 0.16.0 sautée) : MTP de Flash-Next
  proposé sur un vocabulaire réduit (#603, logits de la cible identiques),
  surcoût des points de reprise réduit en contexte long (#615), cache
  réutilisé quand `tool_choice` change (#623), attente de publication disque
  bornée par le coût du prefill (#621), sidecar vision préparé au chargement
  et résident (#616 : mmproj de Flash-Next, 904 Mo). Aucun réglage changé,
  `--help` identique à celui de la 0.15.1. Flash-Next seul remesuré sur
  silentchuck contre la 0.15.1, une série, 16/16, pas de boucle, aucune
  erreur. Décode en code 80,7 à 82,0 t/s contre 66,9 à 73,9 (+10 à +20 %),
  agentique 57,0 contre 50,4 t/s (+13 %), acceptance 84,6 % ; passes 2 et 3
  de 21 à 27 % plus courtes. Prefill inchangé (1 599 t/s à 52k). Reprise
  93,5 % sur cache disque froid (aucune restauration disque, 3 ratés
  `no_compatible_boundary`), chargement 92,6 s contre 80,5. 27B non
  remesuré.
- **0.17.1** (retenue le 18/10/2026) : attention moins coûteuse en
  profondeur (#626), contexte répété copié dans les brouillons MTP de
  Flash-Next (#613, prompt lookup), blocages du cache et du premier prompt
  réduits (#633, #636). Aucun réglage changé, `--help` identique à celui de
  la 0.17.0. Flash-Next seul remesuré sur silentchuck contre la 0.17.0, une
  série (banc HTTP rejoué : un client étranger avait faussé le premier),
  16/16, pas de boucle, aucune erreur. Prefill +3 à +4 % de 6,5k à 52k
  (1 667 t/s à 52k contre 1 599), décode en code 93,9 à 96,2 t/s contre
  80,7 à 82,0 (+16 %), agentique 58,1 contre 57,0 t/s, acceptance
  agentique 92,3 % contre 84,6 %. Mêmes 3 ratés `no_compatible_boundary`
  en tête de boucle. 27B non remesuré.
- **0.18.0** (montée le 19/10/2026) : blocages du prompt et du décode de
  Flash-Next réduits (#653, mémoire hôte protégée du compactage), instantanés
  du cache disque hors du cache de pages (#477, #637), état récurrent
  dédoublé (#650, 27B), schémas d'outils non stricts conservés (#643),
  `--reasoning-budget` (#524, non posé). Une option ajoutée dans `--help`,
  aucun réglage changé. Flash-Next seul remesuré sur silentchuck contre la
  0.17.1, une série, 16/16, pas de boucle, aucune erreur. Prefill au niveau
  de la 0.17.1 (1 672 t/s à 52k), décode en code 89,9 à 92,8 t/s (-4 %,
  acceptance 2 points plus basse), prose regroupée à 86 à 90 t/s,
  agentique 56,7 t/s, acceptance agentique 93,5 %. Mêmes 3 ratés
  `no_compatible_boundary`. 27B non remesuré.
- **0.19.0** (montée le 20/10/2026) : petite tête MTP pour les requêtes
  échantillonnées à plusieurs sessions (#655) et brouillons gloutons
  tarifés à l'occupation du décode (#664, Flash-Next), somme des blocs
  q8_1 corrigée (#667), vérification du 27B en wave64 (#660), `/props` au
  format de llama-server (#669). `--help` identique, aucun réglage changé.
  27B et Flash-Next remesurés sur silentchuck, une série chacun, 16/16, pas
  de boucle, aucune erreur, aucun raté de cache. Flash-Next contre la
  0.18.0 : banc HTTP au même niveau (prefill 1 667 t/s à 52k, décode en
  code 89,1 à 93,7 t/s), agentique 59,5 t/s contre 56,7 (+5 %) avec une
  acceptance de 88,4 % contre 93,5 (brouillons tarifés par #664), reprise
  98,6 % sur cache disque chaud, chargement 99 s (115 la veille). 27B contre
  la 0.15.1, sa dernière mesure : décode en code 66,1 à 67,3 t/s (65,1 à
  65,3), prefill à 52k 506 t/s (497), agentique 42,7 t/s (42,1),
  acceptance 70,8 % (70,2), reprise 98,4 %, chargement 43 s. Passes 26,4 /
  26,1 / 21,9 s pour Flash-Next (27,5 / 30,0 / 26,3), 38,7 / 37,9 / 46,7 s
  pour le 27B (43,2 / 37,4 / 40,1). Détail dans `HISTORIQUE-GUFO.md`.
- **0.20.0** (montée le 21/10/2026) : le 27B passe au cache par
  composants, en AR comme en DFlash2 (#540) : il possède son dossier et y
  supprime les fichiers de l'ancien format, et ignore
  `--cache-disk-staging-bytes`. **yaml changé** comme pour Flash-Next en
  0.14.0 : dossier `GUFO_CACHE/qwen3.8-27b`, staging retiré de sa ligne,
  DeepSeek seul dans `GUFO_CACHE`. Aussi #676 (plus de contenu entre appels
  d'outils parallèles), #680, #681, #683, #609. `--help` identique. Les
  trois modèles remesurés sur silentchuck, 16/16 chacun, pas de boucle,
  aucune erreur ; le 27B deux fois. 27B : banc HTTP au niveau de la 0.19.0
  (prefill à 52k 506 t/s, décode en code 67 t/s quand l'acceptance tient),
  mémoire 64 398 Mio contre 82 160 ; première série sur dossier neuf, 3
  ratés `no_compatible_boundary` et reprise 93,7 %, seconde série sur
  disque chaud 98,2 % et aucun raté (98,4 % en 0.19.0), agentique 42,5 à
  44,3 t/s (42,7). Flash-Next au niveau de la 0.19.0 (1 664 t/s à 52k,
  décode en code 95 à 98 t/s, agentique 58,4 t/s contre 59,5, reprise
  98,4 %). DeepSeek, remesuré pour la première fois depuis la 0.2.0 :
  agentique 29,6 t/s contre 27,3, acceptance 87,1 % contre 73,0, reprise
  92,2 % contre 88,9, mais **chargement 172 à 287 s** contre 72 s, à suivre
  (#609 change son chargement). Détail dans `HISTORIQUE-GUFO.md`.
- **0.21.0** (montée le 22/10/2026) : capture du prompt DFlash2 du 27B en
  mémoire épinglée bornée (#688, absente du CHANGELOG : 400 Mio épinglés
  par session dès le chargement, `slot_pinned_bytes`, comptés en plus du
  budget du cache), décode échantillonné de Flash-Next allégé (#699), YaRN
  en option au-delà de 262144 (#350 : `--enable-yarn`, seule option
  ajoutée, refusée à notre `--context 262144`). Aucun réglage changé. Le
  format des instantanés change : la première série part à froid sur
  **les deux** Qwen (3 ratés `no_compatible_boundary` chacun, reprise
  93,3 à 93,5 %), pas seulement sur Flash-Next comme annoncé ; la seconde,
  sur disque chaud, reprend 98,4 % (27B) et 98,8 % (Flash-Next). 27B et
  Flash-Next remesurés deux fois sur silentchuck, 16/16, pas de boucle,
  aucune erreur, aucun client étranger. 27B : prefill +2 % partout (515 t/s
  à 52k contre 505,5, 579 à 580 à 6,5k contre 566), ce qu'annonce #688 ;
  décode, agentique (43,8 à 44,3 t/s) et mémoire (63 871 à 64 020 Mio)
  inchangés. Flash-Next au niveau de la 0.20.0 (1 671 à 1 673 t/s à 52k,
  décode en code 90,5 à 95,0 t/s, agentique 56,8 à 59,2 t/s, acceptance
  89,7 %) : le gain de #699 reste sous le bruit du banc. Détail dans
  `HISTORIQUE-GUFO.md`.
- **0.22.0** (montée le 23/10/2026) : DFlash2 du 27B accéléré (#705,
  absente du CHANGELOG mais dans le tag : recopie depuis l'historique du
  prompt par l'index de Flash-Next, pénalités dans le brouillon, dernier
  niveau du prefill allégé), arène `qfn_mmq` propre à chaque stream HIP
  (#707) et indexeur BF16 sommé dans un ordre fixe (#714) pour Flash-Next,
  RAM libérée avant un checkpoint disque trop gros (#677). `--help`
  identique, aucun réglage changé. Le cache disque du **27B** repart à
  froid (3 ratés `no_compatible_boundary`, reprise 93,5 %), pas celui de
  Flash-Next (98,1 %). 27B (deux séries) et Flash-Next remesurés sur
  silentchuck, 16/16, pas de boucle, aucune erreur, aucun client étranger.
  27B : prefill +1 à 2 % (523 à 524,5 t/s à 52k contre 515, 584 à 586 à
  6,5k contre 580) ; agentique au même niveau (43,0 t/s, acceptance 71,0 %,
  reprise 98,5 % sur disque chaud) : le gain de #705, annoncé sur la
  recopie, ne se voit pas dans notre boucle ; la passe 2 du `refactor`
  part en prose de réflexion dans les deux séries (35,0 et 37,1 t/s contre
  66,7). Flash-Next : banc HTTP au niveau de la 0.21.0, agentique 61,0 t/s
  contre 56,8 (acceptance 89,5 %, reprise 98,1 %), chargement 80 s contre
  93. Détail dans `HISTORIQUE-GUFO.md`.
- **0.23.0** (montée le 24/10/2026) : Flash-Next, boucle du sélecteur
  bornée et coûts mesurés de la petite tête de brouillon en échantillonné
  (#742), petite tête ouverte au greedy seul ou contraint (#733, #739),
  poids lus par `mapped_file` (#734, #738), EmbeddingGemma 2 hors parc
  (#700). La partie sélecteur de #742 ne vaut que sous Clang 23 et plus :
  l'image publiée est en ROCm 7.2.3 / Clang 22 (ROCm 10.1 / Clang 24 =
  build d'évaluation amont sans image, on reste sur l'image publiée).
  `--help` identique, aucun réglage changé. Cache disque de Flash-Next
  invalidé (3 ratés `no_compatible_boundary`, reprise 93,7 %), d'où une
  seconde série : reprise 98,9 %. Flash-Next seul remesuré sur
  silentchuck, 16/16, pas de boucle, aucune erreur, aucun client étranger.
  Banc HTTP au niveau de la 0.22.0 (1 674 à 1 678 t/s à 52k, décode en
  code 93,7 à 97,7 t/s) ; agentique 58,4 puis 58,7 t/s contre 61,0,
  acceptance 89,7 %, dans la dispersion entre séries ; chargement 84 à
  87 s contre 80. Le soir même, le 27B passe au drafter DFlash 2 Q4_K_M
  conseillé par gufo (Q8_0 du parc avant) et à la vision (mmproj BF16) :
  remesuré sur silentchuck, 16/16, aucun client étranger ; contre la
  0.22.0 en Q8_0, prefill identique (524 t/s à 52k, 585 à 586 à 6,5k),
  décode en prose +4 à +6 % (45,5 à 54,7 t/s), en code identique, agentique
  44,9 t/s contre 43,0, acceptance 71,0 % inchangée, mémoire +0,9 Gio
  (mmproj résident) ; cache disque du 27B invalidé (reprise 93,7 %).
  Détail dans `HISTORIQUE-GUFO.md`.
- **À vérifier à la prochaine release** : la refonte du cache (reprise après
  crash non exercée ; trois débuts de conversation recalculés par le 27B à
  la série 0.11.0 puis par Flash-Next à la série 0.12.0, pas en 0.13.0, cause
  non établie) ;
  Flash-Next (chargement en 103 s en 0.12.0 et en 0.13.0 contre 86 s en
  0.11.0, y compris mesuré seul ; première requête à 6,5k dispersée, 1 187 à
  1 498 t/s selon la série) ; `--stall-timeout-ms` (#541), à poser ou non ;
  le 27B, non remesuré en 0.13.0 ; le coût de #549 sur la capture des snapshots, non
  lisible dans nos journaux ; les deux défauts du banc vus sur silentchuck
  (`.out` agentique à 0 token, `failed to preload … 404` au lancement,
  toujours là en 0.13.0) ;
  la machine de mesure (0.11.0 à 0.13.0 mesurées sur silentchuck seulement ;
  **plateforme changée le 12/10/2026 au soir**, BIOS 1.11, EC 0.17, VRAM
  1 Gio, `ttm.page_pool_size` : la référence est la série 0.13.0 de 22:19,
  entrée « Plateforme de silentchuck » du journal ; **limites de puissance
  du BIOS changées le 13/10/2026**, valeurs d'avant non relevées : cette
  référence ne vaut plus pour le prefill long, entrée v0.14.0 du journal) ;
  le nouveau cache de Flash-Next depuis la 0.14.0 (cache disque chaud et
  reprise après redémarrage exercés en 0.15.0, reprise après crash non
  exercée ; 27B et DeepSeek non redémarrés depuis la 0.14.0) ;
  l'ordre de `remesure.sh` (les
  écritures lentes de Flash-Next sont apparues juste après le 27B, qui
  remplit et évince le cache disque ; en 0.10.0, Flash-Next mesuré seul
  écrit en 119 à 164 ms, ce qui va dans ce sens sans le prouver : lire les
  `write_ms` de Flash-Next quand il passe en second) ; le
  prefill du 27B (1 à 2 % sous la 0.7.0 en 0.9.0 et en 0.9.1, 0,5 à 1 %
  en 0.10.0) ; la première
  série après une montée, à cache disque froid quatre fois de suite (0.8.1,
  0.9.0, 0.9.1, 0.10.0) ; le décode MTP de Flash-Next après une requête d'image
  (ralentissement signalé en relecture de #470, non mesuré ici) ;
  l'acceptance MTP agentique de Flash-Next (82,0 % à la première série de
  la 0.10.0 contre 84,6 à 85,7 % depuis la 0.5.0, une série, #485 touche le
  rattrapage MTP) ; la fréquence de la boucle de `creation` (une session
  sur 6 en 0.10.0, 1 sur 30 et 2 sur 38 dans le décompte de #388) ; la
  reprise à cache disque chaud, non lisible en 0.10.0 (seconde série
  faussée par la boucle).

## Ce qu'est gufo

- Moteur HIP écrit à la main pour gfx1151, licence MIT. Testé au commit
  `9cad139` (image `ghcr.io/gufo-org/toolboxes/gufo-runtime:latest` du 24/09,
  ROCm 7.2.3 embarqué, `gufo diagnose` en PASS sur bigchuck), remesuré au
  commit `d9a84f1` le 26/09/2026, sur la v0.1.1 le 28/09/2026 (27B et
  Flash-Next), la v0.2.0 le 29/09/2026 (27B, Flash-Next et DeepSeek), puis la
  v0.4.0, la v0.5.0, la v0.7.0, la v0.7.1, la v0.8.0, la v0.8.1, la v0.9.0, la v0.9.1, la v0.10.0, la v0.11.0, la v0.12.0, la v0.13.0, la v0.14.0, la v0.15.0, la v0.15.1, la v0.17.0, la v0.17.1, la v0.18.0, la v0.19.0, la v0.20.0, la v0.21.0, la v0.22.0 et la v0.23.0 (Flash-Next seul de la v0.7.1 à la v0.8.1, de la v0.13.0 à la v0.15.0, de la v0.17.0 à la v0.18.0 et en v0.23.0, les deux Qwen de la v0.9.0 à la v0.12.0, en v0.15.1 et en v0.19.0, les trois en v0.20.0, les deux Qwen en v0.21.0 et en v0.22.0, sur silentchuck depuis la v0.11.0 ; « Suivi en amont »). Les deux premières mesures
  précèdent toute release : la v0.1.0 n'est publiée que le 28/09/2026.
- Pas un llama.cpp : noyaux spécialisés par modèle et par forme de matrice,
  en partie adaptés de llama.cpp / ggml (MIT, cf. leur
  `THIRD_PARTY_NOTICES.md`) et de ds4 (antirez) pour DeepSeek.
- Modèles de texte servis ici : Qwen3.8-27B, Qwen3.8-Flash-Next, DeepSeek V4
  Flash (trois à l'évaluation), Inkling 2 Mini depuis la 0.37.0 (plus de
  l'audio, de l'image et de la vidéo).
- Un modèle par processus, pas de routeur, pas de n-gram ; budget de
  raisonnement depuis la 0.18.0 (#524), absent à l'évaluation ; API OpenAI compatible (`timings` au format llama.cpp dans le
  flux, `/metrics` sans compteur de cache ni de secondes).
- GGUF imposés. Refusés au chargement : notre Flash-Next Signal AP-Q4_K_XL
  (tenseur `output_hc_down.weight` en `IQ4_NL`) et notre DeepSeek UD-IQ3_XXS
  unsloth (format de stockage des experts). Seul le 27B (UD-Q4_K_XL + DFlash 2
  Q8_0) passe avec les fichiers du parc.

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
- budget de raisonnement, et stabilité (quatre releases en quatre jours,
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
llama-swap (v257, épinglé par SHA-256, dans une image dérivée de celle de gufo,
sans socket docker) écoute sur `:8009` et lance `gufo serve llm` pour le modèle
demandé (lignes de commande dans `runtime/gufo/gufo-llama-swap.yaml`). Le
client choisit `qwen3.8-27b`, `qwen3.8-flash-next`, `deepseek-v4-flash`
(IQ2XXS d'antirez, justesse à surveiller) ou `inkling-2-mini` par le champ `model`,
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
voix et transcription limitées à une file matérielle et transcription
déchargée après 60 s sans requête (voix aussi jusqu'au 25/10/2026), sinon le
GPU reste occupé à 100 % au repos (#272, section « Suivi en amont »).

Depuis les clients, par le proxy (`http://llmproxy`, modèles préfixés
`silentchuck/`, `bigchuck/` avant le 09/10/2026) : llm-proxy relaie la synthèse, la génération et l'édition
d'image, route les corps multipart (transcription, édition) d'après leur
champ `model` et sert `GET /v1/audio/voices` (commit bcaf63e du proxy).
Pour pi et omp, l'extension `tools/gufo-media.ts` ajoute deux outils :
`image_generation` (PNG dans le dossier de travail) et `parler` (lecture par
`pw-play`, voix intégrée ou décrite, cette dernière par VoiceDesign).
Vérifié le 25/09/2026 : `parler` sous pi en 10,6 s pour tout le tour,
`image_generation` (alors nommé `generer_image`) 512² en 20 étapes sous omp en 90 s pour tout le tour (bascule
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
18/11/2026 à la demande de l'utilisateur).

| Ticket | Sujet | État (date de chaque constat dans la colonne) |
|---|---|---|
| #1066 | Proposition : capacités d'extension pour la musique, le bruitage depuis une vidéo et le post-traitement image et vidéo (interpolation, **upscale Real-ESRGAN** : `POST /v1/images/upscale`, ×4, 62 ms par image en `realesr-general-x4v3`, déjà utilisé sur son fork), par D3rPapts, ouverte le 06/11 | **suivie à la demande de l'utilisateur** (08/11) : gufo n'a aucun upscale. En attendant, le chat de llm-proxy agrandit par une retouche de Qwen-Image-2.1-Turbo (`upscale_model`, 1024² vers 2048² en 182 s le 08/11, l'image est redessinée). Une fois livrée : un vrai super-résolveur dans le groupe d'images de `gufo-llama-swap.yaml` (poids à convertir, pas fournis par gufo), et le bouton *Agrandir* du proxy à rebrancher dessus. Pas encore de réponse de mainteneur au 08/11. Le 14/11, D3rPapst nous répond : extension `upscale-gufo-extension` (Real-ESRGAN natif HIP, proposée au registre par gufo-org/gufo-extension#12), appelée par `/v1/images/edits` faute de capacité dédiée (côtés multiples de 32, 4 MP au plus). gufo-org/gufo-extension#12 mergée le 17/11 par fedeizzo : l'extension est au registre (`gufo extension install upscale`, 0.1.0) ; capacité `image_upscale` toujours sans avis de mainteneur au 18/11 (aucun sur #1066 ni sur #12). Choix de l'utilisateur le 17/11, maintenu le 18/11 : ni essai ni réponse pour l'instant |

Constat du 29/09/2026 (v0.2.0), non revu depuis : rien n'est suivi en amont
sur d'autres quants (notre `IQ4_NL`), plusieurs modèles par serveur (« HTTP
model replacement not implemented »), un budget de raisonnement (livré
depuis par la 0.18.0, #524).

### Tickets : synthèse

Historique complet dans le journal.

- **#259 et #267, cache entre conversations** : #259 (le nôtre) fermé le
  07/10/2026 par #473, #267 fermé le 03/10/2026 par #386. Le 24/09/2026,
  ticket ouvert puis corrigé par nos soins (en grande partie une
  configuration) ; #279 (26/09) rend le staging automatique mais plafonné à
  1 Gio, insuffisant chez nous ; le 30/09 le mainteneur confirme les quatre
  points ; le 03/10/2026, trois sont corrigés : #369 (déjà dans la 0.5.0) et
  #386 (dans la 0.7.0). Le quatrième l'est par #473, mergée le 07/10/2026
  à 14:58 UTC, donc après la 0.9.0 et pas dedans : le plafond fixe de 1 Gio
  du staging automatique disparaît, il reste le huitième de la RAM
  disponible et le budget disque. D'après la PR, rien ne change pour
  Flash-Next à 262144 de contexte (le huitième de la RAM y borne déjà) et
  le conseil de poser 8 Gio à la main y est maintenu. Livrée en 0.9.1 et
  confrontée le 08/10/2026 : défaut résolu à 10,6 Gio sur le 27B (aucun
  refus sur une série agentique), environ 2 Gio estimés pour Flash-Next ;
  notre staging de 8 Gio reste. Retiré le 06/11/2026 avec la 0.30.0 :
  DeepSeek, dernier à s'en servir, passe au cache par composants (#1003),
  qui ignore l'option ; contournement clos.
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
- **#388** : section « Ticket #388 » plus bas.

### Versions : synthèse

Contenu, choix, mesures et lecture de chaque version dans le journal ; les
deux tableaux de remesure y sont aussi (« Mesures d'une version à l'autre »).

| Version | Date | Décision | À retenir |
|---|---|---|---|
| image `d9a84f1` | 26/09/2026 | déployée | prefill court de Flash-Next +5 % (#255), décode en prose du 27B -11 % avec l'acceptance, à confirmer ; staging automatique de #279 insuffisant, 8 Gio gardés |
| v0.1.1 (`b0f8673`) | 28/09/2026 | retenue, première image épinglée | gain dans le cache (un tiers de tokens recalculés en moins), pas dans le moteur ; cache disque toujours indispensable |
| v0.2.0 (`992113b`) | 29/09/2026 | retenue | échantillonnage officiel par défaut (#282), macro `qwen` réduite à `--think off` et macro `deepseek` retirée ; #272 corrigé (#317) ; DeepSeek remis en `--think off` après mesure |
| v0.3.0 (`fd1710b`) | 30/09/2026 | non montée | ni noyau, ni cache, ni serveur |
| v0.4.0 (`6aa87fc`) | 01/10/2026 | montée (`7c98484`) puis annulée (`b758eb7`) | 20 à 40 % de temps en plus sur les requêtes avec outils, boucle de 43 min sur Flash-Next (#368) |
| v0.5.0 (`23cacbb`) | 02/10/2026 | non retenue le 02/10, retenue le 03/10/2026 | ralentissement de #368 corrigé ; cache surtout en RAM (#348) ; boucle de Flash-Next toujours là, mais pas une régression (#388) |
| v0.6.0 (`cb46d63`) | 03/10/2026 | non montée, sautée | préfixes en cours partagés entre requêtes concurrentes (#382), sortie sur perte du contexte GPU (#390) |
| v0.7.0 (`aedc129`) | 04/10/2026 | retenue | pas de régression, 16/16 ; préfixe partagé appris en RAM sans `--cache-disk` (#386, ferme #267 : reprise sans disque de 90 à 91,8 %, cache disque gardé) ; décode agentique de Flash-Next 48,1 t/s ; `--cache-ram-bytes` explicite au-delà du budget automatique (#384) ; métriques au format llama.cpp et `/slots` (#389, #403) ; aucun réglage changé |
| v0.7.1 (`96a4647`) | 05/10/2026 | retenue | Flash-Next seul remesuré, 16/16, pas de régression : prefill long +4 à +6 % (#421), décode agentique 50,7 t/s, 31,8 s par passe ; 27B non remesuré ; baisse du prefill court au banc HTTP due à des écritures lentes du cache disque, présente aussi en 0.7.0 ; aucun réglage changé |
| v0.8.0 (`e03bb91`) | 05/10/2026 | retenue | `/v1/responses` compatible avec les clients OpenAI comme Codex (#434), seul changement ; Flash-Next seul remesuré, 16/16, au niveau de la 0.7.1 (reprise à 98,7 % due au cache disque déjà peuplé par la série du matin) ; 27B non remesuré depuis la 0.7.0 ; aucun réglage changé |
| v0.8.1 (`543300e`) | 06/10/2026 | retenue | appels d'outils gardés en syntaxe native, sans enveloppe JSON, et appel reconnu sans `</think>` fermé (#441), lignes vides de tête retirées (#446), historiques d'images (#447) ; Flash-Next seul remesuré, deux séries, 16/16, débits au niveau de la 0.8.0 ; reprise à 91,2 % à la première série (points de reprise disque de la 0.8.0 inutilisables, préfixe changé) puis 98,4 % ; une boucle de vérification sur `creation` à la seconde (88,7 s, PASS, forme de #388) ; 27B non remesuré depuis la 0.7.0 ; aucun réglage changé |
| v0.9.0 (`2e35aaf`) | 07/10/2026 | retenue | points de reprise du prompt de Flash-Next sans copie de l'état complet (#445), prefill à long contexte (#463), points de branchement appris gardés sous pression RAM (#466), pages CMA libres hors du budget RAM (sans effet ici, `CmaTotal` 0), messages système en cours de conversation remontés en tête pour Qwen (#449), `--trace` (#458, non posée), `--max-pending-per-client` au défaut de `--max-pending` (#467, 16 au lieu de 4) ; Flash-Next seul remesuré, deux séries, 16/16, débits au niveau de la 0.8.1, mémoire 107 Gio au lieu de 111 ; reprise à 93,1 % à la première série (une seule reprise disque, trois débuts de conversation recalculés) puis 98,6 % ; 27B remesuré (une série), 16/16, boucle agentique au niveau de la 0.7.0, prefill 1 à 2 % plus bas ; aucun réglage changé |
| v0.9.1 (`dea22ce`) | 08/10/2026 | retenue | prefill de Flash-Next par blocs de 4 096 tokens (#470), noyaux de prefill du 27B et de Flash-Next sans spill sous clang 23 (#459, image toujours en clang 22), staging automatique sans plafond de 1 Gio (#473) ; 27B (une série) et Flash-Next (deux séries) remesurés, 16/16 ; prefill long de Flash-Next à +4 % (1 481 t/s à 52k), mémoire et threads inchangés, 27B au niveau de la 0.9.0 ; reprise de Flash-Next à 91,5 % à la première série (cache disque froid) puis 99,2 % ; écritures du cache disque de Flash-Next à 2,3 à 3,2 s à la première série (115 à 127 ms en 0.9.0), non reproduites à l'essai croisé 0.9.0 / 0.9.1 du même jour (94 à 155 ms dans les deux versions), donc pas la version ; staging au défaut essayé sur le 27B (10,6 Gio, aucun refus), 8 Gio gardés ; aucun réglage changé |
| v0.10.0 (`3020d24`) | 09/10/2026 | retenue | prefill et rattrapage MTP de Flash-Next (#485), outils et streaming sur `/v1/messages` (#469, non essayé), tuiles IQ2 de DeepSeek pour les lots de 2 à 31 tokens (#482, non mesuré), RFC d'une refonte du cache de continuation (#488, #489, documentation seule) ; Flash-Next remesuré, deux séries ; prefill long à +5 à +7 % (1 583 t/s à 52k), décode, mémoire et threads inchangés ; 16/16 puis 15/16 : boucle d'appels d'outils sur `creation` à la seconde série (garde-temps de 300 s, 150 appels, forme de #388, pas de ticket), retenue par l'utilisateur ; reprise à 93,6 % à la première série (cache disque froid), seconde non comparable ; acceptance agentique à 82,0 % à la première série, à relire ; écritures du cache disque en 119 à 164 ms ; 27B remesuré après la décision (une série), 16/16, sans boucle, au niveau de la 0.9.1 ; `--help` identique, aucun réglage changé |
| v0.11.0 (`e3c0d4c`) | 10/10/2026 | retenue | première livraison de la refonte du cache de continuation (#493 à #517 : index de préfixes, baux de slots, manifestes disque, publication avec reprise après crash, éviction), frontière vivante à la restauration d'un point de reprise emprunté (#476), noyaux de décodage de Flash-Next (#518), images dans les résultats d'outils (#506, non essayé) ; **mesurée sur silentchuck**, contre les séries 0.10.0 du 09/10 au soir sur cette machine, une série par modèle, 16/16 sur les deux, pas de boucle ; Flash-Next : décode à +6 à +8 % (71,5 à 72,5 t/s en code, 52,7 t/s en agentique), prefill long à +1,4 à +2,7 % (1 606 t/s à 52k, dans la dispersion), acceptance agentique 84,6 %, reprise 98,6 % sur cache disque chaud ; 27B au niveau de la 0.10.0, reprise 93,5 % avec trois débuts de conversation recalculés (cause non établie) ; cache disque de la 0.10.0 relu sans rejet, écriture au nouveau format exercée par le 27B seul (3 points en 231 à 236 ms), reprise après crash non exercée ; `.out` agentique à 0 token et `failed to preload … 404` sur silentchuck, dans les deux versions ; `--help` identique, aucun réglage changé |
| v0.12.0 (`88090af`) | 11/10/2026 | retenue | snapshots de Flash-Next gardés dans la marge du device (#549, ferme #487 : `generation_failed` puis segfault quand la GTT est pleine), arguments des appels d'outils natifs diffusés au fil de l'eau (#534), adaptateur de continuation de Flash-Next livré inactif (#536), images et `count_tokens` sur `/v1/messages` (#510, #512, non essayés), `input_tokens` de Messages sans les lectures de cache (#530) ; mesurée sur silentchuck contre la 0.11.0, une série, 27B puis Flash-Next, 16/16 sur les deux, pas de boucle ; 27B identique ; Flash-Next : prefill long 1 à 2 % plus bas (1 589 t/s à 52k, dans la dispersion), décode en code 68,1 à 73,9 t/s et décode agentique 55,7 t/s (sans conclusion), acceptance 85,7 %, reprise 93,5 % avec trois débuts de conversation recalculés (cause non établie), 3 points écrits en 103 à 124 ms ; 27B repris à 98,8 % ; coût de #549 et gain de #534 non mesurés par nos bancs ; `--help` identique, aucun réglage changé |
| v0.13.0 (`fcf8bf7`) | 12/10/2026 | retenue | 128 lecteurs n-gram pour Flash-Next (#551), `--stall-timeout-ms` (#541, sortie en `device_lost` sans progression, désactivée par défaut, non posée), `cache_prompt` sur `/v1/completions` et `/completion` (#557), `stream` booléen ou `null` (#544) ; Flash-Next seul remesuré sur silentchuck contre la 0.12.0, une série, mesuré seul, 16/16, pas de boucle ; prefill long à +0,2 à +0,6 % (1 599 t/s à 52k, dans la dispersion : gain de #551 non lisible dans nos bancs, 133 threads contre 37), décode en code 70,2 à 71,7 t/s, agentique 53,1 t/s, acceptance 85,7 %, reprise 99,1 % sans raté sur cache disque chaud, aucune écriture disque ; 27B non remesuré ; `--help` : une option ajoutée, aucun réglage changé |
| v0.14.0 (`6cdc73c`) | 13/10/2026 | retenue | Flash-Next servi par le nouveau cache par composants (#573 : sélection entre slots, RAM et disque, pages épinglées à la demande, dossier `--cache-disk` possédé par un seul serveur qui y supprime les `*.kvc` de l'ancien format, `--cache-disk-staging-bytes` ignoré), repli `hipMallocManaged` (#460) ; **yaml changé** : dossier `GUFO_CACHE/flash-next` pour Flash-Next, staging retiré de sa ligne ; Flash-Next seul remesuré sur silentchuck, une série, 16/16, pas de boucle, aucune erreur ; premier token des petites requêtes 154 ms contre 256 ms ; prefill à 52k 1 532 t/s, 4 % sous la référence du 12/10 mais limites de puissance du BIOS changées le 13/10, +0,7 % contre la série 0.13.0 du même soir ; décode en code 71,7 à 72,7 t/s, agentique 51,7 t/s, acceptance 85,7 % ; reprise 93,7 % sur cache disque froid, 21 points publiés ; 27B non remesuré ; `--help` : aucune option ajoutée ni retirée |
| v0.15.0 (`89d6185`) | 14/10/2026 | retenue | correctif de #588 (#589 : pages du cache de Flash-Next épinglées sans compactage de la RAM de l'hôte), noyaux de prefill large de Flash-Next (#571, logits identiques) ; Flash-Next seul remesuré sur silentchuck contre la 0.14.0, une série, 16/16, pas de boucle, aucune erreur ; prefill à 52k 1 601 t/s (+4,5 %, au niveau de la référence du 12/10), décode inchangé (code 71,0 à 72,9 t/s, agentique 52,2 t/s ; les -4 % vus en amont ne se voient pas), chargement 79 s contre 98 s ; reprise 99,1 % sur cache disque chaud du nouveau format, relu après la montée ; passes 0,5 à 2,9 s plus longues, réponses plus longues (+9,8 % de tokens) ; `--help` : une description changée, aucun réglage changé |
| v0.15.1 (`f711612`) | 15/10/2026 | retenue | correctifs du cache de Flash-Next : #596 (images gardées dans un préfixe capturé, reprise sans prefill d'une requête relancée après annulation, points encore en RAM comptés dans l'espacement disque, mémoire des captures préparée avant le prefill ; 48/48 suites fonctionnelles en amont, capture C1 de 16–18 à ~25 ms) et #602 (empreintes des poids sautées sans cache disque, sans effet chez nous qui gardons `--cache-disk`) ; Flash-Next seul remesuré sur silentchuck contre la 0.15.0, une série, 16/16, pas de boucle, aucune erreur ; banc HTTP au niveau de la 0.15.0 (prefill à 52k 1 603 t/s contre 1 601, décode en code 66,9 à 77,1 t/s contre 71,0 à 75,2), décode agentique 50,4 t/s contre 52,2 (une série, sans conclusion), acceptance 85,7 %, chargement 82 s ; reprise 98,5 % sur cache disque chaud (7 restaurations disque), aucun point écrit, 60 refus `min_step`, aucun `persistence_incomplete` (rien de #597, ouvert, vu) ; #598 (décode et chargement en retrait sur la 0.13.0 chez un utilisateur) non reproduit ; 27B remesuré ensuite contre la 0.12.0, sa dernière mesure, une série : 16/16, pas de boucle, décode en code 65,1 à 65,3 t/s contre 66,4 à 66,9, agentique 42,1 t/s contre 42,5, acceptance 70,2 %, reprise 93,6 % sur cache disque froid, prefill 5 % plus bas (497 t/s à 52k contre 522, 556 contre 586 à 6,5k), confondu avec les changements de plateforme du 12/10 et de limites de puissance du 13/10, postérieurs à la 0.12.0 ; `--help` non comparé ; aucun réglage changé |
| v0.17.0 (`2af314b`) | 17/10/2026 | retenue | 0.16.0 sautée ; MTP de Flash-Next proposé sur un vocabulaire réduit (#603 : logits de la cible identiques, texte échantillonné pouvant différer), surcoût des points de reprise réduit en contexte long (#615), `/health` en 503 pendant le chargement (#610, sans effet : llama-swap attend un 200), cache réutilisé quand `tool_choice` change (#623), attente de publication disque bornée par le coût du prefill (#621), éviction disque après récupération des orphelins (#625), attention creuse compactée (#622), sidecar vision préparé au chargement et résident (#616 : `event=vision_prepared`, 904 Mo pour le mmproj de Flash-Next, budget RAM du cache 14,32 Go contre 14,42) ; `--help` identique à celui de la 0.15.1 ; Flash-Next seul remesuré sur silentchuck contre la 0.15.1, une série, 16/16, pas de boucle, aucune erreur ; décode en code 80,7 à 82,0 t/s contre 66,9 à 73,9, agentique 57,0 t/s contre 50,4, acceptance 84,6 %, passes 31,1 / 24,5 / 22,7 s contre 27,7 / 31,0 / 31,2 ; prefill inchangé (1 599 t/s à 52k contre 1 603) ; reprise 93,5 % sur cache disque froid (aucune restauration disque, 3 ratés `no_compatible_boundary` en tête de boucle, cause non établie), chargement 92,6 s contre 80,5 ; 27B et DeepSeek non remesurés ; aucun réglage changé |
| v0.17.1 (`a8ed7af`) | 18/10/2026 | retenue | attention moins coûteuse en profondeur (#626, annoncé AR pp128K +2,5 %), contexte répété copié dans les brouillons MTP de Flash-Next (#613, prompt lookup : 3 requêtes agentiques sur 53 l'utilisent), blocages du cache et du premier prompt réduits (#633), tentatives refusées sur capacité avant lecture (#636) ; `--help` identique à celui de la 0.17.0 ; Flash-Next seul remesuré sur silentchuck contre la 0.17.0, une série, 16/16, pas de boucle, aucune erreur ; banc HTTP rejoué (cinq requêtes d'un client étranger sur `:8009` pendant le premier) ; prefill +3 à +4 % de 6,5k à 52k (1 667 t/s à 52k contre 1 599), décode en code 93,9 à 96,2 t/s contre 80,7 à 82,0, prose dispersée suivant l'acceptance (58 à 92 t/s), agentique 58,1 t/s contre 57,0, acceptance 92,3 % contre 84,6 %, passes 31,5 / 23,4 / 27,9 s ; reprise 93,3 % sur cache disque froid, mêmes 3 ratés `no_compatible_boundary` ; chargement 105,8 s ; 27B et DeepSeek non remesurés ; aucun réglage changé |
| v0.18.0 (`6c682a2`) | 19/10/2026 | montée | blocages du prompt et du décode de Flash-Next réduits (#653 : pages hôte protégées du compactage, patch ROCr requalifié), instantanés du cache disque hors du cache de pages (#477), cache de pages récupérable compté dans le cgroup (#637), état récurrent dédoublé (#650, 27B), schémas d'outils non stricts conservés sur Chat et Responses (#643), `--reasoning-budget` (#524, non posé), vocabulaire des sorties structurées préparé au chargement (#638, 26,4 ms) ; `--help` : une option ajoutée ; Flash-Next seul remesuré sur silentchuck contre la 0.17.1, une série, 16/16, pas de boucle, aucune erreur, aucun client étranger ; prefill au niveau de la 0.17.1 (1 672 t/s à 52k), décode en code 89,9 à 92,8 t/s contre 93,9 à 96,2 (acceptance 2 points plus basse), prose 86 à 90 t/s, agentique 56,7 t/s contre 58,1, acceptance 93,5 % contre 92,3 %, passes 27,5 / 30,0 / 26,3 s ; reprise 93,8 % sur cache disque froid, mêmes 3 ratés `no_compatible_boundary` ; chargement 94,8 s ; 27B et DeepSeek non remesurés ; aucun réglage changé |
| v0.19.0 (`7b27845`) | 20/10/2026 | montée | petite tête MTP pour les requêtes échantillonnées à plusieurs sessions (#655) et brouillons gloutons tarifés à l'occupation du décode (#664, Flash-Next), somme des blocs q8_1 corrigée (#667), vérification du 27B en wave64 (#660), `/props` au format de llama-server (#669) ; `--help` identique ; 27B et Flash-Next remesurés sur silentchuck, une série chacun, 16/16, pas de boucle, aucune erreur, aucun raté de cache ; Flash-Next contre la 0.18.0 : banc HTTP au même niveau (1 667 t/s à 52k, décode en code 89,1 à 93,7 t/s), agentique 59,5 t/s contre 56,7, acceptance 88,4 % contre 93,5 %, passes 26,4 / 26,1 / 21,9 s, reprise 98,6 % sur cache disque chaud, chargement 99 s ; 27B contre la 0.15.1 : décode en code 66,1 à 67,3 t/s contre 65,1 à 65,3, prefill à 52k 506 t/s contre 497, agentique 42,7 t/s contre 42,1, acceptance 70,8 % contre 70,2 %, reprise 98,4 %, chargement 43 s ; DeepSeek non remesuré ; aucun réglage changé |
| v0.20.0 (`0c03748`) | 21/10/2026 | montée | cache par composants pour le 27B en AR et DFlash2 (#540 : dossier possédé, staging ignoré, **yaml changé** : `GUFO_CACHE/qwen3.8-27b`, staging retiré de sa ligne), #676, cache sans réinitialisations répétées (#680), petites projections F16/BF16 de Flash-Next (#681), lignes n-gram préchargées (#683), chargement de DeepSeek au-delà du pool (#609) ; `--help` identique ; les trois modèles remesurés sur silentchuck, 16/16, pas de boucle, aucune erreur, le 27B deux fois ; 27B contre la 0.19.0 : prefill à 52k 506 t/s (505,5), décode en code 67,1 à 67,4 t/s quand l'acceptance tient (66,1 à 67,3), mémoire 64 398 Mio contre 82 160, agentique 44,3 puis 42,5 t/s (42,7), acceptance 70,0 puis 72,1 %, reprise 93,7 % sur dossier neuf (3 ratés `no_compatible_boundary`) puis 98,2 % sur disque chaud (aucun raté) ; Flash-Next contre la 0.19.0 : prefill à 52k 1 664 t/s (1 667), décode en code 95,1 et 97,8 t/s (une passe à 55,9 en prose de raisonnement), agentique 58,4 t/s (59,5), acceptance 88,0 %, reprise 98,4 %, chargement 102 à 158 s (97 à 123) ; DeepSeek contre la 0.2.0 : agentique 29,6 t/s (27,3), acceptance 87,1 % (73,0), reprise 92,2 % (88,9), premier token 696 ms (574), chargement 172 à 287 s (72) ; aucun autre réglage changé |
| v0.21.0 (`7110c79`) | 22/10/2026 | montée | capture du prompt DFlash2 du 27B en mémoire épinglée bornée (#688, absente du CHANGELOG : 400 Mio épinglés par session au chargement, comptés en plus du budget du cache), décode échantillonné de Flash-Next allégé (#699), YaRN en option au-delà de 262144 (#350) ; `--help` : `--enable-yarn` ajoutée, sans objet à notre `--context 262144` ; format des instantanés changé, première série à froid sur les deux Qwen (3 ratés `no_compatible_boundary`, reprise 93,5 et 93,3 %) ; 27B et Flash-Next remesurés deux fois sur silentchuck, 16/16, pas de boucle, aucune erreur ; 27B contre la 0.20.0 : prefill à 52k 515 t/s (505,5), à 6,5k 579 à 580 (566), décode en code 60,8 à 67,7 t/s, mémoire 63 871 à 64 020 Mio (64 398), agentique 44,3 puis 43,8 t/s (42,5), acceptance 72,1 puis 70,0 %, reprise 98,4 % sur disque chaud (98,2) ; Flash-Next contre la 0.20.0 : prefill à 52k 1 671 à 1 673 t/s (1 664), décode en code 90,5 à 95,0 t/s (95,1 et 97,8), agentique 59,2 puis 56,8 t/s (58,4), acceptance 89,7 % (88,0), reprise 98,8 % sur disque chaud (98,4), chargement 93 à 97 s (102) ; DeepSeek non remesuré ; aucun réglage changé |
| v0.22.0 (`7b1bf04`) | 23/10/2026 | montée | DFlash2 du 27B accéléré (#705, absente du CHANGELOG : recopie depuis l'historique du prompt, pénalités dans le brouillon, dernier niveau du prefill allégé), arène `qfn_mmq` par stream HIP (#707) et indexeur BF16 en ordre fixe (#714) pour Flash-Next, brouillons MTP échantillonnés tarifés à l'occupation (#703), RAM libérée avant un checkpoint disque trop gros (#677), « leaves » du portage Windows (#711, #713, #729, sans effet sous Linux) ; `--help` identique ; cache disque du 27B invalidé (3 ratés `no_compatible_boundary`, reprise 93,5 %), pas celui de Flash-Next ; 27B remesuré deux fois et Flash-Next une fois sur silentchuck, 16/16, pas de boucle, aucune erreur ; 27B contre la 0.21.0 : prefill à 52k 523 à 524,5 t/s (515), à 6,5k 584 à 586 (580), décode en code 67,6 à 68,7 t/s mais 35,0 et 37,1 sur la passe 2 (prose de réflexion, deux séries), mémoire 63 958 à 64 068 Mio (63 871), agentique 43,2 puis 43,0 t/s (43,8), acceptance 71,0 % (70,0), reprise 98,5 % sur disque chaud (98,4) ; Flash-Next contre la 0.21.0 : prefill à 52k 1 668 t/s (1 671), décode en code 92,4 à 96,0 t/s (92,4 à 95,0), agentique 61,0 t/s (56,8), acceptance 89,5 % (89,7), reprise 98,1 % (98,8), chargement 80 s (93) ; DeepSeek non remesuré ; aucun réglage changé |
| v0.23.0 (`1fafd5a`) | 24/10/2026 | montée | Flash-Next : boucle du sélecteur bornée (#742, Clang 23 et plus seulement, sans effet sur l'image publiée en ROCm 7.2.3 / Clang 22) et coûts mesurés de la petite tête de brouillon en échantillonné (#742), petite tête ouverte au greedy seul ou contraint (#733, #739) ; poids et shards lus par `mapped_file` (#734, #738) ; EmbeddingGemma 2 sur `/v1/embeddings` (#700, #751, hors parc) ; `--help` identique ; cache disque de Flash-Next invalidé (3 ratés `no_compatible_boundary`, reprise 93,7 %) ; Flash-Next remesuré deux fois sur silentchuck, 16/16, pas de boucle, aucune erreur ; contre la 0.22.0 : prefill à 52k 1 674 à 1 678 t/s (1 668), décode en code 93,7 à 97,7 t/s (92,4 à 96,0), agentique 58,4 puis 58,7 t/s (61,0), acceptance 89,7 % (89,5), reprise 98,9 % sur disque chaud (98,1), chargement 84 à 87 s (80) ; le soir, 27B passé au drafter DFlash 2 Q4_K_M conseillé et à la vision (mmproj BF16), remesuré, 16/16 : contre la 0.22.0 en Q8_0, prefill identique, décode en prose +4 à +6 %, agentique 44,9 t/s (43,0), acceptance 71,0 % (71,0), mémoire 64 905 Mio (63 958 à 64 068), reprise 93,7 % sur cache disque invalidé ; DeepSeek non remesuré |
| v0.24.0 (`0f1bc87`) | 25/10/2026 | montée | rien sur le 27B, Flash-Next, DeepSeek ni le cache : champs d'échantillonnage llama.cpp neutres acceptés au lieu d'un 400 (#732, Open WebUI ; pi et omp non touchés), connexion décomptée dès la réponse envoyée (#750, `--max-connections`), `--served-model-name` répétable (#736, sans usage avec llama-swap), EmbeddingGemma 2 en entrées image et attention sur matrix cores (#759, #770, hors parc) ; `--help` : la seule ligne de `--served-model-name` change ; cache disque de Flash-Next non invalidé (aucun raté, reprise 98,1 %) ; Flash-Next seul remesuré sur silentchuck, une série, 16/16, pas de boucle, aucune erreur (hors le 404 habituel du préchargement de llama-swap, présent à chaque série), aucun client étranger (`queue_depth=1`, `queue_ms` au plus 94) ; contre la 0.23.0 : prefill à 52k 1 678 t/s (1 674 à 1 678), à 6,5k 1 576 à 1 586 (1 583), décode en code 97,0 à 102,2 t/s (93,9 à 95,3), agentique 59,7 t/s (58,4 puis 58,7), acceptance 89,7 % (89,7), mémoire 110 727 Mio (111 189) ; chargement 148,6 s contre 84 à 87, hors de tout l'historique (77 à 115 s), non expliqué, à revoir au prochain chargement ; 27B et DeepSeek non remesurés ; aucun réglage changé |
| v0.26.0 (`78d7418`) | 28/10/2026 | montée (0.25.0 sautée, rien pour nous) | toolchain Linux passée à ROCm 10.1 / Clang 24 seule (#847, image comprise), prefill DeltaNet par blocs de Flash-Next mergé puis retiré (#758, #850 : décisions gloutonnes faussées), poids Qwen en mémoire GPU (#708), pages safetensors de TTS et ASR rendues après upload (#845, la nôtre), requête vidée avant la fermeture du répondeur de chargement (#795), plus de 128 outils (#827) ; `--help` : `--cache-ram-bytes` accepte `off`, aucun défaut changé ; caches disque des deux Qwen invalidés (3 ratés `no_compatible_boundary` chacun) ; 27B et Flash-Next remesurés sur silentchuck, une série, 16/16, pas de boucle, aucune erreur, aucun client étranger ; 27B contre la 0.23.0 : prefill à 52k 494 t/s (524), à 6,5k 553 à 554 (585 à 586), soit -4 à -6 %, dû tout entier à ROCm 10.1 (bissection du jour : 0.25.0 à 524, image de #847 seule à 493, 0.26.0 à 493 ; écart documenté en amont), agentique 43,6 t/s (44,9), acceptance 71,0 % (71,0), mémoire 65 041 Mio (64 905), chargement 15,2 s à chaud (14,5) ; Flash-Next contre la 0.24.0 : prefill court +6 % (1 583 à 1 587 t/s contre 1 496 à 1 499), à 52k 1 654 (1 678), décode en code 94,6 à 97,7 t/s (97,0 à 102,2), agentique 59,4 t/s (59,7), acceptance 84,4 % (89,7), chargement 84,6 s (148,6, non reproduit) ; RSS TTS Base 197 Mio (4,2 Gio), ASR 188 Mio (1,8 Gio) ; DeepSeek non remesuré ; aucun réglage changé |
| v0.27.0 (`de15fdb`) | 29/10/2026 | montée | Flash-Next : zones de travail qfn_mmq par stream démarrées à 16 Mio et agrandies par blocs (#740), Q8_0 inject et alpha/beta sur leurs noyaux F32 (#788, sans effet sur l'UD officielle, tenseurs déjà F32) ; 27B : 9 à 15 lignes K-quant en une passe masquée de 16 (#779, sortie identique, gain annoncé à 2-3 requêtes DFlash2 concurrentes seulement) ; serveur : `cache_persist: false` (#811) et logprobs (#814) par requête ; `--help` identique, aucun défaut changé ; 27B et Flash-Next remesurés sur silentchuck, une série, 16/16, pas de boucle, aucune erreur ; 27B contre la 0.26.0 : prefill à 52k 494 t/s (493), à 6,5k 554 à 555 (552 à 553), agentique 44,6 t/s (43,6), acceptance 70,8 % (71,0), mémoire 64 997 Mio (65 041), chargement 25,4 s (15,2, non expliqué) ; Flash-Next contre la 0.26.0 : prefill court 1 581 t/s (1 583 à 1 587), à 52k 1 654 (1 654), décode en code 92,6 à 97,0 t/s (94,6 à 97,7), agentique 59,7 t/s (59,4), acceptance 85,5 % (84,4), mémoire 110 070 Mio (110 299, -229 : #740 à une requête), chargement 87,4 s (84,6) ; cache disque de Flash-Next conservé à travers la montée (4 reprises disque, aucun raté, 98,1 % repris), celui du 27B toujours 3 ratés `no_compatible_boundary` ; DeepSeek non remesuré ; aucun réglage changé |
| v0.28.1 (`12effe3`) | 01/11/2026 | montée | 0.28.0 sautée en service : 27B, géométries de GEMM de vérification à 2-8 lignes (#874) ; Qwen-Image, poids lus depuis les fichiers (#830) ; embeddings sans usage ici (#869, #870). 0.28.1 : Flash-Next, chaînes MTP arrêtées au premier brouillon sous 0,85 de probabilité (#882, annoncé +11 % en MTP à une session, réponses identiques) et lignes de prefill indépendantes de la route de passe (#875, restauration de points de reprise) ; `--help` de `serve llm` et `serve image` identique, aucun défaut changé ; 27B et Flash-Next remesurés sur silentchuck, une série, 16/16, pas de boucle ; 27B contre la 0.27.0 : prefill à 52k 494 t/s (494), à 6,5k 553 (554 à 555), agentique 45,9 t/s (44,6), acceptance 70,0 % (70,8), mémoire 64 734 Mio (64 997), chargement 29,3 s (25,4), 16 scénarios en 108,2 s (115,7), 4 reprises disque sans raté (3 ratés `no_compatible_boundary` avant, cause du changement non établie), prefill agentique 9 s (17) ; Flash-Next contre la 0.27.0 : prefill court 1 577 t/s (1 581), à 52k 1 633 (1 654, -1,3 %, une seule mesure), décode en code 92,6 à 96,2 t/s (92,6 à 97,0), agentique 60,8 t/s (59,7, +2 %), acceptance 92,0 % (85,5), décode des 8 tokens après prefill 80 à 82 t/s (50 à 53), mémoire 109 816 Mio (110 070), chargement 106,5 s (87,4, non expliqué), 16 scénarios en 72,6 s (76,7), reprise 98,4 % (98,1) ; le +11 % de #882 ne se retrouve pas en décode long ici, le gain est dans l'acceptance et les réponses courtes ; DeepSeek non remesuré ; aucun réglage changé |
| v0.29.0 (`883f67b`) | 04/11/2026 | montée | tous les modèles en extensions compilées (#911 à #942 ; `diagnose --section extensions` : `qwen`, `qwen38_flash_next`, `deepseek_v4_flash` présents, options spéculatives inchangées) ; 27B, vocabulaire de brouillon DFlash2 réduit (#988) et GEMV K-quant (#995) ; Flash-Next, prefill fusionné (#895, #890, #894), passes de 4 096 lignes (#954), points de reprise alignés sur 4 et format d'instantané 19 (#877) ; `--api-key` retiré (#957) ; `--help` de `serve llm` sans défaut changé ; 27B et Flash-Next remesurés sur silentchuck, une série, 16/16, pas de boucle ; 27B contre la 0.28.1 : prefill à 52k 495 t/s (494), à 6,5k 554 (553), décode en prose 47,1 à 50,4 t/s (48,2 à 53,1), agentique 44,3 t/s (45,9), acceptance 70,0 % (70,0), mémoire 63 500 Mio (64 734), chargement 24,5 s (29,3), 16 scénarios en 121,7 s (108,2), 3 ratés `no_compatible_boundary` en tête de scénario (4 reprises disque avant), prefill agentique 17 s (9) ; Flash-Next contre la 0.28.1 : prefill court 1 633 t/s (1 577, +3,4 %), à 52k 1 703 (1 633, +4,3 %), décode en code 91,3 à 94,8 t/s (92,6 à 96,2, réponses plus courtes), agentique 59,8 t/s (60,8), acceptance 92,6 % (92,0), mémoire 108 907 Mio (109 816), chargement 95,5 s (106,5), 16 scénarios en 81,1 s (72,6), reprise 93,2 % (98,4), mêmes 3 ratés aux mêmes requêtes ; ratés dus au cache disque froid (format 19), confirmé par une seconde série à cache chaud : aucun raté, 4 reprises disque, reprise 98,5 % / 97,9 %, 16 scénarios en 113,3 s / 76,5 s (+4,7 % / +5,4 %), agentique 44,6 / 63,8 t/s ; DeepSeek non remesuré ; aucun réglage changé |
| v0.31.0 (`be7bd3b`) | 06/11/2026 | montée (0.30.0 comprise) | DeepSeek au cache par composants (#1003) et ancien cache retiré (#1014), **yaml changé** : `GUFO_CACHE/deepseek-v4-flash`, staging retiré de sa ligne (dernier contournement #259/#279 clos) ; Flash-Next, points de reprise pris dans les passes de prefill (#963) et passes limitées par la capacité alignées (#1016), poids en révision Unsloth Dynamic 3.1 `d96201194f10` (#1031, mêmes tenseurs) ; schémas d'outils à tableaux sans `items` (#1012) ; 0.31.0 : API d'extensions surtout ; `--help` sans option ajoutée ni retirée ; les trois modèles remesurés sur silentchuck, 16/16, pas de boucle ; 27B contre la 0.29.0 (cache chaud) : prefill à 52k 494 t/s (495), à 6,5k 554 (554), décode en prose 46,7 à 52,3 t/s (47,1 à 50,4), agentique 44,9 t/s (44,6), acceptance 72,3 % (71,0), mémoire 64 623 Mio (63 500), chargement 30,4 s (24,5), 16 scénarios en 109,6 s (113,3), reprise 98,5 % (98,5), 4 reprises disque sans raté, cache conservé à travers la montée ; Flash-Next contre la 0.29.0 : prefill court 1 639 à 1 641 t/s (1 630 à 1 635), à 52k 1 701 (1 703), décode en code 94,0 à 97,3 t/s (91,3 à 94,8), mémoire 110 117 Mio (108 907), chargement 99,5 s (95,5) ; cache disque froid à la première série (nouveaux poids) : 3 ratés `no_compatible_boundary`, reprise 93,3 %, agentique 59,5 t/s, 74,7 s ; seconde série à cache chaud : aucun raté, 4 reprises disque, reprise 97,9 % (97,9), agentique 62,5 t/s (63,8), acceptance 94,1 % (92,0), 16 scénarios en 70,5 s (76,5) ; DeepSeek contre la 0.20.0 : prefill court 431 t/s (420), à 42k 459 (454), décode en prose 35,5 à 41,1 t/s (30,6 à 35,5), en code 44,0 à 44,8 (38,5 à 38,9, +15 %), mémoire 113 145 Mio (114 448), chargement 153 s (172), dossier de cache neuf : 3 ratés `no_compatible_boundary`, reprise 94,2 % (92,2), agentique 33,6 t/s (29,6), premier token 661 ms (696), 283,9 s dont un `slugify.js` à 116 s ; à cache chaud : aucun raté, 4 reprises disque, reprise 96,1 %, agentique 36,4 t/s, acceptance 88,1 % (87,1), 174,5 s ; aucun autre réglage changé |
| v0.32.0 (`c40862f`) | 08/11/2026 | montée | prefill découpé par couches à côté des sessions qui décodent (#1079, #1042, #1080, #1039), `--prefill-chunk` déprécié et ignoré (#1095, non utilisé) ; Flash-Next, expert partagé recouvert au décode (#1048) ; schémas d'outils stricts (#1059, #1052), budget de raisonnement (#1064) ; extensions en modules chargeables (#1077) ; `--help` : seule la description de `--prefill-chunk` change ; 27B et Flash-Next remesurés sur silentchuck, 16/16, pas de boucle ; 27B contre la 0.31.0 : prefill à 52k 494,8 t/s (494,4), à 6,5k 554 (555), court 505 à 520 (507 à 522), décode en prose 44,9 à 51,4 t/s (46,7 à 52,3, non confirmé en agentique), en code 70,7 de médiane (69,1), mémoire 65 307 Mio (64 623), chargement 32,8 s (30,4) ; cache disque froid à la première série : 3 ratés `no_compatible_boundary`, reprise 93,6 %, agentique 45,4 t/s ; seconde série à cache chaud : aucun raté, 4 reprises disque, reprise 98,8 % (98,5), agentique 44,1 t/s (44,9), acceptance 70,7 % (72,3), 16 scénarios en 108,1 s (109,6) ; Flash-Next contre la 0.31.0 (cache chaud) : prefill à 52k 1 715 t/s (1 701), court 1 608 à 1 629 (1 639 à 1 641), décode en code 92,1 à 96,9 t/s (94,0 à 97,3), mémoire 109 644 Mio (110 117), chargement 96,4 s (99,5), cache conservé : aucun raté, 4 reprises disque, reprise 98,1 % (97,7), agentique 60,2 t/s (62,5), acceptance 93,9 % (90,9), 16 scénarios en 73,3 s (70,5) ; DeepSeek non remesuré ; aucun réglage changé |
| v0.33.0 (`77dff82`) | 09/11/2026 | montée | calibrage au chargement du recouvrement de l'expert partagé de Flash-Next (#1112, corrige #1107, Windows seul ; recouvrement gardé sous Linux) ; cache qui ne se fige plus au plafond d'enregistrements (#1104, aucun refus de ce type chez nous) ; copie d'instantané dans un seul enregistrement hôte (#1117, Windows) ; options des fournisseurs d'image en extension (#1050, aucune pour Qwen-Image) ; `--help` de `serve llm` identique ; 27B et Flash-Next remesurés sur silentchuck, 16/16, pas de boucle ; 27B contre la 0.32.0 : prefill à 52k 492,8 t/s (494,8), à 6,5k 551,5 (554), court 501,8 à 519,4 (505 à 520), décode en prose 38,5 à 51,3 t/s (44,9 à 51,4, creux d'une passe), en code 69,1 de médiane (70,7), mémoire 64 696 Mio (65 307), chargement 23,1 s (32,8), cache conservé : aucun raté, 4 reprises disque, reprise 98,8 % (98,8), agentique 44,1 t/s (44,1), acceptance 70,5 % (70,7), 16 scénarios en 104,1 s (108,1) ; Flash-Next contre la 0.32.0 : prefill à 52k 1 712 t/s (1 715), court 1 623 à 1 630 (1 608 à 1 629), décode en code 91,5 à 97,2 t/s (92,1 à 96,9), mémoire 109 884 Mio (109 644), chargement 82,3 s (96,4) ; cache disque froid après la montée : 3 ratés `no_compatible_boundary`, reprise 93,1 % (98,1), agentique 63,7 t/s (60,2), acceptance 91,8 % (93,9), 16 scénarios en 74,4 s (73,3) ; DeepSeek non remesuré ; aucun réglage changé ; extension strycast-qwen35moe abandonnée |
| v0.34.0 (`2845939`) | 12/11/2026 | montée | recul MTP de Flash-Next qui se récupère après des observations en lot (#912, acceptance inchangée chez nous) ; live frontier repris après une réponse re-tokenisée (#1154) ; nombres et défauts des appels d'outils comme llama.cpp (#1146, #1128, #1168) ; `--draft-tokens`, `--min-draft-tokens`, `--draft-policy` dépréciées (#1124, non posées ici) ; `serve image --lora` (#861) ; 27B et Flash-Next remesurés sur silentchuck, 16/16, pas de boucle ; 27B contre la 0.33.0 : prefill à 52k 492,8 t/s (492,8), à 6,5k 551,5 à 553,0 (551,5), court 511,3 à 523,6 (501,8 à 519,4), décode en prose 39,5 à 52,9 t/s (38,5 à 51,3), en code 69,2 de médiane (69,1), mémoire 64 769 Mio (64 696), chargement 22,9 s (23,1) ; cache disque froid après la montée : 3 ratés `no_compatible_boundary`, reprise 93,7 % (98,8), agentique 43,8 t/s (44,1), acceptance 70,9 % (70,5), 16 scénarios en 111,2 s (104,1) ; Flash-Next contre la 0.33.0 : prefill à 52k 1 704 t/s (1 712), court 1 634 à 1 643 (1 623 à 1 630), décode en code 91,9 à 97,1 t/s (91,5 à 97,2), mémoire 109 998 Mio (109 884), chargement 89,4 s (82,3), cache chaud : aucun raté, 4 reprises disque, reprise 98,1 % (93,1), agentique 58,0 t/s (63,7), 84,6 s (74,4) ; seconde série : reprise 98,4 %, agentique 61,6 t/s, acceptance 93,8 % (91,8), 71,7 s, le premier écart étant de la variance du modèle ; DeepSeek non remesuré ; aucun réglage changé ; 27B remesuré sur l'UD-Q4_K_XL du 19/08/2026, puis requalifié le jour même sur sa republication Unsloth Dynamic 3.1 (`ce331efc`, #1167, 16,45 Gio) : 16/16, débits et acceptance au niveau de l'ancien fichier, reprise 99,0 % à cache chaud ; ancien fichier supprimé de silentchuck le jour même, bigchuck (llama-cpp-rocm-strix) non requalifié (injoignable) |
| v0.35.0 (`0260e11`) | 17/11/2026 | montée | tête de brouillon MTP de Flash-Next en Q4_K (#1209, +2,6 % annoncés) ; points de reprise du 27B capturés dans le prefill (#1224) ; cache disque : fins de réponse écrites, éviction par lignée, historique d'accès persistant (#1183) ; multipart strict RFC 7578 (#1176, cassant ; voix, transcription et édition d'image vérifiées par llm-proxy) ; `--help` : description de `--max-pending` seule ; 27B et Flash-Next remesurés sur silentchuck, 16/16, pas de boucle ; 27B contre la série précédente : prefill à 52k 492,5 t/s (492,7), décode en code 68,9 à 70,2 (68,7 à 70,1), mémoire 67 925 Mio (64 533, frontières retenues vraisemblablement), cache chaud, reprise 98,9 % (99,0), agentique 43,6 t/s (43,7), acceptance 71,0 % (71,0), 111,7 s (108,0), 52 points de reprise écrits (0) ; Flash-Next : prefill à 52k 1 718 t/s (1 704), court 1 575 à 1 595 (1 634 à 1 643), décode en code 96,4 à 97,7 (91,9 à 97,1), mémoire 111 116 Mio (109 998), cache disque froid (3 ratés, reprise 93,6 %), agentique 63,7 t/s (61,6), acceptance 92,0 % (93,8), 76,1 s (71,7) ; DeepSeek remesuré à la demande contre la 0.31.0 : prefill à 42k 460,5 t/s (459), décode en code 46,4 à 47,3 (44,0 à 44,8), mémoire 113 587 Mio (113 145), chargement 127 s (153), cache chaud, reprise 96,2 % (96,1), agentique 39,1 t/s (36,4), acceptance 88,1 % (88,1), 163,8 s (174,5), 16/16 ; aucun réglage changé |
| v0.36.0 (`4a7d8c6`) | 23/11/2026 | montée | Flash-Next : MoE wave32, WMMA Q8, graphes HIP en lot (#1321), passes de 14K lignes (#1265) ; cache par composants : points de reprise sur les pages de la session (#1308), restaurations disque parallèles (#1271) et sur le moteur de copie (#1291) ; RAM du cache rendue sous pression hôte (#1275) ; DeepSeek : KV compressé partagé (#1264) ; `--help` : seul le défaut de `--cache-disk-staging-bytes` change (non posé) ; 27B, Flash-Next et DeepSeek remesurés sur silentchuck, 16/16, pas de boucle ; 27B : prefill à 52k 494,1 t/s (492,5), décode en code 69,1 à 70,6 (68,9 à 70,2), mémoire 59 977 Mio (67 925), cache disque froid (3 ratés, reprise 93,5 %), agentique 47,3 t/s (43,6), acceptance 70,2 % (71,0), 111,0 s (111,7) ; Flash-Next : prefill à 52k 1 810 t/s (1 718), court 1 592 à 1 615 (1 575 à 1 595), décode en code 95,9 à 98,4 (96,4 à 97,7), mémoire 108 526 Mio (111 116), cache disque froid (3 ratés, reprise 93,5 %), agentique 70,5 t/s (63,7), acceptance 91,4 % (92,0), 74,1 s (76,1) ; DeepSeek : prefill à 42k 461,6 t/s (460,5), décode en code 45,0 à 47,6 (46,4 à 47,3), mémoire 117 478 Mio (113 587), chargement 159 s (127), cache chaud, reprise 96,1 % (96,2), agentique 39,5 t/s (39,1), acceptance 86,7 % (88,1), 163,7 s (163,8) ; aucun réglage changé |
| v0.37.0 (`684b716`) | 25/11/2026 | montée le 26/11 | Inkling 2 Mini (#1340), **ajouté** : `inkling-2-mini`, groupe « gros », DSpark et mmproj, `--think off`, non mesuré ; serveur HTTP en Rust (#1366, cassant, contrats gardés) ; grammaire d'outils bornée sur les schémas récursifs (#1388, #1387) ; tête MTP de Flash-Next arrondie pareil seule et en lot (#1397) ; `--help` identique, poids épinglés de nos modèles inchangés ; 27B et Flash-Next remesurés sur silentchuck, 16/16, pas de boucle ; 27B : prefill à 52k 494,5 t/s (494,1), décode en code 69,0 à 70,5 (69,1 à 70,6), mémoire 59 762 Mio (59 977), cache disque chaud (4 reprises disque, reprise 98,6 %), agentique 48,0 t/s (47,3), acceptance 71,0 % (70,2), 109,9 s (111,0) ; Flash-Next : prefill à 52k 1 810 t/s (1 810), court 1 608 à 1 626 (1 592 à 1 615), décode en code 94,6 à 98,9 (95,9 à 98,4), mémoire 108 897 Mio (108 526), cache disque froid (3 ratés, reprise 93,1 %), agentique 64,4 t/s (70,5, dans la variance d'une série), acceptance 91,7 % (91,4), 75,9 s (74,1) ; aucun réglage changé |
| v0.38.1 (`512920a`) | 30/11/2026 | montée (0.38.0 comprise) | Flash-Next : décode d'une requête seule accéléré (#1459 : lancements fusionnés, rollback GDN différé, seuil de confiance MTP 0,75 au lieu de 0,85 seul en décode), poids de décode préchargés dans le MALL (#1433, #1453) ; Inkling : prefill en passes de 4 096 (#1415), DSpark accéléré (#1500), tours rejoués avec les tokens échantillonnés (#1427), appels d'outils (#1451, #1528) ; une douzaine de correctifs du cache disque (#1444 à #1490), refus de capture journalisés (`event=capture_refused`, compté par `journal.py` depuis `d8978a2`, aucun dans nos séries) ; ruptures sans effet ici (alias `GUFO_HOST`/`GUFO_PORT` retirés : notre `GUFO_PORT` ne sert qu'au port hôte du compose ; kernels DeepSeek inutilisés, #1406) ; `--help` de `serve llm` identique ; 27B, Flash-Next et Inkling remesurés sur silentchuck, une série, 16/16, pas de boucle, sanity OK ; 27B : prefill à 52k 530,2 t/s (494,6), à 6,5k 596 à 597 (555 à 556), court 548 à 559 (511 à 525), soit +7 %, non annoncé, décode en code 69,3 à 70,7 (69,1 à 70,5), mémoire 59 437 Mio (59 762), chargement 28,6 s (39,7), cache disque chaud (4 reprises disque, reprise 98,9 %), agentique 46,7 t/s (48,0), acceptance 70,5 % (71,0), 103,3 s (109,9) ; Flash-Next : prefill à 52k 1 816 t/s (1 810), court 1 628 à 1 643 (1 612 à 1 635), décode en code 101,6 à 104,1 (94,7 à 99,0), en prose 97 à 101 (92 à 96), mémoire 110 755 Mio (108 897), chargement 103,4 s (108,4), cache disque froid (3 ratés `no_compatible_boundary`, reprise 93,2 %), agentique 76,9 t/s (64,4), acceptance 91,7 % (91,7), 61,7 s (75,9) ; Inkling, contre la série `--reasoning-budget 512` du 26/11 (contexte 262144 alors, 524288 depuis) : prefill à 52k 2 054 t/s (1 886), court 2 074 à 2 187 (2 042 à 2 142), décode en code 109 à 118 (106 à 132), en contexte long 60,0 (53,0), mémoire 48 883 Mio (48 943), chargement 19,5 s (21,4), cache disque froid (3 ratés, reprise 93,0 %, format d'instantané changé), agentique 78,5 t/s (74,3), acceptance 81,2 % (79,7), 113,0 s (93,4) pour 7 881 tokens générés (6 139) ; aucun réglage changé |
| v0.39.0 (`ca42c17`) | 02/12/2026 | montée le 02/12 | Inkling 2 Mini : drafter DFlash2 d'incoai (#1527, Q4_K_M converti et publié par gufo, 300 Mo), **adopté** à la place de DSpark (choix de l'utilisateur ; DSpark retiré de gufo juste après, f7bd605), annoncé +19 % pour un utilisateur ; correctifs du cache disque (#1549, #1551, #1472) et du serveur (#1486 priorité du décode après une capture différée, #1465) ; ruptures sans effet ici (CLI et client HTTP passés en Rust, libcurl retiré) ; `--help` de `serve llm` identique ; Inkling seul remesuré sur silentchuck (27B et Flash-Next sans changement annoncé), une série, 16/16, pas de boucle, sanity OK, aucun `event=capture_refused`, valeurs moteur : prefill à 39k 2 068 t/s (2 054), à 4,9k 2 238 à 2 244 (2 187 à 2 214), court 2 098 à 2 204 (2 074 à 2 187), décode en prose 80,6 à 83,6 (71,6 à 73,0), soit +14 %, en code 105,8 à 131,2 (109,3 à 118,1), en contexte long 55,7 (60,0), soit -7 %, mémoire 49 490 Mio (48 883), chargement 26,3 s (19,5), cache disque froid (3 ratés `no_compatible_boundary`, reprise 93,1 %), agentique 87,1 t/s (78,5), soit +11 %, acceptance 76,4 % (81,2), 91,8 s (113,0) pour 6 982 tokens générés (7 881) ; seul réglage changé : le drafter d'Inkling |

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

**Bascule** (`runtime/gufo/bench/table-ngram.sh`, commentaires de `poser` et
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
- Divergence contre la table BF16 (`bench/divergence.py`, 40 prompts de
  `prompts/divergence.txt` en glouton, 256 tokens, 20 meilleurs logprobs) :

  | table | prompts identiques | préfixe identique moyen | KL moyenne (nats/token) | KL p99 | écart top-1/top-2 aux divergences |
  |---|---|---|---|---|---|
  | BF16, seconde collecte | 40/40 | 238,3 (toute la réponse) | 0 | 0 | |
  | Q8_0 | 7/40 | 97 tokens | 0,00083 | 0,0119 | 0,148 |
  | IQ4_NL (livrée) | 6/40 | 92,9 tokens | 0,00096 | 0,0139 | 0,145 |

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

- `./setup-llm.sh --runtime gufo [flashnext|27b|deepseek|inkling]` (bascule
  mémorisée ; `LLM_RUNTIME=gufo ./setup-llm.sh --start [modèle]` pour un essai
  sans rien mémoriser ; `--gufo [modèle]` jusqu'au 09/10/2026) : gufo, toujours derrière
  llama-swap (section « Routeur » ci-dessus), à la place du service sur
  `:8009`, l'argument choisissant le modèle préchargé (compose
  `runtime/gufo/docker-compose.yml`, `.env` généré dans
  `GUFO_DATA`, 2 sessions par défaut, `GUFO_SESSIONS=N` pour changer
  (Flash-Next : 3, `GUFO_SESSIONS_FLASHNEXT=N`), nom
  exposé `qwen3.8-27b`, `qwen3.8-flash-next`, `deepseek-v4-flash` ou
  `inkling-2-mini`, cache disque 16 Gio par
  modèle dans son dossier, utilisateur de l'hôte). `--runtime llama-cpp-rocm-strix` pour revenir
  au service (`--gufo-off`), `--restart [modèle]` pour changer de modèle
  préchargé ou le garder, `--requetes` pour suivre les requêtes
  (`--gufo-logs`), `--routeur-build` pour construire l'image du routeur sans
  rien lancer. Le dernier lancé repart seul au
  démarrage de la machine ; démarrer un runtime arrête l'autre (plus de refus).
- `LLM_RUNTIME=gufo ./setup-llm.sh --setup image|27b|flashnext|deepseek|inkling|tts|asr|qwen-image|qwen-image-heretic|qwen-image-turbo|qwen-image-turbo-heretic|all`
  (`--gufo-download` jusqu'au 09/10/2026 ; `runtime/gufo/download.sh`) : le
  27B et son drafter, la tête MTP et le mmproj de Flash-Next, partagés avec
  le service, aux mêmes chemins du parc et sans révision épinglée ; et image et GGUF de référence aux révisions
  épinglées par gufo (Flash-Next UD-Q4_K_XL unsloth `d962011` depuis la
  0.31.0, `38bb39e` avant, 104 Go ;
  DeepSeek IQ2XXS antirez `1cd7b56`, 87 Go, et DSpark `e7f0403`, 6 Go ;
  le drafter DFlash 2 Q4_K_M `2d9571f`, 1,1 Go, téléchargé pour la
  comparaison au Q8_0, mesuré identique et supprimé le 25/09/2026, puis
  servi depuis le 24/10/2026 avec le mmproj BF16 du 27B `4ca7207`, 0,9 Go,
  tous deux dans `~/models/gufo/qwen3.8-27b`). Présents
  sur bigchuck (191 Go dans `~/models/gufo`, `GUFO_DATA/models` avant le
  09/10/2026). Depuis le 17/11/2026, tout ce que gufo propose passe par
  `gufo model install`, dans `~/models/gufo/models/<id>` (révisions de
  l'extension de l'image épinglée, fichiers présents repris par liens en
  dur ; journal, « Téléchargements par gufo model install »).
- `runtime/gufo/bench/run.sh gufo|llama <cas>...` : banc HTTP
  (`bench/mesure.py`). Cas gufo : `27b`, `flashnext`, `deepseek`, `inkling` ; cas service : `27b`, `flashnext`, `flashnext-large-ub`,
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
Dernière confrontation à la documentation amont : 02/12/2026, v0.39.0 (diff
de documentation depuis la v0.38.1 et `--help` des deux images comparés sur
silentchuck) : `serve llm` identique ; Inkling : drafter DFlash2 installé par
défaut (`--dflash-model`, `--speculative dflash2`), DSpark sur
`--component dspark` ; le 30/11/2026, v0.38.1 (diff
de documentation depuis la v0.37.0 et `--help` des deux images comparés sur
silentchuck) : `serve llm` identique, rien pour nos options ; cache : lignes
`event=disk_cache` retirées de la doc, `event=capture_refused` ajoutée ;
le 26/11/2026, v0.37.0 (diff
de documentation depuis la v0.36.0 et `--help` des deux images comparés sur
silentchuck) : `serve llm` identique, rien pour nos options ; Inkling 2 Mini
ajouté (`--speculative dspark`, contexte natif 1 048 576 ramené à 262144) ;
le 23/11/2026, v0.36.0 (diff
de documentation depuis la v0.35.0 et `--help` des deux images comparés sur
silentchuck) : dans `serve llm`, seul le défaut de `--cache-disk-staging-bytes`
change (tampon interne de 1 à 8 Mio, option non posée) ; `--sessions` partage
la mémoire quand plus de sessions sont demandées qu'elle n'en tient (#1258,
27B et Flash-Next, sans effet à 2) ; `--max-connections` ne compte plus les
connexions inactives gardées ouvertes (#1332, défaut gardé) ; le 17/11/2026,
v0.35.0 (diff
de documentation depuis la v0.34.0 et `--help` des deux images comparés sur
silentchuck) : dans `serve llm`, seule la description de `--max-pending`
change (`0` = 429 immédiat, #1207, non posé), aucun défaut changé ; le
cache disque change de politique (#1183, voir `--cache-disk`) sans option
nouvelle ; le 12/11/2026, v0.34.0 (diff
de documentation depuis la v0.33.0, enfin sur les chemins de #1090, et
`--help` des deux images comparés sur silentchuck) : dans `serve llm`, seules
`--draft-tokens`, `--min-draft-tokens` et `--draft-policy` changent,
dépréciées et ignorées (#1124, non utilisées ici), `serve image` gagne
`--lora` et `--lora-default` (#861), aucun défaut changé ; le 09/11/2026, v0.33.0 (diff
de documentation depuis la v0.32.0 et `--help` des deux images comparés sur
silentchuck) : `serve llm` identique, `serve image` ne change que de libellé
(#1050, aucune option pour Qwen-Image), aucun défaut changé ; le 08/11/2026, v0.32.0 (diff
de documentation depuis la v0.31.0, refondue par #1090, et `--help` des deux
images comparés sur silentchuck) : seule la description de `--prefill-chunk`
change (déprécié et ignoré, #1095, non utilisé ici), toutes nos options sont
encore documentées ; le 06/11/2026, v0.31.0 (diff
de documentation depuis la v0.29.0 et `--help` des deux images comparés sur
silentchuck) : aucune option ajoutée ni retirée, les défauts d'échantillonnage
décrits comme « model preset, otherwise … » (#1009, déjà notre usage) ; le
sens de deux options change pour DeepSeek comme pour le 27B en 0.20.0
(#1003 : `--cache-disk` possédé par un seul serveur, `--cache-disk-staging-bytes`
ignoré, désormais pour tout serveur), d'où le dossier
`GUFO_CACHE/deepseek-v4-flash` et le staging retiré de sa ligne ; poids de
Flash-Next en révision Unsloth Dynamic 3.1 `d96201194f10` (#1031) ; le
04/11/2026, v0.29.0 (diff
de documentation depuis la v0.28.1 et `--help` des deux images comparés sur
silentchuck) : `--api-key` retiré (inutilisé), `--enable-yarn` reformulé
(inutilisé), aucun défaut changé ; `SERVER.md` conseille `checkEndpoint:
/ready`, `/health` reste valable ici (503 pendant le chargement depuis la
v0.17.0) ; le 01/11/2026, v0.28.1 (diff
de documentation depuis la v0.27.0 et `--help` des deux images comparés sur
silentchuck) : `--help` identique, aucun défaut changé, nouveautés de
`SERVER.md` sans usage ici (embeddings, décompte de tokens en entrée) ; le 29/10/2026, v0.27.0 (diff
de documentation depuis la v0.26.0 et `--help` des deux images comparés sur
silentchuck) : `--help` identique, aucun défaut changé, `cache_persist` et
logprobs sont des champs de requête sans usage ici ; le 28/10/2026, v0.26.0 (diff
de documentation depuis la v0.24.0 et `--help` des deux images comparés sur
silentchuck) : une ligne change, `--cache-ram-bytes` accepte `off` (#783,
sans usage ici), aucun défaut changé ; `detail: low` borne désormais les
images Qwen à 512 x 512 (#774), les autres valeurs restent `auto` ; en
v0.23.0 (24/10/2026) : `--help` identique, aucun changement de sens pour `serve
llm` (seul ajout, la sous-commande `serve embedding`, hors parc) ; en
v0.22.0 (23/10/2026) : `--help` identique, un seul changement de sens, `detail`
des images accepté en `low`, `high` et `original`, tous traités comme
`auto` (#722) ; GGUF servis vérifiés contre les identités publiées par
gufo (`artifacts/model-identities.json`, sha256 du 27B UD-Q4_K_XL
republié le 19/08/2026 conforme sur silentchuck) : seul écart, le drafter
DFlash2 en Q8_0 au lieu du Q4_K_M conseillé, déjà connu ; en v0.21.0
(22/10/2026) : une option ajoutée, `--enable-yarn` (#350, YaRN statique de
Flash-Next, exigée au-delà de 262144 et refusée en deçà, donc sans objet
pour notre `--context 262144`), aucun défaut changé ; en v0.20.0
(21/10/2026) : `--help` identique, mais le sens de deux options change
pour le 27B comme pour Flash-Next en 0.14.0 (#540 : `--cache-disk` possédé
par un seul serveur, qui y supprime les fichiers de l'ancien format ;
`--cache-disk-staging-bytes` ignoré), d'où le dossier
`GUFO_CACHE/qwen3.8-27b` et le staging retiré de sa ligne ; en v0.19.0
(20/10/2026) : `--help` identique, un seul changement de sens, `/props`
qui décrit le serveur au format de llama-server au lieu d'un
emplacement vide (#669) ; en v0.18.0 (19/10/2026) : une option ajoutée, `--reasoning-budget` (#524, défaut -1
illimité, non posée : le raisonnement se règle par le client), aucune
retirée, aucun défaut changé ; un changement de sens, les schémas d'outils
sans `strict` conservés tels quels sur Responses (#643) ; en v0.17.1
(18/10/2026), `--help` identique, aucun changement de sens (deux métriques
de prompt lookup ajoutées à `/metrics`) ; en v0.17.0 (17/10/2026), un seul changement de sens, le sidecar
vision (`--mmproj` de Flash-Next) préparé au chargement et gardé résident
même sans image (#616) ; en v0.14.0 (13/10/2026),
aucune option ajoutée ni retirée, mais le sens de trois options change pour
Flash-Next (#573 : `--cache-disk` possédé par un seul serveur, qui y supprime
les fichiers de l'ancien format ; `--cache-disk-staging-bytes` ignoré ;
`--cache-ram-bytes` engagé par pas d'environ 1 Gio), d'où le dossier
`GUFO_CACHE/flash-next` et le staging retiré de sa ligne ; en v0.13.0, une
option ajoutée, `--stall-timeout-ms` (#541 : sortie en `device_lost`
quand la génération ne progresse plus pendant ce délai, 0 par défaut donc
désactivée, minimum 60000 ; non posée), aucune retirée, aucun défaut changé ;
`--help` de la 0.12.0 identique à celui de la 0.11.0 et de la 0.10.0, lui-même identique
à celui de la 0.9.1 (la refonte du cache n'apporte aucune option) ; en v0.9.1, un
défaut changé, celui de `--cache-disk-staging-bytes` (plus petit du huitième
de la RAM disponible et du budget disque, sans plafond de 1 Gio ; nos 8 Gio
gardés), aucune option ajoutée ni retirée ; en v0.9.0, une
option ajoutée, `--trace` (non posée : le fichier garde les conversations
entières), un défaut changé, `--max-pending-per-client` (valeur de
`--max-pending`, 16, au lieu de 4 ; non posée), premiers écarts depuis la
0.5.0 ;
`--cache-ram-bytes` explicite peut dépasser le budget automatique (non posée) ;
`--cache-disk` n'est plus le seul chemin de reprise d'un préfixe commun
(#386), gardé après la remesure. Les
confrontations datées (26/09, v0.1.1, v0.2.0, v0.4.0, v0.5.0, v0.7.0, v0.7.1, v0.8.0, v0.8.1, v0.9.0, v0.9.1, v0.10.0, v0.11.0, v0.12.0, v0.13.0, v0.14.0, v0.15.0, v0.17.0, v0.17.1) sont dans le
journal, à l'entrée de chaque version ; chaque montée de version y ajoute la
sienne et met cette ligne à jour.

| Paramètre | `runtime/gufo/gufo-llama-swap.yaml` | Défaut de gufo | Exemples gufo (guides des modèles) | Origine |
|---|---|---|---|---|
| `--context` | 262144 (Inkling : 524288) | contexte natif depuis d5fd781 (4096 avant) | 32768 | nous : contexte natif, celui du service ; redondant depuis d5fd781 (chargement : `context_tokens=262144`), gardé explicite parce que `capabilities.context` doit lui rester égal. Posé par modèle depuis le 26/11/2026 : Inkling à 524288 (natif 1 048 576, 32 KiB par token réservés au fil de la conversation), choix de l'utilisateur |
| `--sessions` | 2 (Flash-Next : 3) | 1 | 2 | gufo (guides du 27B et de Flash-Next) et notre mesure (7 Gio, plus d'éviction par les requêtes annexes) ; 3 depuis le 25/11/2026 pour les sous-agents d'omp en parallèle (+0,7 Gio de mémoire GPU au chargement de Flash-Next, décode presque intact à deux requêtes simultanées). Posé par modèle depuis le 26/11/2026 : 3 pour Flash-Next seul (`GUFO_SESSIONS_FLASHNEXT`), le modèle d'omp et de ses sous-agents ; 2 pour le 27B, DeepSeek et Inkling (`GUFO_SESSIONS`), choix de l'utilisateur. Inkling à 3 requêtes simultanées et long contexte décodait à peine plus qu'une session (15 t/s par requête, ~33 au total) |
| `--max-tokens` | non posé (-1, jusqu'à EOS) | -1 depuis #276 (128 avant) | non indiqué | gufo, comme le service (llama.cpp à -1, aucun `n-predict` dans le ini) ; 32768 explicite jusqu'au 26/09/2026, quand le défaut de 128 coupait un client sans `max_tokens` |
| échantillonnage | non posé (profil de gufo) ; temp 0,7, top-k 20, top-p 0,8, min-p 0, presence 1,5 explicites pour Qwen, temp 1,0, top-k 40, top-p 0,95 pour DeepSeek jusqu'au 29/09/2026 | profil officiel du modèle depuis v0.2.0 (#282) : Qwen sans raisonnement 0,7 / 0,8 / 20 / 1,5, avec 1,0 / 0,95 / 20 / 0 ; DeepSeek 1,0 / 0,95 / top-k 0 ; glouton avant | aucun | gufo, depuis v0.2.0 : Qwen officiel, profil instruct, celui des sections nothink du service et de nos anciennes valeurs ; surchargeable par requête |
| `--think` | off | raisonnement : Qwen effort xhigh, DeepSeek effort high depuis v0.2.0 (sans raisonnement avant) | non indiqué | nous : équivalent des sections nothink pour Qwen, mesuré le 02/10/2026 sur Flash-Next (0.2.0, boucle agentique pi, 3 passes) : `--think on --reasoning-effort xhigh` donne 16/16 aussi, mais 71,4 s par passe contre 30,9 s (x2,3, somme des médianes par scénario), 2,4 fois plus de tokens générés, décode 44,5 contre 50,4 t/s, acceptance MTP 76,2 contre 84,6 %, cache inchangé (93 %) ; à activer par requête côté client si besoin ; pour DeepSeek, raisonnement sans budget mesuré à +43 % de temps en agentique le 29/09/2026 (non posé entre la montée en 0.2.0 et cette mesure) |
| `--cache-disk` | activé, 16 Gio | désactivé (8 Gio si activé depuis #279) | non utilisé | nous : seul chemin de reprise d'un préfixe commun entre conversations jusqu'à la 0.5.0 (mesuré) ; depuis la 0.7.0 la RAM l'apprend aussi (#386, mesuré le 04/10/2026 : reprise sans disque de 90 à 91,8 %, contre 93,6 % avec), gardé parce que le disque rapporte encore 1,4 à 1,8 point et 4 s de prefill sur le 27B, et que le cache RAM est perdu à chaque redémarrage et à chaque bascule de modèle par llama-swap ; 16 Gio car partagé entre les modèles et un point de reprise Flash-Next de session réelle pèse 1,5 Go (8 Gio en garde environ 5), et `docs/SERVER.md` demande plus que les défauts pour le 27B à contexte long. Passé au défaut de 8 Gio le matin du 26/09/2026, remis à 16 Gio le jour même ; depuis la 0.14.0 (13/10/2026) Flash-Next a son dossier, `GUFO_CACHE/flash-next`, 16 Gio aussi : il possède son dossier et y supprime les fichiers de l'ancien format, ceux des autres modèles compris (#573) ; depuis la 0.20.0 (21/10/2026) le 27B aussi, `GUFO_CACHE/qwen3.8-27b` (#540, mêmes règles) ; depuis la 0.30.0 (06/11/2026) DeepSeek aussi, `GUFO_CACHE/deepseek-v4-flash` (#1003, mêmes règles, désormais celles de tout serveur) ; depuis la 0.35.0 (17/11/2026, #1183) la fin de chaque réponse est écrite sur disque (52 écritures pour une série agentique du 27B, 0 avant ; la règle des 2048 tokens ne vaut plus que pour les points du prompt), l'éviction suit la lignée des conversations au lieu d'un LRU global, et un historique d'accès (`v2/uses`, compté dans les 16 Gio) survit au redémarrage propre |
| `--cache-disk-staging-bytes` | non posé depuis le 06/11/2026 (8 Gio avant) | automatique : depuis v0.9.1 (#473) le plus petit de 1/8 de la RAM disponible et du budget disque ; de #279 à la 0.9.0, au plus 1 Gio en plus (512 Mio fixes avant) | non utilisé | nous : au défaut d'avant #473, les points de reprise du 27B étaient refusés dès ~8k tokens (4,5k avant #279), et le 26/09/2026 ceux de nos sessions Flash-Next (1,39 à 1,50 Go) l'ont été (`reason=staging_capacity`, journalisé depuis #279) ; depuis #473 le défaut suffit au 27B (10,6 Gio résolus le 08/10/2026, aucun refus) mais tomberait vers 2 Gio pour Flash-Next (estimation), où le huitième de la RAM borne ; non préalloué. Valeur que `docs/SERVER.md` recommande désormais pour Flash-Next à contexte plein ; depuis la 0.14.0 (13/10/2026) retiré de la ligne de Flash-Next, qui l'ignore (tampon interne de 1 Mio, #573) et dont `docs/SERVER.md` ne le recommande plus ; depuis la 0.20.0 (21/10/2026) retiré aussi de la ligne du 27B, qui l'ignore de même (#540) ; gardé sur DeepSeek seul jusqu'à la 0.29.0 ; retiré de sa ligne avec la 0.30.0 (06/11/2026), qui le fait passer au cache par composants (#1003) : `docs/SERVER.md` dit désormais que le serveur ignore l'option, quel que soit le modèle |
| spéculatif (adaptatif, 7 tokens max), `--prefill-chunk` 512 | inchangés | défauts gufo | défauts gufo | gufo |
| `--max-pending-per-client` | non posé (16 depuis la 0.9.0, 4 avant) | valeur de `--max-pending` (16) depuis v0.9.0 (#467), 4 avant | non indiqué | gufo ; derrière llama-swap, toutes les requêtes viennent de 127.0.0.1 : jusqu'à la 0.8.1, 4 en file au plus pour tous les clients réunis (aucun rejet vu), 16 depuis |
| fichiers | Flash-Next UD-Q4_K_XL, MTP shared Q8_0, DFlash 2 Q4_K_M, mmproj BF16 du 27B et de Flash-Next | | UD-Q4_K_XL, MTP shared Q8_0, DFlash 2 Q4_K_M, mmproj BF16 | gufo ; drafter du 27B pris dans le parc (Q8_0, mesuré identique au Q4_K_M) jusqu'au 24/10/2026, 27B sans vision avant cette date |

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
3. **Contournements encore utiles ?** (lecture) : (staging 8 Gio de DeepSeek, #259 et #279,
   retiré le 06/11/2026 avec la 0.30.0)
   `ttl: 60` sur la transcription (#272, pour Qwen-Image au défaut du
   runtime depuis v0.2.0 ; retiré des voix le 25/10/2026), `capabilities.context` de llama-swap,
   GGUF refusés (Flash-Next Signal en `IQ4_NL`, DeepSeek UD-IQ3_XXS).
4. **Questions à l'utilisateur**, avant tout changement : monter de version
   ou non ; quels modèles remesurer (DeepSeek n'est plus remesuré depuis le
   28/09/2026 sauf demande) ; chaque réglage ou contournement que les étapes
   2 et 3 proposent de changer ; la machine est-elle libre (les bancs
   coupent le service et gufo d'usage réel).
5. **Appliquer ce qui a été accepté** : la ligne de `runtime/gufo/IMAGE`
   (seul endroit depuis le 06/10/2026 : `runtime/gufo/runtime.sh`, `download.sh`,
   `bench/remesure.sh` et `runtime/gufo/tools/gufo-amont.sh` la lisent,
   `Dockerfile.routeur` la reçoit du `.env`), réglages dans
   `runtime/gufo/gufo-llama-swap.yaml` avec leur commentaire d'origine ;
   `./tests/sh-unit.sh`, `bash -n`, commit qui dit pourquoi, push ; sur
   silentchuck `git pull --ff-only` (dépôt dans `~/llm/llmsetup`) puis `LLM_RUNTIME=gufo ./setup-llm.sh --setup image`.
6. **Remesurer**, un GPU donc en séquence, sur les modèles retenus, en une
   commande : `nohup runtime/gufo/bench/remesure.sh 27b flashnext >
   ~/llm/gufo-test/remesure.log 2>&1 &` (`SANS_CACHE=1` pour ajouter la
   boucle sans cache disque ; boucles agentiques toujours en debug, gufo
   `-v` et sessions pi gardées, par défaut depuis le 02/10/2026 pour ne pas
   rejouer une série afin d'avoir le transcript d'un incident), qui enchaîne :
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
