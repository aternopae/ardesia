# rxvault.sh: vault di rx (GPG simmetrico AES256, mai cache della passphrase). Da includere con 'source' in rxm e vci;
# rapi ha la sua lettura in Python (secret_from_vault). Il chiaro vive solo in variabili e pipe, mai su disco.
#
# Formati del chiaro:
#   v1  nome<TAB>utente<TAB>segreto                       (senza intestazione; 0.1.x)
#   v2  prima riga '# rx-vault 2', poi voce<TAB>tipo<TAB>utente<TAB>segreto
#       tipi: ssh-password (voce = master rxm), api-token (voce = voce_vault di apis.tsv), vcenter (voce =
#       vcenter-<nome corto del server>), ssh-key-passphrase (voce = nome del file in ~/.rx/keys, utente '-')
#   Righe vuote e righe con '#' ignorate. Gli strumenti leggono v1 e v2; si scrive solo v2.
# Passphrase: chiesta UNA volta a terminale e passata a gpg su un descrittore (pipe): mai argv, ambiente o file.

RXV_HEADER="# rx-vault 2"
RXV_TYPES="ssh-password api-token vcenter ssh-key-passphrase"

rxv_version() { [[ "${1%%$'\n'*}" == "$RXV_HEADER" ]] && echo 2 || echo 1; }   # $1 = chiaro

# rxv_get <chiaro> <tipo> <voce>: stampa utente<TAB>segreto (in v1 il tipo non c'è: vale la voce)
rxv_get() {
  awk -F'\t' -v t="$2" -v n="$3" -v OFS='\t' -v h="$RXV_HEADER" '
    NR == 1 && $0 == h { v = 2; next }
    /^#/ || NF == 0 { next }
    v == 2 && $1 == n && $2 == t { print $3, $4; exit }
    v != 2 && $1 == n { print $2, $3; exit }' <<<"$1"
}

# rxv_list <chiaro>: voce<TAB>tipo<TAB>utente, SENZA segreti (per check e confronti a video)
rxv_list() {
  awk -F'\t' -v OFS='\t' -v h="$RXV_HEADER" '
    NR == 1 && $0 == h { v = 2; next }
    /^#/ || NF == 0 { next }
    v == 2 { print $1, $2, $3; next }
    { print $1, "(v1)", $2 }' <<<"$1"
}

# rxv_validate <chiaro v2>: errori su stderr (numero di riga, mai il contenuto del segreto); exit 1 se ce ne sono
rxv_validate() {
  awk -F'\t' -v h="$RXV_HEADER" -v types=" $RXV_TYPES " '
    NR == 1 { if ($0 != h) { print "riga 1: manca l intestazione \"" h "\"" > "/dev/stderr"; bad = 1 }; next }
    /^#/ || NF == 0 { next }
    /\r/ { print "riga " NR ": carattere CR (file salvato da Windows?)" > "/dev/stderr"; bad = 1 }
    NF != 4 { print "riga " NR ": " NF " colonne invece di 4 (voce, tipo, utente, segreto)" > "/dev/stderr"; bad = 1; next }
    index(types, " " $2 " ") == 0 { print "riga " NR " (" $1 "): tipo sconosciuto \"" $2 "\"" > "/dev/stderr"; bad = 1 }
    $1 !~ /^[A-Za-z0-9._@-]+$/ { print "riga " NR ": voce non valida" > "/dev/stderr"; bad = 1 }
    $3 == "" { print "riga " NR " (" $1 "): utente vuoto (per le passphrase usare -)" > "/dev/stderr"; bad = 1 }
    $4 == "" { print "riga " NR " (" $1 "): segreto vuoto" > "/dev/stderr"; bad = 1 }
    ($1 SUBSEP $2) in seen { print "riga " NR " (" $1 "): voce doppia per il tipo " $2 > "/dev/stderr"; bad = 1 }
    { seen[$1 SUBSEP $2] = 1 }
    END { exit bad }' <<<"$1"
}

# rxv_read_pass [conferma]: legge la passphrase dal terminale e la stampa su stdout (per $(...), cioè una pipe)
rxv_read_pass() {
  local p q
  IFS= read -rs -p "Passphrase del vault: " p </dev/tty; echo >/dev/tty
  if [[ "${1:-}" == conferma ]]; then
    IFS= read -rs -p "Ripeti la passphrase: " q </dev/tty; echo >/dev/tty
    [[ "$p" == "$q" ]] || { echo "rxvault: le due passphrase non coincidono" >&2; return 1; }
    [[ ${#p} -ge 12 ]] || { echo "rxvault: passphrase troppo corta (almeno 12 caratteri)" >&2; return 1; }
  fi
  printf '%s' "$p"
}

# rxv_decrypt <file> <passphrase>: chiaro su stdout. Senza passphrase: pinentry di gpg (come rxm open in 0.1.x).
rxv_decrypt() {
  [[ -f "$1" ]] || { echo "rxvault: vault assente: $1" >&2; return 2; }
  if [[ -n "${2:-}" ]]; then
    gpg --batch --quiet --no-symkey-cache --pinentry-mode loopback --passphrase-fd 3 --decrypt "$1" 3< <(printf '%s' "$2")
  else
    GPG_TTY=$(tty) gpg --quiet --no-symkey-cache --decrypt "$1"
  fi
}

# rxv_encrypt <file> <passphrase> <chiaro>: scrive <file>.new, lo rilegge e confronta, poi lo mette al posto di <file>.
# Il vecchio, se c'è, resta in <file>.prev finché la scrittura successiva non lo sostituisce.
rxv_encrypt() {
  local f="$1" pp="$2" text="$3" back
  printf '%s\n' "$text" | gpg --batch --yes --quiet --no-symkey-cache --pinentry-mode loopback --passphrase-fd 3 \
      --symmetric --cipher-algo AES256 -o "$f.new" 3< <(printf '%s' "$pp") || { rm -f "$f.new"; return 1; }
  chmod 600 "$f.new"
  back=$(rxv_decrypt "$f.new" "$pp") || { rm -f "$f.new"; echo "rxvault: rilettura del vault nuovo fallita" >&2; return 1; }
  [[ "$back" == "$text" ]] || { rm -f "$f.new"; echo "rxvault: il vault riletto non coincide: niente scritto" >&2; return 1; }
  [[ -f "$f" ]] && cp -p "$f" "$f.prev"
  mv "$f.new" "$f"
}

# rxv_compare <chiaro v1> <chiaro v2>: ogni voce v1 deve esistere in v2 con stesso utente e segreto. Stampa solo conteggi
# e nomi delle voci che non tornano. Exit 1 se qualcosa non torna.
rxv_compare() {
  awk -F'\t' -v h="$RXV_HEADER" '
    FNR == 1 { f++ }
    f == 1 { if (/^#/ || NF == 0) next; a[$1] = $2 "\t" $3; na++; next }
    f == 2 { if (FNR == 1 && $0 == h) next; if (/^#/ || NF == 0) next; b[$1] = $3 "\t" $4; nb++ }
    END {
      for (k in a) if (!(k in b)) { print "  manca nel nuovo: " k; bad++ } else if (a[k] != b[k]) { print "  diversa: " k; bad++ } else ok++
      printf "voci v1: %d, voci v2: %d, uguali: %d, da controllare: %d\n", na, nb, ok, bad + 0
      exit bad > 0 }' <(printf '%s\n' "$1") <(printf '%s\n' "$2")
}
