## Context

- `Derives rules g t` is the least closure of `g` under positive rules. A certificate proves membership; nothing proves non-membership except a countermodel, which refutes *entailment*.
- `add-shacl-recursion` proved a well-founded fixpoint for shapes. Rules are simpler here: SPARQL-RL defines a result only for stratified rule sets.

```
 stratum 0        stratum 1                     stratum 2
 exposedTo   -->  status criticallyExposed -->  status safeToDeploy
 (recursive)      (filter)                      (NOT criticallyExposed)

 M0: derivations + closed   M1: derivations + closed   M2: derivations, NOT read off M1
```

## Goals / Non-Goals

**Goals:** a judgement equal to the draft's evaluation for the supported rules; a checker that needs no search; a verdict nobody can read as entailment.

**Non-Goals:** `SET`, aggregation and blank nodes in heads (run-once rules, which make new terms); rules under an RDFS or OWL regime; policy decisions and the write gate under negation; well-founded semantics for unstratified rules, which SPARQL-RL leaves undefined.

## Decisions

### A judgement of its own, not entailment

`Infers R g t` is defined by strata: `M₀ = g`, and `Mᵢ₊₁` is the least set that contains `Mᵢ` and is closed under the rules of stratum `i+1`, whose negated patterns are read in `Mᵢ`, and in `g` for `GROUND`. The theorem is `checkInference_sound`: an accepted certificate for `t` gives `Infers R g t`. It names no interpretation. `Infers` also holds for the triples of `g`. The draft's *inference graph* leaves those out, so the conformance tests subtract `g`.

`DATA` blocks are rules without premises, so they are not in `M₀`. That agrees with the draft, where `GROUND` does not see them.

- motivated_by [[decisions#Absence by countermodel, not by query]]: that decision refuses closed-world absence for *entailment*, and still stands.
- **Alternative rejected:** `NOT` as an axiom over interpretations. Models may make more true than the data says, so it would derive nothing or the wrong thing.
- **Alternative rejected:** certify absence by countermodel here. A countermodel shows that a triple is not entailed; `NOT` asks whether the lower strata derive it. With a least model at hand, membership is the simpler question.

### Closed sets certify absence

For each stratum below the last one used, the certificate lists all facts `Mᵢ`. The checker verifies:

1. every fact not in the stratum below has a derivation in the certificate, so `Mᵢ` has nothing extra;
2. for every rule of the stratum and every match of its body in `Mᵢ`, the head is in `Mᵢ`, so nothing is missing.

With both, `Mᵢ` *is* the stratum's model (`stratum_exact`), and `NOT` becomes a lookup. The last stratum needs only (1), for the query.

- **Alternative rejected:** the checker recomputes the strata itself. It would be right, but its joins and indexes would enter the trusted proofs, and a certificate would carry nothing.
- **Consequence:** certificates are as large as the relevant part of the lower strata. Keeping only predicates that a negated pattern depends on bounds that part. The checker computes this set from the rules. If the certificate could name it, a finder could leave out a fact and declare it irrelevant, and `NOT` would hold wrongly.

### Stratification is checked, not trusted

The certificate gives a stratum number per rule. The checker verifies the draft's condition on it: a rule is at least as high as every rule whose head may match its body, and higher when the match is under `NOT`. "May match" is unification of patterns. Any numbering that passes gives the same `Infers` (`infers_strata_indep`), so the finder's choice does not matter.

### Elpi negation only over finished strata

A `NOT` becomes an Elpi goal that succeeds when the inner pattern has no solution among the facts of lower strata, placed after the premises that bind its shared variables. Elpi's own negation as failure over a growing fact set would depend on the order of rounds.

- motivated_by [[decisions#Elpi finds, Lean checks]].

### Its own verdict

The verdict is `inferred`, never `proven`, with the field `"semantics": "closed-world"` and the theorem `checkInference_sound`. The envelope has a regime of its own, so an entailment checker rejects it and the reverse.

## Constraints

- SPARQL 1.2 RL, W3C Working Draft of 22 December 2026, §4.3, §4.4 and §6 (must).
- [[decisions#Axiom-clean library]] binds every theorem (must).

## Risks / Trade-offs

- **Users read `inferred` as true in the world.** → The human output says "in the inference graph of this data; adding data can withdraw it". Policy and gate do not accept it.
- **The closure check joins in trusted code.** → It uses the plain nested-loop definition, proven directly, with a budget; indexes come later with an equality proof, as for SHACL.

## Open Questions

- Should the base graph be allowed to be a certified RDFS closure, so that `NOT` sees inferred types? The judgement composes, but the claim needs careful wording.
