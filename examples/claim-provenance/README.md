# Claims with a source and a date

An agent's memory should say where each claim comes from and when it was made. This example states that rule twice: for the write gate, with claims as nodes, and for the SHACL validator, with RDF 1.2 reifiers.

## At the gate

`shapes.ttl` closes `ex:Claim`: a claim has a subject (`ex:about`), an `ex:age`, at least one `ex:source` IRI, one `xsd:dateTime` `ex:date`, and no other predicate. A second shape makes every node with an `ex:age` a claim, so an age cannot get in without one. `memory.jsonl` is an empty memory.

```bash
leanrdf-gate admit --store memory.jsonl --shapes shapes.ttl --tx 1 --first-eid 1 --add admitted.nt
```

- `admitted`: a claim with a source and a date. Five records are written. Exit 0.
- `no-source`: rejected, `sh:MinCountConstraintComponent` on `ex:source`.
- `plain-date`: an `xsd:date` is not an `xsd:dateTime`, so `sh:DatatypeConstraintComponent`.
- `unlisted`: the claim also has `ex:confidence`, which the shape does not list: `sh:ClosedConstraintComponent`.
- `bare`: an age on a person, with no claim: `sh:ClassConstraintComponent`.

## With reifiers (SHACL 1.2)

`claims.ttl` writes each age as a triple and describes it through a reifier. `reified-shapes.ttl` uses `sh:reifierShape` with a closed shape, and `sh:reificationRequired`:

```bash
leanrdf-shacl validate --data claims.ttl --shapes reified-shapes.ttl
```

Alice's claim conforms. Bob's has no source, Carol's has an unlisted `ex:confidence`, and Erin's age has no reifier: each is one `sh:ReifierShapeConstraintComponent` result.

`sh:reifierShape` constrains the reifiers of the predicates that name it. "Every claim" therefore takes a closed shape, so that no other predicate gets in, with a reifier shape on each predicate it allows.

## Limit

The gate cannot admit reifiers. Its memory is a set of statement records, where a statement about a statement is a record about a record, and `rdf:reifies` is a reserved predicate. A gate shape with `sh:reificationRequired true` therefore admits no value on its path.
