# Analyse des LoRA essayées sur gufo

Quelles LoRA valent le coup sur nos modèles, pour quel usage, et sur quelles
preuves. Conditions complètes dans [`HISTORIQUE-GUFO.md`](HISTORIQUE-GUFO.md), essais un
par un dans [`HISTORIQUE-MESURES-GUFO.md`](HISTORIQUE-MESURES-GUFO.md). Essais du
31/12/2026 au 01/01/2027, gufo 0.46.0, sauf mention contraire.

## En bref

| Modèle | LoRA | Agent | Temps, corrections | Revues | Décision |
|---|---|---|---|---|---|
| Qwen4-35B-A3B Q4 | omp-v3 | omp | -46 % | aussi bonnes, toutes terminées | **servie** |
| Qwen4-35B-A3B Q4 | omp-v3 | pi | -41 % | un peu moins complètes | **servie** |
| Qwen4-35B-A3B Q4 | pi-adapted | pi | -43 % | moins fouillées | écartée |
| Qwen4-35B-A3B Q8 | omp-v3 | pi | 32 % plus lent que le Q4 avec la même LoRA | pas meilleures que le Q4 | écartée |
| Flash-Next | pi-adapted | pi | -7 % | moins bonnes | écartée |
| Qwen3.8-27B | think-pi-adapted | pi | -19 % (4 essais) | terminées, contre aucune sans LoRA | **servie** |
| Qwen3.8-27B | pi-adapted | pi | -52 % (4 essais) | une boucle sur trois | écartée |
| NemoChonk | pi-adapted | pi | non essayé | aussi bonnes, 22 % plus rapides, mais encore trop d'appels | **servie** à part |

Toutes les corrections ont réussi, avec ou sans LoRA : elles montrent un gain de
temps, pas un gain de réussite.

![Temps par correction, avec et sans LoRA](graphs/lora-temps.svg)

![Revue de code : défauts connus trouvés](graphs/lora-revues.svg)

Modèles servis :

| Nom | Base | LoRA | Réflexion par défaut | Usage |
|---|---|---|---|---|
| `code-qwen4-35b-a3b-lora-high` | Qwen4-35B-A3B Q4 | omp-v3 | `high` | coder sous omp ou pi |
| `qwen3.8-27b-lora` | Qwen3.8-27B Q4 | think-pi-adapted | `medium` | coder sous pi |
| `nemochonk-nano-95b-a7b-lora` | NemoChonk Q4 | pi-adapted | aucune, niveau choisi par l'agent | revue de code sous pi, un peu moins d'appels d'outils |

Pour une revue de code avec Qwen4, garder `qwen4-35b-a3b` sans LoRA, en `high`.

## Ce qu'une LoRA change

Une LoRA est un petit fichier de corrections (14 à 319 Mo ici) ajouté au modèle au
chargement, sans toucher à ses poids. Celles-ci apprennent une façon de
travailler dans un agent, pas de nouvelles connaissances. Le gain vient
surtout d'une réflexion plus courte :

- Qwen4 + omp-v3 réfléchit 2,3 fois moins, sous omp comme sous pi.
- Le décode ralentit : Qwen4 passe de 125 à 107 ou 108 t/s, Flash-Next de 65,5 à 61,3.
  Le gain de temps est donc plus faible que la baisse de tokens.
- Le risque est le même partout : en réfléchissant moins, le modèle cherche
  moins. Cela ne gêne pas une correction, que les tests valident ; cela se voit
  en revue, où rien ne rattrape un oubli.

![Tokens par correction : d'où vient le gain](graphs/lora-tokens.svg)

Flash-Next réfléchit déjà peu sans LoRA : il n'y a presque rien à gagner. Le 27B
avec pi-adapted tourne sans réflexion, d'où sa barre d'une seule couleur.

## LoRA par LoRA

### omp-v3 sur Qwen4 : retenue

[`wolfiesch/Qwen4-35B-A3B-omp-v3-lora`](https://huggingface.co/wolfiesch/Qwen4-35B-A3B-omp-v3-lora), 50 Mo, entraînée pour omp.

| 18 essais par colonne | omp, seul | omp, LoRA | pi, seul | pi, LoRA |
|---|---|---|---|---|
| Corrections réussies | 15/15 | 15/15 | 15/15 | 15/15 |
| Temps des corrections | 3 381 s | 1 839 s | 2 655 s | 1 566 s |
| Tokens, tous essais | 653 953 | 343 892 | 411 169 | 215 595 |
| Défauts trouvés en revue (sur 6) | 4, non terminée, 5 | 6, 6, 3 | 6, 4, 4 | 4, 4, 3 |

- L'auteur annonce 3,5 fois moins de tokens à réussite égale sur les 500 tâches de
  SWE-bench Verified. Nous mesurons environ deux fois moins.
- Faite pour omp, elle fonctionne aussi sous pi, avec des revues un peu
  moins complètes (19 autres défauts réels relevés contre 26).

### omp-v3 sur le Q8 de Qwen4 : écartée

Même LoRA sur les poids Q8, mesurée contre le Q4 avec LoRA, sous pi 1.12.0 en `high`. Le
Q8 sans LoRA n'a pas été mesuré dans ces conditions.

| 18 essais par colonne | Q4 + omp-v3 | Q8 + omp-v3 |
|---|---|---|
| Corrections réussies | 15/15 | 15/15 |
| Cinq corrections, par passage | 522 s | 689 s (+32 %) |
| Tokens, par passage | 45 700 | 44 972 |
| Durée des revues | 310 / 298 / 267 s | 367 / 391 / 1 146 s |
| Défauts trouvés en revue (sur 6) | 4 / 4 / 3 | 5 / 5 / 2 |
| Autres défauts réels, trois revues | 19 | 18 |
| Affirmations fausses, trois revues | 2 | 3 |

À tokens égaux, l'écart de temps vient du débit. La revue la plus longue (91 580 tokens,
à moins d'une minute de l'arrêt forcé) est aussi la moins bonne. Le Q4 reste servi.

### pi-adapted sur Qwen4 : écartée

[`harness-hub/Qwen4-35B-A3B-pi-adapted-GGUF`](https://huggingface.co/harness-hub/Qwen4-35B-A3B-pi-adapted-GGUF), 14 Mo.

À égalité avec omp-v3 sur les corrections (1 501 contre 1 566 s), mais ses revues
trouvent moins : 4, 2 et 2 défauts sur 6, et 5 autres défauts réels contre 19 pour
omp-v3 et 26 sans LoRA.

### pi-adapted sur Flash-Next : écartée

[`harness-hub/Qwen3.8-Flash-Next-pi-adapted-GGUF`](https://huggingface.co/harness-hub/Qwen3.8-Flash-Next-pi-adapted-GGUF), 23 Mo.

Gain faible en correction (1 236 contre 1 333 s) et revues moins bonnes : 2,2 défauts
en moyenne contre 3,7.

### think-pi-adapted sur le 27B : retenue

[`harness-hub/Qwen3.8-27B-think-pi-adapted-GGUF`](https://huggingface.co/harness-hub/Qwen3.8-27B-think-pi-adapted-GGUF), 319 Mo, prévue pour
réfléchir.

- **Son intérêt est de finir** : deux revues sur deux en 10 à 11 minutes, contre
  aucune sur trois en 20 minutes pour le 27B seul au même niveau.
- Défauts trouvés : 3 et 3 sur 6. La seule revue écrite sans LoRA en trouve 2, mais
  relève 7 autres défauts réels contre 2 et 0.
- Corrections : 919 contre 1 128 s, juste sous le seuil de 20 % fixé avant l'essai.
- L'auteur annonce environ 40 % de tokens en moins que pi-adapted avec réflexion, à
  réussite proche du modèle seul (76,5 contre 74,5 % sur SWE-bench Pro, 57,1
  contre 60,7 % sur Terminal-Bench 2.1). Nous mesurons -16 % contre le 27B seul.

### pi-adapted sur le 27B : écartée

[`harness-hub/Qwen3.8-27B-pi-adapted-GGUF`](https://huggingface.co/harness-hub/Qwen3.8-27B-pi-adapted-GGUF), 319 Mo, prévue pour tourner sans
réflexion.

La plus rapide (544 contre 1 128 s sur les mêmes quatre essais, 15/15 au total), mais
une revue sur trois part en boucle, 31 fois le même appel. Sans LoRA ni réflexion,
le 27B boucle aussi : la LoRA réduit le défaut sans le supprimer.

### pi-adapted sur NemoChonk : servie à part, gain limité

[`donghanasd/NemoChonk-Nano-95B-A7B-pi-adapted`](https://huggingface.co/donghanasd/NemoChonk-Nano-95B-A7B-pi-adapted), 34 Mo. Essayée contre l'excès
d'appels d'outils de NemoChonk en revue, sur trois revues.

![NemoChonk : appels d'outils par revue](graphs/lora-nemochonk-appels.svg)

| Trois revues, pi 1.11.0, `high` | Sans LoRA (gufo 0.45.0) | Avec LoRA (gufo 0.46.0) |
|---|---|---|
| Appels d'outils | 127 / 93 / 99 | 100 / 92 / 88 (-12 %) |
| dont réseau, compte approché | 27 / 26 / 6 | 40 / 27 / 27 |
| Durée moyenne | 703 s | 549 s (-22 %) |
| Défauts de la grille sur 6 | 6 / 5 / 5 | 4 / 5 / 6 |
| Autres défauts réels, trois revues | 27 | 24 |
| Affirmations fausses, trois revues | 1 | 3 |

- **L'excès d'appels reste** : toutes les revues dépassent le seuil de 80 fixé avant
  l'essai. Les recherches sur le réseau ne baissent pas. Servie quand même, à la
  demande de l'utilisateur, à côté de l'original.
- L'auteur annonce 17 % d'appels en moins quand pi charge beaucoup de skills, et aucun
  gain sur les tâches de Terminal-Bench réussies avec et sans elle.
- **Interdire le réseau aide plus que la LoRA.** Même essai, avec « Reste dans le dépôt :
  aucun accès réseau, aucun téléchargement. » ajouté à la consigne : 99, 50 et 43 appels
  (64 en moyenne, -31 %), aucun vers le réseau, 465 s en moyenne. Défauts trouvés 5, 4 et
  6 sur 6, 21 autres défauts réels, 1 affirmation fausse : la qualité tient. Une revue sur
  trois garde l'excès, dans le dépôt. Essayé avec la LoRA seulement.
- La qualité est la même. Une partie du gain de temps peut venir de gufo 0.46.0.
- **Ces revues sont les meilleures de toutes celles notées à l'aveugle**, avec ou sans
  LoRA : 4 à 6 défauts sur 6 et 6 à 10 autres défauts réels chacune. La
  sur-vérification de NemoChonk coûte du temps, mais elle trouve des choses.

## Repérées, non essayées

Chiffres de leurs auteurs, non vérifiés ici.

| LoRA | Modèle | Ce qu'elle promet | Pourquoi pas encore |
|---|---|---|---|
| [super-adapter](https://huggingface.co/harness-hub/Qwen3.8-27B-super-adapter-GGUF) (956 Mo) | 27B | un seul fichier pour pi, Hermes et OpenCode ; 19 à 48 % d'appels en moins avec réflexion | piste pour un agent sans LoRA dédiée, Claude Code compris |
| [HalfWit](https://huggingface.co/commonsensei/NemoChonk-Nano-95B-A7B-HalfWit) (0,16 Mo) | NemoChonk | 59 % de tokens en moins, 9/10 contre 8/10 | raccourcit la réflexion, pas le nombre de tours (105 contre 104) ; à convertir |
| [DankAttn-Agent](https://huggingface.co/Dankpaws/NemoChonk-Nano-95B-A7B-Preview-DankAttn-Agent) (12 Mo) | NemoChonk | 165/178 contre 149/178 sur ses tests | à convertir, prévue pour n'agir qu'en génération |
| [concise-think](https://huggingface.co/rdsm/NemoChonk-Nano-95B-A7B-Preview-concise-think-lora) (8 Mo) | NemoChonk | 30 % de réflexion en moins | à convertir, prévue pour n'agir que pendant la réflexion |
| [basalt n1](https://huggingface.co/xdannys9/basalt-nemochonk-lora-n1) (7 Mo) | NemoChonk | 27 % de temps en moins sur des dépôts Python | fait plus d'appels d'outils que le modèle seul (993 contre 826 sur 48 tâches) |

## Réglages des essais

Toutes les LoRA à l'échelle 1 (`--lora FICHIER`), ajoutées à la ligne de commande du modèle
dans `gufo-llama-swap.yaml`, sans autre changement que la réflexion demandée par l'agent.

| LoRA | Révision | Agent, niveau | Sessions | Campagnes (`GUFO_DATA/resultats/qualite/`) |
|---|---|---|---|---|
| omp-v3, Qwen4 | `06c6afa8` | omp 19.8.14 et pi 1.12.0, `high` | 2 | `2026-12-31-232554`, `2027-01-01-114558` |
| omp-v3, Qwen4 Q8 | `06c6afa8` | pi 1.12.0, `high` | 2 | `2027-01-01-215121` |
| pi-adapted, Qwen4 | `11626771` | pi 1.12.0, `high` | 2 | `2027-01-01-143122` |
| pi-adapted, Flash-Next | non relevée | pi 1.12.0, `medium` | 2 | `2026-12-31-232554` |
| pi-adapted, 27B | `8d558df5` | pi 1.12.0, sans réflexion | 2 | `2027-01-01-150918` |
| think-pi-adapted, 27B | `1a685f0a` | pi 1.12.0, `medium` | 2 | `2027-01-01-174936` |
| pi-adapted, NemoChonk | `919eeb00` | pi 1.11.0, `high` | 1 | `2027-01-01-191257`, `2027-01-01-202550` (réseau interdit) |

pi en profil réel : niveau dans `chat_template_kwargs` (`enable_thinking`,
`reasoning_effort`), 65 536 tokens de sortie au plus, contexte du modèle. NemoChonk :
même forme, 524 288 tokens de contexte et de sortie au plus.

## Avant d'essayer une LoRA

1. Vérifier que gufo accepte tous ses tenseurs : liste par modèle dans `docs/lora.md` de
   gufo.
2. Prendre le même agent et le même niveau de réflexion que ceux de son
   entraînement : pi-adapted et think-pi-adapted visent le même agent et donnent des
   résultats opposés en revue.
3. Comparer à une référence de mêmes versions de gufo **et de l'agent**, et de même
   niveau : Qwen4 met deux à trois fois plus de temps sous pi 1.12 que sous pi 0.87, à
   cause d'une phrase ajoutée à la consigne de pi.
4. Juger les revues autant que les corrections, à l'aveugle.
5. La servir sous un nom à part, à côté du modèle d'origine.

## Limites

- Cinq corrections seulement, toutes réussies partout, et un seul commit relu.
- Deux ou trois revues par version, notées par Claude : un écart d'un défaut ne veut
  rien dire.
- Seuls omp et pi ont été essayés.
- Le gain de Qwen4 sous pi est mesuré avec pi 1.12.0, qui nomme le modèle dans sa
  consigne et le fait ainsi réfléchir à chaque tour. Sans cette phrase et sans LoRA,
  Qwen4 fait les mêmes corrections en 310 s, contre 473 à 576 s avec omp-v3. Détail dans
  l'historique, « Qwen4 deux à trois fois plus lent sous pi 1.12 ».
