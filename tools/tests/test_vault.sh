#!/usr/bin/env bash
# test_vault.sh: collaudo del vault v2 (rxvault.sh) e delle funzioni di rxm che lo usano, su dati FINTI.
# HOME e GNUPGHOME temporanee, vault finto con passphrase di prova, chiavi ed25519 generate al momento: il vault vero,
# le chiavi vere e gpg-agent dell'operatore non vengono toccati. Lo lancia l'operatore (all'agente gpg è negato).
# Uso: tools/tests/test_vault.sh      exit 0 = tutti superati
set -uo pipefail
TOOLS="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d); export GNUPGHOME="$T/gnupg" HOME="$T/home"; mkdir -m 700 "$GNUPGHOME" "$HOME"
cleanup() { gpgconf --kill gpg-agent 2>/dev/null; rm -rf "$T"; }
trap cleanup EXIT
mkdir -p "$HOME/.rx/keys" "$HOME/.rx/cm"; chmod 700 "$HOME/.rx" "$HOME/.rx/keys" "$HOME/.rx/cm"
fails=0; n=0
ok() { n=$((n+1)); echo "ok   $1"; }
ko() { n=$((n+1)); fails=$((fails+1)); echo "FAIL $1${2:+ ($2)}"; }
check() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$d"; else ko "$d"; fi; }
checknot() { local d="$1"; shift; if "$@" >/dev/null 2>&1; then ko "$d"; else ok "$d"; fi; }

PP="passphrase-di-prova-$RANDOM"
export RXM_SOURCE_ONLY=1
# shellcheck source=../rxm
source "$TOOLS/rxm"
set +e   # rxm imposta -e: qui i fallimenti attesi non devono interrompere
VAULT="$HOME/.rx/vault.gpg"; MASTERS="$HOME/.rx/masters.tsv"; KEYDIR="$HOME/.rx/keys"; CMDIR="$HOME/.rx/cm"

printf 'bast\t192.0.2.10\tdefault\t8h\tdemo\n'           >  "$MASTERS"
printf 'sw\t192.0.2.11\tdefault\t8h\tdemo\tpassword\n'   >> "$MASTERS"
printf 'kh\t192.0.2.12\tdefault\t8h\tdemo\tkey:kh_ed25519:u\n' >> "$MASTERS"
V1=$'# nome\tutente\tpassword\nbast\tadmin\tpw-bast\nsw\toperatore\tpw con spazi e $simboli\napi-jira\tbot\ttoken-xyz'

# --- 1. cifratura, rilettura, versione ------------------------------------------------------------------------------
printf '%s\n' "$V1" | gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 --symmetric --cipher-algo AES256 \
  -o "$VAULT" 3< <(printf '%s' "$PP")
check "vault v1 finto creato" test -s "$VAULT"
txt=$(rxv_decrypt "$VAULT" "$PP"); [[ "$txt" == "$V1" ]] && ok "decifratura con passphrase su descrittore" || ko "decifratura con passphrase su descrittore"
checknot "passphrase sbagliata rifiutata" rxv_decrypt "$VAULT" "sbagliata"
[[ $(rxv_version "$V1") == 1 ]] && ok "v1 riconosciuto" || ko "v1 riconosciuto"
[[ $(rxv_get "$V1" ssh-password sw) == $'operatore\tpw con spazi e $simboli' ]] && ok "rxv_get su v1 (spazi e simboli)" || ko "rxv_get su v1"

# --- 2. migrazione (senza domande: tipi dedotti da masters.tsv e dal prefisso api-) ---------------------------------
V2=$(vault_migrate_text "$V1" </dev/null); rc=$?
(( rc == 0 )) && ok "migrazione del testo senza domande" || ko "migrazione del testo senza domande" "rc=$rc"
[[ $(rxv_version "$V2") == 2 ]] && ok "v2 con intestazione" || ko "v2 con intestazione"
check "v2 valido" rxv_validate "$V2"
[[ $(rxv_get "$V2" ssh-password bast) == $'admin\tpw-bast' ]] && ok "tipo ssh-password dedotto" || ko "tipo ssh-password dedotto"
[[ $(rxv_get "$V2" api-token api-jira) == $'bot\ttoken-xyz' ]] && ok "tipo api-token dedotto" || ko "tipo api-token dedotto"
check "confronto v1/v2 in memoria" rxv_compare "$V1" "$V2"
out=$(rxv_compare "$V1" "$V2" 2>&1); grep -qE 'pw-bast|token-xyz' <<<"$out" && ko "il confronto non stampa segreti" || ok "il confronto non stampa segreti"
bad=$(sed 's/token-xyz/token-ALTRO/' <<<"$V2"); checknot "confronto: segreto diverso rilevato" rxv_compare "$V1" "$bad"

# --- 3. validazione ----------------------------------------------------------------------------------------------------
checknot "validazione: tipo sconosciuto" rxv_validate "$RXV_HEADER"$'\nx\tssh-pass\tu\ts'
checknot "validazione: 3 colonne" rxv_validate "$RXV_HEADER"$'\nx\tssh-password\tu'
checknot "validazione: doppione" rxv_validate "$RXV_HEADER"$'\nx\tssh-password\tu\ts\nx\tssh-password\tu\tt'
checknot "validazione: CR" rxv_validate "$RXV_HEADER"$'\nx\tssh-password\tu\ts\r'
check    "validazione: stessa voce, tipi diversi ammessa" rxv_validate "$RXV_HEADER"$'\nx\tssh-password\tu\ts\nx\tvcenter\tu\tt'
err=$(rxv_validate "$RXV_HEADER"$'\nx\tssh-pass\tu\tSEGRETO' 2>&1); grep -q SEGRETO <<<"$err" && ko "gli errori non mostrano il segreto" || ok "gli errori non mostrano il segreto"

# --- 4. scrittura atomica con rilettura -------------------------------------------------------------------------------
check "rxv_encrypt scrive il v2" rxv_encrypt "$VAULT" "$PP" "$V2"
[[ "$(rxv_decrypt "$VAULT" "$PP")" == "$V2" ]] && ok "il v2 scritto si rilegge uguale" || ko "il v2 scritto si rilegge uguale"
check "copia precedente in .prev" test -s "$VAULT.prev"
[[ $(stat -c %a "$VAULT") == 600 ]] && ok "vault a 600" || ko "vault a 600"
ls "$T"/home/.rx/ | grep -qv -E '^(vault\.gpg|vault\.gpg\.prev|keys|cm|masters\.tsv)$' && ko "nessun file in chiaro lasciato" "$(ls "$HOME/.rx")" || ok "nessun file in chiaro lasciato"

# --- 5. chiavi: protezione con passphrase casuale nel vault, verifica, rollback --------------------------------------
ssh-keygen -q -t ed25519 -N '' -C test -f "$KEYDIR/kh_ed25519"
pub0=$(cat "$KEYDIR/kh_ed25519.pub")
checknot "chiave nuova: non protetta" key_is_protected "$KEYDIR/kh_ed25519"
( vault_key_protect kh_ed25519 "$PP" "$V2" ) >/dev/null 2>&1; rc=$?
(( rc == 0 )) && ok "protect: esito 0" || ko "protect: esito 0" "rc=$rc"
check "protect: la chiave ora chiede la passphrase" key_is_protected "$KEYDIR/kh_ed25519"
V2k=$(rxv_decrypt "$VAULT" "$PP")
kp=$(rxv_get "$V2k" ssh-key-passphrase kh_ed25519 | cut -f2)
[[ -n "$kp" ]] && ok "protect: passphrase registrata nel vault" || ko "protect: passphrase registrata nel vault"
pub1=$(key_pub_with "$KEYDIR/kh_ed25519" "$kp")
[[ -n "$pub1" && "$(cut -d' ' -f1,2 <<<"$pub1")" == "$(cut -d' ' -f1,2 <<<"$pub0")" ]] && ok "protect: stessa chiave pubblica con la passphrase del vault" || ko "protect: stessa chiave pubblica"
check "vault dopo protect ancora valido" rxv_validate "$V2k"
( vault_key_unprotect kh_ed25519 "$PP" "$V2k" ) >/dev/null 2>&1; rc=$?
(( rc == 0 )) && ok "unprotect: esito 0" || ko "unprotect: esito 0" "rc=$rc"
checknot "unprotect: chiave di nuovo senza passphrase" key_is_protected "$KEYDIR/kh_ed25519"
[[ -z "$(rxv_get "$(rxv_decrypt "$VAULT" "$PP")" ssh-key-passphrase kh_ed25519)" ]] && ok "unprotect: voce tolta dal vault" || ko "unprotect: voce tolta dal vault"

# --- 5b. edit: nessun chiaro lasciato in /dev/shm (difetto 0.1.x: trap su una variabile local) ----------------------
shm0=$(ls /dev/shm 2>/dev/null | grep -c '^rxvault\.')
( EDITOR=true vault_edit_loop "$PP" "$(rxv_decrypt "$VAULT" "$PP")" ) >/dev/null 2>&1; rc=$?
(( rc == 0 )) && ok "edit (editor finto): esito 0" || ko "edit (editor finto): esito 0" "rc=$rc"
shm1=$(ls /dev/shm 2>/dev/null | grep -c '^rxvault\.')
m0=$(stat -c %Y.%s "$VAULT"); p0=$(sha256sum < "$VAULT.prev")
( EDITOR=true vault_edit_loop "$PP" "$(rxv_decrypt "$VAULT" "$PP")" ) >/dev/null 2>&1
[[ $(stat -c %Y.%s "$VAULT") == "$m0" && $(sha256sum < "$VAULT.prev") == "$p0" ]] && ok "edit senza modifiche: vault e .prev non riscritti" || ko "edit senza modifiche: vault e .prev non riscritti"
(( shm1 == shm0 )) && ok "edit riuscito: nessun chiaro in /dev/shm" || ko "edit riuscito: nessun chiaro in /dev/shm" "$shm0 -> $shm1"
( EDITOR=true vault_edit_loop "$PP" "$RXV_HEADER"$'\nrotta\tssh-password' <<<n ) >/dev/null 2>&1; rc=$?
(( rc != 0 )) && ok "edit con vault invalido e annullato: esito non 0" || ko "edit invalido annullato: esito non 0"
shm2=$(ls /dev/shm 2>/dev/null | grep -c '^rxvault\.')
(( shm2 == shm0 )) && ok "edit annullato: nessun chiaro in /dev/shm" || ko "edit annullato: nessun chiaro in /dev/shm" "$shm0 -> $shm2"
[[ "$(rxv_decrypt "$VAULT" "$PP")" != *rotta* ]] && ok "edit annullato: vault invariato" || ko "edit annullato: vault invariato"

# --- 6. rapi legge v2 (parsing puro, test separato) -----------------------------------------------------------------
( cd "$TOOLS/.." && python3 -m unittest -q tools.tests.test_rapi.T5VaultFormats ) >/dev/null 2>&1 && ok "rapi: v1 e v2 (T5VaultFormats)" || ko "rapi: v1 e v2 (T5VaultFormats)"

echo "$((n - fails))/$n superati"
(( fails == 0 ))
