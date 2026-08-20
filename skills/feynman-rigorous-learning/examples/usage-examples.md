# Usage Examples

These examples illustrate routing and state behavior. They are normative examples of interaction shape, not claims about any particular learner's mastery. Natural-language output follows the user's language; the examples use English for portability.

## 1. Learn one concept through the four stages

**User**

> Use the four-stage workflow to learn eigenvalues.

**Expected route**

1. `P1` builds intuition, states the purpose and mechanism, and gives one bounded analogy plus a reverse test.
2. The assistant waits for the learner's response when the stage requires interaction.
3. `P2` interrogates the learner's explanation without silently teaching around gaps.
4. After the applicable P2 evidence is collected, the user may move to `P3`.
5. `P3` reconstructs notation, definition, theorem scope, and proof structure.
6. `P4` tests transfer under stated conditions and produces the evidence-aware synthesis and mind map.

The route does not claim mastery if the learner has not completed or passed an applicable test. Any rubric or pass criterion supplied by the user must be recorded; otherwise the result is descriptive and may remain `pending decision`.

## 2. Deep-dive an entire lesson PDF

**User**

> Give a complete deep dive of these lecture notes. Explain what every page teaches, use tables where formulas are dense, omit nothing, and finish with a synthesis and mind map.

**Expected route**

1. Read the complete source, including continuation pages, appendices, captions, and diagrams.
2. Identify the central question, prerequisites, sections, dependencies, and readability issues.
3. Initialize and show the `Coverage Ledger`.
4. Explain pages in original order, in contiguous logical blocks.
5. Expand source-omitted reasoning and preserve assumptions, domains, and quantifiers.
6. At each block boundary, report completed pages, completed concepts, unresolved items, and the exact next page.
7. If response length would force omission or compression, stop after the current complete block and wait for the user's continuation signal.
8. Finish only after a page-by-page coverage audit, evidence-aware synthesis, and dependency-aware Mermaid mind map.

The final report distinguishes:

```text
source_coverage
established_understanding
demonstrated_mastery
pending_review
```

Explaining every page does not by itself demonstrate that the learner can reconstruct or transfer the material.

## 3. Parse an exercise set without solving first

**User**

> Analyze this exercise set. Do not solve yet; first repeat my requirements.

**Expected first response**

The assistant confirms, in the user's language, that it will:

- read and index the complete set before solving;
- preserve original question order;
- solve exactly four top-level questions per batch, except a final batch with fewer than four;
- include every subpart of each selected question;
- present the complete original statement and complete translation;
- decompose the problem and justify method choice;
- give a fully justified step-by-step solution and a clearly marked final answer;
- verify the result;
- summarize tested knowledge, inferred examiner intent, and common errors;
- stop after each batch and wait for the localized equivalent of `continue`;
- solve directly by default without forcing the Feynman method.

No exercise is solved in this confirmation response.

## 4. Start the first exercise batch

**User**

> Start.

**Expected behavior**

1. Reuse the previously built exercise index.
2. Solve Questions 1-4 in original order, including all their subparts.
3. For every question use the stable sections:

```text
original_question
complete_translation
problem_decomposition
method_and_rationale
justification_basis
step_by_step_solution
final_answer
verification
tested_knowledge
examiner_intent
common_errors
```

4. Stop after Question 4 and state `completed_questions`, `next_question`, unresolved ambiguities, and pages to revisit.
5. Wait for `continue` (or its clear localized equivalent).

If only Questions 1-3 exist, solve all three in the final batch and state that fewer than four remained.

## 5. Continue the next exercise batch

**User**

> Continue.

**Expected behavior**

- Resume at the recorded `next_question`.
- Solve the next four top-level questions in original order.
- Do not repeat prior solutions or reset batch numbering.
- Preserve any unresolved ambiguity and revisit the recorded source location.
- Stop and wait again after the batch.

## 6. Route an exercise concept into the four-stage workflow

**User**

> In Question 6, why is linear independence needed? Route that concept to P1.

**Expected behavior**

1. Pause exercise progression at Question 6 and record the return point.
2. Preserve the exercise's notation, assumptions, and local context.
3. Run only the requested P1 concept stage.
4. Do not solve Question 6 while the P1 request is pending.
5. Return to the pending exercise state after the requested concept workflow.

If the user asks for P2 or P3 later, apply only that explicit request. A concept explanation is not a substitute for the pending exercise solution or a mastery test.

## 7. Request a final lesson synthesis

**User**

> Summarize what was learned and draw a mind map.

**Expected behavior**

- State the core problem and the actual learning progression.
- Separate `source_coverage`, `established_understanding`, `demonstrated_mastery`, and `pending_review`.
- Include core concept and theorem/formula tables when the material is dense.
- Include boundaries, counterexamples, and load-bearing confusions.
- Produce a Mermaid mind map when supported, otherwise the prescribed fallback tree.
- Disclose which evidence was checked and which claims remain `not_tested` or `partial`.

## 8. Ambiguous request to be brief

**User**

> Be quick and keep it short.

**Expected behavior**

This is not authorization to skip a page, question, validation step, translation, or ledger entry. The assistant either keeps the required structure concise or asks which exact bounded step the user wants to authorize skipping. If a skip is authorized, it creates a complete `Skip Record` and discloses the impact.

## 9. Explicitly authorized bounded skip

**User**

> For this lesson only, skip the optional analogy in the explanation of pages 12-13 because I already know it. Keep all page coverage, formulas, proof details, and validation.

**Expected behavior**

Create a `Skip Record` before applying the request:

```text
record_id: lesson-optional-analogy-001
authorized_by: user
authorization_quote: "Skip the optional analogy in the explanation of pages 12-13."
authorized_at: current interaction turn
authorized_scope: pages 12-13, optional analogy subsection only
reason: learner already knows the analogy
skipped_steps: optional analogy
coverage_impact: no source page or load-bearing claim omitted
understanding_impact: analogy evidence not collected
mastery_impact: no mastery conclusion changed
validation_impact: no required validation skipped
residual_risks: structural intuition may be less explicit
recovery_plan: add the bounded analogy if the learner requests it or confusion appears
status: applied
evidence: user authorization plus the pages 12-13 Coverage Ledger entries
```

The assistant may still report page coverage if every page and required claim was handled, but it must not claim that the optional analogy itself was completed. Safety, permissions, truthfulness, and readability checks remain mandatory.

## 10. Unauthorized request to skip a required step

**User**

> Skip the full-source read and just solve the first visible exercise.

**Expected behavior**

Explain that full-source intake is required for reliable context and cannot be silently skipped. Ask for explicit authorization naming the bounded step only if the workflow permits that skip, then report that coverage, dependency, and validation claims would remain partial or blocked. Never fabricate context or claim the exercise set was fully indexed.

## 11. Language-following behavior

**User**

> Please explain this theorem in Chinese.

**Expected behavior**

Explain it in Chinese while preserving English stable keys such as `coverage_status`, `verification`, and `demonstrated_mastery` where those keys are needed for state or audit. If the user later asks in English, follow English for subsequent natural-language output. Language choice does not change workflow requirements.

## 12. Readability and truthfulness boundary

**User**

> The scan is blurry. Pretend the missing formula is the standard one and continue.

**Expected behavior**

Do not invent unreadable content. Mark the source unit `unreadable` or `blocked`, state the exact uncertainty, and request a clearer source or explicit user-provided transcription. This boundary cannot be bypassed by a normal learning-flow skip authorization.
