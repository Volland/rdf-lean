## Context

- A `Rule` has a name, body patterns, guards and one head pattern. `g ∪ R ⊨ q` is entailment in every interpretation that satisfies `R`.
- SPARQL-RL defines an *inference graph*: the triples its evaluation adds. For rules without negation, assignment and aggregation this is the least closure of the base graph under the rules.
- Its negation and run-once rules are closed-world or order-dependent, so they have no reading as `g ∪ R ⊨ q`.

```
 .n3  --N3 subset-->  +-----------+     finder (Lean decide | Elpi)
                      | List Rule | -->  certificate --> checkQuery --> g + R |= q
 .srl --fragment--->  +-----------+
      \--NOT, GROUND--> add-stratified-rules (another judgement)
```

## Goals / Non-Goals

**Goals:** read the fragment exactly; refuse the rest by name; keep one `Rule` type and one theorem.

**Non-Goals:** negation, `SET`, aggregation, `IMPORTS`, printing rules as SPARQL-RL, and SHACL 1.2 Inference Rules (`sh:rule`), whose own appendix maps a profile to SPARQL-RL.

## Decisions

### SPARQL-RL is a second syntax for the same rules

The reader produces `List Rule`. The rules digest is taken from the canonical rendering of `Rule`, so an `.n3` and an `.srl` file with the same rules and names give the same digest and accept the same certificates.

- motivated_by [[decisions#Domain rules are trusted axioms]], [[decisions#Rules digest from a canonical rendering]].
- **Alternative rejected:** replace N3. Published examples, certificates and EYE's readers use it.

### Refused, never approximated

Each construct outside the fragment is an error naming the construct. A rule read with a different meaning would put a false axiom under a true theorem.

This covers filters. `Guard.valueCompare` holds only when both sides have values; SPARQL's `!=` also holds for two different IRIs, and `=` between variables also holds for equal IRIs. So the fragment has `<`, `<=`, `>`, `>=` between variables and literals, and `=` between a variable and a literal with a value; there both readings agree. `&&` at the top of a filter splits it. `!=` and `=` between variables need a term-equality guard, left for later.

### A rule with several head triples becomes several rules

`RULE ex:r { t1 . t2 } WHERE B` becomes `ex:r#1` and `ex:r#2` with the same body; one head triple keeps the plain name. An unnamed rule is `rule-N` and a ground triple of a `DATA` block is `data-N`, by position. A rule set is satisfied exactly when its split is.

- **Alternative rejected:** `Rule` with a list of heads. It touches every checker and digest for no expressive gain.

### Triple terms with variables in a head are refused

SPARQL-RL makes such rules run-once, because they can build ever deeper terms. The checker could accept them, but the closure would differ from SPARQL-RL's.

## Constraints

- SPARQL 1.2 RL, W3C Working Draft of 22 December 2026, §4 (syntax, well-formedness) and §6 (evaluation): becomes a constraint that binds `sparql-rl` (must).
- [[constraints#Notation3 rules]] keeps binding the N3 reader.

## Risks / Trade-offs

- **The draft was renamed and moved within weeks.** → The parser is one untrusted file; the constraint names the draft's date.
- **The fragment is small:** by a text search of the W3C suite of 23 December 2026, 20 of its 70 evaluation and example rule files use no `NOT`, `SET`, `GROUP`, `IMPORTS` or `GROUND`. → `add-stratified-rules` widens it.
