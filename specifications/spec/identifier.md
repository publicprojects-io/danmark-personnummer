---
title: "Identifier: Personal Identification Number (CPR) (Denmark)"
identifier: danmark-personnummer
version: 0.1.1
status: accepted
---

# Identifier: Personal Identification Number (CPR) (Denmark)

| | |
|---|---|
| Country | Denmark |
| Country (native) | Danmark |
| ISO 3166 code | `DK` |
| Identifier | Personal Identification Number (CPR) |
| Native name | Personnummer (CPR-nummer) |
| Check digit | none published; format rules only |
| Error kinds reported | `Characters`, `Length`, `Date` |

## Description

Ten-digit code in the form DDMMYY-SSSC: the first six digits encode the date of birth, the next three are a serial number whose final digit encodes sex (odd for men, even for women), and the last is a Modulus-11 check digit (no longer mandatory for validation of new CPR numbers).

## Where it is found

Danish health insurance card (sundhedskort), national ID, driving licence, passport, and most official correspondence.

## Validation is not verification

A value that passes `validate` is well formed. Only the issuing authority can say whether it was
issued, whether it is current, and to whom it belongs.

## References

- [Personal identification number (Denmark)](https://en.wikipedia.org/wiki/Personal_identification_number_(Denmark))
- Lily Design System `danmark-personnummer-input` and `danmark-personnummer-view` components, whose documented format
  and validator the family follows.
- The reference implementation, the Rust crate [`danmark-personnummer`](https://github.com/publicprojects-io/danmark-personnummer/tree/main/implementations/rust).
