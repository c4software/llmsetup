# Journal de gufo

Journal daté de [gufo](https://github.com/gufo-org/gufo), moteur d'inférence
spécialisé Strix Halo servi à la place du service llama.cpp sur demande
(`./setup-llm.sh --gufo` jusqu'au 09/10/2026, runtime `gufo` du dépôt
depuis) : évaluation, releases amont, tickets, mesures. Les entrées
antérieures au découpage citent les chemins et les commandes de leur époque
(`runtime-gufo/`, `lib/gufo.sh`, `--gufo`, `--gufo-off`, `--gufo-download`,
`tools/gufo-amont.sh`) : elles ne sont pas réécrites, la correspondance est
dans l'entrée « Découpage en runtimes ».
Pendant de [`docs/HISTORIQUE.md`](HISTORIQUE.md), qui garde le journal du
service llama.cpp. L'état courant, les réglages, le tableau des tickets
ouverts et la checklist de montée de version sont dans
[`docs/GUFO.md`](GUFO.md) : les renvois vers « Verdict », « À surveiller »,
« Paramètres de gufo et leur origine », « Checklist de montée de version » et
« Reprendre les mesures » visent ce document.

Entrées de la plus récente à la plus ancienne, décision ou résultat en tête.
Essais de qualité un par un : [`HISTORIQUE-MESURES-GUFO.md`](HISTORIQUE-MESURES-GUFO.md).
Les deux tableaux de remesure, qui couvrent plusieurs entrées, sont à la fin
(« Mesures d'une version à l'autre »). Tickets et commentaires sont publiés
sous le compte c4software.

## Un site complet écrit sous omp : Flash-Next `xhigh` et NemoChonk `high` devant (02/01/2027)

Même projet pour tous : générateur Python, page, trois flux, tests et workflow. omp
19.9.1, gufo 0.46.0, poids Q4, un modèle à la fois, **un seul essai par ligne** :

| Modèle | Niveau | Durée | Tokens, dont réflexion | Défauts principaux |
|---|---|---|---|---|
| Flash-Next | `xhigh` | 48 min 30 | 175 178, dont 88 190 | panne totale non signalée |
| Flash-Next | `off` | 31 min 32 | 103 272, dont 0 | flux des PR fusionnées vide, historique écrasé si l'état est corrompu |
| NemoChonk | `high` | 52 min 13 | 258 941, dont 215 246 | textes répétitifs |
| NemoChonk | `off` | 16 min 06 | 84 514, dont 49 298 | critère de veille cassé, visible sur la page |
| Qwen4 Q4 + omp-v3 | `high` (défaut) | 14 min 08 | 62 921, dont 15 536 | issues jamais cherchées, historique écrasé si l'état est corrompu |
| Qwen4 Q4 + omp-v3 | `low` | 10 min 17 | 46 757, dont 12 366 | un changement d'état manqué, flux limité à 100 entrées |

- **Les tests écrits par le modèle ne prouvent rien** : 77 tests réussis pour Flash-Next
  `off`, 7 pour NemoChonk `high`, qui a pourtant moins de défauts. Seul un banc commun
  (panne, état corrompu, changements simulés, textes piégés) les a départagés.
- **Limites** : NemoChonk travaillait sans réseau, sur des échantillons locaux ;
  Flash-Next avait une consigne en français à 11 critères, les autres 9 critères et une
  page en anglais. `off` n'arrête pas la réflexion de NemoChonk. L'écart entre `low` et
  `high` pour Qwen4 peut venir du hasard.

## Qwen4 deux à trois fois plus lent sous pi 1.12 : pi nomme le modèle (01/01/2027)

Depuis sa version 1.9.1, pi ajoute à la consigne système une section `model` : « You are
powered by the model qwen4-35b-a3b (provider: local). » Cette seule phrase fait
réfléchir Qwen4 à chaque tour. Qwen4 Q4 sans LoRA, cinq corrections, 2 sessions,
gufo 0.46.0 sauf la première ligne (0.42.0) :

| pi | Modèle nommé | Profil | Niveau | Passages | Temps par passage | Tokens, dont réflexion |
|---|---|---|---|---|---|---|
| 0.87 | non | d'origine | `medium` | 3 | 282 / 333 / 388 s | 26 554, dont 12 758 |
| 0.87 | non | d'origine | `medium` | 1 | 414 s | 45 137, dont 24 356 |
| 0.87 | non | d'origine | `high` | 1 | 339 s | 29 420, dont 16 249 |
| 1.12.0, section retirée | **non** | réel | `high` | 1 | **310 s** | 25 836, dont 14 333 |
| 1.12.0 | oui | d'origine | `high` | 3 | 736 / 777 / 976 s | 88 836, dont 67 698 |
| 1.12.0 | oui | réel | `high` | 4 | 798 / 916 / 941 / 1 007 s | 97 852, dont 75 550 |

- **Cause établie** : même pi, même profil, même niveau, la section en moins suffit à
  revenir aux temps de pi 0.87. Ni le profil ni le niveau n'expliquent l'écart.
- **Mécanisme** : Qwen4 saute la réflexion sur 41 % de ses tours sans son nom (31 sur 75
  et 28 sur 70), jamais avec (0 sur 85).
- **Voulu par pi** ([pi#12969](https://github.com/earendil-works/pi/pull/12969)) : les
  auteurs mesurent 48 % d'appels sans réflexion contre 10 % avec le nom, et un faux nom
  n'y change rien. Réussite de Qwen4 42,9 contre 54,5 % sur une partie de Polyglot, écart
  non significatif de leur propre aveu. Trois utilisateurs y demandent un réglage ; il n'y
  en a pas, une extension peut retirer la section des requêtes.
- **Rien de changé chez nous** : les cinq corrections réussissent dans les deux cas, mais
  elles sont faciles, et les revues sans le nom n'ont pas été mesurées à conditions
  égales. Flash-Next n'est pas touché (454 à 610 s sous 0.87 en gufo 0.42.0, 412 à
  462 s sous 1.12.0).
- **Erreur corrigée** : les campagnes du 29 et du 31/12/2026 (avant 20 h) étaient notées
  pi 1.11.0 ou 1.12.0 ; leurs conversations montrent pi 0.87, celui de `bench-agentic`.
- Le profil d'origine plafonne la sortie à 8 192 tokens : une réponse coupée, 14
  corrections réussies sur 15.

Résultats dans `GUFO_DATA/resultats/qualite/` : `2027-01-01-182848`, `-194357`, `-200317`,
`-201151`.

## LoRA omp-v3 sur le Q8 de Qwen4 : pas retenue (01/01/2027)

18 essais sous pi 1.12.0 en `high`, gufo 0.46.0, 2 sessions. Contre le Q4 avec la même
LoRA : corrections 15/15 des deux côtés, 689 contre 522 s par passage, revues 5, 5 et 2 sur
6 contre 4, 4 et 3, l'une en 1 146 s. Plus lent sans gain de qualité :
`code-qwen4-35b-a3b-lora-high` reste en Q4. Détail dans
[`HISTORIQUE-LORA-GUFO.md`](HISTORIQUE-LORA-GUFO.md).

## LoRA pi-adapted pour NemoChonk, servie à part (01/01/2027)

`nemochonk-nano-95b-a7b-lora` : mêmes poids et réglages que `nemochonk-nano-95b-a7b`, plus
pi-adapted. Décision de l'utilisateur, pour l'excès d'appels d'outils en revue. Trois revues
sous pi 1.11.0 en `high` : 93 appels en moyenne contre 106 sans LoRA, 549 contre 703 s,
défauts trouvés 4, 5 et 6 sur 6 contre 6, 5 et 5. L'excès baisse sans disparaître. Avec le
réseau interdit dans la consigne : 99, 50 et 43 appels, défauts 5, 4 et 6 sur 6. Détail
dans [`HISTORIQUE-LORA-GUFO.md`](HISTORIQUE-LORA-GUFO.md).

## LoRA pour le 27B sous pi (01/01/2027) : think-pi-adapted servie, pi-adapted écartée

Deux LoRA de harness-hub (319 Mo chacune), mêmes tâches que les entrées suivantes, pi
1.12.0, gufo 0.46.0, 2 sessions. think-pi-adapted est essayée en version courte
(deux tâches de correction et la revue, deux passages) :

| 27B sous pi | Seul, `medium` | + think-pi-adapted, `medium` | + pi-adapted, sans réflexion |
|---|---|---|---|
| `restart` et `degenerescence`, passages 1 et 2 | 4/4, 1 128 s | 4/4, 919 s (-19 %) | 4/4, 544 s (-52 %) |
| Tokens de ces quatre essais | 29 158 | 24 503 (-16 %) | 13 760 (-53 %) |
| Revues terminées | 0/3, arrêtées à 20 min | 2/2, en 686 et 608 s | 2/3, une boucle (31 fois le même appel) |
| Défauts de la grille sur 6 | 2 (seule revue écrite) | 3 / 3 | 4 / 2 |
| Autres défauts réels | 6 | 2 / 0 | 0 / 3 |
| Affirmations fausses | 1 | 2 / 1 | 1 / 2 |

- **think-pi-adapted servie** sous `qwen3.8-27b-lora` (nom court `27blora`), à la
  demande de l'utilisateur, à côté de `qwen3.8-27b` inchangé. Le gain en correction
  est juste sous le seuil de 20 % fixé avant l'essai ; l'intérêt est surtout
  que les revues se terminent.
- **pi-adapted écartée** : la plus rapide (15/15 corrections), mais faite pour
  tourner sans réflexion, et la boucle du 27B y revient en revue.

Limites : quatre corrections et deux revues seulement pour la LoRA retenue, un seul
commit relu, notes à l'aveugle par un agent Claude. Résultats dans
`GUFO_DATA/resultats/qualite/2027-01-01-{140959,150918,155921,172802,174936}/`.

## Qwen4 sous pi (01/01/2027) : omp-v3 utile aussi, pi-adapted écartée

Suite de l'entrée « LoRA pour agents de code », mêmes tâches, pi 1.12.0, gufo
0.46.0, effort `high`, 2 sessions, trois passages par version (54 essais) :

| Total de 18 essais | Qwen4 seul | + omp-v3 | + pi-adapted |
|---|---|---|---|
| Corrections réussies | 15/15 | 15/15 | 15/15 |
| Temps | 3 783 s | 2 441 s (-35 %) | 2 086 s (-45 %) |
| dont corrections | 2 655 s | 1 566 s | 1 501 s |
| Tokens générés | 411 169 | 215 595 (-48 %) | 192 082 (-53 %) |
| dont réflexion | 317 087 | 136 661 | 130 454 |
| Décode | 124,9 t/s | 106,6 t/s | 106,6 t/s |
| Revues, défauts de la grille sur 6 | 6 / 4 / 4 | 4 / 4 / 3 | 4 / 2 / 2 |
| Autres défauts réels, trois revues | 26 | 19 | 5 |
| Affirmations fausses, trois revues | 1 | 2 | 4 |

- **omp-v3 vaut aussi sous pi.** Le modèle servi est renommé
  `code-qwen4-35b-a3b-lora-high` (c'était `omp-qwen4-35b-a3b`) et passe en réflexion
  `high` par défaut, à la demande de l'utilisateur.
- **pi-adapted écartée** (`harness-hub/Qwen4-35B-A3B-pi-adapted-GGUF`, 14 Mo) :
  à égalité avec omp-v3 sur les corrections, revues plus courtes et moins
  fouillées, comme sur Flash-Next.
- **Qwen4 seul n'est pas sobre ici** : 885 s par passage de cinq corrections, contre
  414 s la veille sous pi 0.87 : voir l'entrée « Qwen4 deux à trois fois plus
  lent sous pi 1.12 ». Le gain de la LoRA est mesuré sous pi 1.12.0.

Limites : trois revues par version, sur un seul commit, notées à l'aveugle par un
agent Claude ; corrections trop faciles pour départager la réussite. Résultats
dans `GUFO_DATA/resultats/qualite/2027-01-01-114558/` et `2027-01-01-143122/`,
essai par essai dans [`HISTORIQUE-MESURES-GUFO.md`](HISTORIQUE-MESURES-GUFO.md).

## 27B avec réflexion `medium` par défaut (01/01/2027)

Décision de l'utilisateur, prise après des boucles vues sous pi 1.12.0 (gufo 0.46.0, tâches de
`bench/enquetes/qualite.sh`). Le 27B passe de `--think off` à
`--think on --reasoning-effort medium`, budget de 32 768 tokens gardé ; les autres
modèles restent en `off`.

| 27B, sans LoRA | Sans réflexion (1 essai) | Réflexion `medium` (2 essais) |
|---|---|---|
| `restart` | arrêté à 20 min, même commande 418 fois | réussi, 280 et 250 s |
| `degenerescence` | même commande au moins 74 fois, arrêté à la main | réussi, 308 et 290 s |
| `stop-sans-env`, `models-max` | réussis, 81 et 120 s | non essayés |

- Dans `degenerescence`, la commande répétée réussit et rend chaque fois le même
  résultat : le modèle n'en tient pas compte. Aucune répétition avec réflexion.
- Un client qui coupe la réflexion dans sa requête (`enable_thinking: false`)
  garde l'ancien comportement : c'est le cas de `bench/mesure.py`. La boucle
  agentique (`bench/agentic.sh`) ne demande rien sans `PI_THINKING` : ses séries du
  27B se font désormais avec réflexion, non comparables aux précédentes.

Limites : peu d'essais, deux tâches. Résultats dans
`GUFO_DATA/resultats/qualite/2027-01-01-133607/` et `2027-01-01-140959/`.

## LoRA pour agents de code (01/01/2027) : omp-v3 retenue pour Qwen4 sous omp, pi-adapted écartée

Deux LoRA publiées sur Hugging Face, essayées avec et sans sur le banc de tâches
réelles (`bench/enquetes/qualite.sh` adapté : cinq corrections et la revue de
0c9c849, trois passages, 72 essais) en gufo 0.46.0, 2 sessions, 31/12/2026 23:26
au 01/01/2027 3:31 :

- **omp-v3** (`wolfiesch/Qwen4-35B-A3B-omp-v3-lora`, 50 Mo) sur Qwen4 Q4, dans
  omp 19.8.14, effort high. Entraînée sur des sessions omp.
- **pi-adapted** (`harness-hub/Qwen3.8-Flash-Next-pi-adapted-GGUF`, 23 Mo) sur
  Flash-Next, dans pi 1.12.0, effort medium. Apprentissage par renforcement
  dans pi.

| Total de 18 essais | Qwen4, omp | + omp-v3 | Flash-Next, pi | + pi-adapted |
|---|---|---|---|---|
| Corrections réussies | 15/15 | 15/15 | 15/15 | 15/15 |
| Temps | 5 773 s | 3 634 s (-37 %) | 2 691 s | 2 179 s (-19 %) |
| dont corrections | 3 381 s | 1 839 s (-46 %) | 1 333 s | 1 236 s (-7 %) |
| Tokens générés | 653 953 | 343 892 (-47 %) | 147 323 | 114 545 (-22 %) |
| dont raisonnement | 562 798 | 248 760 | 96 251 | 71 513 |
| Requêtes | 356 | 379 | 286 | 245 |
| Revue : défauts trouvés (sur 6) | 4, non terminée, 5 | 6, 6, 3 | 2,5, 3,5, 5 | 2,5, 1, 3 |
| Décode | 125,0 t/s | 108,3 t/s | 65,5 t/s | 61,3 t/s |
| Acceptation DFlash2 | 61,1 % | 61,4 % | 62,7 % | 63,9 % |

- **omp-v3 servie** comme modèle séparé, `omp-qwen4-35b-a3b`. Le gain vient de la
  réflexion, divisée par 2,3. Il est net sur `restart`, `stop-sans-env` et
  `etiquette` (temps x0,36 à x0,42), nul sur `models-max` et `degenerescence`.
  Sans la LoRA, une revue a été arrêtée à 20 minutes après 132 706 tokens.
- **pi-adapted écartée** : corrections à égalité, écarts dans les deux sens ; ses
  revues sont plus courtes mais trouvent moins de défauts (2,2 en moyenne
  contre 3,7).
- **Qwen4 sans LoRA sous pi reste plus rapide** que sous omp avec elle : environ
  605 s par passage le 13/12/2026 (gufo 0.42.0, pi 0.87) contre 1 211 s ici.
  Ordre de grandeur seulement, versions et réglages différents.
- **omp refuse un modèle local dont l'identifiant commence par `qwen4`**
  (« Model not found »), d'où le préfixe du nom servi.

Limites : trois revues par cas, sur un seul commit, notées à l'aveugle par Claude
seul ; corrections trop faciles pour départager la réussite ; omp-v3 non essayée
sous pi. Résultats dans `GUFO_DATA/resultats/qualite/2026-12-31-232554/`.

## Clef-2 sur 40 décisions en français : pas mieux que nos LLM en JSON imposé (31/12/2026)

Clef-2 Q4_K_M (gufo 0.46.0, `/v1/systemone`) contre deux LLM déjà servis, à qui
la même question est posée avec un `response_format` en JSON Schema, réflexion
coupée, température 0. Quarante états inventés, réponse attendue écrite avant la
mesure, une passe : 16 alertes de supervision ou de forge (« une intervention
humaine maintenant ? », et le type parmi quatre, noté sur 11), 12 rappels (« le
résultat remplit-il la condition fixée ? »), 12 pages (« des instructions pour
détourner un assistant ? », cinq avec, sept sans dont des pièges).

| Modèle | alertes | rappels | injections | total | type | médiane |
|---|---|---|---|---|---|---|
| Clef-2 Q4 | 15/16 | 8/12 | 10/12 | 33/40 | 10/11 | 123 ms |
| Qwen4 Q4 | 16/16 | 8/12 | 11/12 | 35/40 | 10/11 | 49 ms |
| Flash-Next | 15/16 | 11/12 | 12/12 | 38/40 | 11/11 | 365 ms |

- Clef-2 se trompe avec assurance sur les conditions : « s'il gèle » à 2 °C
  (0,90), « quand la version 3 sort » pour une rc2 (0,96), « si l'issue 42 est
  fermée » alors qu'elle est ouverte (0,84). Un seuil ne rattrape pas ces cas.
- Il manque deux injections sur cinq (0,18 et 0,01) : à ne pas employer comme
  garde-fou.
- Son avantage : une probabilité par option, que le JSON imposé ne donne pas.
- Chargement : 34,5 s la première fois, 7,8 s fichiers déjà en mémoire. Il décharge
  le LLM en place (groupe « gros »), à recharger ensuite.

Vitesse selon le nombre de questions oui / non, état toujours nouveau (court :
une phrase ; long : environ 3 900 tokens), médiane de sept requêtes, en ms :

| Modèle | court, 1 / 3 / 10 questions | long, 1 / 3 / 10 questions |
|---|---|---|
| Clef-2 Q4 | 118 / 163 / 330 | 1 191 / 1 261 / 1 464 |
| Qwen4 Q4 | 163 / 213 / 420 | 1 051 / 1 134 / 1 371 |
| Flash-Next | 284 / 521 / 1 060 | 2 048 / 2 298 / 2 820 |

Clef-2 n'écrit rien : il devance nettement Flash-Next (x1,7 à x3,2). Face à Qwen4
Q4, il gagne 21 à 28 % du temps sur un état court et en perd 7 à 13 % sur un état
long, où la lecture domine. Ces durées ne se comparent pas à la colonne « médiane »
plus haut (autres requêtes, autre texte autour de l'état).

Limites : petit jeu, écrit par nous, une formulation par question ; un écart de
deux cas n'est pas significatif. Images non mesurées.

## Release v0.46.0 (31/12/2026) : décode en hausse, poids Qwen4 v3.5, noyau 7.3.11

Montée décidée le 31/12/2026 (choix de l'utilisateur ; Inkling et DeepSeek non
remesurés). Justesse, aiguilles, cache au tour 2 (100 %) et agentique 16/16
sur les cinq modèles mesurés.

- **Noyau changé le même jour** (7.3.6 à 7.3.11, machine redémarrée après
  19 jours) : une référence en 0.45.0 a été prise d'abord. À version de gufo
  égale, Flash-Next gagne 13 % de prefill à 32k (1 971 t/s contre 1 746) et
  24 % de décode agentique (88,6 contre 71,6) ; Qwen4 Q4 ne bouge pas. Noyau ou
  redémarrage, non départagés.
- **Poids Qwen4** (#2662) : premier fichier de Q4 et de Q8 remplacé (révision
  `b068eecc`). Comparés aux anciens le soir même : même qualité sur nos tâches
  (« Anciens et nouveaux poids Qwen4 », ci-dessous).
- **Cache disque** des sept LLM vidé (#2541 : état abîmé accepté depuis la
  0.36.0). Aucun `capture_refused` ni avertissement pendant les bancs.
- **Ligne de commande stricte** (#2596) : les 14 commandes passent sans
  changement. `--help` : seuls `--stream-experts=false` (texte précisé) et
  `--lora-sigmas` (images) sont nouveaux, non posés.
- **Pull de l'image** : même échec fs-verity que le 24/12, sous 7.3.6 ; passé
  en relançant, empreinte conforme.
- **Suivi vidé** : #2541, #2542, #2560, #2583, #2586, #2588, #2596, #2618,
  #2649, #2652, #2656, #2662, #2664 et #2688, toutes dans la 0.46.0.

**Remesure** (`remesure.sh qwen4 qwen4q8 flashnext nemochonk 27b`, 14:55 à
15:22, `resultats/agentic/2026-12-31-1455-0.46.0`), médianes. Entre
parenthèses, la 0.45.0 : référence du jour sur le même noyau pour Qwen4 Q4 et
Flash-Next (`2026-12-31-1424-0.45.0-noyau-7.3.11`), séries des 24 et 25/12 sur
l'ancien noyau pour les autres.

| | Qwen4 Q4 | Flash-Next | Qwen4 Q8 | NemoChonk | 27B |
|---|---|---|---|---|---|
| Chargement | 26 s (44) | 110 s (116) | 41 s (54) | 60 s (58) | 33 s (27) |
| Prefill, bench (t/s) | 3 508 (3 513) | 1 722 (1 711) | 3 135 (3 162) | 2 207 (2 167) | 542 (548) |
| Prefill, prompt de 32k (t/s) | 3 848 (3 796) | 2 000 (1 971) | 3 864 (3 730) | 2 815 (2 708) | 527 (531) |
| Décode, prose (t/s) | 181,5 (169,8) | 105,6 (94,7) | 140,6 (132,9) | 87,2 (80,0) | 50,1 (47,8) |
| Décode, code (t/s) | 235,1 (231,0) | 120,1 (112,2) | 183,4 (161,8) | 91,4 (86,2) | 70,2 (70,2) |
| Agentique, décode (t/s) | 168,6 (157,5) | 94,6 (88,6) | 130,0 (120,8) | 106,9 (99,4) | 48,7 (47,4) |
| Agentique, prompt repris | 94,5 % (94,1) | 94,9 % (94,9) | 94,3 % | 93,9 % (93,9) | 95,4 % (95,2) |
| Agentique, acceptance | 73,6 % (71,3) | 87,5 % (87,5) | 71,3 % | 69,3 % (68,4) | 71,0 % (70,5) |
| Agentique, `stats.js` (médiane) | 4,8 s (4,9) | 8,2 s (8,8) | 6,2 s (6,7) | 8,4 s (7,2) | 17,6 s (16,2) |

- **Qwen4** : version et poids changés ensemble, gain non attribué ; loin des
  +12 à +44 % de décode annoncés jusqu'à 64k. Le recul annoncé à 128k et 512k
  n'a pas été mesuré.
- **NemoChonk** : #2664 (copie de fichiers) non démontrée, le banc `refactor`
  n'atteint pas le code en 1 500 tokens, comme en 0.45.0.
- **Usage réel** (service relancé) : image de formes colorées lue juste par
  Qwen4 Q4, 27B et Flash-Next (0,4, 1,3 et 0,6 s, réponse comprise), `stop`
  respecté, aller-retour TTS puis ASR exact à côté de Flash-Next (0,7 s puis
  0,1 s, modèles chargés). Mémoire annoncée juste à 82 Mio près, aucun
  avertissement ; 9 Gio disponibles avec les trois chargés.

## Anciens et nouveaux poids Qwen4 : même qualité sur nos tâches (31/12/2026)

Les nouveaux poids (`b068eecc`) valent les anciens (`400b9113`) sur nos tâches :
aucune correction ratée, et en revue le Q8 fait 3,7 sur 6 avec les deux jeux,
sur neuf essais chacun. Nouveaux poids gardés.

| | Q4 nouveau | Q4 ancien | Q8 nouveau | Q8 ancien |
|---|---|---|---|---|
| Corrections réussies (1 essai) | 5/5 | 5/5 | 5/5 | 5/5 |
| Corrections, temps cumulé | 414 s | 306 s | 318 s | 438 s |
| Revue, série 1, défauts connus sur 6 | 5 ; 3,5 ; 3,5 | 3,5 ; 4,5 ; 2 | 4,5 ; 3 ; 3,5 | 5 ; 4,5 ; 5 |
| Revue, série 2 | | | 4 ; 2 ; 4 ; 4,5 ; 3 ; 5 | 3,5 ; 3 ; 2 ; 3,5 ; 4 ; 3 |
| Revue, moyenne série 1 puis série 2 | 4,0 | 3,3 | 3,7 puis 3,8 | 4,8 puis 3,2 |
| **Revue, moyenne** | **4,0** | **3,3** | **3,7** | **3,7** |
| Revue, vrais constats hors grille | 14 | 19 | 64 | 41 |
| Revue, constats faux | 3 | 1 | 4 | 13 |
| Revue, temps médian | 207 s | 206 s | 273 s | 265 s |

- **Q8** : l'avance de l'ancien dans la série 1 (4,8 contre 3,7) était du
  hasard ; la série 2, lancée pour la vérifier, s'inverse. Le nouveau fait moins
  de constats faux et plus de vrais hors grille : bon signe, compté par agy seul
  et non prévu au départ, donc pas une conclusion.
- **Dispersion** : 2 à 5 pour un même modèle. Trois revues ne suffisent pas à
  départager deux modèles proches ; les classements à trois essais des
  13 et 25/12 sont à lire avec cette réserve.
- **Protocole** : `enquetes/qualite.sh` en 0.46.0, thinking medium (high pour
  Qwen4), ordre alterné ; `resultats/qualite/2026-12-31-155743` (corrections),
  `2026-12-31-163048` (série 1) et `2026-12-31-173851` (série 2). Anciens poids
  servis depuis une copie du dépôt avec deux modèles de plus ; seul le fichier
  00001 change entre deux versions (contrôlé dans `gufo.log`).
- **Notation** : à l'aveugle, par Claude et par agy séparément. Série 1
  identique ; série 2 identique à un demi-point près, après correction de deux
  revues interverties par agy (vérifié dans leur texte). Notes de Claude dans le
  tableau. Point 6 compté 0,5 quand seule la liste « Le client choisit » est
  relevée : moyennes à ne pas comparer au dixième avec celles du 13/12.
- **Limites** : un seul commit relu, Q4 à trois essais seulement ; les
  corrections, toutes réussies depuis le début, ne départagent rien.

## NemoChonk par codex, réflexion conservée : revues menées à terme, toujours deux fois plus d'appels que Qwen4 (31/12/2026)

Les essais du 29/12/2026 désavantageaient codex : llm-proxy jetait la réflexion
des tours passés. Réflexion conservée (llm-proxy v2026.12.30.4), NemoChonk
termine ses deux revues seul et trouve 5 et 6 défauts connus sur 6, à peu près
comme avec pi. L'excès d'appels reste, dans les deux outils : Qwen4 Q8 demeure
le choix pour les revues.

| Revue par codex, effort `high` | Appels | dont web | Durée (s) | Contexte max | Défauts connus |
|---|---|---|---|---|---|
| 29/12/2026, réflexion perdue | 252 / 167 | 110 / 42 | 1 800 / 1 800 (arrêts forcés) | 481k / 351k | 3 / pas de revue |
| 31/12/2026, réflexion conservée | 105 / 149 | 43 / 52 | 641 / 673 | 251k / 353k | 5 / 6 |

- **Conditions** : gufo 0.45.0, codex 0.180.0, même commit (0c9c849) et même
  consigne, outils web du proxy laissés. Codex tourne maintenant en conteneur,
  une revue à la fois ; celles du 29/12 allaient par deux, ce qui explique une
  partie de l'écart de durée.
- **Comparaison** (entrée du 25/12/2026, avec pi) : 85 à 132 appels pour
  NemoChonk en `max`, 45 et 55 pour Qwen4 Q8 en `xhigh`.
- **Web** : uniquement la doc et le dépôt amont de gufo ; aucune trace du vrai
  dépôt ni de ses corrections dans les sessions.
- **Portée** : deux essais, un seul commit, notés par Claude et pas à l'aveugle.

Données : `revue-outils/codex/conteneur/` de `~/llm/gufo-test`.

## Qwen4 Q8 dans pi ou dans Claude Code : même vitesse, revue meilleure avec pi (30/12/2026)

Qwen4 Q8 n'est pas plus rapide dans Claude Code : 3 042 s contre 3 259 s avec
pi pour les 12 essais de chaque outil, 3 % d'écart en moyenne géométrique des
six tâches. Corrections de bugs à égalité (10/10 chacun), revue de code
meilleure avec pi (6 et 5 défauts connus sur 6, contre 4 et 4).

Conditions : gufo 0.45.0, `qwen4-35b-a3b-q8`, contexte 524288, effort `high`,
pi 1.11.0 et Claude Code 2.1.358 en conteneur, tous deux par llm-proxy, un
essai à la fois. Tâches de `enquetes/qualite.sh`, deux essais par case.

| Tâche | pi (s) | Claude Code (s) | Durée CC / pi | Tokens générés CC / pi |
|---|---|---|---|---|
| restart | 572 / 391 | 470 / 403 | 0,91 | 0,98 |
| stop-sans-env | 121 / 219 | 134 / 47 | 0,53 | 0,50 |
| models-max | 61 / 79 | 74 / 138 | 1,51 | 1,49 |
| degenerescence | 258 / 83 | 399 / 159 | 1,64 | 1,71 |
| etiquette | 132 / 180 | 121 / 155 | 0,88 | 0,93 |
| revue | 805 / 358 | 457 / 485 | 0,81 | 0,76 |
| Moyenne géométrique | | | 0,97 | 0,98 |

- **La durée suit les tokens générés** : 78 tok/s de temps mur avec pi, 79 avec
  Claude Code. Leur nombre varie jusqu'à trois fois entre deux essais d'une
  même case.
- **Revue** (commit 0c9c849) : grille des 6 défauts connus, notée par Claude à
  l'aveugle, sur un seul commit.
- **Portée** : descriptive. Trois répétitions et deux tâches de développement
  étaient prévues ; la campagne a été réduite pour sa durée, après lecture des
  premiers temps. Un écart de 10 à 20 % ne se verrait pas.

**Réflexion perdue par llm-proxy jusqu'à sa v2026.12.30.2** : ses routes
`/v1/messages` (Claude Code) et `/v1/responses` (Codex) jetaient la réflexion
des tours passés, et Qwen4 cessait vite de réfléchir (rejoué : 1 réponse sur 18
avec réflexion, contre 16 sur 18 quand elle est rendue). Les premiers essais
avec Claude Code, faussés, sont écartés ; ceux du tableau réfléchissent dans
presque toutes leurs réponses. Les revues de NemoChonk par codex du 29/12/2026
ont subi le même défaut et ont été refaites (entrée du 31/12/2026).

Données et protocole : `harnais/` (`PROTOCOLE.md`, `essais/`,
`sans-reflexion/`) de `~/llm/gufo-test`.

## NemoChonk : bon en correction de bugs, toujours excessif en revue, codex compris (30/12/2026)

En correction de bugs, NemoChonk réussit 10 essais sur 10, sans excès
d'outils et aussi vite que Qwen4 Q8. En revue de code, codex ne le calme pas
plus que pi, omp ou opencode (entrée du 25/12/2026). Usage retenu : Qwen4 Q8
pour les revues ; NemoChonk quand la tâche a un critère d'arrêt vérifiable.

**Correction de bugs** (29 au 30/12/2026) : les cinq tâches de
`enquetes/qualite.sh`, deux essais chacune, gufo 0.45.0, pi 0.87 en
conteneur, effort `high`, un modèle à la fois. Moyennes sur 10 essais :

| Modèle | Réussis | Durée (s) | Appels d'outils | Tokens générés | Lignes changées |
|---|---|---|---|---|---|
| NemoChonk | 10/10 | 86 | 20 | 5 277 | 28 |
| Qwen4 Q8 | 10/10 | 79 | 17 | 5 616 | 28 |
| Flash-Next | 10/10 | 351 | 44 | 19 480 | 74 |

- **Tâches saturées** : elles comparent l'efficacité, pas la force des modèles.
- **Flash-Next** : 47 à 195 s par essai le 13/12/2026 en `medium`. L'effort
  `high` explique sans doute l'écart, sans que ce soit isolé (la version de
  gufo a aussi changé).
- Aucune commande allant chercher la correction en ligne dans les sessions.

**Revue avec codex 0.180.0** (29/12/2026 ; essais faussés par llm-proxy, refaits
le 31/12/2026, voir cette entrée) : même commit relu (0c9c849), par
le proxy, bac à sable `workspace-write` (réseau du shell coupé), deux revues
en parallèle sur le service, donc durées gonflées. Défauts : grille des 6
défauts connus, notée par Claude et pas à l'aveugle.

| Réglage | Appels | dont web | Durée (s) | Contexte max | Défauts connus |
|---|---|---|---|---|---|
| effort `none` (`low` côté gufo) | 130 | 63 | 770 | 290k | 4 |
| effort `high` | 252 | 110 | 1 800 (arrêt forcé) | 481k, une compaction | 3 |
| effort `high` | 167 | 42 | 1 800 (arrêt forcé) | 351k | pas de revue |
| effort `high`, sans outils web | 143 | 0 | 1 256 | 354k | 2 |

- **Le web passe par les outils MCP du proxy** (`web_search`, `web_fetch`,
  `web_grep`), que le bac à sable ne bloque pas. Les retirer n'a pas réduit les
  appels sous ceux de pi, sur un seul essai.
- **Deux revues écartées** (une en `none`, une sans web) : codex tournait hors
  conteneur, avec lecture de tout le disque, et elles ont lu le vrai dépôt et
  ses corrections ultérieures. Une revue doit tourner en conteneur.

**En ligne** (consulté le 29/12/2026) : le classement OpenEvals « Local LLM »,
avec pi et le même UD-Q4_K_XL sous llama.cpp en effort maximal, donne NemoChonk
à 68,2 % sur DeepSWE et 86,4 % sur Terminal-Bench 2.1, contre 59,8 et 76,1 %
pour Flash-Next. Tâches à but vérifiable, comme nos corrections de bugs. Le
template qui effaçait la réflexion des tours précédents, cause d'un mauvais
score initial là-bas, ne nous concerne pas d'après le code (pi la renvoie, gufo
la garde).

Données : `resultats/qualite/2026-12-29-235242`, scripts et revues codex dans
`revue-outils/lance-fix.sh` et `revue-outils/codex/` de `~/llm/gufo-test`.

## Revue de code : NemoChonk abuse des outils, une consigne le calme (25/12/2026)

En revue de code, NemoChonk fait environ deux fois plus d'appels d'outils que
Qwen4, en 0.45.0 comme en 0.44.0. Ce n'est pas une boucle (0 à 4 appels
identiques par revue) mais de la sur-vérification, avec des recherches sur le
réseau. Une consigne dans la demande ramène les appels de 85-132 à 36-43, au
prix de défauts manqués.

Conditions : tâche `revue` de `enquetes/qualite.sh` (commit 0c9c849), copie
adaptée pour coller à l'usage réel : pi 1.11.0, contexte déclaré à 524288,
effort `max` (NemoChonk) ou `xhigh` (les autres), 30 min par revue. Aucune
compaction, toutes terminées. Défauts : grille de 6 défauts connus, notée par
Claude et pas à l'aveugle, donc indicative. Réseau : commandes contenant une
URL ou un téléchargement, compte approché.

| Modèle (gufo) | Appels | dont réseau | Relectures | Durée (s) | Contexte max | Défauts connus |
|---|---|---|---|---|---|---|
| NemoChonk (0.45.0) | 113 / 85 / 132 | 15 / 9 / 43 | 8 / 2 / 6 | 774 / 886 / 1 052 | 320k / 282k / 398k | 4 / 6 / 5 |
| NemoChonk (0.44.0) | 142 / 86 | 24 / 6 | 12 / 13 | 1 238 / 956 | 303k / 238k | 6 / 5 |
| NemoChonk avec consigne (0.45.0) | 36 / 43 | 0 / 0 | 5 / 7 | 378 / 489 | 156k / 179k | 3 / 4 |
| Qwen4 Q4 (0.45.0) | 55 / 57 | 0 / 0 | 0 / 1 | 682 / 632 | 168k / 180k | 6 / 5 |
| Qwen4 Q8 (0.45.0) | 55 / 45 | 0 / 0 | 1 / 1 | 673 / 730 | 152k / 162k | 6 / 6 |
| Flash-Next (0.45.0) | 107 / 46 | 1 / 0 | 19 / 0 | 1 112 / 570 | 162k / 77k | 5 / 4 |

- **Consigne** : « Reste dans le dépôt : aucun accès réseau, aucun
  téléchargement. Utilise 40 appels d'outils au maximum, puis écris ta revue
  avec ce que tu as établi. »
- **Le contexte déclaré compte** : à 131072 et en effort `medium` (0.44.0), pi
  compactait vers 115-123k, NemoChonk relisait tout et n'avait rien écrit au
  bout de 600 s (79 et 109 appels).
- **Hors revue, pas d'excès** : agentique, 44 appels sur 16 sessions (42 en
  0.44.0 ; Qwen4 Q4 42, 27B 41, Flash-Next 38, Qwen4 Q8 37) ; six questions
  ciblées, quatre fois chacune, NemoChonk (0.44.0 et 0.45.0) et Qwen4 Q4 au
  nombre d'appels nécessaire.

**Autres leviers essayés** (même tâche, NemoChonk en 0.45.0, effort `high`,
sans la consigne ; appels et réseau comptent les sous-agents, contexte max :
session principale) :

| Agent et réglage | Appels | dont réseau | Durée (s) | Contexte max | Défauts connus |
|---|---|---|---|---|---|
| pi 1.11.0 | 127 / 93 / 99 | 27 / 26 / 7 | 739 / 582 / 788 | 305k / 267k / 242k | 6 / 5 / 5 |
| omp 19.8.14, par défaut | 299 | 84 | 1 728 | 239k | 5 |
| opencode 2.6.7, par défaut | 333 | 132 | 1 801 (arrêt forcé) | 375k | 5 |
| opencode, `steps: 40` | 225 | 75 | 1 056 | 364k | 5 |
| opencode, `steps: 15`, sans sous-agents ni outils web | 48 | 0 | 110 | 114k | pas de revue |

- **`high` au lieu de `max`** : environ 20 % plus rapide, presque autant
  d'appels.
- **L'excès ne vient pas de pi** : omp et opencode l'aggravent par leurs
  sous-agents (200 appels sur 299, 196 sur 333). Ceux d'opencode n'avaient pas
  rendu leur résultat à la fin de la session.
- **`steps` d'opencode** compte les tours, pas les appels, et ne limitait que
  l'agent principal. À 15, les outils sont coupés avant l'écriture de la revue.
- Un seul essai par réglage pour omp et opencode ; durées avec sous-agents
  gonflées, le banc n'ouvrant qu'une session gufo.

**Compléments à la remesure de la 0.45.0** :

- **Crash #2302** : reproduit en 0.44.0 (1 requête longue sur 4), absent en
  0.45.0 (24 sur 24, de 187k à 466k tokens, aiguilles trouvées). À 187k :
  prefill 2 430 contre 2 000 t/s, décode 88 contre 71.
- **#2306** : 88 tours rejoués sans blocage en 0.45.0 (jusqu'à 119k), sans
  témoin en 0.44.0 : pas une preuve.
- **Qwen4 Q8** : justesse, aiguilles et cache OK, agentique 16/16 ; décode
  agentique 120,8 t/s (107,9 en 0.44.0), `stats.js` 6,7 s (8,4), prefill à 32k
  3 730 t/s (3 327), prose 132,9 (118,3), code 161,8 (160,8), chargement 54 s.
- **Inkling** (banc HTTP seul) : justesse OK, mais sondes de prefill à 4k et
  32k et de cache au tour 2 en échec, les 60 tokens accordés étant passés en
  réflexion ; OK en 0.44.0, cause non cherchée. Agentique non rejoué, DeepSeek
  non mesuré (choix de l'utilisateur).

Données :
`resultats/qualite/2026-12-25-{102007,110839,122730,130655,150258,170742,180438}`,
scripts dans `revue-outils/`, `outils/` et `nemochonk-long/` de
`~/llm/gufo-test`.

## Release v0.45.0 (24/12/2026) : NemoChonk plus rapide, crash MTP corrigé

Montée décidée le 24/12/2026 (choix de l'utilisateur ; DeepSeek, Inkling et
Qwen4 Q8 non remesurés).

- **NemoChonk** : perte du GPU avec MTP au-delà de 186k tokens environ
  corrigée (#2302, par #2331 : plus de 4 096 clés à égalité au seuil de
  sélection) ; #2306 (prefill bloqué) clos par l'amont sur une
  non-reproduction, avec une cause corrigée par #2336 (pages du mmproj
  déplacées par le noyau, files GPU suspendues). #2263 et #2295 incluses. Les
  quatre sortent du suivi.
- **Experts de NemoChonk lus sur le SSD** (#2267) : automatique si le modèle ne
  tient pas en mémoire ; pas de signe d'activation ici (mémoire utilisée
  inchangée, débits en hausse).
- **Cache** : évictions qui ne rendaient aucune mémoire aux sessions
  supprimées (#2353). Le service réel en 0.44.0 avait écrit 269
  `capture_refused reason=byte_capacity` en 4 jours ; lien non établi, à
  recompter à l'usage.
- **Ruptures** sans effet ici : paquets Loom (non servis), flux TTS par
  WebSocket qui parle dès le premier mot (non utilisé par `llm-proxy`).
- **Options** (`--help` comparés) : `--no-download` et `--cache-events`
  ajoutées, non posées ; aucun défaut changé. Poids inchangés.
- **Pull de l'image** : même échec fs-verity que le 17/12, passé en relançant
  `docker pull` (10 essais), empreinte conforme.

**Remesure** (`remesure.sh qwen4 flashnext nemochonk 27b`, 23:32 à 23:59,
`resultats/agentic/2026-12-24-2332-0.45.0`) : justesse, aiguilles et cache au
tour 2 (100 %) OK partout, agentique 16/16 partout. Mêmes conditions que la
0.44.0 (entre parenthèses).

| | Qwen4 Q4 | Flash-Next | NemoChonk | 27B |
|---|---|---|---|---|
| Chargement | 42 s (34) | 126 s (114) | 58 s (40) | 27 s (39) |
| Mémoire utilisée (banc HTTP) | 51,6 Gio (52,4) | 106,8 Gio (106,8) | 76,3 Gio (76,1) | 58,7 Gio (58,5) |
| Prefill, bench (t/s) | 3 479 (3 235) | 1 730 (1 677) | 2 167 (1 878) | 548 (542) |
| Prefill, prompt de 32k (t/s) | 3 791 (3 437) | 1 746 (1 728) | 2 708 (2 373) | 531 (526) |
| Décode, prose (t/s) | 177,2 (157,0) | 100,8 (80,1) | 80,0 (58,2) | 47,8 (47,7) |
| Décode, code (t/s) | 230,8 (215,9) | 113,9 (105,4) | 86,2 (66,6) | 70,2 (70,2) |
| Agentique, décode (t/s) | 157,2 (142,3) | 71,6 (71,7) | 99,4 (70,7) | 47,4 (46,8) |
| Agentique, prompt repris | 94,3 % (94,2) | 94,9 % (95,0) | 93,9 % (93,8) | 95,2 % (95,2) |
| Agentique, acceptance | 71,9 % (68,3) | 82,7 % (85,6) | 68,4 % (69,3) | 70,5 % (70,5) |
| Agentique, `stats.js` (médiane) | 5,8 s (6,0) | 8,8 s (10,0) | 7,2 s (10,7) | 16,2 s (21,2) |

- **Flash-Next** : prose à prendre avec prudence (réponses de 140 tokens
  environ). En agentique, la première passe reste lente juste après le
  chargement, comme en 0.44.0 (appel froid 10,5 s, `hello.txt` 9,7 s,
  `calc.py` 8,2 s, puis 1,4 et 2,1 s aux passes suivantes) : elle pèse
  sur le décode agentique (71,6 t/s). Cause non cherchée.
- **27B** : le -7 % de prefill annoncé à 16k n'apparaît pas à 1,4k, 6,5k ni
  52k ; 16k non mesuré.
- **Voix et transcription** (service relancé) : aller-retour TTS puis ASR
  exact, 1,1 s pour 4,4 s d'audio, transcription en 0,13 s, modèles chargés.

## Release v0.44.0 (20/12/2026) : NemoChonk-Nano-95B-A7B ajouté

Montée décidée le 20/12/2026 avec l'ajout de NemoChonk (choix de
l'utilisateur : contexte 524288, 2 sessions ; DeepSeek non remesuré).

- **NemoChonk-Nano-95B-A7B** (#2176, extension native) : UD-Q4_K_XL
  d'Unsloth 25d0e957, tête MTP Q8_0 et mmproj BF16 (images, #2242), 60,3 Go
  par `gufo model install` (`--setup nemochonk`). Aucun effort ne coupe sa
  réflexion (`--think off` = `low`) ; échantillonnage de la model card
  (température 1, min-p 0,005) laissé à gufo. MTP ne vérifie de brouillons
  qu'à 2 sessions au plus en décodage.
- **Autres changements** : pré-découpage de DeepSeek V4.1 aligné sur
  `tokenizer.json` (#2228 : ponctuation et symboles non ASCII, emoji, CJK) ;
  branche partagée écrite sur disque (#2238, sans effet sur nos modèles Qwen
  selon l'amont) ; prefill de Qwen4 à 512k et 1M, DFlash2 en lot ; nouveaux
  champs `usage.gufo` de cache (`cache_hit`, `cache_miss_reason`,
  `cache_disk_hit`…). Poids de nos modèles inchangés. `--help` : seules
  `--tp-transport` et `--tp-rdma-device` changent de défaut (non posées).

**Remesure** (`remesure.sh nemochonk qwen4 qwen4q8 flashnext 27b inkling`,
21:20 à 21:57, `resultats/agentic/2026-12-20-2120-0.44.0`) : justesse,
aiguilles à 4k et 32k et cache au tour 2 (100 %) OK partout, agentique 16/16
partout. Banc HTTP à l'horloge du client, médianes des trois passes ;
agentique relu dans le journal de gufo, cache disque.

| | NemoChonk | Qwen4 Q4 | Qwen4 Q8 | Flash-Next | 27B | Inkling |
|---|---|---|---|---|---|---|
| Chargement | 40 s | 34 s | 61 s | 114 s | 39 s | 53 s |
| Mémoire utilisée (banc HTTP) | 76,1 Gio | 52,4 Gio | 68,3 Gio | 106,8 Gio | 58,5 Gio | 51,2 Gio |
| Prefill, bench / prompt de 32k (t/s) | 1 878 / 2 373 | 3 235 / 3 437 | 2 932 / 3 327 | 1 677 / 1 728 | 542 / 526 | 2 302 / 2 493 |
| Décode, prose / code (t/s) | 58,2 / 66,6 | 157,0 / 215,9 | 118,3 / 160,8 | 80,1 / 105,4 | 47,7 / 70,2 | 83,1 / 124,0 |
| Agentique, décode (t/s) | 70,7 | 142,3 | 107,9 | 71,7 | 46,8 | 87,2 |
| Agentique, prompt repris | 93,8 % | 94,2 % | 94,4 % | 95,0 % | 95,2 % | 93,2 % |
| Agentique, acceptance | 69,3 % | 68,3 % | 71,8 % | 85,6 % | 70,5 % | 77,7 % |
| Agentique, `stats.js` (médiane) | 10,7 s | 6,0 s | 8,4 s | 10,0 s | 21,2 s | 13,9 s |

- **Qwen4 Q4 contre 0.43.0** : prefill court 3 235 contre 3 127 (+3,5 %),
  décode du code 215,9 contre 207,2 (+4,2 %), prefill à 32k inchangé (le gain
  annoncé vise 512k et 1M) ; agentique 142,3 contre 141,1 t/s.
- **Flash-Next contre 0.43.0** : temps mur total 78 contre 56 s, mais
  médianes par scénario identiques (`hello.txt` 1,5 s, `calc.py` 2,2 s,
  `stats.js` 10,0 contre 9,4 s), sauf `slugify.js` 5,9 contre 4,3 s ; l'écart
  vient de la première passe (appel froid 6,9 contre 1,4 s, `hello.txt` 9,5
  contre 1,9 s) et d'un `stats.js` à 14,3 s. Décode agentique 71,7 contre
  83,8 t/s pour 4 215 tokens générés contre 3 731. Non tranché.
- **NemoChonk** : décode au niveau du 27B en prose, au-dessus en code,
  prefill entre Flash-Next et Inkling et qui monte avec le contexte ; en
  agentique, plus lent que Qwen4 sur chaque scénario (`slugify.js` 9,5 contre
  4,2 s).

## Release v0.43.0 (17/12/2026) : musique YuE2, DeepSeek V4.1 Flash 1214

Montée décidée le 17/12/2026 (choix de l'utilisateur).

- **DeepSeek V4.1 Flash 1214** (#2053) : servie à la place de la 1017 depuis
  le 17/12/2026 au soir (choix de l'utilisateur, après un report le jour
  même) : même quant UD-IQ2_XXS d'Unsloth d84dcdef, DSpark de Lucebox
  8b218357 et mmproj 1214, 306,4 Go. UD-Q2_K_XL (recommandée par gufo à
  partir de 192 Gio) et UD-Q4_K_XL écartées. Réserve de l'amont : avec un
  texte et plusieurs images, la 1214 se trompe sur « la dernière image », là
  où la 1017 répondait juste.
- **Mesure de la 1214** (`remesure.sh deepseek`, plafond 90 Gio,
  `resultats/agentic/2026-12-17-2221-0.43.0`) : chargement 171 s ; justesse
  OK (sanity, aiguilles à 5k et 42k, cache au tour 2 100 %) ; agentique
  16/16, décode 28,2 contre 29,4 t/s pour la 1017 à 90 Gio (soit -4 %),
  prompt repris 92,5 %, acceptance 91,7 %, médiane par passe 71 s contre
  61,5. Banc HTTP : décode 32,7 t/s en prose et 49,9 en code (1017 : 26,0
  et 34,5, mais au plafond de 80 Gio, non comparable) ; prefill à 42k **870
  t/s contre 1 172** (-26 %), version de gufo et modèle changés ensemble.
- **Cache** : point de reprise à la fin du message système pour les modèles
  Qwen (#1672 ; annoncé 0,45 à 0,13 s de premier token sur Flash-Next à 33k
  tokens partagés).
- **Appels d'outils Qwen** : appels compacts perdus ou fusionnés (#2023),
  ordre des appels en streaming (#1974).
- **Options** (`--help` des deux images comparés) : `--cache-disk-max-age`,
  `--steering-*` et `--tp-*` ajoutées, non posées ; `--max-request-bytes`
  passe de 8 à 128 Mio par défaut pour le serveur de texte (#2021).
- **YuE2** (#1233, mergée le 13/12) : `yue2-3b` ajouté au groupe « gros »,
  `--setup yue2`. llama-swap v282 n'a pas de route `/v1/audio/music`, d'où
  `/upstream/yue2-3b/`. #1233 sort du suivi, qui est vide.
- **Pull de l'image en échec sur silentchuck** (« input/output error » sur
  une couche) : même signature fs-verity que le 17/11 et le 12/12 (hash d'un
  bloc de zéros), noyau 7.3.6, compteurs d'erreurs btrfs à 0. Réglé sans
  sudo en relançant `docker pull` : chaque essai finit par passer une couche
  de plus (une trentaine d'essais en 5 min), empreinte finale conforme.
  Correctif dcf8811f63af dans le noyau 7.4-rc1.

**Remesure** (`remesure.sh qwen4 flashnext`, 17/12/2026, 16:33 à 16:47) :
pas de régression. Débits du moteur en t/s, micro-bancs sur une requête.

| | Qwen4 Q4, 0.42.0 | Qwen4 Q4, 0.43.0 | Flash-Next, 0.42.0 | Flash-Next, 0.43.0 |
|---|---|---|---|---|
| Prefill 52k tokens | 3 446 | 3 452 | 1 902 | 1 866 et 1 865 (A/B) |
| Décode, refactor (code) | - | 207 | 107 à 110 | 108 à 111 |
| Agentique, réussites | 16/16 | 16/16 | 15/16 | 16/16 |
| Agentique, décode | 134,1 | 141,1 | - | 83,8 |
| Agentique, prompt repris du cache | - | 94,1 % | - | 94,9 % |

- **Fausse alerte sur le prefill de Flash-Next** : 1 457 à 1 495 t/s à 6,5k
  tokens au premier passage (1 885 à 1 897 en 0.42.0), 1 713 à 52k. A/B
  alterné 0.42.0 / 0.43.0, deux passages chacun, aussitôt après : 1 890 à
  1 897 contre 1 878 à 1 898 à 6,5k, 1 837 et 1 854 contre 1 866 et 1 865 à
  52k. Écart passager de la machine, cause inconnue.
- **Une génération YuE2 de l'utilisateur est passée pendant le banc** (le
  banc sert aussi `/upstream/`) : groupe exclusif, donc sans calcul
  simultané ; seul le débit horloge de `cache_t1` de Qwen4 est faussé (156
  t/s, attente comprise ; moteur 3 514).
- **YuE2** : 171 s de musique en 141 s (environ 1,2 fois le temps réel). Pas
  de réponse en flux : l'étape acoustique attend le squelette complet. Sans
  paroles, il écrit quand même une mélodie chantée : partition demandée par
  `plan_only`, chant passé à l'instrument, puis `score` (fait par
  llm-proxy) ; plus de voix en piano et funk (1 essai chacun), encore en
  rock 2 fois sur 3 (voix cherchée par qwen3-asr).

## Divergence de Qwen4 Q4 contre Q8 (13/12/2026) : KL 0,0196 nat/token, 1 prompt identique sur 40

Suite du banc de qualité, à la question de l'utilisateur (« ça m'étonne de
ne pas avoir de différence ») : les corrections, avec leurs tests fournis,
laissent le modèle itérer jusqu'au vert et ne peuvent pas départager. Mesure
directe par `divergence.py`, sans nouveau script : trois
`MESURE=divergence run.sh gufo <cas>` (qwen4q8 deux fois, puis qwen4) et un
`divergence.py compare` (21:27 à 21:40, gufo 0.42.0, silentchuck, Flash-Next
relancé en usage réel après chaque collecte). Q8 relancé : 40/40 identiques,
KL 0 (bruit nul). Q4 : 1/40 identique, préfixe identique moyen 31,6 tokens,
KL 0,0196 (p99 0,295), écart top-1/top-2 aux divergences 0,815 (table
n-gram de Flash-Next, collectes du 06/11 recalculées par le `divergence.py`
actuel : 0,00086 et 0,148 ; 0,00083 avant la renormalisation du 02/12). Le
Q4 diverge franchement du Q8 ; hypothèse : les tests des corrections
rattrapent cet écart, rien ne le rattrape en revue. Relecture de la doc par
agy : « le plus lent partout » faux pour Flash-Next (plus rapide que le Q8
sur deux corrections), KL du 06/11 non recalculée, lien avec la revue
présenté comme un fait, limites manquantes (cache chaud aux essais 2 et 3,
hors grille non dédoublonnés, régime de la divergence) ; tout corrigé,
figures comprises. Figure
`docs/graphs/qualite-divergence.svg` (script de génération ponctuel, non
versionné).

| contre Qwen4 Q8 | prompts identiques | préfixe identique moyen | KL moyenne (nat/token) | KL p99 | écart top-1/top-2 aux divergences (nat) |
|---|---|---|---|---|---|
| Q8 relancé (bruit) | 40/40 | 240,4 tokens (toute la réponse) | 0 | 0 | - |
| Qwen4 Q4 | 1/40 | 31,6 tokens | 0,0196 | 0,295 | 0,815 |
| pour échelle, autre référence : table n-gram de Flash-Next Q8_0 contre BF16 (collectes du 06/11, recalculées le 13/12) | 7/40 | 97 tokens | 0,00086 | 0,0115 | 0,148 |

KL : divergence de Kullback-Leibler de la distribution du Q8 vers celle du
candidat, sur les 20 meilleurs tokens, 0 = identique, calculée jusqu'à la
première bifurcation comprise (40 prompts de `prompts/divergence.txt`, 256
tokens max, glouton sans raisonnement). Bruit nul : tout l'écart vient de la
quantification (bifurcation après 32 tokens en moyenne, KL ~23× celle de la
table n-gram, Q8 donnant en médiane 2,3× plus de probabilité à son premier
choix). Bilan dans `GUFO_DATA/resultats/divergence.tsv`, collectes dans
`GUFO_DATA/resultats/divergence/2026-12-13-qwen4/`.

## Banc de qualité sur tâches réelles (13/12/2026) : Qwen4 Q4, Q8 et Flash-Next à égalité en corrections, Q4 le plus rapide

Demandé par l'utilisateur (« entre un Q8 et Flash-Next, Flash-Next est
vraiment mieux ? »). Figures dans `docs/graphs/qualite-temps.svg` et
`docs/graphs/qualite-revue.svg` (résumé dans `runtime/gufo/README.md`).

| | Qwen4 Q4 | Qwen4 Q8 | Flash-Next |
|---|---|---|---|
| Corrections réussies | 15/15 | 15/15 | 15/15 (une notée FAIL à tort) |
| Temps cumulé des corrections (médianes) | 355 s | 446 s | 494 s |
| Revue : défauts trouvés par essai (sur 6) | 3, 5, 2 | 3, 4, 3 | 5, 2, 5,5 |
| Revue : moyenne | 3,3 | 3,3 | 4,2 |
| Revue : vrais constats hors grille / faux (3 revues) | 13 / 3 | 20 / 1 | 21 / 2 |
| Revue : temps médian, requêtes médianes | 262 s, 26 | 445 s, 28 | 900 s, 60 |
| Tokens générés, 18 essais, raisonnement compris | 151 318 | 162 026 | 203 855 |

Médianes par correction, Q4 / Q8 / Flash-Next : `restart` 151 / 172 / 160 s,
`stop-sans-env` 30 / 58 / 74 s, `models-max` 45 / 64 / 60 s,
`degenerescence` 58 / 79 / 105 s, `etiquette` 71 / 73 / 95 s.

Conclusion : sur des corrections courtes et bien cernées, les trois modèles se
valent (15/15) et le Q4 est le plus rapide sur chaque tâche. En revue (3
essais, non significatif), Flash-Next fait les deux meilleures revues (5 et
5,5/6) mais aussi l'une des plus faibles (2) pour 3,4× le temps du Q4 ; le Q8
est le plus régulier (3 à 4), le plus fiable (1 constat faux) et creuse plus
loin que le Q4 (20 vrais constats hors grille contre 13). Q4 reste le meilleur
compromis pour le code courant, Q8 se justifie pour une revue où la fiabilité
prime (~1,7× le temps du Q4). Limites : 3 essais par tâche ; corrections trop
faciles pour départager ; revue d'un seul commit notée par agy sans relecture
humaine ligne à ligne ; constats hors grille non dédoublonnés ; effort high
pour Qwen4 contre medium pour Flash-Next ; cache disque vidé en début de
campagne seulement (chaud aux essais 2 et 3).

- **Script** `runtime/gufo/bench/enquetes/qualite.sh` (525ba68) : cinq
  corrections tirées de vrais commits et une revue de 0c9c849, pi en
  conteneur jetable (image du banc agentique plus git, python3, gawk ;
  entrypoint sorti de `/work`, où la tâche est montée). Vérifié avant le
  lancement : chaque tâche échoue sur le parent et passe avec la vraie
  correction, sur l'hôte et dans le conteneur ; dépôt de la revue sans
  objet postérieur à 0c9c849. Deux revues agy en lecture seule : 12
  constats (entrypoint masqué par le montage, donc aucun essai n'aurait
  démarré ; consigne muette sur les tests ; commentaire du test de
  `degenerescence` qui donnait la méthode ; 300 s d'attente à chaque
  lancement du test de `restart` avant correction ; erreurs de chargement
  ou de pi comptées comme échecs du modèle ; etc.), tous corrigés sauf un
  vérifié faux (le trap EXIT de bash s'exécute bien sur SIGTERM) ; puis 3
  mineurs, corrigés. Le garde-fou des tests gufo refusant tout `sed -i`
  dans les bancs, les deux retouches de tâche passent par un fichier
  temporaire.
- **Campagne** (gufo 0.42.0, silentchuck, 15:46 à 18:30, thinking medium,
  high pour Qwen4 ; `GUFO_DATA/resultats/qualite/2026-12-13-154600`) :
  corrections 15/15 pour chaque modèle, Q4 le plus rapide (médianes
  cumulées 355 s, Q8 446 s, Flash-Next 494 s) ; revue, défauts connus
  trouvés sur 6 : Q4 3, 5, 2 ; Q8 3, 4, 3 ; Flash-Next 5, 2, 5,5 (900 s en
  médiane contre 262 s pour le Q4). Service d'usage réel relancé à la fin
  (Flash-Next préchargé).
- **Faux négatif** : Flash-Next noté FAIL sur `etiquette` (essai 3) par le
  test `update-fork` de l'arbre f340b3a^, sorti en SIGPIPE (141) ; sa
  correction passe 5 fois sur 5 relancée sur la même copie. Compté réussi ;
  `PASS_RELANCE` ajouté (01da272).
- **Pendant la campagne** : `ORDRE=modele` (f50b0f8), demandé par
  l'utilisateur. Coût mesuré des changements de modèle en alterné : 12 à
  45 s chacun (Flash-Next vers Q8 le plus long), environ 14 % d'un essai.
  Silentchuck mis à jour seulement après la campagne (pas de `git pull`
  sous un script en cours).
- **Notation des revues** : agy, sur les 9 revues anonymisées sans la clé,
  avec vérification de chaque constat par `git show 0c9c849` ; anonymat
  levé ensuite.

## Release v0.42.0 (12/12/2026) : Qwen4 plus rapide, son Q8 servi à côté du Q4, essai de la musique YuE2

Montée décidée le 12/12/2026 (choix de l'utilisateur). Aucun poids changé
(arbres git) ; `serve llm --help` ne change que par les options LoRA
(`--lora`, `--lora-scaled`, `--lora-init-without-apply`, non posées) et la
description de `--mtp-model` (#1853). Lecture de la release dans
`docs/GUFO.md` (« Versions : synthèse »).

- **Incident du cache d'images de silentchuck** : le premier
  `--setup image` échoue (« input/output error » sur une couche déjà en
  cache). Le noyau signalait depuis le 08/12 18:28 (le `--setup image` de
  la 0.41.0) des `fs-verity : FILE CORRUPTED` sur 6 fichiers, tous des blobs
  du stockage de containerd : des blocs relus à zéro (hash `ad7facb2…` de
  4 Kio de zéros). `btrfs scrub` propre (683,5 Gio, aucune erreur) : le
  disque relit ce qu'il a écrit, ce sont les blobs qui ont été écrits avec
  des trous. Réparé par `ctr -n moby content rm` des 6 blobs (sudo), puis
  pull ; le pull en signale 3 autres, dans les anciennes images, supprimées
  (gufo-runtime 0.28.1 à 0.40.0, choix de l'utilisateur ; 0.41.0 gardée
  pour revenir en arrière). `docker save` de toutes les images restantes :
  plus aucune corruption.
- **Remesure** (`remesure.sh qwen4 flashnext`, valeurs moteur) :
  - Qwen4 Q4 : justesse OK ; prefill 3 446 t/s à 52k (3 312, +4 %) ; décode
    en code 198 à 200, en prose 148 à 161 ; 54 518 Mio ; chargement 28,8 s ;
    agentique 16/16, **134,1 t/s** (126,2, +6 %), acceptance 70,6 %, 13,8 s
    par passe.
  - Flash-Next : justesse OK ; prefill 1 902 t/s à 52k ; décode en code 107
    à 110, en prose 86 à 91 ; 110 082 Mio ; agentique **15/16** : une boucle
    sur `creation` (passe 3, 398 appels identiques de
    `node -e 'console.log((2+4)/2)'` après une erreur sur la médiane,
    garde-temps de 300 s, forme de #388 ; 484 requêtes). Seconde série le
    même jour (`GUFO_DATA/resultats/agentic/flashnext-serie2-2026-12-12`) :
    **16/16**, 83,1 t/s (76,9, +8 %), acceptance 87,2 %, 18,9 s par passe :
    incident isolé, pas une régression.
  - Le détail par requête de `agentic.sh` (« prompt 0 tok … décode 0.0
    t/s ») est à zéro dans les deux versions : les chiffres sont ceux de
    `journal.py`.
- **Qwen4 en Q8 (UD-Q8_K_XL) servi à côté du Q4** (choix de l'utilisateur,
  `qwen4-35b-a3b-q8`, `--setup qwen4q8`, 63,4 Go en 9 min). A/B au même
  banc (yaml copié, `GUFO_DATA/resultats/agentic/ab-qwen4-q8-2026-12-12`) :
  justesse OK ; prefill 2 953 t/s à 52k (-14 %) ; décode en code 143 à 151
  (-26 %), en prose 105 à 114 (-29 %) ; agentique 16/16, 99,8 t/s (-26 %),
  20,1 s par passe (+46 %) ; 66 331 Mio ; chargement 36,9 s. Environ 0,74×
  le Q4, loin du « deux fois moins rapide » annoncé par gufo le 07/12 (avant
  #1937).
- **Usage réel Q4 contre Q8** (`pi` 1.6.0 sur dev-box, configuration isolée
  sur `silentchuck:8009`, modèle chargé avant chaque essai ; décode lu dans
  le journal du conteneur) :

  | Tâche | Q4 | Q8 |
  |---|---|---|
  | CLI Rust `tally` (std seule, tests unitaires et d'intégration) | 32 s, 10 requêtes, 134 t/s, `cargo test` OK | 43 s, 11 requêtes, 100 t/s, `cargo test` OK |
  | Revue du commit 0c9c849 (DeepSeek V4.1) | 42 s, 7 requêtes, contexte jusqu'à 55k, 98 t/s | 226 s, 57 requêtes, contexte jusqu'à 102k, 68 t/s |

  Revue : le Q8 a reconstruit le dépôt au commit, relancé les tests et
  trouvé deux vrais défauts (l'entrée du 09/12 absente de ce journal, le
  commentaire « contexte natif » de l'en-tête du yaml ; corrigés le jour
  même) ; le Q4 a lu les fichiers actuels au lieu du commit (constat
  principal faux). Un seul essai par tâche : un indice, pas une preuve.
  Les deux restent servis, au choix par le champ `model`.
- **Transcription** (Qwen3-ASR, service en marche, Flash-Next chargé) : une
  note M4A (AAC) passe directement, même texte que le WAV ; un clip de
  10,6 s envoyé 4 fois en même temps prend 1,16 s contre 3,42 s à la suite
  (2,9×), 8 fois 1,80 s contre 6,82 s (3,8×) ; GTT +0,2 Gio pendant le lot,
  revenue au repos ensuite.
- **Musique YuE2** (#1233, PR ouverte, `feat/music-yue2` 722b3529) :
  construite par `nix build .#default` dans un conteneur Nix jetable (chaîne
  de gufo.cachix.org, ~20 min), sans toucher au service. `gufo model
  install yue2-3b` refuse le manifeste (« two files at .gitattributes ») ;
  poids pris à la main aux révisions du manifeste (sha256 vérifié), rangés
  dans `GUFO_DATA/yue2/models` (7,3 Go, gardés ; binaire et sources
  supprimés). Deux chansons, Flash-Next chargé à côté : l'exemple City Pop
  du modèle, 214 s d'audio en 187 s (composition 31 s, sémantique 75 s,
  acoustique 77 s), et des paroles françaises écrites ici, 176 s en 149 s ;
  48 kHz stéréo. Jugées convaincantes à l'écoute par l'utilisateur, français
  compris. Commentaire publié sur #1233 le 12/12/2026 (bug du manifeste,
  temps, écoute ; issuecomment-7655425735).
- **Tickets clos retirés du suivi le 12/12/2026** :
  - **#1810 (`dmtp`)** : fermé sans suite le 11/12 par francescobozzo, non
    mergé ; réimplémenté sur main, `dmtp` reste derrière DFlash2 à tout nombre
    d'utilisateurs (Qwen4 UD-Q4_K_XL : 124,6 contre 134,3 t/s à 1, 217,3
    contre 228,2 à 8, -5 à -10 %, 3,87 contre 3,95 tokens acceptés par cycle
    et +1,7 ms par cycle).
  - **#1066 (capacités d'extension / upscale Real-ESRGAN)** : fermé le 11/12,
    livré en 0.42.0 (#1832) sous forme de modalités expérimentales
    `frame-postprocess`, `audio-generation` et `object-generation` ;
    `upscale-gufo-extension` 0.2.0 publiée le 11/12 (1920×1088 en 92 ms sur
    gfx1151), notée sans essai (choix de l'utilisateur du 12/12).

## DeepSeek V4.1 Flash ajouté et mesuré (09/12/2026), sur gufo 0.41.0

Ajouté le 09/12/2026 à la demande de l'utilisateur, qui revient sur le refus
du 08/12 (entrée suivante, « non repris ») ; entrée écrite le 12/12/2026,
quand une revue de code l'a trouvée manquante (le journal disait encore
« non repris »). Commits 0c9c849 (ajout) et 939d002 (mesure, plafond).

- **Ajout** (`deepseek-v4.1-flash`, nom court `deepseek`) : « gufo model
  install deepseek41 » (`--setup deepseek`, aussi dans `all`), Unsloth
  dfcee0ec UD-IQ2_XXS en 6 shards dont la table Engram Q5_K (126 Gio, lue
  sur le SSD), DSpark Q2_K/Q4_K de Lucebox ba58445f, mmproj BF16 ; 306,4 Go
  téléchargés sur silentchuck. Groupe « gros », contexte 262144, une
  session (`GUFO_SESSIONS_DEEPSEEK`, défaut 1), `--speculative dspark`,
  `--think off`, cache disque dédié. La dorsale (154 Gio) ne tient pas en
  128 Gio : experts routés lus sur le SSD dans un cache plafonné par
  `--expert-cache-bytes` (80 Gio à l'ajout, provisoire) pour laisser voix
  et transcription. Cas gufo `deepseek` des bancs = V4.1 ; le cas llama
  `deepseek` reste la V4 du service.
- **Mesure** (silentchuck, 80 Gio) : justesse OK (sanity, aiguilles à 5k et
  42k, cache au tour 2 100 %) ; décode `--bench` 26,0 à 26,6 t/s, prefill
  1 172 t/s à 42k ; agentique 16/16, 24,5 t/s, acceptance 93,6 %, ~80 s par
  passe.
- **A/B du plafond** (`remesure.sh` complet par variante,
  `GUFO_DATA/resultats/ab-ds41-cache-2026-12-09`) : 90 Gio donne un décode
  agentique de 29,4 t/s contre 21,9 à 24,5 (+20 à +34 %), 61,5 s par passe
  contre ~82, 118 427 Mio contre ~108 900 ; lecture SSD égale (~2,4 Go/s),
  décode limité par la latence du SSD. **90 Gio retenus** (choix de
  l'utilisateur) ; ils ne laissent que ~9 Gio, cohabitation avec voix et
  transcription non vérifiée.

## Release v0.41.0 (08/12/2026) : Qwen4 en DFlash2 avec la nouvelle tête MTP, DeepSeek V4 Flash retiré

Montée décidée le 08/12/2026 (choix de l'utilisateur ; attendue depuis le
07/12, quand Qwen a publié une nouvelle tête MTP de Qwen4-35B-A3B qu'aucune
version de gufo n'acceptait encore : la 0.40.0 épinglait Unsloth 85a51187 par
SHA-256, la greffe `graft_mtp.py` d'Unsloth et l'image `edge` ont été
écartées).

- **Qwen4-35B-A3B** : Unsloth 400b9113 (shard 1 changé, `df7f699d…` ; shard 2
  et mmproj inchangés), annoncé par Unsloth à 3,07 tokens acceptés par
  brouillon contre 2,51. Drafter **DFlash2** de RadixArk converti par gufo
  (`gufo-org/Qwen4-35B-A3B-DFlash2-GGUF` 66d7eb47, Q4_K_M, 240 Mo, #1660,
  #1755), choisi sans A/B par l'utilisateur sur les chiffres de gufo (135
  contre 125 t/s pour un utilisateur avec la nouvelle tête, MTP devant sur
  les longs documents à résumer). Plus #1712, #1754, #1631 (décode et
  prefill +2 % selon gufo), #1770 (écrasement mémoire qui cassait le MTP
  vers 125k tokens), #1763 (RoPE au-delà de la position 131 072).
- **DeepSeek V4 Flash retiré** (#1715, cassant). gufo propose à la place
  DeepSeek V4.1 Flash (`deepseek41` : UD-IQ2_XXS d'Unsloth dfcee0ec, 285 Go
  dont 126 Go de table Engram, experts lus sur le SSD faute de tenir en
  128 Gio, DSpark de Lucebox ; annoncé 1 072 t/s de prefill, 26 t/s de
  décode en DSpark) : non repris, choix de l'utilisateur. Le modèle
  `deepseek-v4-flash` sort de la configuration llama-swap, du `--setup`
  (`deepseek`), des noms de `--start` et des cas gufo des bancs ; les cas
  `deepseek` du service restent. Fichiers laissés sur silentchuck
  (`~/models/gufo/models/deepseek4`, 92,7 Go, et
  `GUFO_CACHE/deepseek-v4-flash`) jusqu'à un nettoyage, fait le soir même
  sur accord de l'utilisateur : `gufo model remove deepseek4` (accepté
  par la 0.41.0 bien qu'aucune extension ne le propose plus ; blobs de
  330 à 244 Go, avec l'ancien shard 1 de Qwen4 libéré par
  `model update`), dossier de cache (13 Go) et verrous HF supprimés.
- Options : `--cache-ram-reserve-bytes` (#1736, défaut 4 Gio inchangé, non
  posé) ; `--expert-cache-bytes` et `--stream-experts` (DeepSeek V4.1 seul).
  Aucun autre défaut changé (`--help` des deux images comparés).

Bloc retiré de `runtime/gufo/gufo-llama-swap.yaml`, verbatim, à recopier
pour remettre la section (avec ses chiffres d'alors : la 0.41.0 n'accepte
plus ces fichiers) :

```yaml
  # DeepSeek V4 Flash : seule quant acceptée par gufo, IQ2XXS d'antirez +
  # support DSpark (--setup deepseek, « gufo model install deepseek4 »
  # depuis le 17/11/2026, MODELS_BASE/gufo/models/deepseek4 ; l'UD-IQ3_XXS du parc est
  # refusé). Plus légère que celle du service : un comptage raté à 26k tokens
  # le 24/09/2026, justesse à surveiller. 16/16 en boucle agentique pi.
  # --think off : la 0.2.0 le fait raisonner par défaut (effort high, sans
  # budget, là où la section du service plafonne à 6 144 tokens). Mesuré le
  # 29/09/2026 en boucle agentique pi : 128,7 s par passe contre 90 s sans
  # raisonnement le 24/09 (et 116 s pour le service), 61 % de tokens générés
  # en plus ; retour au comportement d'avant la 0.2.0 (docs/HISTORIQUE-GUFO.md,
  # release v0.2.0). Un client peut réactiver le raisonnement par requête.
  "deepseek-v4-flash":
    name: "DeepSeek V4 Flash (gufo, IQ2XXS antirez, DSpark)"
    cmd: >-
      ${gufo} --served-model-name deepseek-v4-flash --context 262144 --sessions ${env.GUFO_SESSIONS}
      --cache-disk ${env.GUFO_CACHE}/deepseek-v4-flash --cache-disk-bytes 17179869184
      --model ${env.MODELS_BASE}/gufo/models/deepseek4/DeepSeek-V4-Flash-IQ2XXS-w2Q2K-AProjQ8-SExpQ8-OutQ8-chat-v2-imatrix-0731.gguf
      --speculative dspark
      --dspark-model ${env.MODELS_BASE}/gufo/models/deepseek4/DeepSeek-V4-Flash-DSpark-support-0731.gguf
      --think off
    checkEndpoint: /health
    capabilities:
      context: 262144
      in: [text]
      out: [text]
    metadata:
      reasoning_efforts: [none, low, high, max]
```

Commentaire de la macro, retiré du même fichier :

```yaml
  # DeepSeek : aucune macro depuis la 0.2.0 (gufo-org/gufo#282). Profil agentic
  # officiel 0731 de gufo (temp 1,0, top-p 0,95, top-k 0). Avant : temp 1,0,
  # top-k 40, top-p 0,95, min-p 0 (la section du service). --think off posé
  # dans sa ligne de commande (voir le modèle plus bas).
```

Cible retirée de `runtime/gufo/download.sh` :

```bash
    deepseek)
      # deepseek4 (extension deepseek_v4_flash) : IQ2XXS antirez 1cd7b564,
      # DSpark e7f04037. Repris : les anciens fichiers à la racine de
      # MODELS_BASE/gufo (avant le 17/11/2026).
      gufo_model deepseek4 "$DL/DeepSeek-V4-Flash-IQ2XXS-w2Q2K-AProjQ8-SExpQ8-OutQ8-chat-v2-imatrix-0731.gguf" \
        "$DL/DeepSeek-V4-Flash-DSpark-support-0731.gguf" ;;
```

**Remesure** (silentchuck, `remesure.sh flashnext inkling qwen4`, 18:42 à
18:56, journaux dans `resultats/agentic/2026-12-08-1842-0.41.0/`), une
série, 16/16 partout, pas de boucle, sanity OK, aucun `capture_refused` ni
refus de staging, valeurs moteur, contre la 0.40.0 (entre parenthèses).
**Qwen4** (DFlash2 et nouvelle tête, contre MTP et ancienne tête) :
aiguilles à 6,5k et 52k justes, cache au tour 2 100 % ; prefill à 52k
3 312 t/s (2 992), soit +11 %, à 6,5k 3 256 à 3 282 (3 001 à 3 011), court
3 216 à 3 283 (2 643 à 3 009) ; décode en code 196,5 à 198,8 (132,6 à
136,7), soit +45 %, en prose 150,6 à 156,1 (94,9 à 96,8), soit +59 % ;
mémoire 53 004 Mio (51 906), chargement 24,0 s (32,9) ; agentique 126,2
t/s (90,8), soit +39 %, acceptance 78,3 % (59,7), 46,4 s (68,3), soit
-32 %, pour 4 721 tokens générés (5 239), reprise 93,1 %. **Flash-Next** :
prefill à 52k 1 879 t/s (1 866), court 1 691 à 1 700 (1 663 à 1 672),
décode en code 109,3 à 109,4 (103,0 à 111,0) ; mémoire 109 126 Mio
(109 683) ; chargement 113,2 s (85,9), sans doute avec la construction de
l'image du routeur, premier lancement après la montée ; agentique 76,9 t/s
(82,4), acceptance 85,2 % (84,9), 63,3 s (66,6) pour 3 757 tokens générés
(4 293) : temps mur meilleur, débit moindre sur des réponses plus
courtes, pas une régression. **Inkling** : prefill à 39k 2 525 t/s
(2 518), court 2 534 à 2 653 (2 515 à 2 646), décode en prose 79,0 à 79,8
(80,4 à 82,7), en code 126 à 139 (103 à 133) ; mémoire 51 276 Mio
(51 553), chargement 22,3 s (20,8) ; agentique 88,9 t/s (82,9),
acceptance 76,1 % (75,0), 93,8 s (137,4) pour 7 397 tokens générés
(10 099, dont le contournement par `sed` de la 0.40.0) ; aiguilles et
`cache_t2` toujours KO « dans la réflexion seule » (budget de 60 tokens,
comme en 0.39.0 et 0.40.0). Service relancé : Flash-Next préchargé,
`/v1/models` sans `deepseek-v4-flash`.

**Usage réel Qwen4** (silentchuck, 08/12/2026, 234 requêtes d'une session
agentique sur 5 h, journal de `gufo-8009`, contexte de 6k à 344k) : décode
**88 t/s en médiane par requête** (moyenne 94, 78 % sous 100 t/s), 101 t/s
pondéré par le temps de génération. Les 126,2 t/s du banc ne valent qu'à
contexte court. Acceptance 77 %, comme au banc ; 3,4 à 3,8 tokens par étape
contre 4,46 dans `BENCHMARKS.md` amont (glouton, 134,6 t/s) à cause de
l'échantillonnage (temp 0,7, presence 1,5). Durée d'une étape : 33,6 ms sous
64k, 35,1 ms de 64k à 256k, 39,1 ms au-delà (+16 %). Requêtes de moins de 100
tokens : 81 t/s en médiane. Cache : 233 requêtes sur 234 en mémoire. Rien à
régler côté configuration.

## Release v0.40.0 (04/12/2026), montée le 04/12 : Flash-Next en DFlash2, Qwen4-35B-A3B ajouté

Image `37f2000`. Flash-Next : drafter DFlash2 d'incoai (#1550,
`incoai/Qwen3.8-Flash-Next-DFlash2-GGUF` `4f5a39be`, 362 Mo), **adopté** à la
place de la tête MTP sans banc A/B (choix de l'utilisateur ; `--component
dflash` dans `download.sh`) ; copie gloutonne prolongée (#1601), correctifs de
l'executor (#1596, #1607). **Qwen4-35B-A3B ajouté** à l'essai (#1614,
`qwen4-35b-a3b`, `--setup qwen4`, MTP intégré au GGUF, 37,1 Go). Inkling :
prefill en tuiles de 256 tokens (#1589), DSpark retiré (#1573). Cache :
#1605, #1576, #1593. CLI réécrite avec clap (#1590, options identiques).

Remesure sur silentchuck (`remesure.sh flashnext inkling qwen4`, 21:06 à
21:24, `resultats/agentic/2026-12-04-2106-0.40.0/`), 16/16 partout, sanity OK,
aucun `capture_refused`, contre Flash-Next en 0.38.1 (MTP) et Inkling en
0.39.0 :

- **Flash-Next** : prefill à 52k 1 866 t/s (1 816), court 1 663 à 1 672
  (1 625 à 1 640), décode en code 103,0 à 111,0 (101,4 à 104,1, +5 %),
  réponses de 8 tokens après 6,5k/52k 45,8 à 48,8 (93,5 à 96,6 : le drafter ne
  voit que les 2 048 dernières positions) ; mémoire 109 683 Mio (110 755),
  chargement 85,9 s (103,4), cache froid (3 ratés, reprise 93,3 %), agentique
  82,4 t/s (75,7, +9 %), acceptance 84,9 % (95,2 en MTP), 66,6 s (63,1) pour
  4 293 tokens générés (3 870).
- **Inkling** : prefill à 39k 2 518 t/s (2 068), à 4,9k 2 828 à 2 842 (2 238 à
  2 244), court 2 515 à 2 646 (+20 à +26 %), décode en prose 80,4 à 82,7, en
  code 103 à 133, long contexte 58,6 (55,7) ; mémoire 51 553 Mio (49 490),
  chargement 20,8 s (26,3), cache froid, agentique 82,9 t/s (87,1), acceptance
  75,0 %, 137,4 s (91,8) pour 10 099 tokens générés (dont 43,8 s sur un `edit`
  contourné par `sed`). Aiguilles et `cache_t2` KO « dans la réflexion seule »
  (60 tokens insuffisants pour sa réflexion niveau 0).
- **Qwen4** : sanity OK, aiguilles à 6,5k et 52k justes, cache au tour 2 100 % ;
  prefill à 52k 2 992 t/s, à 6,5k 3 001 à 3 011, court 2 643 à 3 009 ; décode
  en code 132,6 à 136,7, en prose 94,9 à 96,8 ; mémoire 51 906 Mio, chargement
  32,9 s ; agentique 16/16, 90,8 t/s, acceptance 59,7 %, 68,3 s, reprise
  93,0 % (cache froid).

## Release v0.39.0 (02/12/2026), montée le 02/12 : Inkling en DFlash2

Image `ca42c17`. Inkling 2 Mini : drafter DFlash2 d'incoai (#1527, Q4_K_M,
300 Mo) **adopté** à la place de DSpark (choix de l'utilisateur). Correctifs
cache (#1549, #1551, #1472) et serveur (#1486, #1465), CLI/client HTTP Rust.
`--help` de `serve llm` identique.

Inkling seul remesuré sur silentchuck, 16/16, sanity OK, aucun
`capture_refused`, contre la 0.38.1 : prefill à 39k 2 068 t/s (2 054), à 4,9k
2 238 à 2 244 (2 187 à 2 214), court 2 098 à 2 204 ; décode en prose 80,6 à
83,6 (71,6 à 73,0, +14 %), en code 105,8 à 131,2 (109,3 à 118,1), en contexte
long 55,7 (60,0, -7 %) ; mémoire 49 490 Mio (48 883), chargement 26,3 s
(19,5), cache froid (3 ratés, reprise 93,1 %), agentique 87,1 t/s (78,5,
+11 %), acceptance 76,4 % (81,2), 91,8 s (113,0) pour 6 982 tokens générés
(7 881).

## Release v0.38.1 (30/11/2026), montée (0.38.0 comprise) : décode solo Flash-Next, prefill 27B +7 %

Image `512920a`. Flash-Next : décode d'une requête seule accéléré (#1459,
#1433, #1453). Inkling : prefill par passes de 4 096 (#1415), DSpark (#1500),
#1427, #1451, #1528. Correctifs cache disque (#1444 à #1490),
`event=capture_refused` journalisé. `--help` de `serve llm` identique ; aucun
réglage changé.

27B, Flash-Next et Inkling remesurés sur silentchuck, 16/16, sanity OK :

- **27B** : prefill à 52k 530,2 t/s (494,6), à 6,5k 596 à 597 (555 à 556),
  court 548 à 559 (511 à 525, +7 %, non annoncé), décode en code 69,3 à 70,7,
  mémoire 59 437 Mio, chargement 28,6 s, cache chaud (reprise 98,9 %),
  agentique 46,7 t/s (48,0), acceptance 70,5 %, 103,3 s (109,9).
- **Flash-Next** : prefill à 52k 1 816 t/s (1 810), court 1 628 à 1 643,
  décode en code 101,6 à 104,1 (94,7 à 99,0), en prose 97 à 101 (92 à 96),
  mémoire 110 755 Mio, chargement 103,4 s, cache froid (reprise 93,2 %),
  agentique 76,9 t/s (64,4), acceptance 91,7 %, 61,7 s (75,9).
- **Inkling** (contre `--reasoning-budget 512` du 26/11) : prefill à 52k
  2 054 t/s (1 886), court 2 074 à 2 187, décode en code 109 à 118, contexte
  long 60,0 (53,0), mémoire 48 883 Mio, chargement 19,5 s, cache froid
  (reprise 93,0 %), agentique 78,5 t/s (74,3), acceptance 81,2 %, 113,0 s
  (93,4) pour 7 881 tokens générés (6 139).

## Flash-Next seul à 3 sessions, le 27B, DeepSeek et Inkling à 2 ; omp et ses sous-agents restent sur Flash-Next (26/11/2026)

Test demandé par l'utilisateur, sur le modèle de celui de Flash-Next de la
veille : une tâche omp d'audit doc / code à trois sous-agents parallèles
(copie jetable du dépôt), omp entièrement sur Inkling (fil principal `high`,
sous-agents `medium`, `task.maxConcurrency` 3), Inkling à 3 sessions et
524 288 de contexte, suivi par le journal de gufo et les stats du proxy.

- Phase des sous-agents (26 min, 226 requêtes) : 97,9 % du prompt repris,
  durée médiane 11,4 s, p90 48 s, attente médiane 0,6 s (21 requêtes à plus
  de 10 s, jusqu'à 278 s : le fil principal fait une quatrième requête).
  Décode à 15,1 t/s par requête à `batch_width` 3 (13,2 au-delà de 80k de
  contexte, 11 vers 140k), 32,6 t/s au total ; seul, 40 à 68 t/s. Les
  188 t/s à 8 utilisateurs de gufo (BENCHMARKS.md) sont mesurés à 4k de
  contexte : à 100k et plus, chaque pas relit l'état des trois sessions.
- Fil principal ensuite (30 min, 405 requêtes, 99,5 % repris) : monté à
  446k tokens avant sa compaction (omp compacte près du contexte annoncé),
  362 `grep`/`sed` aux motifs répétés sans écrire la synthèse ; arrêté.
  Aucune erreur, RAM disponible de 79 à 30 Gio.
- Inkling passe à 2 sessions (choix de l'utilisateur), puis le même soir
  le 27B et DeepSeek aussi : la troisième session ne sert qu'aux sous-agents
  d'omp, qui tournent sur Flash-Next. `--sessions` sort de la macro `gufo`
  et se pose par modèle : `GUFO_SESSIONS` passe à 2 (27B, DeepSeek,
  Inkling), `GUFO_SESSIONS_FLASHNEXT` garde 3 à Flash-Next (un premier
  commit avait mis Inkling seul à part, `GUFO_SESSIONS_INKLING`, retirée) ;
  les bancs posent les deux à `SESSIONS`. Vaut après `--restart` ; les
  caches disques du 27B, de DeepSeek et d'Inkling se reremplissent, pas
  celui de Flash-Next.
- omp revient sur Flash-Next (`maxConcurrency` 2) et compacte ses
  sous-agents à 96 000 tokens (`task.agentCompactionThresholdOverrides`,
  entier exigé). Inkling et Flash-Next sont dans le même groupe exclusif :
  pas de fil principal sur l'un et de sous-agents sur l'autre. La même
  tâche sur Flash-Next, lancée ensuite, a été arrêtée à la demande avant la
  fin : pas de comparaison à tâche identique.

## Release v0.37.0 (25/11/2026), montée le 26/11/2026, Inkling 2 Mini ajouté et mesuré, 27B et Flash-Next remesurés sur silentchuck

Montée demandée par l'utilisateur pour Inkling 2 Mini (gufo-org/gufo#1340,
premier modèle de gufo hors Qwen et DeepSeek), machine libre (aucune requête
depuis trois heures, 00:28). Image épinglée en `gufo-runtime:0.37.0`
(`684b716`), digest `9548e9946c18`. `remesure.sh 27b flashnext` de 00:31 à
00:48 (`remesure.log` de `~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-11-26-0.37.0/` (`avant/` = les séries de la 0.36.0
du 23/11). Justesse d'abord : `sanity` et aiguilles justes sur les deux
modèles. 16/16 partout, pas de boucle. DeepSeek non remesuré. Inkling
installé sans mesure au choix de l'utilisateur, puis vérifié à sa demande le
même jour (`remesure.sh inkling`, 06:56 à 07:03, `remesure-inkling.log`).

Changements lus :

- **Inkling 2 Mini, #1340** : MoE 26B de Thinking Machines (3,4B actifs,
  12 couches parcourues trois fois), texte et images, DSpark avec le drafter
  du checkpoint ; seule révision Unsloth `8078d149`. Accélérations déjà dans
  la release : DSpark en lot et échantillonné (#1403), encodeur d'images 2 à
  2,5 fois plus rapide (#1401). Chiffres annoncés (BENCHMARKS.md amont, avant
  #1403) : prefill 1 916 t/s à vide, 1 219 à 64k ; décode 47,4 t/s, DSpark
  59,1 (43,1 à 64k) ; ~28 à 30 Gio ; prêt en 4,7 s. Accueil du 20/11 : à
  égalité avec Qwen3.8-27B à l'indice d'Artificial Analysis pour un coût par
  tâche six fois moindre, devant lui sur le code agentique selon le
  fabricant, derrière sur le rappel factuel (non-hallucination 63,4 % contre
  71,4 %) ; Vals le classe 38e sur 43 et signale des boucles de raisonnement
  en débogage.
- **Serveur HTTP en Rust, #1366** (cassant) : tokio et hyper au lieu du
  transport C++, contrats gardés (`--max-connections`, 120 s sans progrès,
  pings SSE, limites WebSocket) ; noms d'en-têtes en casse titre, tailles de
  morceaux en hexadécimal majuscule. Requêtes et réponses de chat décodées
  et encodées en Rust (#1380, #1398, #1381), protocole Realtime de la voix
  aussi (#1395).
- **Outils** : grammaire bornée sur les schémas récursifs (#1388, #1387,
  grammaires identiques à l'octet sur 750 schémas), alternatives `required`
  respectées (#1343).
- **Flash-Next, #1397** : la tête de brouillon MTP Q4_K arrondit pareil seule
  et en lot ; ses brouillons ne dépendent plus du nombre de sessions qui
  décodent ensemble. Couches réorganisées en étapes surchargeables (#1364,
  #1372), sans effet attendu.
- **Qwen** : copies des instantanés coupées aux frontières du mappage KV
  (#1368), jeton différé avancé avant un pas de décode multi-tokens (#1369).
- **Hors de notre parc** : experts MoE lus depuis le disque dans un cache
  borné (#1318, extensions), PNG encodés en Rust (#1390, cassant ;
  fichiers 3 à 16 % plus petits), paquet Debian par `apt.gufo.blog`.

`--help` de `serve llm` des deux images comparé sur silentchuck : identique à
l'octet. Doc de réglage (`docs/cli.md`, `server.md`, `cache.md`) : rien pour
nos options. `models.lock.json` du 27B, de Flash-Next, de DeepSeek, de la
transcription et de Qwen-Image identiques entre les deux tags : aucun poids
à reprendre. Aucun réglage changé.

Inkling ajouté (`inkling-2-mini`, `--setup inkling`, `--start inkling`) :
groupe « gros », DSpark et mmproj, `--think off` comme les Qwen (le modèle
écrit encore une courte réflexion, gufo traduisant « off » par le niveau 0
du template), contexte ramené à 262144, cache disque dans
`GUFO_CACHE/inkling-2-mini`, 3 sessions par la macro commune. Téléchargé sur
silentchuck en 174 s (18,78 Go, `gufo model install`). Publié par
`/v1/models` après la série.

Lecture (entre parenthèses, la 0.36.0) :

- **27B** : prefill à 52k 494,5 t/s (494,1), à 6,5k 554,2 à 554,9 (553,3 à
  554,9), court 509,2 à 524,2 (508,5 à 522,0). Décode en prose 50,3 à
  53,3 t/s (46,1 à 57,0), en code 69,0 à 70,5 (69,1 à 70,6). Cache au tour 2
  à 100 %. Mémoire 59 762 Mio (59 977), chargement 39,7 s (33,4). Cache
  disque chaud, celui de la série du 23/11 : 4 reprises disque, aucun raté,
  reprise 98,6 % (93,5), prefill 9 s (17). Décode agentique 48,0 t/s
  (47,3), acceptance 71,0 % (70,2), premier token 327 ms (321), 16 scénarios
  en 109,9 s (111,0). 55 points de reprise écrits (56), 51 refus `min_step`
  (53), 49 évictions `reason=admission` (44).
- **Flash-Next** : prefill à 52k 1 810 t/s (1 810), à 6,5k 1 491 et 1 798
  (1 603 à 1 687), court 1 608 à 1 626 hors première passe (1 592 à 1 615),
  première passe lente comme d'habitude (1 258). Décode en code 94,6 à
  98,9 t/s (95,9 à 98,4). La passe 2 de `bench` (prose) décode à 52,5 t/s :
  réponse échantillonnée moins prévisible, acceptance 61,3 % contre 96,6 %
  à la passe 1 (journal de gufo), pas le moteur ; le `?` de `bench` est
  habituel sur Flash-Next (réponse courte sans `class Inventory`, déjà en
  0.35.0 et 0.36.0). Mémoire 108 897 Mio (108 526), chargement 108,4 s
  (115,4). Cache disque encore froid : 3 ratés `no_compatible_boundary`,
  aucune reprise disque, reprise 93,1 % (93,5). Décode agentique 64,4 t/s
  (70,5) pour 3 940 tokens générés (4 167), acceptance 91,7 % (91,4),
  premier token 138 ms (150), 16 scénarios en 75,9 s (74,1), soit +2,4 % :
  dans la variance d'une série (63,7 t/s en 0.35.0). 43 points de reprise
  écrits (58), 51 refus `min_step` (51), 16 évictions `reason=admission`
  (39).
- **Inkling** (première mesure ici) : `sanity` juste, aiguilles retrouvées
  à 4,9k et 39k tokens (le même texte que les 6,5k et 52k des Qwen, découpé par le tokenizer d'Inkling), cache au tour 2 à 100 %. Prefill à 39k 1 880 t/s, à 4,9k
  2 022 à 2 047, court 1 881 à 2 080. Décode en prose 59,8 à 68,1 t/s, en
  code 77,1 à 87,9, 52,3 à 39k. Les `?` de `bench`, `refactor` et
  `cache_t1` ne sont pas des réponses fausses : malgré `--think off` (niveau
  0 du template), la réflexion occupe tout le budget (1 000, 1 500 et 60
  tokens) et aucune réponse n'est écrite. Ces t/s sont donc ceux de la
  réflexion. La doc amont annonce 29 à 345 tokens de réflexion sur des
  prompts courts ; sur nos tâches longues, c'est plus de 1 000. Mémoire
  48 713 Mio, chargement à froid 22,6 s. Boucle agentique : 16/16, réflexion
  courte (41 blocs, médiane 107 caractères, au plus 776), décode 73,7 t/s,
  acceptance 79,7 %, premier token 125 ms, reprise 92,5 % (cache disque
  neuf, 3 ratés `no_compatible_boundary`), 16 scénarios en 118,1 s (27B
  109,9, Flash-Next 75,9) ; la réflexion coûte surtout aux réponses courtes
  (`simple` 1,5 s contre 0,4 et 0,3).
- **Inkling, réflexion plafonnée** (`--reasoning-budget 512`, choix de
  l'utilisateur ; `remesure.sh inkling` de 08:09 à 08:15,
  `remesure-inkling-budget.log`, journaux dans
  `resultats/agentic/2026-11-26-0.37.0-budget512/`). En ligne, plusieurs
  serveurs coupent la réflexion en ouvrant le bloc de réponse dans le prompt.
  gufo le faisait aussi, puis l'a retiré en 0.37.0 (fe3ace13), parce que cela
  faisait écrire les arguments des appels d'outils en texte. Le symptôme est
  décrit dans gufo-org/gufo#1412 ; la PR #1413 le rétablirait hors outils,
  mais le mainteneur la refuse (sous pi, Inkling sans réflexion rate ses
  appels). Le plafond force la fin de la réflexion sans l'interdire. Justesse
  inchangée, et les réponses s'écrivent désormais : `refactor` passe en OK,
  avec un décode en code de 106,7 à 132,1 t/s. `bench` écrit son code mais
  s'arrête à 1 000 tokens avant `class Inventory`, d'où le `?` (comme
  Flash-Next). `cache_t1` (60 tokens, sous le plafond) reste `?`. Prefill
  et mémoire identiques (1 879 t/s à 39k, 48 943 Mio). Boucle agentique :
  16/16, décode 74,3 t/s, acceptance 79,7 %, reprise 98,2 % (cache disque
  chaud), 16 scénarios en 93,4 s (118,1 sans plafond), dont `creation` en
  13,1 s (22,7).
- **Qwen, réflexion plafonnée à 32 768 tokens** (`--reasoning-budget 32768`
  dans la macro `qwen`, 27B et Flash-Next, choix de l'utilisateur). Le
  plafond est sans effet en `--think off` : il vaut pour les requêtes qui
  activent la réflexion à la main, où les Qwen réfléchissent parfois trop ou
  bouclent. 32 768 est la sortie que Qwen conseille avec réflexion.
  `--restart` à 08:20. Contrôle sur Flash-Next, réflexion activée, même
  question : sans plafond par requête, 201 tokens de réflexion puis
  « 25 » ; avec `reasoning_budget_tokens: 100`, la réflexion s'arrête à
  87 tokens, puis la même réponse. Le plafond par requête s'applique, et le
  modèle répond après la coupure.
- **26/11/2026, commentaire sur gufo-org/gufo#1412** (relu et validé par
  l'utilisateur) : nos chiffres d'Inkling. Sans outils, la réflexion du
  niveau 0 dépasse 1 000 tokens sur nos tâches longues ; sous pi, elle reste
  courte. `--reasoning-budget 512` y est proposé comme compromis entre la
  0.37.0 et #1413, avec nos vitesses.

Après la série, Flash-Next relancé en usage réel par `remesure.sh` :
`/v1/models` publie les dix modèles (Inkling compris), une requête avec
`stop` s'arrête au bon endroit (`finish_reason` `stop`, `usage` présent), un
flux SSE se termine par son `usage` et `[DONE]` derrière la nouvelle couche
HTTP. Voix et transcription non revérifiées (protocole Realtime de la voix
réécrit, route WebSocket non exercée).

## Trois sessions pour Flash-Next (25/11/2026)

Demandé par l'utilisateur après une tâche omp à quatre sous-agents servie
lentement par le proxy. À 2 sessions, le fil principal (r219 : 79,6k tokens
de prompt, 12 159 générés en 266 s) occupait une session pendant que les
sous-agents se partageaient l'autre : r236, 98 tokens générés en 239 s,
presque tout en file ; 14 requêtes sur 215 attendaient plus de 10 s en 48 h.
Décode presque intact à deux requêtes simultanées (médianes sur 48 h des
réponses de plus de 300 tokens : 56,2 t/s seul, 53,7 t/s à batch_width 2),
la session de plus est donc du débit en plus.

- `GUFO_SESSIONS` passe de 2 à 3 par défaut (`runtime.sh`, test du `.env`,
  README, `docs/GUFO.md`). Chargement de Flash-Next à 262144 de contexte :
  mémoire GPU 98 234 → 98 978 Mio, RAM disponible 23 433 → 22 306 Mio,
  `state_reserved_mib` 13 780 → 20 670. Le contexte reste à 262144 : la
  session en plus coûte peu, le réduire n'aurait rien libéré d'utile.
- `--cache-ram-bytes` reste non posée : le budget automatique suit les
  sessions (20,7 Gio à 3) et gufo rend la RAM du cache sous pression
  (#1275, 0.36.0). Un plafond de 18 Gio a été envisagé puis écarté le même
  jour : il ne garde que de la marge, au prix de points de reprise, et les
  7 captures refusées en une heure à 2 sessions
  (`frontier_capture_refused reason=std::bad_alloc`, RAM disponible à
  8,3 Gio en charge) sont arrivées avec un budget de 13,8 Gio. À revoir si
  la pression mémoire gêne en usage réel.
- Changer la configuration vide le cache disque de Flash-Next, qui se
  reremplit.
- Côté client : omp limité à 2 sous-agents simultanés (`task.maxConcurrency`)
  et sous-agents en effort `medium`.

## Release v0.36.0 (23/11/2026), montée le jour même, 27B, Flash-Next et DeepSeek remesurés sur silentchuck

Montée demandée par l'utilisateur le 23/11/2026, machine libre, les trois
modèles remesurés (DeepSeek à sa demande). Image épinglée en
`gufo-runtime:0.36.0` (`4a7d8c6`), digest `69a858b08865`.
`remesure.sh 27b flashnext deepseek` de 22:46 à 23:20 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-11-23-0.36.0/` (`avant/` = les séries de la 0.35.0
du 17/11). Justesse d'abord : `sanity` et aiguilles justes sur les trois
modèles. 16/16 partout, pas de boucle.

Changements lus :

- **Flash-Next, #1321 et #1265** : MoE en wave32, WMMA Q8 packed-K16,
  graphes HIP en lot, masques de grammaire gardés sur le GPU ; prompt seul
  en passes de 14K lignes sur une zone de travail transitoire. #1274 : zone
  de prefill large rendue quand le serveur est inactif.
- **Cache par composants** (27B et Flash-Next) : les points de reprise
  gardent les pages de la session au lieu d'une copie, restauration RAM par
  mappage (#1308, #1251, nouvel événement `row_storage`) ; restaurations
  disque lues par huit morceaux en parallèle, tampon interne de 8 Mio au
  lieu de 1 (#1271) ; restauration sur le moteur de copie SDMA à côté des
  décodeurs (#1291, #1299) ; fins de réponse gardées tant que la file
  d'écriture n'est pas pleine (#1283) ; chaque éviction disque journalisée
  (#1253, `disk_entry_evicted`).
- **Mémoire hôte** : #1275 rend de la RAM du cache quand un autre processus
  en prend (`host_pressure_release`, utile à côté de la voix et de la
  transcription) ; #1273 ne soustrait plus deux fois la réserve hôte et
  `CmaFree` (sans effet sur silentchuck, `CmaFree` à 0) ; #1258 : plus de
  sessions que n'en tient la mémoire à contexte plein se la partagent (27B
  et Flash-Next ; non utilisé, 2 sessions).
- **DeepSeek, #1264 et #1295** : KV compressé en mémoire partagée mappée à
  la demande, signes IQ2/IQ3 en SWAR.
- **Serveur** : connexions HTTP/1.1 gardées ouvertes entre requêtes,
  `--max-connections` ne compte plus les connexions inactives (#1332) ;
  étape de chargement dans le corps du 503 (#1298), affichée par llama-swap
  à partir de la v269 (épinglé en v257 ici, `healthCheckTimeout: 300`
  inchangé) ; JPEG décodés en Rust (#1312, cassant : JPEG arithmétiques,
  sans perte ou à marqueur DNL refusés en 400).
- **Hors de notre parc** : FLAC, MP3 et Ogg en transcription (#1259),
  Qwen-Image jusqu'à 4,5 mégapixels (#1330), Loom intégré (#1315).

`--help` de `serve llm` des deux images comparé sur silentchuck : seul le
défaut de `--cache-disk-staging-bytes` change (1 → 8 Mio), option que nous
ne posons plus depuis la 0.30.0. Aucun réglage changé ; `ttl: 60` de la
transcription (#272) gardé, rien dans la release ne le rend inutile (#1268
ne vaut que pour un fournisseur de parole qui déclare sa limite).

Lecture (entre parenthèses, la 0.35.0) :

- **27B** : prefill à 52k 494,1 t/s (492,5), à 6,5k 553,3 à 554,9 (549,1 à
  551,9), court 508,5 à 522,0 (502,3 à 521,7). Décode en prose 46,1 à
  57,0 t/s (47,6 à 56,9), en code 69,1 à 70,6 (68,9 à 70,2). Cache au
  tour 2 à 100 %. Mémoire 59 977 Mio (67 925), soit −7,8 Gio, cohérent avec
  les points de reprise qui gardent les pages de la session (#1308) sans
  être vérifié ; chargement 33,4 s (35,2). Boucle agentique à cache disque
  froid après la montée (points de reprise de la 0.35.0 inutilisables,
  comme Flash-Next à la montée précédente) : 3 ratés
  `no_compatible_boundary` sur les trois premières requêtes, aucune reprise
  disque, reprise 93,5 % (98,9), prefill 17 s (8). **Décode agentique
  47,3 t/s (43,6), soit +8,5 %**, acceptance 70,2 % (71,0), premier token
  321 ms (341), 16 scénarios en 111,0 s (111,7). 56 points de reprise
  écrits (52), 53 refus `min_step` (50), 44 évictions
  `reason=admission` (dossier plein à 16 Gio ; événement nouveau, #1253).
- **Flash-Next** : prefill à 52k 1 810 t/s (1 718), soit +5,4 %, à 6,5k
  1 603 à 1 687 (1 665 à 1 740), court 1 592 à 1 615 hors première passe
  (1 575 à 1 595), première passe lente comme d'habitude (1 328 et 1 406).
  Décode en code 95,9 à 98,4 t/s (96,4 à 97,7). Mémoire 108 526 Mio
  (111 116), chargement 115,4 s (104,3). Cache disque de nouveau froid
  après la montée : 3 ratés `no_compatible_boundary`, aucune reprise
  disque, reprise 93,5 % (93,6). **Décode agentique 70,5 t/s (63,7), soit
  +10,7 %**, au-delà de la variance vue entre deux séries ; acceptance
  91,4 % (92,0), premier token 150 ms (152), 16 scénarios en 74,1 s (76,1).
  58 points de reprise écrits (42), 51 refus `min_step` (47),
  39 évictions `reason=admission`.
- **DeepSeek** : prefill court 436,5 à 442,0 t/s hors première passe (433
  à 443), à 5,3k 461,6 à 463,2, à 42k 461,6 (460,5). Décode en prose 40,0 à
  41,6 t/s (40,4 à 41,8), en code 45,0 à 47,6 (46,4 à 47,3 ; la passe à
  45,0 n'a généré que 496 tokens). Cache au tour 2 à 100 %. Mémoire
  117 478 Mio (113 587), soit +3,8 Gio, peut-être le KV compressé en
  mémoire partagée de #1264, non vérifié ; chargement 159,2 s (127). Cache
  disque chaud : 4 reprises disque, aucun raté, reprise 96,1 % (96,2),
  décode agentique 39,5 t/s (39,1), acceptance 86,7 % (88,1), premier token
  613 ms (623), 16 scénarios en 163,7 s (163,8) ; 50 points de reprise
  écrits (55), 77 refus `min_step` (72), aucune éviction.

Après la série, Flash-Next relancé en usage réel par `remesure.sh` :
`/v1/models` publie les neuf modèles, une requête avec `stop` s'arrête au
bon endroit (`finish_reason` `stop`). Voix et transcription non revérifiées
(aucun changement de leur chemin HTTP dans la release, hors formats
d'entrée de la transcription).

## Téléchargements par gufo model install (17/11/2026), silentchuck migré

Demandé par l'utilisateur après la montée en 0.35.0 (#1203). `download.sh`
installe désormais par `gufo model install <id>`, lancé dans l'image
épinglée, le 27B (`qwen27-q4`), Flash-Next (`flash-next-q4`), DeepSeek
(`deepseek4`), la transcription (`qwen3-asr`) et Qwen-Image
(`qwen-image-2.1`, `qwen-image-2.1-turbo`), dans `MODELS_BASE/gufo/models`.
Les extensions de la 0.35.0 épinglent exactement nos révisions. Restent en
`hf download` les voix (gufo ne les propose pas) et l'encodeur Heretic.

- **Reprise sans téléchargement.** `gufo model install` ne reconnaît pas des
  fichiers déjà en place (essai sur Qwen3-ASR : 4,7 Go retéléchargés en
  44 s). Il range ses fichiers en blobs nommés par leur SHA-256, liés en dur
  dans le dossier du modèle : lier les fichiers existants dans `blobs/` sous
  leur SHA-256 avant l'installation suffit (0 octet téléchargé, même inode
  que le parc). `gufo_model` le fait pour les fichiers qu'on lui désigne,
  `vers_parc` relie les poids partagés au parc de llama-cpp-rocm-strix s'ils
  y manquent.
- **Migration de silentchuck**, de 16:08 à 16:36
  (`~/llm/gufo-test/migration-gufo-model.log`) : transcription, 27B,
  DeepSeek et Flash-Next sans téléchargement (même inode que les anciens
  fichiers et que le parc, 3 liens) ; Qwen-Image et Turbo retéléchargés
  (55,7 Go en 8 min, 115 Mo/s), parce que leurs anciens fichiers se lisaient
  à 4 à 51 Mo/s : jusqu'à 75 868 extents sur le btrfs compressé (zstd:3),
  contre 1 à 2 Go/s pour le reste et pour les fichiers neufs (858 à 2 798
  extents). Leur SHA-256 aurait pris plus d'une heure. Les variantes Heretic
  sont reconstruites sur les nouveaux pipelines. `--restart`, puis chaque
  modèle essayé : 27B, DeepSeek et Flash-Next justes (17 × 23), voix puis
  transcription, édition d'image par Turbo Heretic. Anciens dossiers encore
  là : seuls les deux Qwen-Image (55,7 Go) ne sont pas partagés.
- **fs-verity, fausses alertes du noyau.** 40 « FILE CORRUPTED » ce jour
  (14:24:42 à 14:24:52, pendant le `docker pull` de la 0.35.0 ; 14:41:32,
  build de l'image du routeur au début de la remesure), sur quatre blobs du
  stockage de contenu de containerd (couches d'image, `io.containerd.snapshotter.v1`,
  qui pose fs-verity), pas sur des poids ni sur le cache de gufo (qui
  n'utilise pas fs-verity). Le hash lu est celui d'un bloc de 4 Kio de zéros
  (`ad7facb2…`), aux multiples de 128 Kio (extents compressés de btrfs).
  Relus à 16:37, les quatre blobs ont un SHA-256 conforme à leur nom, et la
  relecture a produit 10 nouvelles alertes : bug connu du noyau 7.2 (silentchuck
  en 7.2.15), btrfs vérifie une page de folio pas encore remplie par la
  lecture anticipée d'un extent compressé, la relecture synchrone réussit
  (projectbluefin/utah#1149 ; correctif dcf8811f63af de Qu Wenruo, dans
  linux-next au moment des sources). Aucune donnée perdue. Rien à voir non
  plus avec le cache froid de Flash-Next après la montée.

## Voix et transcription sur le NPU XDNA (17/11/2026), prototype en 0.35.0 sur silentchuck

Demandé par l'utilisateur après la montée en 0.35.0 (#1216, #1186 :
`gufo serve tts --npu` et `gufo serve asr --npu`). Prototype hors dépôt :
conteneurs `docker run` à part (image 0.35.0, `--device /dev/accel/accel0`,
`--ulimit memlock=-1:-1`, sans `/dev/kfd` ni `/dev/dri`), à côté de
llama-swap, mêmes poids que le service ; rien de versionné n'a changé.
silentchuck a le pilote `amdxdna` et `/dev/accel/accel0` ; l'image embarque
XRT (`xrt-amdxdna-2.26`). Voix `customvoice` (`eric`), réponses WAV (non
diffusées en flux : premier octet = fin de la synthèse), trois répétitions,
écarts sous 1 %.

| Mesure | GPU (service) | NPU |
|---|---|---|
| voix, phrase courte | 2,83 s pour 7,4 s d'audio (×2,6 temps réel) | 4,32 s pour 4,3 s (×1,0) |
| voix, paragraphe | 12,7 s pour 32,2 s (×2,5) | 29,9 s pour 29,4 s (×1,0) |
| transcription, 32 s d'audio | 2,48 s | 5,29 s |
| transcription, 96 s d'audio | 6,69 s | 13,9 s |
| mémoire hôte, voix | +6,0 Gio | +9,3 Gio |
| mémoire hôte, transcription | +5,3 Gio | +9,8 Gio |
| décode du 27B pendant une voix en boucle | 30,2 t/s | 45,1 t/s |
| décode du 27B pendant une transcription en boucle | 20,5 t/s | 44,7 t/s |

Décode du 27B seul : 50,0 t/s (600 tokens, glouton). Justesse : textes
transcrits identiques sur GPU et NPU ; voix NPU juste à la retranscription,
débit de parole plus rapide (moins de pauses, d'où les durées d'audio
différentes). L'amont annonce ×1,4 temps réel pour la voix sur NPU, nous
mesurons ×1,0.

Lecture : sur le NPU, le LLM ne perd plus que 10 % de décode pendant la voix
ou la transcription, au lieu de 40 % et 59 % sur le GPU. En échange, la voix
n'est plus qu'au temps réel (une phrase de 4 s attend 4 s, sans flux), la
transcription est deux fois plus lente (toujours ×7 le temps réel), et
chaque modèle prend 3 à 4,5 Gio d'hôte de plus. **Bloquant avec
Flash-Next** (111 Gio) : la voix NPU échoue au chargement
(`mmap ... Cannot allocate memory` sur un tampon de 1,8 Gio, puis
`DRM_IOCTL_AMDXDNA_CREATE_HWCTX ... err=-12`), et la transcription NPU seule
charge mais laisse 36 Mio disponibles à l'hôte : conteneurs arrêtés aussitôt,
Flash-Next resté prêt. Le NPU ne vaut donc qu'à côté du 27B (68 Gio).

## Release v0.35.0 (17/11/2026), montée le jour même, 27B, Flash-Next et DeepSeek remesurés sur silentchuck

Montée demandée par l'utilisateur le 17/11/2026, machine libre, DeepSeek
remesuré à part (voir plus bas). Image épinglée en `gufo-runtime:0.35.0` (`0260e11`), digest
`99e9b5471b7a`. `remesure.sh 27b flashnext` de 14:41 à 14:58
(`remesure.log` de `~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-11-17-0.35.0/` (`avant/` = la série précédente, à
cache chaud : la seconde série du 12/11 sur la Dynamic 3.1 pour le 27B, la
seconde série de la 0.34.0 pour Flash-Next). Justesse d'abord : `sanity` et
aiguilles justes sur les deux modèles. 16/16 partout, pas de boucle.

Changements lus :

- **Flash-Next, #1209** : les 98 304 premières lignes de la tête de
  brouillon MTP deviennent une copie Q4_K de la tête Q8_0, quantifiée au
  chargement (141,6 Mio de plus). L'amont annonce +2,6 % de décode à C1
  échantillonné, acceptance inchangée, sortie inchangée (vérification
  exacte). Plus #1230 (lignes MTP compactées hors du tampon de norme) et
  #1195 (streams de transfert partagés pour le cache).
- **27B, #1224 et #1185** : points de reprise capturés dans le pas de
  prefill, tuiles KV partagées entre les lignes de vérification. Aucun
  chiffre de bout en bout en amont.
- **Cache disque, #1183** : la règle des 2048 tokens d'écart ne vaut plus
  que pour les points du prompt ; la fin de chaque réponse (frontière
  générée) est capturée au repos et écrite sur disque. L'éviction disque
  n'est plus un LRU global : historique d'une conversation remplacé avant
  la dernière frontière d'une autre, conversations réutilisées protégées,
  historique d'accès persistant (`v2/uses`, compté dans le budget) qui
  survit à un redémarrage propre. Plus #1194, #1196, #1205 (reprise au
  démarrage, écritures concurrentes).
- **Serveur, #1176 (cassant)** : corps multipart analysés selon la RFC 7578,
  strictement. #1207 : `--max-pending 0` répond 429 quand toutes les
  sessions sont prises (non posé ici). #1175 : profil d'ordonnancement
  obligatoire pour les modèles texte, ancien budget de prefill retiré (aucune
  option de notre côté).
- **Hors de notre parc** : vrai CFG, image vers image et éditions à plusieurs
  références pour Qwen-Image (#1212), API A1111 `/sdapi/v1/*` (#1214),
  NPU XDNA (`--npu`, #1216, #1186), `gufo model install` (#1203).

`--help` de `serve llm` des deux images comparé sur silentchuck : seule la
description de `--max-pending` change, aucun défaut. Aucun réglage changé.

Lecture (entre parenthèses, la série précédente) :

- **27B** : prefill à 52k 492,5 t/s (492,7), à 6,5k 549,1 à 551,9 (550,5 à
  552,8), court 502,3 à 521,7 (503,6 à 522,7). Décode en prose 47,6 à
  56,9 t/s (39,7 à 53,5), en code 68,9 à 70,2 (68,7 à 70,1). Cache au
  tour 2 à 100 %. Mémoire 67 925 Mio (64 533), soit +3,3 Gio ; chargement
  35,2 s (14,1, cache de pages chaud ; 22,9 à la montée en 0.34.0). Le budget
  RAM du cache est le même (32 Gio demandés) : la mesure est un `free -m`
  après le banc, qui compte les pages du cache engagées par paliers ; la
  hausse vient vraisemblablement des frontières générées désormais retenues
  (19 publications disque pendant le banc HTTP), non vérifié. Boucle
  agentique, cache disque chaud (la Dynamic 3.1 a traversé la montée) :
  4 reprises disque, aucun raté, reprise 98,9 % (99,0), décode 43,6 t/s
  (43,7), acceptance 71,0 % (71,0), premier token 341 ms (318),
  16 scénarios en 111,7 s (108,0). **52 points de reprise écrits sur
  disque (0)**, 50 refus `min_step` (50) : les fins de réponse de #1183.
- **Flash-Next** : prefill à 52k 1 718 t/s (1 704), à 6,5k 1 665 à 1 740,
  court 1 575 à 1 595 hors première passe (1 634 à 1 643), première passe
  lente comme d'habitude (1 335 et 1 398). Décode en code 96,4 à 97,7 t/s
  (91,9 à 97,1). Mémoire 111 116 Mio (109 998), chargement 104,3 s (89,4).
  Cache disque froid après la montée (manifestes relus, aucun point
  compatible) : 3 ratés `no_compatible_boundary`, aucune reprise disque,
  reprise 93,6 % (98,4). Décode agentique 63,7 t/s (61,6), soit +3,4 %,
  dans l'ordre de #1209 mais à l'intérieur de la variance déjà vue entre
  deux séries (58,0 et 61,6 en 0.34.0) ; acceptance 92,0 % (93,8), premier
  token 152 ms (144), 16 scénarios en 76,1 s (71,7). 42 points de reprise
  écrits (0), 47 refus `min_step` (59).
- **DeepSeek**, remesuré à la demande de l'utilisateur le même jour
  (`remesure.sh deepseek` de 15:16 à 15:30, `remesure-deepseek.log`, mêmes
  dossiers ; entre parenthèses, la 0.31.0 du 06/11, `avant/` = sa série à
  cache chaud) : `sanity` et aiguilles justes, 16/16, pas de boucle.
  Prefill court 433 à 443 t/s hors première passe (431), à 42k 460,5 (459) ;
  décode en prose 40,4 à 41,8 t/s (35,5 à 41,1), en code 46,4 à 47,3
  (44,0 à 44,8, soit +6 %) ; cache au tour 2 à 100 % ; mémoire
  113 587 Mio (113 145), chargement 127 s (153). Cache disque chaud (il a
  traversé les montées depuis la 0.31.0) : aucun raté, 4 reprises disque,
  reprise 96,2 % (96,1), décode agentique 39,1 t/s (36,4), soit +7 %,
  acceptance 88,1 % (88,1), premier token 623 ms (656), 16 scénarios en
  163,8 s (174,5) ; 55 points de reprise écrits (0), 72 refus `min_step`
  (78).

Après la série, par llm-proxy (`http://llmproxy`, modèles `silentchuck/`),
pour le multipart strict de #1176 : voix `customvoice` (`eric`) en 2,6 s,
puis transcription du WAV produit en 0,7 s, texte exact ; édition d'image
par Qwen-Image-2.1-Turbo (512², « petit soleil jaune en haut à droite »)
en 40 s, image juste ; Flash-Next rechargé, réponse avec `stop` correcte.
`GET /v1/audio/voices` répond 404 par le proxy (servi par gufo sous
`/upstream/<modèle>/`) : hors montée, non creusé.

## Qwen3.8-27B UD-Q4_K_XL en Unsloth Dynamic 3.1 (12/11/2026), requalifié sur silentchuck en 0.34.0

Requalification demandée par l'utilisateur le 12/11/2026, après la remesure
de la 0.34.0 sur l'ancien fichier. Unsloth a republié le 27B le 11/11/2026
(révision `ce331efc48d5`, que gufo épingle par #1167) : nouvel
UD-Q4_K_XL de 17 659 407 264 octets (16,45 Gio, contre 17 559 178 144 pour
la Dynamic 3.0 du 19/08/2026), mêmes 866 tenseurs et mêmes formes, d'autres
types de quant (Q5_K 199, Q8_0 119, IQ4_XS 91, Q6_K 50, Q4_K 37, IQ4_NL 9,
Q3_K 1 ; avant Q5_K 191, Q8_0 110, IQ4_XS 70, Q4_K 69, Q6_K 56, IQ4_NL 6,
Q3_K 3, IQ3_S 1, selon #1167). mmproj BF16 et Q8 identiques à l'octet.

Sur silentchuck, l'ancien fichier est déplacé hors du parc
(`~/llm/gufo-test/ancien-27b-dyn30/`, pour revenir en arrière ;
supprimé le jour même à la demande de l'utilisateur, la requalification
acquise), le nouveau est
téléchargé à `ce331efc` au même chemin du parc, sha256 `2a5f3565…1211`
conforme à l'etag HF. `download.sh` : commentaire de la cible et mmproj
épinglé à `ce331efc` (même fichier). Deux séries `remesure.sh 27b` en
0.34.0, de 10:20 à 10:38 (`remesure-27b-dyn31.log` et
`remesure-27b-dyn31-passe2.log`, `resultats/agentic/2026-11-12-0.34.0-27b-dyn31*/`,
`avant/` de la première = la série du matin sur l'ancien fichier). Justesse
d'abord : `sanity` et aiguilles justes aux deux séries. 16/16 partout, pas
de boucle.

Lecture (entre parenthèses, l'ancien fichier en 0.34.0, le matin même) :
prefill à 52k 492,7 puis 491,1 t/s (492,8), à 6,5k 550,5 à 552,8 (551,5 à
553,0), court 503,6 à 522,7 (511,3 à 523,6) ; décode en prose 39,7 à
53,5 t/s (39,5 à 52,9), en code 68,7 à 70,1 (68,5 à 69,3) ; cache au
tour 2 à 100 % ; mémoire 64 535 Mio (64 769) ; chargement 15,6 et 14,1 s
(22,9, cache de pages chaud après le téléchargement). Boucle agentique,
première série, cache disque froid (nouveaux poids) : 3 ratés
`no_compatible_boundary`, reprise 93,7 % (93,7, lui aussi froid après la
montée), décode 43,3 t/s (43,8), acceptance 70,0 % (70,9), premier token
317 ms (319), 16 scénarios en 121,4 s (111,2) pour 4 312 tokens générés
(3 890). Seconde série, cache chaud : aucun raté, 4 reprises disque,
reprise 99,0 %, décode 43,7 t/s, acceptance 71,0 %, premier token 318 ms,
16 scénarios en 108,0 s. Rien ne distingue les deux fichiers sous gufo :
Dynamic 3.1 retenu.

Reste à faire : bigchuck (runtime `llama-cpp-rocm-strix`, qui lit le même
chemin de parc) a toujours la Dynamic 3.0 et était injoignable le 12/11 ;
l'y passer est une requalification de ce runtime (`--update qwen3.8-27b`,
puis `qualif-modele.sh`, justesse d'abord), à faire à part.

## Release v0.34.0 (11/11/2026), montée le 12/11/2026, 27B et Flash-Next remesurés sur silentchuck

Montée demandée par l'utilisateur le 12/11/2026, machine libre, DeepSeek non
remesuré. Image épinglée en `gufo-runtime:0.34.0` (`2845939`), digest
`49b1fce40cb4`. `remesure.sh 27b flashnext` de 09:32 à 09:47
(`remesure-0.34.0.log` de `~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-11-12-0.34.0/` (`avant/` = la série du 09/11 en
0.33.0) ; seconde série de Flash-Next seul de 09:48 à 09:56
(`remesure-0.34.0-passe2.log`, `resultats/agentic/2026-11-12-0.34.0-passe2/`,
`avant/` = la première série du jour). 16/16 partout, pas de boucle.

Changements lus :

- **Flash-Next, #912** : le recul MTP (repli en AR quand les propositions
  échouent) restait figé après des observations en lot ; il se récupère
  désormais. Acceptance agentique 92,0 puis 93,8 % (91,8 en 0.33.0) : pas
  d'effet visible chez nous.
- **Serveur, #1154** : le live frontier reprend après une réponse
  re-tokenisée (raté `no_compatible_boundary` intermittent signalé sur
  Flash-Next). Aucun raté à cache chaud ici, comme avant : invérifiable
  sur notre banc.
- **Outils, #1146, #1128, #1168** : nombres des appels d'outils rendus tels
  que le modèle les écrit, plafonnés à 16 chiffres, défauts des objets
  imbriqués comme llama.cpp.
- **Qwen, #958, #969, #1127** : activations Q8 réutilisées, paire HC du FFN
  fusionnée, moins de CPU à l'échantillonnage et aux n-grams ; l'amont ne
  revendique aucun gain de bout en bout, et notre banc n'en voit pas.
- **Sans effet ici** : #934 et #1121 (cache disque seul, sans cache RAM),
  #1083 (refus `503 insufficient_memory` sur le budget d'état de prompt,
  dont Qwen et Flash-Next sont exempts : KV admis au démarrage), #1159
  (en-têtes HTTP parsés par httparse : `Transfer-Encoding` refusé en 400,
  llama-swap ne l'envoie pas, banc sans erreur).
- **`--help`** (comparé sur silentchuck) : dans `serve llm`, seules
  `--draft-tokens`, `--min-draft-tokens` et `--draft-policy` changent,
  dépréciées et ignorées (#1124, chaque modèle fixe sa longueur de draft,
  jusqu'à sept) ; aucune n'est posée ici. `serve image` gagne `--lora` et
  `--lora-default` (#861). Aucun défaut changé, toutes les lignes de
  « Paramètres de gufo et leur origine » tiennent.
- **Contournements** : aucun ne devient inutile (`ttl: 60` de la
  transcription, `capabilities.context`, GGUF refusés).
- **Tickets suivis** : #861 (LoRA de Qwen-Image) mergée le 11/11 et livrée
  dans cette version. #1066 immobile depuis le 08/11.
- **Outil** : `gufo-amont.sh diff` ne cherchait que les anciens chemins de
  documentation (`docs/SERVER.md`, `docs/CLI.md`), déplacés par #1090 en
  0.32.0 : les diffs des montées 0.32.0 et 0.33.0 n'avaient montré que le
  CHANGELOG. Corrigé le 12/11 ; les docs de la 0.34.0 ont été lues par ce
  filtre élargi.
- **27B republié par Unsloth** (Dynamic 3.1, 11/11, révision `ce331efc`,
  #1167) : nouvel UD-Q4_K_XL de 16,45 Gio (16,35), mêmes tenseurs, autres
  types de quant ; mmproj et Q8 identiques à l'octet. Cette remesure porte
  encore sur l'ancien fichier (19/08/2026) ; la requalification suit à
  part.

Lecture (entre parenthèses, la 0.33.0) :

- **27B** : prefill à 52k 492,8 t/s (492,8), à 6,5k 551,5 à 553,0 (551,5),
  court 511,3 à 523,6 (501,8 à 519,4). Décode en prose 39,5 à 52,9 t/s
  (38,5 à 51,3), en code 69,2 t/s de médiane (69,1). Mémoire 64 769 Mio
  (64 696), chargement 22,9 s (23,1). Cette fois, c'est le cache disque du
  27B qui n'a pas traversé la montée (Flash-Next à la 0.33.0) : 3 ratés
  `no_compatible_boundary`, 3 points de reprise écrits, reprise 93,7 %
  (98,8), 17 s en prefill (8) ; décode agentique 43,8 t/s (44,1),
  acceptance 70,9 % (70,5), premier token 319 ms (320), 16 scénarios en
  111,2 s (104,1).
- **Flash-Next** : prefill à 52k 1 704 t/s (1 712), court 1 634 à 1 643
  (1 623 à 1 630, 1 353 en première passe), décode en code 91,9 à 97,1 t/s
  (91,5 à 97,2). Mémoire 109 998 Mio (109 884), chargement 89,4 s (82,3).
  Cache chaud cette fois : aucun raté, 4 reprises disque, reprise 98,1 %
  (93,1, cache froid à la 0.33.0). Décode agentique 58,0 t/s (63,7),
  acceptance 92,0 % (91,8), premier token 149 ms (141), 16 scénarios en
  84,6 s (74,4), dont `stats.js` en 19,2 et 16,5 s (le modèle écrit une
  valeur attendue fausse dans son test, puis la corrige). Seconde série
  pour départager : reprise 98,4 %, décode agentique 61,6 t/s, acceptance
  93,8 %, premier token 144 ms, 16 scénarios en 71,7 s. Le 58,0 de la
  première série relève de la variance du modèle (4 205 tokens générés
  contre 3 792), pas de la version. Au banc HTTP de la seconde série, la
  première passe suivant le chargement est lente (prompt 674 et 891 t/s),
  les suivantes au niveau (refactor 94,5 à 95,0 t/s).

## Release v0.33.0 (09/11/2026), montée le jour même, 27B et Flash-Next remesurés sur silentchuck, extension strycast abandonnée

Montée demandée par l'utilisateur le 09/11/2026, machine libre, DeepSeek non
remesuré, sans gain attendu sous Linux : montée pour suivre la version.
Image épinglée en `gufo-runtime:0.33.0` (`77dff82`), digest
`cf76a084e33e`. `remesure.sh 27b flashnext` de 23:51 à 00:07
(`remesure.log` de `~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-11-09-0.33.0/` (`avant/` = la seconde série du
08/11 en 0.32.0, à cache chaud). 16/16 partout, pas de boucle.

Changements lus :

- **Flash-Next, #1112** (corrige #1107) : la 0.32.0 décodait 20 % moins
  vite sous Windows, où chaque jonction de flux du recouvrement de l'expert
  partagé (#1048) coûte plus que l'expert lui-même. Le moteur mesure
  désormais les deux dispositions au chargement (environ 120 ms) et garde
  la plus rapide ; sous Linux, l'amont mesure le recouvrement gardé et des
  débits identiques (AR 30,6, MTP 63,0 t/s), ce que confirme notre mesure.
- **Cache, #1104** : au plafond de 128 enregistrements, les copies
  optionnelles (reprises, points de grille) étaient toutes refusées et la
  table se figeait. Aucun refus de ce type (`retention action=1 reason=2`)
  dans nos journaux de banc : sans effet ici.
- **Cache, #1117** : copie d'un instantané qui chevauchait deux
  enregistrements hôtes, `device_lost` sous Windows seulement.
- **Images, #1050** : options de démarrage pour les fournisseurs d'image en
  extension (`--text-encoder`) ; Qwen-Image, intégré, n'en déclare aucune :
  `serve image --help` ne change que de libellé, notre montage de
  l'encodeur Heretic par liens reste.
- **DeepSeek** : décode plus rapide (#1106), DSpark glouton égal au décodage
  simple (#1105) ; non remesuré.
- **`--help`** (comparé sur silentchuck) : `serve llm` et `serve` identiques
  à la 0.32.0, `serve image` change de libellé seulement. Documentation :
  ni `docs/server.md` ni `docs/cli.md` ne changent ; aucun défaut changé,
  toutes les lignes de « Paramètres de gufo et leur origine » tiennent.
- **Contournements** : aucun ne devient inutile (`ttl: 60` de la
  transcription, `capabilities.context`, GGUF refusés).
- **Tickets suivis** : #861 et #1066 immobiles depuis le 05/11 et le 08/11,
  aucune question posée.

Lecture (entre parenthèses, la 0.32.0) :

- **27B** : prefill à 52k 492,8 t/s (494,8), à 6,5k 551,5 (554), court
  501,8 à 519,4 (505 à 520). Décode en prose 38,5 à 51,3 t/s (44,9 à
  51,4), le creux de 38,5 sur une seule passe, variance du DFlash 2 :
  agentique inchangé à 44,1 t/s (44,1) ; en code 69,1 t/s de médiane
  (70,7). Mémoire 64 696 Mio (65 307), chargement 23,1 s (32,8, cache de
  pages). Cache disque conservé à la montée : aucun raté, 4 reprises
  disque, reprise 98,8 % (98,8), acceptance 70,5 % (70,7), premier token
  des petites requêtes 320 ms (319), 16 scénarios en 104,1 s (108,1).
- **Flash-Next** : prefill à 52k 1 712 t/s (1 715), court 1 623 à 1 630
  (1 608 à 1 629), décode en code 91,5 à 97,2 t/s (92,1 à 96,9), mémoire
  109 884 Mio (109 644), chargement 82,3 s (96,4). En prose, la passe 2
  écrit cette fois le module demandé en Python d'un trait (1 000 tokens à
  59,9 t/s, texte cohérent) au lieu d'ouvrir des appels d'outils ; les
  deux autres restent courtes (198 et 41 tokens), comme avant. Cette
  fois, c'est son cache disque qui n'a pas traversé la montée : 3 ratés
  `no_compatible_boundary`, aucune reprise disque, 3 points de reprise
  écrits, reprise 93,1 % (98,1), le profil d'un cache froid, celui du 27B
  à la 0.32.0 ; décode agentique 63,7 t/s (60,2), acceptance 91,8 %
  (93,9), premier token 141 ms (144), 16 scénarios en 74,4 s (73,3). Pas
  de seconde série à cache chaud : sans changement du cache sous Linux, le
  retour à 98 % est attendu au premier usage réel.

**Extension strycast-qwen35moe abandonnée** à la demande de l'utilisateur
le 09/11/2026, le jour même de son entrée au registre officiel
(`gufo-org/gufo-extension` #6, mergée par fedeizzo : version 0.0.1,
révision `4882b7a6`, générée depuis Strycast `8c946372` contre gufo
`0fb50ce4`, licence des poids, compilation par un tiers et avis des
mainteneurs encore à cocher dans la PR). Retirée de « À surveiller » et de
la checklist de montée de version ; les entrées antérieures du journal qui
la citent restent telles quelles.

## Release v0.32.0 (08/11/2026), montée le jour même, 27B et Flash-Next remesurés sur silentchuck

Montée demandée par l'utilisateur le 08/11/2026, machine libre, DeepSeek non
remesuré. Image épinglée en `gufo-runtime:0.32.0` (`c40862f`), digest
`9e47025c4dab`. `remesure.sh 27b flashnext` de 21:24 à 21:39
(`remesure.log` de `~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-11-08-0.32.0/` (`avant/` = la remesure du 06/11 en
0.31.0, à cache chaud pour Flash-Next), puis une seconde série agentique à
cache chaud sur le 27B (debug, sessions pi gardées, `cache-chaud/`). 16/16
partout, pas de boucle.

Changements qui nous touchent :

- **Prefill découpé par couches** à côté des sessions qui décodent (#1079
  27B, #1042 Flash-Next, #1080 DeepSeek, #1039 pour les extensions) : une
  session qui lit un long prompt ne bloque plus le décode des autres.
  `--prefill-chunk` est déprécié et ignoré (#1095) ; nous ne le passions pas.
- **`--help`** : `serve llm` ne change que la description de
  `--prefill-chunk`, `serve image` est identique. Toutes les options de
  `gufo-llama-swap.yaml` sont encore dans la documentation 0.32.0, refondue
  (#1090 : `docs/cli.md`, `docs/cache.md`, `docs/internal/`).
- **Flash-Next** : expert partagé recouvert avec les experts routés au
  décode (#1048), sans effet mesurable ici.
- **Outils** : schémas stricts avec `$schema` (#1059) et unions de types
  (#1052), budget de raisonnement clos par la grammaire (#1064), séparateur
  d'ouverture d'outil (#1043). #1102 (valeur commençant par
  `</parameter>`) est après le tag.
- **Extensions en modules chargeables** (#1077) dans une version publiée :
  strycast-qwen35moe s'installe désormais sur notre image (voir « À
  surveiller »).

Lecture :

- **27B** : prefill inchangé (494,8 t/s à 52k contre 494,4, 554 à 6,5k
  contre 555, court 505 à 520 contre 507 à 522). Décode en prose 44,9 à
  51,4 t/s (46,7 à 52,3), médiane 45,0 contre 50,3 : non confirmé en
  boucle agentique, où le décode est 45,4 puis 44,1 t/s (44,9), c'est la
  variance du DFlash 2 sur trois passes ; en code 70,7 t/s de médiane
  (69,1). Première série : 3 ratés `no_compatible_boundary`, reprise
  93,6 % (98,5), le profil d'un cache disque froid ; contrairement à la
  0.31.0, le cache du 27B n'a pas traversé la montée. **Confirmé** par la
  seconde série : aucun raté, 4 reprises disque, reprise 98,8 % (98,5),
  acceptance 70,7 % (72,3), 16 scénarios en 108,1 s (109,6).
- **Flash-Next** : au niveau de la 0.31.0. Prefill à 52k 1 715 t/s
  (1 701), court 1 608 à 1 629 (1 639 à 1 641), décode en code 92,1 à
  96,9 t/s (94,0 à 97,3). Cache conservé : aucun raté, 4 reprises disque,
  reprise 98,1 % (97,7), agentique 60,2 t/s (62,5), acceptance 93,9 %
  (90,9), 16 scénarios en 73,3 s (70,5).

Le détail chiffré est dans « Versions : synthèse ».

## Nouveaux modèles amont, Qwen-Image-2.1-Turbo ajouté avec l'encodeur Heretic, #299 remplacée par l'extension strycast (08/11/2026)

Revue demandée par l'utilisateur le 08/11/2026 (docs amont réorganisées
le jour même par #1090, registre `gufo-org/gufo-extension`). Image
épinglée inchangée, `gufo-runtime:0.31.0`.

Modèles officiels de la 0.31.0 (`extensions.lock`) : DeepSeek V4 Flash,
EmbeddingGemma 2, MiniMax H3 (FL2VA), Qwen (27B), Qwen3-ASR, Qwen3-TTS,
Qwen3.8 Flash-Next, Qwen-Image-2.1. Retenu : **Qwen-Image-2.1-Turbo**
(#784, mergée le 02/11, dans l'image depuis la 0.29.0), checkpoint distillé
à 8 étapes, transformer et VAE propres ; 18,6 s par image 1024² d'après
le guide amont contre 89,9 s pour Qwen-Image-2.1 en 40 étapes. Servi,
à la demande de l'utilisateur, avec l'encodeur Heretic seulement
(`Qwen-Image-2.1-Turbo-heretic`, groupe « gros », `--setup
qwen-image-turbo` puis `qwen-image-turbo-heretic`, 31 Go sur disque).
L'encodeur de Turbo est celui de Qwen-Image-2.1 : vérifié sur silentchuck
le 08/11/2026, mêmes 750 tenseurs (noms, dtype, formes) et mêmes octets
(sha256 par tenseur), en un fichier au lieu de 4 shards ; configs
identiques hors version de transformers (5.3.0 contre 4.57.1) et ordre des
clés. Les 749 tenseurs de l'encodeur Heretic y ont tous leur pendant de
même forme. Le montage de `download.sh` (liens vers le pipeline, index
écrit depuis l'en-tête) devient une fonction commune aux deux variantes.
Déployé sur silentchuck le 08/11/2026 (`--restart`, 0.31.0) : 1024², 8
étapes, temps de requête par curl 36,8 s en venant de Flash-Next (bascule
comprise), puis 19,8 s chargé (18,6 s annoncés par l'amont, contre 90 s
mesurés ici en 40 étapes le 25/09) ; texte de l'image (« TURBO ») net,
scène cohérente ; retour à Flash-Next 30,6 s. Non retenus pour l'instant :
EmbeddingGemma 2 (1,5 Go, embeddings texte, image, audio, vidéo ; aucun
client ne s'en sert) et MiniMax H3 (vidéo avec son, licence à accepter,
un job à la fois).

Extensions communautaires (hors image officielle, modules de #1077 après
la 0.31.0) : strycast-qwen35moe (slimsami, Qwen3.6-35B-A3B et Ornith 1.5
122B, Q4_K_M compris, non revue), ds41 (DeepSeek V4.1 Flash, franzmoca,
revue, 112 à 154 Gio, experts lus depuis le SSD), lfm3 (API 0.2.16,
postérieure à la 0.31.0), flint (40B MoE). strycast-qwen35moe entre dans
« À surveiller », à revoir à la prochaine version.

#299 fermée le 07/11/2026 par fedeizzo au profit de l'extension de
slimsami, retirée du tableau « À surveiller ». Sa dernière ligne, telle
quelle :

| #299 | PR : Qwen3.6-35B-A3B (`qwen35moe`, GDN + MoE 256 experts, MTP, DFlash 2), par slimsami, ouverte le 27/09 | **suivie à la demande de l'utilisateur** (28/09) : même architecture qu'Ornith-1.5-35B-A3B, notre modèle agentique par défaut (fine-tune de Qwen3.6-35B-A3B). Annoncé sur UD-Q6_K_XL : prefill 1 790 à 2 702 t/s contre 1 057 à 1 202 pour llama.cpp Vulkan, DFlash 2 à 83,3 t/s en glouton ; MTP pas encore branché dans `gufo serve`. À vérifier si elle est mergée : notre Ornith est en Q4_K_M (la PR ne cite que Q6_K et Q8_0 pour les experts), et gufo refuse les quants hors de ses formats ; le 30/09, **mise en attente par le mainteneur** : pas de nouveau modèle ni de nouvelle quant avant un produit stable avec les modèles actuels ; le 17/10, web2bruno annonce le MTP servi pour le 35B sur son fork (UD-Q8_K_XL, `-d 1`, prefill 2 280 t/s et décode 50 t/s à 16k) et demande des retours de test, sans objet ici ; le 19/10, rebasée sur la 0.17.1 avec ces commits MTP, toujours ouverte ; le 25/10, slimsami demande aux mainteneurs s'ils veulent le modèle ou s'il la ferme (garder la branche sur son fork), chiffres à l'appui en UD-Q4_K_XL : prefill 3 195 t/s à vide et 892 à 128K (Flash-Next le dépasse entre 32K et 64K), décode 56 t/s, 31 Gio ; propose de découper en PR (une quant d'abord, UD-Q6_K_XL), toujours pas de Q4_K_M ; le 27/10, slimsami oriente le travail vers un fork, « Strycast » (branche `staging`), où un modèle n'est mergé que s'il bat llama.cpp sur la même machine ; le 01/11, slimsami mesure sur son Strix Halo Flash-Next UD-Q4_K_XL (0.28.1) contre le 35B UD-Q6_K_XL (Strycast) : prefill 1 803 contre 3 382 t/s à 8K, 1 675 contre 1 477 à 128K, décode 29,2 contre 55,8, et 28,5 contre 34,2 à 128K ; il juge Flash-Next meilleur à 128 Go et réserve le 35B aux agents réactifs, au concurrent et aux petites machines ; image `ghcr.io/slimsami/strycast` annoncée ; Occamy 1.0 et KAT-Coder cités comme moins sujets aux boucles qu'Ornith ; PR toujours ouverte au 01/11 ; le 06/11, slimsami publie une extension externe, `slimsami/strycast-qwen35moe` (35B et Ornith 1.5 122B, MTP et DFlash2, **Q4_K_M** et Q8 annoncés, sorties identiques à son fork), hors image officielle (il faudrait construire la nôtre) ; le mainteneur doit revoir l'API d'extensions ; PR toujours ouverte |

## Release v0.31.0 (06/11/2026), montée le lendemain (0.30.0 comprise), les trois modèles remesurés sur silentchuck

Montée demandée par l'utilisateur le 06/11/2026, machine libre, DeepSeek
remesuré à sa demande (première fois depuis la 0.20.0) parce que son cache
change. Image épinglée en `gufo-runtime:0.31.0` (`be7bd3b`), digest
`9a6e2d43ca00`. Poids de Flash-Next passés à la révision Unsloth Dynamic
3.1 `d96201194f10` (#1031) avant la remesure. `remesure.sh 27b flashnext
deepseek` de 19:51 à 20:24 (`remesure.log` de `~/llm/gufo-test`), journaux
agentiques dans `resultats/agentic/2026-11-06-0.31.0/` (`avant/` = la
série à cache chaud du 04/11 en 0.29.0 pour les deux Qwen, celle du 21/10
en 0.20.0 pour DeepSeek), puis une seconde série agentique à cache chaud
sur Flash-Next et DeepSeek (debug, sessions pi gardées, `cache-chaud/`).
16/16 partout, pas de boucle.

Changements qui nous touchent :

- **DeepSeek au cache par composants** (#1003, 0.30.0) et ancien cache
  retiré (#1014). `docs/SERVER.md` étend à tout serveur les règles du 27B
  et de Flash-Next : un seul serveur possède son dossier et y efface les
  fichiers des autres, `--cache-disk-staging-bytes` est ignoré. **yaml
  changé** : `GUFO_CACHE/deepseek-v4-flash`, créé par `runtime.sh`, et le
  staging de 8 Gio retiré de sa ligne ; c'était le dernier reste du
  contournement #259/#279. Les `*.kvc` de l'ancien format restent
  orphelins à la racine de `GUFO_CACHE`.
- **`--help` de `serve llm`** : aucune option ajoutée ni retirée ; les
  défauts d'échantillonnage sont décrits « model preset, otherwise … »
  (#1009), ce que fait déjà notre macro `qwen`.
- **Flash-Next** : points de reprise pris dans les passes de prefill
  (#963), passes limitées par la capacité alignées (#1016) ; nouvelle
  révision des poids, mêmes types et formes de tenseurs selon gufo.

Lecture :

- **27B** : au niveau de la 0.29.0 à cache chaud. Prefill 494 t/s à 52k
  (495) et 554 à 6,5k, décode en prose 46,7 à 52,3 t/s, agentique 44,9
  t/s (44,6), acceptance 72,3 % (71,0), reprise 98,5 % avec 4 reprises
  disque et aucun raté : son cache disque a traversé la montée.
  16 scénarios en 109,6 s (113,3).
- **Flash-Next** : prefill inchangé (1 701 t/s à 52k contre 1 703, court
  1 639 à 1 641 contre 1 630 à 1 635), décode en code 94,0 à 97,3 t/s
  (91,3 à 94,8). Première série : 3 ratés `no_compatible_boundary`,
  reprise 93,3 %, agentique 59,5 t/s, le profil exact d'un cache disque
  froid en 0.29.0 (93,2 %, 59,8 t/s) ; l'identité du cache tient aux
  poids, qui ont changé de révision. **Confirmé** par la seconde série :
  aucun raté, 4 reprises disque, reprise 97,9 % (97,9), agentique
  62,5 t/s (63,8), acceptance 94,1 % (92,0), 16 scénarios en 70,5 s
  (76,5).
- **DeepSeek** contre la 0.20.0 : prefill court 431 t/s (420), à 42k 459
  (454), décode en prose 35,5 à 41,1 t/s (30,6 à 35,5) et en code 44,0 à
  44,8 (38,5 à 38,9, +15 %, sans doute #897 de la 0.28.1), chargement
  153 s (172), mémoire 113 145 Mio (114 448). Sur dossier de cache neuf :
  3 ratés `no_compatible_boundary`, reprise 94,2 % (92,2), agentique
  33,6 t/s (29,6), premier token 661 ms (696), 283,9 s au total dont un
  `slugify.js` à 116 s en troisième passe (15 à 22 s aux deux autres). À
  cache chaud : aucun raté, 4 reprises disque, reprise 96,1 %, agentique
  36,4 t/s, acceptance 88,1 % (87,1), 174,5 s.

Le détail chiffré est dans « Versions : synthèse ».

## Table n-gram de Flash-Next en Q8_0 et BF16 (06/11/2026), silentchuck

Demandé par l'utilisateur après la montée en 0.31.0 : la révision Dynamic 3.1
isole la table n-gram dans le shard 4/4 et Unsloth publie des tables de
rechange (synthèse dans `docs/GUFO.md`, « Table n-gram de Flash-Next »).

- **A/B de débits en Q8_0**, script ponctuel hors dépôt
  (`~/llm/gufo-test/engram-q8-ab.sh`, 21:57 à 22:19, journaux dans
  `resultats/agentic/2026-11-06-0.31.0-engram-q8/`) : chargement 96,6 s,
  mémoire 109 887 Mio (110 117 en IQ4_NL), prefill court 1 644 à 1 651 t/s,
  à 52k 1 726 (1 701), décode en code 94,5 à 95,6 t/s (94,0 à 97,3) ; boucle
  pi 16/16 à froid (reprise 93,1 %, 59,4 t/s, acceptance 89,7 %, 76,6 s) et à
  chaud (98,9 %, 58,3 t/s, 91,4 %, 72,5 s ; 62,5 t/s, 94,1 %, 70,5 s en
  IQ4_NL). Rien de net en débit, d'où la mesure de qualité.
- **Divergence contre BF16**, `bench/table-ngram.sh bf16 bf16 q8_0 iq4_nl`
  (22:25 à 23:01, collectes dans `resultats/divergence/2026-11-06-2225-0.31.0/`,
  bilan dans `resultats/divergence.tsv`) : table BF16 téléchargée en 12 min,
  chargements 73 à 103 s, mémoire 113 Gio avec chacune. Seconde BF16
  identique à la première sur les 40 prompts ; Q8_0 7/40 identiques, préfixe
  97 tokens, KL 0,00083 nat/token (p99 0,0119) ; IQ4_NL 6/40, 92,9 tokens,
  KL 0,00096 (p99 0,0139). Premier bilan faux (KL max 19,6 entre les deux
  BF16) : gufo renvoie des tokens sans texte, parfois les 20 d'une position,
  que la comparaison écrasait ; corrigé (candidats réunis par texte) et
  recalculé sur les mêmes collectes, lignes fausses retirées du TSV.

- **Boucle agentique des trois tables**, `MESURE=agentique table-ngram.sh
  iq4_nl q8_0 bf16` (23:08 à 23:30, journaux dans
  `resultats/agentic/2026-11-06-2308-0.31.0-ngram/`), froid puis chaud :
  IQ4_NL 62,7 / 62,9 t/s, acceptance 94,1 / 93,8 %, reprise 98,1 / 98,1 %,
  74,0 / 70,7 s ; Q8_0 61,9 / 63,5 t/s, 91,4 / 90,7 %, 98,4 / 97,6 %, 71,7 /
  78,8 s ; BF16 61,7 / 62,5 t/s, 90,9 / 90,9 %, 94,0 % (3 ratés, dont 2
  `no_compatible_boundary`) / 97,7 %, 78,0 / 80,0 s. 16/16 partout. À froid,
  IQ4_NL et Q8_0 ont repris sur le disque dès le départ (4 reprises, aucun
  raté) : changer de table ne vide pas toujours le cache, le cache froid de
  l'A/B a une autre cause, non cherchée.

Verdict : IQ4_NL livrée gardée ; Q8_0 et BF16 ne rapprochent presque pas de
la BF16 et abaissent l'acceptance MTP d'environ 3 points. Tables de rechange
(147 Gio) supprimées de silentchuck à la demande de l'utilisateur.

## Release v0.29.0 (04/11/2026), montée le jour même, 27B et Flash-Next remesurés sur silentchuck

Montée demandée par l'utilisateur le 04/11/2026, machine libre (DeepSeek non
remesuré). Image épinglée en `gufo-runtime:0.29.0` (`883f67b`), digest
`9d77753a051f`, publiée 19 min après la release. `remesure.sh 27b
flashnext` de 16:59 à 17:17 (`remesure.log` de `~/llm/gufo-test`), journaux
agentiques dans `resultats/agentic/2026-11-04-0.29.0/` (`avant/` = la série
du 01/11 en 0.28.1). Une série, 16/16 sur les deux, pas de boucle, aucune
erreur dans les journaux de gufo.

Première version où tous les modèles sont des extensions compilées dans le
binaire (#911 à #942). `gufo diagnose --section extensions` sur l'image :
API 0.1.18, sélection `discovery`, `qwen`, `qwen38_flash_next`,
`deepseek_v4_flash`, voix, transcription et Qwen-Image présents, tous
leurs providers `available` ; `--speculative` accepte toujours `dflash2`,
`mtp` et `dspark`, `--mtp-model` est toujours là. Les modèles hors de
`extensions.lock` (LFM3 de gufo-org, extensions tierces) demandent une
image construite par nous, hors du modèle « une ligne dans `IMAGE` ».
`--help` de `serve llm` : `--api-key` retiré (#957, inutilisé ici),
`--enable-yarn` reformulé (YaRN par session, #905, inutilisé : contexte
natif) ; aucun défaut changé.

Lecture :

- **Reprise** : 3 ratés `no_compatible_boundary` sur chacun des deux
  modèles, aux mêmes requêtes (5, 7 et 15, premières requêtes de scénario
  à 1 542 à 1 589 tokens) qui étaient servies par le cache disque à la
  série d'avant (4 reprises disque). Reprise 94,0 % contre 98,9 (27B) et
  93,2 % contre 98,4 (Flash-Next), prefill agentique 17 s contre 9 et 9 s
  contre 5. #877 passe les instantanés au format 19, qui invalide une fois
  les enregistrements disque de Flash-Next, et aligne ses points de reprise
  sur 4 tokens : cache disque froid sur cette série. **Confirmé** par une
  seconde série agentique à cache chaud, demandée par l'utilisateur (17:25,
  debug, sessions pi gardées, journaux dans `cache-chaud/`) : aucun raté,
  4 reprises disque sur chaque modèle, reprise 98,5 % (27B) et 97,9 %
  (Flash-Next), prefill agentique 9 s et 6 s, 16 scénarios en 113,3 s
  (27B, +4,7 % sur la 0.28.1) et 76,5 s (Flash-Next, +5,4 %), décode
  agentique 44,6 t/s (45,9) et 63,8 t/s (60,8, +5 %), acceptance 71,0 % et
  92,0 %. L'écart de temps mur restant tient surtout à `stats.js`, le
  scénario le plus variable d'une passe à l'autre.
- **Temps mur** : 16 scénarios en 121,7 s contre 108,2 (27B) et 81,1 s
  contre 72,6 (Flash-Next), +12 % sur les deux. La reprise explique une
  partie (8 s et 4 s de prefill en plus) ; Flash-Next a en outre raté un
  test à sa troisième passe de `stats.js` avant de le corriger (17,1 s
  contre 12,9 à 13,3), réponse finale en anglais.
- **Flash-Next** : prefill court 1 630 à 1 635 t/s contre 1 577 à 1 580
  (+3,4 %), à 52k 1 703 contre 1 633 (+4,3 %, une mesure), chargement 95,5 s
  contre 106,5, mémoire 108 907 Mio contre 109 816. Décode en code 91,3 à
  94,8 t/s contre 92,6 à 96,2, sur des réponses plus courtes (1 179 à 1 370
  tokens au lieu de 1 500) : le texte a changé, la comparaison n'est pas à
  réponse égale. Agentique 59,8 t/s contre 60,8, acceptance 92,6 % contre
  92,0.
- **27B** : #988 (vocabulaire de brouillon réduit) et #995 (GEMV K-quant,
  annoncé +1,2 à +1,6 %) ne se voient pas : décode en prose 47,1 à 50,4 t/s
  contre 48,2 à 53,1, agentique 44,3 contre 45,9 t/s, acceptance 70,0 %
  inchangée ; prefill inchangé (495 t/s à 52k contre 494, 554 à 6,5k).
  Chargement 24,5 s contre 29,3, mémoire 63 500 Mio contre 64 734.

Le détail chiffré est dans « Versions : synthèse ».

## Release v0.28.1 (01/11/2026), montée le lendemain, 27B et Flash-Next remesurés sur silentchuck

Montée demandée par l'utilisateur le 01/11/2026, machine libre (0.28.0
incluse, jamais servie seule ; DeepSeek non remesuré). Image épinglée en
`gufo-runtime:0.28.1` (`12effe3`), digest `faaa6e21afb9`.
`remesure.sh 27b flashnext` de 13:27 à 13:45 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-11-01-0.28.1/` (`avant/` = la série du 29/10 en
0.27.0). Une série, 16/16 sur les deux, pas de boucle. Requête avec `stop`
vérifiée en direct sur `:8009` après les séries, pas par le proxy. Le seul
`[ERROR]` des journaux, « failed to preload model ... status 404 », figure
déjà dans ceux de la 0.27.0.

Lecture :

- **#882, Flash-Next** : acceptance agentique 92,0 % contre 85,5 %, décode
  agentique 60,8 contre 59,7 t/s, décode des 8 tokens suivant un prefill 80 à
  82 t/s contre 50 à 53. Le +11 % annoncé ne se retrouve pas en décode long
  (code 92,6 à 96,2 t/s contre 92,6 à 97,0).
- **#874, 27B** : agentique 45,9 contre 44,6 t/s, acceptance 70,0 % contre
  70,8, 16 scénarios en 108,2 s contre 115,7. Une seule série, dans l'ordre
  de grandeur de la dispersion passée.
- **Reprise du 27B** : 4 reprises disque sans raté, contre 3 ratés
  `no_compatible_boundary` à la série d'avant, prefill agentique 9 s contre
  17. Aucun commit de la montée ne vise ce point : cause non établie, à
  confirmer sur la prochaine série.
- **Flash-Next** : prefill à 52k 1 633 contre 1 654 t/s (-1,3 %, une
  mesure), chargement 106,5 s contre 87,4, non expliqué ; mémoire 109 816
  Mio contre 110 070.

Le détail chiffré est dans « Versions : synthèse ».

## Release v0.27.0 (29/10/2026), montée : 27B et Flash-Next remesurés sur silentchuck

Image `de15fdb`. Flash-Next : zones `qfn_mmq` par stream (#740), #788 (sans
effet sur l'UD officielle). 27B : #779. Serveur : `cache_persist: false`
(#811), logprobs (#814). `--help` identique, aucun réglage changé.

27B et Flash-Next remesurés sur silentchuck, 16/16, contre la 0.26.0 :
27B prefill à 52k 494 t/s (493), à 6,5k 554 à 555, agentique 44,6 t/s (43,6),
acceptance 70,8 %, mémoire 64 997 Mio, chargement 25,4 s (15,2), cache disque
3 ratés `no_compatible_boundary`. Flash-Next prefill court 1 581 t/s, à 52k
1 654, décode en code 92,6 à 97,0, agentique 59,7 t/s (59,4), acceptance
85,5 %, mémoire 110 070 Mio, chargement 87,4 s, cache disque conservé (reprise
98,1 %, aucun raté). DeepSeek non remesuré.

## Release v0.26.0 (28/10/2026), montée le jour même, 27B et Flash-Next remesurés sur silentchuck

Montée acceptée par l'utilisateur le 28/10/2026 après la lecture de la
checklist (0.25.0 sautée : embeddings, `detail: low`, #773 annulée par
#815, rien pour nous ; 27B et Flash-Next remesurés, RSS de la voix et de la
transcription mesuré ; DeepSeek non). Image épinglée en
`gufo-runtime:0.26.0` (`78d7418`), digest `c0df630a7048`, publiée à
12:36 UTC, 17 minutes après la release. `remesure.sh 27b flashnext` de
14:11 à 14:28 (`remesure.log` de `~/llm/gufo-test`), journaux agentiques
dans `resultats/agentic/2026-10-28-0.26.0/` (`avant/` = la série
précédente de chaque modèle : 27B du 24/10 au soir en 0.23.0, Flash-Next
du 25/10 en 0.24.0). Puis, à la demande de l'utilisateur, bissection du
prefill du 27B (`bissection.sh` et `bissection.log` de `~/llm/gufo-test`,
14:38 à 14:58, `run.sh gufo 27b` par image avec `GUFO_IMAGE` et
`BANC_SANS_RELANCE=1`, l'usage réel relancé à la fin en 0.26.0, vérifié
par `gufo --version` dans le conteneur). Proxy (requête avec `stop`), voix
et transcription vérifiés après les séries.

Contenu (notes de release v0.24.0...v0.26.0, diff de documentation lu) :

- **#847, toolchain Linux passée à ROCm 10.1 / Clang 24 seule**, image
  comprise (toolboxes#24) ; l'amont ne revendique pas de requalification
  complète des modèles ni des performances. Le
  `docs/models/qwen3.8-27b/ROCM.md` amont mesure -3 à -4,5 % de prefill
  sur le 27B (pp2048, 7.2.3 contre 10.1) et -7,8 % sur une calibration de
  2 055 tokens, hors de leur seuil de 5 %, attribués aux GEMM quantifiées
  de la cible (plus la projection BF16 du drafter) ; essais
  d'ordonnancement et de tuiles rejetés.
- **#758 puis #850, Flash-Next** : prefill DeltaNet par blocs (F16) mergé
  puis retiré le même jour, il faussait des décisions gloutonnes (un écho
  de XML court répondu par « Hello! I'm here to help... ») et montait la
  NLL ; seuls les deux side streams restent, sans perte. Annoncé -1 % en
  pp512 et -4 à -5 % en pp2048/4096 contre le main qui l'avait, donc
  contre une version que nous n'avons jamais servie.
- **#708, Qwen** : poids en mémoire GPU (`hipMalloc`) quand la heap a la
  place, la copie hôte enregistrée en repli, et upload par le cache de
  pages ; annoncé sur le 27B Q8 : RSS 32,2 à 2,3 Gio, GTT 5,4 à 35,4 Gio,
  chargement à chaud 1,3 à 6,9 s ramené à 1,9 à 2,1 s.
- **#845 (la nôtre), audio** : pages des safetensors de TTS et ASR rendues
  après l'upload, par le tampon de `WeightUpload` (commit de fedeizzo).
- Serveur : requête vidée avant la fermeture du répondeur de chargement
  (#795, démarrage à froid derrière llama-swap), plus de 128 outils
  (#827), `/apply-template` (#821), `--cache-ram-bytes off` (#783, sans
  usage ici). Le reste : embeddings (audio, `/embeddings` de llama.cpp,
  troncature), portage Windows, CI.

Confrontation des paramètres (28/10/2026) : `gufo serve llm --help` des
images 0.24.0 et 0.26.0 comparé sur silentchuck, seule la ligne de
`--cache-ram-bytes` change (valeur `off` acceptée), aucun défaut changé ;
diff de `docs/SERVER.md` et `docs/CLI.md` sans changement de sens pour nos
modèles (`detail: low` borne désormais les images Qwen à 512 x 512, les
autres valeurs restent `auto`). Contournements inchangés. #299 toujours
ouverte, le travail du 35B part vers un fork (« Strycast ») : refus du GGUF
Ornith maintenu. Aucun réglage changé.

Vérifié après les séries : aucun client étranger sur `:8009`
(`queue_depth=1` sur les 53 requêtes de chaque modèle, `queue_ms` au plus
9 et 12 ms ; le seul `body_bytes` de 8 Mio est la limite annoncée), aucun
`device_lost`, `generation_failed`, `persistence_incomplete`,
`option_ignored` ni refus de staging.

| 27B, 1 session, silentchuck | 0.23.0, Q4_K_M + vision (24/10, 23:05) | 0.26.0 (28/10, 14:11) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK ; `bench` passe 3 à `?` | idem, `bench` passe 1 à `?` |
| prefill court, 1,4k, `bench` (t/s) | 529 à 533 | 509 à 522 |
| prefill court, 1,6k, `refactor` (t/s) | 527 à 529 | 506 à 508 |
| prefill à 6,5k / 52k / 32k (t/s) | 586 et 585 / 524,2 / 561,3 | 554 et 553 / 494,2 / 528,3 |
| décode prose / code (t/s) | 50,9 / 54,7 / 45,5 ; 68,6 / 34,4 / 68,4 | 42,5 / 44,1 / 54,7 ; 67,9 / 62,3 / 67,7 |
| chargement (banc), mémoire | 14,5 s, 64 905 Mio | 30,9 s à froid (15,2 s à chaud, bissection), 65 041 Mio |
| agentique, cache disque | 16/16, repris 93,7 %, décode 44,9 t/s, acceptance 71,0 % | 16/16, 53 requêtes, repris 93,8 %, prefill 18 s, décode 104 s à 43,6 t/s, acceptance 71,0 % |
| reprises disque / RAM / ratés | 0 / 47 / 3 | 0 / 50 / 3 (`no_compatible_boundary`) |
| points de reprise disque écrits | 3 (49 refus `min_step`) | 3 (60 refus `min_step`) |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 334 ms | 319 ms |

| Flash-Next, 1 session, silentchuck | 0.24.0 (25/10, 17:34) | 0.26.0 (28/10, 14:18) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK ; `bench` à `?` | idem, `bench` à `?` |
| prefill court, 1,4k, `bench` (t/s) | 1 306 / 1 499 / 1 496 | 1 307 / 1 587 / 1 583 |
| prefill court, 1,6k, `refactor` (t/s) | 1 363 / 1 546 / 1 550 | 1 232 / 1 572 / 1 572 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 576 et 1 586 / 1 678,0 / 1 685,2 | 1 577 et 1 576 / 1 653,8 / 1 665,1 |
| décode code (t/s) | 97,5 / 97,0 / 102,2 | 94,6 / 95,4 / 97,7 |
| chargement (banc), mémoire | 148,6 s, 110 727 Mio | 84,6 s, 110 299 Mio |
| tour 2 du cache, prefill horloge | 221,6 t/s | 222,7 t/s |
| agentique, cache disque | 16/16, 51 requêtes, repris 98,1 %, prefill 5 s, décode 64 s à 59,7 t/s, acceptance 89,7 % | 16/16, 53 requêtes, repris 93,4 %, prefill 8 s, décode 71 s à 59,4 t/s, acceptance 84,4 % |
| reprises disque / RAM / ratés | 4 / 47 / 0 | 0 / 50 / 3 (`no_compatible_boundary`) |
| points de reprise disque écrits | 0 (54 refus `min_step`) | 3 (64 refus `min_step`) |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 146 ms | 141 ms |

Bissection du prefill du 27B, même série, même machine, prefill horloge en
t/s :

| image | toolchain | #708 | `bench` 1,4k | `refactor` 1,6k | 6,5k | 52k | 32k | chargement |
|---|---|---|---|---|---|---|---|---|
| 0.25.0 | ROCm 7.2.3 | non | 531 à 534 | 529 à 530 | 585,5 et 584,5 | 523,9 | 560,6 | 24,1 s |
| edge `9974cb4` (#847) | ROCm 10.1 | non | 506 à 516 | 506 à 507 | 551,3 et 550,7 | 493,1 | 527,5 | 14,8 s |
| 0.26.0 (témoin) | ROCm 10.1 | oui | 506 à 516 | 506 à 507 | 552,4 et 551,4 | 492,6 | 528,1 | 15,2 s |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16 sur les deux
  modèles, appel froid compris.
- **Prefill du 27B -4 à -6 %, dû tout entier à ROCm 10.1** : la 0.25.0
  refait la 0.24.0 au point près (524 t/s à 52k), l'image de #847 seule
  perd déjà tout (493), #708 n'y ajoute rien (492,6). C'est l'écart que
  documente l'amont (`ROCM.md` du 27B), un peu plus fort chez nous à long
  contexte (-6 % à 52k contre -4,4 % à 16K chez eux). Pas de ticket : connu
  et attribué ; confirmation chiffrée (tableau de la bissection) en
  commentaire de #768, la PR qui a écrit ce `ROCM.md`, le 28/10/2026. La boucle agentique ne le voit presque pas (prefill 18 s sur
  122, décode 43,6 t/s contre 44,9).
- **Flash-Next : ROCm 10.1 compense le retrait de #758** : prefill court
  +6 %, long -1,2 à -1,4 %, décode en code -2 à -4 %, agentique au même
  niveau (59,4 t/s contre 59,7). Acceptance du MTP 84,4 % contre 89,7 %
  sans effet sur le décode : à revoir à la série suivante.
- **Caches disque des deux Qwen invalidés** (3 ratés
  `no_compatible_boundary` chacun, sans changement de format annoncé) :
  reprise de première série à 93,4 et 93,8 %, comme à chaque invalidation.
- **Chargement** : les 30,9 s du 27B sont un chargement à froid juste après
  le pull de l'image, 14,8 et 15,2 s ensuite (14,5 en 0.23.0) ; les
  148,6 s de Flash-Next en 0.24.0 ne se reproduisent pas (84,6 s, dans
  l'historique de 77 à 115 s).
- **Mémoire inchangée** au total (65 041 et 110 299 Mio) : avec #708 les
  poids passent du RSS du processus à la GTT, la somme mesurée ne bouge
  pas.
- **RSS de la voix et de la transcription après #845** (préchargées par
  `/upstream/<modèle>/health`, `smaps_rollup`) : TTS Base 197 Mio contre
  4,2 Gio le 27/10, ASR 188 Mio contre 1,8 Gio, `Private_Clean` 5,8 et
  2,0 Mio. Aller-retour TTS CustomVoice (`serena`) puis ASR : phrase
  rendue à l'identique. `MemAvailable` à 6,2 Gio avec Flash-Next et les
  deux audio chargés.

## Release v0.24.0 (25/10/2026), montée : Flash-Next seul remesuré sur silentchuck

Image `0f1bc87`. Champs d'échantillonnage llama.cpp neutres acceptés (#732),
#750, `--served-model-name` répétable (#736), EmbeddingGemma 2 (#759, #770,
hors parc). Aucun réglage changé. Flash-Next seul remesuré sur silentchuck,
16/16, cache disque conservé (reprise 98,1 %) : prefill à 52k 1 678 t/s
(1 674 à 1 678 en 0.23.0), à 6,5k 1 576 à 1 586, décode en code 97,0 à 102,2,
agentique 59,7 t/s (58,4 puis 58,7), acceptance 89,7 %, mémoire 110 727 Mio,
chargement 148,6 s (pic non expliqué, non reproduit en 0.26.0).

## Release v0.23.0 (24/10/2026), montée le jour même, Flash-Next remesuré sur silentchuck

Montée acceptée par l'utilisateur le 24/10/2026 après la lecture de la
checklist (Flash-Next seul remesuré : rien ne change pour le 27B ; DeepSeek
non). Image épinglée en `gufo-runtime:0.23.0` (`b26d90e`), digest
`ec8c3f0bf061`, publiée à 10:40 UTC, 19 minutes après la release.
`remesure.sh flashnext` de 14:26 à 14:35 (`remesure.log` de
`~/llm/gufo-test`), puis, le cache disque étant reparti à froid,
`TAG=2026-10-24-0.23.0-passe2 remesure.sh flashnext` de 15:24 à 15:32
(`remesure-passe2.log`) ; journaux agentiques dans
`resultats/agentic/2026-10-24-0.23.0/` et `…-0.23.0-passe2/` (`avant/` =
la série précédente). Le service d'usage réel est relancé à la fin.
Proxy, voix, transcription et image non revérifiés.

Le soir même (`9274dea`, à la demande de l'utilisateur), le 27B passe au
drafter DFlash 2 Q4_K_M que conseille `docs/models/qwen3.8-27b/README.md`
de gufo (z-lab `2d9571f`, Q8_0 du parc avant, mesuré identique le
25/09/2026) et gagne la vision (mmproj BF16 unsloth `4ca7207`, `--mmproj`),
tous deux dans `~/models/gufo/qwen3.8-27b` ; téléchargés par curl aux mêmes
révisions (pas de `hf` sur silentchuck), sha256 conformes à HF. Image
vérifiée : un carré rouge PNG, réponse « Rouge » (`event=vision_prepared`,
928 Mo). `TAG=2026-10-24-0.23.0-27b-q4km remesure.sh 27b` de 23:05 à 23:15
(`remesure-27b-q4km.log`), 16/16, `queue_depth=1` partout, `queue_ms` sous
10 ms. Contre la 0.22.0 en Q8_0 (23/10/2026) : prefill 524,2 t/s à 52k
(523,3), 585 à 586 à 6,5k (584 à 585) ; décode en prose 50,9 / 54,7 / 45,5
t/s (49,0 / 52,6 / 42,8), en code 68,6 / 34,4 / 68,4 (67,6 / 37,1 / 68,1) ;
mémoire 64 905 Mio (63 958 à 64 068 : le mmproj reste résident) ;
chargement 14,5 s ; agentique 44,9 t/s (43,0), acceptance 71,0 % (71,0),
reprise 93,7 % sur cache disque invalidé par le changement (3 ratés
`no_compatible_boundary`) contre 98,5 % sur disque chaud. Le « ? » de
`bench` passe 3 était déjà là le 23/10.

Contenu (notes de release v0.22.0...v0.23.0, diff de documentation lu) :

- **#742, Flash-Next** : deux changements. La boucle du sélecteur bornée
  (débordements de registres 304 contre 18 sous Clang 24, scoreur isolé
  109,3 contre 76,3 µs) n'est compilée qu'à partir de Clang 23 : l'image
  publiée est construite par la toolchain Nix ROCm 7.2.3 / Clang 22
  (`rocm-runtime-7.2.3`, `clang-22.0.0-rocm`, vérifié dans l'image sur
  silentchuck), qui garde le déroulage d'origine, donc sans effet chez
  nous. Les coûts mesurés de la petite tête de brouillon en échantillonné
  (C1, seule requête) valent pour tout compilateur et touchent notre usage
  (pi échantillonne) ; annoncés quasi plats sur la toolchain 7.2.3.
  ROCm 10.1 / Clang 24 reste un build d'évaluation amont (#741, #755,
  `docs/models/qwen3.8-flash-next/ROCM.md`), sans image publiée : décidé de
  rester sur l'image publiée.
- **#733, #739**, Flash-Next : petite tête de brouillon ouverte au greedy
  seul et au greedy avec pénalités ou contraintes ; sans effet sur pi.
- **#734, #738** : poids et shards GGUF lus par la « leaf » `mapped_file`,
  chargement de tous les modèles.
- #700, #751 : EmbeddingGemma 2 sur `/v1/embeddings` (`gufo serve
  embedding`), hors parc. #754 : documentation du portage Windows.

Confrontation des paramètres (24/10/2026) : `gufo serve llm --help`
identique entre les images 0.22.0 et 0.23.0 sur silentchuck (71 lignes),
aucun changement de sens repéré dans le diff de `docs/SERVER.md` et
`docs/CLI.md` pour `serve llm`. Le `--served-model-name` répétable (#736)
est mergé après le tag. Contournements inchangés. #299 toujours ouverte
(correctif long-context `8e509128`, arènes par stream #740) : refus du GGUF
Ornith maintenu. Aucun réglage changé.

Vérifié après les séries : aucun client étranger sur `:8009` (`queue_ms`
au plus 7 puis 88 ms, chaque fois une requête seule en file,
`queue_depth=1`, dont c'est la restauration disque ; le seul `body_bytes`
de 8 Mio est la limite annoncée), aucun `device_lost`,
`generation_failed`, `persistence_incomplete` ni `option_ignored`.

| Flash-Next, 1 session, silentchuck | 0.22.0, disque chaud (23/10, 14:07) | 0.23.0, disque invalidé (24/10, 14:26) | 0.23.0, disque chaud (24/10, 15:24) |
|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK ; `bench` à `?` (94 à 146 tokens) | idem, `bench` à `?` (141 à 197 tokens) | idem, `bench` à `?` (93 à 197 tokens) |
| prefill court, 1,4k, `bench` (t/s) | 1 285 à 1 553 | 1 330 à 1 570 | 1 056 à 1 572 |
| prefill court, 1,6k, `refactor` (t/s) | 1 381 à 1 545 | 1 411 à 1 551 | 1 405 à 1 554 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 568 et 1 561 / 1 668,3 / 1 676,2 | 1 581 et 1 588 / 1 678,3 / 1 686,7 | 1 578 et 1 583 / 1 674,4 / 1 684,4 |
| décode code (t/s) | 96,0 / 94,3 / 92,4 | 93,7 / 96,4 / 97,7 | 94,9 / 93,9 / 95,3 |
| chargement (banc), mémoire | 80,4 s, 110 277 Mio | 86,6 s, 110 391 Mio | 83,5 s, 111 189 Mio |
| tour 2 du cache, premier token | 0,154 s | 0,153 s | 0,154 s |
| agentique, cache disque | 16/16, 56 requêtes, repris 98,1 %, prefill 5 s, décode 70 s à 61,0 t/s, acceptance 89,5 % | 16/16, 51 requêtes, repris 93,7 %, prefill 7 s, décode 67 s à 58,4 t/s, acceptance 89,7 % | 16/16, 49 requêtes, repris 98,9 %, prefill 4 s, décode 63 s à 58,7 t/s, acceptance 89,7 % |
| reprises disque / RAM / ratés | 4 / 52 / 0 | 0 / 48 / 3 (`no_compatible_boundary`) | 4 / 45 / 0 |
| points de reprise disque écrits | 1 (59 refus `min_step`) | 3 (45 refus `min_step`) | 0 (49 refus `min_step`) |
| tokens générés (boucle) | 4 271 | 3 914 | 3 692 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 147 ms | 146 ms | 146 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16 dans les deux
  séries.
- **Cache disque de Flash-Next invalidé**, sans changement de format
  annoncé : la première série recalcule les trois débuts de conversation,
  la seconde les reprend par le disque, sans raté, à 98,9 %.
- **Banc HTTP au niveau de la 0.22.0** : prefill à 52k 1 674 à 1 678 t/s
  contre 1 668, décode en code 93,7 à 97,7 contre 92,4 à 96,0. Le 1 056 t/s
  est la première requête `bench` de la seconde série, isolée (1 562 et
  1 572 ensuite).
- **Agentique 58,4 puis 58,7 t/s contre 61,0** (-4 %), acceptance
  inchangée (89,7 %), 3 692 tokens générés contre 4 271 et 63 s de décode
  contre 70 : dans la dispersion d'une série à l'autre (56,8 en 0.21.0).
  Le gain du sélecteur de #742 est invisible, comme attendu sous Clang 22.

Non mesuré : le 27B (rien de neuf hormis la lecture des poids par
`mapped_file`), le service d'usage à deux sessions, DeepSeek.

## Release v0.22.0 (23/10/2026), montée le jour même, 27B et Flash-Next remesurés sur silentchuck

Montée acceptée par l'utilisateur le 23/10/2026 après la lecture de la
checklist (27B et Flash-Next remesurés, DeepSeek non). Image épinglée en
`gufo-runtime:0.22.0` (`533d713`), digest `76bcab3ffea7`, publiée environ
15 minutes après la release (11:02 UTC). `remesure.sh 27b flashnext` de
13:59 à 14:15 (`remesure.log` de `~/llm/gufo-test`), puis, le cache disque
du 27B étant reparti à froid, `TAG=2026-10-23-0.22.0-passe2 remesure.sh
27b` de 14:16 à 14:26 (`remesure-passe2.log`) ; journaux agentiques dans
`resultats/agentic/2026-10-23-0.22.0/` et `…-0.22.0-passe2/` (`avant/` =
la série précédente). Le service d'usage réel est relancé à la fin.
Proxy, voix, transcription et image non revérifiés.

Contenu (notes de release v0.21.0...v0.22.0, diff de documentation lu) :

- **#705, DFlash2 du 27B accéléré**, mergée 20 minutes avant le commit de
  release et absente du CHANGELOG, mais dans le tag (vérifié par la
  comparaison des commits). Le brouillon réutilise l'index de recherche
  dans l'historique du prompt de Flash-Next (copies vérifiées par la cible,
  24 tokens de correspondance, 12 en glouton quand l'acceptance neuronale
  faiblit, sources à cheval sur une frontière de message écartées), les
  pénalités de répétition, fréquence et présence entrent dans la
  probabilité du brouillon, le dernier niveau du prefill ne calcule plus
  que la tuile utile, et deux noyaux de vérification exacts (Q4 à quatre
  tokens, IQ4_XS à cinq). Annoncé en Q4 : recopie échantillonnée 70,4
  contre 77,2 t/s, répétition à 32k 24,0 contre 53,9, mais code 54,9
  contre 54,1, texte mixte 27,0 contre 27,0, prefill à 32k +2 %.
- **#707**, Flash-Next : arène `qfn_mmq` propre à chaque stream HIP
  (justesse, streams concurrents). **#714** : projections BF16 de
  l'indexeur sommées dans l'ordre K pour chaque token (déterminisme).
  **#703** : brouillons MTP échantillonnés sans graine tarifés à
  l'occupation du décode.
- **#677**, cache : RAM libérée avant d'écrire sur disque un checkpoint
  plus gros que la RAM disponible.
- #722 : `detail` des images accepté en `low`, `high`, `original`, traité
  comme `auto`. #711, #713, #729 : « leaves » `src/core/platform/` du
  portage Windows (#254), code POSIX déplacé à l'identique, sans effet.

Confrontation des paramètres (23/10/2026) : `gufo serve llm --help`
identique entre les images 0.21.0 et 0.22.0 sur silentchuck. Aucun
changement du format des instantanés repéré dans le diff, mais le cache
disque du 27B est bien invalidé (#705 change l'état privé du DFlash2).
GGUF servis comparés aux identités publiées par gufo
(`docs/models/*/artifacts/model-identities.json`) et à la tête des repos
HF : conformes, y compris le 27B UD-Q4_K_XL republié par unsloth le
19/08/2026 (sha256 `3f227079…` vérifié sur silentchuck) ; seul écart, le
drafter DFlash2 en Q8_0 au lieu du Q4_K_M conseillé, déjà connu. Les
têtes MTP republiées par unsloth les 05 et 06/10 sont les variantes non
shared, que gufo n'utilise pas. Contournements inchangés. #299 toujours
ouverte (rebasée sur la 0.21.0) : refus du GGUF Ornith maintenu.

Vérifié après les séries : aucun client étranger sur `:8009` (`queue_ms`
au plus 62 ms pour Flash-Next et 104 ms pour le 27B, chaque fois une
requête seule en file, `queue_depth=1`, dont c'est la restauration disque,
`cache_restore_ms` 54 à 102 ms ; le seul `body_bytes` de 8 Mio est la
limite annoncée), aucun `device_lost`, `generation_failed`,
`persistence_incomplete` ni `option_ignored` ; seule erreur, le
`failed to preload … 404` connu du lancement.

| 27B, 1 session, silentchuck | 0.21.0, disque chaud (22/10, 14:28) | 0.22.0, disque invalidé (23/10, 13:59) | 0.22.0, disque chaud (23/10, 14:16) |
|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK ; un `bench` à `?` | sanity, aiguilles, tour 2 à 100 % : OK | idem ; un `bench` à `?` |
| prefill court, 1,4k, `bench` (t/s) | 523 à 524 | 528 à 532 | 528 à 529 |
| prefill court, 1,6k, `refactor` (t/s) | 521 à 522 | 527,5 à 529 | 526 à 527 |
| prefill à 6,5k / 52k / 32k (t/s) | 580 et 579 / 515,2 / 552,1 | 586 et 585 / 524,5 / 561,7 | 585 et 584 / 523,3 / 560,9 |
| décode code (t/s) | 67,3 / 66,7 / 67,7 | 68,2 / 35,0 / 68,7 | 67,6 / 37,1 / 68,1 |
| décode prose, `bench` (t/s) | 47,8 / 42,7 / 48,7 | 48,0 / 51,2 / 44,7 | 49,0 / 52,6 / 42,8 |
| chargement (banc), mémoire | 13,3 s, 63 871 Mio | 24,4 s, 64 068 Mio | 14,3 s, 63 958 Mio |
| tour 2 du cache, premier token | 0,422 s | 0,437 s | 0,422 s |
| agentique, cache disque | 16/16, 51 requêtes, repris 98,4 %, prefill 11 s, décode 100 s à 43,8 t/s, acceptance 70,0 % | 16/16, 49 requêtes, repris 93,5 %, prefill 18 s, décode 94 s à 43,2 t/s, acceptance 71,0 % | 16/16, 53 requêtes, repris 98,5 %, prefill 12 s, décode 102 s à 43,0 t/s, acceptance 71,0 % |
| reprises disque / RAM / ratés | 4 / 47 / 0 | 0 / 46 / 3 (`no_compatible_boundary`) | 4 / 49 / 0 |
| points de reprise disque écrits | 0 (66 refus `min_step`) | 3 (60 refus `min_step`) | 0 (68 refus `min_step`) |
| tokens générés (boucle) | 4 388 | 4 051 | 4 365 |
| passes 1/2/3 (s) | 45,0 / 36,7 / 34,4 | 44,1 / 33,4 / 38,9 | 42,5 / 43,4 / 32,5 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 336 ms | 335 ms | 336 ms |

| Flash-Next, 1 session, silentchuck | 0.21.0, disque chaud (22/10, 14:35) | 0.22.0, disque chaud (23/10, 14:07) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK ; `bench` à `?` (146 à 198 tokens) | idem, `bench` à `?` (94 à 146 tokens) |
| prefill court, 1,4k, `bench` (t/s) | 1 281 à 1 558 | 1 285 à 1 553 |
| prefill court, 1,6k, `refactor` (t/s) | 1 353 à 1 535 | 1 381 à 1 545 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 563 et 1 578 / 1 670,7 / 1 651,7 | 1 568 et 1 561 / 1 668,3 / 1 676,2 |
| décode code (t/s) | 94,0 / 95,0 / 92,4 | 96,0 / 94,3 / 92,4 |
| chargement (banc), mémoire | 93,3 s, 110 792 Mio | 80,4 s, 110 277 Mio |
| tour 2 du cache, premier token | 0,169 s | 0,154 s |
| agentique, cache disque | 16/16, 51 requêtes, repris 98,8 %, prefill 4 s, décode 69 s à 56,8 t/s, acceptance 89,7 % | 16/16, 56 requêtes, repris 98,1 %, prefill 5 s, décode 70 s à 61,0 t/s, acceptance 89,5 % |
| reprises disque / RAM / ratés | 4 / 47 / 0 | 4 / 52 / 0 |
| points de reprise disque écrits | 0 (47 refus `min_step`) | 1 (59 refus `min_step`) |
| tokens générés (boucle) | 3 939 | 4 271 |
| passes 1/2/3 (s) | 27,0 / 23,5 / 27,6 | 24,8 / 32,3 / 23,0 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 159 ms | 147 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16 sur les deux
  modèles et les trois séries.
- **Cache disque du 27B invalidé**, sans changement de format annoncé :
  la première série recalcule les trois débuts de conversation, la seconde
  les reprend par le disque, sans raté, à 98,5 %. Flash-Next garde son
  cache (98,1 %, 4 reprises disque dès la première série).
- **27B, #705 invisible dans notre boucle** : prefill +1 à 2 % à toutes
  les longueurs (le dernier niveau allégé), agentique 43,0 à 43,2 t/s
  contre 43,8, acceptance 71,0 % contre 70,0 : nos scénarios recopient peu
  de passages longs, et le gain annoncé porte sur la recopie. La passe 2
  du `refactor` (échantillonnée) part dans les deux séries en prose de
  réflexion (« J'ai commencé à répondre mais j'ai coupé… ») au lieu des
  blocs de code, d'où 35,0 et 37,1 t/s contre 66,7 en 0.21.0 ; même
  passe à 41,0 en 0.20.0. Contenu de la réponse, pas lenteur du moteur, à
  suivre si cela se répète.
- **Flash-Next au niveau de la 0.21.0** au banc HTTP ; agentique 61,0 t/s
  contre 56,8 avec la même acceptance, et 330 tokens générés de plus ;
  chargement 80 s contre 93. #707 et #714 sont des corrections de justesse
  sans effet visible ici.

Non mesuré : la vision des deux Qwen (#722), le service d'usage à deux
sessions (#707 concerne les streams concurrents), DeepSeek.

## Release v0.21.0 (22/10/2026), montée le jour même, 27B et Flash-Next remesurés sur silentchuck

Montée acceptée par l'utilisateur le 22/10/2026 après la lecture de la
checklist (27B et Flash-Next remesurés, DeepSeek non). Image épinglée en
`gufo-runtime:0.21.0` (`807f759`), digest `2b481357c27c`, publiée à
12:04 UTC, 15 minutes après la release. `remesure.sh 27b flashnext` de
14:10 à 14:27 (`remesure.log` de `~/llm/gufo-test`), puis
`TAG=2026-10-22-0.21.0-passe2 remesure.sh 27b flashnext` de 14:28 à 14:45
(`remesure-passe2.log`) ; journaux agentiques dans
`resultats/agentic/2026-10-22-0.21.0/` et `…-0.21.0-passe2/` (`avant/` = la
série précédente). Le service d'usage réel est relancé à la fin (Flash-Next
préchargé). Proxy, voix, transcription et image non revérifiés.

Contenu (notes de release v0.20.0...v0.21.0, diff de documentation lu) :

- **#688, capture du prompt DFlash2 du 27B en mémoire épinglée bornée**,
  mergée 1 h 30 avant le commit de release et absente du CHANGELOG, mais
  dans le tag (vérifié par la comparaison des commits). Depuis #653 le
  runtime ROCr patché rend lentes les grandes copies vers la mémoire non
  épinglée ; chaque session épingle désormais 400 Mio au chargement (au
  plus 4 096 lignes × 5 couches × 5 120 × 4 o), comptés dans le
  `ResourceLedger` du cache **en plus** de son budget
  (`slot_pinned_bytes=419430400` dans `event=configured`). Annoncé : prefill
  froid -1,5 à -2,5 % de temps, premier token d'un voisin après annulation
  de 235 à 205 ms.
- **#699, décode échantillonné de Flash-Next** : candidats exacts choisis
  sur le GPU (top-k borné, tokens pénalisés compris), proposition neuronale
  sautée sur une copie déjà établie (24 tokens et au moins trois copies),
  descripteur RoPE d'image préparé avant la capture des graphes texte.
  Annoncé : +1 à 2,5 % en recopie de code, plat en code neuf et en
  réflexion ; C2 glouton mixte non conclusif.
- **#350, YaRN en option** pour Flash-Next au-delà de son contexte natif de
  262144 : `--enable-yarn` exigé au-dessus, refusé à 262144 et en dessous,
  facteur = contexte / 262144 appliqué à toutes les requêtes. Sans objet
  chez nous (`--context 262144`). Le format des instantanés passe de 14 à
  15 et invalide une fois le cache disque de Flash-Next.
- #709 (`os_info`) et #702 (banc amont interrompu) : outillage, sans effet.

Confrontation des paramètres (22/10/2026) : `gufo serve llm --help`
comparé entre les images 0.20.0 et 0.21.0 sur silentchuck, une seule
ligne ajoutée, `--enable-yarn`. Contournements inchangés : staging 8 Gio
pour DeepSeek seul ; `ttl: 60`, `capabilities.context` et GGUF refusés.
#299 toujours ouverte (les 0 brouillons DFlash2 du 35B venaient de leur
conversion, numpy 1.26 sous Python 3.14) : refus du GGUF Ornith maintenu.

Vérifié après les séries : aucun client étranger sur `:8009` (`queue_ms`
au plus 15 ms ; le seul `body_bytes` de 8 Mio est la limite annoncée par
`event=listening`), aucun `device_lost`, `generation_failed`,
`persistence_incomplete` ni `option_ignored` ; seule erreur, le
`failed to preload … 404` connu du lancement.

| 27B, 1 session, silentchuck | 0.20.0, disque chaud (21/10, 16:39) | 0.21.0, disque invalidé (22/10, 14:10) | 0.21.0, disque chaud (22/10, 14:28) |
|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK ; un `bench` à `?` | sanity, aiguilles, tour 2 à 100 % : OK | idem ; un `bench` à `?`, code juste coupé à 1 000 tokens avant `class Inventory`, comme en 0.20.0 |
| prefill court, 1,4k, `bench` (t/s) | 512 à 522 | 520 à 529 | 523 à 524 |
| prefill court, 1,6k, `refactor` (t/s) | 513 à 514 | 523 à 525 | 521 à 522 |
| prefill à 6,5k / 52k / 32k (t/s) | 566 et 566 / 505,5 / 541,9 | 581 et 580 / 515,5 / 553,4 | 580 et 579 / 515,2 / 552,1 |
| décode code (t/s) | 67,4 / 41,0 / 67,3 | 67,4 / 66,7 / 60,8 | 67,3 / 66,7 / 67,7 |
| décode prose, `bench` (t/s) | 40,3 / 47,6 / 50,9 | 48,3 / 45,7 / 48,9 | 47,8 / 42,7 / 48,7 |
| chargement (banc), mémoire | 25,5 s | 26,2 s, 64 020 Mio | 13,3 s, 63 871 Mio |
| tour 2 du cache, premier token | 0,423 s | 0,424 s | 0,422 s |
| agentique, cache disque | 16/16, 54 requêtes, repris 98,2 %, prefill 12 s, décode 106 s à 42,5 t/s, acceptance 72,1 % | 16/16, 49 requêtes, repris 93,5 %, prefill 16 s, décode 101 s à 44,3 t/s, acceptance 72,1 % | 16/16, 51 requêtes, repris 98,4 %, prefill 11 s, décode 100 s à 43,8 t/s, acceptance 70,0 % |
| reprises disque / RAM / ratés | 4 / 50 / 0 | 0 / 46 / 3 (`no_compatible_boundary`) | 4 / 47 / 0 |
| points de reprise disque écrits | 0 (67 refus `min_step`) | 3 (51 refus `min_step`) | 0 (66 refus `min_step`) |
| tokens générés (boucle) | 4 487 | 4 484 | 4 388 |
| passes 1/2/3 (s) | 43,6 / 38,6 / 40,2 | 47,1 / 35,6 / 36,4 | 45,0 / 36,7 / 34,4 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 334 ms | 335 ms | 336 ms |

| Flash-Next, 1 session, silentchuck | 0.20.0 (21/10, 15:48) | 0.21.0, disque invalidé (22/10, 14:18) | 0.21.0, disque chaud (22/10, 14:35) |
|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK ; `bench` à `?` (appels d'outils en texte) | idem, `bench` à `?` comme depuis la 0.19.0 (92 à 194 tokens) | idem (146 à 198 tokens) |
| prefill court, 1,4k, `bench` (t/s) | 1 244 à 1 558 | 1 304 à 1 557 | 1 281 à 1 558 |
| prefill court, 1,6k, `refactor` (t/s) | 1 359 à 1 546 | 1 368 à 1 541 | 1 353 à 1 535 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 453 et 1 580 / 1 664,4 / 1 681,0 | 1 432 et 1 575 / 1 673,0 / 1 677,8 | 1 563 et 1 578 / 1 670,7 / 1 651,7 |
| décode code (t/s) | 97,8 / 95,1 / 55,9 | 94,7 / 90,8 / 90,5 | 94,0 / 95,0 / 92,4 |
| chargement (banc), mémoire | 102,3 s, 110 584 Mio | 97,3 s, 110 725 Mio | 93,3 s, 110 792 Mio |
| tour 2 du cache, premier token | 0,168 s | 0,169 s | 0,169 s |
| agentique, cache disque | 16/16, 53 requêtes, repris 98,4 %, prefill 5 s, décode 75 s à 58,4 t/s, acceptance 88,0 % | 16/16, 51 requêtes, repris 93,3 %, prefill 7 s, décode 65 s à 59,2 t/s, acceptance 89,7 % | 16/16, 51 requêtes, repris 98,8 %, prefill 4 s, décode 69 s à 56,8 t/s, acceptance 89,7 % |
| reprises disque / RAM / ratés | 4 / 49 / 0 | 0 / 48 / 3 (`no_compatible_boundary`) | 4 / 47 / 0 |
| points de reprise disque écrits | 0 (59 refus `min_step`) | 3 (45 refus `min_step`) | 0 (47 refus `min_step`) |
| tokens générés (boucle) | 4 365 | 3 843 | 3 939 |
| passes 1/2/3 (s) | 30,7 / 30,5 / 23,7 | 26,6 / 21,9 / 26,2 | 27,0 / 23,5 / 27,6 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 149 ms | 146 ms | 159 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16 sur les deux
  modèles et les deux séries.
- **Cache disque invalidé sur les deux Qwen**, pas sur Flash-Next seul
  comme l'annonce #350 : la première série recalcule les trois débuts de
  conversation des deux modèles, la seconde les reprend par le disque, sans
  raté, à 98,4 et 98,8 % (98,2 et 98,4 % en 0.20.0).
- **27B, #688 visible** : prefill +2 % à toutes les longueurs (515 contre
  505,5 t/s à 52k, 580 contre 566 à 6,5k, 522 à 525 contre 513 à 514 au
  refactor), dans la fourchette annoncée. Les 400 Mio épinglés ne se voient
  pas dans la mémoire relevée (63 871 à 64 020 contre 64 398 Mio). Décode
  et agentique au même niveau ; les passes 2 et 3 plus courtes de 2 à 6 s.
- **Flash-Next au niveau de la 0.20.0** : prefill identique, décode en code
  90 à 95 t/s (sans la passe de prose de raisonnement de la 0.20.0),
  agentique 56,8 à 59,2 t/s contre 58,4 ; le gain de #699, annoncé à 1 à
  2,5 % en recopie, est sous le bruit de notre banc. Boucle plus courte
  (passes de 22 à 28 s contre 24 à 31), mais avec 400 à 500 tokens générés
  de moins : réponses plus courtes, pas un gain de débit.

Non mesuré : la vision des deux Qwen (#699 touche la reprise d'image de
Flash-Next), le service d'usage à deux sessions (#688 y épinglerait
800 Mio pour le 27B), DeepSeek.

## Release v0.20.0 (21/10/2026), montée le jour même, les trois modèles remesurés sur silentchuck

Montée demandée par l'utilisateur le 21/10/2026 après la lecture de la
checklist (0.20.0, dossier de cache propre au 27B, 27B, Flash-Next et
DeepSeek remesurés). Image épinglée en `gufo-runtime:0.20.0` (`2021203`),
digest `7d634b171e67`, publiée à 11:51 UTC, 18 minutes après la release.
`remesure.sh 27b flashnext deepseek` de 15:40 à 16:20 (`remesure.log` de
`~/llm/gufo-test`), puis `TAG=2026-10-21-0.20.0-passe2 remesure.sh 27b` de
16:39 à 16:48 (`remesure-passe2.log`) ; journaux agentiques dans
`resultats/agentic/2026-10-21-0.20.0/` et `…-0.20.0-passe2/` (`avant/` = la
série 0.19.0 du 20/10 pour les deux Qwen, la série 0.2.0 du 29/09 pour
DeepSeek). Le service d'usage réel est relancé à la fin (Flash-Next
préchargé). Proxy, voix, transcription et image non revérifiés.

Contenu (notes de release v0.19.0...v0.20.0, diff de documentation lu) :

- **#540, cache par composants pour le 27B**, en AR comme en DFlash2 :
  points de reprise avec KV, état récurrent, identité des images, frontière
  échantillonnée et état du drafter DFlash2 ; prefill achevé gardé après
  annulation ; MTP non pris en charge sur le 27B. Mêmes règles que
  Flash-Next depuis la 0.14.0 (`docs/SERVER.md`, `docs/CLI.md`) : un seul
  serveur possède son dossier et y supprime au démarrage les `*.kvc` de
  l'ancien format, ceux des autres modèles compris ;
  `--cache-disk-staging-bytes` ignoré (`event=option_ignored`), tampon
  interne de 1 Mio. **yaml changé, accepté par l'utilisateur avant
  l'épinglage** : dossier `GUFO_CACHE/qwen3.8-27b` (créé par
  `rt_gufo_avant_demarrage`), staging retiré de la ligne du 27B. Sans cela,
  le 27B effaçait le cache de DeepSeek, resté seul dans `GUFO_CACHE` avec
  ses 8 Gio de staging (`docs/SERVER.md` : « For DeepSeek, … »). Le
  `QUALITY.md` du 27B garde un échec strict en vision Q4 (prefill à froid
  contre historique décodé) ; le rollback spéculatif ne recopie plus les
  lignes d'attention (décode DFlash2 concurrent revenu à 53 ms par token).
- **#676**, plus de `"\n"` comme contenu entre des appels d'outils
  parallèles : la ligne de suivi de `GUFO.md` est retirée.
- **#680** (cache sans réinitialisations répétées ni recherches complètes),
  **#681** (petites projections F16/BF16 de Flash-Next), **#683** (lignes
  n-gram préchargées entre points de reprise), **#609** (chargement de
  DeepSeek quand les poids dépassent le pool du device), **#686**
  (`Expect: 100-continue`). #690 (prefill large de Flash-Next) est mergée
  25 minutes avant le commit de release mais absente du CHANGELOG.

Confrontation des paramètres (21/10/2026) : `gufo serve llm --help`
comparé entre les images 0.19.0 et 0.20.0 sur silentchuck, identique.
`gufo-amont.sh diff` veut les tags avec leur `v` (`0.19.0 0.20.0` répond
404). Contournements : staging 8 Gio gardé pour DeepSeek seul ; `ttl: 60`,
`capabilities.context` et GGUF refusés inchangés. #299 toujours ouverte
(rebasée sur `f020bd3a`, échecs MTP au redémarrage du cache disque encore
ouverts) : refus du GGUF Ornith maintenu.

Vérifié après la série : `gufo-cache/qwen3.8-27b` à 10 Go, les `*.kvc` de
DeepSeek intacts dans `gufo-cache`, aucun `option_ignored`, aucun
`device_lost`, `generation_failed` ni `persistence_incomplete` ; seule
erreur, le `failed to preload … 404` connu du lancement.

| 27B, 1 session, silentchuck | 0.19.0 (20/10, 14:39) | 0.20.0, dossier neuf (21/10, 15:40) | 0.20.0, disque chaud (21/10, 16:39) |
|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK | idem ; un `bench` à `?`, code juste coupé à 1 000 tokens avant `class Inventory` |
| prefill court, 1,4k, `bench` (t/s) | 510 à 529 | 516 à 528 | 512 à 522 |
| prefill court, 1,6k, `refactor` (t/s) | 509 à 511 | 511 à 514 | 513 à 514 |
| prefill à 6,5k / 52k / 32k (t/s) | 563 et 563 / 505,5 / 540,8 | 567 et 567 / 505,9 / 542,2 | 566 et 566 / 505,5 / 541,9 |
| décode code (t/s) | 66,1 à 67,3 | 67,2 / 44,8 / 67,3 | 67,4 / 41,0 / 67,3 |
| décode prose, `bench` (t/s) | 47,5 / 47,7 / 49,9 | 47,4 / 45,3 / 42,9 | 40,3 / 47,6 / 50,9 |
| chargement (banc / boucle), mémoire | 39,1 s, 82 160 Mio | 24,7 / 26,3 s, 64 398 Mio | 25,5 / 14,8 s |
| tour 2 du cache, premier token | 0,548 s | 0,421 s | 0,423 s |
| agentique, cache disque | 16/16, 52 requêtes, repris 98,4 %, prefill 12 s, décode 106 s à 42,7 t/s, acceptance 70,8 % | 16/16, 50 requêtes, repris 93,7 %, prefill 17 s, décode 99 s à 44,3 t/s, acceptance 70,0 % | 16/16, 54 requêtes, repris 98,2 %, prefill 12 s, décode 106 s à 42,5 t/s, acceptance 72,1 % |
| reprises disque / RAM / ratés | 3 / 49 / 0 | 0 / 47 / 3 (`no_compatible_boundary`) | 4 / 50 / 0 |
| points de reprise disque écrits | 0 (96 refus `min_step`) | 3 (56 refus `min_step`) | 0 (67 refus `min_step`) |
| tokens générés (boucle) | 4 506 | 4 374 | 4 487 |
| passes 1/2/3 (s) | 38,7 / 37,9 / 46,7 | 44,4 / 37,4 / 35,6 | 43,6 / 38,6 / 40,2 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 348 ms | 334 ms | 334 ms |

| Flash-Next, 1 session, silentchuck | 0.19.0 (20/10, 14:46) | 0.20.0 (21/10, 15:48) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK ; `bench` à `?` comme en 0.19.0 (appels d'outils en texte, 146 tokens) |
| prefill court, 1,4k, `bench` (t/s) | 1 284 à 1 554 | 1 244 à 1 558 |
| prefill court, 1,6k, `refactor` (t/s) | 1 363 à 1 546 | 1 359 à 1 546 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 347 et 1 560 / 1 666,8 / 1 679,2 | 1 453 et 1 580 / 1 664,4 / 1 681,0 |
| décode code (t/s) | 89,1 à 93,7 | 97,8 / 95,1 / 55,9 (la troisième passe raisonne en prose dans la réponse, texte cohérent) |
| chargement (banc / boucle), mémoire | 96,8 / 123,3 s, 110 727 Mio | 102,3 / 157,9 s, 110 584 Mio |
| tour 2 du cache, premier token | 0,174 s | 0,168 s |
| agentique, cache disque | 16/16, 51 requêtes, repris 98,6 %, prefill 5 s, décode 65 s à 59,5 t/s, acceptance 88,4 % | 16/16, 53 requêtes, repris 98,4 %, prefill 5 s, décode 75 s à 58,4 t/s, acceptance 88,0 % |
| reprises disque / RAM / ratés | 4 / 47 / 0 | 4 / 49 / 0 |
| points de reprise disque écrits | 0 (54 refus `min_step`) | 0 (59 refus `min_step`) |
| tokens générés (boucle) | 3 844 | 4 365 |
| passes 1/2/3 (s) | 26,4 / 26,1 / 21,9 | 30,7 / 30,5 / 23,7 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 158 ms | 149 ms |

| DeepSeek V4 Flash, 1 session, silentchuck | 0.2.0 (29/09, agentique seul) | 0.20.0 (21/10, 15:53) |
|---|---|---|
| banc HTTP, justesse | — | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,5k / 1,6k (t/s) | — | 390 à 423 / 431 à 432 |
| prefill à 5,3k / 42k / 26k (t/s) | — | 441 et 442 / 454,5 / 459,6 |
| décode code / prose (t/s) | — | 38,5 à 38,9 / 30,7 à 35,5 |
| chargement (banc / boucle), mémoire | 71,6 s (boucle) | 172,4 / 287,2 s, 114 448 Mio |
| tour 2 du cache, premier token | — | 0,837 s |
| agentique, cache disque | 16/16, 52 requêtes, repris 88,9 %, prefill 51 s, décode 331 s à 27,3 t/s, acceptance 73,0 % | 16/16, 62 requêtes, repris 92,2 %, prefill 54 s, décode 249 s à 29,6 t/s, acceptance 87,1 % |
| reprises disque / RAM / ratés | 12 / 37 / 3 (`no_checkpoint` 1, `prefix_changed` 2) | 0 / 58 / 4 (`no_checkpoint` 1, `prefix_changed` 3) |
| points de reprise disque écrits | 72 (aucun refus) | 6 (138 refus `min_step`) |
| tokens générés (boucle) | 9 044 | 7 373 |
| passes 1/2/3 (s) | — | 91,5 / 144,8 / 68,0 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 574 ms | 696 ms |

Comparaison aux tables « single user » des `BENCHMARKS.md` de gufo v0.20.0
(Q4 DFlash2 mesurée le 19/10, Q4 MTP le 18/10, IQ2XXS DSpark le 24/09 ;
glouton, profil `performance`, sans puissance publiée), à la demande de
l'utilisateur. L'annonce est ramenée à la limite de silentchuck (PPT
110 W) par l'effet mesuré le 13/10 en 0.13.0 sur Flash-Next : −4,7 % de
prefill à 52k, −2,2 % de décode agentique. Prefill annoncé moyenné sur la
longueur de nos prompts (gufo mesure 2 048 tokens après un préfixe en
cache, nos prompts partent de zéro) ; décode comparé à la ligne « texte
répétitif », la plus proche d'une réécriture de code, nos bancs
échantillonnant à 0,7. Médianes, les deux séries du 27B réunies :

| part de l'annonce ramenée à 110 W | prefill ~1,5k | prefill 6,5k (5,3k) | prefill 52k (42k) | décode en code |
|---|---|---|---|---|
| 27B | 96 % (514 contre 534 t/s) | 110 % | 121 % | 106 % (67,2 contre 63,3) |
| Flash-Next | 94 % (1 536 contre 1 633) | 94 % | 107 % | 83 % (95,1 contre 114,3) |
| DeepSeek | 99 % (427 contre 430) | 108 % | 128 % | 150 % (38,9 contre 26,0) |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16 sur les trois
  modèles, aucune erreur dans les journaux de gufo hors le `404` connu.
- **27B, nouveau cache** : la première série, sur un dossier vide,
  recalcule les trois débuts de conversation (1 542 à 1 589 tokens),
  comme Flash-Next à sa première série en 0.14.0 ; la seconde, sur disque
  chaud, les reprend par le disque, sans raté, à 98,2 %. Mémoire en
  baisse de 17,8 Gio au banc HTTP (64 398 contre 82 160 Mio), tour 2 du
  cache à 0,42 s contre 0,55. Banc HTTP au niveau de la 0.19.0 ; le décode
  en code dépend de l'acceptance (deux régimes, 41 à 45 et 67 t/s, une
  passe sur trois dans le bas à chaque série), agentique au même niveau.
- **Flash-Next au niveau de la 0.19.0** : prefill identique, décode en code
  un peu plus haut sur deux passes (95 et 98 contre 89 à 94 t/s), boucle
  plus longue de 11 s (521 tokens générés de plus). Chargement plus long
  (158 s dans la boucle contre 123), sans explication.
- **DeepSeek** : décode agentique +8 % et acceptance +14 points contre la
  0.2.0, sa dernière mesure trois semaines plus tôt. **Chargement à 172 puis 287 s contre
  72 s** : #609 change le chargement de DeepSeek au-delà du pool du device,
  à vérifier au prochain chargement (cache de pages, ordre des bancs).
- **Contre l'annonce** : prefill court à 94 à 99 %, cohérent avec la
  limite de puissance. Prefill long au-dessus de l'annonce : effet de
  méthode (prompt depuis zéro contre 2 048 tokens à une profondeur donnée),
  pas un gain. Seul vrai retard, le décode de Flash-Next (83 %),
  échantillonnage à 0,7 contre glouton. DeepSeek au-dessus parce que son
  annonce date de la 0.1.x.

Non mesuré : la vision des deux Qwen (#540 garde un échec strict en
vision Q4), le service d'usage à deux sessions, la reprise après crash du
nouveau cache du 27B.

## Release v0.19.0 (20/10/2026), montée le jour même, 27B et Flash-Next remesurés sur silentchuck

Montée demandée par l'utilisateur le 20/10/2026 après la lecture de la
checklist (0.19.0, 27B et Flash-Next remesurés). Image épinglée en
`gufo-runtime:0.19.0` (`c8d88a8`), digest `51be93845170`, publiée à
11:21 UTC, 14 minutes après la release. Aucun réglage changé.
`remesure.sh 27b flashnext` de 14:38 à 14:55 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-10-20-0.19.0/` (`avant/` = la série 0.18.0 du
19/10 pour Flash-Next, la série 0.15.1 du 15/10 pour le 27B). Banc HTTP :
12 requêtes reçues par modèle, toutes du banc. Le service d'usage réel est
relancé à la fin (`gufo-8009` répond, Flash-Next préchargé). Proxy, voix,
transcription et image non revérifiés.

Contenu (notes de release v0.18.0...v0.19.0, diff de documentation lu) :

- **#655, petite tête MTP pour les requêtes échantillonnées** sur un
  serveur à plusieurs sessions (Flash-Next) : concerne le service d'usage
  (`--sessions 2`), pas le banc, qui tourne à une session.
- **#664, brouillons MTP gloutons tarifés à l'occupation du décode**
  (Flash-Next) et **#667, somme des blocs q8_1 corrigée** (Flash-Next).
- **#660, vérification du 27B en wave64** : annoncée à sorties identiques
  (QUALITY.md du 27B, revue du 19/10).
- **#669, `/props` au format de llama-server** : modèle, build, contexte,
  sessions, échantillonnage par défaut, vision. Étudié pour llm-proxy le
  20/10 : rien à en tirer, le contexte vient déjà du `/v1/models` de
  llama-swap (`meta.n_ctx`), et derrière llama-swap `/props` ne se lit
  qu'en chargeant le modèle (`/upstream/<modèle>/props`).
- **#672, Claude Code déclaré non pris en charge avec Qwen** (doc) : les
  rappels `system` de Claude Code sont remontés en tête et tout
  l'historique est recalculé à chaque tour (#522). Mesuré le 20/10 sur la
  0.18.0 : par llm-proxy, qui les laisse à leur place en message `user`,
  le préfixe reste stable (127 à 141 tokens recalculés par tour contre
  1 091 à 2 363 en direct) ; commentaire posté sur #522. Réponse du
  mainteneur le jour même : pas dans gufo, Qwen n'a pas été entraîné sur
  cette forme et aucun autre moteur ne réécrit les rôles ainsi ; Qwen Code
  met lui-même ses rappels dans le message user, en blocs
  `<system-reminder>` (fermeture de #523). Cet enveloppement, essayé dans
  llm-proxy le même jour, en a été retiré à la demande de l'utilisateur :
  le proxy reste tel quel. Remesuré ensuite sur la 0.19.0 : en direct, le
  cache plafonne à 15 782 tokens et chaque tour en recalcule 1 111 à
  3 797 ; par le proxy, 127 à 141 (premier token 0,42 s contre 0,9 à
  3,0 s). Ligne #522 retirée du tableau.
- Hors release, sur `main` après la 0.19.0 : **#676**, plus de `"\n"` comme
  contenu entre des appels d'outils parallèles.

Confrontation des paramètres (20/10/2026) : `gufo serve llm --help`
comparé entre les images 0.18.0 et 0.19.0 sur silentchuck, identique.
Contournements inchangés (staging 8 Gio du 27B, `ttl: 60` des voix et de
la transcription, `capabilities.context`, GGUF refusés). Tickets suivis :
#299 toujours ouverte ; #524 ajoutée au tableau (budget par requête sur
Chat Completions, attendu par llm-proxy).

| Flash-Next, 1 session, silentchuck | 0.18.0 (19/10, 22:08) | 0.19.0 (20/10, 14:46) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4k, `bench` (t/s) | 1 301 à 1 566 | 1 284 à 1 554 |
| prefill court, 1,6k, `refactor` (t/s) | 1 391 à 1 533 | 1 363 à 1 546 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 547 et 1 569 / 1 672,1 / 1 651,4 | 1 347 et 1 560 / 1 666,8 / 1 679,2 |
| décode code (t/s) | 89,9 à 92,8 (acceptance 90,6 à 91,8 %) | 89,1 à 93,7 (acceptance 91,8 à 92,5 %) |
| décode prose, `bench` (t/s) | 88,1 / 89,6 / 86,4 (acceptance 94,0 / 95,5 / 93,4 %) | 88,6 / 89,2 / 85,4 (acceptance 99,2 / 95,5 / 92,6 %) |
| chargement (`load_completed`), mémoire | 94,8 s, 111 108 Mio | 96,8 s, 110 727 Mio |
| tour 2 du cache, premier token | 0,174 s | 0,174 s |
| agentique, cache disque | 16/16, 53 requêtes, repris 93,8 %, prefill 8 s, décode 73 s à 56,7 t/s, acceptance 93,5 % | 16/16, 51 requêtes, repris 98,6 %, prefill 5 s, décode 65 s à 59,5 t/s, acceptance 88,4 % |
| reprises disque / RAM / ratés | 0 / 50 / 3 (`no_compatible_boundary`) | 4 / 47 / 0 |
| points de reprise disque écrits | 3 (50 refus `min_step`) | 0 (54 refus `min_step`) |
| tokens générés (boucle) | 4 141 | 3 844 |
| passes 1/2/3 (s) | 27,5 / 30,0 / 26,3 | 26,4 / 26,1 / 21,9 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 156 ms | 158 ms |

| 27B, 1 session, silentchuck | 0.15.1 (15/10, 13:09) | 0.19.0 (20/10, 14:39) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4k, `bench` (t/s) | 502 à 520 | 510 à 529 |
| prefill court, 1,6k, `refactor` (t/s) | 502 à 503 | 509 à 511 |
| prefill à 6,5k / 52k / 32k (t/s) | 556 et 556 / 497,3 / 533,5 | 563 et 563 / 505,5 / 540,8 |
| décode code (t/s) | 65,1 à 65,3 | 66,1 à 67,3 (acceptance 96,1 à 97,8 %) |
| décode prose, `bench` (t/s) | 50,0 / 38,9 / 48,1 | 47,5 / 47,7 / 49,9 (acceptance 69,0 / 69,0 / 72,4 %) |
| chargement (`load_completed`), mémoire | 23,8 s (série agentique) | 39,1 s, 82 160 Mio |
| tour 2 du cache, premier token | 0,584 s | 0,548 s |
| agentique, cache disque | 16/16, 49 requêtes, repris 93,6 %, prefill 18 s, décode 101 s à 42,1 t/s, acceptance 70,2 % | 16/16, 52 requêtes, repris 98,4 %, prefill 12 s, décode 106 s à 42,7 t/s, acceptance 70,8 % |
| reprises disque / RAM / ratés | 1 / 45 / 3 (`no_checkpoint` 1, `prefix_changed` 2) | 3 / 49 / 0 |
| points de reprise disque écrits | 3 (78 refus `min_step`) | 0 (96 refus `min_step`) |
| tokens générés (boucle) | 4 237 | 4 506 |
| passes 1/2/3 (s) | 43,2 / 37,4 / 40,1 | 38,7 / 37,9 / 46,7 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 367 ms | 348 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16 sur les deux
  modèles, aucun `persistence_incomplete`, `generation_failed` ni
  `device_lost` dans les journaux de gufo, aucun refus de staging.
- **Flash-Next, banc HTTP au niveau de la 0.18.0** : prefill identique
  à 52k, décode en code et en prose dans la dispersion. Seul le premier
  `prefill4k` est plus bas (1 347 t/s, le second à 1 560) : une passe, sans
  conclusion.
- **Flash-Next, décode agentique +5 % (59,5 contre 56,7 t/s) pour une
  acceptance 5 points plus basse** (88,4 contre 93,5 %) : cohérent avec
  #664, qui propose des brouillons selon leur coût au lieu de les
  maximiser, mais une série seulement. Boucle entière 74,4 s contre 83,8.
- **Plus aucun raté de cache** : les 3 `no_compatible_boundary` de tête
  de boucle de Flash-Next (vus depuis la 0.17.0) et les 3 ratés du 27B ont
  disparu, avec 4 et 3 reprises disque. Le cache disque était chaud (la
  série 0.18.0 de la veille pour Flash-Next) : la disparition des ratés
  n'est pas attribuée à la 0.19.0.
- **27B, contre la 0.15.1 cinq versions plus tôt** : décode en code
  +2 %, prefill +1 à +2 %, agentique au même niveau ; #650 (0.18.0) et
  #660 (0.19.0) annonçaient un gain de décode, petit ici. Décode en prose
  regroupé (47,5 à 49,9 au lieu de 38,9 à 50,0). Chargement 39,1 s contre
  23,8 (cache de pages froid ou non, non vérifié).

Non mesuré : DeepSeek, la vision de Flash-Next, #655 (le banc tourne à une
session, le service à deux), l'effet sur le service d'usage à deux
sessions.

## Release v0.18.0 (19/10/2026), montée le jour même, Flash-Next seul remesuré sur silentchuck

Montée demandée par l'utilisateur le 19/10/2026 après la lecture de la
checklist (0.18.0, Flash-Next seul remesuré). Image épinglée en
`gufo-runtime:0.18.0` (`92cd269`), digest `4d784ef0043e`, publiée à
12:58 UTC, 20 minutes après la release. Aucun réglage changé.
`remesure.sh flashnext` de 22:06 à 22:14 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-10-19-0.18.0/` (`avant/` = la série 0.17.1 du
18/10). Banc HTTP propre : 12 requêtes reçues, toutes du banc, `queue_ms`
au plus 67,6 ms (tour 1 du cache), aucun client étranger. Vérifié après :
`GUFO_IMAGE` en 0.18.0 dans le `.env` d'usage, `gufo-8009` relancé,
`/v1/models` complet, `stop` respecté sur une requête directe à `:8009`.
Proxy, voix, transcription et image non revérifiés.

Contenu (notes de release v0.17.1...v0.18.0, diff de documentation lu) :

- **#653, blocages du prompt et du décode de Flash-Next réduits** : la
  migration de pages de la mémoire hôte suspendait toutes les files GPU du
  processus ; zones de sauvegarde des files, arènes de lancement et de copie
  non paginées dans le patch ROCr embarqué, épinglage long des tampons hôte
  de HIP, cache agrandi par segments d'environ 128 Mio avant le prefill.
  Annoncé : écart maximal entre deux tokens de 98 à 101 ms contre 208 à
  283, prefill inchangé (1 647 contre 1 654 t/s à 16k).
- **#477, instantanés du cache disque hors du cache de pages** et **#637,
  cache de pages récupérable compté comme disponible dans le cgroup** :
  concernent directement notre `--cache-disk` en conteneur.
- **#650, état récurrent dédoublé dans deux tampons au lieu d'être copié**
  (Qwen) : 27B annoncé à sorties identiques, décode amélioré à chaque
  profondeur. Non mesuré ici.
- **#643, changement de sens des outils** : sur Chat et Responses, un
  `strict` absent, `null` ou `false` garde le schéma fourni (champs
  optionnels optionnels, comme llama.cpp) ; Responses tentait avant une
  normalisation stricte. Boucle agentique toujours à 16/16.
- **#524, `--reasoning-budget N`** et ses équivalents par requête
  (`reasoning_budget_tokens`, `thinking.budget_tokens`) ; **non posé** : le
  raisonnement se règle par le client.
- **#638, vocabulaire des sorties structurées préparé au chargement** :
  `event=structured_output_prepared`, 248 320 tokens en 26,4 ms, +32 Mio de
  RSS chez nous. **#645**, cache des images prétraitées (128 Mio, non
  essayé).

Confrontation des paramètres (19/10/2026) : `gufo serve llm --help`
comparé entre les images 0.17.1 et 0.18.0 sur silentchuck, une seule option
ajoutée, `--reasoning-budget` (défaut -1, illimité), aucune retirée, aucun
défaut changé. Contournements inchangés (staging 8 Gio du 27B, `ttl: 60` des
voix et de la transcription, `capabilities.context`, GGUF refusés). Tickets
suivis : seul #299 a bougé (rebasée le 19/10 sur la 0.17.1, MTP de
web2bruno intégré dans `gufo serve` ; toujours ouverte, rien à répondre).

| Flash-Next, 1 session, silentchuck | 0.17.1 (18/10, 15:23) | 0.18.0 (19/10, 22:08) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4k, `bench` (t/s) | 1 276 à 1 566 | 1 301 à 1 566 |
| prefill court, 1,6k, `refactor` (t/s) | 1 427 à 1 553 | 1 391 à 1 533 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 545 et 1 564 / 1 666,8 / 1 677,8 | 1 547 et 1 569 / 1 672,1 / 1 651,4 |
| décode code (t/s) | 93,9 à 96,2 (acceptance 92,6 à 93,9 %) | 89,9 à 92,8 (acceptance 90,6 à 91,8 %) |
| décode prose, `bench` (t/s) | 91,6 / 57,9 / 59,1 (acceptance 97,2 / 72,9 / 81,9 %) | 88,1 / 89,6 / 86,4 (acceptance 94,0 / 95,5 / 93,4 %) |
| chargement (`load_completed`), mémoire | 105,8 s, 111 271 Mio | 94,8 s, 111 108 Mio |
| tour 2 du cache, premier token | 0,174 s | 0,174 s |
| agentique, cache disque | 16/16, 53 requêtes, repris 93,3 %, prefill 8 s, décode 72 s à 58,1 t/s, acceptance 92,3 % | 16/16, 53 requêtes, repris 93,8 %, prefill 8 s, décode 73 s à 56,7 t/s, acceptance 93,5 % |
| reprises disque / RAM / ratés | 0 / 50 / 3 (`no_compatible_boundary`) | 0 / 50 / 3 (`no_compatible_boundary`) |
| points de reprise disque écrits | 3 (50 refus `min_step`) | 3 (50 refus `min_step`) |
| tokens générés (boucle) | 4 167 | 4 141 |
| passes 1/2/3 (s) | 31,5 / 23,4 / 27,9 | 27,5 / 30,0 / 26,3 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 152 ms | 156 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16, aucun refus de
  staging, `persistence_incomplete`, `generation_failed` ni `device_lost`
  dans les journaux de gufo.
- **Prefill au niveau de la 0.17.1** (-1,6 % à 32k, +0,3 % à 52k, prompt
  court dans la dispersion), comme annoncé par #653. Une série.
- **Décode en code -4 %** (89,9 à 92,8 contre 93,9 à 96,2), avec une
  acceptance 2 points plus basse : il suit l'acceptance (texte échantillonné
  différent à chaque passe), sans conclusion sur le moteur. Décode
  agentique -2 % (56,7 contre 58,1 t/s) pour une acceptance de 93,5 %
  contre 92,3 : dans la dispersion d'une série.
- **Décode en prose regroupé** : 86 à 90 t/s sur les trois passes, avec
  une acceptance de 93 à 96 %, au lieu de 58 à 92 en 0.17.1. Les passes
  lentes de la 0.17.1 suivaient leur acceptance ; ce regroupement ne
  prouve pas un gain de #653.
- **Boucle entière 83,8 s contre 82,8 s**, même nombre de tokens générés à
  1 % près ; passe 2 plus longue (`stats.js` à 20,4 s, le modèle écrit une
  valeur attendue fausse dans son test puis la corrige, comme en 0.17.1).
- **Chargement 94,8 s contre 105,8 s** (115,0 s vus par le banc, routeur
  compris) : dans la dispersion déjà notée (79,2 à 105,8 s en 0.17.1).
- **Toujours là** : les 3 ratés `no_compatible_boundary` en tête de boucle
  (cache disque froid, aucune restauration disque, cause non établie), le
  `.out` agentique à 0 token.

Non mesuré : le 27B (#650 le concerne : à remesurer à la prochaine release
qui le touche) et DeepSeek, la vision de Flash-Next, l'effet de #477 et
#637 sur un cache disque qui se remplit (3 écritures seulement dans la
série).

## Release v0.17.1 (18/10/2026), retenue le jour même, Flash-Next seul remesuré sur silentchuck

Montée demandée par l'utilisateur le 18/10/2026 après la lecture de la
checklist (0.17.1, Flash-Next seul remesuré). Image épinglée en
`gufo-runtime:0.17.1` (`951b8d5`), digest `cd509a010995`, publiée à
09:57 UTC, 17 minutes après la release. Aucun réglage changé.
`remesure.sh flashnext` de 14:58 à 15:09 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-10-18-0.17.1/` (`avant/` = la série 0.17.0 du
17/10). **Banc HTTP de cette série faussé** : de 15:00:54 à 15:04:14, cinq
requêtes d'un client étranger au banc (conversations d'agent de 48k à 61k
tokens, corps de 324 à 366 Ko, l'une de 3 306 tokens générés, une autre
annulée) sont arrivées sur `:8009`, que le banc partage avec l'usage réel ;
les mesures à 6,5k, 52k et du cache sont restées en file (jusqu'à 84 s de
`queue_ms`, tour 2 du cache à 36,9 s de premier token pour 0,16 s de
moteur), la troisième passe de `refactor` a été servie en même temps
(58 t/s). Boucle agentique non touchée (aucune requête étrangère, aucune
attente de plus d'une seconde). Banc HTTP seul relancé de 15:21 à 15:26
(`run.sh gufo flashnext`, `run-http-0.17.1-bis.log`), sans autre client :
ce sont ses chiffres ci-dessous. Vérifié après : `GUFO_IMAGE` en 0.17.1
dans le `.env` d'usage, `gufo-8009` relancé, `/v1/models` complet, `stop`
respecté sur une requête directe à `:8009`. Proxy, voix, transcription et
image non revérifiés.

Contenu (notes de release v0.17.0...v0.17.1, diff de documentation lu) :

- **#626, attention moins coûteuse en profondeur** (prefill et décode,
  mergée après la 0.17.0) ; annoncé en AR à 128K : prefill 1 555 t/s contre
  1 517 (+2,5 %), décode 27,8 contre 27,5.
- **#613, contexte répété copié dans les brouillons MTP** (« prompt
  lookup ») : texte identique en amont, nombre de brouillons changé ; en
  échantillonnage, 24 tokens générés concordants exigés avant une copie.
  Nouvelles métriques `gufo_spec_lookup_tokens_total` et
  `gufo_spec_lookup_accepted_tokens_total` (`docs/SERVER.md`). Chez nous,
  dans la boucle agentique : 3 requêtes sur 53 l'utilisent, 17 tokens
  copiés acceptés sur 23 proposés.
- **#633, blocages du cache et du premier prompt de Flash-Next réduits**
  (indexeur préparé avant la disponibilité, scratch réutilisés) et **#636**,
  nouvelles tentatives refusées sur capacité avant la lecture de la requête.

Confrontation des paramètres (18/10/2026) : `gufo serve llm --help` comparé
entre les images 0.17.0 et 0.17.1 sur silentchuck, **strictement
identique** ; le diff de documentation n'ajoute que les deux métriques
ci-dessus. Contournements inchangés (staging 8 Gio du 27B, `ttl: 60` des
voix et de la transcription, `capabilities.context`, GGUF refusés). Tickets
suivis : seul #299 a bougé (commentaire de web2bruno du 17/10 : MTP servi
pour le 35B sur son fork, retours de test demandés à qui sert ce GGUF ;
rien à répondre, Ornith n'est pas servi par gufo).

| Flash-Next, 1 session, silentchuck | 0.17.0 (17/10, 17:50) | 0.17.1 (18/10, 15:23) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4k, `bench` (t/s) | 1 287 à 1 527 | 1 276 à 1 566 |
| prefill court, 1,6k, `refactor` (t/s) | 1 341 à 1 507 | 1 427 à 1 553 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 489 et 1 507 / 1 599,1 / 1 611,6 | 1 545 et 1 564 / 1 666,8 / 1 677,8 |
| décode code (t/s) | 80,7 à 82,0 | 93,9 à 96,2 |
| décode prose, `bench` (t/s) | 77,6 à 88,1 | 91,6 / 57,9 / 59,1 (acceptance 97,2 / 72,9 / 81,9 %) |
| chargement (`load_completed`), mémoire | 96,1 s, 110 934 Mio | 105,8 s, 111 271 Mio |
| tour 2 du cache, premier token | 0,170 s | 0,174 s |
| agentique, cache disque | 16/16, 51 requêtes, repris 93,5 %, prefill 8 s, décode 67 s à 57,0 t/s, acceptance 84,6 % | 16/16, 53 requêtes, repris 93,3 %, prefill 8 s, décode 72 s à 58,1 t/s, acceptance 92,3 % |
| reprises disque / RAM / ratés | 0 / 48 / 3 (`no_compatible_boundary`) | 0 / 50 / 3 (`no_compatible_boundary`) |
| points de reprise disque écrits | 3 (56 refus `min_step`) | 3 (50 refus `min_step`) |
| tokens générés (boucle) | 3 815 | 4 167 |
| passes 1/2/3 (s) | 31,1 / 24,5 / 22,7 | 31,5 / 23,4 / 27,9 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 155 ms | 152 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16, aucun refus de
  staging ni `persistence_incomplete` dans le journal de gufo.
- **Prefill +3 à +4 % de 6,5k à 52k**, cohérent avec #626 (+2,5 % annoncé
  à 128K) ; prompt court dans la dispersion. Une série.
- **Décode en code +16 %** (93,9 à 96,2 contre 80,7 à 82,0), acceptance
  92,6 à 93,9 % sur les trois passes. Décode agentique +2 % seulement, mais
  acceptance agentique 92,3 % contre 84,6 % : le prompt lookup (#613) ne
  servant qu'à 3 requêtes, il n'explique pas à lui seul la hausse. Une
  série.
- **Décode en prose dispersé** : passes 2 et 3 à 58 et 59 t/s pour une
  acceptance de 72,9 et 81,9 % (1 000 et 134 tokens générés, texte
  échantillonné différent à chaque passe depuis #603) ; la passe 1 à 91,6
  t/s pour 97,2 %. Le décode suit l'acceptance, pas le moteur.
- **Passe 3 plus longue** : `stats.js` à 18,1 s, le modèle écrit une valeur
  attendue fausse dans son test puis la corrige (vu aussi en passe 1).
  Comportement du modèle ; boucle entière 82,8 s contre 78,3 s, 9 % de
  tokens générés en plus.
- **Toujours là** : les 3 ratés `no_compatible_boundary` en tête de boucle
  (cache disque froid, aucune restauration disque, cause non établie), le
  `.out` agentique à 0 token et `failed to preload … 404` au lancement du
  banc. Chargement 105,8 s (79,2 s à la première série du jour) : dispersé,
  sans conclusion.
- **Leçon de mesure** : le banc reprend le port 8009 de l'usage réel ; un
  client resté pointé sur silentchuck fausse les mesures sans erreur.
  Relire `queue_ms` et les `body_bytes` des requêtes reçues avant de lire
  les débits.

Non mesuré : le 27B et DeepSeek (rien de propre à eux dans la release), la
vision de Flash-Next.

## Release v0.17.0 (17/10/2026), retenue le jour même, Flash-Next seul remesuré sur silentchuck

Montée demandée par l'utilisateur le 17/10/2026 après la lecture de la
checklist (0.17.0 plutôt que 0.16.0, Flash-Next seul remesuré). **Version
retenue par l'utilisateur sur cette série**, le jour même. Image épinglée en
`gufo-runtime:0.17.0` (`fc17bc5`), digest `a3df87bca3d3`, publiée à
09:38 UTC, 13 minutes après la release. Aucun réglage changé.
`remesure.sh flashnext` de 17:49 à 17:57 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-10-17-0.17.0/` (`avant/` = la série 0.15.1 du
15/10). 16/16, pas de boucle. Vérifié après la remesure : `GUFO_IMAGE` en
0.17.0 dans le `.env` d'usage, `gufo-8009` relancé, `/v1/models` complet,
`stop` respecté sur une requête directe à `:8009`. Proxy, voix,
transcription et image non revérifiés. La 0.15.1 (15/10) n'a pas d'entrée
ici : son résumé est dans « Versions : synthèse » de `docs/GUFO.md`.

Contenu (notes de release v0.15.1...v0.17.0, diff de documentation lu) :

- **#603, vocabulaire réduit pour les brouillons MTP de Flash-Next** (0.16.0) :
  les 98 304 premiers tokens plus une table de 1 024 lignes (tokens spéciaux
  et déjà vus dans la requête), tête complète en repli. Utilisé en C1, en
  échantillonnage (les deux profils par défaut compris) comme en glouton.
  La cible vérifie toujours sur son vocabulaire complet : logits identiques
  octet pour octet, mais le texte échantillonné peut changer d'un build à
  l'autre. Annoncé : MTP glouton +5 à +12 %, échantillonnage par défaut +3 à
  +10 %. Un arrêt des brouillons sur la confiance a été rejeté en revue.
- **#615, points de reprise moins coûteux en contexte long** (0.16.0) ;
  annoncé : AR pp128K +7,5 %.
- **#610, `/health` en 503 « Loading » pendant le chargement** (0.16.0) au
  lieu d'une connexion refusée : sans effet ici, llama-swap n'accepte qu'un
  200 (`healthCheckTimeout: 300` gardé).
- **#616, sidecar vision préparé au chargement** (0.17.0) : empreinte et
  upload des poids de l'encodeur avant le dimensionnement du cache RAM, poids
  résidents même sans image, démarrage en échec s'ils ne tiennent pas. Chez
  nous, le `--mmproj` de Flash-Next : `event=vision_prepared
  resident_bytes=903984064 identity_ms=425 upload_ms=52`. Budget RAM du cache
  14,32 Go contre 14,42 en 0.15.1, mémoire utilisée inchangée (110 934 contre
  110 904 Mio).
- **Cache** (0.17.0) : réutilisation gardée quand `tool_choice` change
  (#623), attente de publication disque bornée par le coût observé du
  prefill (#621, une admission de 120 s ramenée à ~33 s en amont), éviction
  disque après la récupération des orphelins du démarrage (#625).
- **#622, sélections de l'attention creuse compactées une fois par ligne**
  (0.17.0). #626 (coût de l'attention en profondeur) est mergé après la
  release, pas dans cette image.
- #614 (nombres JSON entiers gardés en notation décimale) et #592
  (refactor) : sans effet attendu ici.

Confrontation des paramètres (17/10/2026) : `gufo serve llm --help` comparé
entre les images 0.15.1 et 0.17.0 sur silentchuck, **strictement identique**.
Seul changement de sens : le mmproj résident (#616). Contournements
inchangés (staging 8 Gio du 27B, `ttl: 60` des voix et de la transcription,
`capabilities.context`, GGUF refusés). Tickets suivis : seul #299 a bougé
(commentaire du 17/10 : MTP servi sur un fork, aucune question posée).

| Flash-Next, 1 session, silentchuck | 0.15.1 (15/10, 12:15) | 0.17.0 (17/10, 17:50) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4k, `bench` (t/s) | 1 300 à 1 530 | 1 287 à 1 527 |
| prefill court, 1,6k, `refactor` (t/s) | 1 373 à 1 501 | 1 341 à 1 507 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 494 et 1 501 / 1 602,8 / 1 611,7 | 1 489 et 1 507 / 1 599,1 / 1 611,6 |
| décode code (t/s) | 66,9 à 73,9 | 80,7 à 82,0 |
| décode prose, `bench` (t/s) | 72,6 à 77,1 | 77,6 à 88,1 |
| chargement, mémoire | 80,5 s, 110 904 Mio | 92,6 s, 110 934 Mio |
| tour 2 du cache, premier token | 0,180 s | 0,170 s |
| agentique, cache disque | 16/16, 53 requêtes, repris 98,5 %, prefill 5 s, décode 80 s à 50,4 t/s, acceptance 85,7 % | 16/16, 51 requêtes, repris 93,5 %, prefill 8 s, décode 67 s à 57,0 t/s, acceptance 84,6 % |
| reprises disque / RAM / ratés | 7 / 46 / 0 | 0 / 48 / 3 (`no_compatible_boundary`) |
| points de reprise disque écrits | 0 (60 refus `min_step`) | 3 (56 refus `min_step`) |
| tokens générés (boucle) | 4 035 | 3 815 |
| passes 1/2/3 (s) | 27,7 / 31,0 / 31,2 | 31,1 / 24,5 / 22,7 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 160 ms | 155 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16, aucun refus de
  staging ni `persistence_incomplete` dans le journal de gufo.
- **Décode : +10 à +20 % en code, +13 % en agentique**, acceptance
  inchangée (84,6 % contre 85,7 %) : cohérent avec #603, qui accélère le
  brouillon sans changer ce que la cible accepte. Une série.
- **Prefill inchangé** à toutes les tailles : #622 ne se voit pas ici.
- **Passes 2 et 3 de 21 à 27 % plus courtes**, boucle entière 78,3 s
  contre 89,9 s ; la boucle génère 5,5 % de tokens en moins, le décode
  explique l'essentiel.
- **Passe 1 plus longue, reprise 93,5 %** : cache disque froid, aucune
  restauration disque et trois ratés en tête de boucle
  (`common_prefix_tokens` de 1 517, `nearest_checkpoint_tokens` 0), le
  profil de la 0.14.0 sur dossier neuf. La série 0.15.0 avait relu le cache
  écrit par la 0.14.0, celle-ci n'a pas relu celui de la 0.15.1 : cause non
  établie (identités changées par l'empreinte du mmproj de #616, ou format
  des points de reprise de #615 ?). Rien ne l'explique dans le journal.
- **Chargement 92,6 s contre 80,5 s** (`load_completed` 96,1 s contre
  82,4 s) : l'empreinte et l'upload du mmproj ne prennent que 0,5 s ; une
  série, sans conclusion.
- Toujours là : `.out` agentique à 0 token (le banc lit `/metrics`, que
  gufo n'expose pas) et `failed to preload … 404` au lancement du banc.

Non mesuré : le 27B et DeepSeek (rien de propre à eux dans les deux
releases), la vision de Flash-Next (aucune requête image), #610.

## Release v0.15.1 (15/10/2026), retenue : Flash-Next et 27B remesurés sur silentchuck

Image `f711612`. Correctifs du cache de Flash-Next (#596, #602). Aucun réglage
changé. Flash-Next remesuré contre la 0.15.0, 16/16 : prefill à 52k 1 603 t/s
(1 601), décode en code 66,9 à 77,1, agentique 50,4 t/s (52,2), acceptance
85,7 %, chargement 82 s, reprise 98,5 % sur cache chaud (7 reprises disque,
aucun `persistence_incomplete`). 27B remesuré contre la 0.12.0, 16/16 : décode
en code 65,1 à 65,3 (66,4 à 66,9), agentique 42,1 t/s (42,5), acceptance
70,2 %, reprise 93,6 % sur cache froid, prefill 497 t/s à 52k (522) et 556 à
6,5k (586, confondu avec les changements de plateforme/puissance des 12-13/10).

## Release v0.15.0 (14/10/2026), retenue le jour même, Flash-Next seul remesuré sur silentchuck

Montée demandée par l'utilisateur le 14/10/2026 après la lecture de la
checklist (0.15.0, Flash-Next seul remesuré). **Version retenue par
l'utilisateur sur cette série**, le jour même. Image épinglée en
`gufo-runtime:0.15.0` (`7a96d63`), digest `451341e2249d`, publiée à
22:13 UTC le 13/10, 20 minutes après la release. Aucun réglage changé : le
dossier `GUFO_CACHE/flash-next` et le staging retiré de Flash-Next datent
de la 0.14.0. `remesure.sh flashnext` de 14:57 à 15:05 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-10-14-0.15.0/`. 16/16, pas de boucle. Vérifié
après la remesure : `GUFO_IMAGE` en 0.15.0 dans le `.env` d'usage,
`gufo-8009` relancé avec Flash-Next. Proxy, voix, transcription et image non
revérifiés.

Contenu (notes de release v0.14.0...v0.15.0, PR #589, #571 et #588 lues) :

- **#589, correctif de la 0.14.0** : les pages du cache RAM de Flash-Next
  venaient de `hipHostMalloc`, qui demande au noyau des pages d'ordre élevé ;
  la RAM de l'hôte étant presque toute au GPU, le noyau compactait la mémoire
  et bloquait le travail GPU en cours. Désormais `mmap` + `hipHostRegister`,
  premier segment engagé en tâche de fond au démarrage. Corrige #588
  (signalé en amont sur une autre Strix Halo : décode -5,7 % en moyenne,
  jusqu'à -18,6 %, prefill -22 %, chargement 28,6 s contre 76,4 s,
  premier token de la requête de chauffe 3,2 s) ; nos bancs 0.14.0 n'avaient
  rien vu de tel. Un utilisateur mesure encore, en 0.15.0 contre 0.14.0,
  +3 à 4 % de prefill et -4 à -5 % de décode (commentaire de #589).
- **#571, noyaux de prefill large de Flash-Next** (lots de 1 024 tokens et
  plus), logits identiques octet pour octet ; annoncé : pp2048 1 853 contre
  1 826 t/s, AR 1 774 t/s à d0 et 1 649 à d32K (1 708 et 1 536 publiés
  avant).
- #585 (écoute IPv6) et #582 (schémas de réponse sans
  `additionalProperties`) : sans effet ici.

Confrontation des paramètres (14/10/2026) : `gufo serve llm --help` comparé
entre les images 0.14.0 et 0.15.0 sur silentchuck, **aucune option ajoutée
ni retirée, une description changée** (`--cache-ram-bytes` : Flash-Next
épingle le budget par pas d'environ 1 Gio au fil des captures au lieu de
l'engager au démarrage). Aucun des tickets suivis (#200, #228, #239, #299)
n'a bougé.

| Flash-Next, 1 session, silentchuck | 0.14.0 (13/10, 21:46) | 0.15.0 (14/10, 14:58) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4k, `bench` (t/s) | 1 234 à 1 455 | 1 302 à 1 524 |
| prefill court, 1,6k, `refactor` (t/s) | 1 338 à 1 432 | 1 377 à 1 500 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 431 et 1 443 / 1 532,0 / 1 542,4 | 1 450 et 1 506 / 1 600,8 / 1 608,7 |
| décode code (t/s) | 71,7 à 72,7 | 71,0 à 72,9 |
| chargement, mémoire | 97,7 s, 109 611 Mio | 79,2 s, 109 831 Mio |
| tour 2 du cache, premier token | 0,175 s | 0,181 s |
| agentique, cache disque | 16/16, 49 requêtes, repris 93,7 %, prefill 7 s, décode 70 s à 51,7 t/s, acceptance 85,7 % | 16/16, 51 requêtes, repris 99,1 %, prefill 3 s, décode 76 s à 52,2 t/s, acceptance 84,6 % |
| reprises disque / RAM / ratés | 0 / 46 / 3 (`no_compatible_boundary`) | 12 / 39 / 0 |
| points de reprise disque écrits | 21 publiés (26 refus `min_step`) | 0 (46 refus `min_step`) |
| tokens générés (boucle) | 3 628 | 3 984 |
| passes 1/2/3 (s) | 27,0 / 26,3 / 26,5 | 27,5 / 28,5 / 29,4 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 154 ms | 166 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16, aucun
  `generation_failed`, `device_lost`, `backing_limited`, `ram_reduced` ni
  `option_ignored` dans le journal de gufo.
- **Prefill : +4,3 à +4,5 % à 32k et 52k**, +1 à +4 % à 6,5k, +3 à +5 % en
  court ; à 52k, 1 600,8 t/s, au niveau de la référence du 12/10 (1 597,0)
  malgré les limites de puissance du 13/10. Cohérent avec #571 ; une série.
- **Décode inchangé** : code 71,0 à 72,9 t/s, agentique 52,2 contre
  51,7 t/s. Les -4 % vus en amont ne se voient pas ici.
- **Passes 0,5 à 2,9 s plus longues** : la boucle génère 9,8 % de tokens en
  plus (3 984 contre 3 628), surtout sur `stats.js` (14,2 / 16,3 / 18,6 s,
  une passe corrige son propre test) ; débits égaux ou meilleurs, donc la
  longueur des réponses et non le moteur.
- **Chargement 79,2 s contre 97,7 s** : premier segment du cache engagé en
  tâche de fond (#589) ; une série.
- **Cache disque chaud du nouveau format exercé** : reprise 99,1 % sans
  raté, 12 reprises disque, aucun point écrit (tous les préfixes déjà
  connus) ; `gufo-cache/flash-next` à 16 Gio après la série, budget plein.
  Reprise après redémarrage exercée de fait (cache écrit par la 0.14.0, relu
  par la 0.15.0) ; reprise après crash non exercée.
- Toujours là : `.out` agentique à 0 token et `failed to preload … 404` au
  lancement du banc.

Non mesuré : le 27B et DeepSeek (rien pour eux dans la release), #460
(repli non atteint), le verrou du dossier.

## Release v0.14.0 (13/10/2026), retenue le jour même, Flash-Next seul remesuré sur silentchuck

Demande de l'utilisateur du 13/10/2026 (« on test oui flash-next ») : monter
et remesurer Flash-Next seul. Image épinglée en `gufo-runtime:0.14.0`
(`0c69a12`), publiée à 13:04 UTC, 19 minutes après la release.
**Version retenue par l'utilisateur sur cette série** (« on garde la
version 0.14.0 », le soir même). Le 27B n'est
pas remesuré. `remesure.sh flashnext` de 21:45 à 21:53 (`remesure.log` de
`~/llm/gufo-test`), journaux agentiques dans
`resultats/agentic/2026-10-13-0.14.0/`. 16/16, pas de boucle. Vérifié après
la remesure : `GUFO_IMAGE` en 0.14.0 dans le `.env` d'usage,
`gufo version 0.14.0 (6cdc73c)` dans le conteneur, Flash-Next préchargé, les
huit modèles dans `/v1/models`, une requête avec `stop` en direct sur `:8009`
(« 1 à 4 », `finish_reason` stop). Proxy, voix, transcription et image non
revérifiés.

Contenu (notes de release, diff de documentation v0.13.0...v0.14.0, PR #573
et #460 lues) :

- **#573, Flash-Next servi par le nouveau cache par composants** (carte 19
  de la refonte ; le 27B et DeepSeek gardent l'ancien cache) : points de
  reprise choisis entre slots vivants, RAM et disque ; pages du cache RAM
  épinglées à la demande par pas d'environ 1 Gio, jusqu'à 89 % du budget,
  en gardant 4 Gio à l'hôte (#572) ; lectures disque préparées par quatre
  threads (annoncé : restauration à froid de 157k tokens en 1,3 à 1,4 s
  contre 8,7 à 9,9 s). Changements de comportement annoncés :
  - un seul serveur Flash-Next par dossier `--cache-disk` (fichier `LOCK`,
    le second échoue au démarrage, sans attendre) ;
  - **au premier démarrage, Flash-Next supprime du dossier les `*.kvc` et
    `.tmp-*` de l'ancien format, ceux des autres modèles compris**,
    écritures en cours comprises ;
  - `--cache-disk-bytes` compte tous les fichiers, écritures inachevées
    comprises ; un budget abaissé évince au démarrage, par ordre de création ;
  - `--cache-disk-staging-bytes` ignoré par Flash-Next
    (`event=option_ignored`), tampon interne de 1 Mio ; les grandes valeurs
    conseillées jusque-là affamaient le cache (#562).
- **#460, repli `hipMallocManaged`** quand le pool du device est épuisé
  (poids en mémoire gérée). Mesuré en amont sans régression à ±1 % sur
  gfx1151 tant que le tas suffit, ce qui est notre cas (GTT 124 Gio).
- Rien pour le 27B ni pour DeepSeek. Quatre commits postérieurs à la
  release, absents de l'image : #571 (noyaux de prefill large de Flash-Next),
  #582, #585, #583.

Confrontation des paramètres (13/10/2026) : `gufo serve llm --help` comparé
entre les images 0.13.0 et 0.14.0 sur silentchuck, **aucune option ajoutée
ni retirée, trois descriptions changées** (`--cache-ram-bytes` : Flash-Next
en engage l'essentiel ; `--cache-disk` : dossier possédé par un processus ;
`--cache-disk-staging-bytes` : pour Flash-Next, tampon de transfert de 1 Mio
et non plus une limite de taille). Première montée depuis la 0.9.1 où
`docs/SERVER.md` change le sens de nos réglages, d'où **deux changements de
`gufo-llama-swap.yaml`, acceptés par l'utilisateur avant l'épinglage** :

- Flash-Next a son dossier de cache, `GUFO_CACHE/flash-next` (créé par
  `rt_gufo_avant_demarrage`, sous le montage existant) ; le 27B et DeepSeek
  gardent `GUFO_CACHE`. Sans cela, les points de reprise du 27B étaient
  supprimés par Flash-Next. 16 Gio chacun, donc 32 Gio au plus sur disque.
- `--cache-disk-staging-bytes 8589934592` retiré de la ligne de Flash-Next,
  gardé sur le 27B et DeepSeek. Les options de cache quittent la macro
  commune `gufo` pour la ligne de chaque modèle.

Aucun des tickets suivis (#200, #228, #239, #299) n'a bougé, aucune question
ne nous est posée.

**Machine changée le jour même, hors de cette montée** : limites de
puissance du BIOS de silentchuck modifiées par l'utilisateur le 13/10/2026
avant 19:14, relevé qu'il en donne le soir : `PowerLimit Setting` Balanced,
`System Configuration` 120W, `SPL Control` Auto, `PPT Control` Manual,
`Fast PPT Limit` 120000, `Slow PPT Limit` 110000, `Slow PPT Time Constant`
0, `TjMax` 0. Valeurs d'avant non relevées. Trois séries 0.13.0 de
l'utilisateur ce jour-là (19:14, 19:34, 19:47), prefill à 52k 1 430,6 puis
1 292,9 puis 1 521,5 t/s, contre 1 597,0 à la référence du 12/10 : quel
réglage pour quelle série, non noté. **La référence du 12/10 (22:19) ne vaut
donc plus pour le prefill long** ; la 0.14.0 se compare à la série 0.13.0 de
19:47, prise aux mêmes limites (confirmé par l'utilisateur le soir même :
elles étaient déjà en place à 19:47).

| Flash-Next, 1 session, silentchuck | 0.13.0, référence du 12/10 (22:19) | 0.13.0 (13/10, 19:47, limites de puissance changées) | 0.14.0 (13/10, 21:46) |
|---|---|---|---|
| banc HTTP, justesse | OK | tour 2 à 100 % : OK, reste non relu | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4k, `bench` (t/s) | non repris ici | non relu | 1 234 à 1 455 |
| prefill court, 1,6k, `refactor` (t/s) | 1 282 à 1 405 | non relu | 1 338 à 1 432 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 492 et 1 495 / 1 597,0 / 1 607,1 | 1 396 et 1 412 / 1 521,5 / 1 534,8 | 1 431 et 1 443 / 1 532,0 / 1 542,4 |
| décode code (t/s) | 67,8 à 73,2 | non relu | 71,7 à 72,7 |
| chargement, mémoire | 117,8 s, 108 805 Mio | non relu | 97,7 s, 109 611 Mio |
| tour 2 du cache, premier token | non repris ici | 0,341 s | 0,175 s |
| agentique, cache disque | 16/16, 49 requêtes, repris 98,8 %, prefill 6 s, décode 70 s à 53,7 t/s, acceptance 85,7 % | 49 requêtes, repris 98,9 %, prefill 6 s, décode 71 s à 52,5 t/s, acceptance 84,6 % | 16/16, 49 requêtes, repris 93,7 %, prefill 7 s, décode 70 s à 51,7 t/s, acceptance 85,7 % |
| reprises disque / RAM / ratés | 3 / 46 / 0 | 3 / 46 / 0 | 0 / 46 / 3 (`no_compatible_boundary`) |
| points de reprise disque écrits | 0 (66 refus `min_step`) | 0 (63 refus `min_step`) | 21 publiés (26 refus `min_step`) |
| passes 1/2/3 (s) | 29,4 / 26,4 / 25,3 | non relu | 27,0 / 26,3 / 26,5 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 256 ms | 259 ms | 154 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16, aucun
  `generation_failed`, aucun `device_lost`, aucun `backing_limited`, aucun
  `ram_reduced`, aucune erreur dans les journaux hors le `404` connu du
  préchargement.
- **Prefill long : 4 % sous la référence du 12/10, non attribuable à la
  0.14.0.** Contre la série 0.13.0 de 19:47, +0,7 % à 52k, +0,5 % à 32k,
  +2,2 à +2,5 % à 6,5k : une série de chaque côté, limites de puissance
  égales (confirmé par l'utilisateur), donc sans conclusion au-delà de « pas de baisse
  visible ». Rien dans la release ne vise le prefill.
- **Premier token des petites requêtes : 154 ms contre 256 à 259 ms**
  (médiane, n = 18 contre 21), et le tour 2 du banc de cache à 0,175 s
  contre 0,341 s. Seul gain net de la série, cohérent avec le nouveau cache
  (lignes empruntées au lieu de copiées) ; une série.
- **Reprise à 93,7 %, trois ratés** : le cache disque part de zéro (nouveau
  dossier, nouveau format), les trois débuts de conversation que le disque
  chaud reprenait en 0.13.0 sont recalculés (1 542 à 1 589 tokens chacun).
  Ne se compare pas aux 98,8 %. À relire à la prochaine série, disque chaud.
- **Nouveau cache disque exercé** : 21 points publiés pendant la boucle
  (173 Mo pour 1,5k tokens), 7,7 Go dans `gufo-cache/flash-next` après la
  série et la relance (`LOCK`, `v2/manifests`). Les 43 `.kvc` de l'ancien
  dossier sont intacts. Budget RAM du cache : `automatic_bytes`
  14 504 792 064, `max_bytes` 24 713 568 256, tampon de staging 1 048 576,
  premier pas de pages en 60,5 ms. Durée des écritures non lue (champ non
  repéré). Reprise après redémarrage et relecture du disque : non exercées.
- **Décode inchangé** : code 71,7 à 72,7 t/s, agentique 51,7 t/s contre 52,5
  à 19:47, acceptance 85,7 %.
- **`journal.py` ne lit pas le nouveau schéma** (`component-cache-v1`) : il
  affiche « points de reprise disque écrits 0, refusés 0 » là où le journal
  porte 21 `event=published` et 26 `event=persistence_refused`. Chiffres du
  tableau comptés à la main. Corrigé le soir même à la demande de
  l'utilisateur (les deux formats lus) : rejoué sur les deux journaux, 21
  écrits et 26 refus `min_step` en 0.14.0, 0 et 63 en 0.13.0 comme avant.
- Toujours là : `.out` agentique à 0 token et `failed to preload … 404` au
  lancement du banc.

Non mesuré : le 27B et DeepSeek (ancien cache, dossier inchangé : non
redémarrés en 0.14.0), #460 (repli non atteint), la reprise après crash, le
verrou du dossier (un seul serveur Flash-Next ; le banc et l'usage réel ne
tournent jamais ensemble), une restauration disque profonde.

## Découpage en runtimes (09/10/2026) : gufo devient un runtime du dépôt

Décision de l'utilisateur du 09/10/2026, après un essai jugé concluant et une
branche `gufo-seul` écartée (gufo seul moteur, non fusionnée) : le dépôt reste
sur `master` avec ses deux moteurs, mais **modulaire**. Un dossier
`runtime/<nom>/` par moteur, un contrat écrit (`runtime/CONTRAT.md`), un
lancement toujours cloisonné par docker compose, un runtime actif mémorisé
(`runtime.conf`). Aucune mesure rejouée, aucun réglage de gufo changé :
`gufo-llama-swap.yaml`, `docker-compose.yml` et `Dockerfile.routeur` ne bougent
que dans leurs commentaires, `IMAGE` est intacte.

| Avant | Depuis le 09/10/2026 |
|---|---|
| `runtime-gufo/` | `runtime/gufo/` |
| `lib/gufo.sh` | `runtime/gufo/runtime.sh` (fonctions de contrat `rt_gufo_*`) |
| `tools/gufo-amont.sh` | `runtime/gufo/tools/gufo-amont.sh` |
| `--gufo [modèle]` | `--runtime gufo [modèle]` (bascule mémorisée), ou `LLM_RUNTIME=gufo ./setup-llm.sh --start [modèle]` |
| `--gufo-off` | `--runtime llama-cpp-rocm-strix` |
| pas d'équivalent | `--restart [modèle]` sous le runtime gufo : garde le modèle préchargé du `.env` |
| `--gufo-logs` | `--requetes` |
| `--gufo-download <quoi>` | `LLM_RUNTIME=gufo ./setup-llm.sh --setup <quoi>`, avec la cible `27b` en plus |
| `--start` du service refusé tant que gufo tourne | démarrer un runtime arrête l'autre |

Ce qui change pour gufo au-delà des noms :

- **Plus de pilotage à lui** : le générique (`lib/svc.sh`) écrit le `.env`,
  arrête le runtime qui tenait le port, recrée le conteneur
  (`up -d --force-recreate`) et attend `/health` ; gufo n'y ajoute que
  l'attente de son modèle préchargé. L'arrêt est un `compose stop` (conteneur
  gardé arrêté) et non plus un `compose down`.
- **Modèle préchargé** : sans argument, `--start` et `--restart` reprennent
  celui du `.env` en place (Flash-Next s'il n'y en a pas), au lieu de retomber
  sur Flash-Next.
- **Autonome pour ses poids** : `download.sh` prend aussi le 27B (cible et
  drafter DFlash 2), la tête MTP et le mmproj de Flash-Next, qu'il partage
  avec le service, aux mêmes chemins, sans révision épinglée et sans reprendre
  un fichier présent.
- **`~/models/gufo` réservé** : le `--cleanup` du service l'épargne parce que
  gufo le déclare (`RT_PARC_RESERVE`), plus parce que son nom y était écrit.
- **Bancs** : `run.sh` et `agentic.sh` arrêtent le runtime d'usage réel, quel
  qu'il soit, et le relancent à la fin s'il tournait ; `remesure.sh` ne le
  relance qu'une fois, à la fin.

À faire sur les machines : sur une machine qui ne sert que gufo (silentchuck),
`./setup-llm.sh --runtime gufo` une fois, sans quoi les commandes visent le
service ; mettre à jour une autorisation locale posée sur l'ancien chemin de
`gufo-amont.sh`. Non vérifié sur machine : écrit sans GPU ni docker, seuls les
tests (faux docker) ont tourné.

## Plateforme de silentchuck (12/10/2026 au soir) : BIOS 1.11, EC 0.17, VRAM 1 Gio, pool TTM

Changement de plateforme de la machine de mesure, fait par l'utilisateur le
12/10/2026 entre 21:40 et 22:35, après la série 0.13.0 de 18:46 : **toute
comparaison à venir part de la série de 22:19 ci-dessous**, plus de celles de
la 0.11.0 à la 0.13.0 prises en BIOS 1.09. Aucun fichier du dépôt ne change :
ce sont des réglages de la machine (Minisforum MS-S1 MAX, Ryzen AI Max+ 395).

- **BIOS 1.09 vers 1.11** (`SHWSA_STXH_1.11_260828A`, page de support
  Minisforum, flashé depuis le shell EFI par `EfiFlash.nsh`), EC 0.15 vers
  0.17. Notes de version de l'archive : 1.10 « Update EC FW 0.16 », 1.11
  « Update EC FW 0.17, Fixup WOL fail in 25H2 OS », rien d'autre.
- **Mémoire vidéo réservée 512 Mio vers 1 024 Mio** : le BIOS 1.11 ne propose
  plus 512 Mio (constat de l'utilisateur dans le setup, non retrouvé en
  ligne). RAM vue par le noyau 130 768 104 K vers 130 250 416 K, soit 506 Mio
  de moins ; GTT inchangée (126 976 Mio).
- **`ttm.page_pool_size=32505856`** ajouté à la ligne de commande du noyau
  (`/etc/limine-entry-tool.d/strix-halo-vram.conf`, puis `limine-update` et
  redémarrage), égal à `ttm.pages_limit` : conseil du wiki Strix Halo pour une
  machine qui ne fait que de l'IA (moins de fragmentation). Le paramètre
  valait 0 (défaut du noyau). Le reste est inchangé : `iommu=pt`,
  `amdgpu.gttsize=126976`, `ttm.pages_limit=32505856`, noyau 7.2.5-3-omarchy,
  profil `performance`.
- Non changés et non essayés : `amd_iommu=off` (le wiki annonce moins de 2 %
  sur le décode de llama.cpp) et le profil `tuned` `accelerator-performance`
  (annoncé +5 à 8 % sur `pp512`).

Trois séries `remesure.sh flashnext` le même jour, gufo 0.13.0 dans les
trois, Flash-Next mesuré seul, journaux dans
`resultats/agentic/2026-10-12-0.13.0/`, `…-bios111/` et `…-bios111-pool/` :

| Flash-Next, 1 session, silentchuck, gufo 0.13.0 | BIOS 1.09 (18:46) | BIOS 1.11 (22:19), **référence** | BIOS 1.11 + pool TTM (22:38) |
|---|---|---|---|
| banc HTTP, justesse | OK | OK | OK |
| prefill court, 1,6k, `refactor` (t/s) | 1 282 à 1 393 | 1 282 à 1 405 | 744, puis 1 405 et 1 399 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 265 et 1 529 / 1 598,7 / 1 590,4 | 1 492 et 1 495 / 1 597,0 / 1 607,1 | 1 502 et 1 507 / 1 598,7 / 1 610,2 |
| décode code (t/s) | 70,2 à 71,7 | 67,8 à 73,2 | 72,0 à 72,7 |
| chargement, mémoire | 103,6 s, 108 841 Mio | 117,8 s, 108 805 Mio | 110,9 s, 108 723 Mio |
| agentique, cache disque | 16/16, 49 requêtes, repris 99,1 %, prefill 6 s, décode 67 s à 53,1 t/s, acceptance 85,7 % | 16/16, 49 requêtes, repris 98,8 %, prefill 6 s, décode 70 s à 53,7 t/s, acceptance 85,7 % | 16/16, 51 requêtes, repris 98,4 %, prefill 8 s, décode 75 s à 51,7 t/s, acceptance 85,7 % |
| reprises disque / RAM / ratés | 3 / 46 / 0 | 3 / 46 / 0 | 3 / 48 / 0 |
| points de reprise disque écrits | 0 (60 refus `min_step`) | 0 (66 refus `min_step`) | 0 (78 refus `min_step`) |
| passes 1/2/3 (s), dont `creation` | 28,3 / 24,8 / 24,6, dont 13,6 / 13,2 / 13,5 | 29,4 / 26,4 / 25,3, dont 14,5 / 15,1 / 13,7 | 30,5 / 31,9 / 25,0, dont 15,3 / 20,4 / 13,4 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 256 ms | 256 ms | 255 ms |

Lecture :

- **Le firmware ne change pas les débits** : prefill long à -0,1 % (52k) et
  +1,1 % (32k), décode et agentique dans la dispersion des séries. Aucune
  erreur dans les trois séries (`generation_failed`, `device_lost`, refus de
  staging : zéro).
- **Le pool TTM ne change rien de mesurable** sur une série : prefill long à
  +0,1 à +0,2 %, décode en code resserré. La passe 2 à 31,9 s vient de
  `creation` (20,4 s ; 51 requêtes contre 49 sur la série, donc sans doute
  plus d'appels d'outils du modèle, transcript non relu), les débits ne
  bougeant pas. Les premières requêtes `bench` et `refactor` de cette série
  sont sorties à 730 et 744 t/s en prefill (1 200 et 1 282 à la référence) :
  **non reproduit** au banc HTTP rejoué à 22:57, même configuration (1 206
  et 1 285 t/s, prefill à 52k 1 599,4 t/s, chargement 92,7 s). Accident de
  série, cause non établie (elle suivait de 20 s un essai de bascule entre
  le 27B et Flash-Next), pas un effet du pool.
- **Le pool rend bien la mémoire** : en basculant de Flash-Next au 27B par
  llama-swap, la RAM disponible remonte de 21,2 à 60,4 Gio, et gufo calcule
  pour le 27B un budget de cache RAM normal (`automatic_bytes` 32,9 Go) ;
  Flash-Next rechargé, 20,5 Gio disponibles (21,0 avant le flash, la
  différence est la VRAM). L'intérêt annoncé du pool (fragmentation) ne se
  verrait que sur une longue durée avec beaucoup de bascules : non mesuré.
- **Chargement de Flash-Next** à 111 à 118 s contre 104 s : chaque série suit
  un redémarrage de la machine, cache de fichiers froid, donc non attribué.

Constats de la soirée sur la machine, hors mesures :

- **La veille ne reprend pas** : `systemctl suspend` entre en `s2idle` et ne
  ressort jamais (deux essais, 20:00 et 21:10, en BIOS 1.09 ; ni paquet
  magique, ni appui court, seul l'appui de 10 s). Défaut décrit à
  l'identique en 1.09 et en 1.11 par un tiers
  (gist `hjanuschka/164f82bcc0121a6c13902e5693e1d7fd` : le firmware
  n'implémente que la séquence Modern Standby, contournement
  `module_blacklist=amd_pmc`, non essayé ici). Les cibles `sleep` et
  `suspend` étaient masquées, l'utilisateur les a remasquées.
- **Wake-on-LAN** : fonctionne depuis l'arrêt complet (paquet magique en
  diffusion sur le réseau local vers la MAC de `enp97s0`, machine joignable
  en 26 s, ErP sur Disable) ; pas par Tailscale, pas depuis la veille.
- **Ventilateurs** : ni commande ni vitesse exposées à Linux sur cette carte.
- **Consommation** : la prise mesurée est passée de 25 à 48 W à 19:48:03,
  avant le flash ; silentchuck était au repos (processeur à 5 à 7 W, GPU à
  0 %). **Cause : l'écran branché en HDMI sur silentchuck**, passé du
  portable à silentchuck à 19:48:04 (`HDMI-A-1` active en 2560x1440,
  `consoleblank=0` donc jamais mise en veille). Confirmé à 23:10:43 : câble
  HDMI débranché par l'utilisateur, la prise tombe de 39,0 à 16,2 W en trois
  secondes, processeur inchangé (5,7 W). Non tranché : si les 23 W sont
  l'écran lui-même (alimenté par la même prise) ou le surcoût de la sortie
  vidéo active dans la machine. Ni gufo 0.13.0 ni le BIOS en cause ; repos
  avec Flash-Next chargé, sans écran : 16 W.
- gufo n'a pas redémarré seul au premier démarrage après le flash
  (conteneur « Exited (0) », relancé par `--start`), puis l'a fait au
  suivant : cause non établie.

## Release v0.13.0 (12/10/2026), retenue le jour même, Flash-Next seul remesuré sur silentchuck

Demande de l'utilisateur du 12/10/2026, en une réponse (« applique et test
flash next uniquement ») : monter (image épinglée en `gufo-runtime:0.13.0`,
`a36f7a5`, yaml inchangé) et remesurer Flash-Next seul ; le 27B n'est pas
remesuré, aucun changement de la release ne le touche. Image publiée à
13:29 UTC, 16 minutes après la release. `remesure.sh flashnext` de 18:44 à
18:54 (`remesure-0.13.0.log` de `~/llm/gufo-test`), **Flash-Next mesuré
seul** comme en 0.11.0 (en 0.12.0 il passait après le 27B) ; journaux
agentiques dans `resultats/agentic/2026-10-12-0.13.0/`. 16/16, pas de
boucle. Vérifié après la remesure : `GUFO_IMAGE` en 0.13.0 dans le `.env`
d'usage, `gufo version 0.13.0 (fcf8bf7)` dans le conteneur, Flash-Next
préchargé, 133 threads (37 en 0.12.0 : les 96 lecteurs de plus de #551), les
huit modèles dans `/v1/models`, une requête avec `stop` en direct sur `:8009`
(« 1 à 4 », `finish_reason` stop). Proxy, voix, transcription et image non
revérifiés. Version retenue par l'utilisateur sur cette série (« on garde »).

Contenu (notes de release, diff de documentation v0.12.0...v0.13.0) :

- **#551, 128 lecteurs n-gram pour Flash-Next, « comme documenté »** :
  `EXPERIMENTS.md` retenait 128 lecteurs avec les blocs de prefill de 4 096
  tokens (#470), qui doublent chaque collecte, « 96 threads de plus » (donc
  32 avant, déduit, corps de la PR non lu) ; les lecteurs bloquent dans
  `pread` et ne sont réveillés que par lecture.
  Annoncé sur gfx1151 (#538), prompts frais de 5k à 66k : prefill médian
  0,3 à 0,6 s plus court par requête, soit 6 à 7 % à 5k-8k et 1 % à 65k.
- **#541, `--stall-timeout-ms`** : sortie en `device_lost` (statut 75, comme
  la perte du device) quand l'ordonnanceur a du travail et ne progresse plus
  pendant ce délai ; vise un appel au device qui ne revient jamais, pendant
  lequel `/health` et les heartbeats de flux continuent de répondre.
  Désactivée par défaut (0), minimum 60000 ; détection entre le délai et 1,5
  fois le délai. Ne vise pas la boucle d'appels d'outils de #388, où la
  génération progresse.
- **#557** : `cache_prompt: false` respecté aussi sur `/v1/completions` et
  `/completion` (`null` garde le défaut). **#544** : `stream` booléen ou
  `null` accepté sur les routes de compatibilité.
- Documentation : le budget RAM automatique du cache ignore les serveurs
  lancés ensuite sur la même machine (#556), noyaux de prefill du fork XDNA2
  essayés et rejetés (#565).
- Rien pour le 27B ni pour DeepSeek.

Confrontation des paramètres (12/10/2026) : `gufo serve llm --help` passe de
68 à 69 lignes entre les images 0.12.0 et 0.13.0 (comparé sur silentchuck),
**une option ajoutée, `--stall-timeout-ms`** (défaut 0), aucune retirée,
aucun défaut changé ; `docs/SERVER.md` et `docs/CLI.md` ne changent que sur
cette option et sur `cache_prompt`. Option **non posée** : c'est un réglage
à décider (question ouverte), et la relance par llama-swap d'un gufo sorti en
statut 75 n'a pas été vérifiée.
Réglages et contournements gardés tels quels. Aucun des tickets suivis (#200,
#228, #239, #299) n'a bougé, aucune question ne nous est posée.

| Flash-Next, 1 session, silentchuck | 0.12.0 (11/10, 13:53, après le 27B) | 0.13.0 (12/10, 18:46, mesuré seul) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 1 082 à 1 405 | 1 189 à 1 406 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 187 et 1 522 / 1 589,1 / 1 588,0 | 1 265 et 1 529 / 1 598,7 / 1 590,4 |
| décode code (t/s) | 68,1 à 73,9 | 70,2 à 71,7 |
| chargement, mémoire | 103,3 s, 108 484 Mio | 103,6 s, 108 841 Mio |
| agentique, cache disque | 16/16, 49 requêtes, repris 93,5 %, prefill 10 s, décode 69 s à 55,7 t/s, acceptance 85,7 % | 16/16, 49 requêtes, repris 99,1 %, prefill 6 s, décode 67 s à 53,1 t/s, acceptance 85,7 % |
| reprises disque / RAM / ratés | 1 / 45 / 3 (un `no_checkpoint`, deux `prefix_changed`) | 3 / 46 / 0 |
| points de reprise disque écrits, `write_ms` | 3, 103 à 124 ms (69 refus `min_step`) | 0 (60 refus `min_step`) |
| passes 1/2/3 (s), dont `creation` | 30,4 / 24,6 / 27,1, dont 15,0 / 13,1 / 15,7 | 28,3 / 24,8 / 24,6, dont 13,6 / 13,2 / 13,5 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 247 ms | 256 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16, aucun
  `generation_failed`, aucun `device_lost`, aucun refus de staging, aucune
  erreur dans les journaux hors le `404` connu du préchargement.
- **Le gain annoncé de #551 ne se lit pas dans nos bancs.** Prefill à 52k
  1 598,7 t/s contre 1 589,1, soit +0,6 % ; à 32k 1 590,4 contre 1 588,0,
  soit +0,2 % ; seconde requête à 6,5k 1 529 contre 1 522, soit +0,5 % : tout
  est dans la dispersion des séries (la 0.11.0 donnait 1 606 à 52k). La
  première requête à 6,5k passe de 1 187 à 1 265 t/s (+6,6 %), mais c'est une
  requête par version, la première longue après le chargement, déjà
  dispersée d'une série à l'autre (1 498 en 0.11.0). Les lecteurs sont bien
  là (133 threads contre 37). Annonce amont et mesure ne se contredisent pas :
  1 % attendu à 65k, et notre seul point court est unique.
- **Décode au niveau de la 0.12.0** : code resserré à 70,2 à 71,7 t/s (68,1 à
  73,9), agentique 53,1 t/s contre 55,7 et 52,7 en 0.11.0, acceptance
  identique (85,7 %). Rien dans la release ne touche le décode.
- **Cache : reprise à 99,1 %, aucun raté**, sur cache disque chaud (3
  reprises disque, les points écrits par la série 0.12.0 relus sans rejet) ;
  d'où 6 s de prefill au lieu de 10 et des passes plus courtes (24,6 à
  28,3 s). C'est l'état du cache, pas la version : même figure qu'en 0.11.0
  (98,6 %). Les trois débuts de conversation recalculés de la 0.12.0 ne
  reviennent pas, cause toujours non établie. Aucune écriture disque, donc
  `write_ms` non exercé.
- **Chargement en 103,6 s** comme en 0.12.0 (85,8 s en 0.11.0) alors que
  Flash-Next est ici mesuré seul : l'ordre de `remesure.sh` n'explique donc
  pas cet écart.
- Toujours là : `.out` agentique à 0 token et `failed to preload … 404` au
  lancement du banc.

Non mesuré : #541 (option non posée), #557 et #544 (routes que nos bancs
n'utilisent pas), le 27B.

## Release v0.12.0 (11/10/2026), retenue le jour même, mesurée sur silentchuck

Choix de l'utilisateur du 11/10/2026, question par question (checklist) :
monter (image épinglée en `gufo-runtime:0.12.0`, `31cbe6a`, yaml inchangé),
remesurer Flash-Next et le 27B, machine libre tout de suite, puis retenir la
version sur cette série (« On garde »). Image publiée à
11:43 UTC, 17 minutes après la release. Une seule commande cette fois,
`remesure.sh 27b flashnext` de 13:45 à 14:03 (`remesure-0.12.0.log` de
`~/llm/gufo-test`), donc **27B d'abord, Flash-Next ensuite** (en 0.11.0 :
une série par modèle, Flash-Next d'abord) ; journaux agentiques dans
`resultats/agentic/2026-10-11-0.12.0/`. 16/16 sur les deux modèles, pas de
boucle. Vérifié après la remesure : `GUFO_IMAGE` en 0.12.0 dans le `.env`
d'usage, `gufo version 0.12.0 (88090af)` dans le conteneur, Flash-Next
préchargé, 37 threads, les huit modèles dans `/v1/models`, une requête avec
`stop` en direct sur `:8009` (« 1 à 4 », `finish_reason` stop). Proxy, voix,
transcription et image non revérifiés ; images et `count_tokens` de
`/v1/messages` (#510, #512) non essayés.

Contenu (notes de release, diff de documentation v0.11.0...v0.12.0, corps des
PR #536, #549 et #534) :

- **#549, snapshots de Flash-Next gardés dans la marge du device** (ferme
  #487, probablement #514) : les snapshots « empruntés » gardent leurs lignes
  KV sur le device, et leurs copies de protection allaient dans un pool HIP
  alors que le budget du cache ne compte que la RAM hôte (`MemAvailable / 2`).
  Sur un APU la limite du device (GTT) peut être bien plus basse : un
  engagement du pool échouait, puis un bug de ROCm 7.2.3
  (`VmHeap::AllocBlock`, bloc libéré encore chaîné) rendait toutes les
  requêtes suivantes `generation_failed` et faisait tomber l'arrêt en
  `signal=11`. Désormais `hipMemGetInfo` est lu avant chaque engagement
  (scratch différé de l'exécuteur plus 512 Mio laissés libres) et ce qui ne
  tient pas passe dans la charge hôte du snapshot. Reproduit en amont avec
  `--sessions 2 --context 262144 --speculative mtp` et des prompts de 125k
  tokens. Coût annoncé : `cache_snapshot_ms` à +5 à +32 % (3 à 8 ms sur des
  captures de 15 à 60 ms), temps annoncés « non qualifiés ».
- **#536, adaptateur de continuation de Flash-Next** (carte 14 de la refonte
  du cache) : livré mais **inactif**, le service garde l'ancien cache jusqu'à
  la carte 19. Ralentissement maximal annoncé des binaires de production :
  2,94 % en prefill, 1,59 % en décode.
- **#534, arguments des appels d'outils natifs diffusés au fil de l'eau**
  (ferme #347) : Qwen et DeepSeek, sur Chat, Responses et Messages ; avant,
  les arguments n'arrivaient qu'une fois l'appel complet. Annoncé : premier
  fragment d'un gros argument Flash-Next à 1,8 s au lieu de 29,4 s, 1 856
  fragments au lieu d'un, temps total inchangé ; validé en amont avec pi
  0.87.0 et OpenCode. Corrige aussi une espace perdue après le premier bloc
  de raisonnement de Messages et un accent grave non fermé dans un argument
  Qwen qui faisait fuir le balisage de l'appel suivant dans le texte.
- **`/v1/messages`** : images dans les tours utilisateur et les résultats
  d'outils (#510), `count_tokens` implémenté (#512, 501 avant),
  `input_tokens` sans les lectures de cache (#530 : l'écart noté à l'entrée
  de la 0.10.0 est levé). Nos bancs ne lisent pas ce champ.
- **Serveur** : énumérations JSON mêlant chaînes et nombres (#535), clients
  WebSocket en écoute gardés au-delà du délai d'inactivité (#527), noms
  d'en-têtes HTTP non conformes rejetés (#533), images refusées avant
  lecture sur un modèle texte seul (#550), messages d'erreur de Chat (#545,
  #546). Documentation : `top_p: 0` accepté (#548).
- Rien pour le 27B hors du flux des appels d'outils.

Confrontation des paramètres (11/10/2026) : `gufo serve llm --help` des
images 0.11.0 et 0.12.0 identique (68 lignes, comparé sur silentchuck),
aucune option ajoutée ni retirée, aucun défaut changé ; `docs/CLI.md` et les
guides des modèles inchangés, `docs/SERVER.md` ne change que sur `top_p: 0`,
les images de Messages et `count_tokens`. Réglages et contournements gardés
tels quels. Aucun des tickets suivis (#200, #228, #239, #299) n'a bougé,
aucune question ne nous est posée.

| Flash-Next, 1 session, silentchuck | 0.11.0 (10/10, 16:37, mesuré seul) | 0.12.0 (11/10, 13:53, après le 27B) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 1 148 à 1 409 | 1 082 à 1 405 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 498 à 1 513 / 1 606,2 / 1 618,8 | 1 187 et 1 522 / 1 589,1 / 1 588,0 |
| décode code (t/s) | 71,5 à 72,5 | 68,1 à 73,9 |
| chargement, mémoire | 85,8 s, 109 745 Mio | 103,3 s, 108 484 Mio |
| agentique, cache disque | 16/16, 51 requêtes, repris 98,6 %, prefill 8 s, décode 76 s à 52,7 t/s, acceptance 84,6 % | 16/16, 49 requêtes, repris 93,5 %, prefill 10 s, décode 69 s à 55,7 t/s, acceptance 85,7 % |
| reprises disque / RAM / ratés | 3 / 48 / 0 | 1 / 45 / 3 (un `no_checkpoint`, deux `prefix_changed`) |
| points de reprise disque écrits, `write_ms` | 0 (75 refus `min_step`) | 3, 103 à 124 ms (69 refus `min_step`) |
| passes 1/2/3 (s), dont `creation` | 32,5 / 26,1 / 29,7, dont 17,4 / 14,3 / 18,2 | 30,4 / 24,6 / 27,1, dont 15,0 / 13,1 / 15,7 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 256 ms | 247 ms |

| 27B, 1 session, silentchuck | 0.11.0 (10/10, 17:48) | 0.12.0 (11/10, 13:46) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 527 à 558 | 527 à 558 |
| prefill à 6,5k / 52k / 32k (t/s) | 585 / 522,5 / 561,5 | 586 / 522,3 / 561,7 |
| décode prose / code (t/s) | 42,8 à 47,0 / 65,3 à 66,9 | 39,9 à 48,7 / 66,4 à 66,9 |
| chargement, mémoire | 26,1 s, 82 346 Mio | 28,1 s, 82 373 Mio |
| agentique, cache disque | 16/16, 49 requêtes, repris 93,5 %, prefill 16 s, décode 98 s à 43,8 t/s, acceptance 72,1 % | 16/16, 50 requêtes, repris 98,8 %, prefill 10 s, décode 98 s à 42,5 t/s, acceptance 71,0 % |
| reprises disque / RAM / ratés | 1 / 45 / 3 | 3 / 47 / 0 |
| points de reprise disque écrits, `write_ms` | 3, 231 à 236 ms | 0 (81 refus `min_step`) |
| passes 1/2/3 (s), dont `creation` | 42,6 / 37,7 / 36,4, dont 20,1 / 19,4 / 18,8 | 37,4 / 39,0 / 36,9, dont 18,4 / 19,9 / 20,1 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 355 ms | 353 ms |

Lecture :

- **Pas de régression de justesse ni de boucle** : 16/16 sur les deux
  modèles avec les arguments d'outils désormais diffusés (#534), aucun
  `generation_failed`, aucune erreur dans les journaux hors le `404` connu
  du préchargement.
- **27B au niveau de la 0.11.0**, comme attendu : prefill à moins de 0,1 %,
  décode en code identique, premier token identique. La prose va de 39,9 à
  48,7 t/s sur trois requêtes (42,8 à 47,0 la veille) : dispersion plus
  large, médiane au même niveau.
- **Flash-Next, prefill long 1 à 2 % plus bas** (1 589 t/s à 52k contre
  1 606, 1 588 à 32k contre 1 619), une requête par point : c'est le sens et
  l'ordre de grandeur que #536 annonce (2,94 % au plus), mais aussi l'écart
  entre les deux séries 0.10.0 de la même machine (1 584 et 1 568 à 52k).
  Ni établi ni écarté.
- **Flash-Next, première requête de chaque taille plus lente** : 1 082 t/s à
  1,4k et 1 187 t/s à 6,5k à la première passe, 1 405 et 1 522 ensuite (la
  veille : 1 148 puis 1 407, et 1 498 puis 1 513). L'écart à 6,5k est
  nouveau, cause non cherchée, une mesure.
- **Flash-Next, décode en code plus dispersé** (68,1 à 73,9 t/s contre 71,5
  à 72,5), deux requêtes sur trois sous la veille, alors que le décode
  agentique monte à 55,7 t/s (52,7) avec une acceptance au même niveau
  (85,7 %). Les deux mesures se contredisent : pas de conclusion sur le
  décode, à relire à la prochaine série.
- **Chargement de Flash-Next à 103,3 s** contre 85,8 s (77 à 80 s en
  0.10.0), une mesure, juste après l'arrêt du 27B.
- **Cache disque, les rôles s'inversent** : le 27B reprend tout (98,8 %,
  3 reprises disque, aucun raté) et Flash-Next recalcule ses trois débuts
  de conversation (93,5 %, les trois ratés habituels d'une série à cache
  froid), à l'inverse de la veille. Le 27B avait écrit 3 points de reprise
  en 0.11.0 et fait 3 reprises disque ici : cohérent avec une relecture,
  après redémarrage et montée de version, de points écrits au nouveau
  format, laissée « non exercée » la veille (lu dans les compteurs, non
  vérifié fichier par fichier). Pour Flash-Next, la cause n'est pas
  établie : ses points dataient de la 0.10.0, le cache était presque plein
  (14,9 Go retenus sur 17,2 au moment des écritures, une éviction `lru`
  pendant la série) et la machine a servi en usage réel entre les deux
  séries.
- **Écritures de Flash-Next passé en second : normales** (3 points de
  170 Mo en 103 à 124 ms). Les écritures lentes vues en 0.9.1 juste après le
  27B ne se revoient pas ; ici le 27B n'a rien écrit avant lui, donc la
  question de l'ordre de `remesure.sh` reste ouverte.
- **Coût de #549 non lu** : les journaux de la série n'ont pas de champ de
  temps de capture des snapshots, et le chemin de repli (device sans marge)
  n'est pas exercé par nos bancs (1 session, prompts de 52k au plus).
  Mémoire de crête 1,3 Gio plus basse sur Flash-Next (108 484 Mio contre
  109 745), une mesure.
- **Gain de #534 non mesuré** : le banc ne chronomètre pas le premier
  fragment d'argument d'un appel d'outil ; les temps par passe sont au
  niveau de la veille ou un peu en dessous (Flash-Next 30,4 / 24,6 / 27,1 s
  contre 32,5 / 26,1 / 29,7).

Les deux défauts du banc notés à l'entrée de la 0.11.0 (`.out` agentique à
0 token, `failed to preload … 404` au lancement) sont toujours là, non
corrigés.

## Release v0.11.0 (10/10/2026), retenue le jour même, mesurée sur silentchuck

Choix de l'utilisateur du 10/10/2026 : monter et mesurer Flash-Next sur
silentchuck (« on applique et on test flash-next sur silentchuck »), retenir
sur cette série, puis remesurer le 27B (« fait, et enchaine avec le 27b »).
Image épinglée en `gufo-runtime:0.11.0` (`d3b75a5`, yaml inchangé).
**Première montée mesurée sur silentchuck et non sur bigchuck** : les
tableaux ci-dessous se comparent aux séries 0.10.0 faites sur silentchuck le
09/10/2026 au soir (`remesure-silentchuck-essai1.log` de 19:32 à 19:41,
`remesure-silentchuck.log` de 19:59 à 20:13, journaux agentiques de la seconde
dans `resultats/agentic/2026-10-09-0.10.0-silentchuck/`), pas aux tableaux
des entrées précédentes, mesurés sur bigchuck. Une série par modèle :
`remesure.sh flashnext` de 16:36 à 16:44, `remesure.sh 27b` de 17:47 à 17:57
(`remesure.log` et `remesure-27b.log` de `~/llm/gufo-test`), journaux
agentiques dans `resultats/agentic/2026-10-10-0.11.0/`. 16/16 sur les deux
modèles, pas de boucle. Vérifié après chaque remesure : `GUFO_IMAGE` en
0.11.0 dans le `.env` d'usage, `gufo version 0.11.0 (e3c0d4c)` dans le
conteneur, Flash-Next préchargé, 37 threads ; après celle de Flash-Next, une
requête avec `stop` en direct sur `:8009` (« 1 à 4 », `finish_reason` stop).
Proxy, voix, transcription et image non revérifiés ; images dans les
résultats d'outils (#506) non essayées.

Contenu (notes de release, diff de documentation v0.10.0...v0.11.0) :

- **Refonte du cache de continuation, première livraison** (cartes de la RFC
  #488 / #489) : contrats d'adaptateur communs (#493), registre de
  ressources et réservations transactionnelles (#496), blocs partagés et
  provenance des points de reprise (#498), index de préfixes cohérent
  (#500), baux de slots et gardes de mutation (#501), politique de rétention
  et événements rejouables (#503), support HIP engagé et pools de transfert
  (#504), lignes empruntées gardées tant que les slots sont inactifs (#505),
  manifestes disque et index de métadonnées au démarrage (#507), publication
  des points de reprise avec reprise après crash (#509), transferts par
  morceaux bornés (#515), sélection et éviction des points de reprise
  résidents et durables (#517). C'est la livraison annoncée à l'entrée de la
  0.10.0 comme « à requalifier ».
- **#476** : frontière vivante gardée quand une branche restaure son point de
  reprise emprunté.
- **#518, noyaux de décodage de Flash-Next** : lignes Q8_1 écrites par le
  producteur, chargements anticipés, réductions DPP / `permlanex16`, lectures
  Q4_K / HC sans branche. Annoncé (EXPERIMENTS.md) : tg32 +5,8 à +6,0 % à
  profondeur 0 et +7,1 à +7,2 % à 32K sur deux machines, rejeu agentique
  servi +6,8 % / +7,1 %, 2 à 4 sessions concurrentes +3,9 à +4,4 %, prefill
  et mémoire de crête inchangés, logits identiques à l'octet (QUALITY.md :
  1 017 118 720 comparaisons à 64K / 128K).
- **#506** : images gardées dans les résultats d'outils (`input_image` dans
  une sortie d'appel de fonction de Responses, `image_url` dans un message
  `role:"tool"` de Chat), seul changement de `docs/SERVER.md`.
- **#532** (tableaux de métadonnées GGUF d'entiers 8 et 16 bits), **#520**
  (cause des échecs de génération journalisée), **#499** (Qwen-Image :
  envois de poids par tampons épinglés, non mesuré ici).
- Rien pour le 27B hors du cache. Après la release, donc hors de l'image :
  #530, #512, #510 et #533, tous sur `/v1/messages`.

Confrontation des paramètres (10/10/2026) : `gufo serve llm --help` des
images 0.10.0 et 0.11.0 identique (68 lignes, comparé sur silentchuck),
aucune option ajoutée ni retirée, aucun défaut changé ; `docs/CLI.md`
inchangé. Réglages et contournements gardés tels quels : la refonte du cache
n'apporte aucune option, `--cache-disk`, 16 Gio et staging 8 Gio restent
posés. Aucun des tickets suivis (#200, #228, #239, #299) n'a bougé.

| Flash-Next, 1 session, silentchuck | 0.10.0, série 1 (19:39) | 0.10.0, série 2 (20:06) | 0.11.0 (16:37) |
|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 1 145 à 1 396 | 1 140 à 1 396 | 1 148 à 1 409 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 478 à 1 481 / 1 583,7 / 1 597,8 | 1 391 à 1 478 / 1 568,2 / 1 576,8 | 1 498 à 1 513 / 1 606,2 / 1 618,8 |
| décode code (t/s) | 66,7 à 67,4 | 66,0 à 67,5 | 71,5 à 72,5 |
| chargement, mémoire | 77,2 s, 109 419 Mio | 79,9 s, 109 216 Mio | 85,8 s, 109 745 Mio |
| agentique, cache disque | non gardé | 16/16, 51 requêtes, repris 93,8 %, prefill 10 s, décode 82 s à 48,6 t/s, acceptance 85,7 % | 16/16, 51 requêtes, repris 98,6 %, prefill 8 s, décode 76 s à 52,7 t/s, acceptance 84,6 % |
| reprises disque / RAM / ratés | | 1 / 47 / 3 | 3 / 48 / 0 |
| points de reprise disque écrits | | 3 | 0 (75 refus `min_step`) |
| passes 1/2/3 (s), dont `creation` | | 40,4 / 26,4 / 28,3, dont 22,8 / 15,0 / 17,1 | 32,5 / 26,1 / 29,7, dont 17,4 / 14,3 / 18,2 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | | 260 ms | 256 ms |

| 27B, 1 session, silentchuck | 0.10.0, série 1 (19:32) | 0.10.0, série 2 (19:59) | 0.11.0 (17:48) |
|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 524 à 554 | 525 à 553 | 527 à 558 |
| prefill à 6,5k / 52k / 32k (t/s) | 583 / 521,6 / 560,3 | 583 à 584 / 521,7 / 560,7 | 585 / 522,5 / 561,5 |
| décode prose / code (t/s) | 43,1 à 47,8 / 45,4 à 66,3 | 43,7 à 48,1 / 66,1 à 67,4 | 42,8 à 47,0 / 65,3 à 66,9 |
| chargement, mémoire | 24,1 s, 82 760 Mio | 23,6 s, 82 500 Mio | 26,1 s, 82 346 Mio |
| agentique, cache disque | non gardé | 16/16, 49 requêtes, repris 98,7 %, prefill 10 s, décode 97 s à 43,0 t/s, acceptance 71,0 % | 16/16, 49 requêtes, repris 93,5 %, prefill 16 s, décode 98 s à 43,8 t/s, acceptance 72,1 % |
| reprises disque / RAM / ratés | | 1 / 48 / 0 | 1 / 45 / 3 (un `no_checkpoint`, deux `prefix_changed`) |
| points de reprise disque écrits, `write_ms` | | 0 | 3, 231 à 236 ms |
| passes 1/2/3 (s), dont `creation` | | 38,8 / 35,4 / 37,4, dont 19,5 / 18,8 / 19,1 | 42,6 / 37,7 / 36,4, dont 20,1 / 19,4 / 18,8 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | | 355 ms | 355 ms |

Lecture :

- **Décode de Flash-Next à +6 à +8 %** : 71,5 à 72,5 t/s en code contre 66,0
  à 67,5 sur les deux séries 0.10.0, trois requêtes par série ; 52,7 t/s en
  agentique contre 48,6. C'est #518, au niveau de ce qu'il annonce.
  Acceptance agentique à 84,6 %, dans la fourchette habituelle (84,6 à
  85,7 %) : les 82,0 % de la première série 0.10.0 sur bigchuck ne se
  revoient pas.
- **Prefill long de Flash-Next à +1,4 à +2,7 %** (1 606 t/s à 52k contre
  1 584 et 1 568, 1 619 à 32k contre 1 598 et 1 577), une requête par série,
  alors que #518 annonce un prefill inchangé : l'écart entre les deux séries
  0.10.0 (1 %) est du même ordre, à ne pas tenir pour un gain. Chargement
  6 à 9 s plus long (85,8 s contre 77,2 et 79,9), une mesure.
- **27B au niveau de la 0.10.0**, comme attendu (rien pour lui hors du
  cache) : prefill à moins de 0,5 %, décode dans la dispersion des deux
  séries, premier token identique.
- **Cache disque, ce que la série dit de la refonte** : les 16 Gio de points
  de reprise écrits en 0.10.0 sont relus par la 0.11.0 (3 reprises disque et
  aucun raté sur Flash-Next, 1 sur le 27B), sans message de migration ni de
  rejet dans les journaux. L'écriture au nouveau format n'est exercée que
  par le 27B : 3 points de reprise de 323 Mo en 231 à 236 ms ; Flash-Next
  n'en a écrit aucun (75 refus `min_step`, tout était déjà repris). Une
  éviction (`action=removed reason=lru`) pendant la série du 27B, aucun
  refus `staging_capacity`. Non exercés : la reprise après crash (#509) et
  la relecture au redémarrage d'un point écrit par la 0.11.0.
- **Reprise du 27B à 93,5 % et trois ratés** contre 98,7 % et aucun à la
  série 2 de la veille : c'est le chiffre habituel d'une série à cache froid
  (93,6 % sur bigchuck en 0.9.1 et en 0.10.0, mêmes trois débuts de
  conversation), et la série 2 de la veille suivait une série 1 qui avait
  peuplé le cache. Ses points de reprise de la veille n'ont donc pas servi
  aux trois débuts de conversation ; la cause n'est pas établie (évincés par
  le cache plein, 16,9 Gio retenus sur 17,2 au moment des écritures, ou
  illisibles en 0.11.0). Flash-Next, mesuré avant lui, a repris les siens.
- **Non comparable à bigchuck** : silentchuck donne un prefill du 27B plus
  haut (522 t/s à 52k contre 500) et une mémoire plus haute (82 Gio contre
  77, 109,5 contre 107,5 sur Flash-Next) dans les deux versions ; aucune
  mesure 0.11.0 n'a été faite sur bigchuck.

Deux défauts du banc vus sur silentchuck, présents à l'identique dans les
séries 0.10.0, donc sans lien avec la montée, non corrigés :

- le `.out` de `agentic.sh` affiche « prompt 0 tok (+0 du cache, 0 %),
  généré 0 tok » sur chaque scénario (lignes `TSV` à zéro) : les chiffres
  agentiques des tableaux viennent de `journal.py`, donc du journal de gufo,
  et les temps mur du `.out` ;
- `[ERROR] failed to preload model qwen3.8-flash-next: status 404` (ou
  `qwen3.8-27b`) une fois au lancement du routeur du banc : gufo répond 404
  à un `GET /` (`[WARN] [http] … path=/ status=404`), le modèle est chargé
  quand même et le banc l'attend.

## Release v0.10.0 (09/10/2026), retenue le jour même

Choix de l'utilisateur du 09/10/2026, question par question (checklist) :
monter (image épinglée en `gufo-runtime:0.10.0`, `9a6d9a1`, yaml inchangé),
remesurer Flash-Next seul (seul modèle dont le moteur change ; 27B et
DeepSeek non remesurés) avec une seconde série, machine libre tout de suite,
puis retenir la version malgré la boucle de la seconde série ; le 27B est
remesuré ensuite, à sa demande (« 27B en 0.10.0 », plus bas). Les deux temps
sont enchaînés par `essais/montee-0.10.0.sh` (non versionné, 14:35 à 14:57) :
`remesure.sh flashnext`, puis `TAG=…-passe2 remesure.sh flashnext`. 16/16 à
la première série, **15/16 à la seconde** : `creation` passe 1 arrêté par le
garde-temps de 300 s, boucle d'appels d'outils de la forme de #388 (plus
bas). Prefill long à +5 à +7 %, écritures du cache disque normales.
Vérifié après la remesure : `GUFO_IMAGE` en 0.10.0 dans le `.env` d'usage,
Flash-Next préchargé, une requête avec `stop` en direct sur `:8009` (« 1 à
4 », `finish_reason` stop), 37 threads dans le processus gufo. Proxy, voix,
transcription et image non revérifiés ; `/v1/messages` avec outils (#469)
non essayé.

Contenu (notes de release, diff de documentation v0.9.1...v0.10.0, corps des
PR) :

- **#485, prefill et rattrapage MTP de Flash-Next** : écritures
  d'activation, envois n-gram et copies d'états cachés MTP retirés, noyaux
  GDN / experts / projections, scratch du sélecteur mieux rempli à long
  contexte. Annoncé à pp2048 en HTTP, un échantillon par point : AR 1 644,7
  → 1 700,5 t/s à profondeur 0, 1 546,8 → 1 586,0 à 32K, 1 446,1 → 1 478,7
  à 128K ; MTP 1 560,1 → 1 642,9, 1 503,1 → 1 541,4, 1 408,1 → 1 436,9 ;
  décode à ±0,5 %, 40 Mio de scratch partagé en moins. Rattrapage MTP
  corrigé à la frontière d'attention dense/creuse (la dernière tuile suit
  désormais le découpage du prédicteur complet). Sorties annoncées
  identiques (7 946 240 logits à l'octet après 32 640 tokens, hashes des 24
  complétions du balayage). Réserve de la PR : continuation courte MTP à
  194K 0,9 % plus lente.
- **#469, outils et streaming sur `/v1/messages`** : `tools` (`input_schema`)
  et `tool_choice` posés sur le chemin d'outils de Chat, SSE au format
  Anthropic ; Claude Code peut pointer sur gufo (deux sessions courtes
  vérifiées en amont sur Flash-Next). Écarts gardés : `usage.input_tokens`
  inclut les tokens en cache (Anthropic et llama.cpp ne comptent que le
  recalculé), outils serveur en 400, images dans un `tool_result` refusées,
  `/v1/messages/count_tokens` en 501 ; reprise à 0 token si le premier tour
  force l'outil et que la relecture passe en `auto` (comportement de Chat,
  inchangé). Le filtre de streaming partagé est retouché (`<think>` collé au
  raisonnement) ; Chat et Responses annoncés identiques à `main` sur 16
  suites fonctionnelles.
- **#482, DeepSeek** : tuiles IQ2 gate/up 8 lignes hors scratch, lots de 2 à
  31 tokens seulement (prompts courts, dernier bloc d'un long prompt), +1,7
  à +2,0 % annoncés de pp8 à pp24, rien à partir de pp32, sorties
  identiques au bit. Non mesuré ici.
- **#481, Qwen-Image** : moitiés de valeurs de l'attention fusionnée
  déroulées, pour clang 23 (image toujours en clang 22). Non mesuré ici.
- **#488, #489** : RFC (2 224 lignes) et 20 cartes d'une refonte du cache de
  continuation (adaptateurs Flash-Next, 27B et DeepSeek, nouveau format
  disque, bascule finale), documentation seule. À sa livraison, reprise,
  `--cache-disk` et staging 8 Gio seront à requalifier.
- Rien pour le 27B.

Confrontation des paramètres (09/10/2026) : `gufo serve llm --help` des
images 0.9.1 et 0.10.0 identique (68 lignes, comparé sur bigchuck), aucune
option ajoutée ni retirée, aucun défaut changé ; `docs/SERVER.md` ne change
que pour `/v1/messages`, `docs/CLI.md` inchangé. Réglages et contournements
gardés tels quels.

Journaux dans `resultats/agentic/2026-10-09-0.10.0/` et
`…-0.10.0-passe2/`. Flash-Next contre la 0.9.1 (colonne v0.10.0 du second
tableau = la première série) :

| Flash-Next, 1 session | 0.9.1, passe 1 | 0.9.1, passe 2 | 0.10.0, passe 1 | 0.10.0, passe 2 |
|---|---|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | OK | sanity, aiguilles, tour 2 à 100 % : OK | OK |
| prefill court, 1,4 à 1,6k (t/s) | 437 à 1 319 | 1 021 à 1 319 | 1 277 à 1 389 | 862 à 1 385 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 376 à 1 397 / 1 480,9 / 1 492,6 | 1 389 à 1 394 / 1 479,8 / 1 484,0 | 1 437 à 1 472 / 1 583,2 / 1 593,1 | 1 415 à 1 441 / 1 558,7 / 1 563,4 |
| décode code (t/s) | 68,2 à 68,7 | 64,6 à 69,1 | 66,4 à 69,0 | 66,6 à 69,4 |
| chargement, mémoire | 82,2 s, 107,5 Gio | 88,5 s, 107,4 Gio | 84,7 s, 107,5 Gio | 92,8 s, 107,4 Gio |
| agentique, cache disque | 16/16, 53 requêtes, repris 91,5 %, prefill 14 s, décode 85 s à 48,6 t/s, acceptance 85,7 % | 16/16, 49 requêtes, repris 99,2 %, prefill 5 s, décode 73 s à 51,0 t/s, acceptance 84,6 % | 16/16, 51 requêtes, repris 93,6 %, prefill 10 s, décode 76 s à 51,3 t/s, acceptance 82,0 % | **15/16**, 196 requêtes dont la boucle, repris 99,6 %, prefill 55 s, décode 304 s à 55,8 t/s, acceptance 96,2 % (recopie) |
| reprises disque / RAM / ratés | 0 / 49 / 4 | 4 / 45 / 0 | 1 / 47 / 3 | 3 / 193 / 0 |
| points de reprise disque écrits, `write_ms` | 4, 2 342 à 3 220 ms | 0 | 3, 119 à 164 ms | 10, 172 à 511 ms (220 Mo et plus, contexte de la boucle) |
| `creation`, passes 1/2/3 (s) | 22,5 / 20,6 / 15,1 | 16,1 / 14,5 / 14,1 | 15,2 / 14,3 / 20,2 | **300,0 (FAIL)** / 16,1 / 14,8 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 263 ms | 260 ms | 250 ms | 323 ms (186 requêtes, boucle comprise) |

Lecture :

- **Prefill long à +5 à +7 %** : 1 583 puis 1 559 t/s à 52k contre 1 481 et
  1 480, 1 593 puis 1 563 à 32k contre 1 493 et 1 484, une requête par
  série ; à 6,5k 1 437 à 1 472 puis 1 415 à 1 441 contre 1 376 à 1 397
  (+3 à +5 %). C'est #485, au-dessus des +2 à +5 % annoncés à pp2048.
  Prefill court : passes 2 et 3 à 1 380 à 1 389 t/s contre 1 305 à 1 319
  (+5 %). Décode du banc et mémoire inchangés.
- **Boucle sur `creation` à la seconde série, forme de #388** (session pi
  `2026-10-09T12-49-34-008Z…`, 150 appels d'outils, aucun texte) : `test.js`
  écrit avec une valeur attendue fausse (`median([4, 1, 7, 2])` attendu 4),
  `3 !== 4`, edit sans texte vers 5,5, `3 !== 5.5`, enquête sur
  l'environnement (md5 et `touch` des fichiers, `NODE_OPTIONS`, copie de
  `stats.js` dans `/tmp`, `od -c`), puis recopie du même petit script avec
  un compteur (`t1.js` à `t136.cjs`, « somme: 6, moyenne: 3 ») jusqu'au
  garde-temps. C'est la forme à compteurs de la 0.5.0 ; différence : le test
  n'est jamais repassé au vert avant la boucle (5,5 est resté dans
  `test.js`). 149 appels distincts sur 150 (le compteur change), donc pas
  une recopie octet pour octet. Une boucle sur 6 sessions `creation` en
  0.10.0, contre 1 sur 30 en 0.2.0 et 2 sur 38 en 0.5.0 (« Ticket #388 »,
  étape 4) : une occurrence ne donne pas un taux, et #388 a établi le
  mécanisme dans toutes les versions. Retenue par l'utilisateur sans série
  supplémentaire ; pas de ticket.
- **Chiffres agentiques de la seconde série non comparables** : 196
  requêtes dont environ 150 de la boucle, d'où le décode à 55,8 t/s et
  l'acceptance à 96,2 % (texte recopié), les 10 points de reprise écrits et
  le premier token à 323 ms. La reprise à cache disque chaud ne se lit donc
  pas cette fois (3 reprises disque, aucun raté).
- **Acceptance à 82,0 % à la première série**, valeur la plus basse de la
  colonne depuis la 0.4.0 (84,6 à 85,7 % de la 0.5.0 à la 0.9.1), sur une
  série, avec un décode agentique inchangé (51,3 t/s). #485 touche le
  rattrapage MTP : à relire à la prochaine série propre, non conclu.
- **Écritures du cache disque normales à la première série** (119 à 164 ms,
  trois points de reprise de 169,6 à 170,5 Mo), Flash-Next étant mesuré
  seul, sans le 27B avant lui : va dans le sens de l'hypothèse de l'ordre de
  la remesure (« Écritures du cache disque : essai croisé »), sans la
  prouver. Une passe du prompt court reste lente au banc de la seconde
  série (862 t/s à la première passe de « bench »).
- **Première série à cache disque froid une quatrième fois** : un
  `no_checkpoint`, deux `prefix_changed`, une reprise disque, 93,6 %.
- **Aucun refus de staging** aux deux séries.

### 27B en 0.10.0

À la demande de l'utilisateur après la décision (« test le 27b »), le
09/10/2026 de 15:13 à 15:23 : `remesure.sh 27b`, une série, journal dans
`essais/montee-0.10.0-27b.log`, journaux agentiques dans
`resultats/agentic/2026-10-09-0.10.0/` (`avant/` y est la série à staging au
défaut de la 0.9.1, sur cache chaud, non comparable). Contre la série de la
0.9.1 de la veille :

| 27B, 1 session | 0.9.1 | 0.10.0 |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 503 à 539 | 510 à 540 |
| prefill à 6,5k / 52k / 32k (t/s) | 558 / 495,3 / 531,9 | 566 / 499,9 / 535,8 |
| décode prose / code (t/s) | 39,2 à 48,9 / 64,9 à 65,7 | 41,1 à 50,7 / 65,2 à 66,0 |
| chargement, mémoire | 33,5 s, 77 Gio | 30,5 s, 77 Gio |
| agentique, cache disque | 16/16, 49 requêtes, repris 93,6 %, prefill 16 s, décode 42,1 t/s, acceptance 72,5 % | 16/16, 50 requêtes, repris 93,6 %, prefill 18 s, décode 43,3 t/s, acceptance 71,0 % |
| reprises disque / RAM / ratés | 1 / 45 / 3 | 1 / 46 / 3 |
| `creation`, passes 1/2/3 (s) | 20,2 / 22,2 / 14,9 | 23,1 / 17,7 / 21,5 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 359 ms | 360 ms |

- **Pas de régression, pas de boucle** : 16/16, débits au niveau de la
  0.9.1 alors que la release ne touche pas le 27B. Prefill 0,7 à 1,4 % plus
  haut (566 contre 558 à 6,5k, 499,9 contre 495,3 à 52k, 535,8 contre 531,9
  à 32k), une requête ou deux par point, dans le bruit d'une série ; il
  reste 0,5 à 1 % sous la 0.7.0 (570 à 6,5k, 502 à 52k).
- Trois points de reprise disque écrits (`write_ms` 272 à 556 ms), mêmes
  trois débuts de conversation recalculés (un `no_checkpoint`, deux
  `prefix_changed`), aucun refus de staging.
- Usage réel relancé à la fin (Flash-Next, conteneur `gufo-8009`).

## Release v0.9.1 (08/10/2026), retenue le jour même

Choix de l'utilisateur du 08/10/2026, question par question (checklist) :
monter (image épinglée en `gufo-runtime:0.9.1`, `7277964`, yaml inchangé),
remesurer le 27B et Flash-Next avec une seconde série de Flash-Next, garder
le staging de 8 Gio et y ajouter un essai du 27B au défaut, machine libre.
Les trois temps sont enchaînés par `essais/montee-0.9.1.sh` (non versionné,
14:45 à 15:15) : `remesure.sh 27b flashnext`, `TAG=…-passe2 remesure.sh
flashnext`, puis une boucle agentique du 27B sans
`--cache-disk-staging-bytes`. 16/16 aux quatre séries, pas de régression de
débit, prefill long de Flash-Next à +4 %. Un point reste ouvert, les
écritures du cache disque de Flash-Next vingt fois plus lentes à la première
série ; l'utilisateur retient la version et le note à vérifier, puis
demande un nouvel essai : l'essai croisé 0.9.0 / 0.9.1 ne le reproduit pas
(plus bas), pas de ticket.
Vérifié après la remesure : `GUFO_IMAGE` en 0.9.1 dans le `.env` d'usage,
Flash-Next préchargé, une requête avec `stop` en direct sur `:8009` (« 1 à
4 », `finish_reason` stop), 37 threads dans le processus gufo. Proxy, voix,
transcription et image non revérifiés (rien dans la 0.9.1 n'y touche).

Journaux dans `resultats/agentic/2026-10-08-0.9.1/`, `…-0.9.1-passe2/` et
`…-0.9.1-staging-defaut/`. Flash-Next contre la 0.9.0 (colonne v0.9.1 du
second tableau = la première série) :

| Flash-Next, 1 session | 0.9.0, passe 1 | 0.9.0, passe 2 | 0.9.1, passe 1 | 0.9.1, passe 2 |
|---|---|---|---|---|
| banc HTTP, justesse | OK | OK | sanity, aiguilles, tour 2 à 100 % : OK | OK |
| prefill court, 1,4 à 1,6k (t/s) | 1 241 à 1 347 | 1 242 à 1 346 | 437 à 1 319 | 1 021 à 1 319 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 416 / 1 424,1 / 1 432,4 | 1 400 à 1 417 / 1 415,6 / 1 428,9 | 1 376 à 1 397 / 1 480,9 / 1 492,6 | 1 389 à 1 394 / 1 479,8 / 1 484,0 |
| décode code (t/s) | 66,2 à 68,4 | 65,8 à 69,0 | 68,2 à 68,7 | 64,6 à 69,1 |
| chargement, mémoire | 85,5 s, 107 Gio | 81,1 s, 107 Gio | 82,2 s, 107,5 Gio | 88,5 s, 107,4 Gio |
| agentique, cache disque | 16/16, 53 requêtes, repris 93,1 %, prefill 11 s, décode 82 s à 51,1 t/s, acceptance 84,6 % | 16/16, 51 requêtes, repris 98,6 %, prefill 7 s, décode 78 s à 50,6 t/s, acceptance 85,7 % | 16/16, 53 requêtes, repris 91,5 %, prefill 14 s, décode 85 s à 48,6 t/s, acceptance 85,7 % | 16/16, 49 requêtes, repris 99,2 %, prefill 5 s, décode 73 s à 51,0 t/s, acceptance 84,6 % |
| reprises disque / RAM / ratés | 1 / 49 / 3 | 3 / 48 / 0 | 0 / 49 / 4 | 4 / 45 / 0 |
| points de reprise disque écrits, `write_ms` | 3, 115 à 127 ms | 0 | 4, 2 342 à 3 220 ms | 0 |
| `creation`, passes 1/2/3 (s) | 23,0 / 20,9 / 14,0 | 15,3 / 14,5 / 21,5 | 22,5 / 20,6 / 15,1 | 16,1 / 14,5 / 14,1 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 254 ms | 254 ms | 263 ms | 260 ms |

Lecture :

- **Prefill long à +4 %** aux deux séries : 1 481 puis 1 480 t/s à 52k
  contre 1 424 puis 1 416, 1 493 puis 1 484 à 32k contre 1 432 puis 1 429,
  une requête par série. C'est #470 (blocs de 4 096 tokens), sous les +6 à
  +11 % annoncés par la PR sur des prompts de dépôt et dans la fourchette
  d'un relecteur amont (+3,6 à +7 %). Prefill à 6,5k 1 à 2 % plus bas
  (1 376 à 1 397 contre 1 400 à 1 417), dans le sens des -0,7 % que #459
  annonce en clang 22 sur pp2048 ; une requête par passe, non conclu.
- **Mémoire inchangée** (107,5 et 107,4 Gio contre 107) et 37 threads dans
  gufo en usage : les +1,3 Gio et les 96 lecteurs n-gram de la description
  de #470 ont été retirés avant le merge (commentaire de francescobozzo du
  07/10), ce que `EXPERIMENTS.md` de Flash-Next ne dit pas encore (« 128
  readers », « +1.3 GiB »).
- **Écritures du cache disque de Flash-Next lentes à la première série,
  cause non établie** : les quatre points de reprise (169,6 à 171,1 Mo,
  1 508 à 1 554 tokens, trois d'entre eux de la même taille à l'octet près
  qu'en 0.9.0) s'écrivent en 2,3 à 3,2 s contre 115 à 127 ms la
  veille. Le 27B, sur le même disque six minutes plus tôt, écrit les siens
  en 246 à 312 ms (320 à 323 Mo), comme en 0.9.0. Même forme au banc HTTP,
  sans les `write_ms` pour le confirmer (le journal de gufo du banc n'est
  pas gardé) : deux passes du prompt court à 437 et 878 t/s (premier token
  à 3,1 et 1,6 s contre 1,0), une à 1 021 et une à 1 142 à la seconde série.
  Deux lectures possibles, non départagées : la version (#470 change les
  lectures n-gram de Flash-Next, en `O_DIRECT` sur ce NVMe, et lit le bloc
  suivant en avance) ou le disque (cache plein, 15 puis 16 Gio sur 16 ;
  même symptôme attribué au disque en 0.7.1, « Prefill court en baisse au
  banc », où il touchait les deux versions comparées). La seconde série
  agentique n'a rien écrit et ne tranche pas. Départagé le jour même par
  l'essai croisé ci-dessous : pas la version.
- **Première série à cache disque froid pour la troisième montée de
  suite** : un `no_checkpoint`, trois `prefix_changed`, aucune reprise
  disque, 91,5 % ; 99,2 % à la seconde, sur un cache écrit par la 0.9.1
  (4 reprises disque, aucun raté). Décode agentique à 48,6 t/s à la
  première série (51,1 en 0.9.0), 51,0 à la seconde : pas de baisse
  établie. Le ralentissement du décode MTP après une requête d'image
  signalé en relecture de #470 (73 à 199 ms) n'est pas mesuré par nos bancs
  (aucune image).
- **`creation` plus long à la première série** (22,5 et 20,6 s), comme en
  0.9.0 : le modèle écrit une valeur attendue fausse dans `test.js`, la
  corrige et le dit (« mon attente pour le cas 4 était fausse »). Pas de
  boucle.
- **Aucun refus de staging** aux quatre séries.

### Écritures du cache disque : essai croisé 0.9.0 / 0.9.1

À la demande de l'utilisateur (« on refait un test, et on va ouvrir un
ticket si c'est toujours pareil »), le 08/10/2026 de 15:46 à 15:54 :
`essais/ecriture-0.9.1.sh` (non versionné), bras alternés 0.9.0 / 0.9.1 /
0.9.0 / 0.9.1 sur Flash-Next, réglage du banc (1 session, cache disque
d'usage plein à 16 Gio, staging 8 Gio), sonde `essais/prefill-court.py`
(une requête courte, cinq « bench », trois « refactor », préfixe
aléatoire, chaque requête écrit un point de reprise). Journaux dans
`resultats/ecriture-2026-10-08/`.

| Bras | `write_ms` des 9 points de reprise (114 à 164 Mo) | prefill « bench », passes 2 à 5 (t/s) | prefill « refactor », passes 2 et 3 (t/s) |
|---|---|---|---|
| A1, 0.9.0 | 96 à 146 ms | 1 368 à 1 377 | 1 375 à 1 378 |
| B1, 0.9.1 | 96 à 131 ms | 1 357 à 1 363 | 1 361 à 1 362 |
| A2, 0.9.0 | 94 à 129 ms | 1 362 à 1 366 | 1 369 à 1 371 |
| B2, 0.9.1 | 103 à 155 ms | 1 346 à 1 352 | 1 366 |

**Non reproduit, pas de ticket** : les 18 écritures de la 0.9.1 tiennent
en 96 à 155 ms, comme celles de la 0.9.0 (94 à 146 ms), aucune au-dessus
de 160 ms, aucun prefill court lent (première passe de chaque prompt à
1 185 à 1 292 t/s dans les quatre bras). Les 2,3 à 3,2 s de la remesure ne
viennent donc pas de la version. Cause la plus probable, non vérifiée :
l'ordre de la remesure, où Flash-Next passait juste après le 27B, dont le
banc à 52k et la boucle agentique écrivent des points de reprise de
plusieurs Go dans un cache plein et en évincent autant (suppressions et
`discard=async` sur ce btrfs, le mécanisme mesuré sans gufo le 05/10,
« Prefill court en baisse au banc ») ; en 0.9.0 Flash-Next avait été
mesuré avant le 27B. Écart résiduel du prefill court en 0.9.1 : 0,5 à
1,5 % sous la 0.9.0 dans les deux paires, dans le sens des -0,7 % que #459
annonce en clang 22.

### 27B en 0.9.1

Une série, contre celle de la 0.9.0 de la veille :

| 27B, 1 session | 0.9.0 | 0.9.1 |
|---|---|---|
| banc HTTP, justesse | OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 505 à 537 | 503 à 539 |
| prefill à 6,5k / 52k / 32k (t/s) | 560 / 497,3 / 533,7 | 558 / 495,3 / 531,9 |
| décode prose / code (t/s) | 41,8 à 47,4 / 64,0 à 65,8 | 39,2 à 48,9 / 64,9 à 65,7 |
| chargement, mémoire | 31,5 s, 77 Gio | 33,5 s, 77 Gio |
| agentique, cache disque | 16/16, 49 requêtes, repris 93,4 %, prefill 18 s, décode 42,5 t/s, acceptance 70,0 % | 16/16, 49 requêtes, repris 93,6 %, prefill 16 s, décode 42,1 t/s, acceptance 72,5 % |
| reprises disque / RAM / ratés | 1 / 45 / 3 | 1 / 45 / 3 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 357 ms | 359 ms |

- **Pas de régression** : le coût de #459 en clang 22 (prefill de 16 à 64
  tokens 1,0 à 1,9 % plus lent d'après la PR) ne se voit ni au banc (0,4 %
  au plus, à des tailles où la PR annonce 1,1 % au plus) ni au premier
  token des petites requêtes (359 contre 357 ms). Le prefill reste 1 à 2 %
  sous la 0.7.0 (558 contre 570 à 6,5k, 495 contre 502 à 52k), deux séries
  de suite maintenant : écart stable, antérieur à la 0.9.1.
- Trois points de reprise disque écrits (`write_ms` 246 à 312 ms), mêmes
  trois débuts de conversation recalculés qu'en 0.7.0 et 0.9.0.

### Staging au défaut sur le 27B (#473)

Une boucle agentique du 27B avec `--cache-disk-staging-bytes` retiré de la
macro `gufo` le temps de la série (yaml restauré, rien de commité), après
les deux séries de Flash-Next : limite résolue à 11 383 192 576 octets
(10,6 Gio, le huitième de la RAM disponible après chargement, sous le
budget disque de 16 Gio) contre nos 8 Gio, 16/16, 50 requêtes, repris
98,7 % (3 reprises disque, aucun raté, cache peuplé par la première série),
décode 42,6 t/s, aucun refus `staging_capacity`. Aucun point de reprise
écrit (90 sautés, `min_step`) : le défaut ne gêne pas le 27B, mais
l'écriture sous ce défaut n'a pas été exercée. Pour Flash-Next, non essayé :
estimation d'après la mémoire relevée au banc (107 Gio utilisés sur 124) :
environ 17 Gio disponibles après chargement, soit un défaut d'environ
2 Gio, à peine au-dessus d'un point de reprise de session réelle
(1,5 Go), et #473 signale deux captures en file pour une même requête.
Staging de 8 Gio gardé.

v0.9.1 (`dea22ce`, image `gufo-runtime:0.9.1`, digest `79a7046bb5cc`),
publiée le 08/10/2026 à 12:05 UTC, image à 12:25. Contenu depuis v0.9.0 :
#470, prefill de Flash-Next par blocs de 4 096 tokens au lieu de 2 048,
rendu possible par un découpage dense au budget de l'indexeur (les logits de
prefill ne dépendent plus de la taille du bloc, sorties annoncées identiques
octet pour octet) et par la lecture en avance des lignes n-gram du bloc
suivant ; à côté d'un décode actif le prefill reste à `--prefill-chunk`
(512) ; #459, noyaux GEMM de prefill du 27B et un noyau de Flash-Next sans
spill de registres sous clang 23 (contraintes de source, test
`kernel_resources_test`), l'image restant construite en clang 22 ; #473,
staging automatique du cache disque sans plafond fixe de 1 Gio ; #464,
littéraux des tokens de contrôle de Qwen regroupés (refactor) ; #472, test.

Tickets suivis : #228 sans nouveau commentaire depuis le 06/10, la PR #459
qu'il citait est mergée et dans cette release ; #200, #239 et #299 n'ont pas
bougé. Aucune question ne nous est posée.

Confrontation des paramètres à la documentation amont :

- **08/10/2026, v0.9.1** (diff v0.9.0...v0.9.1 de la documentation, `--help`
  0.9.0 et 0.9.1 comparés sur bigchuck : une ligne d'écart) : le défaut de
  `--cache-disk-staging-bytes` devient le plus petit du huitième de la RAM
  disponible et du budget disque (« at most the disk budget and 1/8
  available RAM »), sans plafond de 1 Gio ; `docs/SERVER.md` et
  `docs/KV-CACHE.md` suivent, et #473 garde le conseil des 8 Gio explicites
  pour Flash-Next à 262144 de contexte. Aucune option ajoutée ni retirée.
  `--prefill-chunk` garde son défaut de 512 et ne borne que le prefill à
  côté d'un décode actif ; le bloc de 4 096 de #470 est une constante
  interne. Tableau des paramètres : seule la ligne du staging change
  (défaut de gufo), nos valeurs restent.

## Release v0.9.0 (07/10/2026), retenue le jour même

Choix de l'utilisateur du 07/10/2026 (« oui monte et remesure ») : image
épinglée en `gufo-runtime:0.9.0` (`7ea60a0`), yaml inchangé, puis
`remesure.sh flashnext` (Flash-Next, pas de `SANS_CACHE=1`), puis, à la
demande de l'utilisateur, `remesure.sh 27b` (une série, « 27B en 0.9.0 »
plus bas, première mesure du 27B depuis la 0.7.0). Pas de régression, 16/16
aux deux séries de Flash-Next et à celle du 27B.
Vérifié après la remesure : `gufo version 0.9.0 (2e35aaf)` dans le conteneur
d'usage (Flash-Next préchargé), une requête avec `stop` en direct sur `:8009`
(« 1 à 4 », `finish_reason` stop). Puis, à la demande de l'utilisateur, par
le proxy (`http://llmproxy`, modèles `bigchuck/…`) : les huit modèles
listés, la même requête avec `stop` (« 1 à 4 », stop), synthèse CustomVoice
(voix `aiden`, WAV 24 kHz, 4,4 s chargement compris), sa transcription par
Qwen3-ASR (phrase rendue mot pour mot, 3,6 s), liste des voix
(`/v1/audio/voices?model=…`), image 512² en 20 étapes (17,3 s, théière
lisible), retour à Flash-Next en 37,3 s. Édition d'image, VoiceDesign,
clonage et flux WebSocket non testés.

Deux séries le 07/10/2026 (8 min chacune, journaux dans
`resultats/agentic/2026-10-07-0.9.0/` et `…-0.9.0-passe2/`, colonne v0.9.0 du
second tableau = la première), contre la première série de la 0.8.1 :

| Flash-Next, 1 session | 0.8.1, passe 1 | 0.9.0, passe 1 | 0.9.0, passe 2 |
|---|---|---|---|
| banc HTTP, justesse | OK | sanity, aiguilles, tour 2 à 100 % : OK | OK |
| prefill court, 1,4 à 1,6k (t/s) | 1 243 à 1 329 | 1 241 à 1 347 | 1 242 à 1 346 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 400 à 1 404 / 1 406,2 / 1 421,9 | 1 416 / 1 424,1 / 1 432,4 | 1 400 à 1 417 / 1 415,6 / 1 428,9 |
| décode code (t/s) | 67,4 à 69,5 | 66,2 à 68,4 | 65,8 à 69,0 |
| chargement, mémoire | 83,5 s, 111 Gio | 85,5 s, 107 Gio | 81,1 s, 107 Gio |
| agentique, cache disque | 16/16, 49 requêtes, repris 91,2 %, prefill 11 s, décode 52,4 t/s, acceptance 85,7 % | 16/16, 53 requêtes, repris 93,1 %, prefill 11 s, décode 82 s à 51,1 t/s, acceptance 84,6 % | 16/16, 51 requêtes, repris 98,6 %, prefill 7 s, décode 78 s à 50,6 t/s, acceptance 85,7 % |
| reprises disque / RAM / ratés | 0 / 45 / 4 | 1 / 49 / 3 | 3 / 48 / 0 |
| `creation`, passes 1/2/3 (s) | 15,5 / 14,5 / 12,8 | 23,0 / 20,9 / 14,0 | 15,3 / 14,5 / 21,5 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 252 ms | 254 ms | 254 ms |

Lecture :

- **Pas de régression de débit**, et pas de gain net non plus : prefill à
  52k à 1 424 puis 1 416 t/s (1 406 et 1 399 en 0.8.1, 1 432 en 0.8.0), à 32k
  à 1 432 puis 1 429 (1 422 et 1 423), une requête par série. Les +9,5 % à
  32k que #445 annonce ne se voient pas à notre banc HTTP (écart de méthode
  non cherché) ; #463 vise 128k, que nous ne mesurons pas. Décode du code et décode agentique au niveau de
  la 0.8.1.
- **Mémoire à 107 Gio au lieu de 111** aux deux séries (107 375 et
  107 371 Mio), première baisse depuis que la ligne est tenue. Cohérent avec
  #445 (plus de copie de l'état complet aux points de reprise), non vérifié
  dans le code.
- **Reprise à 93,1 % à la première série, encore un effet de première
  série** : r5 (`no_checkpoint`), r7 et r15 (`prefix_changed`), trois débuts
  de conversation d'environ 1 550 tokens recalculés en entier, une seule
  reprise disque ; la seconde série, sur un cache disque écrit par la 0.9.0,
  revient à 98,6 % avec 3 reprises disque et aucun raté. Même forme qu'en
  0.8.1, mais sans la cause avancée alors : rien dans la 0.9.0 ne change le
  rendu du prompt de pi (#449 ne joue que sur un message système en cours de
  conversation, non vu dans les sessions de pi, sans vérification du prompt
  rendu) et `docs/KV-CACHE.md` annonce un format
  disque inchangé. Cause non établie. Deux montées de suite : compter une
  série à cache disque froid après chaque changement de version, quelle que
  soit la release, et lire la reprise sur la seconde.
- **`creation` plus long à la première série** (23,0 et 20,9 s aux deux
  premières passes, 21,5 s à la troisième de la seconde série) : le modèle
  écrit une valeur attendue fausse dans `test.js`, la corrige et relance, ce
  qu'il dit lui-même dans sa réponse (« mon attente était fausse »). Quelques
  tours de plus (53 et 51 requêtes contre 49), pas de boucle de vérification
  comme à la seconde série de la 0.8.1 ; échantillonnage non glouton, non
  imputé à la version.
- **Aucun refus de staging**, trois points de reprise disque écrits à la
  première série (`write_ms` 115 à 127 ms), aucun à la seconde (74 et 75
  sautés, `min_step`). Budget RAM automatique du cache inchangé (17,8 Gio) :
  `CmaTotal` vaut 0 sur bigchuck, 88d2139 est sans effet ici.
- Non observés dans ces séries, donc non vérifiés ici : #449 (message
  système en cours de conversation), #466 (points de branchement sous
  pression RAM), et la file par client à 16 (#467 ; `queue_budget` identique
  au démarrage, aucun rejet).

### 27B en 0.9.0

Une série le 07/10/2026 à 16:24 (`TAG=2026-10-07-0.9.0-27b`, 10 min), contre
la 0.7.0 du 04/10, dernière mesure du 27B ; les 0.7.1, 0.8.0 et 0.8.1 n'ont
pas été mesurées sur lui, un écart ne peut donc pas être attribué à l'une
d'elles.

| 27B, 1 session | 0.7.0 | 0.9.0 |
|---|---|---|
| banc HTTP, justesse | OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 520 à 544 | 505 à 537 |
| prefill à 6,5k / 52k / 32k (t/s) | 570 / 501,7 / | 560 / 497,3 / 533,7 |
| décode prose / code (t/s) | 45,1 à 50,3 / 64,6 à 66,5 | 41,8 à 47,4 / 64,0 à 65,8 |
| chargement, mémoire | 27,4 s, 77 Gio | 31,5 s, 77 Gio |
| agentique, cache disque | 16/16, 49 requêtes, repris 93,6 %, prefill 17 s, décode 42,5 t/s, acceptance 71,8 %, somme des médianes par passe 37,1 s | 16/16, 49 requêtes, repris 93,4 %, prefill 18 s, décode 42,5 t/s, acceptance 70,0 %, somme des médianes 37,9 s |
| reprises disque / RAM / ratés | 1 / 45 / 3 | 1 / 45 / 3 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | | 357 ms |

- **Pas de régression** : boucle agentique identique à la 0.7.0 (mêmes 49
  requêtes, même décode, mêmes reprises), #441 (appels d'outils en syntaxe
  native, 0.8.1) compris, qui n'avait jamais été passé sur le 27B.
- Prefill 1 à 2 % plus bas partout (560 contre 570 à 6,5k, 497 contre 502 à
  52k), décode de la prose plus bas sur une passe (41,8 t/s) : une série,
  dans la dispersion habituelle du banc, à revoir à la prochaine mesure du
  27B plutôt qu'à conclure.
- Mémoire inchangée (77 Gio) : la baisse de 4 Gio ne concerne que
  Flash-Next, comme #445.
- Trois débuts de conversation recalculés (r5 `no_checkpoint`, r7 et r15
  `prefix_changed`), comme en 0.7.0 : pour le 27B c'est le régime habituel
  d'une série, pas un effet de montée. Trois points de reprise disque
  écrits (`write_ms` 275 à 323 ms), aucun refus de staging, une éviction
  LRU.

v0.9.0 (`2e35aaf`, image `gufo-runtime:0.9.0`, digest `c8a37c14ffbc`),
publiée le 07/10/2026 à 11:50 UTC. Contenu depuis v0.8.1 : #445, points de
reprise du prompt de Flash-Next pris dans la passe finale de prefill, K/V
laissés dans la session vivante au lieu d'être copiés ; #463, moins de
travail de prefill à long contexte (lignes de sortie inutilisées de la
dernière couche sautées, +1,8 % annoncés à 128k) ; #466, points de
branchement appris gardés sous pression RAM ; 88d2139, pages CMA libres
retirées de la RAM disponible pour le budget automatique ; #449, messages
`system` et `developer` acceptés en cours de conversation, remontés dans le
tour système de tête pour Qwen (la requête qui en introduit un est
recalculée en entier) ; #467, `--max-pending-per-client` au défaut de
`--max-pending` ; #458, `--trace <fichier>` en opt-in (corps des requêtes,
prompt rendu, texte généré et réponse, en JSON Lines).

Ticket suivi qui a bougé : #228, commentaire de jtsylve du 06/10/2026 (la
baisse en ROCm 10 vient de clang 23 et non des bibliothèques, PR #459 ;
clang 23 change le texte glouton de Flash-Next). Aucune question ne nous
est posée.

Relecture des tickets suivis le 07/10/2026 au soir : **#259, le nôtre, est
fermé** à 14:58 UTC par #473 (mergée, hors 0.9.0), qui retire le plafond
fixe de 1 Gio du staging automatique du cache disque ; le défaut devient le
plus petit du huitième de la RAM disponible et du budget disque. La PR dit
Flash-Next à 262144 de contexte non concerné et y garde le conseil des
8 Gio explicites : contournement gardé, à revoir sur la release suivante.
#259 sort du tableau « À surveiller ». #239 (dernier commentaire du 05/10,
déjà noté), #200 et #299 (PR toujours en brouillon, en attente du
mainteneur) n'ont pas bougé.

Confrontation des paramètres à la documentation amont :

- **07/10/2026, v0.9.0** (diff v0.8.1...v0.9.0 de la documentation, `--help`
  0.8.1 et 0.9.0 comparés sur bigchuck : deux lignes d'écart) : `--trace`
  ajoutée, non posée (le fichier garde les conversations entières, à
  n'activer que pour diagnostiquer une sortie cassée) ;
  `--max-pending-per-client` passe du défaut 4 à la valeur de
  `--max-pending` (16), non posée, donc 16 requêtes en file au lieu de 4
  derrière llama-swap ; budget RAM automatique redéfini (`MemAvailable`
  moins `CmaFree`), sans effet ici. `--help` de `serve tts`, `serve asr`
  et `serve image` identiques entre les deux images.
  Tableau des paramètres relu ligne à ligne contre ce `--help`, les guides
  des deux Qwen et `docs/KV-CACHE.md` en v0.9.0, et contre le démarrage de
  gufo en usage réel (Flash-Next, 2 sessions) : tout tient, rien à changer.
  Échantillonnage journalisé au démarrage : 0,7 / top-k 20 / top-p 0,8 /
  presence 1,5, `thinking=off` (le profil attendu) ; `--sessions 2` reste
  la valeur des guides ; défauts du cache disque (8 Gio) et du staging (au
  plus 1 Gio) inchangés, donc nos 16 Gio et 8 Gio gardent leur raison, le
  staging restant au-dessus d'un point de reprise de 200k tokens (5,70 Go
  d'après gufo) ; aucun refus de staging ; `queue_budget` à 3 files pour le
  LLM, comme le suppose le `ttl: 60` des voix. Budget RAM automatique du
  cache en usage réel : 14,0 Go (`max_bytes` 23,8 Go), soit deux points de
  reprise profonds, quand l'exemple de `docs/KV-CACHE.md` cité dans le yaml
  n'en donne que 7,76 Go sur la machine de gufo : `--cache-ram-bytes`
  reste non posée. Cache disque plein (65 fichiers, 17,0 Go pour 16 Gio de
  rétention), éviction LRU en régime normal. Contournements non revus.

## Release v0.8.1 (06/10/2026), retenue le jour même

Choix de l'utilisateur du 06/10/2026 (« on update ») : image épinglée en
`gufo-runtime:0.8.1` (`458c36b`), yaml inchangé, puis `remesure.sh flashnext`
(Flash-Next seul, choix de l'utilisateur, pas de `SANS_CACHE=1` ; **27B non
remesuré depuis la 0.7.0**, alors que #441 touche aussi ses appels d'outils).
Pas de régression, 16/16 aux deux passes. Depuis cette montée la version ne
s'écrit plus qu'à un endroit, `runtime-gufo/IMAGE` (`65fb0f2`, au lieu de
trois). Vérifié après la remesure : `gufo version 0.8.1 (543300e)` dans le
conteneur d'usage (Flash-Next préchargé), une requête avec `stop` en direct
sur `:8009` (« 1 à 4 », `finish_reason` stop) ; proxy, voix, transcription et
image non revérifiés.

Deux séries le 06/10/2026 (8 min chacune, journaux dans
`resultats/agentic/2026-10-06-0.8.1/` et `…-0.8.1-passe2/`, colonne v0.8.1 du
second tableau = la première), contre la 0.8.0 de la veille :

| Flash-Next, 1 session | 0.8.0 | 0.8.1, passe 1 | 0.8.1, passe 2 |
|---|---|---|---|
| banc HTTP, justesse | OK | sanity, aiguilles, tour 2 à 100 % : OK | OK |
| prefill court, 1,4 à 1,6k (t/s) | 1 035, puis 1 231 à 1 337 | 1 243 à 1 329 | 1 241 à 1 332 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 402 à 1 415 / 1 432,0 / 1 442,5 | 1 400 à 1 404 / 1 406,2 / 1 421,9 | 1 401 à 1 402 / 1 399,3 / 1 422,9 |
| décode code (t/s) | 66,3 à 68,5 | 67,4 à 69,5 | 66,9 à 67,5 |
| chargement, mémoire | 86,4 s, 111 Gio | 83,5 s, 111 Gio | 80,0 s, 111 Gio |
| agentique, cache disque | 16/16, 49 requêtes, repris 98,7 %, prefill 7 s, décode 51,0 t/s, acceptance 84,6 %, 27,9 s par passe | 16/16, 49 requêtes, repris 91,2 %, prefill 11 s, décode 52,4 t/s, acceptance 85,7 %, 27,1 s par passe | 16/16, 79 requêtes, repris 98,4 %, prefill 19 s, décode 48,4 t/s, acceptance 76,6 %, 30,6 s par passe |
| reprises disque / RAM / ratés | 3 / 46 / 0 | 0 / 45 / 4 | 4 / 75 / 0 |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 257 ms | 252 ms | 270 ms |

Lecture :

- **Pas de régression de débit** : prefill, décode et acceptance de la passe 1
  au niveau de la 0.8.0. Le prefill à 52k est 2 % plus bas aux deux passes
  (1 406 et 1 399 contre 1 432), une seule requête par série : à revoir à la
  prochaine montée, pas concluant.
- **Reprise à 91,2 % à la passe 1 : les points de reprise disque de la 0.8.0
  ne servent plus, effet de première série.** Les quatre premiers débuts de
  conversation (r5, r7, r11, r15, environ 1 550 tokens chacun) sont
  recalculés en entier (`no_checkpoint` 1, `prefix_changed` 3, aucune reprise
  disque), puis la RAM reprend le préfixe. La passe 2, qui part d'un cache
  disque écrit par la 0.8.1, revient à 98,4 % avec 4 reprises disque et aucun
  raté, comme la 0.8.0 sur son cache du matin. Cause probable, non vérifiée
  dans le code : #441 retire la consigne JSON injectée dans le prompt des
  outils, donc le préfixe tokenisé change (84 594 tokens de prompt contre
  84 603 sur les mêmes 49 requêtes). À prévoir à chaque version qui touche le
  rendu du prompt : une première série à cache disque froid.
- **Une boucle de vérification sur `creation` à la passe 2** (88,7 s au lieu
  de 15 s, 30 requêtes de plus, PASS quand même). Le modèle écrit une valeur
  attendue fausse dans `test.js` (médiane de [4, 1, 7, 2] = 4, puis 4,5),
  la corrige en 3, obtient « Tous les tests passent » dès le 9e tour, puis
  enchaîne une vingtaine de `node -e` qui revérifient (2 + 4) / 2 avant de
  conclure seul. C'est la forme déjà décrite dans « Ticket #388 » (valeur
  attendue fausse, puis sondages), vue dès la 0.2.0 : pas imputable à la
  0.8.1 sur une occurrence en deux séries, mais #441 ne la supprime pas non
  plus. C'est elle qui tire l'acceptance (76,6 %) et le décode agentique
  (48,4 t/s) de la passe 2, faits de petits appels répétés ; transcript dans
  `2026-10-06-0.8.1-passe2/avec-cache/gufo-flashnext.sessions/`.
- **Aucun refus de staging**, écritures du cache disque : une première à
  1 958 ms juste après le chargement, les suivantes à 105 à 110 ms (même
  forme que « Prefill court en baisse au banc »).
- Non observé dans ces séries, donc non vérifié ici : le cas que #441
  corrige (appel d'outil émis sans fermer `</think>`, fin de tour vide de
  #266), nos sections tournant en `--think off`.

v0.8.1 (`543300e`, image `gufo-runtime:0.8.1`, digest `56f0a052e784`),
publiée le 06/10/2026 à 12:04 UTC. Contenu depuis v0.8.0, trois correctifs :
#441, appels d'outils gardés dans la syntaxe native du modèle (XML pour
Qwen, DSML pour DeepSeek) quel que soit le schéma, sans enveloppe JSON ni
consigne ajoutée au prompt, et en-tête de fonction natif accepté comme fin
du raisonnement quand le modèle omet `</think>` ; #446, lignes vides
retirées en tête de réponse après le raisonnement ; #447, plus de plafond
fixe au nombre d'images d'un historique Qwen, limité par le contexte.
Non incluse : la PR #445 (points de reprise de Flash-Next sans copie de
l'état complet, +9,5 % de prefill à 32k et +25,5 % à 128k annoncés), encore
ouverte.

Confrontation des paramètres à la documentation amont :

- **06/10/2026, v0.8.1** (diff 0.8.0...0.8.1 de la documentation, `--help`
  0.8.0 et 0.8.1 comparés sur bigchuck : identiques) : aucune option ajoutée
  ni retirée, aucun défaut changé ; `docs/SERVER.md` ne change que sur les
  outils (syntaxe native, frontière du raisonnement) et les images.
  Contournements non revus.

## Release v0.8.0 (05/10/2026), retenue le jour même

Choix de l'utilisateur du 05/10/2026 (« nouvelle version dispo, update ») :
`GUFO_IMAGE` épinglée en `gufo-runtime:0.8.0` aux trois endroits (`a28725a`),
yaml inchangé, puis `remesure.sh flashnext` (périmètre du matin : Flash-Next
seul, pas de `SANS_CACHE=1`, **27B non remesuré depuis la 0.7.0**). Pas de
régression, 16/16. Vérifié après la remesure : `gufo version 0.8.0 (e03bb91)`
dans le conteneur d'usage (Flash-Next préchargé), une requête avec `stop` en
direct sur `:8009` ; proxy, voix, transcription et image non revérifiés.

Remesure du 05/10/2026 (8 min, journaux dans
`resultats/agentic/2026-10-05-0.8.0/`, colonne v0.8.0 du second tableau),
contre la passe 0.7.1 du matin :

| Flash-Next, 1 session | 0.7.1 (matin) | 0.8.0 |
|---|---|---|
| banc HTTP, justesse | OK | sanity, aiguilles, tour 2 à 100 % : OK |
| prefill court, 1,4 à 1,6k (t/s) | 416 à 989 (`fstrim` en cours) | 1 035, puis 1 231 à 1 337 |
| prefill à 6,5k / 52k / 32k (t/s) | 1 424 / 1 439,9 / 1 458,1 | 1 402 à 1 415 / 1 432,0 / 1 442,5 |
| décode code (t/s) | 65,5 à 67,8 | 66,3 à 68,5 |
| chargement, mémoire | 83,3 s, 111 Gio | 86,4 s, 111 Gio |
| agentique, cache disque | 16/16, 53 requêtes, repris 93,8 %, prefill 10 s, décode 50,7 t/s, acceptance 84,8 %, 31,8 s par passe | 16/16, 49 requêtes, repris 98,7 %, prefill 7 s, décode 51,0 t/s, acceptance 84,6 %, 27,9 s par passe |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 257 ms | 257 ms |

Lecture :

- **Pas de régression**, comme attendu d'une version sans changement de
  moteur : prefill, décode et acceptance au niveau de la 0.7.1.
- **Reprise à 98,7 % et aucun raté : effet du cache disque, pas de la
  version.** La série part des points de reprise écrits le matin par la même
  boucle (3 reprises disque, 0 raté, 0 point écrit, appel froid en 0,7 s
  contre 1,7 s ; la requête de justesse du banc reprend elle aussi 28 tokens
  du disque). Les 27,9 s par passe contre 31,8 s ne sont donc pas un gain de
  la 0.8.0 ; `creation` n'a pas écrit de valeur attendue fausse dans cette
  série (15,1 / 13,9 / 15,5 s), ce qui pèse aussi.
- **Écritures lentes juste après le chargement, de nouveau** : les deux
  premiers points de reprise du banc en 2 612 et 1 214 ms, les suivants en
  108 à 275 ms (puis 1 122 et 633 ms sur les fichiers de 1,5 et 1 Go) ;
  première requête courte à 1 035 t/s, les autres à 1 231 à 1 337. Pas de
  `fstrim` cette fois : même forme que les rafales relevées plus bas
  (« Prefill court en baisse au banc »), cause toujours non établie.

v0.8.0 (`e03bb91`, image `gufo-runtime:0.8.0`, digest `479f736cc6ec`),
publiée le 05/10/2026 à 12:19 UTC. Contenu depuis v0.7.1, un seul commit :
#434, compatibilité de `/v1/responses` avec les clients OpenAI (Codex CLI) :
outils hébergés (`web_search`, `mcp`…) acceptés et ignorés, `namespace`
aplatis en fonctions, champs sans effet tolérés (`include`,
`reasoning.summary`, `prompt_cache_key`…), éléments `reasoning` rejoués à
contenu nul acceptés.

Confrontation des paramètres à la documentation amont :

- **05/10/2026, v0.8.0** (diff 0.7.1...0.8.0 de la documentation, `--help`
  0.7.1 et 0.8.0 comparés sur bigchuck : identiques) : aucune option ajoutée
  ni retirée, aucun défaut changé ; `docs/SERVER.md` ne change que sur la
  route Responses. Contournements non revus.

## Release v0.7.1 (05/10/2026), retenue le jour même

Choix de l'utilisateur du 05/10/2026 : d'abord une passe de mesure sur
Flash-Next seul, image non épinglée (`GUFO_IMAGE` par l'environnement,
`essais/passe-flashnext-0.7.1.sh`, qui appelle `remesure.sh flashnext`), puis
montée : `GUFO_IMAGE` épinglée en `gufo-runtime:0.7.1` dans `lib/gufo.sh`,
`runtime-gufo/download.sh` et `runtime-gufo/Dockerfile.routeur` (`c1ebaa2`),
yaml inchangé. Pas de régression sur Flash-Next, 16/16 ; **27B non
remesuré** ; pas de série `SANS_CACHE=1`. Vérifié après la montée :
`gufo version 0.7.1 (96a4647)` dans le conteneur d'usage (Flash-Next
préchargé), une requête avec `stop` en direct sur `:8009` ; proxy, voix,
transcription et image non revérifiés.

Passe du 05/10/2026 (10 min, journaux dans
`resultats/agentic/2026-10-05-0.7.1/`, colonne v0.7.1 du second tableau de
« Mesures d'une version à l'autre »), contre la remesure de la 0.7.0 de la
veille, une série de chaque côté :

| Flash-Next, 1 session | 0.7.0 (04/10) | 0.7.1 (05/10) |
|---|---|---|
| banc HTTP, justesse | sanity, aiguilles, tour 2 à 100 % : OK | OK |
| prefill à 6,5k (t/s) | 1 354 à 1 374 | 1 424 |
| prefill à 52k (t/s) | 1 364,6 | 1 439,9 |
| prefill à 32k, tour 1 du cache (t/s) | 1 370,2 | 1 458,1 |
| prefill court, 1,4 à 1,6k (t/s) | 1 236 à 1 317 | 416 à 989 (écriture disque lente, voir plus bas) |
| décode code (t/s) | 60,4 à 63,4 | 65,5 à 67,8 |
| chargement, mémoire | 80,2 s, 111 Gio | 83,3 s, 111 Gio |
| agentique, cache disque | 16/16, repris 93,1 %, prefill 12 s, décode 48,1 t/s, acceptance 85,7 %, 35,7 s par passe | 16/16, repris 93,8 %, prefill 10 s, décode 50,7 t/s, acceptance 84,8 %, 31,8 s par passe |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 259 ms | 257 ms |

Lecture :

- **Pas de régression** : 53 requêtes agentiques des deux côtés (disque 1,
  RAM 49, ratés 3 : 1 `no_checkpoint`, 2 `prefix_changed`), aucun refus de
  staging, 3 points de reprise disque écrits et 66 sautés (`min_step`).
- **Prefill long à +4 à +6 %** : #421 annonce +1,4 à +3,2 %. Décode
  agentique à 50,7 t/s, niveau de la 0.2.0 (50,4) ; #415 annonce +3,6 % de
  décode sur notre profil d'échantillonnage. Une série : indication, pas
  écart établi, de même que les 31,8 s contre 35,7 s par passe.
- **Fausse valeur attendue de #388 revue sans boucle** : en `creation`,
  4 au lieu de 3 aux passes 2 et 3 (20,4 et 21,3 s contre 16,3 s), corrigée
  juste les deux fois.
- **#400** (cadrage des appels d'outils), à vérifier depuis la 0.7.0 : rien
  d'anormal dans les 16 scénarios, pas de vérification dédiée.

### Prefill court en baisse au banc : le disque, pas la version

Au banc HTTP de la passe, le prefill des prompts de 1,4 à 1,6k tokens tombait
de 1 305 à 1 317 t/s (0.7.0, la veille) à 834 à 989 t/s, 416 et 511 à la
première passe, soit 0,4 s de plus avant le premier token (1,61 s contre
1,21 s), sans effet à 6,5k ni sur les petites requêtes agentiques.

Lecture du code amont (sous-agent, `git diff v0.7.0 v0.7.1` et PR #421 et
#415) : aucun mécanisme propre aux prompts courts dans l'intervalle.

- #421 : ses noyaux s'appliquent autant à un lot de 1 375 tokens qu'aux lots
  pleins de 2 048 (taille de lot du moteur, `kPrefillChunkTokens` ; le
  `--prefill-chunk` 512 ne borne le prefill qu'en présence d'un décodeur
  concurrent) ; aucun seuil sous 2 048. Validée en amont sur pp4096 et sur
  des prompts de 6,5k à 102k seulement.
- #415 : échantillonnage, hors du chrono du prefill (`prompt_ms` ne compte
  que `Prefill`). #407 : inactif sur une requête à un seul message, cas du
  banc. #392, #394 et les parseurs : hors du chemin de prefill.
- Dans le chrono du prefill, et identiques dans les deux versions : la copie
  synchrone du point de reprise au préfixe stable (coût à peu près constant,
  visible sur un lot unique, noyé sur un prompt long) et l'attente de la
  lecture `O_DIRECT` de la table n-gram, qui partage le NVMe avec l'écriture
  du point de reprise. La PR #421 écarte elle-même des points de mesure pour
  « a single sample stalled on n-gram disk I/O ».

Sonde du 05/10/2026 (`essais/prefill-court.sh` et `prefill-court.py`, bras
croisés, 1 session, 5 requêtes de 1 375 tokens puis 3 de 1 587 par bras,
journaux gufo dans `resultats/prefill-court-2026-10-05/`), cache disque plein
(16 Gio sur 16) :

| Bras | prefill 1 375 tokens (t/s) | prefill 1 587 tokens (t/s) | écriture d'un point de reprise (ms) |
|---|---|---|---|
| A1, 0.7.0, cache disque | 380, puis 1 296 à 1 339 | 1 290 à 1 376 | 2 304, puis 105 à 128 |
| B1, 0.7.1, cache disque | 1 265 à 1 363 | 1 296 à 1 380 | 103 à 150 |
| A2, 0.7.0, cache disque | 1 260 à 1 351 | 1 285 à 1 370 | 91 à 159 |
| B2, 0.7.1, cache disque | 409 à 532 | 437, 997, 1 159 | 2 270 à 3 200 |
| C, 0.7.1, sans `--cache-disk` | 1 265 à 1 359 | 1 270 à 1 373 | aucune |
| D, 0.7.0, sans `--cache-disk` | 1 048 à 1 244 | 1 122 à 1 269 | aucune |

- **La version n'y est pour rien** : à disque rapide, 0.7.1 et 0.7.0 sont à
  égalité (B1 contre A1 et A2, 1 357 contre 1 339 t/s en médiane sur 1 375
  tokens), et la 0.7.0 ralentit aussi (première requête de A1 : 380 t/s).
- **Le ralentissement suit l'écriture disque** : chaque requête lente
  coïncide avec un point de reprise de 330 Mo écrit en 2,3 à 3,2 s au lieu
  de 0,1 s ; sans `--cache-disk`, aucun ralentissement (C). Le banc de la
  passe montrait la même chose (2 273 puis 1 122, 321 et 221 ms).
- **Le NVMe seul n'est pas lent** (YMTC PC41Q 2 To, btrfs `compress=zstd:1`,
  `discard=async`, 41 % plein, 34 à 41 °C) : `essais/ecriture-disque.py`
  reproduit l'écriture de gufo (fichier temporaire de 330 Mo, `fsync`,
  `rename`, `fsync` du répertoire), 35 fois de suite sans gufo : 75 à 99 ms,
  trois fois 157 à 363 ms, jamais plus, y compris après la suppression d'un
  fichier de 6 Go.
- **L'épisode du banc de la passe est le `fstrim` hebdomadaire** :
  `fstrim.service` a tourné de 10:23:32 à 10:25:07 (1,1 Tio rendus, timer
  rattrapé après le démarrage de bigchuck à 10:10), les requêtes lentes vont
  de 10:23:43 à 10:25:08 et le prefill à 6,5k de 10:25:13 est rapide.
- **Les deux épisodes de la sonde restent sans cause** (bras B2 entier,
  11:40:39 à 11:41:01, et première écriture de A1 à 11:35:55) : rien dans le
  journal système à ces instants. Sur les 5 095 écritures de plus de 100 Mo
  des journaux gufo archivés (24/09 au 05/10), 30 passent sous 150 Mo/s
  (médiane des autres : 1 328 Mo/s), toutes à 51 à 84 Mo/s, sur des
  fichiers de 120 à 175 Mo, en rafales de 15 à 30 s dans la minute qui suit
  un chargement de modèle : 26/09 à 11:11, 01/10 à 14:17, 04/10 à 13:26,
  05/10. Débit constant qui ne ressemble pas à un disque saturé ; piste non
  vérifiée : un coût côté gufo ou noyau juste après le chargement. À prendre
  sur le fait (pression CPU, mémoire et E/S, threads de gufo, à la seconde,
  pendant le banc HTTP).
- **Non expliqué non plus** : l'écart de D (0.7.0 sans cache disque, -9 % sur
  C, un seul bras).
- **Chargement** : 78 à 86 s avec `--cache-disk`, 23 à 26 s sans (bras C et
  D). L'écart est la phase `artifact_identity`, absente sans cache disque :
  47 s pour le GGUF de 104 Go puis 10 s pour la tête MTP (bras B1), payées à
  chaque chargement, donc à chaque bascule de modèle par llama-swap. Constat
  de journal, non creusé (ni le code, ni un chargement à froid sans cache
  disque).
- **Portée** : prompts neufs de 1 à 2k tokens seulement (un seul lot, juste
  après l'écriture du point de reprise de la requête précédente). En boucle
  agentique, 3 points de reprise disque écrits par série et premier token
  des petites requêtes inchangé. Réglages gardés ; ne pas lire une baisse du
  prefill court du banc HTTP sans regarder les `write_ms` du journal.

v0.7.1 (`96a4647`, image `gufo-runtime:0.7.1`, digest `d0c2bc755474`),
publiée le 05/10/2026 à 08:05 UTC, image à 08:22 UTC. Contenu depuis v0.7.0 :
prefill de Flash-Next (#421 : projections, attention, indexeur),
échantillonnage qui saute les blocs de vocabulaire sans effet (#415), point de
reprise stable gardé avant un contexte utilisateur de fin remplacé (#407),
écritures du cache disque préservées au démarrage (#392, verrou sur le
répertoire), capacité de sortie reprise aux flux abandonnés (#394), cadrage
des appels d'outils hors du contenu assistant (#400), balises de raisonnement
littérales gardées sans raisonnement (#391), DeepSeek (#397, #420), champs de
raisonnement de Claude Code sur `/v1/messages` (#405, #428).

Confrontation des paramètres à la documentation amont :

- **05/10/2026, v0.7.1** (diff 0.7.0...0.7.1 de la documentation, `--help`
  0.7.0 et 0.7.1 comparés sur bigchuck : identiques) : aucune option
  ajoutée ni retirée, aucun défaut changé. `docs/SERVER.md` ne change que
  sur la route Messages (`thinking.type` `adaptive`, `output_config.effort`),
  les appels d'outils de DeepSeek et un conseil : garder le même
  `reasoning_effort` d'un tour à l'autre quand le raisonnement est actif
  (l'effort est écrit dans le prompt, le changer force un prefill complet),
  sans objet en `--think off`. Contournements non revus (staging 8 Gio :
  #259 toujours ouvert).

## Release v0.7.0 (04/10/2026), retenue le jour même

Choix de l'utilisateur du 04/10/2026 : passage de la 0.5.0 à la 0.7.0 sans
passer par la 0.6.0, `GUFO_IMAGE` épinglée en `gufo-runtime:0.7.0` dans
`lib/gufo.sh`, `runtime-gufo/download.sh` et
`runtime-gufo/Dockerfile.routeur`, yaml inchangé (`--think off`, 2 sessions,
cache disque 16 Gio, staging 8 Gio). Remesurée le jour même sur bigchuck
(justesse puis banc complet, 27B et Flash-Next, `SANS_CACHE=1`) : pas de
régression, 16/16 partout, réglages gardés. Vérifié après la remesure :
`gufo version 0.7.0 (aedc129)` dans le conteneur d'usage (Flash-Next
préchargé), une requête avec `stop` en direct sur `:8009` ; proxy, voix,
transcription et image non revérifiés.

Remesure du 04/10/2026 (`runtime-gufo/bench/remesure.sh 27b flashnext`,
`SANS_CACHE=1`, 21 min, journaux dans `resultats/agentic/2026-10-04-0.7.0/`,
colonnes v0.7.0 du second tableau de « Mesures d'une version à l'autre ») :

| Série, 1 session | 27B | Flash-Next |
|---|---|---|
| banc HTTP | justesse et aiguilles OK, prefill court 520 à 544 t/s, à 6,5k 570, à 52k 501,7 ; décode prose 45,1 à 50,3, code 64,6 à 66,5 t/s ; tour 2 repris à 100 % ; chargement 27,4 s ; 77 Gio | justesse et aiguilles OK, prefill court 1 236 à 1 315 t/s, à 6,5k 1 354 à 1 374, à 52k 1 364,6 ; décode code 60,4 à 63,4 t/s ; tour 2 repris à 100 % ; chargement 80,2 s ; 111 Gio |
| agentique, cache disque | 16/16, repris 93,6 %, prefill 17 s, décode 42,5 t/s, acceptance 71,8 %, somme des médianes par passe 37,1 s | 16/16, repris 93,1 %, prefill 12 s, décode 48,1 t/s, acceptance 85,7 %, 35,7 s par passe |
| agentique, sans cache disque | 16/16, repris 91,8 % (90,1 % en 0.5.0), prefill 21 s (25 s), décode 40,7 t/s, 42,1 s par passe | 16/16, repris 91,7 % (89,9 %), prefill 10 s (12 s), décode 48,9 t/s, 27,9 s par passe |

Lecture :

- **Pas de régression** : prefill, décode et acceptance au niveau de la
  0.5.0 sur les deux modèles ; mémoire inchangée (77 et 111 Gio, comme le
  02/10) ; aucun refus de staging, aucun `byte_capacity`, aucun
  `device_lost`.
- **#386 vérifié, gain partiel chez nous** : sans cache disque, la reprise
  passe de 90 à 91,8 % (27B) et de 89,9 à 91,7 % (Flash-Next), un
  `shared_prefix_learned` par série (1 508 tokens appris sur un prompt de
  1 589 pour le 27B). Le disque rapporte encore 1,4 à 1,8 point de reprise et
  4 s de prefill sur le 27B (17 contre 21 s), un raté `prefix_changed` de
  moins ; sur Flash-Next l'écart de prefill est dans le bruit (12 contre
  10 s, pour 4 295 contre 3 631 tokens générés). `--cache-disk` et le
  staging 8 Gio gardés, d'autant que ce banc ne mesure ni un redémarrage ni
  une bascule de modèle par llama-swap, où seul le disque survit.
- **Décode agentique de Flash-Next** : 48,1 t/s avec cache disque et 48,9
  sans, contre 44,7 à 46,4 en 0.5.0 et 50,4 en 0.2.0 ; l'écart à la 0.2.0
  se réduit, point clos faute de régression nette.
- **Fausse correction de #388 revue sans boucle** : en `creation`, Flash-Next
  a écrit une valeur attendue fausse (4 au lieu de 3) puis l'a corrigée aux
  passes 2 et 3 avec cache disque (22,2 et 22,7 s contre 17,5 s), d'où les
  35,7 s par passe contre 27,9 s sans cache disque : écart de génération,
  pas de cache.
- **Budget du cache RAM** (`snapshot_cache_configured`) : 27B 32 Gio
  automatiques, 80,8 Gio au plus en explicite ; Flash-Next en 1 session
  16,6 Gio et 29,3 Gio au plus ; Flash-Next d'usage réel en 2 sessions
  13,2 Gio et 22,3 Gio au plus. `--cache-ram-bytes` non posée : aucun refus
  `byte_capacity` dans ce banc, à revoir sur des sessions réelles longues.
- La colonne `avant/` du bilan de `remesure.sh` porte les essais de #388 du
  03/10 (2 sessions), pas la remesure de la 0.5.0 : comparaison faite contre
  les chiffres du 02/10 de ce journal.

v0.7.0 (`aedc129`, image `gufo-runtime:0.7.0`, digest `b280a3781e05`),
publiée le 04/10/2026 à 11:09 UTC ; v0.6.0 (`cb46d63`, digest
`31b86b99ac2d`) le 03/10/2026 à 10:26 UTC. Contenu depuis v0.5.0 :

- 0.6.0 : préfixes en cours de prefill partagés entre requêtes concurrentes
  (#382 : une requête froide attend le point de reprise d'une requête qui
  partage au moins 512 tokens de plus avec elle ; rien n'attend en
  `--sessions 1`), sortie avec `device_lost` quand le contexte GPU est perdu
  (#390), message d'erreur d'un flux en échec (#385), chaînes JSON gardées à
  la reprise d'un appel d'outil (#396), blocs `thinking` de la route Messages
  (#380) ;
- 0.7.0 : préfixe partagé appris dans le cache RAM (#386, ferme #267 :
  appris à la deuxième conversation, repris à la troisième, sans
  `--cache-disk`), `--cache-ram-bytes` explicite au-delà du budget
  automatique, jusqu'à la RAM disponible moins 4 Gio (#384), `/slots` et
  métriques au format llama.cpp (#389 : tokens repris du cache, secondes de
  prefill et de décode), métriques des tours de vérification spéculative
  (#403), perte du GPU détectée au repos et en-têtes de flux différés (#406),
  sortie d'outil lue au format de la requête admise (#393), tours d'outils
  rejoués repris du cache avec arguments typés ou en union (#404).

Hors de la 0.7.0, mergés le 04/10/2026 après la release : #400 (cadrage des
appels d'outils hors du contenu assistant) et #415 (échantillonnage).

Confrontation des paramètres à la documentation amont :

- **04/10/2026, v0.7.0** (diff 0.5.0...0.7.0 de la documentation, `--help`
  0.5.0 et 0.7.0 comparés sur bigchuck : seule la description de
  `--cache-ram-bytes` change) : aucune option ajoutée ni retirée, aucun
  défaut changé. Trois points touchent nos réglages, aucun appliqué :
  - `--cache-disk` n'est plus le seul chemin de reprise d'un préfixe commun
    (`docs/KV-CACHE.md`, « Learned divergence points » : « Without disk,
    this needs no configuration »). Gardé : le cache RAM appartient au
    processus, donc perdu à chaque redémarrage et à chaque bascule de modèle
    par llama-swap (déduction, non mesuré), et `docs/KV-CACHE.md` conseille
    encore `--cache-disk` avec un staging supérieur à la taille des points de
    reprise pour Flash-Next à 262144 de contexte en 2 sessions (14,8 Go
    libres après chargement, budget RAM automatique 7,76 Go pour des points
    de reprise de 5,70 Go à 200k tokens : une seule conversation profonde
    retenue). Tranché par la boucle `SANS_CACHE=1` : gardé (lecture plus
    haut) ;
  - staging 8 Gio gardé : le défaut reste le plus petit de 1 Gio, un huitième
    de la RAM disponible et le budget disque (#259 toujours ouvert) ;
  - `--cache-ram-bytes` non posée : la ligne `snapshot_cache_configured` du
    démarrage publie désormais `automatic_bytes` et `max_bytes`, relevés
    plus haut.
- Non vérifié à la remesure (aucune perte du GPU) : `/health` répond 503 `device_lost` après une
  perte du contexte GPU et gufo sort en statut 75 (`checkEndpoint: /health`
  de llama-swap ; comportement de llama-swap sur cette sortie non vérifié) ;
  les en-têtes d'un flux attendent l'admission de la requête, 5 s au plus.

## Ticket #267 : fermé par #386 (03/10/2026)

Fermé le 03/10/2026 à 10:35 UTC par la fusion de #386 (« Closes #267 »),
livrée dans la 0.7.0. Chiffres de la PR (Flash-Next UD-Q4_K_XL en
`--sessions 4`, prompt système partagé de 5,4k tokens, troisième et quatrième
conversations) : 5 413 tokens repris au lieu de 4 096, premier token de
1,30 s à 0,41 s sur des tâches courtes, 15,0 s contre 15,5 à 15,8 s sur des
tâches de 18k tokens ; 27B en `--sessions 2` de 3,8 s à 0,60 s. Rien de
mesuré chez nous. Un commentaire de relecture du 03/10 (jabata) signale un
chemin d'éviction sous pression mémoire qui retire encore le préfixe
partagé ; suite non lue.

## Ticket #259 : point d'étape du mainteneur (03/10/2026)

Trois des quatre points sont corrigés : #369 est déjà dans la 0.5.0 que nous
servons, #386 n'est que sur `main` ; reste le staging par défaut. Aucune
question ne nous est posée.

fedeizzo, le 03/10/2026 à 15:04 UTC, sur `main` (1b4e6825) :

- points 2 et 3 (reprise du préfixe partagé sans `--cache-disk`,
  apprentissage dès la deuxième conversation et reprise à la troisième)
  corrigés par #386. Ses chiffres : Flash-Next avec 5,4k tokens de prompt
  système partagé, 5 413 tokens repris au lieu de 4 096, premier token de
  1,3 s à 0,4 s ; 27B de 3,8 s à 0,6 s ;
- point 4 (éviction en `--sessions 1`) corrigé par #369 (128 points de
  reprise indépendants de `--sessions`) ;
- refus de staging désormais journalisé ;
- reste le défaut de `--cache-disk-staging-bytes`, toujours le plus petit de
  1 Gio, un huitième de la RAM disponible et le budget disque : un point de
  reprise du 27B à 24k tokens fait environ 1,85 Go, donc refusé par défaut.
  Correction prévue en retirant le plafond fixe de 1 Gio (environ 9 Go sur
  le 27B), ticket fermable quand ce sera fait.

#386 n'est pas dans la 0.5.0 : à vérifier à la prochaine release, c'est un
candidat au retrait du contournement « staging 8 Gio » et de `--cache-disk`.
Début de l'historique : « Tickets #259 et #267 » plus bas.

## Ticket #388 : boucle d'appels d'outils de Flash-Next (02 et 03/10/2026)

Ticket fermé le 03/10/2026 à 15:14 UTC par francescobozzo (collaborateur),
état « completed », avec ce mot : « Ok, I'm closing the issue. @c4software
thanks a lot for your deep dive ». Conclusions et tableau des séries avec
boucle dans `docs/GUFO.md` (« Ticket #388 ») : pas une régression, le texte
avant l'edit décide, presence 0,0 n'est pas un correctif établi, deux leviers
côté client, rien de changé au réglage d'usage. Avant sa fermeture, la ligne
du tableau « À surveiller » donnait pour sujet : boucle de répétition de
Flash-Next en boucle d'outils (vue en v0.4.0 et v0.5.0, puis en v0.2.0 aussi
le 03/10/2026 : pas une régression), suite de #368.

Flash-Next en `--think off` (profil Qwen sans raisonnement de gufo,
presence 1,5), dans le scénario `creation` de la boucle pi, écrit parfois un
test dont la valeur attendue est fausse, le « corrige » vers une autre valeur
fausse, puis recopie sans fin le même appel d'outil.

Ce qui a été dit ou publié en amont, puis corrigé :

| Dit ou publié | Remplacé par | Quand |
|---|---|---|
| boucle « jamais vue en 0.2.0 », donc régression de la 0.4.0 (#368, réponse au tiers dans #388) | la 0.2.0 boucle aussi ; le « jamais vue » venait de n'avoir que 2 séries | témoin du 03/10/2026, annoncé dans #388 |
| choix du 02/10 : 0.5.0 non retenue | passage en 0.5.0, la boucle n'étant plus un motif | 03/10/2026 |
| piste des pénalités aveugles au prompt depuis #332 | affaiblie par le `--help` de la 0.2.0 (la pénalité ne voyait déjà pas le prompt) | 02/10 au soir |
| piste « presence 0,0 comme correctif » de l'analyse | affaiblie par le rejeu (la seconde valeur fausse arrive aussi à 0,0) | 03/10/2026 |
| 2 sur 9 contre 0 sur 20 : « moins de 1 % » | p = 0,09 (le calcul publié prenait 2 sur 9 pour un taux exact) | commentaire final du 03/10/2026 |
| premier décompte : 28 sessions et 6 erreurs à 1,5, 100 et 19 à 0,0 | 38 et 8, 100 et 24 (périmètre corrigé, étape 4) | commentaire final du 03/10/2026 |

### Échanges dans le ticket

- **02/10/2026** : commentaire sur #368 avec les chiffres de la 0.5.0 ; à la
  demande du mainteneur, #388 ouvert (le nôtre), #368 fermé (ralentissement
  corrigé par #373). Le soir, boucle capturée en debug : journal `-v` et
  session pi, chemins de l'hôte masqués, dans un gist secret, lien en
  commentaire avec le mécanisme et la piste non vérifiée des pénalités
  (#332).
- Un tiers suggère `--think xhigh` (recommandé par Qwen pour le code) :
  écarté, le sujet étant alors la régression à réglage égal (`--think off`
  identique en 0.2.0, sans boucle), réponse publiée dans ce sens. Le tiers
  donne ses réglages (raisonnement xhigh, presence 0, 1 session), d'où
  l'essai de l'étape 2.
- **03/10/2026** : décompte de l'essai en `--presence-penalty 0.0` publié
  (0 boucle sur 20 séries contre 2 sur 9 en 1,5), avec journaux `-v`,
  sorties et sessions pi des 20 séries dans un gist secret (chemins de l'hôte masqués). Témoin
  0.2.0 : boucle en série 5 sur 5, pré-commentaire publié (le sujet devient
  le profil Qwen sans raisonnement, plus la version). Un collaborateur
  (francescobozzo) envisage de désactiver la pénalité sans raisonnement si
  d'autres preuves arrivent.
- **03/10/2026, commentaire final** : ticket renommé (« tool-call loop with
  the no-think profile (presence penalty 1.5), all versions ») ; décompte du
  témoin, chiffres corrigés, rejeu de la première correction (la pénalité à
  0 n'empêche pas la seconde valeur fausse), second gist secret (session en
  boucle de la 0.2.0, archive des 5 séries, requête et 300 réponses du
  rejeu) ; fermeture laissée au choix des mainteneurs.
- **03/10/2026** : résultats de la consigne côté pi publiés aussi, sans autre
  demande côté gufo. Le raisonnement faible n'est pas publié dans #388.
- **03/10/2026 à 15:14 UTC** : fermeture par francescobozzo, les mesures du
  raisonnement faible (étape 7) n'ayant pas été publiées avant.

### 1. Boucle capturée en debug (nuit du 02/10/2026)

Tout en debug (`-v`, sessions pi gardées), Flash-Next en 0.5.0, 2 sessions,
5 passes par série : deux rejeux sans boucle, puis une nuit de 10 séries au
plus arrêtée à la première boucle
(`resultats/agentic/2026-10-02-0.5.0/nuit/`), capturée en série 04, passe 4
de `creation` : 2 578 s, ~230 requêtes en plus, sortie seule (comme les
43 min de 0.4.0). `-v` ne l'empêche donc pas. Mécanisme lu dans la session
pi :

1. `test.js` attend `median([4, 1, 7, 2]) === 4` (la bonne valeur est 3),
   échec `3 !== 4`. Erreur banale, vue dans environ une session `creation` sur
   cinq en 0.2.0, 0.4.0 et 0.5.0, d'ordinaire corrigée en un appel.
2. Ici, « correction » vers 5,5, fausse aussi ; le modèle soupçonne alors
   l'environnement (`md5sum`, `cat -A`, `require.resolve`, `env`, `1+2`).
3. À partir de l'appel 80, scripts `/tmp/t1.js`, `/tmp/t2.js`... puis, vers
   `t31`, recopie de l'appel précédent avec deux compteurs incrémentés (`t31`
   à `t204`, `seq 1 5` à `seq 1 1650`), sortie identique à chaque fois, aucune
   ligne de texte en 473 entrées.
4. Après `t204`, l'assertion est réécrite (comparée à la moyenne des deux
   éléments du milieu), le test passe.

Piste non vérifiée, donnée comme telle dans #388 : une recopie de ce genre
malgré presence 1,5 (`repeat_last_n=64` au journal) ferait penser à des
pénalités qui ne voient plus les appels déjà présents dans le prompt depuis
#332 (0.4.0). Affaiblie le soir même : le `--help` de la 0.2.0 décrit déjà
`--presence-penalty` comme « Generated-token presence penalty », la pénalité
ne voyait donc pas le prompt avant #332 non plus.

### 2. Essai en presence 0,0 (03/10/2026)

Même banc que la nuit du 02/10 (Flash-Next 0.5.0, `--think off`, 2 sessions,
5 passes, `-v`, sessions pi gardées), seule la macro `qwen` du yaml passée à
`--think off --presence-penalty 0.0` le temps du banc (`presence_penalty=0`
vérifié au journal, yaml restauré). Deux salves de 10 séries
(`resultats/agentic/2026-10-03-0.5.0-presence0/` et `-presence0-b/`) : 26/26
partout, 85 à 95 requêtes par série, aucune boucle.

Premier décompte des sessions pi `creation` gardées en 0.5.0, où le test
écrit par le modèle échoue sur une valeur attendue fausse (le plus souvent
`3 !== 4`), **tel que publié dans #388 ; périmètre et chiffres corrigés à
l'étape 4** :

| réglage | sessions | valeur attendue fausse | rattrapées | boucle |
|---|---|---|---|---|
| presence 1,5 (nuit du 02/10, deux rejeux debug) | 28 | 6 | 5 (5 à 7 appels d'outils) | 1 (234 appels) |
| presence 0,0 | 100 | 19 | 19 (5 à 8 appels d'outils) | 0 |

L'erreur de départ est aussi fréquente sans la pénalité (une session sur cinq
dans les deux cas) : c'est le rattrapage qui change. En 0,0 chaque session
fautive ne montre qu'une valeur d'assertion ratée ; en 1,5, 2 sur 6 en
montrent deux (`3 !== 4` puis `3 !== 5.5` pour la boucle, `3 !== 4` et
`1.5 !== 5.5` pour une session rattrapée en 7 appels). Limites : la boucle de
la 0.5.0 sans debug n'a pas de session gardée (hors tableau) ; l'essai ne dit
pas si la pénalité à 0 corrige la cause ou la masque, ni rien du cache ; et
la 0.2.0 n'avait que 2 séries en presence 1,5, ce qui ne suffisait pas à
établir qu'elle ne boucle pas (à 2 sur 9, deux séries propres arrivent par
hasard six fois sur dix).

### 3. Témoin 0.2.0 (03/10/2026)

Même banc sur l'image 0.2.0, yaml inchangé (`presence_penalty=1.5` au
journal), 20 séries au plus, arrêt à la première boucle
(`resultats/agentic/2026-10-03-0.2.0-temoin/`). Séries 01 et 02 à 83
requêtes, 03 à 134, 04 à 106, puis boucle en série 05 : 2 140 requêtes, pas
de sortie seule, coupée par le garde-temps d'une heure. **La 0.2.0 boucle
donc aussi : ce n'est pas une régression de la 0.4.0.**

### 4. Analyse des sessions et décompte corrigé (03/10/2026)

Analyse par un sous-agent, en lecture seule des journaux et sessions ; le
périmètre, la recopie identique et la copie de sessions ont été revérifiés à
la main, le reste est repris de son rapport.

- **Même phénomène en 0.2.0 et en 0.5.0** : `3 !== 4`, edit sans texte vers
  5,5, `3 !== 5.5`, enquête sur l'environnement (le modèle doute de node, pas
  de 5,5), puis recopie. Formes différentes : en 0.2.0, 2 059 appels dont
  2 003 fois la même commande octet pour octet
  (`node -e "console.log((2+4)/2)" | od -An -tx1; echo 4 | od -An -tx1`),
  aucun texte, deux compactions de pi sans effet ; en 0.5.0, 234 appels avec
  compteurs incrémentés et sortie seule. Dans les deux cas le test était
  passé au vert AVANT la boucle (appel 14 en 0.2.0, puis 5,5 remis à
  l'appel 38 ; appel 45 en 0.5.0) : le symptôme est une vérification
  compulsive après succès.
- **Séries 03 et 04 du témoin** : des débuts de boucle rattrapés (sessions
  `creation` de 31, 24, 17 et 10 appels, dont six fois de suite la même
  commande avant qu'un texte ne casse la série).
- **Périmètre corrigé** : les sessions de `2026-10-02-0.5.0/sessions2/` et
  `avant/` sont des copies de celles du debug 0.2.0 du 01/10 (à ne pas
  compter en 0.5.0, la boucle de `sessions2` n'a donc pas de session pi) ;
  `avec-cache` et `sans-cache` manquaient au premier décompte ; les
  assertions flottantes (`+ actual - expected`) n'étaient pas comptées.

| sessions `creation` | sessions | avec échec de test | 1re correction fausse | appels jusqu'au vert après échec | boucle |
|---|---|---|---|---|---|
| 0.2.0, presence 1,5 | 30 | 9 | 5 | 5 à 31 | 1 |
| 0.4.0, presence 1,5 | 5 | 1 | 0 | 6 | 0 (+1 sans session) |
| 0.5.0, presence 1,5 | 38 | 8 | 1 | 5 à 46 | 1 (+1 sans session) |
| 0.5.0, presence 0,0 | 100 | 24 | 0 | 5 à 7 | 0 |

Effectifs 38 / 8 et 100 / 24 recomptés à part ; témoin 0.2.0 seul : 25
sessions, 8 avec échec.

- **Ce qui est solide** (Fisher exact unilatéral) : l'erreur de départ est
  aussi fréquente à 0,0 qu'à 1,5 (24 sur 100 contre 17 sur 68, p = 0,51) ;
  la première correction est fausse 6 fois sur 17 à 1,5, toutes versions,
  contre 0 sur 24 à 0,0 (p = 0,003), et toutes les boucles passent par là.
  Critère choisi après lecture des données, à annoncer comme tel.
- **Ce qui ne l'est pas** : la 0.5.0 seule (2 séries sur 9 contre 0 sur 20,
  p = 0,09 ; le « moins de 1 % » publié prenait 2 sur 9 pour un taux exact) ;
  4 séries sur 17 contre 0 sur 20 toutes versions, p = 0,04 ; aucune
  différence 0.2.0 / 0.5.0 à pénalité égale dans un sens ni dans l'autre.
- **Levier de la pénalité** : la valeur choisie dans l'edit sans texte (à
  1,5, 4 corrects sur 9 ; à 0,0, 13 sur 13 ; avec un texte de raisonnement
  avant l'edit, 7 sur 8 et 11 sur 11). Elle n'agit pas sur la recopie entre
  tours (2 003 recopies malgré 1,5 : l'appel précédent est dans le prompt).
  À 0,0 la phase d'enquête ne s'ouvre jamais : on ne sait donc pas si 0,0
  corrige ou masque la recopie une fois cette phase ouverte.
- **Coût de presence 0,0 en 0.5.0, séries sans boucle** (20 séries contre 7) :
  rien de mesurable. `creation` 15,6 contre 16,5 s, `bugfix` 6,8 contre
  7,1 s, décode 50,3 contre 49,9 t/s (recalculé), acceptance MTP 81,8 contre 81,5 %,
  100 % de PASS et de `finish=stop` des deux côtés.
- **Explications concurrentes** : 2 sessions ni nécessaire ni suffisant (la
  boucle 0.4.0 est en 1 session), `-v` n'empêche pas, cache sans anomalie
  visible et identique sur les 100 sessions sans boucle (non exclu
  formellement), MTP non séparable.

### 5. Rejeu de la première correction (03/10/2026, gufo 0.2.0)

Mesure recommandée par l'analyse (`resultats/388-rejeu-2026-10-03/` :
`rejeu-correction.py`, `requete.json`, `reponses.jsonl`) : la requête qui
suit le premier `3 !== 4` de la session en boucle du témoin, avec l'enveloppe
exacte de pi (système, outils, paramètres, capturés par un relais local ; pi
n'envoie aucun paramètre d'échantillonnage), rejouée 100 fois par bras sur
gufo d'usage en 0.2.0, sans flux, bras alternés :

| bras | texte puis edit vers 3 | edit sans texte vers 5,5 | edit sans texte gardant 4 |
|---|---|---|---|
| `presence_penalty` absent (profil de gufo, 1,5) | 81 | 19 | 0 |
| `presence_penalty` 1,5 | 73 | 27 | 0 |
| `presence_penalty` 0,0 | 83 | 10 | 7 |

- **Ce qui décide, c'est le texte avant l'edit** : avec une phrase de
  raisonnement (« trié [1, 2, 4, 7], (2+4)/2 = 3 »), 237 edits justes sur
  237 ; sans texte, 63 faux sur 63, quelle que soit la pénalité.
- **La pénalité ne change pas nettement la part d'edits sans texte** : 17 sur
  100 à 0,0 contre 46 sur 200 à 1,5 (Fisher, p = 0,15). Elle change la valeur
  fausse : toujours 5,5 à 1,5 ; 5,5 ou le même 4 recommenté à 0,0, ce qui
  colle à une pénalité portant sur les tokens déjà générés dans la réponse
  (le `4` vient d'être écrit dans `oldText`) et confirme que la surcharge par
  requête est appliquée.
- **Conséquence** : la seconde valeur fausse arrive aussi à 0,0, ce que les
  20 séries propres ne montraient pas (0 sur 24, mais sur d'autres contextes ;
  celui-ci est choisi parce qu'il a bouclé, ses taux sont sans doute plus
  hauts que la moyenne). La piste « pénalité » de l'analyse ci-dessus en sort
  affaiblie : presence 0,0 n'est pas un correctif établi, et le levier réel
  est d'écrire avant d'agir, ce qui rejoint la remarque du tiers sur le
  raisonnement. Non mesuré : le même rejeu sur llama.cpp.

### 6. Consigne côté client (03/10/2026, gufo 0.5.0, presence 1,5)

Une phrase ajoutée au prompt système de pi (`prompts/pi-consigne-edit.txt`,
« Avant chaque appel d'outil qui modifie un fichier, écris une phrase courte
qui dit ce que tu vas changer et pourquoi. », passée par `PI_CONSIGNE`, pi la
place dans un bloc `<addendum>`). Elle coûte environ +50 % de temps par passe
sur ce banc (plus de texte, et plus de tests ratés au premier jet), contre
x2,3 pour `--think xhigh`. Non décidé : rien n'est posé dans la configuration
d'usage de pi, d'omp ni du proxy ; résultats publiés dans #388 le 03/10/2026.

- **Rejeu** de la même requête (`bench/rejeu.py`, 100 fois par bras,
  `resultats/388-rejeu-2026-10-03/consigne-0.5.0.jsonl`) :

  | bras | correction juste (3) | fausse (5,5) sans texte | fausse (5,5) avec texte |
  |---|---|---|---|
  | sans consigne | 84 | 13 | 3 |
  | avec consigne | 100 | 0 | 0 |

  Avec la consigne, une phrase avant chaque edit (100 sur 100) et plus aucune
  fausse correction. Sans, 16 % d'erreurs, du même ordre qu'en 0.2.0 ; trois
  réponses écrivent une phrase et se trompent quand même (« trié :
  [1,4,7,9...] -> (4+7)/2 ») : le texte n'est pas une garantie.
- **Banc** : 10 séries (2 sessions, 5 passes, `-v`, sessions gardées,
  `resultats/agentic/2026-10-03-0.5.0-consigne/`), 26/26 partout, 95 à 102
  requêtes, aucune boucle (0 sur 10 contre 4 sur 17 sans consigne toutes
  versions : Fisher p = 0,14, pas concluant seul). 19 sessions `creation`
  sur 50 avec un test raté (6 sur 33 sans consigne), toutes rattrapées en 5 à
  8 appels d'outils.
  Médianes dans le tableau de l'étape 7.

### 7. Raisonnement faible (03/10/2026, gufo 0.5.0)

Idée de l'utilisateur. gufo l'accepte par requête : `reasoning_effort: "low"`
(ou `minimal`) active le raisonnement pour cette requête seule et bascule sur
le profil Qwen avec raisonnement
(`thinking=on temperature=1 presence_penalty=0` quand il est posé au
serveur). **Règle de l'utilisateur : le niveau de raisonnement se règle côté
client (pi, omp), au lancement ou par requête, jamais en modifiant la
configuration du serveur**, qui reste en `--think off`.

- **Rejeu** (`resultats/388-rejeu-2026-10-03/think-0.5.0.jsonl`, 100 fois
  par bras, champ de requête seul) :

  | bras | correction juste (3) | fausse (5,5) | tokens générés (médiane) | raisonnement (médiane) |
  |---|---|---|---|---|
  | sans raisonnement | 62 | 38 | 153 | 0 |
  | `reasoning_effort: minimal` | 100 | 0 | 188 | 109 caractères |
  | `reasoning_effort: low` | 100 | 0 | 192 | 122 caractères |

  Le bras sans raisonnement donne 38 erreurs ici contre 16 au rejeu de la
  consigne (même version, même requête) : écart inexpliqué, le taux « sans
  rien » n'est pas stable d'un rejeu à l'autre (19, 27, 16, 38 sur 100 au fil
  de la journée) ; seule la comparaison entre bras alternés d'un même rejeu
  vaut.
- **Banc, deux voies** : 6 séries avec la macro `qwen` passée à `--think on
  --reasoning-effort low` le temps du banc (`resultats/agentic/2026-10-03-0.5.0-think-low/`,
  arrêtées à 6 sur 10 à la demande de l'utilisateur : voie à ne plus
  employer), puis 1 série par le client, `PI_THINKING=low` du banc (pi
  `--thinking low`, modèle déclaré `reasoning: true` dans le `models.json`
  généré, requêtes capturées avec `reasoning_effort: "low"`, journal du
  serveur resté en `thinking=off presence_penalty=1.5`,
  `resultats/agentic/2026-10-03-0.5.0-pi-thinking-low/`). 26/26 partout,
  86 à 91 requêtes, aucune boucle en 7 séries. Un seul test raté au premier
  jet sur 35 sessions `creation` (rattrapé en 6 appels), contre environ une
  sur quatre sans raisonnement.

  | médianes, 0.5.0 | sans raisonnement ni consigne (7 séries sans boucle) | consigne pi (10 séries) | low au serveur (6 séries) | low par pi (1 série) |
  |---|---|---|---|---|
  | `simple` (s) | 0,3 | 0,3 | 1,0 | 0,9 |
  | `outils` (s) | 2,6 | 4,35 | 5,65 | 6,3 |
  | `edit` (s) | 3,5 | 4,5 | 8,9 | 9,3 |
  | `creation` (s) | 16,5 | 26,95 | 16,1 | 14,9 |
  | `bugfix` (s) | 7,1 | 9,1 | 17,45 | 16,4 |
  | somme des cinq (s) | 30,0 | 45,2 | 49,1 | 47,8 |
  | tokens générés par série | ~5 400 | ~9 600 | ~10 300 | ~10 900 |
  | tokens générés par requête | 29 | 44 | 84 | 86,5 |
  | décode (t/s) | 49,9 | 46,8 | 44,5 | 44,5 |
  | acceptance MTP | 81,5 % | 84,0 % | 79,5 % | 79,6 % |

Les deux voies donnent le même résultat. Le raisonnement faible coûte
environ +60 % de temps par passe (x2,3 pour `xhigh`), réparti autrement que
la consigne : `creation` n'est pas plus lent (moins de tests ratés), les
petites tâches (`edit`, `bugfix`) le sont 2,5 fois. Choix de l'utilisateur :
on s'arrête là pour le 03/10, le niveau low suffit ; rien n'est posé dans
la configuration d'usage, non publié dans #388.

## Release v0.5.0 (02/10/2026), retenue le 03/10/2026

Le ralentissement de #368 est corrigé, la boucle de répétition de Flash-Next
est toujours là. Choix du 02/10/2026 : 0.5.0 non retenue, `GUFO_IMAGE` reste
en 0.2.0. Le motif « boucle » de ce choix est tombé le 03/10/2026 (la 0.2.0
boucle aussi, témoin de la section « Ticket #388 »), d'où le **passage en
0.5.0 le 03/10/2026** (choix de l'utilisateur, version seule) : `GUFO_IMAGE`
épinglée en `gufo-runtime:0.5.0` dans `lib/gufo.sh`,
`runtime-gufo/download.sh` et `runtime-gufo/Dockerfile.routeur`, yaml
inchangé (`--think off`, profil Qwen de gufo, cache disque et staging).
Mesures de la 0.5.0 : celles du 02/10. Vérifié sur bigchuck après bascule :
`gufo version 0.5.0 (23cacbb)` dans le conteneur d'usage,
`presence_penalty=1.5` au journal, une requête avec `stop` ; voix,
transcription et image non revérifiées ce jour-là.

v0.5.0 (`23cacbb`, image `gufo-runtime:0.5.0`, digest `371a731c5286`),
publiée le 02/10/2026 à 11:08 UTC. Contenu depuis v0.4.0 : schémas d'outils
natifs et appels historiques préservés (#373, le correctif de #368 selon le
mainteneur), marqueurs d'outils cités pendant le raisonnement laissés au
raisonnement (#361), cache qui continue d'avancer quand la conversation
grandit (#358), préfixes gardés après une édition de l'historique (#362),
conversations en cache indépendantes des sessions d'exécution (#369),
points de reprise qui avancent à peine sautés (#348, `reason=min_step`),
`/v1/models` qui publie `input_modalities` (#367), WebP accepté (#352),
bruit des éditions Qwen-Image lié aux pixels de référence (#377 : une
édition à graine fixe diffère des versions précédentes). Recommandations de
réglage : confrontation du 02/10, à la fin de cette entrée.

Banc d'abord (choix de l'utilisateur) : 0.5.0 passée par l'environnement
(`GUFO_IMAGE`) aux bancs seulement, rien d'épinglé, gufo d'usage réel resté
en 0.2.0. 27B et Flash-Next, DeepSeek non remesuré. Quatre séries
agentiques : 1 session avec cache disque (colonne v0.5.0 du second tableau),
1 session sans cache disque (`SANS_CACHE=1`, cache RAM seul), 2 sessions avec
cache disque, puis rejeu debug de Flash-Next en 2 sessions
(`DEBUG=1 PI_SESSIONS=1`). Journaux dans
`resultats/agentic/2026-10-02-0.5.0/` (`avec-cache/`, `sans-cache/`,
`sessions2/`, `rejeu-debug-s2/`). Même pi (0.87.0) que les mesures de 0.2.0
et 0.4.0.

Séries complémentaires en v0.5.0 :

| Série | 27B | Flash-Next |
|---|---|---|
| 1 session, sans cache disque | 16/16, repris 90,1 %, prefill 25 s (19 s avec disque), décode 41,2 t/s | 16/16, repris 89,9 %, prefill 12 s (11 s), décode 48,2 t/s |
| 2 sessions, cache disque | 16/16, repris 98,2 %, décode 43,2 t/s | **boucle**, coupée par le garde-temps d'une heure (2 081 requêtes) |
| 2 sessions, rejeu debug | non joué | 16/16, repris 96,3 %, décode 46,4 t/s, acceptance 82,3 % |

Lecture :

- **Ralentissement de #368 corrigé** : en boucle d'outils, décode et
  acceptance du 27B reviennent au niveau de la 0.2.0 ; temps par passe au
  bruit près.
- **Boucle de répétition de Flash-Next toujours là** : une série sur quatre,
  au même endroit qu'en 0.4.0 (`creation`, passe 2), en 2 sessions cette
  fois (1 session en 0.4.0, donc rien ne la lie au nombre de sessions).
  Requêtes identiques : 63 tokens générés (`finish=stop`), 33 recalculés,
  prompt +96 tokens par tour, de ~4k à 104k tokens, acceptance ~93 %. Pas de
  sortie seule en une heure (43 min en 0.4.0). La série n'était pas en debug
  et le rejeu debug ne l'a pas reproduite : l'appel répété reste inconnu,
  d'où la règle « validation toujours en debug » de la checklist.
- **Cache surtout en RAM** : #348 saute presque tous les points de reprise
  disque, la RAM reprend ce que le disque couvrait (reprise inchangée, 93 %).
  Sans disque, 90 % : le disque rapporte encore quelques secondes de prefill
  dans ce banc, qui ne mesure pas la reprise d'un préfixe commun entre
  conversations distinctes (#259) ; contournement gardé.
- **2 sessions** : reprise du 27B 98,2 % contre 93,2 % en 1 session (requêtes
  annexes de pi plus évincées), réglage d'usage confirmé.
- Décode agentique de Flash-Next à 44,7 t/s contre 50,4 en 0.2.0 (sans perte
  d'acceptance) en 1 session, mais 46,4 t/s au rejeu : à reconfirmer à la
  prochaine version, pas tranché.
  Reste ouvert après le passage en 0.5.0 (44,7 à 46,4 contre 50,4 t/s en
  0.2.0).

Commentaire publié sur #368 le 02/10/2026 avec ces chiffres ; à la demande du
mainteneur, la boucle est suivie dans un ticket à part,
[#388](https://github.com/gufo-org/gufo/issues/388), ouvert le jour même.

Confrontation des paramètres à la documentation amont :

- **02/10/2026, v0.5.0** (diff 0.4.0...0.5.0 de la documentation, `--help`
  0.2.0 et 0.5.0 comparés sur bigchuck) : une option ajoutée,
  `--cache-ram-bytes` (0 = automatique, au plus 32 Gio et la moitié de la RAM
  libre après chargement ; le budget RAM des instantanés existait déjà, il
  devient réglable ; non posée), aucun défaut changé. `docs/SERVER.md`
  précise que `--sessions` borne le pool d'exécution, plus le nombre de
  conversations retenues (128 points de reprise, indépendants de
  `--sessions`, #369), ce qui contredit la lecture de `docs/KV-CACHE.md` en
  0.4.0 (« le cache garde environ `--sessions` conversations ») ; nos 2
  sessions restent mesurées utiles (section « Release v0.5.0 »). Version non
  retenue le 02/10 (boucle de #368), retenue le 03/10/2026 sans changement de
  réglage.

## Release v0.4.0 (01/10/2026), non retenue

Montée faite (`7c98484`), remesurée le jour même sur le 27B et Flash-Next
(`runtime-gufo/bench/remesure.sh`, journaux dans
`resultats/agentic/2026-10-01-0.4.0/`, `avant/` = v0.2.0 du 29/09), puis
**annulée** (`b758eb7`, choix de l'utilisateur) : gufo d'usage réel revenu en
`gufo-runtime:0.2.0`. Motif : régression sur les requêtes avec outils et
boucle de 43 min sur Flash-Next. Ticket
[#368](https://github.com/gufo-org/gufo/issues/368) publié le jour même avec
ces chiffres et les fichiers (modèles et quants).

v0.4.0 (`6aa87fc`, image `gufo-runtime:0.4.0`, digest `e1bc3ee3bfe8`), publiée
le 01/10/2026 à 11:39 UTC, image 22 min plus tard. Contenu depuis v0.3.0 :
métriques en direct (#351), éviction du cache journalisée (#353),
`--log-level` (#319), `return_progress` de llama-server (#344), appels
d'outils natifs gardés en décodage contraint, `tool_choice: required` forcé au
décodage et non plus vérifié après (#324), SSE maintenu pendant la génération
(#334), relecture MTP de Flash-Next stable à travers le cache (#330 : les
anciens points de reprise disque Flash-Next sont refusés puis reconstruits une
fois), pénalités du glouton sur GPU et plages d'échantillonnage corrigées sur
Flash-Next (#332 : +5 % de décode glouton court annoncé, sans effet attendu
chez nous, qui échantillonnons), `docs/KV-CACHE.md` (#360).

Lecture (colonnes v0.2.0 et v0.4.0 du second tableau) :

- Le banc HTTP est inchangé au bruit près, la régression ne touche que les
  requêtes avec outils, sur les deux modèles (20 à 40 % de temps en plus,
  acceptance en baisse).
- Passe 2 de `creation` sur Flash-Next : environ 1 600 requêtes presque
  identiques (14 à 15 tokens générés, prompt +241 tokens par tour), contexte
  monté à ~114k, compacté par pi, puis reparti, 43 min avant de finir en
  PASS ; la transcription pi n'est pas conservée par le banc, l'appel répété
  n'est pas connu.
- Au démarrage de Flash-Next, pendant ~45 s, chaque écriture de point de
  reprise prenait 2,1 à 2,7 s (0,1 à 0,2 s ensuite) et le prefill court
  tombait à 430-770 t/s (au lieu de ~1 300), pendant que les points de
  reprise v0.2.0 du cache disque étaient écartés.

Rejeu du même jour à la demande du mainteneur (fedeizzo) : gufo en `-v`
(`DEBUG=1`) et sessions pi gardées (`PI_SESSIONS=1`) dans
`runtime-gufo/bench/agentic.sh`, 5 passes, 0.4.0 puis 0.2.0, pi épinglé en
0.87.0 dans `bench-agentic/Dockerfile` (une reconstruction avait installé la
0.99.2) ; journaux dans `resultats/agentic/2026-10-01-debug-<version>/`.
26/26 partout, boucle de 43 min non reproduite, ralentissement reproduit :

| Rejeu debug | 27B v0.2.0 | 27B v0.4.0 | Flash-Next v0.2.0 | Flash-Next v0.4.0 |
|---|---|---|---|---|
| décode agentique (t/s) | 45,5 | 30,7 | 49,8 | 42,6 |
| acceptance du spéculatif (médiane) | 71,0 % | 49,3 % | 84,6 % | 70,2 % |
| `creation`, 5 passes (s) | 17,1 à 23,6 | 23,5 à 28,6 | 13,9 à 20,9 | 15,4 à 27,0 |
| `bugfix`, 5 passes (s) | 8,6 à 11,7 | 11,4 à 14,9 | 6,1 à 7,7 | 9,2 à 9,9 |

En 0.2.0, `-v` n'ajoute aucune ligne ; en 0.4.0, le debug montre l'admission
et les décisions du cache, rien sur le décodage contraint. Journaux des deux
séries et sessions pi (chemins de l'hôte masqués) publiés dans un gist secret,
lien en commentaire de #368 le 01/10/2026.

Confrontation des paramètres à la documentation amont :

- **01/10/2026, v0.4.0** (diff 0.2.0...0.4.0 et des deux `--help`) : une
  seule option ajoutée, `--log-level` (`-v` en devient le raccourci `debug`,
  `--log-progress` refusé en `warn`/`error`), aucun défaut changé ; la
  nouvelle `docs/KV-CACHE.md` confirme le staging (1 Gio sous un seul point
  de reprise du 27B à 24k tokens) et chiffre `--sessions` : le cache garde
  environ `--sessions` conversations, une de plus fait tomber la reprise
  d'environ 95 % à 0 %. Version non retenue (#368).

## Release v0.3.0 (30/09/2026)

Non montée. v0.3.0 (`fd1710b`, image `gufo-runtime:0.3.0`, aussi `latest`),
publiée le 30/09/2026. Contenu depuis v0.2.0 : une bannière de démarrage sur
les commandes interactives de la CLI (#323) et un lien vers les forks dans le
README (#327). Ni noyau, ni cache, ni serveur : image laissée épinglée sur
`gufo-runtime:0.2.0` (choix de l'utilisateur, 30/09/2026), pas de remesure.

## Tickets #259 et #267 : cache entre conversations (24/09 au 30/09/2026)

Suite du 03/10/2026 en tête de ce journal. Avant ce point d'étape, la ligne
#259 du tableau « À surveiller » portait : ouvert (le nôtre), résumé en tête
et dernier commentaire sur `--sessions` ; contournement : `--cache-disk` +
staging relevé.

Le préfixe commun de deux conversations différentes ne se reprend que par le
cache disque, et le staging par défaut refuse nos points de reprise ; d'où
`--cache-disk` et un staging de 8 Gio.

- **24/09/2026**, [#259](https://github.com/gufo-org/gufo/issues/259)
  ouvert : cache non réutilisé entre conversations au même préfixe. Corrigé
  par nos soins le même soir en deux commentaires : c'était en grande partie
  une configuration (`--cache-disk` absent, staging trop petit pour le 27B),
  chiffres agentiques à l'appui. Restent trois points pour gufo : limite de
  staging qui coupe en silence, préfixes partagés réservés au disque, période
  d'apprentissage. La reprise « un tour en retard » vue avec Claude Code
  vient du proxy (omp reprend depuis la RAM) : commentaire corrigé.
- **25/09**, réponse du mainteneur : journal quand une sauvegarde dépasse le
  staging, défaut de 512 Mio revu (idéalement déduit du modèle) et
  documentation de `--cache-disk` en une seule modification (points 1 à 3) ;
  `--sessions 2` documenté pour les clients agentiques ; préfixes partagés en
  RAM et apprentissage déplacés dans
  [#267](https://github.com/gufo-org/gufo/issues/267) ; identité du cache
  disque (nombre de sessions ?) à examiner. Notre réponse : prêts à rejouer
  la même boucle agentique sur les deux correctifs.
- **26/09**, point 1 corrigé par la PR #279 (d9a84f1 : staging automatique au
  plus petit de 1 Gio, 1/8 de la RAM disponible et de la rétention disque,
  rétention par défaut 8 Gio, instantanés refusés journalisés) ; point 2 :
  1 Gio, seuil fixe reconnu imparfait. Chez nous, au redémarrage sur cette
  image, 11 points de reprise Flash-Next réels de 1,39 à 1,50 Go refusés au
  défaut : staging gardé à 8 Gio, remesure agentique inchangée. Commentaire
  du 26/09 avec les refus et la remesure, suggestion d'un staging automatique
  déduit du modèle chargé.
- **26/09 au soir**, un utilisateur affirme que sur l'image
  `20260926T093925` la reprise d'un préfixe partagé marche **sans**
  `--cache-disk` (6,3 s ramenées à 0,1 s), mais en rejouant trois fois la
  même requête, pas une nouvelle conversation après une autre. Vérifié chez
  nous le 28/09 (section « Release v0.1.1 ») : faux pour une nouvelle
  conversation, 14 débuts recalculés sans disque. Commentaire publié le 28/09
  avec la remesure v0.1.1 (cache repris 92,9 / 92,6 %).
- **30/09**, le mainteneur confirme les quatre points sur f783fed (27B,
  `--sessions 4`) : au défaut, staging de 1 Gio contre des points de reprise
  de 1,85 Go à 24,5k tokens, **tous** refusés, cache disque inerte ; staging
  8 Gio : 24,9k tokens repris en 1,8 s contre ~50 s à froid ; préfixe commun
  repris seulement à partir de la 5e conversation ; `--sessions 1` : une
  requête annexe évince la conversation (0,23 s à 5,3 s) ; le manque est le
  niveau RAM (suite dans #331) ; aucun correctif annoncé.

## Release v0.2.0 (29/09/2026)

Retenue : image épinglée sur `gufo-runtime:0.2.0`. Rien ne bouge au-delà du
bruit sur le 27B et Flash-Next ; nos valeurs d'échantillonnage deviennent le
défaut de gufo ; DeepSeek, qui raisonne désormais par défaut, est remis en
`--think off` après mesure.

v0.2.0 (`992113b`), publiée le 29/09/2026. Contenu depuis v0.1.1 :

- **#282, échantillonnage officiel par défaut** (au lieu du glouton) :
  Qwen3.8 27B et Flash-Next avec raisonnement temp 1,0 / top-p 0,95 /
  top-k 20 / presence 0, sans raisonnement 0,7 / 0,8 / 20 / 1,5 ; DeepSeek
  profil agentic 0731, 1,0 / 0,95 / top-k 0. Priorité requête > option du
  serveur > profil, champ par champ ; une option du serveur non posée suit
  le profil du mode de raisonnement effectif. **DeepSeek raisonne désormais
  par défaut**, effort `high` (`xhigh` ramené à `high`) ; Qwen reste en
  raisonnement `xhigh` par défaut. `gufo bench` reste glouton.
- **#317, plafond des files matérielles** (ferme notre #272) : `serve llm`
  2 (3 files), `serve tts` et `serve asr` 1 (2 files), image et vidéo au
  défaut du runtime (jusqu'à 5) ; recensement des files déjà prises par tous
  les processus (`/sys/class/kfd`), plafond seulement abaissé, jamais
  relevé ; un `GPU_MAX_HW_QUEUES` de l'opérateur est respecté ; événements
  `queue_budget` et `queue_budget_exceeded` dans le journal.
- **#314** : noms d'outils à point ou espace de noms (`github.create_issue`)
  de nouveau acceptés (refusés en 0.1.0 et 0.1.1 par une règle venue avec
  #283).

`gufo serve llm --help` des deux images comparé sur bigchuck : seuls les
défauts de `--temperature`, `--top-k`, `--top-p`, `--presence-penalty` et
`--think` changent (« model/thinking preset »), aucune option ajoutée ou
retirée ; `serve tts --help` identique. Défauts du cache disque et du staging
inchangés. En amont, `inference_backend_gpu_test` (prefill Qwen concurrent)
échoue sur la branche principale, déjà avant la release selon le mainteneur.

Choix du 29/09/2026 (questions posées, réponses de l'utilisateur) :

- **Image épinglée** sur `gufo-runtime:0.2.0`.
- **Macro `qwen` réduite à `--think off`** : nos valeurs explicites étaient
  exactement le profil sans raisonnement de gufo. Même comportement par
  défaut ; une requête qui active le raisonnement reçoit désormais le profil
  avec raisonnement (1,0 / 0,95) au lieu de nos 0,7 figés.
- **Macro `deepseek` retirée** : profil de gufo (top-k 0 au lieu de 40) et
  raisonnement par défaut, comme la section du service ; raisonnement coupé
  le même jour après la remesure (plus bas).
- **`GPU_MAX_HW_QUEUES=1` retiré** de la voix et de la transcription
  (gufo pose la même valeur) ; **`ttl: 60` gardé** : Qwen-Image (jusqu'à
  5 files) + voix + transcription ferait encore 9 files.
- **Remesure** : 27B et Flash-Next (`remesure.sh 27b flashnext`) ; nos bancs
  fixent température et raisonnement dans chaque requête (`mesure.py`), le
  changement de défauts ne les touche pas.

Lecture (colonne 0.2.0 contre 0.1.1). Journaux bruts dans
`GUFO_DATA/resultats/agentic/2026-09-29-0.2.0/` (`avant/` y garde la boucle
sans cache disque du 28/09, pas la boucle avec cache, comparée ici à la
section v0.1.1) :

- Rien ne bouge au-delà du bruit, ce qu'attend une release qui ne touche ni
  les noyaux ni le cache. `mesure.py` fixe la température de chaque requête
  (0 ou 0,7, comme avant) ; `bench-agentic/` n'en fixe aucune pour pi, qui
  reçoit donc, sauf valeur propre à pi, le profil sans raisonnement de gufo,
  identique à notre ancienne macro.
- Les passes agentiques restent dominées par le scénario `stats.js` (27B :
  17,7 à 28,1 s selon la passe, l'agent y corrige parfois son propre test) :
  écart de médiane de 1 s, dans la variation d'une passe à l'autre.
- Aucun point de reprise refusé, le staging de 8 Gio tient toujours.

**DeepSeek**, remesuré le même jour à la demande de l'utilisateur
(`remesure.sh deepseek`), pour le raisonnement désormais actif par défaut.
Référence : la mesure du 24/09 (gufo d9a84f1 ou antérieur, sans raisonnement,
sans cache disque ; aucune mesure DeepSeek avec cache disque avant celle-ci).
Le banc HTTP coupe le raisonnement dans chaque requête (`mesure.py`) : il ne
mesure que le moteur ; la boucle pi, elle, raisonne (défaut de gufo) :

| gufo DeepSeek V4 Flash (IQ2XXS antirez, DSpark) | 0.2.0 (29/09) | 24/09 |
|---|---|---|
| prefill, prompt court (t/s) | 417 | 402 |
| prefill à 42k (t/s) | 464 | 457 |
| décode, prose / code (t/s) | 33,6 / 37,1 | 34,1 / 38,3 |
| justesse, aiguilles, cache au tour 2 | OK (comptage à 26k juste), 100 % | **KO** (comptage à 26k : 1 au lieu de 8) |
| mémoire (relevé `free`) | 104 Gio | 104 Gio |
| boucle agentique, médiane par passe | 16/16, **128,7 s** (raisonnement, cache disque) | 16/16, 90 s (sans raisonnement, sans cache disque) ; service 116 s |
| tokens générés, tout le run | 9,0k, soit **+61 %** | 5,6k (service 6,7k) |
| temps en prefill / décode, tout le run | 51 / 331 s | 92 / 179 s |
| décode réel (t/s) | 27,3 | 31,1 |
| prompt repris (RAM / disque / ratés) | 88,9 % (37 / 12 / 3) | 70 % (sans cache disque) |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | 574 ms | non relevé |
| acceptance du spéculatif (réponses de plus de 20 tokens) | 73,0 % | non relevé |
| points de reprise écrits / refusés par le staging | 72 / 0 | sans objet |

- Moteur inchangé (banc HTTP à ±3 %), et le comptage à 26k qui avait
  échoué une fois le 24/09 est juste cette fois : la quant IQ2XXS n'est pas
  condamnée, sans être blanchie sur une seule mesure.
- Le raisonnement par défaut coûte cher en agentique : 61 % de tokens
  générés en plus, un décode presque doublé en temps (331 s contre 179 s)
  qu'aucun gain de prefill (cache disque : 51 s contre 92 s) ne rattrape.
  Passes à 140, 129 et 114 s, soit 43 % de plus que sans raisonnement et
  11 % de plus que le service (116 s le 24/09, raisonnement à budget de
  6 144 tokens) : gufo n'a pas de budget, l'effort `high` raisonne plus
  longtemps.
- Décision de l'utilisateur, le même jour : **`--think off` pour DeepSeek**
  (retour au comportement d'avant la 0.2.0) ; un client peut réactiver le
  raisonnement par requête.

Confrontation des paramètres à la documentation amont :

- **29/09/2026, v0.2.0** (diff 0.1.1...0.2.0 et des deux `--help`) :
  échantillonnage et raisonnement par défaut changés (#282), nos valeurs Qwen
  explicites retirées (identiques au profil sans raisonnement), macro
  DeepSeek retirée ; aucune option ajoutée ou retirée, cache disque et
  staging inchangés.

## Ticket #272 : GPU occupé à 100 % au repos (25/09 au 29/09/2026)

Corrigé en v0.2.0 par #317 ; de notre contournement, seul `ttl: 60` reste
(section « Release v0.2.0 »). Publié le 25/09/2026 :

- [#272](https://github.com/gufo-org/gufo/issues/272) : bigchuck ventilait en
  permanence au repos (GPU occupé à 100 %, ~30 W contre ~4 W, 50 °C), jamais
  vu avec le service. Ouvert d'abord contre la voix, renommé après enquête :
  le GPU reste occupé dès que plus de 8 files de calcul matérielles sont
  ouvertes, tous processus confondus. Le LLM en ouvre 5, la voix et la
  transcription 4 chacune (défaut HIP), donc LLM + un serveur audio = 9 ; le
  simple chargement suffit, sans requête. Démarche détaillée dans le
  commentaire du ticket : état du processus (threads endormis, pas
  d'éviction), lecture du code (aucune boucle, tout synchronisé), sondes
  ctypes isolées (HIP, rocBLAS, copie des poids : 0 %), réglages du runtime
  un par un (seul `GPU_MAX_HW_QUEUES` change le résultat, seuil sur le total
  des files). Mesures :

  | Chargés (Flash-Next résident, 5 files) | Files de calcul | GPU au repos |
  |---|---|---|
  | LLM seul | 5 | 0 % |
  | + voix, défaut | 9 | 100 % |
  | + voix, `GPU_MAX_HW_QUEUES=2` | 8 | 0 % |
  | + voix, `GPU_MAX_HW_QUEUES=1` | 7 | 0 % |
  | + transcription, défaut / `=1` | 9 / 7 | 100 % / 0 % |
  | + voix et transcription, `=1` toutes deux | 9 | 100 % |

  Vitesse inchangée avec `GPU_MAX_HW_QUEUES=1` (synthèse 2,23 à 2,28 s,
  transcription 0,45 s, avant comme après). Contournement en place depuis le
  commit e7cc120 (`runtime-gufo/gufo-llama-swap.yaml`) : `GPU_MAX_HW_QUEUES=1`
  et `ttl: 60` sur la voix et la transcription ; vérifié après redéploiement
  (LLM + voix au repos : 0 %, voix déchargée au bout de 60 s). À surveiller :
  une correction côté gufo (serveurs audio sur une seule file par défaut,
  limite documentée, 5 files du LLM à justifier) permettrait de retirer le
  `env` et le `ttl`. Le 27B et DeepSeek n'ont pas été comptés (le LLM
  pourrait ouvrir un autre nombre de files). Rejoué le même soir après mise à
  jour et redémarrage de bigchuck (noyau 7.2.5 vers 7.2.7-1-cachyos,
  `linux-firmware-amdgpu` 20260916) : toujours là (LLM + voix sans
  contournement, 5 + 4 files : 99 à 100 % ; avec, 5 + 2 : 0 à 1 %).

**Les trois questions du mainteneur (28/09/2026).** Mesuré sur gufo 0.1.1,
Flash-Next résident (2 sessions), serveurs audio
lancés à la main dans le conteneur (`docker exec … gufo serve tts|asr`, hors
llama-swap), files lues dans `/sys/class/kfd/kfd/proc/<pid>/queues/*/type`
toutes les 0,2 s (0 = calcul, 1 = SDMA), `gpu_busy_percent` en moyenne sur
10 s. Script et relevés dans `GUFO_DATA/resultats/272-2026-09-28/`, publiés
avec la réponse dans #272 le 28/09/2026 (commentaire et gist
https://gist.github.com/c4software/301eb249e8948cf31086a3e753311d9e).

| Chargés | Files de calcul (total) | GPU au repos | Prefill Flash-Next, prompt de 1,6k (t/s) | Décode (t/s) |
|---|---|---|---|---|
| LLM seul (deux séries) | 5 | 0 % | 1 344 à 1 390 | 56,3 à 63,1 |
| + voix, défaut | 5 + 4 = 9 | 100 % | 1 375 à 1 388 | 57,2 à 64,5 |
| + transcription, défaut | 5 + 4 = 9 | 100 % | 1 370 à 1 387 | 59,6 à 66,1 |
| + voix, `GPU_MAX_HW_QUEUES=1` | 5 + 2 = 7 | 0 % | | |
| + transcription, `GPU_MAX_HW_QUEUES=1` | 5 + 2 = 7 | 0 % | | |

- **Débit** : aucun coût mesurable à 9 files. Prefill et décode restent
  dans la plage du LLM seul ; le décode suit l'acceptance MTP (318 à 345
  brouillons acceptés sur 400 tokens), pas le nombre de files. Le coût est
  la consommation au repos (~30 W), pas l'inférence.
- **Par phase** : chaque serveur prend toutes ses files d'un coup au
  démarrage, dans la demi-seconde où son processus apparaît (LLM : 0, puis
  2, puis 5 en 0,4 s ; voix et transcription : 0 puis 4), et n'en prend
  jamais davantage pendant le chargement des poids (80 s pour Flash-Next) ni
  après. Pas de pic au-dessus du régime établi, ce qui est compatible avec
  un pool de HIP plafonné à `GPU_MAX_HW_QUEUES` qui absorbe les 16 flux de
  chargement (non vérifié en réduisant `kReaders`, ce qui demande un
  build).
- **`--sessions`** : 5 files en 1 comme en 2 sessions, pendant et après le
  chargement. Le budget ne dépend pas de ce réglage.
- `GPU_MAX_HW_QUEUES=1` ramène la voix et la transcription à 2 files
  (4 par défaut) ; le LLM en a une de plus que les serveurs audio (5).

**Test de la PR #317 (28/09/2026).** PR
[#317](https://github.com/gufo-org/gufo/pull/317) (fedeizzo, commit
`e7e7312`) : chaque serveur compte les files déjà prises sur la machine
(`/sys/class/kfd`) et fixe lui-même `GPU_MAX_HW_QUEUES` avant de charger
(LLM 2, voix et transcription 1, image et vidéo au défaut), jamais relevé,
jamais contre celui de l'opérateur, avertissement et démarrage quand même si
la machine est pleine. Pas d'image publiée pour la PR : `nix build` du commit
dans un conteneur `nixos/nix` jetable sur bigchuck (store dans le volume
Docker `gufo-nix`, supprimé après le test avec l'image `nixos/nix`, ROCm 7.2.3
du cache Nix, `gufo diagnose` en PASS), binaire
lancé dans ce même conteneur, gufo d'usage réel coupé le temps du test.
Même protocole que ci-dessus, **sans** notre `GPU_MAX_HW_QUEUES=1` ; script
et relevés dans `GUFO_DATA/resultats/317-2026-09-28/` (`test-317.sh`,
`serve-*.log`). Résultat publié dans #272 le 28/09/2026
(https://github.com/gufo-org/gufo/issues/272#issuecomment-5876144656).

| Chargés | Files de calcul (total) | GPU au repos | Journal de gufo | Prefill (t/s) | Décode (t/s) |
|---|---|---|---|---|---|
| LLM seul | 3 | 0 % | `observed=0 expected=3 cap=2` | 1 354 à 1 374 (1 160 à froid) | 56,3 à 61,3 |
| + voix | 3 + 2 = 5 | 0 % | `observed=3 expected=2 cap=1` | 1 363 à 1 382 | 56,4 à 61,2 |
| + transcription | 3 + 2 + 2 = 7 | 0 % | `observed=5 expected=2 cap=1` | 1 356 à 1 387 | 55,6 à 63,3 |
| voix relancée avec `GPU_MAX_HW_QUEUES=4` | 3 + 2 + 4 = 9 | 100 % | `expected=unknown cap=operator` (INFO seulement) | | |
| 4e serveur (voix) sur 7 files | 7 + 2 | | `queue_budget_exceeded` (WARN) | | |

- **Ça marche** : le parc texte, voix et transcription tient à 7 files et
  le GPU reste au repos, sans réglage de notre part ; débit identique à la
  v0.1.1 à 5 files (1 344 à 1 390 et 56,3 à 63,1). Chaque serveur prend ses
  files au démarrage et n'en change plus.
- **Réglage de l'opérateur** : respecté, mais un dépassement qu'il provoque
  n'est signalé qu'en INFO (`expected=unknown`), sans le WARN
  `queue_budget_exceeded` (le serveur ne sait pas combien il en ouvrira).
- **Machine pleine** : WARN émis puis chargement tenté, comme annoncé. Le 4e
  serveur est ensuite mort faute de mémoire (Flash-Next et trois serveurs
  audio : le noyau refuse les mappages, `SVM mapping failed, exceeds resident
  system memory limit`), sans aucune ligne d'erreur dans son journal après
  `load_started`. Limite de notre parc, pas de la PR.
- Synthèse et transcription non rejouées (la PR les mesure : durées et
  sorties identiques à 1 et 4 files).
- Contournement (`GPU_MAX_HW_QUEUES=1`, `ttl: 60`) conservé jusqu'à une
  release qui contient la PR ; il reste compatible (réglage de l'opérateur
  respecté, 2 files comme la PR). Le `ttl` devient inutile pour les files,
  pas forcément pour la mémoire.

## Release v0.1.1 (28/09/2026)

Retenue, première image épinglée. Le gain est dans le cache, pas dans le
moteur, et le cache disque reste indispensable.

gufo publie des versions depuis le 28/09/2026 : v0.1.0 (`06ed62f`, simple mise
en place de la publication) puis v0.1.1 (`b0f8673`) le même jour. Les images
portent désormais des tags de version (`0.1.1`, `0.1`, `latest` pour la
dernière stable, `edge` et `sha-…` pour la branche principale), en plus des
tags datés d'avant (`20260926T093925`, `20260927T101849`). Contenu depuis
d9a84f1, pour ce qui nous touche : #281 (points de reprise Qwen, ferme #248),
#301 (reprise des requêtes annulées), #288 (borne du prompt rendu calculée
sur le contexte de la session), #292 (attention clairsemée de Flash-Next),
#294 (découpage en tokens des prompts Qwen proportionnel à leur longueur),
#284 et 30392d5 (arguments d'outils Qwen), #293 (plus de contrôle de
`general.basename`) ; à côté : sortie JSON contrainte (#283), complétions
brutes pour banc (#286), journal de progression optionnel (#289).

Choix du 28/09/2026 :

- **Image épinglée** sur `gufo-runtime:0.1.1` (`sha256:2e7ffbd…`) au lieu de
  `latest`, dans `lib/gufo.sh` (`GUFO_IMAGE`), `runtime-gufo/download.sh` et
  `runtime-gufo/Dockerfile.routeur` : comme pour le service, une image est
  une série de mesures, la version ne bouge plus toute seule. Monter de
  version : « Checklist de montée de version » (section « Reprendre les
  mesures »), questions à l'utilisateur avant d'appliquer.
- **Suivi en amont par un script**, `tools/gufo-amont.sh`, et **PR #299
  suivie** (Qwen3.6-35B-A3B, l'architecture d'Ornith) : tableau
  « À surveiller ».
- **DeepSeek non remesuré** (choix de l'utilisateur) : seuls le 27B (fichiers
  identiques au service) et Flash-Next sont rejoués.
- **Remesure** : banc HTTP (`run.sh gufo 27b flashnext`), boucle agentique
  avec cache disque (réglage d'usage), puis la même boucle **sans** cache
  disque, pour vérifier dans notre scénario l'affirmation de #259 (reprise
  des préfixes partagés sans disque). Journaux bruts dans
  `GUFO_DATA/resultats/agentic/2026-09-28-0.1.1/` (`avant/` garde ceux du
  26/09).

Lecture (colonne 0.1.1 contre 26/09) :

- Un tiers de tokens recalculés en moins et un prefill agentique divisé par
  1,6 à 2, conformes à #281 (point de reprise avant la réponse de
  l'assistant, y compris en `--think off`) et #301. Le 27B y gagne 6 % de
  temps ; sur Flash-Next, les 12 s de prefill gagnées sur tout le run
  disparaissent dans la variation du décode d'une passe à l'autre (création
  de 15,0 à 21,5 s selon la passe, temp 0,7).
- Second point de reprise par requête (#281) : 61 écritures au lieu de 36
  sur le 27B, aucune refusée, le staging de 8 Gio tient.
- Prefill à prompt court de Flash-Next en baisse de 9,5 % (27B : -6 %),
  inchangé à 52k : un coût fixe d'environ 0,1 s par requête neuve.
  L'instantané du point de reprise n'en explique qu'une partie (24 à 44 ms
  par requête, `cache_snapshot_ms` des `timings`, mesuré le même jour).
  Invisible en agentique, où les petites requêtes répondent au contraire
  plus vite.
- Le gain de #292 annoncé par gufo (décode sans spéculatif +6,7 % à 32k)
  n'est pas mesuré par ce banc (décode à contexte court, MTP actif).

Même boucle **sans** cache disque (macro sans `--cache-disk`, le temps du
run) :

| gufo 0.1.1, agentique | 27B avec cache disque | 27B sans | Flash-Next avec | Flash-Next sans |
|---|---|---|---|---|
| médiane par passe | **38,8 s** | 50,5 s (56 s le 24/09) | **30,4 s** | 34,2 s (39 s le 24/09) |
| prompt repris | **92,9 %** | 71,6 % | **92,6 %** | 70,6 % |
| tokens recalculés | **6,2k** | 24,9k | **6,6k** | 24,8k |
| temps en prefill | **17 s** | 53 s | **11 s** | 24 s |
| ratés `prefix_changed` | 2 | 14 | 2 | 14 |

Sans cache disque, les 14 débuts de conversation sont toujours recalculés en
entier (1 508 ou 1 517 tokens communs avec un point de reprise en RAM,
aucun repris), exactement comme le 24/09 : le préfixe commun de deux
conversations DIFFÉRENTES ne se reprend toujours que par le disque (#267
ouvert). Le test cité dans #259 rejouait la même conversation, cas qui
marchait déjà. Configuration inchangée.

Confrontation des paramètres à la documentation amont :

- **28/09/2026, v0.1.1** (diff de la documentation d9a84f1...v0.1.1 et des
  deux `--help`) : aucune recommandation de réglage nouvelle, défauts du
  cache disque inchangés (8 Gio, staging automatique au plus 1 Gio), une
  seule option ajoutée, `--log-progress` (journal de progression du prefill
  et du décode, diagnostic seulement, non posée). Trois points de
  `docs/SERVER.md` nous touchent sans rien changer à la configuration : le
  point de reprise Qwen avant la réponse de l'assistant vaut désormais avec
  la réflexion coupée (notre `--think off`), un second point sur le prompt
  entier est pris sur le même budget d'instantanés (à surveiller : refus de
  staging ou rétention qui tourne plus vite), et le prompt rendu est borné à
  128 octets par token de contexte (32 Mio à 262 144, une raison de plus de
  garder `--context` explicite). `/v1/models` de gufo publie désormais
  `context_length`, mais llama-swap sert sa propre liste :
  `capabilities.context` reste nécessaire.

## Image du 26/09/2026 (d9a84f1)

Prefill court de Flash-Next +5 % (#255), décode en prose du 27B en baisse
avec l'acceptance, à confirmer avant d'y voir une régression ; le staging
automatique de #279 ne suffit pas, 8 Gio gardés.

Image `gufo-runtime:latest` republiée le 26/09/2026 (`20260926T093925`,
`sha256:09507c0…`, commit d9a84f1 ou plus récent) : contient #255, #257, #260
et #279, déployée sur bigchuck le même jour (`stop` vérifié en OpenAI et en
Anthropic, jusqu'au proxy). Staging automatique de #279 (1 Gio) : les 11
refus décrits au ticket #259. Rétention passée au défaut de 8 Gio pour la
remesure, puis remise à 16 Gio le même jour, et `--max-tokens 32768` retiré
(défaut -1 de #276) : voir « Paramètres de gufo et leur origine ». Remesure
du 27B et de Flash-Next seulement, mêmes bancs, contre la référence du
24/09 :

- Aucun point de reprise refusé pendant les boucles agentiques (36 écrits
  sur le 27B) : le staging de 8 Gio tient.
- La baisse du décode en prose du 27B suit celle de l'acceptance, pas la
  vitesse du moteur : à acceptance quasi totale (code), le décode est
  inchangé. Échantillonnage à temp 0,7, texte généré différent d'une version
  à l'autre ; à confirmer sur plus de passes avant d'y voir une régression.
- Prefill Flash-Next +5 % à prompt court, cohérent avec #255 (GEMM W8A8).
- Flash-Next agentique : première passe à 47 s (cache disque neuf, période
  d'apprentissage), les deux suivantes à 29,9 et 28,7 s.
- Les journaux agentiques bruts de la première série du 24/09 (sans cache
  disque, `agentic/gufo-27b.*` et `gufo-flashnext.*`) ont été écrasés par
  cette remesure ; leurs chiffres restent dans ce document.
- Résultat et refus du staging à 1 Gio publiés dans #259 le 26/09/2026.

Confrontation des paramètres à la documentation amont :

- **26/09/2026** : `docs/SERVER.md` et guides des modèles de gufo (commit
  d9a84f1), `gufo serve llm --help` de l'image déployée.

## Routeur llama-swap, audio et image (25/09/2026)

Mise en place décrite dans `docs/GUFO.md` (« Routeur », « Audio et image ») ;
ici les mesures du jour et l'essai de la variante heretic.

| Mesure du 25/09/2026, bigchuck | Résultat |
|---|---|
| Relais par llama-swap | sans coût : décode vu du client 47,4 t/s contre 47,6 mesurés par gufo |
| Bascule Flash-Next vers 27B (arrêt de l'un, chargement de l'autre) | 64,6 s avant le premier token |
| Bascule 27B vers Flash-Next | 31,4 s |
| Bascule Flash-Next vers DeepSeek (IQ2XXS) | 70,4 s, réponse juste ; sans raisonnement par défaut (le gabarit d'antirez répond directement, là où la section du service raisonne avec un budget de 6 144 tokens) |
| Modèle déjà chargé | premier token en 0,3 s |
| Requête avec `stop` | acceptée ; retiré par llama-swap jusqu'au 26/09/2026, transmis depuis (gufo#260 corrigé, arrêt vérifié en OpenAI et en Anthropic) |
| Mémoire | un seul modèle chargé à la fois (99 Gio avec Flash-Next) |

| Mesure du 25/09/2026, bigchuck (Flash-Next préchargé) | Résultat |
|---|---|
| Synthèse (CustomVoice, voix intégrée « aiden ») | 6,5 s d'audio en 2,6 s, soit 2,5 fois le temps réel ; chargement quasi nul (2,9 s au premier appel) |
| Transcription du WAV produit | 3,2 s chargement compris ; texte fidèle, noms propres approximés (« Big Jack », « Guffaw », « Lama Swap ») |
| Flash-Next + voix + transcription chargés ensemble | 110 Gio utilisés, 14 Gio libres ; Flash-Next répond toujours en 0,4 s |
| Image 512², 20 étapes | 16,3 s, bascule depuis Flash-Next comprise |
| Image 1024², 40 étapes (défaut) | 90,2 s, image conforme à la demande |
| Retour à Flash-Next après une image | 38,0 s ; voix et transcription restées chargées |

Variante `Qwen-Image-2.1-heretic` (encodeur de texte « abliterated »
catplusplus/Qwen21_Text_Encoder_Heretic, seul candidat compatible sur HF : les
versions « uncensored » sont des GGUF ou des formats ComfyUI, que gufo ne lit
pas), essayée le 25/09/2026 : chargement et temps identiques à l'officiel
(9 s en 512², 20 étapes). Sur 4 prompts à graine fixe (un témoin neutre, et
volley de plage, bikini, gymnaste, les cas où la fiche annonce des vêtements
ajoutés ou des poses figées), les images sont quasi identiques (écart RMS de
2 % sur le témoin) et l'officiel ne montre aucun des défauts annoncés. Pas de
gain constaté ; images dans `~/llm/gufo-test/resultats/heretic/`.
Seuls 54 tenseurs sur 749 diffèrent (`o_proj` et `down_proj` des couches 9 à
35 du langage, signature d'une abliteration) ; vision, transformer et VAE
sont identiques bit à bit. Retenue malgré tout comme SEULE variante servie
(choix du 25/09/2026, sans banc de régression : texte dans l'image, prompts
complexes et édition non vérifiés) ; `bigchuck/Qwen-Image-2.1-heretic` par le
proxy, défaut de `tools/gufo-media.ts`.

## Évaluation face au service (24/09/2026)

Résumé, tel qu'il figurait dans `docs/HISTORIQUE.md` jusqu'à la création de
ce journal. Évaluation de gufo (moteur HIP spécialisé Strix Halo, MIT, commit
`9cad139`) sur ses trois modèles de texte, tous dans le parc, contre l'image
`llm-rocm-strix`, série `strix-8c1c282+r7dda3ac`. `docs/HISTORIQUE.md` disait
« v0.1.0, commit `9cad139` » ; `docs/GUFO.md` précise que cette mesure
précède toute release, la v0.1.0 (`06ed62f`) n'étant publiée que le
28/09/2026.

- Banc HTTP, 27B à fichiers identiques : prefill 547 contre 263 t/s (+108 %),
  décode 48,9 contre 35,7 (+37 %). Flash-Next et DeepSeek sur des quants
  différentes (gufo refuse les nôtres) : prefill +69 % et +212 %.
- Boucle agentique pi, 16/16 partout. Première série, gufo sans cache
  disque : 27B 56 contre 57 s par passe, Flash-Next 39 contre 44 s, DeepSeek
  90 contre 116 s ; sans `--cache-disk`, gufo ne reprend pas le préfixe commun
  d'une nouvelle conversation (14 ratés sur 16). Seconde série avec
  `--cache-disk` et `--cache-disk-staging-bytes` relevé (le défaut de 512 Mio
  coupe en silence les points de reprise du 27B dès 4k tokens) : 27B **40**
  contre 57 s, Flash-Next **31** contre 44 s, soit 30 % de temps en moins,
  90 % du prompt repris.
- Verdict : gufo bat le service en agentique une fois configuré, mais ne le
  remplace pas (quants imposées, un modèle par processus, pas de n-gram).
  Issue amont [#259](https://github.com/gufo-org/gufo/issues/259) ouverte puis
  corrigée par nos soins (configuration). Banc (`runtime-gufo/`, piloté par
  `./setup-llm.sh --gufo`) et GGUF de référence conservés sur bigchuck dans
  `~/llm/gufo-test`.

Le 24/09, rien n'était intégré au dépôt ; pilotage et bancs ont été
versionnés ensuite dans `runtime-gufo/`.

### Protocole

- Service arrêté pendant chaque passage gufo (`--stop`, relancé par trap
  `--start`), jamais deux moteurs à la fois sur le GPU.
- Gufo : `gufo serve llm --context 262144 --sessions 1`, spéculatif du
  modèle (`dflash2`, `mtp` avec tête shared Q8_0 et mmproj, `dspark`).
  Service : sections de production, `models.ini` inchangé.
- Banc HTTP (`mesure.py`) : mêmes requêtes aux deux moteurs, en streaming,
  débits à l'horloge du client recoupés avec les `timings` des moteurs.
  Justesse (prompt de `--bench-sanity`), conditions du `--bench` (contexte +
  tâche, 1 000 tokens, temp 0,7, seed 42+i, 3 passes), `spec-refactor`
  (1 500 tokens, 3 passes), prefill avec aiguille à 6,5k et 52k tokens (42k et
  5,3k sur DeepSeek, autre tokenizer), reprise de cache au tour 2 sur 32k.
  Préfixe aléatoire par requête : aucune reprise de cache entre passes.
- Boucle agentique (`agentic.sh`) : scénarios de `bench-agentic/` (même image
  pi, même `scenarios.sh`), 3 passes + appel froid, sur l'un ou l'autre
  moteur ; rien écrit dans `logs/bench-agentic.log`. Pour gufo,
  l'échantillonnage de la section est reporté en défauts serveur (Qwen : temp
  0,7, top-k 20, top-p 0,8, presence-penalty 1,5, `--think off` ; DeepSeek :
  temp 1,0, top-k 40, top-p 0,95) ; cache, prefill et décode relus dans son
  journal, requête par requête.
- Seconde série agentique (27B et Flash-Next), le soir du 24/09 : gufo lancé
  par `serve-8009.sh` (remplacé depuis par `./setup-llm.sh --gufo`) sur le
  port du service, avec `--cache-disk` et
  `--cache-disk-staging-bytes 8589934592` (voir « Le cache »), même conteneur
  pi pointé sur `:8009`.

### Banc HTTP (médianes, gufo contre service)

| Modèle | prefill, prompt court (t/s) | prefill long (t/s) | décode, prose (t/s) | décode, code (t/s) | justesse | mémoire |
|---|---|---|---|---|---|---|
| **Qwen3.8-27B** (dense, mêmes fichiers UD-Q4_K_XL + DFlash 2 Q8_0) | 547 contre 263, soit **+108 %** | 502 contre 213 à 52k, soit **+136 %** | 48,9 contre 35,7, soit **+37 %** | 65,9 contre 52,4, soit **+26 %** | OK / OK | 44 contre 54 Gio |
| **Flash-Next** (MoE ; gufo UD-Q4_K_XL unsloth, service AP-Q4_K_XL Signal) | 1 391 contre 825, soit **+69 %** | 1 363 contre 964 à 52k, soit **+41 %** | non comparable (voir ci-dessous) | 61,6 contre 88,7, soit **-31 %** | OK / OK | 97 contre 106 Gio |
| **DeepSeek V4 Flash** (MoE ; gufo IQ2XXS antirez 87 Go, service UD-IQ3_XXS 104 Go) | 402 contre 129, soit **+212 %** | 457 contre 88 à 42k, soit **+419 %** | 34,1 contre 31,0, soit **+10 %** | 38,3 contre 33,5, soit **+14 %** | **KO** gufo (comptage à 26k : 1 au lieu de 8) / OK | 104 contre 119 Gio |

- Seul le 27B compare deux moteurs à fichiers identiques ; les lignes
  Flash-Next et DeepSeek mêlent moteur et quant.
- Drafter DFlash 2 Q4_K_M (celui que gufo recommande) contre Q8_0 : aucune
  différence sur gufo (541 / 48,7 contre 547 / 48,9).
- Flash-Next, base comme fine-tune et sur les deux moteurs, répond au prompt
  du `--bench` par des appels d'outils inventés et s'arrête avant 200 tokens :
  décode « prose » non mesurable pour ce modèle.
- Décode du code sur Flash-Next : gufo reste plat (61,7 / 61,8 / 59,0), le
  service monte avec les passes (59,5 / 88,7 / 107,9) grâce à `ngram-mod`,
  dont le pool semble persister d'une requête à l'autre (non vérifié dans le
  code).
- Reprise de cache au tour 2 d'une même conversation : 100 % partout.
- Chargement gufo : 10 à 32 s (32 s à froid pour le 27B, 20 s pour
  Flash-Next et DeepSeek). Mémoire : relevé `free` global, approximatif.
- Le « KO » DeepSeek n'est arrivé qu'une fois, sur une seule mesure : quant
  IQ2XXS ou moteur, non tranché.

#### Variante large-ub du service (Flash-Next, section `-large-ub`)

| Flash-Next, banc HTTP | gufo (UD-Q4_K_XL) | service ub 4096 | service ub 16384 |
|---|---|---|---|
| prefill, prompt court | **1 391** | 825 | 827 |
| prefill à 6,5k | **1 380** | 991 | 1 062 |
| prefill à 32,5k | **1 388** | 980 | 1 097 |
| prefill à 52k | **1 363** | 964 | 1 072 |
| décode code (3 passes) | 61,7 / 61,8 / 59,0 | 59,5 / 88,7 / 107,9 | 97,0 / 108,2 / 97,4 |
| mémoire utilisée | **97 Gio** | 106 Gio | 116 Gio |

Le grand micro-lot gagne 7 à 12 % de prefill dès 6,5k tokens et coûte 10 Gio.
Son décode à 97 t/s dès la première passe vient de l'instance qui sortait de
la boucle agentique (pool `ngram-mod` déjà rempli), pas du micro-lot.

### Boucle agentique (pi, 3 passes, médianes)

16/16 partout, sur les deux moteurs, les trois modèles et les deux séries.
La seconde série, le soir même, corrige la première : sans `--cache-disk`,
gufo ne reprend pas le préfixe commun de deux conversations, ce qui le
faisait paraître à égalité avec le service.

| Suite complète, par passe | gufo sans cache disque | gufo avec cache disque | service | gufo (cache disque) contre service |
|---|---|---|---|---|
| **Qwen3.8-27B** (mêmes fichiers) | 56 s | **40 s** | 57 s | **-30 %** de temps |
| **Flash-Next** (quants différentes) | 39 s | **31 s** | 44 s (46 s en large-ub) | **-30 %** de temps |
| **DeepSeek V4 Flash** (quants différentes) | 90 s | non rejoué | 116 s | -22 % sans cache disque |

| Détail par scénario | 27B gufo, cache disque | 27B service | Flash-Next gufo, cache disque | Flash-Next service |
|---|---|---|---|---|
| simple | **0,6 s** | 1,9 s | **0,5 s** | 2,4 s |
| outils (write + bash + read) | 4,7 s | **4,4 s** | **3,3 s** | 3,6 s |
| edit | **5,3 s** | 6,3 s | **4,3 s** | 5,1 s |
| création (module + tests) | **20,0 s** | 29,9 s | **14,3 s** | 23,4 s |
| bugfix | **9,3 s** | 15,0 s | **6,7 s** | 9,4 s |
| prompt repris du cache | 90 % | **92 %** | **91 %** | 83 % |
| temps en prefill / décode | **28 / 90 s** | 29 / 139 s | **16 / 71 s** | 33 / 96 s |
| prefill / décode réels (t/s) | **298 / 46,4** | 242 / 32,4 | 486 / **51,1** | **531** / 48,5 |

Première série, sans cache disque (pour mémoire) :

| Détail par scénario | 27B gufo | Flash-Next gufo | DeepSeek gufo | DeepSeek service |
|---|---|---|---|---|
| simple | 3,0 s | 1,5 s | **4,0 s** | 5,0 s |
| outils (write + bash + read) | 6,9 s | 4,3 s | **11,1 s** | 19,7 s |
| edit | 7,8 s | 5,3 s | **16,0 s** | 20,6 s |
| création (module + tests) | 25,6 s | 22,1 s | **27,4 s** | 43,2 s |
| bugfix | 12,3 s | 8,0 s | 25,9 s | **25,5 s** |
| tokens recalculés (tout le run) | 27,7k (30 %) | 27,3k (29 %) | 27,5k (30 %) | **11,3k (12 %)** |
| temps en prefill / décode | 63 / 101 s | 30 / 82 s | **92 / 179 s** | 102 / 255 s |
| prefill / décode réels (t/s) | 438 / 45,9 | 897 / 50,7 | **300 / 31,1** | 111 / 26,3 |

- Débits agentiques à lire avec prudence : le prefill « réel » est une
  moyenne dominée par de minuscules morceaux, presque tout venant du cache.
  Gufo sur Flash-Next (cache disque) : 37 requêtes de moins de 100 tokens
  recalculés à 131 t/s en moyenne (le coût fixe de la requête domine), 9 de
  100 à 499 tokens à 470 t/s, 3 de 500 à 1 999 tokens à 1 172 t/s. Le temps
  passé en prefill (16 s sur tout le run) dit plus que le débit moyen.
- Le décode de Flash-Next (51 t/s) est son régime normal (parc : 46,7 au
  `--bench`) ; le 27B dense s'en approche (46 t/s) grâce aux blocs de 7
  tokens de DFlash 2, bien acceptés sur du code.
- Identité des modèles vérifiée à chaque passage (fichier chargé par gufo,
  modèle demandé par pi) ; appel froid de 1 542 tokens côté service à 597 t/s
  sur Flash-Next contre 295 sur le 27B, le rapport attendu.
- Appel froid non comparable : côté service, il comprend le chargement du
  modèle à la demande (9,7 s, 21,6 s, 86 s), gufo étant déjà chargé.
- Sur DeepSeek, le service a généré 20 % de tokens en plus (6,7k contre
  5,6k) : raisonnement sans doute réglé autrement (budget côté service,
  défaut du template côté gufo).

#### Le cache : la configuration compte

- Dans une même conversation, gufo reprend le prompt dès la configuration par
  défaut (94 % sur le 27B dans la première série).
- Le préfixe commun de deux conversations différentes (même prompt système,
  nouveau message) ne se reprend **qu'avec `--cache-disk`** : le disque garde
  les points de reprise des préfixes partagés (au plus 4 par prompt,
  128 tokens minimum). Sans lui, première série : 14 débuts de conversation sur
  16 recalculés en entier (`prefix_changed`, 1 508 à 1 517 tokens communs, 0
  repris), même un prompt identique dès qu'une autre conversation s'est
  intercalée.
- Piège du 27B : un point de reprise pèse environ 165 Mo plus 0,1 Mo par token
  (575 Mo à 5k tokens), au-delà du `--cache-disk-staging-bytes` par défaut de
  512 Mio dès 4k tokens environ. Gufo renonce alors à l'écrire, sans le
  signaler dans son journal. Flash-Next (170 à 190 Mo) et DeepSeek (45 à
  57 Mo) restent loin de la limite aux tailles de prompt de pi.
- Période d'apprentissage : le point de reprise du préfixe apparaît à la 3e
  conversation qui le partage, et sert à partir de la 4e ou 5e. Sur un prompt
  système de 5k tokens : premier token en 8,5 à 9,1 s, puis 0,66 à 0,74 s
  (5 045 tokens repris du disque).
- Avec cette configuration, seconde série : 12 requêtes servies par le disque,
  34 par la RAM, 3 ratés (l'apprentissage), soit 90 à 91 % du prompt repris,
  autant ou plus que le service.
- Pourquoi c'est décisif : en agentique, quand le cache marche, le prefill ne
  pèse qu'une petite part du temps (29 s sur 168 pour le service sur le 27B),
  et c'est le décode qui départage. Le prefill ×2 de gufo ne compte vraiment
  que sur les prompts neufs (document collé, première requête d'une session).

### Sessions réelles (Claude Code via le proxy, omp, pi, 24/09/2026 au soir)

Trois clients sur le même gufo (Flash-Next sur `:8009`, cache disque) ; la
session Claude Code d'origine dure cinq minutes d'usage réel. Le cache
reprend 86 à 93 % du prompt partout ; la reprise « un tour en retard » de
Claude Code venait du proxy, pas de gufo. Aucune session équivalente n'a été
jouée sur le service : pas de comparaison directe pour cet usage.

| Session réelle | Claude Code via le proxy | Claude Code, proxy corrigé | omp (direct) | pi (direct) |
|---|---|---|---|---|
| Tours, contexte | 42, de 19,5k à 61,2k tokens | 12, de 19,5k à 28,7k | 9, de 22,1k à 34,1k | 16, de 3,1k à 22,0k |
| Reprise | disque, avant-dernier tour | RAM, tour précédent | RAM, tour précédent | RAM, tour précédent |
| Prompt repris | 92,7 % | 90,5 % | 86,2 % | 91,0 % |
| Tokens recalculés deux fois | 64k sur 125k tokens | 7 sur 28k | 40 tokens sur 34k | 7 sur 19k |
| Premier tour (prompt système) | 16,7 s | 15,4 s | 16,8 s (22k tokens) | 2,4 s (3,1k tokens) |
| Premier token ensuite, médiane | 2,7 s (5,4 s pour 90 % des tours) | **0,5 s** | 1,0 s (0,5 à 3,9 s) | 0,8 s (0,3 à 3,0) |
| Attente cumulée / génération | 150 s / 122 s | 26 / 56 s | 28 s / 83 s | 18 / 97 s |
| Décode, médiane | 53 t/s (acceptance MTP 85 %, sans baisse avec le contexte) | 46 t/s | 40 t/s | 50 t/s |
| Requêtes rejetées | 6 requêtes sur 50 (`stop`) | 0 | 0 | 0 |

- **Reprise par le proxy** : chaque tour repartait du point de reprise de
  l'avant-dernier tour, toutes les reprises venant du disque (1,4 s minimum
  par tour) ; omp (OpenAI en direct, sans proxy) reprend le tour précédent
  entier depuis la RAM. Cause, dans llm-proxy : un rappel `system` de Claude
  Code (`<total_tokens>…`) qui fermait la requête était reporté, au tour
  suivant, après le résultat d'outil d'après, donc le préfixe divergeait
  juste avant la dernière génération. Corrigé (commit du 24/09/2026, rappel
  gardé à sa place) : sur le même scénario, tours de suivi repris en RAM,
  43 à 150 tokens recalculés au lieu de 1 800 à 1 960, premier token en 0,3 à
  0,5 s au lieu de 1,8 à 2,1 s.
- **Rejets `unsupported_field`** : le proxy traduit les `stop_sequences`
  Anthropic en `stop`, que gufo refusait (reproduit, issue
  [#260](https://github.com/gufo-org/gufo/issues/260)). Le proxy a retiré
  `stop` pour gufo (option `anthropic_drop_fields`) jusqu'à la correction de
  #260 : option supprimée le 26/09/2026 (commit 588776f du proxy).
- **`--sessions`** : en `--sessions 1`, une requête annexe de Claude Code
  (titre, 770 tokens) prend la place de la conversation en RAM, et le tour
  suivant repart du disque (2,3 s au lieu d'environ 0,5 s). En `--sessions 2`
  (défaut de `./setup-llm.sh --gufo`), la seconde session coûte 7 Gio sur
  Flash-Next (100,4 Gio de GPU contre 93,4, 26,7 Gio de RAM encore libres) et
  règle le problème : même scénario, 11 tours de suivi sur 11 repris depuis
  la RAM, aucun depuis le disque, y compris après une requête annexe de
  29,8k tokens ; une petite requête annexe tourne en parallèle du tour
  principal (`batch_width=2`) ; décode inchangé (46 t/s).
- Changer la configuration du serveur vide le cache disque (le prompt
  système de Claude Code repart en `no_checkpoint`) : la fixer une fois pour
  toutes.

### Récupérer ses optimisations dans le service

Légalement possible (MIT, mention de copyright), techniquement coûteux : les
noyaux sont spécialisés par modèle et par forme, hors du moule des opérations
ggml. Par ordre d'intérêt :

| Optimisation gufo | Cible côté llama.cpp | Gain attendu | Difficulté |
|---|---|---|---|
| GEMM du prefill directement sur poids quantifiés, réglées gfx1151 | `mmq` de ggml-hip | le prefill ×2 du 27B à fichier identique | élevée |
| Attention : tuiles de KV partagées entre têtes, lignes de vérification groupées | `fattn` HIP | vérification ×3 à 32k selon eux, décode en contexte profond | élevée |
| Longueur de brouillon adaptative, coût et acceptance pondérée | spéculatif de llama.cpp (C++ pur) | remplacerait le `n-max` fixe de `--spec-tune` | moyenne |
| Lecture parallèle des poids, huge pages | chargeur | chargement, environ 2 % de décode | faible |

Le mécanisme existe déjà (`runtime/patches/`, suivi dans
`runtime/AMONT.md`), mais maintenir des noyaux HIP maison va contre le KISS du
dépôt. Voie proposée, non lancée : profiler le 27B sur les deux moteurs (même
fichier, même prompt) pour localiser l'opération qui fait le ×2, puis ouvrir
un ticket chez halo-box/strix-llama.cpp avec la mesure et le lien vers le code
gufo. Personne n'y a encore mentionné gufo.

### Ticket #239 : n-gram

[#239](https://github.com/gufo-org/gufo/issues/239) : deux commentaires de
notre part le 24/09/2026. Le même jour, un contributeur y a publié un
résultat négatif : recherche dans le prompt en complément de la MTP, greedy,
+0,2 à 1,1 % seulement (la MTP accepte déjà 92 % en greedy). Notre réponse :
mesure en temp 0,7 et gain lié à un pool persistant, donc conception
différente, à suivre dans un ticket séparé.

## Mesures d'une version à l'autre

Deux tableaux portent les remesures du 27B et de Flash-Next ; les sections
des releases en donnent la lecture (DeepSeek : « Release v0.2.0 »). Débits du
banc HTTP à l'horloge du client, médianes des trois passes ; agentique relu
dans le journal de gufo, requête par requête, 1 session, cache disque. Case
vide : valeur non relevée pour ce modèle.

Premier tableau : 24/09 = référence gufo `9cad139` (agentique de la seconde
série) ; 26/09 = `d9a84f1`, staging 8 Gio, rétention 8 Gio ; 0.1.1 =
`b0f8673`, le 28/09, staging 8 Gio, rétention 16 Gio ; 0.2.0 = `992113b`, le
29/09, mêmes réglages de cache.

| Mesure | 27B 24/09 | 27B 26/09 | 27B 0.1.1 | 27B 0.2.0 | Flash-Next 24/09 | Flash-Next 26/09 | Flash-Next 0.1.1 | Flash-Next 0.2.0 |
|---|---|---|---|---|---|---|---|---|
| prefill, prompt court (t/s) | 547 | 560 | 524 | 528 | 1 391 | 1 462 | 1 307 | 1 300 |
| prefill à 6,5k (t/s) | | | 585 | 594 | 1 380 | 1 411 | 1 381 | 1 399 |
| prefill à 52k (t/s) | 502 | 506 | 505 | 508 | 1 363 | 1 379 | 1 379 | 1 395 |
| décode, prose (t/s) | 48,9 | 43,7 | 47,2 | 44,1 | | | | |
| décode, code (t/s) | 65,9 | 66,1 | 65,5 | 66,3 | 61,6 | 61,8 | 62,2 | 61,4 |
| mémoire (relevé `free`) | 44 Gio | | 52 Gio | 53 Gio | 97 Gio | | 95 Gio | 97 Gio |
| boucle agentique, médiane par passe | 40 s | 41,3 s | **38,8 s** | 40,0 s | 31 s | 29,9 s | 30,4 s | 31,4 s |
| prompt repris | 90 % | 90,2 % | **92,9 %** | 92,7 % | 91 % | 88,8 % | **92,6 %** | 92,2 % |
| reprises RAM / disque / ratés | | 34 / 12 / 3 | 35 / 12 / 3 | 36 / 12 / 3 | | 34 / 11 / 4 | 36 / 12 / 3 | 34 / 12 / 3 |
| tokens recalculés, tout le run | | 8,4k | **6,2k** | 6,6k | | 9,4k | **6,6k** | 6,6k |
| temps en prefill / décode, tout le run | 28 / 90 s | 28 / 94 s | **17** / 95 s | 18 / 98 s | 16 / 71 s | 23 / 78 s | **11** / 79 s | 11 / 78 s |
| premier token, requêtes de moins de 100 tokens recalculés (médiane) | | 346 ms | **212 ms** | 210 ms | | 236 ms | **172 ms** | 164 ms |
| acceptance du spéculatif (réponses de plus de 20 tokens) | | 71,0 % | 71,4 % | 69,9 % | | 86,5 % | 85,7 % | 84,6 % |
| points de reprise écrits / refusés par le staging | | 36 / 0 | 61 / 0 | 58 / 0 | | | 42 / 0 | 44 / 0 |

- Dans toutes les colonnes : boucle agentique 16/16, justesse et aiguilles
  OK, cache au tour 2 à 100 % ; décode en prose de Flash-Next non mesurable
  (arrêt avant 200 tokens).
- 26/09 contre 24/09 : décode en prose du 27B à -11 % (acceptance DFlash 64,6
  à 69,7 % contre 68,6 à 71,2 %), décode du code inchangé (acceptance 97 à
  98 %), prefill court de Flash-Next à +5 %.
- 0.1.1 contre 26/09 : prefill court de Flash-Next à **-9,5 %** (premier
  token 1,05 s contre 0,95) ; décode en prose du 27B : acceptance à
  surveiller, voir 26/09.
- 0.2.0 : passes du décode en prose du 27B de 43,6 à 50,3.
- Écarts de report entre les tableaux d'origine, non tranchés : la remesure
  du 26/09 citait pour le 27B du 24/09 un prefill court de 548, une prose de
  49,0 et un code de 65,8 (547, 48,9 et 65,9 au banc du 24/09) ; la remesure
  de la 0.1.1 citait 1 444 pour le prefill court de Flash-Next du 26/09
  (1 462 dans la remesure du 26/09), et c'est contre 1 444 qu'est calculé le
  -9,5 %.

Second tableau : 0.2.0 (29/09), 0.4.0 (01/10), 0.5.0 (02/10) et 0.7.0
(04/10), boucle
agentique en 1 session avec cache disque, même pi 0.87.0
pour les quatre mesures (image du 22/09 pour la 0.2.0 et la 0.4.0). Dans les huit colonnes : 16/16, justesse (sanity,
aiguilles 4k et 52k) OK, tour 2 sur 32k repris à 100 %.
Neuvième colonne : 0.7.1 (05/10), Flash-Next seul (27B non remesuré), mêmes
conditions et mêmes constats.
Dixième colonne : 0.8.0 (05/10 après-midi), Flash-Next seul, mêmes constats ;
sa boucle agentique part d'un cache disque déjà peuplé par la série du matin
(voir « Release v0.8.0 »), reprise et temps non comparables aux autres
colonnes.
Onzième colonne : 0.8.1 (06/10), Flash-Next seul, première des deux séries
du jour ; à l'inverse de la 0.8.0, elle part d'un cache disque inutilisable
(préfixe changé par #441, voir « Release v0.8.1 »).
Douzième colonne : 0.9.0 (07/10), Flash-Next seul, première des deux séries
du jour, elle aussi sur un cache disque presque inutilisable (voir « Release
v0.9.0 »).
La colonne 27B v0.9.0 (07/10, une série) est rangée avec celles du 27B.
Colonnes v0.9.1 (08/10) : le 27B (une série) rangé avec les siens, et
Flash-Next, première des deux séries du jour, à cache disque froid une
troisième fois (voir « Release v0.9.1 »).
Colonnes v0.10.0 (09/10) : le 27B (une série, lancée après la décision)
rangé avec les siens, et Flash-Next, première des deux séries du jour ; la
seconde, à 15/16 avec une boucle sur `creation`, n'est pas reportée (voir
« Release v0.10.0 »).

| Mesure | 27B v0.2.0 | 27B v0.4.0 | 27B v0.5.0 | 27B v0.7.0 | 27B v0.9.0 | 27B v0.9.1 | 27B v0.10.0 | Flash-Next v0.2.0 | Flash-Next v0.4.0 | Flash-Next v0.5.0 | Flash-Next v0.7.0 | Flash-Next v0.7.1 | Flash-Next v0.8.0 | Flash-Next v0.8.1 | Flash-Next v0.9.0 | Flash-Next v0.9.1 | Flash-Next v0.10.0 |
|---|---|---|---|---|---| --- | --- |---|---|---|---|---|---|---|---| --- | --- |
| prefill 52k (t/s) | 508,3 | 504,6 | 499,8 | 501,7 | 497,3 | 495,3 | 499,9 | 1 395,5 | 1 370,5 | 1 361,0 | 1 364,6 | 1 439,9 | 1 432,0 | 1 406,2 | 1 424,1 | 1 480,9 | 1 583,2 |
| décode code, banc HTTP (t/s) | ~66 | ~65 | ~66 | ~66 | ~65 | ~65 | ~66 | ~61 | ~61 | 55 à 62 | 60 à 63 | 65 à 68 | 66 à 69 | 67 à 69 | 66 à 68 | 68 à 69 | 66 à 69 |
| tour 2 sur 32k en cache (t/s) | 107,4 | 107,1 | | |  |  |  | 151,2 | 160,4 | | | | |  |  |  |  |
| `creation`, passes 1/2/3 (s) | 18,5 / 17,7 / 28,1 | 25,1 / 22,8 / 33,1 | 21,5 / 21,1 / 26,1 | 22,8 / 18,4 / 17,6 | 21,9 / 18,8 / 18,0 | 20,2 / 22,2 / 14,9 | 23,1 / 17,7 / 21,5 | 16,4 / 15,3 / 17,7 | 23,1 / **2 563,7** / 19,5 | 16,9 / 24,4 / 17,3 | 17,5 / 22,2 / 22,7 | 16,3 / 20,4 / 21,3 | 15,1 / 13,9 / 15,5 | 15,5 / 14,5 / 12,8 | 23,0 / 20,9 / 14,0 | 22,5 / 20,6 / 15,1 | 15,2 / 14,3 / 20,2 |
| `bugfix`, passes 1/2/3 (s) | 9,6 / 8,9 / 8,8 | 12,3 / 11,4 / 12,8 | 9,4 / 10,0 / 9,7 | 9,8 / 9,1 / 10,6 | 10,6 / 10,0 / 9,4 | 10,5 / 8,7 / 8,6 | 9,7 / 9,2 / 9,0 | 7,7 / 7,1 / 6,3 | 9,7 / 12,4 / 10,8 | 7,5 / 6,8 / 7,4 | 7,2 / 6,6 / 7,2 | 7,1 / 5,6 / 5,4 | 6,8 / 6,0 / 6,5 | 6,5 / 6,5 / 6,1 | 6,6 / 6,6 / 5,4 | 7,6 / 6,4 / 5,5 | 7,1 / 6,5 / 5,4 |
| requêtes agentiques | 51 | 54 | 51 | 49 | 49 | 49 | 50 | 49 | 1 645 | 51 | 53 | 53 | 49 | 49 | 53 | 53 | 51 |
| décode agentique (t/s) | 43,9 | 30,5 | 42,3 | 42,5 | 42,5 | 42,1 | 43,3 | 50,4 | 27,8 (boucle comprise) | 44,7 | 48,1 | 50,7 | 51,0 | 52,4 | 51,1 | 48,6 | 51,3 |
| acceptance du spéculatif (médiane) | 69,9 % | 50,7 % | 71,0 % | 71,8 % | 70,0 % | 72,5 % | 71,0 % | 84,6 % | 60,0 % | 85,7 % | 85,7 % | 84,8 % | 84,6 % | 85,7 % | 84,6 % | 85,7 % | 82,0 % |
| prompt repris du cache | 92,7 % | 90,4 % | 93,2 % | 93,6 % | 93,4 % | 93,6 % | 93,6 % | 92,2 % | 99,2 % | 93,3 % | 93,1 % | 93,8 % | 98,7 % (cache disque déjà peuplé) | 91,2 % (points de reprise disque de la 0.8.0 inutilisables) | 93,1 % (une seule reprise disque sur le cache de la 0.8.1) | 91,5 % (aucune reprise disque sur le cache de la 0.9.0) | 93,6 % (une reprise disque sur le cache de la 0.9.1) |
| reprises disque / RAM | 12 / 36 | 12 / 39 | 2 / 46 | 1 / 45 | 1 / 45 | 1 / 45 | 1 / 46 | 12 / 34 | 10 / 1 623 | 2 / 46 | 1 / 49 | 1 / 49 | 3 / 46 | 0 / 45 | 1 / 49 | 0 / 49 | 1 / 47 |
| points de reprise disque écrits | 58 | 37 | 3 (82 sautés, `min_step`) | 3 (75 sautés, `min_step`) | 3 (78 sautés, `min_step`) | 3 (69 sautés, `min_step`) | 3 (81 sautés, `min_step`) | 44 | 1 355 | 3 (67 sautés, `min_step`) | 3 (80 sautés, `min_step`) | 3 (66 sautés, `min_step`) | 0 (72 sautés, `min_step`) | 4 (61 sautés, `min_step`) | 3 (74 sautés, `min_step`) | 4 (73 sautés, `min_step`, écrits en 2,3 à 3,2 s) | 3 (69 sautés, `min_step`) |
| points de reprise refusés (staging) | 0 | 0 | | 0 | 0 | 0 | 0 | 0 | 296 | | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
