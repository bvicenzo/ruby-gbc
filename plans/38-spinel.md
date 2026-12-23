# 38 — Spinel

**Status:** pending
**Depends on:** [32](32-cgb-performance-pass.md)
**Loop:** performance loop

## Goal

Compile the core with Spinel, matz's ahead-of-time compiler, and compare its speed with the JITs.

## In plain words

Instead of compiling while the program runs, compile everything before. An experiment, not a product.

## Context

ruby-nes' core ran unchanged under Spinel, headless, up to 2.75 times as fast as YJIT with type hints
([inherited findings](../docs/inherited-findings.md)).

## Scope

In: the CPU and frame workloads, compiled; the digests; the report.
Out: the window, and changes to the core that only Spinel needs.

## Design notes

This is why the core has no metaprogramming and no autoloader. Install the release of the day and record its version.

## Tasks

- [ ] Build Spinel and compile the CPU workload
- [ ] Compile the frame workload and compare the digests
- [ ] `docs/spinel.md`

## Acceptance criteria

- [ ] Digests equal to CRuby's, or what stops them is documented. **Milestone M10.**

## Open decisions

None yet.

## References

[Spinel](https://github.com/matz/spinel), ruby-nes' `docs/spinel.md` and plan 26

## Manual test

1. Run `bundle exec rake bench:spinel`. Expected: a table with Spinel beside the three configurations.

## Jargon

- **Ahead of time**: compiled before running.
