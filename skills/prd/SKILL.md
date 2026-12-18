---
name: prd
description: >-
  Generate high-quality Product Requirements Documents (PRDs) for software
  systems and AI-powered features. Includes user stories, technical
  specifications, and risk analysis.
---

# Product Requirements Document (PRD)

## Overview

Design comprehensive, production-grade Product Requirements Documents (PRDs)
that bridge the gap between business vision and technical execution. This skill
works for modern software systems, ensuring that requirements are clearly
defined.

## When to Use

Use this skill when:

- Starting a new product or feature development cycle
- Translating a vague idea into a concrete technical specification
- Defining requirements for AI-powered features
- Stakeholders need a unified "source of truth" for project scope
- User asks to "write a PRD", "document requirements", or "plan a feature"

---

## Operational Workflow

### Phase 1: Discovery

Read the brief and any supplied materials first. Draft directly when they
establish the problem, intended users, and desired outcome. Ask a focused
question only when its answer would materially change scope, acceptance
criteria, or feasibility. Mark other unknowns as open decisions in the draft.

### Phase 2: Analysis & Scoping

Synthesize the user's input. Identify dependencies and hidden complexities.

- Map out the **User Flow**.
- Define **Non-Goals** to protect the timeline.

### Phase 3: Technical Drafting

Use the user's requested format or the PRD outline below.

---

## PRD Quality Standards

### Requirements Quality

Use concrete, measurable criteria. Avoid "fast", "easy", or "intuitive".

```diff
# Vague (BAD)
- The search should be fast and return relevant results.
- The UI must look modern and be easy to use.

# Concrete (GOOD)
+ The search must return results within 200ms for a 10k record dataset.
+ The search algorithm must achieve >= 85% Precision@10 in benchmark evals.
+ A keyboard user can focus each search result with Tab and open it with Enter.
```

---

## PRD Outline

Use the sections that apply to the product.

### 1. Executive Summary

- **Problem Statement**: 1-2 sentences on the pain point.
- **Proposed Solution**: 1-2 sentences on the fix.
- **Success Criteria**: Measurable outcomes, with a baseline or test method
  where available. Label proposed targets until stakeholders agree to them.

### 2. User Experience & Functionality

- **User Personas**: Who is this for?
- **User Stories**: `As a [user], I want to [action] so that [benefit].`
- **Acceptance Criteria**: For each story, give the conditions and observable
  results that determine whether it passes.
- **Non-Goals**: What are we NOT building?

### 3. AI System Requirements (If Applicable)

- **Tool Requirements**: What tools and APIs are needed?
- **Evaluation Strategy**: How to measure output quality and accuracy.

### 4. Technical Specifications

- **Architecture Overview**: Data flow and component interaction.
- **Integration Points**: APIs, DBs, and Auth.
- **Security & Privacy**: Data handling and compliance.

### 5. Risks & Roadmap

- **Phased Rollout**: Describe the release stages and what permits expansion.
- **Technical Risks**: Latency, cost, or dependency failures.

---

## Implementation Guidelines

### DO (Always)

- **Define Testing**: For AI systems, specify how to test and validate output
  quality.
- **Iterate**: Present a draft and ask for feedback on specific sections.

### DON'T (Avoid)

- **Invent Constraints**: Identify unresolved technology, budget, or timeline
  decisions when they affect the requirements.

---

## Example: Intelligent Search System

The targets below are illustrative proposals for a documentation-search pilot.

### 1. Executive Summary

Developers spend time guessing keywords to find answers in internal docs. Give
them a direct answer with a link to the supporting passage. In the pilot, aim to
reduce median time to a correct answer by 50% against keyword search on the same
tasks. Aim for at least 95% of citations to support the answer.

### 2. User Experience & Functionality

**Story.** As a developer integrating an API, I want to ask a question in my own
words so I can find and verify the documented behavior.

#### Acceptance criteria

- Given an answer in a document the developer can read, the response links to
  the passage that supports it.
- Given a question with no supporting passage in accessible documents, the
  response says that it could not find an answer.

**Non-goal.** The pilot covers published documentation. Source-code search is
outside its scope.

### 3. AI System Requirements

The answer generator uses the documentation search API. Test with 50 labeled
questions covering both answerable and unanswerable cases. A reviewer checks
each citation against its passage and records unsupported answers separately.

### 4. Technical Specifications

Send the query to the documentation index under the developer's identity. Pass
only accessible passages and their source links to the answer generator. Test
the same query with two accounts that have different document access.

### 5. Risks & Roadmap

A stale index can cite a superseded API behavior. Test a documentation change
before rollout and verify that the answer cites the revised passage. Start with
one API team. Expand when the pilot meets both proposed targets and the access
tests pass.
