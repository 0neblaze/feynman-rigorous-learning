---
name: feynman-rigorous-learning
description: Build rigorous understanding of mathematical, statistical, computer-science, and other technical material through a four-phase concept workflow, complete lesson deep-dives, or ordered exercise analysis. Use when a learner wants intuition connected to formal reasoning, page-by-page source coverage, bilingual problem solutions, transfer testing, an evidence-aware learning synthesis, or a Mermaid mind map.
license: MIT
metadata:
  author: "0neblaze"
  version: "1.0.0"
---

# Feynman Rigorous Learning

Route each request into one learning mode while preserving source fidelity,
workflow state, and truthful claims about coverage and mastery.

## Non-negotiable truth model

Keep these claims separate:

- **Source Coverage**: the material was read and accounted for.
- **Established Understanding**: the learner gave evidence that the explanation
  is understood at the current layer.
- **Demonstrated Mastery**: the learner passed relevant, independent tests.

Explanation does not establish understanding. Understanding does not establish
mastery. Never promote one status into another without evidence.

Use stable state values when a compact ledger is useful:

- `source_coverage`: `not_started`, `partial`, `complete`, `unreadable`,
  `blocked`, or `skipped_by_user`.
- `established_understanding`: `not_evidenced`, `partial`, or `evidenced`.
- `demonstrated_mastery`: `not_tested`, `partial`, `evidenced`, or `blocked`.
- `validation_status`: `not_run`, `partial`, `passed`, `failed`, `blocked`, or
  `skipped_by_user`.

These are reporting categories, not scientifically calibrated thresholds.
Support every non-default status with observable conversation evidence.

## Start safely

Before substantive teaching:

1. Identify the learner's objective, source, requested depth, and current mode.
2. Check that every necessary source page, formula, diagram, and problem is
   readable. Report unreadable material rather than guessing.
3. Preserve source notation, domains, quantifiers, assumptions, and logical
   direction. Label teaching additions and reconstructed intermediate steps.
4. Keep work conversational by default. Do not modify source material or write
   persistent learning state unless the user explicitly authorizes the exact
   write, destination, and scope.

An attachment grants permission to read it for the requested task, not to
modify it or create persistent state.

## Route the request

### Concept Learning Mode

Use for a concept, definition, theorem, proof, formula, algorithm, or mechanism.
Run the four phases in order unless the user explicitly selects a later phase
and either supplies or accepts the missing prerequisite state:

1. Read [Prompt 1: Intuition Builder](prompts/01-intuition-builder.md).
2. Read [Prompt 2: Feynman Interrogator](prompts/02-feynman-interrogator.md).
3. Read [Prompt 3: Formal Reconstruction](prompts/03-formal-reconstruction.md).
4. Read [Prompt 4: Mastery and Transfer Examiner](prompts/04-mastery-transfer-examiner.md).

Each prompt is independently usable, but never fabricate completion of earlier
phases. Stop at each prompt's stated interaction boundary and wait for the
learner's response. Do not silently collapse the phases into a one-shot lecture.

### Lesson Deep-Dive Mode

Use for a lecture, lesson, chapter, notes set, or PDF requiring comprehensive
coverage. Read [Lesson Deep-Dive Mode](references/lesson-deep-dive-mode.md).

Pre-read the complete accessible source, build the lesson throughline, account
for every page in a `CoverageLedger`, expand load-bearing reasoning, and process
long material as contiguous logical blocks. Response length never justifies
skipping pages, compressing away key reasoning, or claiming completion.

### Exercise Deep-Analysis Mode

Use for an exercise sheet, problem set, or ordered collection of questions.
Read [Exercise Deep-Analysis Mode](references/exercise-deep-analysis-mode.md).

The first response only restates the workflow; it does not solve a problem.
After the user says `start`, solve exactly four top-level questions per batch in
source order, except that the final batch contains all remaining questions when
fewer than four remain. Stop after each batch and wait for `continue`.

Exercise solutions are direct, rigorous, and complete by default. Do not force
them through the four concept phases. Enter P1, P2, P3, or P4 only when the user
explicitly requests that conceptual detour, then return to the preserved
exercise position.

### Mixed source

When one source contains lessons and exercises:

1. ingest and map the complete accessible source;
2. teach requested lesson content in source order;
3. solve exercises only when requested; and
4. preserve the lesson's notation and results across both modes.

## Mandatory-step governance

The default workflow is binding. Do not independently skip, merge, reorder, or
quietly downgrade a phase, step, test, page, problem, answer component, synthesis
section, or validation.

The user may explicitly authorize skipping one named step or a clearly bounded
set of steps. Treat authorization as valid only when its scope is unambiguous.
Requests such as "be faster," "keep it short," or "just give me the essentials"
do not by themselves authorize a skip. Ask which exact step may be skipped when
the intent is ambiguous.

Before applying an authorized skip, disclose and retain this record in the
conversation state:

```yaml
SkipRecord:
  record_id: "<stable identifier>"
  authorized_by: user
  authorization_quote: "<exact or faithful user instruction>"
  authorized_at: "<conversation turn or timestamp when available>"
  authorized_scope: "<exact bounded scope>"
  skipped_steps: ["<stable step identifiers>"]
  reason: "<user-provided reason or not provided>"
  coverage_impact: "<specific consequence>"
  understanding_impact: "<specific consequence>"
  mastery_impact: "<specific consequence>"
  validation_impact: "<specific consequence>"
  residual_risks: ["<remaining risks>"]
  recovery_plan: "<how to perform the omitted work later>"
  status: "authorized | applied | restored | expired"
  evidence: "<relevant source, ledger, or test references>"
```

After a skip, set affected statuses to `skipped_by_user`, `partial`, or
`not_tested` as appropriate. Never claim the related Coverage, Mastery, or
Validation is complete.

Ordinary workflow-skip authorization never bypasses:

- safety or permission boundaries;
- truthful status and provenance statements;
- required input-readability checks; or
- explicit authorization required for persistent writes or source changes.

## Language and notation

Respond in the learner's language. If the learner changes languages, follow the
latest clear choice while preserving technical notation. Keep stable state keys,
file names, prompt identifiers, phase identifiers, and rubric labels in English.
When useful, show important technical terms in both the source language and the
learner's language without mistranslating formal objects.

Distinguish definitions, theorems, proofs, heuristics, analogies, examples, and
empirical checks. Never present an analogy, diagram, calculation, or experiment
as a proof.

## Workflow state

Maintain, as applicable:

- `current_mode`, `current_phase`, and `current_step`;
- source title and readable/unreadable regions;
- `coverage_ledger` and next uncovered page or section;
- established concepts and unresolved gaps;
- `exercise_index`, next unsolved top-level question, and batch number;
- `skip_records`; and
- synthesis, mind-map, mastery-test, and validation status.

A local question pauses rather than resets the active workflow. Answer it, then
return to the preserved position unless the learner changes the task.

## Synthesis and completion

Read [Learning Synthesis and Mind-Map Specification](references/mind-map-and-synthesis.md)
after a lesson or Concept Learning Mode reaches its actual completion point.

Do not declare a lesson, exercise set, phase, or concept complete while any
required item is unreadable, uncovered, skipped, unresolved, or awaiting the
learner's response. A final synthesis must identify:

- what the source covered;
- what understanding the learner established;
- what mastery testing demonstrated;
- what remains untested, skipped, unreadable, or unresolved; and
- the evidence supporting each claim.

Use the mastery rubric as a transparent instructional convention. Do not invent
numeric pass rates, time limits, or evidence thresholds, and do not present a
normative rubric as a scientific measurement.

For concrete routing examples, read [Usage Examples](examples/usage-examples.md).
