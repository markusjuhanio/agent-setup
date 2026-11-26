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
3. **Create the output directory and rubric:** Before running any model, create one benchmark directory named `model-benchmark-<models>-<YYYYMMDD-HHMMSS>` under `<repo>/.agents/` when `.agents/` is git-ignored; otherwise use a temp directory outside the repo. In the directory name, `<models>` is the target model/effort IDs joined by `+` (for example `swe-2+swe-2-flash`). Save `rubric.md` in that directory with the exact prompts, required facts, and format constraints for each question so scoring stays objective and is not tuned to observed answers.
4. **Run 1 round:** Execute 1 round of the 3 questions across every target model/effort variant. Run model calls in parallel using `devin -p "<question>" --model <model>` (the prompt is the value of `-p`; a bare positional argument is parsed as a path, not a prompt), but never run more than 5 parallel workers at the same time totally — if more runs are pending, wait for a running worker to finish before starting the next one.
5. **Pace requests with random delays:** Wait a randomized interval before starting the next run so back-to-back calls do not trigger rate limits. Keep the interval short — for example 3 to 10 seconds; do not let a single wait grow past about 15 seconds.
6. **Time and store outputs:** Measure wall-clock duration, exit status, delay, and timeout state for every run. Save each full stdout answer to `<model>-<question-id>.stdout.txt` and stderr to `<model>-<question-id>.stderr.txt` in the benchmark directory; save all timing metadata to `results.json`. Save the runner script or command list too when one is used. Never edit project files.
7. **Score answers manually:** Grade each response against the pre-defined required facts and format rules. Inspect unclear phrasing manually because valid answers can use different wording while still satisfying the fact.
8. **Report results:** Write `report.md` in the benchmark directory with the method, timing table, per-question notes, scoring details, conclusion, and role suggestions. Then output a compact table with columns `Model`, `Median`, `Fastest`, `Slowest`, `Facts`, and `Format`, followed by important wrong or missing details, a short conclusion in plain English, and role suggestions. Link the report file.
9. **Suggest role fit:** After the conclusion, compare each tested model/effort variant with `main agent`, `worker`, `scout`, `fast-review`, and `full-review`. Use only the observed speed, accuracy, and instruction-following results plus each role's job: `main agent` is the interactive session that runs the benchmark, `worker` changes files, `scout` does read-only research, `fast-review` handles small low-risk reviews, and `full-review` handles larger or riskier reviews. Role definitions live in `~/agent-setup/agents/`; keep suggestions short and say when this small test is not enough evidence.

## Output layout

Each benchmark uses one directory containing:

- `rubric.md` — questions, prompts, required facts, and format constraints, written before any run.
- `run_benchmark.py` or equivalent runner file — optional, but save it when a script is used.
- `results.json` — model, question, duration, delay, exit status, timeout state, and output filenames.
- `<model>-<question-id>.stdout.txt` and `.stderr.txt` — one pair per model/question run.
- `report.md` — full benchmark report, including conclusion and role suggestions.

## Gotchas

* Do not edit project files during the benchmark so repository state stays clean and reproducible.
* Do not rely solely on keyword or exact-string matching when grading; check wording manually for equivalent technical meanings.
* Keep random cooldowns in place between runs even when calls finish quickly to avoid rate limits.
