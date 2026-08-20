# Learning Synthesis and Mind-Map Specification

Use this reference after completing a whole lesson, completing the final phase of the concept workflow, completing an exercise set when a set-level summary is due, or when the user explicitly asks for a learning summary and mind map.

Natural-language prose and labels intended for the learner must follow the user's language. The evidence categories, state keys, status values, and structural field names below are English and stable.

## Table of contents

- [Purpose and evidence boundary](#purpose-and-evidence-boundary)
- [Mode state and skip governance](#mode-state-and-skip-governance)
- [Evidence categories](#evidence-categories)
- [Required final synthesis](#required-final-synthesis)
- [Core concept and theorem tables](#core-concept-and-theorem-tables)
- [Mastery status](#mastery-status)
- [Mind-map content rules](#mind-map-content-rules)
- [Mermaid format](#mermaid-format)
- [Fallback tree](#fallback-tree)
- [Lesson, concept, and exercise organization](#lesson-concept-and-exercise-organization)
- [Validation disclosure](#validation-disclosure)

## Purpose and evidence boundary

The synthesis compresses a learning interaction without overstating what the evidence supports. "The material was explained," "the learner built a coherent explanation," and "the learner demonstrated mastery" are different claims. A complete synthesis must preserve that distinction.

The mind map answers:

> How did this lesson, concept, or exercise set unfold from its starting problem through dependencies, formal structure, use, and boundary?

Do not turn a list of headings into a causal map, invent dependencies, or imply that a solved example proves transferable mastery.

## Mode state and skip governance

Maintain at least:

```text
mode = "learning_synthesis"
source_coverage = "complete" | "partial" | "blocked"
established_understanding = "evidenced" | "partial" | "not_evidenced"
demonstrated_mastery = "evidenced" | "partial" | "not_tested" | "blocked"
pending_review = <list>
mind_map_format = "mermaid" | "fallback_tree"
```

Default synthesis steps may not be silently skipped, merged, or downgraded. A request to be "faster" or "shorter," or a general request for speed or brevity, is not authorization to remove a category or validation disclosure. If the user explicitly authorizes a named step or clearly bounded set, record a complete `Skip Record` before applying it:

```text
record_id
authorized_by                 # user identity or exact user message reference
authorization_quote           # verbatim or faithful localized authorization
authorized_at                 # interaction timestamp, if available
authorized_scope              # exact synthesis section, evidence category, or map branch
reason                        # user's stated reason
skipped_steps                 # concrete synthesis steps omitted
coverage_impact               # source claims absent from the summary or map
understanding_impact          # relationships not coherently connected
mastery_impact                # learner evidence not reviewed
validation_impact             # checks or provenance not run
residual_risks                # overclaiming, omitted boundary, or dependency risk
recovery_plan                 # exact trigger and procedure for restoring the step
status                        # "authorized" | "applied" | "restored" | "expired"
evidence                      # ledger rows, answers, tests, or source locations
```

An ordinary workflow skip cannot bypass safety boundaries, permission checks, truthfulness requirements, or necessary input-readability checks. After a skip, mark the affected `Coverage`, `Mastery`, or `Validation` as `partial`, `not_tested`, or `blocked`; do not claim it is complete. Restore the skipped step before making the corresponding completion claim.

Do not invent numerical mastery thresholds, confidence levels, time limits, or pass criteria. If a standard is not supplied or justified by an authorized rubric, label it `pending decision` and report the observed evidence instead.

## Evidence categories

Use these categories explicitly, with stable English keys.

### `source_coverage`

What the lesson, PDF, exercise set, or source actually contains and what was accounted for. Cite page, section, question, or stable source locations. A page can be covered even when the learner has not yet demonstrated understanding.

### `established_understanding`

What the learner's own explanations, answers, reconstructions, or comprehension
checks support short of an independent transfer test. Include the reasoning
chain and its evidence. Assistant exposition alone is `not_evidenced`; do not
infer this category from source coverage or explanation delivery.

### `demonstrated_mastery`

What the learner successfully explained, formalized, solved, checked, or transferred under an explicit test or exercise. Identify the evidence and its scope. A correct answer to one routine item is not automatically evidence of general transfer.

### `pending_review`

What was not tested, answered incorrectly, left ambiguous, blocked by unreadability, or requires later review. Preserve open questions and the exact restoration action.

Use a compact evidence table when useful:

| Claim | Evidence location | Scope | Status | Limitation |
|---|---|---|---|---|
| `source_coverage` | page / section / question | material accounted for | `complete` / `partial` / `blocked` | unreadable or omitted source |
| `established_understanding` | learner explanation / answer / comprehension check | relationships connected | `evidenced` / `partial` / `not_evidenced` | exposition-only or gaps |
| `demonstrated_mastery` | learner test / solution / transfer | tested skill | `evidenced` / `partial` / `not_tested` / `blocked` | task scope and conditions |
| `pending_review` | open item / ledger row | unresolved material | `open` | restoration trigger |

## Required final synthesis

Use the following sections unless a user-authorized `Skip Record` states otherwise.

### `core_problem`

State in one concise paragraph what the lesson, concept, or exercise set is trying to solve. Include the motivating limitation or decision when the source provides it.

### `learning_progression`

Give a causal or dependency chain rather than a list of headings:

```text
problem -> objects -> definitions -> mechanism -> result -> application -> boundary
```

Use actual source content. Mark inferred links as inference and do not add unsupported arrows.

### `core_concepts`

Summarize the essential objects, notation, relationships, and reasoning methods. Use the concept table in the next section when the material is dense.

### `core_results`

Summarize important formulas, theorems, proof architecture, algorithmic invariants, or solution patterns, including assumptions and scope.

### `learning_gains`

State what was newly encountered, connected, formalized, applied, or tested. Separate content exposure from learner evidence.

### `load_bearing_confusions`

List only high-impact confusions, such as similar definitions, hidden assumptions, quantifier changes, sign conventions, domain restrictions, implication direction, or approximation versus equality.

### `boundaries_and_counterexamples`

State where the principal statements cease to apply, which assumptions are necessary, and which counterexamples or failure modes were established. Do not invent a counterexample that the source or analysis does not support.

### `mastery_status`

Report `demonstrated_mastery` separately from source coverage and established understanding. Include tested scope, task conditions, and remaining untested transfer. Use `not_tested` when no evidence was collected.

### `compressed_recap`

Use 3-6 sentences to compress the main logical chain without deleting its assumptions or boundary. This is a compression of evidence, not a replacement for the audit.

## Core concept and theorem tables

For related concepts, use:

| Concept | Formal meaning | Intuitive meaning | Role | Dependency |
|---|---|---|---|---|

For formulas, theorems, or algorithms, use:

| Formula / theorem / algorithm | Preconditions | Meaning | Mechanism or proof idea | Use and scope |
|---|---|---|---|---|

The tables must preserve domains, quantifiers, assumptions, and dependencies. They are navigation aids, not substitutes for the explanation needed to understand a load-bearing relation.

## Mastery status

Use evidence-calibrated statements such as:

- `source_coverage = complete`: every readable source unit is accounted for;
- `source_coverage = partial`: one or more units remain pending, unreadable, or blocked;
- `established_understanding = evidenced`: learner responses contain a coherent explanation or reconstruction of the stated scope;
- `established_understanding = partial`: important connections remain unestablished;
- `established_understanding = not_evidenced`: only exposition or source coverage is available, without learner evidence;
- `demonstrated_mastery = evidenced`: the learner produced relevant successful evidence under stated conditions;
- `demonstrated_mastery = partial`: some tested skills succeeded, but the stated scope is incomplete;
- `demonstrated_mastery = not_tested`: no learner test supports a mastery claim;
- `demonstrated_mastery = blocked`: a necessary test or input could not be performed.

These are descriptive statuses, not scientifically validated cutoffs. Do not convert them into percentages, confidence levels, or time limits without an authorized, evidence-backed rubric.

## Mind-map content rules

Include, when present and supported by evidence:

- the starting problem and motivating limitation;
- prerequisites;
- intuitive mechanism;
- mathematical objects and notation;
- formal definitions and key conditions;
- formulas, theorems, and proof architecture;
- representative examples and applications;
- boundaries, counterexamples, and failure conditions;
- common errors;
- transfer tests and the next topic or dependency.

The map must not merely copy slide titles, include every low-level algebra line, invent dependencies, or use vague nodes such as `important content` or `other`. Keep each node concise enough to remain readable. Include only branches that help answer how the material unfolds.

## Mermaid format

Use Mermaid when supported. Replace every placeholder with evidence-backed content and keep labels concise:

```mermaid
mindmap
  root((Lesson or concept))
    Starting problem
      Motivation
      Limitation of prior approach
    Prerequisites
    Intuitive mechanism
      Step one
      Step two
    Mathematical objects
      Object A
      Object B
    Formal definitions
      Condition one
      Condition two
    Formulas and theorems
      Core formula
      Theorem
        Assumptions
        Conclusion
        Proof architecture
    Examples and applications
    Boundaries and counterexamples
    Common errors
    Transfer and next topic
```

Do not add a node merely because the template contains it. If a branch was not present or tested, omit it or mark it `not_tested` in the surrounding synthesis rather than implying evidence.

## Fallback tree

If Mermaid is unsupported, use a text tree with the same dependency order:

```text
Lesson or concept
|-- Starting problem
|   |-- Motivation
|   `-- Limitation of prior approach
|-- Prerequisites
|-- Intuitive mechanism
|-- Mathematical objects
|-- Formal definitions
|   |-- Condition one
|   `-- Condition two
|-- Formulas and theorems
|   `-- Proof architecture
|-- Examples and applications
|-- Boundaries and counterexamples
|-- Common errors
`-- Transfer and next topic
```

The fallback must be equally evidence-aware and must not become a flat heading list.

## Lesson, concept, and exercise organization

For a full lesson, emphasize teaching progression plus conceptual dependencies:

```text
page / section sequence + conceptual dependencies
```

For a single concept, emphasize:

```text
purpose -> mechanism -> formal structure -> use -> boundary
```

For an exercise set, when a map is requested, organize:

```text
question group -> tested concept -> method -> common trap
```

Do not let a map collapse solved exercises into a claim that the learner demonstrated transfer. Link each mastery claim to the relevant learner evidence.

## Validation disclosure

End with a short `validation_disclosure` that states:

1. which source units, explanations, tests, and checks were reviewed;
2. which pages, questions, or dependencies were unreadable, skipped, or unresolved;
3. what the mind map represents and what it intentionally omits;
4. which claims remain `not_tested`, `partial`, `blocked`, or `pending decision`;
5. the exact restoration action for any active `Skip Record`.

A synthesis is complete only when its evidence categories and validation disclosure are present. It may still report partial coverage or untested mastery; completeness of reporting is not a claim of learning success.
