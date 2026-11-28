# Third-Party Notices

Unified Engineering Skills is an independent integration project. It is not
affiliated with, endorsed by, or sponsored by Matt Pocock or Anthropic.

This repository contains orchestration, build/install tooling, profiles, and
configuration authored for this project. It does not commit upstream skill
contents. The build downloads the upstream repositories at the refs recorded
in `skills.lock` and copies selected skills into the ignored `dist/` folder.

## 1. Matt Pocock skills

- Source: <https://github.com/mattpocock/skills>
- Locked commit: `d1478fcb140db0b93c0c8df17bcfd311844749d0` (release v1.3.2)
- License: MIT (upstream repository license)
- Copyright: remains with the original upstream copyright holder(s).

The build copies the upstream repository's `LICENSE` file into
`dist/THIRD_PARTY_NOTICES/Matt-Pocock-MIT-LICENSE.txt`. Do not remove it from a
redistributed build.

## 2. Anthropic skills

- Source: <https://github.com/anthropics/skills>
- Locked commit: `2c5958ecac7cee2b583967a2c4981d0f4a75c579`
- Selected skills: `docx`, `pdf`, `pptx`, `xlsx`, `webapp-testing`, `mcp-builder`
- License at this locked revision: Apache License 2.0 for the selected skills.

Each selected skill's upstream `LICENSE.txt` is copied verbatim with the skill
folder into `dist/skills/`. Preserve those files and the copyright/attribution
notices when redistributing the build. If a future upstream revision changes a
selected skill's license, `build.sh` will stop rather than silently distributing
that skill under an unverified license.

**Important revision note:** the Anthropic ref is intentionally fixed. Do not
replace it with `HEAD` or a newer commit without reviewing the actual license
file for every selected skill. A later upstream revision may carry different
terms.

## 3. License boundary

The root `LICENSE` applies only to original project-authored components. It does
not apply to Matt Pocock's or Anthropic's skill contents, and this project does
not claim authorship of those contents.
