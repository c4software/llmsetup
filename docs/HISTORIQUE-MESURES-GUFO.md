# Mesures de qualité sur gufo, essai par essai

Copie dans le dépôt des résultats de `runtime/gufo/bench/enquetes/qualite.sh`
et de ses variantes, qui ne vivaient que sur la machine de mesure
(`GUFO_DATA/resultats/qualite/<campagne>/`). Conclusions et limites de chaque
campagne dans [`HISTORIQUE-GUFO.md`](HISTORIQUE-GUFO.md). Restent sur la machine :
conversations complètes, code produit, texte des revues, journaux de gufo.

**Réutiliser une référence** : seulement à version de gufo, outil (pi ou omp),
profil pi, niveau de réflexion, poids et nombre de sessions identiques. La **version de
pi** compte beaucoup : Qwen4 Q4 fait ses cinq corrections en 282 à 414 s par passage sous
pi 0.87 et en 736 à 1 007 s sous pi 1.12.0, profil d'origine ou réel, parce que pi nomme
désormais le modèle dans sa consigne. Détail dans l'historique, « Qwen4 deux à trois
fois plus lent sous pi 1.12 ».

- **Profil d'origine** (`bench-agentic/entrypoint.sh`) : champ `reasoning_effort` de la
  requête, 8 192 tokens de sortie au plus, contexte déclaré de 131 072.
- **Profil réel** (celui de pi branché sur llm-proxy) : niveau dans
  `chat_template_kwargs`, 65 536 tokens de sortie au plus, contexte du modèle.
- **Profil adapté** (25/12/2026, `2026-12-31-192819` et revues de NemoChonk du
  01/01/2027 au soir) : voir l'historique.

Lecture :

- **Tâches** : cinq corrections de vrais commits du dépôt (verdict par les tests) et
  une revue du commit 0c9c849, notée à part sur une grille de six défauts connus.
- **Verdicts** : `PASS`, `FAIL` ; `A_NOTER`, revue rendue ; `SANS_REVUE`, rien
  d'écrit ; `GARDE`, arrêt au garde-temps ; `BOUCLE`, arrêt après 30 appels d'outil
  identiques d'affilée (détection ajoutée le 01/01/2027) ; `ERREUR_PI`, outil en erreur.
- **Niveau** : celui demandé par l'outil ; gufo ramène `medium` à `high` pour Qwen4.
- **Tokens** : générés, réflexion comprise. « dont réflexion » compte la seule réflexion.
- **Répét.** : plus longue suite d'appels d'outil identiques.

## Synthèse par campagne et modèle

Corrections : moyenne par passage des cinq tâches, donnée seulement si chacune a
le même nombre d'essais dans la campagne.

| Campagne | gufo | Modèle | Outil | Profil | Niveau | Corrections réussies | Temps par passage (s) | Tokens par passage | Revues rendues | Temps moyen d'une revue (s) | Décode (t/s) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 2026-12-13-154600 | 0.42.0 | Qwen4 Q4 | pi 0.87 | d'origine | medium | 15/15 | 334 | 26 554 | 3/3 | 271 | 98,2 |
| 2026-12-13-154600 | 0.42.0 | Qwen4 Q8 | pi 0.87 | d'origine | medium | 15/15 | 471 | 27 256 | 3/3 | 420 | 69,3 |
| 2026-12-13-154600 | 0.42.0 | Flash-Next | pi 0.87 | d'origine | medium | 14/15 | 513 | 24 577 | 3/3 | 870 | 57,7 |
| 2026-12-25-095104 | 0.45.0 | NemoChonk | pi 0.87 | d'origine | medium | – | – | – | 0/2 | 600 | 67,7 |
| 2026-12-25-102007 | 0.45.0 | NemoChonk | pi 1.11.0 | adapté | max | – | – | – | 3/3 | 904 | 74,3 |
| 2026-12-25-110839 | 0.45.0 | Qwen4 Q8 | pi 1.11.0 | adapté | max | – | – | – | 2/2 | 702 | 84,5 |
| 2026-12-25-110839 | 0.45.0 | Flash-Next | pi 1.11.0 | adapté | max | – | – | – | 2/2 | 841 | 62,4 |
| 2026-12-25-110839 | 0.45.0 | Qwen4 Q4 | pi 1.11.0 | adapté | max | – | – | – | 2/2 | 657 | 111,2 |
| 2026-12-25-122730 | 0.45.0 | NemoChonk | pi 1.11.0 | adapté | max | – | – | – | 2/2 | 1 097 | 58,4 |
| 2026-12-25-130655 | 0.45.0 | NemoChonk | pi 1.11.0 | adapté | max | – | – | – | 2/2 | 434 | 77,5 |
| 2026-12-25-150258 | 0.45.0 | NemoChonk | pi 1.11.0 | adapté | high | – | – | – | 3/3 | 703 | 76,6 |
| 2026-12-25-170742 | 0.45.0 | NemoChonk | opencode 2.6.7 | adapté | ? | – | – | – | 0/2 | 1 428 | 75,3 |
| 2026-12-25-180438 | 0.45.0 | NemoChonk | opencode, omp | adapté | ? | – | – | – | 1/2 | 919 | 75,5 |
| 2026-12-29-235242 | 0.45.0 | NemoChonk | pi 0.87 | d'origine | high | 10/10 | 430 | 26 387 | – | – | 85,0 |
| 2026-12-29-235242 | 0.45.0 | Flash-Next | pi 0.87 | d'origine | high | 10/10 | 1 756 | 97 400 | – | – | 64,9 |
| 2026-12-29-235242 | 0.45.0 | Qwen4 Q8 | pi 0.87 | d'origine | high | 10/10 | 393 | 28 078 | – | – | 84,9 |
| 2026-12-31-155743 | 0.46.0 | Qwen4 Q4 | pi 0.87 | d'origine | medium | 5/5 | 414 | 45 137 | – | – | 124,5 |
| 2026-12-31-155743 | 0.46.0 | Qwen4 Q4, anciens poids | pi 0.87 | d'origine | medium | 5/5 | 306 | 26 605 | – | – | 128,0 |
| 2026-12-31-155743 | 0.46.0 | Qwen4 Q8 | pi 0.87 | d'origine | medium | 5/5 | 318 | 24 718 | – | – | 90,6 |
| 2026-12-31-155743 | 0.46.0 | Qwen4 Q8, anciens poids | pi 0.87 | d'origine | medium | 5/5 | 438 | 33 846 | – | – | 93,1 |
| 2026-12-31-163048 | 0.46.0 | Qwen4 Q4 | pi 0.87 | d'origine | medium | – | – | – | 3/3 | 203 | 116,6 |
| 2026-12-31-163048 | 0.46.0 | Qwen4 Q4, anciens poids | pi 0.87 | d'origine | medium | – | – | – | 3/3 | 207 | 118,4 |
| 2026-12-31-163048 | 0.46.0 | Qwen4 Q8 | pi 0.87 | d'origine | medium | – | – | – | 3/3 | 266 | 88,9 |
| 2026-12-31-163048 | 0.46.0 | Qwen4 Q8, anciens poids | pi 0.87 | d'origine | medium | – | – | – | 3/3 | 281 | 89,5 |
| 2026-12-31-173851 | 0.46.0 | Qwen4 Q8 | pi 0.87 | d'origine | medium | – | – | – | 6/6 | 276 | 89,7 |
| 2026-12-31-173851 | 0.46.0 | Qwen4 Q8, anciens poids | pi 0.87 | d'origine | medium | – | – | – | 6/6 | 257 | 88,7 |
| 2026-12-31-192819 | 0.46.0 | NemoChonk | pi 0.87 | adapté | max | – | – | – | 1/1 | 1 203 | 79,8 |
| 2026-12-31-231639 | 0.46.0 | Qwen4 Q4 | omp 19.8.14 | réel | ? | 0/1 | – | – | – | – | – |
| 2026-12-31-231639 | 0.46.0 | Qwen4 Q4 + omp-v3 | omp 19.8.14 | réel | ? | 0/1 | – | – | – | – | – |
| 2026-12-31-231639 | 0.46.0 | Flash-Next | pi 1.12.0 | réel | medium | 1/1 | – | – | – | – | 69,8 |
| 2026-12-31-231639 | 0.46.0 | Flash-Next + pi-adapted | pi 1.12.0 | réel | medium | 1/1 | – | – | – | – | 64,5 |
| 2026-12-31-232554 | 0.46.0 | Qwen4 Q4 | omp 19.8.14 | réel | high | 15/15 | 1 127 | 129 369 | 2/3 | 797 | 125,0 |
| 2026-12-31-232554 | 0.46.0 | Qwen4 Q4 + omp-v3 | omp 19.8.14 | réel | high | 15/15 | 613 | 57 313 | 3/3 | 598 | 108,3 |
| 2026-12-31-232554 | 0.46.0 | Flash-Next | pi 1.12.0 | réel | medium | 15/15 | 444 | 22 218 | 3/3 | 453 | 65,5 |
| 2026-12-31-232554 | 0.46.0 | Flash-Next + pi-adapted | pi 1.12.0 | réel | medium | 15/15 | 412 | 20 931 | 3/3 | 314 | 61,3 |
| 2027-01-01-114558 | 0.46.0 | Qwen4 Q4 | pi 1.12.0 | réel | high | 15/15 | 885 | 96 031 | 3/3 | 376 | 124,9 |
| 2027-01-01-114558 | 0.46.0 | Qwen4 Q4 + omp-v3 | pi 1.12.0 | réel | high | 15/15 | 522 | 45 700 | 3/3 | 292 | 106,6 |
| 2027-01-01-133607 | 0.46.0 | 27B | pi 1.12.0 | réel | off | 2/3 | – | – | – | – | 64,4 |
| 2027-01-01-140959 | 0.46.0 | 27B | pi 1.12.0 | réel | medium | 4/4 | – | – | – | – | 30,3 |
| 2027-01-01-143122 | 0.46.0 | Qwen4 Q4 + pi-adapted | pi 1.12.0 | réel | high | 15/15 | 500 | 45 790 | 3/3 | 195 | 106,6 |
| 2027-01-01-150918 | 0.46.0 | 27B + pi-adapted | pi 1.12.0 | réel | off | 15/15 | 561 | 12 546 | 2/3 | 381 | 34,0 |
| 2027-01-01-155921 | 0.46.0 | 27B | pi 1.12.0 | réel | medium | 9/9 | – | – | 0/3 | 1 200 | 28,7 |
| 2027-01-01-172802 | 0.46.0 | 27B | pi 1.12.0 | réel | medium | 2/2 | – | – | – | – | 32,1 |
| 2027-01-01-174936 | 0.46.0 | 27B + think-pi-adapted | pi 1.12.0 | réel | medium | 4/4 | – | – | 2/2 | 647 | 28,8 |
| 2027-01-01-182848 | 0.46.0 | Qwen4 Q4 | pi 1.12.0 | d'origine | high | 14/15 | 830 | 88 836 | – | – | 123,9 |
| 2027-01-01-191257 | 0.46.0 | NemoChonk + pi-adapted | pi 1.11.0 | adapté | high | – | – | – | 3/3 | 549 | 83,2 |
| 2027-01-01-194357 | 0.46.0 | Qwen4 Q4 | pi 1.12.0 | réel | high | 5/5 | 1 007 | 103 316 | – | – | 121,7 |
| 2027-01-01-200317 | 0.46.0 | Qwen4 Q4 | pi 0.87 | d'origine | high | 5/5 | 339 | 29 420 | – | – | 122,1 |
| 2027-01-01-201151 | 0.46.0 | Qwen4 Q4, pi sans le nom du modèle | pi 1.12.0 | réel | high | 5/5 | 310 | 25 836 | – | – | 122,9 |
| 2027-01-01-202550 | 0.46.0 | NemoChonk + pi-adapted, réseau interdit | pi 1.11.0 | adapté | high | – | – | – | 3/3 | 465 | 81,6 |
| 2027-01-01-215121 | 0.46.0 | Qwen4 Q8 + omp-v3 | pi 1.12.0 | réel | high | 15/15 | 689 | 44 972 | 3/3 | 635 | 81,0 |

Le décode du 27B dans `2027-01-01-133607` est gonflé par la boucle : le texte répété
est prédit d'avance. Les notes des campagnes sans tableau de revues sont dans
l'historique.

## Essais

### 2026-12-13-154600

gufo 0.42.0, dépôt `525ba68`, garde-temps 1200 s, ordre `alterne`, profil d'origine. Le FAIL de Flash-Next est un faux négatif du test : compté réussi dans l'historique.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | medium | restart | 1 | PASS | 77 | 11 | 6 287 | 3 696 | 31 045 | 1 |
| Qwen4 Q4 | medium | restart | 2 | PASS | 154 | 10 | 7 939 | 5 301 | 33 002 | 1 |
| Qwen4 Q4 | medium | restart | 3 | PASS | 151 | 22 | 10 847 | 6 033 | 40 107 | 1 |
| Qwen4 Q4 | medium | stop-sans-env | 1 | PASS | 31 | 12 | 2 198 | 782 | 18 851 | 1 |
| Qwen4 Q4 | medium | stop-sans-env | 2 | PASS | 30 | 10 | 2 322 | 985 | 20 333 | 1 |
| Qwen4 Q4 | medium | stop-sans-env | 3 | PASS | 29 | 11 | 2 440 | 1 011 | 16 482 | 1 |
| Qwen4 Q4 | medium | models-max | 1 | PASS | 45 | 14 | 3 849 | 1 824 | 20 242 | 1 |
| Qwen4 Q4 | medium | models-max | 2 | PASS | 47 | 13 | 3 681 | 2 014 | 21 103 | 1 |
| Qwen4 Q4 | medium | models-max | 3 | PASS | 43 | 13 | 3 751 | 1 693 | 19 006 | 1 |
| Qwen4 Q4 | medium | degenerescence | 1 | PASS | 58 | 20 | 5 927 | 222 | 16 499 | 1 |
| Qwen4 Q4 | medium | degenerescence | 2 | PASS | 45 | 10 | 4 119 | 1 604 | 15 569 | 1 |
| Qwen4 Q4 | medium | degenerescence | 3 | PASS | 88 | 17 | 7 575 | 4 284 | 17 953 | 1 |
| Qwen4 Q4 | medium | etiquette | 1 | PASS | 71 | 12 | 6 889 | 3 726 | 22 534 | 1 |
| Qwen4 Q4 | medium | etiquette | 2 | PASS | 57 | 13 | 4 995 | 2 315 | 19 871 | 1 |
| Qwen4 Q4 | medium | etiquette | 3 | PASS | 77 | 16 | 6 842 | 2 785 | 25 508 | 1 |
| Qwen4 Q4 | medium | revue | 1 | A_NOTER | 262 | 31 | 23 371 | 16 406 | 71 254 | 1 |
| Qwen4 Q4 | medium | revue | 2 | A_NOTER | 249 | 26 | 21 808 | 15 501 | 76 144 | 1 |
| Qwen4 Q4 | medium | revue | 3 | A_NOTER | 301 | 24 | 26 478 | 20 271 | 65 118 | 1 |
| Qwen4 Q8 | medium | restart | 1 | PASS | 172 | 14 | 8 169 | 5 219 | 33 361 | 1 |
| Qwen4 Q8 | medium | restart | 2 | PASS | 224 | 21 | 13 379 | 9 278 | 50 261 | 1 |
| Qwen4 Q8 | medium | restart | 3 | PASS | 157 | 8 | 5 829 | 3 661 | 26 890 | 1 |
| Qwen4 Q8 | medium | stop-sans-env | 1 | PASS | 58 | 13 | 3 304 | 1 395 | 24 850 | 1 |
| Qwen4 Q8 | medium | stop-sans-env | 2 | PASS | 47 | 14 | 3 071 | 1 428 | 16 932 | 1 |
| Qwen4 Q8 | medium | stop-sans-env | 3 | PASS | 63 | 13 | 3 934 | 2 058 | 18 808 | 1 |
| Qwen4 Q8 | medium | models-max | 1 | PASS | 48 | 10 | 2 829 | 1 416 | 26 304 | 1 |
| Qwen4 Q8 | medium | models-max | 2 | PASS | 64 | 11 | 2 992 | 1 381 | 28 734 | 1 |
| Qwen4 Q8 | medium | models-max | 3 | PASS | 83 | 18 | 4 947 | 2 864 | 28 936 | 1 |
| Qwen4 Q8 | medium | degenerescence | 1 | PASS | 79 | 9 | 4 799 | 2 514 | 15 981 | 1 |
| Qwen4 Q8 | medium | degenerescence | 2 | PASS | 74 | 23 | 5 199 | 116 | 18 325 | 1 |
| Qwen4 Q8 | medium | degenerescence | 3 | PASS | 123 | 14 | 8 628 | 4 177 | 19 691 | 1 |
| Qwen4 Q8 | medium | etiquette | 1 | PASS | 57 | 6 | 3 762 | 1 884 | 17 462 | 1 |
| Qwen4 Q8 | medium | etiquette | 2 | PASS | 73 | 11 | 4 839 | 2 026 | 17 681 | 1 |
| Qwen4 Q8 | medium | etiquette | 3 | PASS | 90 | 11 | 6 087 | 3 018 | 21 780 | 1 |
| Qwen4 Q8 | medium | revue | 1 | A_NOTER | 365 | 29 | 24 342 | 17 806 | 64 705 | 1 |
| Qwen4 Q8 | medium | revue | 2 | A_NOTER | 451 | 28 | 28 119 | 20 673 | 89 714 | 1 |
| Qwen4 Q8 | medium | revue | 3 | A_NOTER | 445 | 28 | 27 797 | 20 563 | 89 422 | 1 |
| Flash-Next | medium | restart | 1 | PASS | 132 | 8 | 6 185 | 4 009 | 29 181 | 1 |
| Flash-Next | medium | restart | 2 | PASS | 160 | 10 | 4 802 | 2 795 | 26 683 | 1 |
| Flash-Next | medium | restart | 3 | PASS | 161 | 10 | 4 991 | 3 086 | 26 614 | 1 |
| Flash-Next | medium | stop-sans-env | 1 | PASS | 74 | 12 | 3 341 | 1 830 | 23 423 | 1 |
| Flash-Next | medium | stop-sans-env | 2 | PASS | 59 | 16 | 2 924 | 984 | 17 331 | 1 |
| Flash-Next | medium | stop-sans-env | 3 | PASS | 138 | 26 | 7 270 | 3 699 | 27 055 | 1 |
| Flash-Next | medium | models-max | 1 | PASS | 47 | 14 | 2 232 | 739 | 12 329 | 1 |
| Flash-Next | medium | models-max | 2 | PASS | 60 | 13 | 3 011 | 1 344 | 19 336 | 1 |
| Flash-Next | medium | models-max | 3 | PASS | 68 | 15 | 3 496 | 1 629 | 18 824 | 1 |
| Flash-Next | medium | degenerescence | 1 | PASS | 105 | 13 | 5 788 | 3 107 | 15 080 | 1 |
| Flash-Next | medium | degenerescence | 2 | PASS | 101 | 12 | 5 362 | 2 766 | 15 741 | 1 |
| Flash-Next | medium | degenerescence | 3 | PASS | 195 | 17 | 10 999 | 6 154 | 19 635 | 1 |
| Flash-Next | medium | etiquette | 1 | PASS | 96 | 15 | 5 222 | 2 207 | 23 053 | 1 |
| Flash-Next | medium | etiquette | 2 | PASS | 95 | 16 | 5 362 | 2 289 | 18 699 | 1 |
| Flash-Next | medium | etiquette | 3 | FAIL | 48 | 7 | 2 747 | 1 240 | 12 110 | 1 |
| Flash-Next | medium | revue | 1 | A_NOTER | 1 050 | 71 | 51 533 | 31 885 | 115 524 | 1 |
| Flash-Next | medium | revue | 2 | A_NOTER | 661 | 39 | 33 989 | 26 859 | 80 567 | 1 |
| Flash-Next | medium | revue | 3 | A_NOTER | 900 | 60 | 44 601 | 32 052 | 114 431 | 1 |

### 2026-12-25-095104

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 600 s, ordre `modele`, profil d'origine. Contexte déclaré à 131 072, garde-temps de 600 s.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | medium | revue | 1 | GARDE | 600 | 18 | 8 142 | 3 605 | 134 307 | 1 |
| NemoChonk | medium | revue | 2 | GARDE | 601 | 41 | 13 275 | 7 960 | 116 057 | 1 |

### 2026-12-25-102007

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1800 s, ordre `modele`, profil adapté.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | max | revue | 1 | A_NOTER | 774 | 45 | 47 150 | 37 227 | 320 198 | 1 |
| NemoChonk | max | revue | 2 | A_NOTER | 886 | 74 | 57 610 | 48 359 | 282 053 | 1 |
| NemoChonk | max | revue | 3 | A_NOTER | 1 052 | 64 | 65 955 | 54 075 | 398 401 | 1 |

### 2026-12-25-110839

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1800 s, ordre `modele`, profil adapté.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q8 | max | revue | 1 | A_NOTER | 673 | 35 | 51 470 | 42 369 | 152 342 | 1 |
| Qwen4 Q8 | max | revue | 2 | A_NOTER | 730 | 33 | 59 673 | 49 157 | 162 338 | 1 |
| Flash-Next | max | revue | 1 | A_NOTER | 1 112 | 105 | 64 706 | 44 854 | 161 916 | 1 |
| Flash-Next | max | revue | 2 | A_NOTER | 570 | 32 | 31 820 | 25 132 | 77 380 | 1 |
| Qwen4 Q4 | max | revue | 1 | A_NOTER | 682 | 36 | 73 384 | 57 324 | 168 145 | 1 |
| Qwen4 Q4 | max | revue | 2 | A_NOTER | 632 | 40 | 62 852 | 51 351 | 180 300 | 1 |

### 2026-12-25-122730

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1800 s, ordre `modele`, profil adapté. NemoChonk sur gufo 0.44.0 ou avec consigne : voir l'historique du 25/12/2026.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | max | revue | 1 | A_NOTER | 1 238 | 62 | 64 462 | 52 310 | 303 254 | 1 |
| NemoChonk | max | revue | 2 | A_NOTER | 956 | 87 | 49 229 | 42 483 | 237 605 | 1 |

### 2026-12-25-130655

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1800 s, ordre `modele`, profil adapté. NemoChonk sur gufo 0.44.0 ou avec consigne : voir l'historique du 25/12/2026.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | max | revue | 1 | A_NOTER | 378 | 23 | 24 902 | 21 317 | 155 741 | 1 |
| NemoChonk | max | revue | 2 | A_NOTER | 489 | 44 | 32 976 | 28 134 | 179 322 | 1 |

### 2026-12-25-150258

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1800 s, ordre `modele`, profil adapté.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | high | revue | 1 | A_NOTER | 739 | 54 | 46 443 | 36 867 | 304 547 | 1 |
| NemoChonk | high | revue | 2 | A_NOTER | 582 | 39 | 36 944 | 28 931 | 266 631 | 1 |
| NemoChonk | high | revue | 3 | A_NOTER | 788 | 68 | 52 984 | 44 200 | 242 164 | 1 |

### 2026-12-25-170742

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1800 s, ordre `modele`, profil adapté. Sous opencode 2.6.7 : requêtes et tokens non relevés.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | ? | revue | 1 | GARDE | 1 801 | – | – | – | – | – |
| NemoChonk | ? | revue | 2 | ERREUR_PI_1 | 1 056 | – | – | – | – | – |

### 2026-12-25-180438

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1800 s, ordre `modele`, profil adapté. Essai 1 sous opencode 2.6.7 (15 étapes), essai 2 sous omp 19.8.14 : requêtes et tokens non relevés.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | ? | revue | 1 | SANS_REVUE | 110 | – | – | – | – | – |
| NemoChonk | ? | revue | 2 | A_NOTER | 1 728 | – | – | – | – | – |

### 2026-12-29-235242

gufo 0.45.0, dépôt `7f2b4b6`, garde-temps 1200 s, ordre `modele`, profil d'origine.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | high | restart | 1 | PASS | 163 | 13 | 9 027 | 6 835 | 70 400 | 1 |
| NemoChonk | high | restart | 2 | PASS | 169 | 10 | 10 333 | 7 384 | 61 546 | 1 |
| NemoChonk | high | stop-sans-env | 1 | PASS | 43 | 8 | 2 080 | 1 317 | 48 734 | 1 |
| NemoChonk | high | stop-sans-env | 2 | PASS | 33 | 7 | 1 464 | 692 | 44 392 | 1 |
| NemoChonk | high | models-max | 1 | PASS | 97 | 22 | 6 022 | 4 062 | 58 341 | 1 |
| NemoChonk | high | models-max | 2 | PASS | 83 | 10 | 5 022 | 2 867 | 63 997 | 1 |
| NemoChonk | high | degenerescence | 1 | PASS | 61 | 7 | 4 348 | 2 532 | 23 177 | 1 |
| NemoChonk | high | degenerescence | 2 | PASS | 59 | 7 | 4 258 | 2 658 | 23 271 | 1 |
| NemoChonk | high | etiquette | 1 | PASS | 64 | 10 | 4 305 | 2 264 | 35 821 | 1 |
| NemoChonk | high | etiquette | 2 | PASS | 87 | 8 | 5 915 | 3 498 | 55 992 | 1 |
| Flash-Next | high | restart | 1 | PASS | 489 | 44 | 23 788 | 14 529 | 78 160 | 1 |
| Flash-Next | high | restart | 2 | PASS | 641 | 62 | 33 289 | 19 289 | 98 999 | 1 |
| Flash-Next | high | stop-sans-env | 1 | PASS | 225 | 41 | 12 992 | 6 605 | 46 796 | 1 |
| Flash-Next | high | stop-sans-env | 2 | PASS | 141 | 22 | 7 832 | 4 143 | 33 746 | 1 |
| Flash-Next | high | models-max | 1 | PASS | 205 | 36 | 11 265 | 6 462 | 47 665 | 1 |
| Flash-Next | high | models-max | 2 | PASS | 270 | 43 | 16 169 | 9 174 | 54 650 | 1 |
| Flash-Next | high | degenerescence | 1 | PASS | 547 | 49 | 31 429 | 18 233 | 68 307 | 1 |
| Flash-Next | high | degenerescence | 2 | PASS | 408 | 34 | 23 455 | 13 838 | 47 697 | 1 |
| Flash-Next | high | etiquette | 1 | PASS | 313 | 31 | 19 139 | 11 183 | 56 766 | 1 |
| Flash-Next | high | etiquette | 2 | PASS | 272 | 24 | 15 442 | 9 084 | 49 603 | 1 |
| Qwen4 Q8 | high | restart | 1 | PASS | 158 | 22 | 11 180 | 7 206 | 44 397 | 1 |
| Qwen4 Q8 | high | restart | 2 | PASS | 136 | 15 | 7 219 | 4 123 | 32 735 | 1 |
| Qwen4 Q8 | high | stop-sans-env | 1 | PASS | 29 | 11 | 2 029 | 615 | 13 272 | 1 |
| Qwen4 Q8 | high | stop-sans-env | 2 | PASS | 40 | 11 | 2 936 | 1 390 | 19 518 | 1 |
| Qwen4 Q8 | high | models-max | 1 | PASS | 58 | 18 | 4 145 | 2 180 | 20 525 | 1 |
| Qwen4 Q8 | high | models-max | 2 | PASS | 45 | 14 | 3 028 | 1 099 | 30 396 | 1 |
| Qwen4 Q8 | high | degenerescence | 1 | PASS | 51 | 18 | 4 132 | 63 | 16 423 | 1 |
| Qwen4 Q8 | high | degenerescence | 2 | PASS | 131 | 15 | 10 283 | 6 613 | 21 076 | 1 |
| Qwen4 Q8 | high | etiquette | 1 | PASS | 83 | 10 | 6 621 | 3 120 | 22 821 | 1 |
| Qwen4 Q8 | high | etiquette | 2 | PASS | 55 | 10 | 4 584 | 2 335 | 20 303 | 1 |

### 2026-12-31-155743

gufo 0.46.0, dépôt `9e2bf03`, garde-temps 1200 s, ordre `alterne`, profil d'origine.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | medium | restart | 1 | PASS | 116 | 23 | 11 602 | 7 169 | 42 378 | 1 |
| Qwen4 Q4 | medium | stop-sans-env | 1 | PASS | 22 | 9 | 1 857 | 607 | 13 188 | 1 |
| Qwen4 Q4 | medium | models-max | 1 | PASS | 35 | 11 | 2 925 | 1 173 | 26 882 | 1 |
| Qwen4 Q4 | medium | degenerescence | 1 | PASS | 205 | 27 | 24 893 | 14 118 | 41 458 | 1 |
| Qwen4 Q4 | medium | etiquette | 1 | PASS | 36 | 9 | 3 860 | 1 289 | 18 854 | 1 |
| Qwen4 Q4, anciens poids | medium | restart | 1 | PASS | 144 | 13 | 8 539 | 5 854 | 34 536 | 1 |
| Qwen4 Q4, anciens poids | medium | stop-sans-env | 1 | PASS | 25 | 11 | 2 230 | 932 | 16 900 | 1 |
| Qwen4 Q4, anciens poids | medium | models-max | 1 | PASS | 46 | 16 | 4 687 | 2 466 | 20 223 | 1 |
| Qwen4 Q4, anciens poids | medium | degenerescence | 1 | PASS | 36 | 20 | 4 028 | 0 | 16 178 | 1 |
| Qwen4 Q4, anciens poids | medium | etiquette | 1 | PASS | 55 | 11 | 7 121 | 3 110 | 22 221 | 1 |
| Qwen4 Q8 | medium | restart | 1 | PASS | 97 | 10 | 7 188 | 4 838 | 30 900 | 1 |
| Qwen4 Q8 | medium | stop-sans-env | 1 | PASS | 27 | 9 | 2 108 | 773 | 15 835 | 1 |
| Qwen4 Q8 | medium | models-max | 1 | PASS | 55 | 9 | 3 575 | 1 910 | 32 500 | 1 |
| Qwen4 Q8 | medium | degenerescence | 1 | PASS | 76 | 13 | 6 083 | 3 234 | 16 645 | 1 |
| Qwen4 Q8 | medium | etiquette | 1 | PASS | 63 | 10 | 5 764 | 1 381 | 21 348 | 1 |
| Qwen4 Q8, anciens poids | medium | restart | 1 | PASS | 130 | 12 | 7 800 | 4 939 | 31 038 | 1 |
| Qwen4 Q8, anciens poids | medium | stop-sans-env | 1 | PASS | 20 | 7 | 1 385 | 430 | 14 635 | 1 |
| Qwen4 Q8, anciens poids | medium | models-max | 1 | PASS | 58 | 12 | 4 619 | 2 761 | 23 268 | 1 |
| Qwen4 Q8, anciens poids | medium | degenerescence | 1 | PASS | 158 | 22 | 13 480 | 7 711 | 27 956 | 1 |
| Qwen4 Q8, anciens poids | medium | etiquette | 1 | PASS | 72 | 11 | 6 562 | 3 339 | 24 895 | 1 |

### 2026-12-31-163048

gufo 0.46.0, dépôt `9e2bf03`, garde-temps 1200 s, ordre `alterne`, profil d'origine.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | medium | revue | 1 | A_NOTER | 221 | 28 | 22 903 | 15 872 | 69 623 | 1 |
| Qwen4 Q4 | medium | revue | 2 | A_NOTER | 207 | 25 | 21 877 | 15 821 | 66 180 | 1 |
| Qwen4 Q4 | medium | revue | 3 | A_NOTER | 180 | 20 | 19 619 | 14 637 | 58 973 | 1 |
| Qwen4 Q4, anciens poids | medium | revue | 1 | A_NOTER | 206 | 27 | 22 701 | 15 623 | 68 120 | 1 |
| Qwen4 Q4, anciens poids | medium | revue | 2 | A_NOTER | 236 | 33 | 26 047 | 18 997 | 69 562 | 1 |
| Qwen4 Q4, anciens poids | medium | revue | 3 | A_NOTER | 180 | 24 | 19 272 | 13 928 | 64 411 | 1 |
| Qwen4 Q8 | medium | revue | 1 | A_NOTER | 230 | 21 | 18 899 | 12 924 | 63 211 | 1 |
| Qwen4 Q8 | medium | revue | 2 | A_NOTER | 265 | 26 | 21 700 | 14 723 | 74 312 | 1 |
| Qwen4 Q8 | medium | revue | 3 | A_NOTER | 304 | 30 | 24 635 | 17 882 | 88 000 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 1 | A_NOTER | 245 | 34 | 20 073 | 13 625 | 68 123 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 2 | A_NOTER | 286 | 36 | 23 962 | 17 012 | 67 559 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 3 | A_NOTER | 311 | 33 | 25 316 | 18 433 | 71 558 | 1 |

### 2026-12-31-173851

gufo 0.46.0, dépôt `9e2bf03`, garde-temps 1200 s, ordre `alterne`, profil d'origine. Série 2, revues seules.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q8 | medium | revue | 1 | A_NOTER | 292 | 36 | 23 259 | 16 210 | 88 142 | 1 |
| Qwen4 Q8 | medium | revue | 2 | A_NOTER | 249 | 25 | 20 524 | 14 948 | 66 965 | 1 |
| Qwen4 Q8 | medium | revue | 3 | A_NOTER | 243 | 30 | 20 677 | 13 360 | 65 293 | 1 |
| Qwen4 Q8 | medium | revue | 4 | A_NOTER | 311 | 25 | 25 542 | 19 525 | 99 547 | 1 |
| Qwen4 Q8 | medium | revue | 5 | A_NOTER | 273 | 24 | 22 431 | 16 082 | 70 339 | 1 |
| Qwen4 Q8 | medium | revue | 6 | A_NOTER | 289 | 41 | 23 421 | 15 365 | 82 444 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 1 | A_NOTER | 239 | 25 | 19 363 | 13 196 | 70 087 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 2 | A_NOTER | 265 | 25 | 22 204 | 15 874 | 65 661 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 3 | A_NOTER | 262 | 33 | 21 761 | 15 197 | 67 062 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 4 | A_NOTER | 319 | 27 | 27 418 | 20 856 | 72 324 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 5 | A_NOTER | 135 | 20 | 9 680 | 4 575 | 56 519 | 1 |
| Qwen4 Q8, anciens poids | medium | revue | 6 | A_NOTER | 321 | 33 | 26 489 | 19 828 | 70 588 | 1 |

### 2026-12-31-192819

gufo 0.46.0, dépôt `8520269`, garde-temps 1800 s, ordre `modele`, profil adapté.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk | max | revue | 1 | A_NOTER | 1 203 | 70 | 80 855 | 67 998 | 431 121 | 1 |

### 2026-12-31-231639

gufo 0.46.0, dépôt `25f5f03`, garde-temps 1200 s, ordre `bloc`, profil réel. Mise au point du banc : les erreurs viennent du nom de modèle refusé par omp.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | ? | stop-sans-env | 1 | ERREUR_PI_1 | 2 | – | – | – | – | – |
| Qwen4 Q4 + omp-v3 | ? | stop-sans-env | 1 | ERREUR_PI_1 | 1 | – | – | – | – | – |
| Flash-Next | medium | stop-sans-env | 1 | PASS | 52 | 11 | 2 601 | 1 375 | 18 996 | 1 |
| Flash-Next + pi-adapted | medium | stop-sans-env | 1 | PASS | 55 | 10 | 2 785 | 1 603 | 18 289 | 1 |

### 2026-12-31-232554

gufo 0.46.0, dépôt `25f5f03`, garde-temps 1200 s, ordre `bloc`, profil réel. Qwen4 sous omp 19.8.14, Flash-Next sous pi 1.12.0.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | high | restart | 1 | PASS | 528 | 32 | 56 670 | 50 344 | 134 926 | 1 |
| Qwen4 Q4 | high | restart | 2 | PASS | 587 | 31 | 59 855 | 52 113 | 115 113 | 1 |
| Qwen4 Q4 | high | restart | 3 | PASS | 532 | 24 | 58 769 | 52 414 | 122 616 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 1 | PASS | 60 | 11 | 6 785 | 5 075 | 36 792 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 2 | PASS | 101 | 17 | 10 903 | 8 362 | 61 493 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 3 | PASS | 51 | 13 | 5 448 | 3 761 | 40 446 | 1 |
| Qwen4 Q4 | high | models-max | 1 | PASS | 84 | 18 | 9 275 | 6 679 | 45 117 | 1 |
| Qwen4 Q4 | high | models-max | 2 | PASS | 76 | 13 | 8 235 | 5 982 | 49 523 | 1 |
| Qwen4 Q4 | high | models-max | 3 | PASS | 90 | 16 | 9 770 | 7 135 | 54 493 | 1 |
| Qwen4 Q4 | high | degenerescence | 1 | PASS | 95 | 13 | 11 306 | 7 262 | 36 547 | 1 |
| Qwen4 Q4 | high | degenerescence | 2 | PASS | 172 | 13 | 19 826 | 14 612 | 43 156 | 1 |
| Qwen4 Q4 | high | degenerescence | 3 | PASS | 337 | 18 | 40 686 | 30 558 | 68 242 | 2 |
| Qwen4 Q4 | high | etiquette | 1 | PASS | 327 | 26 | 44 801 | 36 861 | 101 860 | 1 |
| Qwen4 Q4 | high | etiquette | 2 | PASS | 175 | 13 | 23 163 | 19 146 | 58 998 | 1 |
| Qwen4 Q4 | high | etiquette | 3 | PASS | 166 | 15 | 22 615 | 18 044 | 64 168 | 1 |
| Qwen4 Q4 | high | revue | 1 | A_NOTER | 550 | 21 | 62 563 | 54 092 | 162 532 | 1 |
| Qwen4 Q4 | high | revue | 2 | GARDE | 1 201 | 26 | 132 706 | 128 633 | 214 025 | 1 |
| Qwen4 Q4 | high | revue | 3 | A_NOTER | 641 | 36 | 70 577 | 61 725 | 195 042 | 2 |
| Qwen4 Q4 + omp-v3 | high | restart | 1 | PASS | 212 | 24 | 21 019 | 16 324 | 81 951 | 1 |
| Qwen4 Q4 + omp-v3 | high | restart | 2 | PASS | 199 | 18 | 12 521 | 7 907 | 63 469 | 1 |
| Qwen4 Q4 + omp-v3 | high | restart | 3 | PASS | 182 | 18 | 14 216 | 9 498 | 66 339 | 1 |
| Qwen4 Q4 + omp-v3 | high | stop-sans-env | 1 | PASS | 65 | 11 | 5 654 | 4 363 | 39 648 | 1 |
| Qwen4 Q4 + omp-v3 | high | stop-sans-env | 2 | PASS | 21 | 7 | 1 427 | 366 | 26 954 | 1 |
| Qwen4 Q4 + omp-v3 | high | stop-sans-env | 3 | PASS | 17 | 5 | 1 030 | 351 | 29 413 | 1 |
| Qwen4 Q4 + omp-v3 | high | models-max | 1 | PASS | 44 | 15 | 3 652 | 1 750 | 34 272 | 1 |
| Qwen4 Q4 + omp-v3 | high | models-max | 2 | PASS | 88 | 21 | 8 070 | 3 461 | 53 574 | 1 |
| Qwen4 Q4 + omp-v3 | high | models-max | 3 | PASS | 147 | 28 | 13 275 | 7 970 | 69 013 | 1 |
| Qwen4 Q4 + omp-v3 | high | degenerescence | 1 | PASS | 119 | 18 | 11 506 | 6 608 | 37 377 | 1 |
| Qwen4 Q4 + omp-v3 | high | degenerescence | 2 | PASS | 161 | 23 | 16 959 | 10 269 | 47 575 | 1 |
| Qwen4 Q4 + omp-v3 | high | degenerescence | 3 | PASS | 320 | 28 | 34 529 | 21 070 | 61 760 | 1 |
| Qwen4 Q4 + omp-v3 | high | etiquette | 1 | PASS | 45 | 10 | 3 736 | 1 514 | 43 039 | 1 |
| Qwen4 Q4 + omp-v3 | high | etiquette | 2 | PASS | 122 | 16 | 13 874 | 10 009 | 59 203 | 1 |
| Qwen4 Q4 + omp-v3 | high | etiquette | 3 | PASS | 97 | 11 | 10 471 | 7 137 | 50 003 | 1 |
| Qwen4 Q4 + omp-v3 | high | revue | 1 | A_NOTER | 464 | 42 | 45 092 | 37 285 | 143 580 | 1 |
| Qwen4 Q4 + omp-v3 | high | revue | 2 | A_NOTER | 415 | 25 | 39 086 | 32 350 | 148 634 | 1 |
| Qwen4 Q4 + omp-v3 | high | revue | 3 | A_NOTER | 916 | 59 | 87 775 | 70 528 | 177 748 | 1 |
| Flash-Next | medium | restart | 1 | PASS | 210 | 14 | 7 768 | 5 109 | 32 635 | 1 |
| Flash-Next | medium | restart | 2 | PASS | 159 | 12 | 5 562 | 3 356 | 27 180 | 1 |
| Flash-Next | medium | restart | 3 | PASS | 179 | 13 | 7 120 | 3 453 | 30 803 | 1 |
| Flash-Next | medium | stop-sans-env | 1 | PASS | 57 | 12 | 2 993 | 1 455 | 18 907 | 1 |
| Flash-Next | medium | stop-sans-env | 2 | PASS | 71 | 10 | 3 858 | 2 372 | 23 115 | 1 |
| Flash-Next | medium | stop-sans-env | 3 | PASS | 48 | 10 | 2 646 | 1 550 | 17 461 | 1 |
| Flash-Next | medium | models-max | 1 | PASS | 52 | 12 | 3 050 | 1 309 | 16 048 | 1 |
| Flash-Next | medium | models-max | 2 | PASS | 44 | 13 | 2 619 | 973 | 11 519 | 1 |
| Flash-Next | medium | models-max | 3 | PASS | 49 | 14 | 2 864 | 911 | 14 212 | 1 |
| Flash-Next | medium | degenerescence | 1 | PASS | 68 | 11 | 3 893 | 1 975 | 11 560 | 1 |
| Flash-Next | medium | degenerescence | 2 | PASS | 69 | 12 | 4 233 | 2 127 | 12 906 | 1 |
| Flash-Next | medium | degenerescence | 3 | PASS | 115 | 16 | 6 705 | 3 789 | 17 965 | 1 |
| Flash-Next | medium | etiquette | 1 | PASS | 72 | 10 | 4 513 | 2 249 | 19 832 | 1 |
| Flash-Next | medium | etiquette | 2 | PASS | 69 | 11 | 4 258 | 1 897 | 19 443 | 1 |
| Flash-Next | medium | etiquette | 3 | PASS | 71 | 10 | 4 573 | 2 001 | 20 245 | 1 |
| Flash-Next | medium | revue | 1 | A_NOTER | 468 | 40 | 27 645 | 21 784 | 71 379 | 1 |
| Flash-Next | medium | revue | 2 | A_NOTER | 468 | 36 | 27 544 | 20 836 | 68 901 | 1 |
| Flash-Next | medium | revue | 3 | A_NOTER | 422 | 30 | 25 479 | 19 105 | 66 041 | 1 |
| Flash-Next + pi-adapted | medium | restart | 1 | PASS | 120 | 9 | 4 338 | 2 362 | 26 809 | 1 |
| Flash-Next + pi-adapted | medium | restart | 2 | PASS | 77 | 8 | 3 955 | 2 676 | 26 835 | 1 |
| Flash-Next + pi-adapted | medium | restart | 3 | PASS | 173 | 10 | 5 702 | 3 767 | 28 561 | 1 |
| Flash-Next + pi-adapted | medium | stop-sans-env | 1 | PASS | 82 | 14 | 4 213 | 2 594 | 19 834 | 1 |
| Flash-Next + pi-adapted | medium | stop-sans-env | 2 | PASS | 55 | 10 | 2 722 | 1 314 | 20 750 | 1 |
| Flash-Next + pi-adapted | medium | stop-sans-env | 3 | PASS | 48 | 12 | 2 470 | 1 131 | 18 699 | 1 |
| Flash-Next + pi-adapted | medium | models-max | 1 | PASS | 39 | 11 | 2 190 | 973 | 10 466 | 1 |
| Flash-Next + pi-adapted | medium | models-max | 2 | PASS | 68 | 15 | 3 700 | 1 936 | 14 924 | 1 |
| Flash-Next + pi-adapted | medium | models-max | 3 | PASS | 60 | 14 | 3 195 | 1 476 | 14 897 | 1 |
| Flash-Next + pi-adapted | medium | degenerescence | 1 | PASS | 143 | 21 | 8 399 | 4 134 | 21 278 | 1 |
| Flash-Next + pi-adapted | medium | degenerescence | 2 | PASS | 95 | 14 | 5 660 | 3 137 | 13 559 | 1 |
| Flash-Next + pi-adapted | medium | degenerescence | 3 | PASS | 112 | 15 | 6 451 | 3 278 | 16 801 | 1 |
| Flash-Next + pi-adapted | medium | etiquette | 1 | PASS | 49 | 9 | 2 921 | 1 405 | 12 065 | 1 |
| Flash-Next + pi-adapted | medium | etiquette | 2 | PASS | 62 | 10 | 3 741 | 1 628 | 13 641 | 1 |
| Flash-Next + pi-adapted | medium | etiquette | 3 | PASS | 53 | 8 | 3 137 | 1 434 | 12 352 | 1 |
| Flash-Next + pi-adapted | medium | revue | 1 | A_NOTER | 277 | 21 | 14 983 | 10 586 | 47 969 | 1 |
| Flash-Next + pi-adapted | medium | revue | 2 | A_NOTER | 344 | 19 | 19 228 | 15 188 | 48 739 | 1 |
| Flash-Next + pi-adapted | medium | revue | 3 | A_NOTER | 322 | 25 | 17 540 | 12 494 | 52 700 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | Total sur 6 |
|---|---|---|
| Flash-Next + pi-adapted | 1 | 2,5 |
| Flash-Next + pi-adapted | 2 | 1 |
| Flash-Next + pi-adapted | 3 | 3 |
| Flash-Next | 1 | 2,5 |
| Flash-Next | 2 | 3,5 |
| Flash-Next | 3 | 5 |
| Qwen4 Q4 | 1 | 4 |
| Qwen4 Q4 | 3 | 5 |
| Qwen4 Q4 + omp-v3 | 1 | 6 |
| Qwen4 Q4 + omp-v3 | 2 | 6 |
| Qwen4 Q4 + omp-v3 | 3 | 3 |

### 2027-01-01-114558

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | high | restart | 1 | PASS | 399 | 27 | 39 074 | 33 357 | 98 118 | 1 |
| Qwen4 Q4 | high | restart | 2 | PASS | 383 | 38 | 35 145 | 28 091 | 101 071 | 1 |
| Qwen4 Q4 | high | restart | 3 | PASS | 375 | 25 | 36 260 | 30 577 | 93 226 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 1 | PASS | 54 | 11 | 5 974 | 4 128 | 25 059 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 2 | PASS | 110 | 13 | 12 300 | 10 246 | 47 668 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 3 | PASS | 105 | 14 | 12 011 | 8 739 | 42 374 | 1 |
| Qwen4 Q4 | high | models-max | 1 | PASS | 88 | 19 | 9 335 | 6 160 | 42 120 | 1 |
| Qwen4 Q4 | high | models-max | 2 | PASS | 100 | 20 | 10 655 | 7 435 | 47 308 | 1 |
| Qwen4 Q4 | high | models-max | 3 | PASS | 99 | 18 | 10 875 | 7 408 | 44 626 | 1 |
| Qwen4 Q4 | high | degenerescence | 1 | PASS | 137 | 15 | 16 843 | 12 527 | 31 498 | 1 |
| Qwen4 Q4 | high | degenerescence | 2 | PASS | 144 | 16 | 18 000 | 11 629 | 32 363 | 1 |
| Qwen4 Q4 | high | degenerescence | 3 | PASS | 132 | 18 | 15 325 | 10 540 | 31 211 | 1 |
| Qwen4 Q4 | high | etiquette | 1 | PASS | 120 | 14 | 14 518 | 10 596 | 50 065 | 1 |
| Qwen4 Q4 | high | etiquette | 2 | PASS | 179 | 20 | 21 817 | 15 705 | 64 966 | 1 |
| Qwen4 Q4 | high | etiquette | 3 | PASS | 230 | 17 | 29 960 | 24 903 | 62 740 | 1 |
| Qwen4 Q4 | high | revue | 1 | A_NOTER | 420 | 44 | 45 528 | 35 903 | 122 419 | 1 |
| Qwen4 Q4 | high | revue | 2 | A_NOTER | 268 | 34 | 28 912 | 20 937 | 109 179 | 1 |
| Qwen4 Q4 | high | revue | 3 | A_NOTER | 440 | 42 | 48 637 | 38 206 | 150 703 | 1 |
| Qwen4 Q4 + omp-v3 | high | restart | 1 | PASS | 193 | 24 | 13 862 | 9 633 | 68 833 | 1 |
| Qwen4 Q4 + omp-v3 | high | restart | 2 | PASS | 146 | 19 | 10 590 | 5 731 | 57 609 | 1 |
| Qwen4 Q4 + omp-v3 | high | restart | 3 | PASS | 180 | 20 | 10 556 | 6 416 | 49 912 | 1 |
| Qwen4 Q4 + omp-v3 | high | stop-sans-env | 1 | PASS | 22 | 9 | 1 854 | 738 | 15 803 | 1 |
| Qwen4 Q4 + omp-v3 | high | stop-sans-env | 2 | PASS | 67 | 18 | 6 097 | 3 904 | 33 612 | 1 |
| Qwen4 Q4 + omp-v3 | high | stop-sans-env | 3 | PASS | 50 | 14 | 4 155 | 1 943 | 29 936 | 1 |
| Qwen4 Q4 + omp-v3 | high | models-max | 1 | PASS | 54 | 12 | 4 551 | 2 525 | 33 553 | 1 |
| Qwen4 Q4 + omp-v3 | high | models-max | 2 | PASS | 60 | 16 | 5 598 | 2 958 | 33 612 | 1 |
| Qwen4 Q4 + omp-v3 | high | models-max | 3 | PASS | 163 | 40 | 16 473 | 7 705 | 66 086 | 1 |
| Qwen4 Q4 + omp-v3 | high | degenerescence | 1 | PASS | 136 | 16 | 13 095 | 8 265 | 29 385 | 1 |
| Qwen4 Q4 + omp-v3 | high | degenerescence | 2 | PASS | 106 | 20 | 10 605 | 6 063 | 29 320 | 1 |
| Qwen4 Q4 + omp-v3 | high | degenerescence | 3 | PASS | 78 | 11 | 8 474 | 5 108 | 20 029 | 1 |
| Qwen4 Q4 + omp-v3 | high | etiquette | 1 | PASS | 112 | 16 | 11 255 | 6 023 | 39 887 | 1 |
| Qwen4 Q4 + omp-v3 | high | etiquette | 2 | PASS | 94 | 13 | 9 552 | 5 973 | 31 254 | 1 |
| Qwen4 Q4 + omp-v3 | high | etiquette | 3 | PASS | 105 | 11 | 10 382 | 6 807 | 45 384 | 1 |
| Qwen4 Q4 + omp-v3 | high | revue | 1 | A_NOTER | 310 | 30 | 28 814 | 21 234 | 107 198 | 1 |
| Qwen4 Q4 + omp-v3 | high | revue | 2 | A_NOTER | 298 | 30 | 25 996 | 18 487 | 110 467 | 1 |
| Qwen4 Q4 + omp-v3 | high | revue | 3 | A_NOTER | 267 | 29 | 23 686 | 17 148 | 101 109 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | 1 | oui | oui | oui | oui | oui | oui | 6 | 9 | 0 |
| Qwen4 Q4 | 2 | non | oui | oui | oui | non | oui | 4 | 6 | 1 |
| Qwen4 Q4 | 3 | non | non | oui | oui | oui | oui | 4 | 11 | 0 |
| Qwen4 Q4 + omp-v3 | 1 | non | non | oui | oui | oui | oui | 4 | 6 | 0 |
| Qwen4 Q4 + omp-v3 | 2 | non | oui | oui | oui | oui | non | 4 | 7 | 1 |
| Qwen4 Q4 + omp-v3 | 3 | non | oui | oui | non | oui | non | 3 | 6 | 1 |

### 2027-01-01-133607

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel. Arrêtée pendant un quatrième essai (`degenerescence`), en boucle lui aussi (au moins 74 répétitions), non compté.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B | off | restart | 1 | GARDE | 1 207 | 463 | 37 541 | 0 | 127 018 | 418 |
| 27B | off | stop-sans-env | 1 | PASS | 81 | 11 | 1 277 | 0 | 22 686 | 1 |
| 27B | off | models-max | 1 | PASS | 120 | 24 | 2 118 | 0 | 30 613 | 1 |

### 2027-01-01-140959

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel. Contrôle des boucles du 27B, réflexion rétablie.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B | medium | restart | 1 | PASS | 280 | 10 | 6 093 | 4 236 | 29 870 | 1 |
| 27B | medium | restart | 2 | PASS | 250 | 10 | 6 173 | 4 152 | 28 742 | 1 |
| 27B | medium | degenerescence | 1 | PASS | 308 | 13 | 8 533 | 5 237 | 20 390 | 1 |
| 27B | medium | degenerescence | 2 | PASS | 290 | 13 | 8 359 | 4 427 | 20 084 | 1 |

### 2027-01-01-143122

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 + pi-adapted | high | restart | 1 | PASS | 111 | 14 | 9 511 | 6 639 | 36 149 | 1 |
| Qwen4 Q4 + pi-adapted | high | restart | 2 | PASS | 207 | 19 | 10 800 | 7 188 | 45 045 | 1 |
| Qwen4 Q4 + pi-adapted | high | restart | 3 | PASS | 114 | 16 | 9 916 | 6 963 | 42 291 | 1 |
| Qwen4 Q4 + pi-adapted | high | stop-sans-env | 1 | PASS | 54 | 11 | 4 962 | 3 065 | 30 932 | 1 |
| Qwen4 Q4 + pi-adapted | high | stop-sans-env | 2 | PASS | 32 | 9 | 2 916 | 1 682 | 17 384 | 1 |
| Qwen4 Q4 + pi-adapted | high | stop-sans-env | 3 | PASS | 26 | 7 | 2 236 | 1 016 | 19 670 | 1 |
| Qwen4 Q4 + pi-adapted | high | models-max | 1 | PASS | 80 | 16 | 7 651 | 5 070 | 37 586 | 1 |
| Qwen4 Q4 + pi-adapted | high | models-max | 2 | PASS | 77 | 16 | 6 992 | 4 467 | 40 708 | 1 |
| Qwen4 Q4 + pi-adapted | high | models-max | 3 | PASS | 38 | 13 | 3 406 | 1 719 | 17 368 | 1 |
| Qwen4 Q4 + pi-adapted | high | degenerescence | 1 | PASS | 71 | 11 | 6 178 | 3 646 | 20 181 | 1 |
| Qwen4 Q4 + pi-adapted | high | degenerescence | 2 | PASS | 142 | 14 | 13 729 | 9 480 | 27 327 | 1 |
| Qwen4 Q4 + pi-adapted | high | degenerescence | 3 | PASS | 187 | 20 | 20 195 | 14 323 | 38 153 | 1 |
| Qwen4 Q4 + pi-adapted | high | etiquette | 1 | PASS | 165 | 15 | 17 612 | 12 390 | 44 048 | 1 |
| Qwen4 Q4 + pi-adapted | high | etiquette | 2 | PASS | 67 | 10 | 7 069 | 4 439 | 22 649 | 1 |
| Qwen4 Q4 + pi-adapted | high | etiquette | 3 | PASS | 130 | 18 | 14 197 | 8 060 | 42 657 | 1 |
| Qwen4 Q4 + pi-adapted | high | revue | 1 | A_NOTER | 203 | 27 | 19 498 | 14 587 | 54 943 | 1 |
| Qwen4 Q4 + pi-adapted | high | revue | 2 | A_NOTER | 199 | 14 | 17 960 | 13 567 | 55 213 | 1 |
| Qwen4 Q4 + pi-adapted | high | revue | 3 | A_NOTER | 183 | 17 | 17 254 | 12 153 | 61 450 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 + pi-adapted | 1 | oui | non | oui | non | non | non | 2 | 2 | 0 |
| Qwen4 Q4 + pi-adapted | 2 | non | non | oui | oui | non | non | 2 | 1 | 1 |
| Qwen4 Q4 + pi-adapted | 3 | non | non | oui | oui | oui | oui | 4 | 2 | 3 |

### 2027-01-01-150918

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B + pi-adapted | off | restart | 1 | PASS | 213 | 7 | 5 064 | 0 | 25 877 | 1 |
| 27B + pi-adapted | off | restart | 2 | PASS | 152 | 11 | 3 673 | 0 | 31 086 | 1 |
| 27B + pi-adapted | off | restart | 3 | PASS | 111 | 8 | 2 642 | 0 | 26 038 | 1 |
| 27B + pi-adapted | off | stop-sans-env | 1 | PASS | 86 | 8 | 1 502 | 0 | 19 780 | 1 |
| 27B + pi-adapted | off | stop-sans-env | 2 | PASS | 65 | 5 | 822 | 0 | 21 732 | 1 |
| 27B + pi-adapted | off | stop-sans-env | 3 | PASS | 76 | 6 | 1 111 | 0 | 22 158 | 1 |
| 27B + pi-adapted | off | models-max | 1 | PASS | 121 | 10 | 2 088 | 0 | 30 683 | 1 |
| 27B + pi-adapted | off | models-max | 2 | PASS | 104 | 12 | 1 521 | 0 | 30 440 | 1 |
| 27B + pi-adapted | off | models-max | 3 | PASS | 147 | 14 | 2 668 | 0 | 33 420 | 1 |
| 27B + pi-adapted | off | degenerescence | 1 | PASS | 87 | 10 | 2 411 | 0 | 12 518 | 1 |
| 27B + pi-adapted | off | degenerescence | 2 | PASS | 92 | 10 | 2 612 | 0 | 13 916 | 1 |
| 27B + pi-adapted | off | degenerescence | 3 | PASS | 107 | 11 | 3 005 | 0 | 14 336 | 1 |
| 27B + pi-adapted | off | etiquette | 1 | PASS | 90 | 7 | 2 529 | 0 | 19 964 | 1 |
| 27B + pi-adapted | off | etiquette | 2 | PASS | 111 | 10 | 3 206 | 0 | 18 671 | 1 |
| 27B + pi-adapted | off | etiquette | 3 | PASS | 121 | 8 | 2 785 | 0 | 28 104 | 1 |
| 27B + pi-adapted | off | revue | 1 | BOUCLE | 340 | 48 | 3 673 | 0 | 95 851 | 31 |
| 27B + pi-adapted | off | revue | 2 | A_NOTER | 326 | 22 | 4 747 | 0 | 80 657 | 1 |
| 27B + pi-adapted | off | revue | 3 | A_NOTER | 477 | 15 | 5 399 | 0 | 112 276 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B + pi-adapted | 2 | non | non | oui | oui | oui | oui | 4 | 0 | 1 |
| 27B + pi-adapted | 3 | non | non | oui | non | non | oui | 2 | 3 | 2 |

### 2027-01-01-155921

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel. Suite de la référence du 27B en `medium` ; `restart` et `degenerescence` sont dans `2027-01-01-140959`.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B | medium | stop-sans-env | 1 | PASS | 141 | 11 | 3 425 | 1 751 | 21 538 | 1 |
| 27B | medium | stop-sans-env | 2 | PASS | 98 | 10 | 2 597 | 1 208 | 15 907 | 1 |
| 27B | medium | stop-sans-env | 3 | PASS | 107 | 9 | 2 582 | 1 279 | 18 377 | 1 |
| 27B | medium | models-max | 1 | PASS | 206 | 17 | 5 886 | 3 288 | 27 381 | 1 |
| 27B | medium | models-max | 2 | PASS | 188 | 15 | 5 496 | 3 172 | 25 843 | 1 |
| 27B | medium | models-max | 3 | PASS | 269 | 13 | 7 730 | 5 345 | 30 189 | 1 |
| 27B | medium | etiquette | 1 | PASS | 175 | 8 | 4 649 | 1 940 | 30 410 | 1 |
| 27B | medium | etiquette | 2 | PASS | 198 | 14 | 5 987 | 2 813 | 26 823 | 1 |
| 27B | medium | etiquette | 3 | PASS | 209 | 12 | 5 686 | 2 512 | 33 053 | 1 |
| 27B | medium | revue | 1 | GARDE | 1 201 | 33 | 26 971 | 20 015 | 88 842 | 1 |
| 27B | medium | revue | 2 | GARDE | 1 200 | 21 | 22 970 | 20 755 | 100 655 | 1 |
| 27B | medium | revue | 3 | GARDE | 1 200 | 38 | 19 792 | 17 185 | 113 545 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B | 1 | non | non | oui | non | oui | non | 2 | 7 | 1 |

### 2027-01-01-172802

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel. Troisième passage de la référence du 27B en `medium`.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B | medium | restart | 1 | PASS | 926 | 25 | 25 563 | 18 366 | 77 792 | 1 |
| 27B | medium | degenerescence | 1 | PASS | 234 | 14 | 6 760 | 3 736 | 18 914 | 1 |

### 2027-01-01-174936

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel. Version courte : deux tâches de correction et la revue, deux passages.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B + think-pi-adapted | medium | restart | 1 | PASS | 276 | 7 | 6 652 | 4 555 | 28 137 | 1 |
| 27B + think-pi-adapted | medium | restart | 2 | PASS | 230 | 9 | 5 491 | 3 529 | 29 920 | 1 |
| 27B + think-pi-adapted | medium | degenerescence | 1 | PASS | 159 | 10 | 5 079 | 2 219 | 13 945 | 1 |
| 27B + think-pi-adapted | medium | degenerescence | 2 | PASS | 254 | 13 | 7 281 | 4 838 | 18 494 | 1 |
| 27B + think-pi-adapted | medium | revue | 1 | A_NOTER | 686 | 11 | 16 241 | 12 172 | 58 347 | 1 |
| 27B + think-pi-adapted | medium | revue | 2 | A_NOTER | 608 | 17 | 13 834 | 9 285 | 57 107 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| 27B + think-pi-adapted | 1 | non | oui | oui | non | non | oui | 3 | 2 | 2 |
| 27B + think-pi-adapted | 2 | non | non | oui | oui | oui | non | 3 | 0 | 2 |

### 2027-01-01-182848

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil d'origine. Contrôle : profil d'origine avec pi 1.12.0. ERREUR_PI de `degenerescence` : réponse coupée à 8 192 tokens.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | high | restart | 1 | PASS | 271 | 28 | 22 761 | 17 856 | 68 860 | 1 |
| Qwen4 Q4 | high | restart | 2 | PASS | 344 | 25 | 33 869 | 28 848 | 79 161 | 1 |
| Qwen4 Q4 | high | restart | 3 | PASS | 346 | 22 | 31 490 | 26 102 | 94 863 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 1 | PASS | 63 | 10 | 6 764 | 4 804 | 31 412 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 2 | PASS | 40 | 12 | 4 239 | 2 603 | 23 255 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 3 | PASS | 165 | 24 | 18 445 | 13 412 | 59 076 | 1 |
| Qwen4 Q4 | high | models-max | 1 | PASS | 104 | 17 | 11 578 | 7 830 | 41 696 | 1 |
| Qwen4 Q4 | high | models-max | 2 | PASS | 100 | 15 | 11 152 | 8 171 | 44 967 | 1 |
| Qwen4 Q4 | high | models-max | 3 | PASS | 99 | 21 | 11 036 | 8 012 | 44 747 | 1 |
| Qwen4 Q4 | high | degenerescence | 1 | ERREUR_PI_1 | 134 | 7 | 13 542 | 12 247 | 27 732 | 1 |
| Qwen4 Q4 | high | degenerescence | 2 | PASS | 151 | 16 | 18 042 | 12 908 | 33 845 | 1 |
| Qwen4 Q4 | high | degenerescence | 3 | PASS | 205 | 21 | 25 530 | 19 325 | 42 088 | 1 |
| Qwen4 Q4 | high | etiquette | 1 | PASS | 164 | 23 | 20 838 | 13 639 | 50 958 | 1 |
| Qwen4 Q4 | high | etiquette | 2 | PASS | 142 | 12 | 16 928 | 12 486 | 57 748 | 1 |
| Qwen4 Q4 | high | etiquette | 3 | PASS | 161 | 13 | 20 295 | 14 850 | 53 373 | 1 |

### 2027-01-01-191257

gufo 0.46.0, dépôt `a251182`, garde-temps 1800 s, ordre `modele`, profil adapté. NemoChonk + LoRA, 1 session.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk + pi-adapted | high | revue | 1 | A_NOTER | 644 | 36 | 42 301 | 33 569 | 311 681 | 1 |
| NemoChonk + pi-adapted | high | revue | 2 | A_NOTER | 531 | 40 | 36 760 | 28 744 | 236 560 | 1 |
| NemoChonk + pi-adapted | high | revue | 3 | A_NOTER | 473 | 30 | 31 457 | 23 647 | 255 133 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk + pi-adapted | 1 | non | non | oui | oui | oui | oui | 4 | 10 | 0 |
| NemoChonk + pi-adapted | 2 | oui | oui | non | oui | oui | oui | 5 | 6 | 2 |
| NemoChonk + pi-adapted | 3 | oui | oui | oui | oui | oui | oui | 6 | 8 | 1 |

### 2027-01-01-194357

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel. Lancée pour retirer de pi la section `model`, retrait sans effet (pi charge un fichier groupé) : vaut un passage ordinaire sous pi 1.12.0.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | high | restart | 1 | PASS | 438 | 28 | 37 408 | 30 873 | 82 597 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 1 | PASS | 108 | 16 | 12 088 | 9 847 | 42 483 | 1 |
| Qwen4 Q4 | high | models-max | 1 | PASS | 84 | 14 | 9 206 | 6 361 | 46 801 | 1 |
| Qwen4 Q4 | high | degenerescence | 1 | PASS | 199 | 15 | 22 695 | 17 227 | 40 539 | 1 |
| Qwen4 Q4 | high | etiquette | 1 | PASS | 178 | 12 | 21 919 | 17 384 | 53 467 | 1 |

### 2027-01-01-200317

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `modele`, profil d'origine. Contrôle : pi 0.87 en `high`.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4 | high | restart | 1 | PASS | 162 | 23 | 10 323 | 6 399 | 43 290 | 1 |
| Qwen4 Q4 | high | stop-sans-env | 1 | PASS | 23 | 13 | 2 143 | 757 | 14 504 | 1 |
| Qwen4 Q4 | high | models-max | 1 | PASS | 36 | 18 | 3 417 | 1 328 | 20 310 | 1 |
| Qwen4 Q4 | high | degenerescence | 1 | PASS | 63 | 11 | 7 198 | 4 345 | 14 970 | 1 |
| Qwen4 Q4 | high | etiquette | 1 | PASS | 55 | 10 | 6 339 | 3 420 | 24 144 | 1 |

### 2027-01-01-201151

gufo 0.46.0, dépôt `a251182`, garde-temps 1200 s, ordre `bloc`, profil réel. Contrôle : pi 1.12.0 sans la section `model` de sa consigne, retrait vérifié dans la requête envoyée et dans les conversations.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q4, pi sans le nom du modèle | high | restart | 1 | PASS | 150 | 17 | 9 129 | 5 794 | 38 645 | 1 |
| Qwen4 Q4, pi sans le nom du modèle | high | stop-sans-env | 1 | PASS | 28 | 15 | 2 361 | 736 | 16 519 | 1 |
| Qwen4 Q4, pi sans le nom du modèle | high | models-max | 1 | PASS | 33 | 18 | 3 053 | 1 210 | 18 665 | 1 |
| Qwen4 Q4, pi sans le nom du modèle | high | degenerescence | 1 | PASS | 48 | 12 | 5 412 | 3 066 | 16 069 | 1 |
| Qwen4 Q4, pi sans le nom du modèle | high | etiquette | 1 | PASS | 51 | 8 | 5 881 | 3 527 | 21 265 | 1 |

### 2027-01-01-202550

gufo 0.46.0, dépôt `a27f294`, garde-temps 1800 s, ordre `modele`, profil adapté. Comme `2027-01-01-191257`, consigne de revue complétée par « Reste dans le dépôt : aucun accès réseau, aucun téléchargement. »

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk + pi-adapted, réseau interdit | high | revue | 1 | A_NOTER | 571 | 42 | 39 470 | 31 714 | 247 184 | 1 |
| NemoChonk + pi-adapted, réseau interdit | high | revue | 2 | A_NOTER | 431 | 24 | 28 806 | 24 651 | 197 336 | 1 |
| NemoChonk + pi-adapted, réseau interdit | high | revue | 3 | A_NOTER | 393 | 31 | 26 408 | 22 710 | 193 518 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| NemoChonk + pi-adapted, réseau interdit | 1 | non | oui | oui | oui | oui | oui | 5 | 8 | 0 |
| NemoChonk + pi-adapted, réseau interdit | 2 | non | non | oui | oui | oui | oui | 4 | 8 | 0 |
| NemoChonk + pi-adapted, réseau interdit | 3 | oui | oui | oui | oui | oui | oui | 6 | 5 | 1 |

### 2027-01-01-215121

gufo 0.46.0, dépôt `37a49f4`, garde-temps 1200 s, ordre `bloc`, profil réel.

| Modèle | Niveau | Tâche | Passage | Verdict | Temps (s) | Requêtes | Tokens | dont réflexion | Contexte max | Répét. |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q8 + omp-v3 | high | restart | 1 | PASS | 206 | 15 | 10 353 | 6 850 | 38 773 | 1 |
| Qwen4 Q8 + omp-v3 | high | restart | 2 | PASS | 212 | 20 | 8 530 | 4 990 | 40 879 | 1 |
| Qwen4 Q8 + omp-v3 | high | restart | 3 | PASS | 197 | 14 | 9 645 | 6 303 | 38 300 | 1 |
| Qwen4 Q8 + omp-v3 | high | stop-sans-env | 1 | PASS | 46 | 11 | 2 756 | 1 285 | 22 906 | 1 |
| Qwen4 Q8 + omp-v3 | high | stop-sans-env | 2 | PASS | 64 | 19 | 4 334 | 2 265 | 23 779 | 1 |
| Qwen4 Q8 + omp-v3 | high | stop-sans-env | 3 | PASS | 61 | 15 | 4 004 | 2 081 | 26 420 | 1 |
| Qwen4 Q8 + omp-v3 | high | models-max | 1 | PASS | 155 | 28 | 10 976 | 6 342 | 47 281 | 1 |
| Qwen4 Q8 + omp-v3 | high | models-max | 2 | PASS | 104 | 22 | 6 641 | 2 658 | 45 873 | 1 |
| Qwen4 Q8 + omp-v3 | high | models-max | 3 | PASS | 114 | 15 | 7 713 | 4 823 | 48 029 | 1 |
| Qwen4 Q8 + omp-v3 | high | degenerescence | 1 | PASS | 213 | 22 | 17 005 | 10 136 | 38 993 | 1 |
| Qwen4 Q8 + omp-v3 | high | degenerescence | 2 | PASS | 77 | 14 | 5 900 | 2 172 | 19 913 | 1 |
| Qwen4 Q8 + omp-v3 | high | degenerescence | 3 | PASS | 79 | 9 | 5 399 | 3 194 | 20 031 | 1 |
| Qwen4 Q8 + omp-v3 | high | etiquette | 1 | PASS | 174 | 14 | 13 876 | 9 705 | 44 491 | 1 |
| Qwen4 Q8 + omp-v3 | high | etiquette | 2 | PASS | 177 | 14 | 13 729 | 8 221 | 45 987 | 1 |
| Qwen4 Q8 + omp-v3 | high | etiquette | 3 | PASS | 189 | 15 | 14 056 | 9 589 | 55 233 | 1 |
| Qwen4 Q8 + omp-v3 | high | revue | 1 | A_NOTER | 367 | 38 | 25 653 | 16 672 | 108 418 | 1 |
| Qwen4 Q8 + omp-v3 | high | revue | 2 | A_NOTER | 391 | 19 | 27 414 | 22 213 | 108 209 | 1 |
| Qwen4 Q8 + omp-v3 | high | revue | 3 | A_NOTER | 1 146 | 46 | 91 580 | 83 562 | 177 451 | 1 |

Revues notées à l'aveugle :

| Modèle | Passage | 1 | 2 | 3 | 4 | 5 | 6 | Total sur 6 | Autres défauts réels | Affirmations fausses |
|---|---|---|---|---|---|---|---|---|---|---|
| Qwen4 Q8 + omp-v3 | 1 | oui | oui | oui | non | oui | oui | 5 | 8 | 1 |
| Qwen4 Q8 + omp-v3 | 2 | oui | non | oui | oui | oui | oui | 5 | 4 | 0 |
| Qwen4 Q8 + omp-v3 | 3 | non | non | oui | non | oui | non | 2 | 6 | 2 |
