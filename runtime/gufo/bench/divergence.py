#!/usr/bin/env python3
# Divergence des sorties d'un modèle servi par gufo contre une référence :
# même jeu de prompts en glouton, 20 meilleurs logprobs par token généré,
# puis comparaison position par position tant que le contexte est le même.
# Sert à juger une variante de poids (table n-gram de Flash-Next en Q8_0 ou
# IQ4_NL contre BF16 sans perte, table-ngram.sh) là où les bancs à tâches ne
# voient rien : nos 16 scénarios pi passent avec toutes.
#
# Usage :
#   divergence.py collecte <url> <modèle> <prompts.txt> <sortie.jsonl>
#   divergence.py compare <référence.jsonl> <candidat.jsonl>... [--tsv f --image i]
#
# Collecte : prompts séparés par une ligne « ==== » (prompts/divergence.txt),
# 256 tokens, température 0, sans raisonnement (macro du yaml), sans
# reprise ni écriture de cache : une table ne doit pas reprendre l'état
# calculé par une autre. cache_prompt false (pas de recherche en RAM ni sur
# disque) depuis le 02/12/2026 : cache_persist false seul n'empêchait que
# l'écriture, la requête relisait encore les points de reprise du disque
# (docs/internal/server.md de gufo 0.39.0). Une ligne JSON par prompt :
# texte et, par token, ses octets en hexadécimal, son logprob et les 20
# meilleurs.
#
# Compare, pour chaque candidat contre la référence, sur les positions où les
# deux ont vu le même contexte (jusqu'au premier token différent compris) :
# - identiques : prompts dont les 256 tokens sont les mêmes ;
# - préfixe : longueur moyenne du début identique, en tokens ;
# - KL : divergence de Kullback-Leibler de la référence vers le candidat,
#   approchée sur les 20 meilleurs tokens de la référence, réunis par texte
#   (agreger : des tokens distincts peuvent avoir les mêmes octets ; un absent
#   du top 20 du candidat y prend le plus petit logprob de ce top 20), les
#   deux distributions renormalisées sur ce support (02/12/2026 : sans cela,
#   un candidat plus concentré que la référence sur son top 20 donnait des
#   termes négatifs, qui compensaient les écarts et tiraient la moyenne vers
#   le bas ; les KL antérieures de divergence.tsv ne sont pas comparables),
#   en nats par token, toujours >= 0 : moyenne, 99e centile et maximum ;
# - écart top-1/top-2 de la référence aux points de divergence (médiane) :
#   petit, la divergence tient à une quasi-égalité, pas à une erreur franche.
# Deux collectes de la même table (bf16 bf16) donnent le plancher de bruit :
# MoE servi en spéculatif, le glouton de gufo n'est pas garanti identique
# d'une exécution à l'autre.
# Garde-fous : une réponse sans logprobs, ou un token sans ses 20 meilleurs,
# arrête tout (une métrique à zéro passerait pour une identité parfaite) ;
# une réponse dégénérée (moins de 20 % de tokens distincts) est comptée et
# signalée, chez le candidat (colonne degenerees) comme dans la référence
# (avertissement : la comparaison ne vaut alors rien) ; un candidat qui n'a
# pas exactement les prompts de la référence est refusé ; compare sans
# candidat, ou --tsv / --image sans valeur, est une erreur d'usage.
import json, math, statistics, sys, time, urllib.request

MAX_TOKENS = 256
TOP = 20


def lire_prompts(chemin):
    with open(chemin, encoding="utf-8") as f:
        blocs = f.read().split("\n====\n")
    return [b.strip() for b in blocs if b.strip()]


def collecte(url, modele, prompts, sortie):
    with open(sortie, "w", encoding="utf-8") as out:
        for i, p in enumerate(lire_prompts(prompts), 1):
            body = {"model": modele, "messages": [{"role": "user", "content": p}],
                    "max_tokens": MAX_TOKENS, "temperature": 0, "seed": 1,
                    "logprobs": True, "top_logprobs": TOP, "cache_persist": False,
                    "cache_prompt": False,
                    "chat_template_kwargs": {"enable_thinking": False}}
            req = urllib.request.Request(url + "/v1/chat/completions",
                                         data=json.dumps(body).encode(),
                                         headers={"Content-Type": "application/json"})
            with urllib.request.urlopen(req, timeout=3600) as r:
                d = json.load(r)
            c = d["choices"][0]
            lp = (c.get("logprobs") or {}).get("content") or []
            if not lp:
                sys.exit("ERREUR : prompt %d sans logprobs, collecte arrêtée" % i)
            # bytes peut être null (tokens spéciaux) : octets vides.
            toks = [[bytes(t.get("bytes") or []).hex(), t["logprob"],
                     [[bytes(a.get("bytes") or []).hex(), a["logprob"]] for a in t.get("top_logprobs") or []]]
                    for t in lp]
            out.write(json.dumps({"i": i, "texte": c["message"].get("content") or "",
                                  "tokens": toks}, ensure_ascii=False) + "\n")
            print("prompt %2d : %3d tokens" % (i, len(toks)), flush=True)


def charger(chemin):
    with open(chemin, encoding="utf-8") as f:
        return {r["i"]: r for r in map(json.loads, f)}


def centile(v, q):
    v = sorted(v)
    return v[min(len(v) - 1, int(q * len(v)))] if v else 0.0


def degeneree(toks):
    return len(toks) >= 50 and len({t[0] for t in toks}) < 0.2 * len(toks)


def agreger(top):
    """Top 20 -> {octets: logprob}, les candidats aux mêmes octets réunis
    (somme des probabilités). Mesuré le 06/11/2026 : gufo renvoie des tokens
    sans texte (octets vides), parfois les 20 d'une position ; un dict qui
    n'en gardait qu'un donnait une KL de 19,6 entre deux collectes BF16
    identiques. C'est la distribution sur le texte produit, ce que l'on
    compare."""
    d = {}
    for t, lp in top:
        d[t] = lp if t not in d else max(d[t], lp) + math.log1p(math.exp(-abs(d[t] - lp)))
    return d


def lse(v):
    m = max(v)
    return m + math.log(sum(math.exp(x - m) for x in v))


def kl(pr, pc):
    """KL(référence || candidat) sur le support du top de la référence, les
    deux renormalisées sur ce support ; un absent du top du candidat y prend
    son plus petit logprob. Toujours >= 0 (inégalité de Gibbs)."""
    plancher = min(pc.values())
    q = {t: pc.get(t, plancher) for t in pr}
    zr, zq = lse(list(pr.values())), lse(list(q.values()))
    return max(0.0, sum(math.exp(lr - zr) * ((lr - zr) - (q[t] - zq)) for t, lr in pr.items()))


def compare1(ref, cand):
    kls, prefixes, ecarts = [], [], []
    identiques = degen = degen_ref = 0
    en_trop = sorted(set(cand) - set(ref))
    if en_trop:
        sys.exit("ERREUR : prompts %s du candidat absents de la référence" % en_trop)
    for i, r in ref.items():
        if i not in cand:
            sys.exit("ERREUR : prompt %d absent du candidat" % i)
        a, b = r["tokens"], cand[i]["tokens"]
        if not a or not b:
            sys.exit("ERREUR : prompt %d sans tokens (référence ou candidat)" % i)
        degen += degeneree(b)
        degen_ref += degeneree(a)
        n = min(len(a), len(b))
        d = next((k for k in range(n) if a[k][0] != b[k][0]), None)
        if d is None and len(a) == len(b):
            identiques += 1
        fin = n if d is None else d + 1
        prefixes.append(n if d is None else d)
        if d is not None:
            top = sorted(agreger(a[d][2]).values(), reverse=True)
            ecarts.append(top[0] - top[1] if len(top) > 1 else 0.0)
        for k in range(fin):
            pr, pc = agreger(a[k][2]), agreger(b[k][2])
            if not pr or not pc:
                sys.exit("ERREUR : prompt %d, position %d sans top_logprobs" % (i, k))
            kls.append(kl(pr, pc))
    return {"prompts": len(ref), "identiques": identiques,
            "prefixe": round(statistics.mean(prefixes), 1),
            "positions": len(kls), "kl_moyen": round(statistics.mean(kls), 5),
            "kl_p99": round(centile(kls, 0.99), 4), "kl_max": round(max(kls), 4),
            "ecart_div": round(statistics.median(ecarts), 3) if ecarts else "",
            "degenerees": degen, "degenerees_ref": degen_ref}


def compare(args):
    tsv = image = None
    for opt in ("--tsv", "--image"):
        if opt in args:
            k = args.index(opt)
            if k + 1 >= len(args) or args[k + 1].startswith("--"):
                sys.exit("ERREUR : %s sans valeur" % opt)
            if opt == "--tsv":
                tsv = args[k + 1]
            else:
                image = args[k + 1]
            del args[k:k + 2]
    if len(args) < 2:
        sys.exit("ERREUR : compare <référence.jsonl> <candidat.jsonl>... (au moins un candidat)")
    ref = charger(args[0])
    cols = ["prompts", "identiques", "prefixe", "positions", "kl_moyen", "kl_p99",
            "kl_max", "ecart_div", "degenerees"]
    print("référence : %s" % args[0])
    print("%-34s %s" % ("candidat", "  ".join("%9s" % c for c in cols)))
    for chemin in args[1:]:
        m = compare1(ref, charger(chemin))
        nom = chemin.rsplit("/", 1)[-1].removesuffix(".jsonl")
        print("%-34s %s%s%s" % (nom, "  ".join("%9s" % m[c] for c in cols),
                                "  RÉPONSES DÉGÉNÉRÉES" if m["degenerees"] else "",
                                "  RÉFÉRENCE DÉGÉNÉRÉE (%d)" % m["degenerees_ref"] if m["degenerees_ref"] else ""))
        if tsv:
            neuf = False
            try:
                open(tsv).close()
            except FileNotFoundError:
                neuf = True
            with open(tsv, "a", encoding="utf-8") as f:
                if neuf:
                    f.write("\t".join(["date", "image", "reference", "candidat"] + cols) + "\n")
                ligne = [time.strftime("%Y-%m-%dT%H:%M:%S"), image or "",
                         args[0].rsplit("/", 1)[-1].removesuffix(".jsonl"), nom]
                f.write("\t".join(ligne + [str(m[c]) for c in cols]) + "\n")


if __name__ == "__main__":
    if len(sys.argv) == 6 and sys.argv[1] == "collecte":
        collecte(*sys.argv[2:6])
    elif len(sys.argv) >= 4 and sys.argv[1] == "compare":
        compare(sys.argv[2:])
    else:
        sys.exit(__doc__ if __doc__ else open(__file__).read().split("import json")[0])
