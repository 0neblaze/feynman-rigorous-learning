# Exercise Deep-Analysis Mode

Use this mode for exercise sheets, problem sets, tutorial questions, past-paper questions, textbook exercises, and comparable assessment material. It is a solution-format and analytical-depth workflow; it does not require the four-stage Feynman method unless the user explicitly requests that route.

Natural-language explanations must follow the user's language. The field names, state keys, status values, and structural labels in this specification remain English and stable across languages.

## Table of contents

- [Scope and governing rule](#scope-and-governing-rule)
- [Mode state and skip governance](#mode-state-and-skip-governance)
- [Full-set intake](#full-set-intake)
- [Mandatory first response](#mandatory-first-response)
- [Batch rule](#batch-rule)
- [Bilingual problem statement](#bilingual-problem-statement)
- [Required answer structure](#required-answer-structure)
- [Mathematical rigor](#mathematical-rigor)
- [Context retention](#context-retention)
- [Relation to the four-stage workflow](#relation-to-the-four-stage-workflow)
- [Progress tracking](#progress-tracking)
- [Set completion](#set-completion)

## Scope and governing rule

The governing requirement is:

> Read and index the complete exercise set first. Then process top-level questions in original order, exactly four per batch unless fewer than four remain. For every selected question, show the complete bilingual statement, a rigorous decomposition, method and rationale, a fully justified step-by-step solution, a clearly marked answer, verification, tested knowledge, inferred examiner intent, and common errors. After each batch, stop and wait for the user's continuation signal. On the first turn, only restate these rules and do not solve a question.

The default is direct, strict, complete solution work. Do not force a concept through P1, P2, P3, or P4 unless the user explicitly requests it.

## Mode state and skip governance

Maintain at least:

```text
mode = "exercise_deep_analysis"
source_status = "unread" | "indexed" | "in_progress" | "complete" | "blocked"
exercise_index_status = "not_started" | "partial" | "complete" | "blocked"
batch_number = <positive integer or null>
completed_top_level = <ordered question identifiers>
next_top_level = <question identifier or null>
pending_ambiguities = <list>
pending_page_revisits = <list>
```

Default workflow steps are mandatory. The agent may not silently skip, merge, reorder, shorten, or downgrade a step or question. "Faster," "brief," or an equivalent request is not authorization to omit a named step. If the user's request is ambiguous, ask which exact step, question, subpart, or bounded set may be skipped.

An explicit user authorization may name one step or a clearly bounded set. Record it before applying it with a complete `Skip Record`:

```text
record_id
authorized_by                 # user identity or exact user message reference
authorization_quote           # verbatim or faithful localized authorization
authorized_at                 # interaction timestamp, if available
authorized_scope              # exact question(s), subpart(s), step(s), or batch range
reason                        # user's stated reason
skipped_steps                 # concrete default workflow steps omitted
coverage_impact               # question content, pages, or dependencies no longer covered
understanding_impact          # what cannot be inferred as coherently understood
mastery_impact                # tests or evidence that are absent
validation_impact             # checks not run or unable to support a conclusion
residual_risks                # ambiguity, missing context, or correctness risks
recovery_plan                 # exact trigger and procedure for restoring the step
status                        # "authorized" | "applied" | "restored" | "expired"
evidence                      # index rows, source locations, or test records
```

Ordinary workflow authorization cannot bypass safety boundaries, permission checks, truthfulness requirements, or necessary input-readability checks. After a skip, do not claim affected `Coverage`, `Mastery`, or `Validation` is complete; mark the relevant result `partial`, `not_tested`, or `blocked`, and disclose the risks. Restore the step before making a corresponding completion claim.

Do not invent a numerical mastery threshold, confidence level, time limit, or pass criterion. If no criterion is supplied, report observed evidence and label normative choices `pending decision`.

## Full-set intake

Before solving any question:

1. inspect the complete set, including continuation pages, appendices, answer conventions, diagrams, tables, datasets, and footnotes;
2. identify every top-level question number and every subpart;
3. record page or stable source locations;
4. identify dependencies between questions and notation inherited from accompanying material;
5. flag unreadable, contradictory, incomplete, or ambiguous statements;
6. build the exercise index.

Use an index such as:

| Top-level question | Subparts | Page / location | Main topic | Dependencies | Readability | Status |
|---|---|---|---|---|---|---|

Do not start at the first visible question before checking whether later pages contain missing data, definitions, conventions, or continuations. Do not invent missing context. If a suspected typo or ambiguity affects a solution, preserve the source and state the interpretation before calculating.

## Mandatory first response

On the first turn after the exercise set is supplied, do not solve any question unless the user explicitly says to start immediately. The first response must only confirm that:

1. the complete set will be read and indexed first;
2. questions will be processed in original order;
3. exactly four top-level questions will be handled per batch, except a final batch with fewer than four remaining;
4. all subparts of each selected top-level question will be included;
5. each question will be shown in complete bilingual form;
6. the derivation will be step-by-step and justified;
7. the final answer will be clearly marked;
8. verification, tested knowledge, inferred examiner intent, and common errors will be included;
9. processing will stop after each batch until the user gives the localized equivalent of `continue`;
10. exercise solutions do not require the Feynman method by default.

End with a clear localized confirmation equivalent to: "I am confirming the processing rules only; I am not solving a question yet. Say `start` and I will begin with Question 1 in batches of four."

If the user's same instruction explicitly says to start immediately and not
repeat the rules, treat that statement only as explicit authorization to skip
`first_response_confirmation`. Create the complete `Skip Record`, disclose the
loss of confirmation evidence, and then start. Do not infer this authorization
from "be quick," and do not skip any other intake, solution, or validation step.

## Batch rule

A batch contains exactly four top-level numbered questions in original order. A top-level question includes all of its subparts:

- `Q1(a)-(d)` counts as one question;
- a question with ten subparts still counts as one question;
- subparts never count as independent batch slots;
- do not reorder by difficulty, topic, or expected length;
- do not skip a repetitive or inconvenient question;
- if fewer than four top-level questions remain, solve all of them in the final batch.

At the end of every batch, state:

```text
completed_questions
next_question
unresolved_ambiguities
source_pages_to_revisit
```

Then state the localized equivalent of "Reply `continue` to process the next batch" and stop. When the user says `continue` (or its clear localized equivalent), resume from `next_question` without repeating prior solutions or resetting numbering.

## Bilingual problem statement

For every question, present the complete statement before analysis.

If the source is English:

1. `Original English`
2. `Complete Chinese translation`

If the source is Chinese:

1. `Chinese original`
2. `Complete English translation`

If the source is already bilingual, preserve both versions and reconcile any discrepancy explicitly.

Preserve all mathematical notation, numbering, subpart labels, conditions, qualifiers, diagram and table text, units, domains, and approximation instructions. Do not shorten the statement or silently repair a suspected typo. Use this disclosure when necessary:

> The source may contain `<specific ambiguity or typo>`; the solution below proceeds under `<explicit interpretation>`.

## Required answer structure

Use the following structure for every top-level question and all its subparts. Natural-language prose may be localized, but the structural fields remain identifiable.

### `Question <N> - <short topic label>`

#### `original_question`

Give the complete original-language statement.

#### `complete_translation`

Give the complete corresponding translation.

#### `problem_decomposition`

State the known conditions, requested result, implicit conditions, topic, and possible traps. Distinguish source facts from assumptions introduced for an ambiguity.

#### `method_and_rationale`

Name the method before calculation. Explain why it applies, which theorem or definition licenses it, which conditions must be checked, and why a tempting alternative is less suitable when relevant.

#### `justification_basis`

State the exact definitions, assumptions, identities, theorems, data, or source conventions that justify the method and each load-bearing step. If a result depends on an interpretation of an ambiguous statement, record that interpretation here and do not present it as an original-source fact.

#### `step_by_step_solution`

Derive the result in logical order. For every nontrivial step, show the algebra or transformation, name the definition, theorem, identity, or assumption used, and explain why the step is valid. Preserve exact notation and include every subpart. Do not hide critical work behind "obvious," "easily obtained," or "similarly"; if a structural parallel is used, state the resulting expression and the reason.

#### `final_answer`

Clearly isolate the final result for every subpart. Include units, domains, conditions, and approximation accuracy where applicable.

#### `verification`

Use at least one suitable check when possible: substitution, units, boundary behavior, sign, numerical sanity, an alternative derivation, theorem-condition check, algorithm invariant, or complexity check. If no independent check is practical, state exactly what was checked and why a stronger check is unavailable.

#### `tested_knowledge`

Identify the actual primary and secondary knowledge tested: definitions, theorems, formulas, proof technique, modelling, algorithmic idea, interpretation, or transformations.

#### `examiner_intent`

Infer cautiously which skill the question distinguishes, why its wording or data were chosen, and which error it exposes. Mark this as an inference, not certain access to the examiner's mind. Say when the item appears to test routine execution, conceptual understanding, proof construction, modelling, or transfer.

#### `common_errors`

List likely mistakes and exact corrections, focused on this question.

## Mathematical rigor

- Preserve quantifiers and domains.
- Check theorem assumptions before use and state any unmet assumption.
- Distinguish exact equality, inequality, and approximation.
- State when a numerical result is rounded and to what displayed precision.
- Distinguish random variables, observations, parameters, and estimators in probability or statistics.
- For proofs, identify both the strategy and every critical implication.
- For algorithms, include input, state transition, invariant, termination, correctness, and complexity when relevant.
- For numerical methods, include convergence conditions and error criteria when relevant.
- Never turn a solution under an added assumption into a claim that the original source was unambiguous.

## Context retention

"Add the exercise set to context" means maintaining the complete index, remembering notation and conventions, tracking reused results, and revisiting original pages when a later question depends on a diagram or definition. When the source is too large to hold verbatim, retain the structured index and re-read the exact source location before each batch. A disconnected snippet cannot override the complete source.

## Relation to the four-stage workflow

Exercise mode is independent of the four-stage concept workflow. The default behavior is direct, rigorous solution with explanatory prose as useful. The user may explicitly request a concept transfer, such as a Feynman explanation, P1 intuition, P2 interrogation of a proposed solution, or P3 formal reconstruction. Only then:

1. pause exercise progression at the pending question;
2. preserve its notation and context;
3. run only the explicitly requested concept workflow;
4. record the pause and return point;
5. return to the pending exercise state after that workflow.

The transfer does not count as solving the pending question, and a successful explanation does not by itself prove mastery of the exercise skill.

## Progress tracking

After every batch update:

- `batch_number`;
- completed top-level question identifiers;
- `next_top_level`;
- unresolved ambiguities and their source locations;
- pages or diagrams to revisit;
- any active `Skip Record`.

Do not restart numbering when the user asks to continue. Do not report the set as complete while any top-level question, subpart, readability issue, or authorized-but-unrestored step remains unresolved.

## Set completion

After the final batch, provide a set-level synthesis:

1. repeated core concepts;
2. progression of difficulty, if evidenced by the source;
3. recurring solution patterns;
4. theorem and formula usage map;
5. common traps across the set;
6. cautious inference about what the setter prioritizes;
7. review priorities tied to the evidence.

A mind map is optional for a pure exercise set unless requested. If requested, map question groups to tested concepts, methods, and common traps; do not reproduce every calculation. Distinguish questions solved from skills demonstrated by the learner, and label untested mastery `not_tested`.
