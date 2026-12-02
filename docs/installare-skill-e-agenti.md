# Come installare skill e agenti (e dove funzionano)

Guida rapida per scaricare le skill e gli agenti di questo repo e capire **chi** li può usare dopo l'installazione.

## In breve

- Si scaricano **una volta sola** e restano **sul PC**: Claude non li riscarica da GitHub ogni volta.
- Dopo l'installazione li usano **tutte le sessioni di Claude Code dello stesso utente Windows su quel PC**: terminale, estensione VS Code / JetBrains e app desktop (scheda Code).
- **Non** arrivano da soli su altri PC, altri utenti Windows o la chat di claude.ai: lì vanno installati a parte (vedi sotto).
- Funzionano anche offline, tranne `web-design-guidelines`, che ogni volta scarica le regole aggiornate da GitHub (Vercel).

## 1. Installazione su un PC

Requisiti: [Git](https://git-scm.com/) e [Claude Code](https://claude.com/claude-code). Su Windows usa **Git Bash**.

```bash
git clone https://github.com/GhiaccioDevelopments/claude-kb-workflow
cd claude-kb-workflow
bash scripts/install.sh          # chiede conferma; con --yes non la chiede
```

Lo script copia:

| Cosa | Da (repo) | A (PC) |
|---|---|---|
| Agenti | `agents/*.md` | `~/.claude/agents/` |
| Skill | `skills/<nome>/` | `~/.claude/skills/<nome>/` |
| Comandi `/kb-*` | `commands/*.md` | `~/.claude/commands/` |

`~` è la cartella dell'utente: su Windows `C:\Users\<utente>\.claude`, su Mac/Linux `/home/<utente>/.claude`.

Poi **chiudi e riapri Claude Code**: skill e agenti vengono letti all'avvio della sessione. Per controllare, scrivi `/agents` per gli agenti; per le skill chiedi "che skill hai?".

### Installare solo alcune skill

Lo script installa **tutte** le skill del repo (anche Roblox, Unity, FiveM...). Se ne vuoi solo alcune, copia a mano le cartelle che ti servono:

```bash
cp -r skills/frontend-design skills/responsive-design ~/.claude/skills/
cp agents/frontend-dev.md agents/backend-dev.md ~/.claude/agents/
```

Attenzione: lo script **sovrascrive** le skill e gli agenti già presenti con lo stesso nome. Se ne hai modificato uno in locale, fai prima una copia.

## 2. Chi le vede dopo l'installazione

| Dove usi Claude | Le vede? | Perché |
|---|---|---|
| Claude Code da terminale, sullo stesso PC e utente | ✅ Sì | legge `~/.claude/` |
| Estensione VS Code / JetBrains, stesso PC e utente | ✅ Sì | stessa cartella `~/.claude/` |
| App desktop Claude, scheda **Code**, stesso PC e utente | ✅ Sì | stessa cartella `~/.claude/` |
| Un **altro utente Windows** sullo stesso PC | ❌ No | ha la sua cartella `C:\Users\<altro>\.claude` |
| Un **altro PC** | ❌ No | va reinstallato (clone + `install.sh`) |
| Chat di **claude.ai** (sito o app, non Code) | ❌ No | non legge il PC: le skill vanno caricate come `.zip` in *Impostazioni → Capacità → Skill*; gli agenti lì non esistono |
| **Claude Code sul web** (cloud) | ⚠️ Solo quelle del progetto | gira su un server, vede solo la cartella `.claude/` dentro il repo (vedi sotto) |

Le skill non sono legate a un account o a un modello: Opus, Sonnet e Haiku le usano tutte allo stesso modo.

## 3. Installazione per un solo progetto

In alternativa le skill e gli agenti si possono mettere **dentro un progetto**:

```
mio-sito/
  .claude/
    skills/frontend-design/SKILL.md
    agents/frontend-dev.md
```

- Funzionano solo quando Claude Code è aperto in quel progetto.
- Chi clona il progetto da GitHub (colleghi, Claude Code sul web) le riceve insieme al codice, senza installare niente.
- Se una skill ha lo stesso nome sia nel progetto sia in `~/.claude`, vince quella del progetto.

Per un'azienda di solito conviene: **skill generali** in `~/.claude` su ogni PC e **regole del singolo cliente o progetto** in `.claude/` dentro il repo.

## 4. Aggiornare

Le copie sul PC **non si aggiornano da sole** quando cambia il repo. Per aggiornare:

```bash
cd claude-kb-workflow
git pull
bash scripts/install.sh --yes
```

Poi riapri Claude Code.

## 5. Disinstallare

Cancella le cartelle o i file da `~/.claude/skills/`, `~/.claude/agents/` e `~/.claude/commands/`, poi riapri Claude Code.

## Skill e agenti per i siti web

- **Skill:** frontend-design, responsive-design, web-design-guidelines, design-system-generator, theme-factory, api-design, database-migrations, mysql-patterns, laravel-patterns, laravel-security, laravel-tdd, laravel-verification, vue-patterns, webapp-testing, deploy-production-skill, debugging-sistematico, verifica-prima-di-completare, brainstorming-design, mkt-seo-audit, mkt-copywriting.
- **Agenti:** frontend-dev, backend-dev, database, security, devops, ci-cd, integrations, realtime-dev, reviewer, deep-reasoner, fast-worker, quick-worker.
