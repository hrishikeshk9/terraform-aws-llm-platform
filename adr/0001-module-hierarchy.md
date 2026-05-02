# ADR 0001 — Terraform Module Hierarchy

**Status:** Accepted  
**Date:** 2024-06

See the full decision record with context and trade-off analysis in [architecture-decision-records/infrastructure/0002-terraform-module-hierarchy.md](https://github.com/hrishikeshk9/architecture-decision-records/blob/main/infrastructure/0002-terraform-module-hierarchy.md).

## Summary for this repo

This repository uses a three-tier Terraform module hierarchy:

**`modules/` (primitive + service):** Reusable modules with stable interfaces. Changes here require review from the platform team. Breaking changes (removing or renaming an output or variable) require a version bump and migration notice.

**`examples/` (root):** Instantiate modules with environment-specific values. `minimal`, `production`, and `multi-tenant` examples call the same modules with different variable values — ensuring environment consistency by construction.

The three-tier distinction (root / service / primitive) collapsed to two levels here because the modules in this repo are narrow (LLM platform specific). A separate primitive layer (VPC, IAM role, S3 bucket as individual modules) would add indirection without benefit at this scope. When integrating with a broader IaC codebase, the modules here should be consumed as service modules within a larger three-tier hierarchy.

## Blast radius

A change to `modules/llm-serving/` only affects the vLLM deployment. It does not touch networking, IAM, or observability. This is the key benefit: safe, reviewable, bounded-impact changes.
