#!/usr/bin/env bash
# kb-commit.sh - commit e push SOLO dei file indicati, con controllo dei commit non riconosciuti.
# Uso: kb-commit.sh "messaggio" file1 [file2 ...]
set -euo pipefail

err() { echo "ERRORE: $*" >&2; exit 1; }

[ $# -ge 2 ] || err "uso: kb-commit.sh \"messaggio\" file1 [file2 ...] (serve il messaggio e almeno un file)"
msg="$1"; shift
[ -n "$msg" ] || err "il messaggio di commit è vuoto"

git rev-parse --is-inside-work-tree >/dev/null 2>&1 || err "non sei dentro un repository git"
branch="$(git symbolic-ref --short -q HEAD)" || err "HEAD staccato: spostati su un branch"
upstream="$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)" \
  || err "il branch '$branch' non ha un upstream (git push -u origin $branch)"

# percorsi letterali: '*.md' non è un glob
export GIT_LITERAL_PATHSPECS=1
for f in "$@"; do
  if [ ! -e "$f" ] && ! git ls-files --error-unmatch -- "$f" >/dev/null 2>&1 && ! git cat-file -e "HEAD:./$f" 2>/dev/null; then
    err "file non trovato: $f"
  fi
done

git fetch -q || err "git fetch fallito"

behind="$(git rev-list --count 'HEAD..@{u}')"
[ "$behind" -eq 0 ] || err "upstream ha $behind commit nuovi: fai git pull prima"

extra="$(git rev-list --count '@{u}..HEAD')"
if [ "$extra" -gt 0 ]; then
  echo "ALLARME: ci sono $extra commit locali non ancora pushati (commit non riconosciuti):" >&2
  git log '@{u}..HEAD' --oneline >&2
  err "abortito: verifica questi commit prima di procedere"
fi

for f in "$@"; do
  if [ -e "$f" ]; then git add -- "$f"; else git rm -q --cached --ignore-unmatch -- "$f"; fi
done
git commit -q -m "$msg" -- "$@" || err "commit fallito (nessuna modifica nei file indicati?)"

n="$(git rev-list --count '@{u}..HEAD')"
git log '@{u}..HEAD' --oneline
[ "$n" -eq 1 ] || err "attesi esattamente 1 commit da pushare, trovati $n: non faccio push"

remote="${upstream%%/*}"
rbranch="${upstream#*/}"
git push "$remote" "HEAD:$rbranch" || err "push fallito"
echo "OK: commit e push completati ($n commit)."
