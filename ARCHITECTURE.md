# ARCHITECTURE

Le dépôt est découpé en **runtimes** depuis le 09/10/2026 : un dossier
`runtime/<nom>/` par moteur, autonome, et un socle générique (`lib/`) qui ne
nomme aucun moteur (hormis `RUNTIME_DEFAUT`). Ce document décrit le socle.
L'architecture de chaque moteur est dans son dossier :

- [`runtime/llama-cpp-rocm-strix/ARCHITECTURE.md`](runtime/llama-cpp-rocm-strix/ARCHITECTURE.md)
  (l'`ARCHITECTURE.md` du dépôt avant le découpage : modèles, `models.ini`,
  tuners, bancs, garde mémoire, journaux) ;
- [`runtime/gufo/README.md`](runtime/gufo/README.md).

Ce qu'un runtime doit fournir : [`runtime/CONTRAT.md`](runtime/CONTRAT.md).

## Vue d'ensemble

```
setup-llm.sh ──► lib/common.sh    helpers, MODELS_BASE, SERVER_PORT, registre des runtimes
             ──► lib/svc.sh       pilotage générique du conteneur
             ──► runtime/*/runtime.sh   TOUS, dans l'ordre alphabétique : chacun se
             │                          déclare et définit ses fonctions rt_<id>_*
             ──► lib/help.sh
             │
             ▼
   RT = runtime visé : LLM_RUNTIME, sinon runtime.conf, sinon llama-cpp-rocm-strix
             │
   commande commune ───► lib/svc.sh ──┬─► rt_<id>_check / avant_demarrage / env / pret / etat
   (--start, --stop…)                 │      (ce que le runtime sait de lui-même)
                                      └─► docker compose --project-directory <dossier du .env>
                                             --env-file <.env généré>
                                             -f runtime/<nom>/docker-compose.yml …
   sous-commande ──────► rt_<id>_commande    (si elle est dans RT_COMMANDES du runtime visé)
   (--bench, --requetes…)
```

Trois fichiers par runtime suffisent au pilotage : `runtime.sh` (ce qu'il
déclare et sait faire), `docker-compose.yml` (versionné, sans valeur machine),
et le `.env` que le pilotage écrit hors du dépôt à partir de `rt_<id>_env`.

## Modules

`setup-llm.sh` définit `SCRIPT_DIR` puis source les modules ci-dessus dans cet
ordre imposé, toujours au niveau du script : un `declare -A` sourcé depuis une
fonction lui serait local.

- `lib/common.sh` : `info` / `warn` / `error` ; `MODELS_BASE` (`~/models`),
  `SERVER_PORT` (8009), `_compose_gid` (gid **numérique** d'un groupe hôte
  pour le `.env` GPU) ; et le **registre** : `RUNTIMES` (rempli par
  `setup-llm.sh`), `RT_CONTENEUR`, `RT_ENV_FILE`, `RT_DESCRIPTION`,
  `RT_COMMANDES`, `RT_DELAI_DEMARRAGE`, `RT_DELAI_ARRET`, `RT_PARC_RESERVE`,
  `RUNTIME_CONF`, `RUNTIME_DEFAUT`, `_rt_id` (nom → préfixe), `_rt_existe`,
  `_rt_a` (fonction optionnelle présente ?), `_rt <fonction> [args]` (**seul point d'appel d'une
  fonction de contrat**), `_rt_actif`, `_rt_proprietaire <sous-commande>`.
- `lib/svc.sh` : **seul point d'appel de `docker compose` pour un service**.
  `_svc_compose` / `_svc_compose_de <nom>`, `_svc_is_active` / `_svc_actif_de`,
  `_svc_installed` (`check` muet), `_svc_regen_env` (fichier temporaire,
  remplacé seulement si le contenu diffère), `_svc_wait_ready` (boucle
  `/health`, sortie anticipée si le conteneur est `exited`/`dead` avec son
  code de sortie, ou s'il redémarre en boucle), `_svc_stop` / `_svc_stop_de`
  (`compose stop`, ou `docker stop` sur le nom quand `_svc_compose_lisible` dit
  que compose ne peut pas lire son projet : `.env` absent ou incomplet),
  `_svc_arreter_autres` (exclusivité), `_svc_start`, `_svc_restart`,
  `_svc_logs`, et les commandes `cmd_start`, `cmd_stop`, `cmd_restart`,
  `cmd_status`, `cmd_logs`, `cmd_en_marche`, `cmd_runtime`.
- `runtime/<nom>/runtime.sh` : voir [`runtime/CONTRAT.md`](runtime/CONTRAT.md).
  Un runtime peut appeler les `_svc_*` dans ses propres commandes (les tuners
  de `llama-cpp-rocm-strix` redémarrent le service) : elles visent le runtime
  en cours.
- `lib/help.sh` : `cmd_help`, commandes communes puis `rt_<id>_aide` du runtime
  visé.

## Déroulé des commandes communes

| Commande | Déroulé |
|---|---|
| `--start [args]` (défaut) | `check` (refus expliqué) → `avant_demarrage` → `.env` par `env` → arrêt de tout autre runtime en marche → `up -d --force-recreate --remove-orphans` → attente de `/health` → `pret` |
| `--stop` | `compose stop -t <RT_DELAI_ARRET>` : arrêté, pas supprimé (`ps -a` garde le dernier code de sortie) |
| `--restart [args]` | `check` et `env` **avant tout arrêt** (échec : service laissé tel quel), puis arrêt et démarrage (jamais `compose restart`) |
| `--runtime` | liste des runtimes présents, actif (`*`) et état de chacun |
| `--runtime <nom> [args]` | nom connu ? → `check` **avant tout** → `runtime.conf` → démarrage ; sur échec : nouveau arrêté, `runtime.conf` remis, ancien relancé s'il tournait |
| `--setup [args]` | `setup` |
| `--status` | `compose ps -a`, `/health`, `etat` ; ou « c'est tel autre runtime qui tient le port » |
| `--logs [-f] [--tail N]` | `compose logs --no-color`, ou `docker logs` si compose est illisible |
| `--en-marche` | code de retour seul, pour les scripts (les bancs savent ainsi s'il y avait quelque chose à relancer) |
| autre `--xxx` | dans `RT_COMMANDES` du runtime visé : `commande` ; dans celles d'un autre : refus qui le nomme ; sinon : commande inconnue |

Les arguments de `--start`, `--restart` et `--runtime <nom>` sont transmis au
runtime, qui leur donne un sens (gufo : le modèle préchargé).

## Ce qui est partagé entre runtimes

| Chose | Où | Règle |
|---|---|---|
| Le port | `SERVER_PORT` | un seul runtime à la fois ; le pilotage arrête l'autre (`_svc_arreter_autres`), sans garde dans les runtimes |
| Le parc | `~/models` | monté au même chemin en lecture seule (voir ci-dessous) |
| Les prompts de mesure | `prompts/` | les modifier invalide les comparaisons de TOUS les runtimes |
| La boucle agentique | `bench-agentic/` | pi en conteneur jetable (version épinglée), joué contre `SERVER_URL` ; même règle que les prompts |
| Les journaux | `logs/` (ignoré par git), ou hors du dépôt | toujours avec l'étiquette de version du runtime (`rt_<id>_etiquette`) |

Parc `~/models` :

- Deux runtimes peuvent lire les mêmes fichiers (27B, tête MTP et mmproj de
  Flash-Next).
- Un dossier propre à un runtime se déclare dans `RT_PARC_RESERVE` pour que le
  ménage d'un autre l'épargne.

## Tests

`./tests/sh-unit.sh` tourne sans GPU, démon ni réseau (faux `docker`, `getent`
et `curl`), en trois parties : conformité de chaque runtime au contrat,
pilotage générique sur deux runtimes factices dans un dépôt jetable, puis
`tests/sh-unit.sh` de chaque runtime (`--contrat` s'arrête après la partie 2).
Détail des contrôles dans [`tests/sh-unit.sh`](tests/sh-unit.sh) et
[`AGENTS.md`](AGENTS.md).

## Invariants (à ne pas casser)

- **Rien dans `lib/` ne nomme un runtime**, hormis `RUNTIME_DEFAUT` : un
  comportement propre à un moteur passe par une fonction de contrat ou une
  déclaration, pas par un `if` sur son nom.
- **Une seule attente de `/health`**, dans `_svc_wait_ready` : une commande
  qui rend la main a un service qui répond, ou elle a échoué en le disant.
- **`runtime.conf` est un choix utilisateur**, écrit par `--runtime` seul :
  sans lui, le défaut est `llama-cpp-rocm-strix`, pour qu'une machine installée
  avant le découpage se comporte comme avant.

Les autres règles (isolation entre runtimes, `.env` hors du dépôt et
`${VAR:?}`, chargement sans effet de bord, jamais `docker compose restart`)
sont dans [`runtime/CONTRAT.md`](runtime/CONTRAT.md) ; les règles transverses
(`! -t 0`, tests) dans [`AGENTS.md`](AGENTS.md).
