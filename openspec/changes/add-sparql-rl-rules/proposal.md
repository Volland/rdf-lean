## Why

Domain rules are written in an N3 subset. W3C is standardizing a rules language, SPARQL 1.2 RL (Working Draft, 22 December 2026, the former "SHACL Rules"), with a readable SPARQL-like syntax and a test suite of its own. `add-domain-rules` rejected SHACL rules because they had no small Horn subset; SPARQL-RL has one: triple patterns and filters in a body, triple templates in a head. Reading that fragment gives LeanRDF's certificates, envelopes and policy decisions to rules written for any SPARQL-RL engine.

## What Changes

- `--axioms RULES.srl` wherever `--axioms RULES.n3` works, chosen by extension. The rules become the same `Rule` values, so no checker or theorem changes.
- The **certifiable fragment**: `RULE … WHERE` with triple patterns and comparison filters, `DATA` blocks, prefixes, base and version.
- Everything else in the grammar is parsed and refused by name and position: `NOT`, `SET`, `GROUP`, `GROUND`, `IMPORTS`, blank nodes in a head, and filters whose meaning differs.
- A cross-check against the W3C SPARQL-RL evaluation tests in the fragment.

## Capabilities

### New Capabilities

- `sparql-rl`: SPARQL-RL rule sets as domain rules: the fragment, its translation, naming, refusals and conformance.

### Modified Capabilities

None. `domain-rules` stays as it is; `sparql-rl` adds a second reader for its rules.

## Impact

**Code:** `LeanRDF/Parse/Rules/SparqlRL.lean` (new), the rules loader shared by `check/`, `decide/`, `policy/`, `sparql/` and `mcp/`, `wrappers/` documentation, `Tests/`.

**Requirements:** depends on [[openspec:domain-rules#Rule syntax]], [[openspec:domain-rules#Domain rules option]] and [[openspec:domain-rules#Axioms in the envelope]].

**tg.md sections touched:** [[decisions#N3 subset for domain rules]], [[decisions#Domain rules are trusted axioms]], [[simplifications#An N3 subset for domain rules]], [[changes#add-sparql-rl-rules]].

**Followed by:** `add-elpi-rule-search` (goal-directed search over these rules) and `add-stratified-rules` (`NOT` and `GROUND`).
