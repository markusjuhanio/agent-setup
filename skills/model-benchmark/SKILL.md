---
name: model-benchmark
description: >-
  Benchmark arbitrary CLI models across 1 round of 3 repository questions with randomized
  cooldowns to avoid rate limits. Use when invoked with /model-benchmark or asked to
  benchmark models on a repository without modifying project files.
---

# model-benchmark

## Summary

Run repeatable benchmarks across user-specified models (for example `/model-benchmark swe-2 swe-2-flash opus-5.5`) and all of their available thinking effort levels over 1 round of 3 repository questions using `devin -p`, with randomized delays between runs to avoid rate limits and zero edits to project files.

## When to Use

* Running `/model-benchmark <models...>` to compare specific models or model/effort variants on a repository.
* Evaluating latency, fact accuracy, and instruction adherence across multiple models in 1 round of 3 questions.
* Testing models cleanly without modifying tracked project files or hitting rate limits.

## Steps

1. **Parse target models:** Read the model names passed to `/model-benchmark` (or from the prompt). For each model, expand it to all of its available thinking effort levels: effort is part of the model ID (for example `swe-2-high`, `swe-2-1-medium`), so list the variants with `devin models list --format json` and benchmark each model/effort combination separately. If the available effort levels cannot be determined, ask the owner which ones to use before running.
2. **Define the question set:** Prepare 3 repository questions covering simple fact lookups, multi-detail or reasoning questions, and instruction-following constraints.
3. **Record required facts upfront:** Write out the exact required facts and format constraints for each question before running any model so scoring stays objective and is not tuned to observed answers.
4. **Run 1 round:** Execute 1 round of the 3 questions across every target model/effort variant. Run model calls in parallel using `devin -p "<question>" --model <model>` (the prompt is the value of `-p`; a bare positional argument is parsed as a path, not a prompt), but never run more than 5 parallel workers at the same time totally — if more runs are pending, wait for a running worker to finish before starting the next one.
5. **Pace requests with random delays:** Wait a randomized interval before starting the next run so back-to-back calls do not trigger rate limits. Keep the interval short — for example 3 to 10 seconds; do not let a single wait grow past about 15 seconds.
6. **Time and store outputs:** Measure wall-clock duration for every run and save each full answer to a temporary file outside or ignored by project tracking, never editing project files.
7. **Score answers manually:** Grade each response against the pre-defined required facts and format rules. Inspect unclear phrasing manually because valid answers can use different wording while still satisfying the fact.
8. **Report results:** Output a compact table with median time, fastest and slowest time, correct required facts, and important wrong or missing details, followed by a short conclusion in plain English.

## Gotchas

* Do not edit project files during the benchmark so repository state stays clean and reproducible.
* Do not rely solely on keyword or exact-string matching when grading; check wording manually for equivalent technical meanings.
* Keep random cooldowns in place between runs even when calls finish quickly to avoid rate limits.
