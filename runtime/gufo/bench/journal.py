#!/usr/bin/env python3
# Bilan agentique d'un ou plusieurs journaux gufo (sortie de docker logs, que
# runtime/gufo/bench/agentic.sh garde dans GUFO_DATA/resultats/agentic/) : le
# /metrics de gufo n'a ni compteur de cache ni secondes, les vraies valeurs
# sont dans ses lignes event=completed, une par requête.
#
# Seules les chat completions comptent. Pour chaque journal : sources du
# cache (memory / disk / miss) et raisons des ratés, part du prompt reprise,
# tokens recalculés, temps passé en prefill et en décode (tokens / débit de
# chaque requête, sommés), premier token des requêtes de moins de 100 tokens
# recalculés (le coût fixe par requête, invisible à 52k), acceptance du
# spéculatif sur les réponses de plus de 20 tokens, et les points de reprise
# du cache disque écrits (action=stored) et refusés (action=skipped, par
# exemple reason=staging_capacity).
# Deux formats de journal du cache, selon le modèle et la version : l'ancien
# cache (event=disk_cache action=stored / skipped ; tous les modèles jusqu'à
# gufo 0.13.0, le 27B et DeepSeek ensuite) et le cache par composants de
# Flash-Next depuis gufo 0.14.0 (schema=component-cache-v1 : event=published
# pour un point écrit, event=persistence_refused reason=… pour un refus). Sans
# le second, la série 0.14.0 du 13/10/2026 affichait 0 point écrit et 0 refus
# pour 21 et 26. Depuis gufo 0.38.0, une capture qui ne trouve pas de place
# (RAM ou staging) écrit event=capture_refused reason=… (byte_capacity,
# over_budget…) : comptée elle aussi parmi les refus, le point n'atteint pas
# le disque. La doc 0.38 ne décrit plus les lignes event=disk_cache.
# L'événement est lu comme un champ (event=<nom> suivi d'une espace ou de la
# fin de ligne) : un event=published en fin de ligne était ignoré.
#
# Le débit de décode divise les tokens des seules requêtes qui ont un débit
# (decode_tps > 0) par leur temps : une réponse d'un token, à decode_tps=0,
# ajoutait ses tokens sans temps et gonflait le débit.
#
# Alerte « ATTENTION » (02/12/2026) quand le journal trahit autre chose que le
# seul client du banc (le banc tourne à 1 session) : une chat completion à
# queue_depth > 1, un statut autre que 200, ou plusieurs modèles nommés
# (model=, sur les lignes event=load_completed et event=completed) dans le
# journal : un second modèle chargé ou servi trahit un autre client. Un client étranger sur :8009 fausse les chiffres
# sans erreur (18/10/2026). Un queue_ms élevé seul n'en est pas un signe : à
# queue_depth=1 c'est une restauration depuis le disque.
#
# Usage : journal.py <journal gufo>...
import re, statistics as st, sys


def val(d, k):
    try:
        return float(d.get(k, 0) or 0)
    except ValueError:
        return 0.0


def evenement(ligne, nom):
    return re.search(r"\bevent=%s(\s|$)" % re.escape(nom), ligne) is not None


def bilan(chemin):
    req, ecrits, refus, modeles = [], 0, {}, set()
    for ligne in open(chemin, encoding="utf-8", errors="replace"):
        # Modèle servi : lignes de chargement (event=load_completed) et de
        # requête terminée (les requêtes audio nomment leur modèle ; les
        # chat completions non). Les autres lignes ne comptent pas.
        mo = re.search(r"\bmodel=(\S+)", ligne)
        if mo and (evenement(ligne, "load_completed") or evenement(ligne, "completed")):
            modeles.add(mo.group(1))
        if evenement(ligne, "disk_cache"):
            if "action=stored" in ligne:
                ecrits += 1
            elif "action=skipped" in ligne:
                r = re.search(r"reason=(\S+)", ligne)
                refus[r.group(1) if r else "?"] = refus.get(r.group(1) if r else "?", 0) + 1
        elif "[cache]" in ligne and evenement(ligne, "published"):
            ecrits += 1
        elif "[cache]" in ligne and (evenement(ligne, "persistence_refused")
                                     or evenement(ligne, "capture_refused")):
            r = re.search(r"reason=(\S+)", ligne)
            refus[r.group(1) if r else "?"] = refus.get(r.group(1) if r else "?", 0) + 1
        if evenement(ligne, "completed") and "path=/v1/chat/completions" in ligne:
            req.append(dict(re.findall(r"(\w+)=(\S+)", ligne)))
    print(chemin)
    if not req:
        print("  aucune chat completion")
        return
    prompt = sum(val(d, "prompt_tokens") for d in req)
    repris = sum(val(d, "cached_tokens") for d in req)
    sources, rates = {}, {}
    for d in req:
        s = d.get("cache", "?")
        sources[s] = sources.get(s, 0) + 1
        if s == "miss":
            r = d.get("cache_miss_reason", "?")
            rates[r] = rates.get(r, 0) + 1
    t_pre = sum(val(d, "prefill_tokens") / val(d, "prefill_tps") for d in req if val(d, "prefill_tps") > 0)
    avec_debit = [d for d in req if val(d, "decode_tps") > 0]
    t_dec = sum(val(d, "generated_tokens") / val(d, "decode_tps") for d in avec_debit)
    gen = sum(val(d, "generated_tokens") for d in avec_debit)
    petits = [val(d, "ttft_ms") for d in req if 0 < val(d, "prefill_tokens") < 100]
    acc = [val(d, "acceptance_pct") for d in req
           if val(d, "draft_proposed") > 0 and val(d, "generated_tokens") > 20]
    med = lambda l: st.median(l) if l else 0
    print(f"  requêtes {len(req)} : "
          + ", ".join(f"{k} {v}" for k, v in sorted(sources.items()))
          + (" ; ratés " + ", ".join(f"{k} {v}" for k, v in sorted(rates.items())) if rates else ""))
    print(f"  prompt repris {100 * repris / prompt if prompt else 0:.1f} % ({repris:.0f} sur {prompt:.0f}), "
          f"recalculés {prompt - repris:.0f}")
    print(f"  temps en prefill {t_pre:.0f} s, en décode {t_dec:.0f} s "
          f"({gen:.0f} générés, {gen / t_dec if t_dec else 0:.1f} t/s)")
    print(f"  premier token des requêtes < 100 tokens recalculés : médiane {med(petits):.0f} ms (n = {len(petits)})")
    print(f"  acceptance du spéculatif (réponses > 20 tokens) : médiane {med(acc):.1f} %")
    print(f"  points de reprise disque écrits {ecrits}, refusés "
          + (", ".join(f"{k} {v}" for k, v in sorted(refus.items())) if refus else "0"))
    alertes = []
    files = sum(1 for d in req if val(d, "queue_depth") > 1)
    if files:
        alertes.append(f"{files} requête(s) à queue_depth > 1")
    statuts = sum(1 for d in req if d.get("status", "200") != "200")
    if statuts:
        alertes.append(f"{statuts} requête(s) au statut autre que 200")
    if len(modeles) > 1:
        alertes.append("plusieurs modèles : " + ", ".join(sorted(modeles)))
    if alertes:
        print("  ATTENTION, client étranger ou erreur possible : " + " ; ".join(alertes))


if len(sys.argv) < 2:
    sys.exit("usage : journal.py <journal gufo>...")
for f in sys.argv[1:]:
    bilan(f)
