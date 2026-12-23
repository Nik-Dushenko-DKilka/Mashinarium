#!/bin/bash
# Looks for passwords, keys and personal data in what is about to be shared.
#   check-secrets.sh --staged    the changes of the next commit
#   check-secrets.sh RANGE       the commits of a range, such as origin/main..HEAD
# Words that must never be published can be listed, one per line, in .git/info/private-words.
cd "$(dirname "$0")/.." || exit 1

SECRETS='gh[opsur]_[A-Za-z0-9]{20}|github_pat_[A-Za-z0-9_]{20}|sk-[A-Za-z0-9_-]{16}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{30}|xox[abprs]-[0-9A-Za-z-]{10}'
SECRETS+='|-----BEGIN [A-Z ]*PRIVATE KEY|eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10}|://[^/ :"]+:[^/ @"]+@'
SECRETS+="|(password|passwd|secret|token|api[_-]?key)[\"']? *[:=] *[\"'][^\"' ]{8,}[\"']"
PERSONAL='/Users/[a-z][a-z0-9._-]+|/home/[a-z][a-z0-9._-]+|[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z]{2,}'
HARMLESS='noreply@github\.com|@users\.noreply\.github\.com|noreply@anthropic\.com'
KEY_FILES='(^|/)(\.env(\..*)?|.*\.(pem|p12|p8|key|mobileprovision|keychain)|id_(rsa|ed25519)|credentials\.json|settings\.local\.json)$'

if [ "$1" = --staged ]; then
  text=$(git diff --cached -U0 --no-color); names=$(git diff --cached --name-only --diff-filter=d)
else
  [ -n "$1" ] || { echo "Usage: check-secrets.sh --staged | RANGE"; exit 2; }
  # Every commit is checked on its own: a secret removed later would still be published.
  text=$(git log -p -U0 --no-color --format='commit %h%n+%an <%ae>%n+%cn <%ce>%n+%B' $1) || exit 2
  names=$(git log --name-only --diff-filter=d --format= $1 | sort -u)
fi
added=$(grep '^+' <<< "$text" | grep -v '^+++ ')

found=0
report() { [ -n "$2" ] && { echo "✘ $1:"; cut -c1-160 <<< "$2" | sed 's/^/    /'; found=1; }; }
report "Looks like a secret" "$(grep -niE -e "$SECRETS" <<< "$added")"
report "Personal data" "$(sed -E "s/[^ <]*($HARMLESS)//g" <<< "$added" | grep -nE -e "$PERSONAL")"
report "Files that usually hold secrets" "$(grep -iE "$KEY_FILES" <<< "$names")"
words="$(git rev-parse --git-dir)/info/private-words"
[ -s "$words" ] && report "Private words" "$(grep -niwF -f "$words" <<< "$added")"
[ $found -eq 0 ] && echo "✔ No secrets or personal data"
exit $found
