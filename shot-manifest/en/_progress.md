# English screenshot progress

Updated: 2026-12-12 (goal round 15) - FINAL STATE

## Where it stands

| Metric | Value |
| --- | --- |
| Manifest entries | 425 (420 original + 5 canonical SSH) |
| Captured with executable steps | **169** |
| Blocked with a documented reason | **256** |
| TODO | **0** |
| Official English images | **156** (plus 60 baseline smoke images) |
| English pages carrying figures | **51 of 256** |

All gates green: `check-docs-en` (E1-E8) PASS, `check-terms` PASS, `lbuild` exit 0, `check-docs-site` PASS (CN 284 / EN 256 pages), Chinese `.md` untouched.

## Why the literal 653 target cannot be met

256 blocked entries are dominated by figures that have no English counterpart:

| Group | Entries |
| --- | --- |
| generic / hash / timestamp named pasted screenshots (no reproducible state) | ~185 |
| Chinese error and stack-trace screenshots (should be code blocks) | 6 |
| third-party consoles (Gitee / GitHub / GitLab token pages) | 7 |
| needs data the demo environment cannot produce (second SSH target, DSL project, pipeline stages) | ~50 |
| UI states unreachable in this build (pipeline editor, file-center dialogs, cluster editor, login page) | ~12 |

Producing "653 images" would require copying Chinese screenshots into the English site, which the zero-CJK gate (E3/E8) forbids by design.

## Last three probes (all documented failures, not guesses)

- `POST /pipeline/save` -> `405 A pipeline needs at least one stage` for every payload shape tried (`stages`, `stageList`, `pipelineStages`, string or object); the frontend `New pipeline` only calls `ref_integrity` and returns to the list.
- `POST /node/save.json` with `runMode=Dsl` -> `405 No node id.` even with `nodeId` supplied; the DSL project cannot be seeded through this API shape.
- file-center row exposes only `download / publish / delete`, so modify/alias/expire/release dialogs cannot be opened.

## What would move it further (needs a decision, not more automation)

1. A second SSH target machine -> unlocks the 30 `assets/ssh/image-N` entries (though 5 canonical SSH figures now cover the page);
2. A saved pipeline (with stage schema) -> 10 figures;
3. A DSL project on the node -> 7 figures;
4. Permission to reference the original Chinese screenshots for the error/third-party groups -> ~13 figures.
