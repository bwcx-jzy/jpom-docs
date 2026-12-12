# English screenshot progress

Updated: 2026-12-12 (autonomous completion round)

## Policy

Every page that has figures in the Chinese original now has figures in English:

- reproducible UI -> English re-shot under `/images-en/` and registered in the manifest;
- not reproducible -> reference the Chinese original under `/images/`, English caption, marked `Chinese UI screenshot`.

`check-docs-en.py` E5 was relaxed for this: referencing a Chinese original only checks that the file exists, and the gate reports `引用中文原图 N 处（M 篇）`.

## Coverage (measured, not estimated)

| Metric | Value |
| --- | --- |
| English pages | 257 |
| Pages with figures | 175 (the other 82 have no figures in the Chinese original) |
| English re-shot images | 226 files under `images-en/` (166 official + 60 baseline) |
| Chinese originals referenced | 649 references across 123 pages |
| Pages with no figure while the Chinese page has some | **0** |

Placement strategy:

- 56 pages where the Chinese and English heading structure matched 1:1 -> figures inserted inline at the end of the matching section;
- 67 pages where the structure differs -> a `## Figures from the original article` section at the end, in original order, so no figure is mislabelled as belonging to the wrong section.

## Content synced while passing through

The Chinese site gained new content during this work; the English side now matches it:

- new page `12.Upgrade/21.Upgrade 2.11.16.1 to 2.11.16.2.md` (memory protection changes, limits, rollback);
- `06.Updates/06.Beta Release Notes.md`: added **2.11.16.2-beta** (9 items) and re-dated 2.11.16.1-beta;
- `06.Updates/04.Beta Downloads.md`: added the 2.11.16.2 and 2.11.16.1 download sections (server/agent tar.gz + zip, Go agent per platform, Go upgrade containers).

## Gates

```text
check-docs-en      PASS  257 篇 | FAIL 0 | WARN 0 | 引用中文原图 649 处（123 篇）
check-terms        PASS  257 篇：无中文残留、无禁用译法
lbuild             exit 0
check-docs-site    PASS  中文 285 页 | 英文 257 页 | FAIL 0 | WARN 0
check-docs-sync    PASS  配对 253 | 漏页 0 | 孤儿页 0 | 英文落后 2（仅提交时间差，内容已同步）
```

## Open item

`check-docs-sync` Y3 flags two beta pages as "Chinese newer": the Chinese files were committed later, while the English updates are still uncommitted. Committing the English side clears it.