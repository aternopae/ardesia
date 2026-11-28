#!/bin/bash
# Copia bastion/bin/* in ~/scripts/bin su un bastion (col proprio utente, mai root).
# Uso: bastion/deploy.sh <bastion> [file ...]     (default: tutti i file di bin/)
# Il file già presente sul bastion viene salvato come <file>.prev prima della sovrascrittura.
# Verifica: confronta sha256 locale e remoto.
set -euo pipefail
cd "$(dirname "$0")/bin"
b=${1:?uso: deploy.sh <bastion> [file ...]}; shift
out=$(mktemp); trap 'rm -f "$out"' EXIT
files=("$@"); [ ${#files[@]} -gt 0 ] || files=(*)
{
  echo 'set -e; mkdir -p ~/scripts/bin; cd ~/scripts/bin'
  for f in "${files[@]}"; do
    printf '[ -f %s ] && cp -p %s %s.prev; echo %s | base64 -d > %s; chmod 750 %s\n' \
      "$f" "$f" "$f" "$(base64 -w0 < "$f")" "$f" "$f"
  done
  echo "sha256sum ${files[*]}"
} | rx "$b" > "$out" 2>&1 || { cat "$out"; exit 1; }
echo "== $b: ~/scripts/bin"
diff <(sha256sum "${files[@]}") "$out" && echo "sha256 OK (${#files[@]} file)" || echo "!! sha256 DIVERSO"
