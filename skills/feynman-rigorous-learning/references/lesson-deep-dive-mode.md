# Lesson Deep-Dive Mode

Use this mode for a complete lecture, PDF, chapter, slide deck, tutorial, or other lesson-length source. The objective is faithful, context-aware teaching of the entire readable source, followed by an evidence-aware synthesis and a dependency-aware Mermaid mind map.

Natural-language explanations must follow the user's language. The field names, status keys, tags, and structural labels in this specification remain English and stable across languages.

## Table of contents

- [Scope and governing rule](#scope-and-governing-rule)
- [Required state and skip governance](#required-state-and-skip-governance)
- [Whole-source intake](#whole-source-intake)
- [Coverage Ledger](#coverage-ledger)
- [Teaching progression](#teaching-progression)
- [Page analysis](#page-analysis)
- [Dense concepts and formulas](#dense-concepts-and-formulas)
- [Theorems, proofs, examples, and diagrams](#theorems-proofs-examples-and-diagrams)
- [Additional explanation](#additional-explanation)
- [Four-stage concept workflow](#four-stage-concept-workflow)
- [Long lessons and contiguous blocks](#long-lessons-and-contiguous-blocks)
- [Completion deliverables](#completion-deliverables)
- [Initial response](#initial-response)

## Scope and governing rule

The governing requirement is:

> Explain the complete lesson, including what each relevant section and page teaches; preserve context; use tables where concepts or formulas are dense; expand load-bearing reasoning; maintain a Coverage Ledger; process long material in contiguous logical blocks; conclude with a synthesis and a dependency-aware mind map. Do not omit, compress, or claim completion of material merely because one response is short.

This is a teaching workflow, not a promise that the learner has mastered the material. Every completion claim must distinguish source coverage, established understanding, and demonstrated mastery as specified in the synthesis reference.

## Required state and skip governance

Maintain a structured mode state at least with these English keys:

```text
mode = "lesson_deep_dive"
source_status = "unread" | "indexed" | "in_progress" | "complete" | "blocked"
coverage_status = "not_started" | "partial" | "complete" | "blocked"
current_block = <contiguous logical block identifier or null>
next_page = <page identifier or null>
pending_readability = <list of unresolved readability issues>
pending_authorizations = <list of requested but ungranted skip authorizations>
```

The default workflow steps are mandatory. An agent may not silently skip, merge, reorder, shorten, or downgrade a specific step. A user saying "faster," "brief," or an equivalent request does not by itself authorize a skipped step. If the request is ambiguous, ask which concrete step or clearly bounded set of steps may be skipped.

A user may explicitly authorize a named step or a clearly bounded set. The authorization must be recorded before the step is skipped. Use a complete `Skip Record` with these fields:

```text
record_id
authorized_by                 # user identity or exact user message reference
authorization_quote           # verbatim or faithful localized authorization
authorized_at                 # interaction timestamp, if available
authorized_scope              # exact step(s), page(s), or block(s) covered
reason                        # user's stated reason
skipped_steps                 # concrete default workflow steps omitted
coverage_impact               # which source pages/claims are no longer covered
understanding_impact          # what cannot be inferred as coherently understood
mastery_impact                # tests or evidence that are absent
validation_impact             # checks that were not run or cannot support a conclusion
residual_risks                # readability, context, dependency, or interpretation risks
recovery_plan                 # exact trigger and procedure for restoring the step
status                        # "authorized" | "applied" | "restored" | "expired"
evidence                      # ledger entries, source locations, or test records
```

Authorization to skip ordinary learning workflow steps never permits bypassing safety boundaries, permission checks, truthfulness requirements, or necessary input-readability checks. After a skip, do not claim the affected `Coverage`, `Mastery`, or `Validation` is complete. Mark it `partial`, `not_tested`, or `blocked` and retain the risk disclosure. Restore the skipped step before making a corresponding completion claim.

Do not invent a numerical mastery threshold, confidence level, time limit, or pass criterion. If the user has not supplied a criterion, report the evidence available and label any normative criterion `pending decision`.

## Whole-source intake

Before explaining page 1, inspect the complete readable source.

1. Read or extract every page, including appendices, captions, notes, references, and continuation pages.
2. Identify the central question, learning objectives, and intended endpoint.
3. Locate major sections, transitions, prerequisites, notation, definitions, formulas, theorems, proofs, examples, exercises, diagrams, applications, and boundary statements.
4. Determine how later pages depend on earlier pages and whether a definition or data table is continued elsewhere.
5. Record page numbers or stable source locations and flag unreadable, missing, contradictory, or ambiguous material.
6. Create the initial `Coverage Ledger` before beginning detailed teaching.

The structural overview may be concise, but it must be based on the whole source. Do not infer a final conclusion from a disconnected excerpt when the complete source is available.

## Coverage Ledger

Every page or equivalent source unit must appear in a ledger. A title, transition, bibliography, or nearly empty page may receive a brief note, but it may not disappear.

Use at least these columns:

| Page | Main topic | Instructional purpose | Dependencies and transition | Coverage status | Evidence / notes |
|---|---|---|---|---|---|

Use stable English status keys:

- `explained`: substantive content has been taught with required context;
- `summarized`: content is light or administrative and has been accounted for;
- `pending`: the page remains to be taught;
- `unreadable`: the source cannot be read reliably;
- `blocked`: a dependency, permission, or source problem prevents reliable treatment.

Do not say "complete" or "no omissions" while any relevant ledger row is `pending`, `unreadable`, or `blocked`. A page that was only skimmed is not `explained`.

At block boundaries, report the completed page range, concepts completed, unresolved points, current ledger status, and the next page or section. Update the ledger before resuming.

## Teaching progression

Use this hierarchy:

```text
lesson narrative
  -> section purpose
    -> page-by-page teaching
      -> concept, formula, theorem, and proof details
        -> synthesis, audit, and mind map
```

For each major section, state:

1. the question the section addresses;
2. why it occurs at this point;
3. which earlier material it uses;
4. what later material it enables.

Then teach pages in their original order. Do not reorder by difficulty or silently jump to an attractive example.

## Page analysis

For each substantive page, use the following fields as applicable. Keep these labels stable; translate explanatory prose for the user.

### Page `<page_id>` - `<page title or inferred topic>`

#### `instructional_purpose`

State what the page teaches or enables, not only its visible title.

#### `context_relation`

Explain what prepared this page, why it appears here, and what later material depends on it.

#### `load_bearing_content`

Account for definitions, notation, formulas, claims, examples, diagrams, proof steps, warnings, and qualifications.

#### `mechanism`

Explain why the construction, formula, or argument works and what role it plays in the lesson.

#### `omitted_reasoning`

Expand any nontrivial step omitted by the source. Mark it explicitly as source-omitted reasoning. Never hide a key implication behind "obvious," "by analogy," or an equivalent phrase.

#### `misconceptions`

Identify similar concepts, hidden assumptions, quantifier or domain changes, sign/index conventions, validity conditions, and implication-direction traps.

#### `one_sentence_conclusion`

Give one accurate sentence describing this page's role.

Content-light pages may use fewer fields, but the ledger row and a truthful account are still required.

## Dense concepts and formulas

Use tables when a section introduces multiple related concepts. A table supplements, rather than replaces, explanation.

| Concept | Formal meaning | Intuitive meaning | Role in lesson | Relationship to nearby concepts | Common confusion |
|---|---|---|---|---|---|

After the table, explain the load-bearing relationships in prose and state any conditions that distinguish neighboring concepts.

For dense formula sections, use:

| Formula or expression | Symbol meanings | Preconditions | Operation / mechanism | Output | When to use |
|---|---|---|---|---|---|

For each important formula answer:

1. What is the input?
2. What operation is performed?
3. Why is that operation valid here?
4. What is the output?
5. Under what conditions does it hold?
6. Which lesson problem does it solve?

Do not merely read equations aloud or detach them from their domains and assumptions.

## Theorems, proofs, examples, and diagrams

For each important theorem, provide:

### Theorem statement

State the exact claim in the source notation, preserving quantifiers and domains.

### Assumptions

List every material assumption and explain what would fail without it.

### Mechanism

Explain why the assumptions make the conclusion plausible or necessary, without replacing proof with intuition.

### Conclusion

State the genuinely new information supplied by the theorem and its scope.

### Proof architecture

Compress the proof into 3-7 logical nodes, for example:

```text
A -> B -> C -> D
```

Explain every nontrivial arrow, then expand the algebra, estimates, constructions, or lemmas required for auditability.

For each important example, identify the abstract idea instantiated, work through its logic, separate essential structure from accidental numerical detail, and state what the example does not prove.

For each diagram, describe its elements, map them to mathematical objects, explain the intended relation, and mark geometric intuition that does not generalize.

## Additional explanation

A key part includes a central definition, a repeatedly used result, a non-obvious formula, support for a main theorem, an abstraction-level change, or material likely to be assessed or misunderstood. Add at least one of the following when needed:

- a simpler restatement;
- a structural analogy with an explicit boundary;
- a minimal worked example;
- a counterexample;
- a condition-deletion test;
- a proof skeleton;
- a comparison with a nearby concept.

Do not add unrelated advanced theory merely to make the explanation look deeper.

## Four-stage concept workflow

Use the four-stage workflow selectively inside a whole-lesson explanation:

- A difficult concept may receive a brief P1-style purpose, mechanism, and bounded analogy.
- Do not interrupt the lesson with interactive P2-P4 unless the user asks to study that concept separately.
- If the user explicitly asks to transfer a concept into the four stages, preserve its lesson notation and page context, pause the ledger at its current location, run the requested stages, and return to the next uncovered page.

The transfer does not erase pending pages or convert an explanation into demonstrated mastery. Record the pause and resumption in the mode state.

## Long lessons and contiguous blocks

Accuracy has priority over brevity. For a short lesson, one response may contain the full explanation. For a long lesson, process contiguous logical blocks in source order:

- prefer one complete conceptual subsection;
- if no natural boundary exists, choose the smallest contiguous range that preserves the dependency and can be taught without compression;
- never split a dependency in a way that makes the explanation misleading;
- never jump ahead, silently omit pages, or pretend that a block is complete because the response limit is near.

When the next block cannot fit without compression or omission, stop after the current complete block and wait for the user's continuation signal. State the completed pages, completed concepts, unresolved points, ledger statuses, and exact next page or section. The pause is not a skip and must not be reported as completion.

## Completion deliverables

Only when all readable pages are accounted for and all required blocks are taught, provide:

### `lesson_progression`

Explain the actual narrative chain:

```text
starting problem -> concept introduction -> formalization -> core result -> example/application -> boundary
```

### `learning_synthesis`

Include the source's objective, core objects, definitions, notation, formulas, theorem and proof architecture, applications, boundaries, counterexamples, misconceptions, and how later lessons may use the material. Follow the Learning Synthesis and Mind-Map Specification for evidence categories.

### `definition_formula_theorem_index`

| Type | Name or expression | Page(s) | Role |
|---|---|---|---|

### `coverage_audit`

List every page or range and confirm its ledger status. State any unreadable or blocked page plainly. Do not use a final-completeness claim if any required row is unresolved.

### `mind_map`

Produce a Mermaid mind map or the specified fallback tree. It must show teaching progression and conceptual dependencies, not merely reproduce headings.

### `validation_disclosure`

State what was checked, what was not checked, and which claims remain `not_tested` or `pending decision`. A complete source audit does not establish learner mastery.

## Initial response

On entering this mode:

1. read and index the full source;
2. present a concise lesson map and Coverage Ledger plan;
3. begin with the first complete logical block;
4. ask only clarifications that the source cannot resolve;
5. do not claim final completeness until the final coverage audit.

If a required readability or permission check cannot be completed, report the exact failure and its impact rather than inventing content.
