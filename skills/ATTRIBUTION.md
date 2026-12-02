# Attribution

The items below are taken from ECC (Everything Claude Code) by Affaan Mustafa, licensed under the MIT License (see LICENSE in this folder).

- Source: https://github.com/affaan-m/ecc
- Commit: 4adeee6

Skills (whole folders, from ECC skills/):
- laravel-patterns
- laravel-security
- laravel-tdd
- laravel-verification
- mysql-patterns
- vue-patterns
- dart-flutter-patterns
- flutter-dart-code-review
- api-design
- database-migrations
- remotion-video-creation

Agent (from ECC agents/):
- silent-failure-hunter.md

## Third-party skills (vetted, 2026-11-20)

Each folder is a verbatim copy except as noted. Licenses in skills/licenses/<repo>.LICENSE.

- TabooHarmony/roblox-brain (MIT), commit ceee4aaa5004502e2a51d78b3c33bba44d84742b
  - skills/core/roblox-security, roblox-data, roblox-server-data, roblox-networking, roblox-performance; skills/design/roblox-game-design, roblox-monetization (same names)
- gamedev-skills/awesome-gamedev-agent-skills (Apache-2.0), commit c6ca6c41c839b68319ffc08430b99ab768debc32
  - skills/unity/unity-scriptableobjects, unity-input-system (same names)
- coreyhaines31/marketingskills (MIT), commit 5b2b400eec1e7e1cec76245a715d0b0d4fd2a9c1
  - skills/launch, copywriting, seo-audit, pricing, product-marketing -> installed as mkt-launch, mkt-copywriting, mkt-seo-audit, mkt-pricing, mkt-product-marketing (frontmatter name changed to match; evals/ dropped)
- anthropics/skills (Apache-2.0, per skill LICENSE.txt), commit e4bb5d960d87126ff3b3a8af1a104b7db67560ba
  - skills/webapp-testing (includes scripts/with_server.py and examples/, reviewed: local only)
- sickn33/antigravity-awesome-skills (MIT code, CC BY 4.0 content; skill derived from vibeship-spawner-skills, Apache-2.0), commit 4a52ab5ef117bdce2c6ba8d87dd64df0c840dfea
  - plugins/agentic-awesome-skills-claude/skills/discord-bot-architect (same name)

## Web design skills (added 2026-12-02)

- anthropics/skills (Apache-2.0, LICENSE.txt in each folder)
  - skills/frontend-design, skills/theme-factory. Modified: DESIGN.md output section added (frontend-design) and design-md/ + themes/ folders (theme-factory).
- vercel-labs/web-interface-guidelines (MIT, licenses/web-interface-guidelines.LICENSE)
  - web-design-guidelines (skill wrapper that fetches command.md from the repo at run time)
- responsive-design, design-system-generator: downloaded from GitHub by the owner; the exact source repo and license were not recorded. design-system-generator follows the DESIGN.md format of VoltAgent/awesome-design-md (MIT) and its design-references/ contain brand style notes (Stripe, Linear, Nike...) used only as references. Owners of the original work can open an issue to get credit or removal.
