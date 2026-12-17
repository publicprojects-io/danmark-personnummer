---
title: "Decisions: Personal Identification Number (CPR) (Denmark)"
identifier: danmark-personnummer
version: 0.1.0
status: accepted
---

# Decisions: Personal Identification Number (CPR) (Denmark)

Design decisions, in the style of architecture decision records. They hold for every
implementation of this specification.

## ADR-1: Report, never repair

- **Status**: accepted
- **Context**: A value that breaks a rule could be "fixed" by trimming, padding, re-casing or
  guessing, but a guess can turn one person's identifier into another's.
- **Decision**: Only separators are removed (`compact`). Every other problem is reported as an
  error kind, so the person who typed the value can correct it.
- **Consequences**: Validation never changes meaning. Callers decide how to word the message;
  the kind tells them which rule failed.

## ADR-2: Standalone packages

- **Status**: accepted
- **Context**: A validator is small, and a dependency is a supply-chain and maintenance cost.
- **Decision**: Every implementation has no runtime dependencies and shares no code with the
  other identifier packages; it carries its own copy of each helper it uses.
- **Consequences**: Some helper code is duplicated across packages; each package can be audited,
  vendored and released on its own.

## ADR-3: No check digit when none is published

- **Status**: accepted
- **Context**: This scheme publishes no check-digit algorithm (or publishes one that issued
  values do not always satisfy). Inventing or guessing one would reject valid values.
- **Decision**: `validate` applies the published format rules only, and never reports
  `Checksum`.
- **Consequences**: Fewer typing mistakes are caught than for a scheme with a check digit; no
  valid value is ever rejected by a guessed rule.

## ADR-4: Five fixed error kinds for the whole family

- **Status**: accepted
- **Context**: Applications often handle many identifiers and want one way to explain errors.
- **Decision**: Every package defines the same five kinds — `Characters`, `Length`, `Checksum`,
  `Date`, `Structure` — with the same fixed descriptions, even when some are unreachable.
- **Consequences**: One error-message table serves every identifier; this identifier reports
  `Characters`, `Length`, `Date`.

## ADR-5: The Rust crate is the reference, byte for byte

- **Status**: accepted
- **Context**: Languages model strings differently (UTF-8 bytes, UTF-16 units, code points), and
  edge cases such as non-ASCII input could otherwise give different answers.
- **Decision**: The algorithm is written from the Rust crate `danmark-personnummer`, lengths are UTF-8 byte
  counts, character tests are ASCII-only, and every implementation must give the Rust result for
  every input.
- **Consequences**: All implementations agree on every input, which the family checks by
  differential testing.
