#!/usr/bin/env bash
# prova-interattiva-vault.sh: shell di prova per i comandi interattivi di 'rxm vault' su dati FINTI.
# HOME e GNUPGHOME temporanee; rxm, rxvault.sh, rapi e vci dalla copia di sviluppo, davanti nel PATH. Uscendo dalla
# shell (exit) tutto viene cancellato. Il vault vero e le chiavi vere non sono raggiungibili da qui (HOME diversa).
set -euo pipefail
TOOLS="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d)
cleanup() { GNUPGHOME="$T/gnupg" gpgconf --kill gpg-agent 2>/dev/null || true; rm -rf -- "$T"; echo "prova chiusa: $T cancellata"; }
trap cleanup EXIT
mkdir -m 700 "$T/gnupg" "$T/home"
H="$T/home"; mkdir -p "$H/.rx/keys" "$H/.rx/cm" "$H/bin"; chmod 700 "$H/.rx" "$H/.rx/keys" "$H/.rx/cm"
for f in rxm rx rapi vci; do ln -s "$TOOLS/$f" "$H/bin/$f"; done
printf 'demo-bastion\t192.0.2.10\tdefault\t8h\tdemo\n'                       >  "$H/.rx/masters.tsv"
printf 'demo-switch\t192.0.2.11\tdefault\t8h\tdemo\tpassword\n'              >> "$H/.rx/masters.tsv"
printf 'demo-harness\t192.0.2.12\tdefault\t8h\tdemo\tkey:demo_ed25519:u\n'   >> "$H/.rx/masters.tsv"
printf 'demo-jira\tdemo\thttps://jira.example.test\tbearer\t1h\tapi-demo-jira\t-\n' > "$H/.rx/apis.tsv"
ssh-keygen -q -t ed25519 -N '' -C demo -f "$H/.rx/keys/demo_ed25519"
echo "Vault v1 finto: scegli una passphrase di PROVA (non quella vera), ti verrà chiesta due volte da gpg."
printf '%s\n' '# nome	utente	password' 'demo-bastion	admin	pw-finta-1' 'demo-switch	operatore	pw finta 2' \
  'api-demo-jira	bot	token-finto' 'vc-strano	dom\utente	pw-finta-3' |
  GNUPGHOME="$T/gnupg" gpg --quiet --no-symkey-cache --symmetric --cipher-algo AES256 -o "$H/.rx/vault.gpg"
chmod 600 "$H/.rx/vault.gpg"
cat <<EOF

Shell di prova (HOME=$H). Comandi da provare, in ordine:
  rxm vault check                   v1: voci e tipi, nessun segreto a video
  rxm vault migrate                 'vc-strano' non si deduce: scegli 3 (vcenter); poi elenco chiavi
  rxm vault check                   v2: sintassi ok, confronto con masters/apis/chiavi
  rxm vault edit                    UNA passphrase; prova anche a rompere una riga: deve riaprire l'editor
  rxm vault keys protect demo_ed25519
  rxm vault keys list               protetta: sì, nel vault: sì
  rxm vault keys unprotect demo_ed25519
  ls -la ~/.rx                      v1 archiviato, nessun chiaro in giro
  exit                              chiude e cancella tutto
EOF
cd "$H"
HOME="$H" GNUPGHOME="$T/gnupg" PATH="$H/bin:$PATH" PS1='[prova-vault] \w\$ ' bash --norc -i || true
