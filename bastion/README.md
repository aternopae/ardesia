# Strumenti da bastion

Script che vivono **sul bastion**, nella home del proprio utente (`~/scripts/bin`, mai in `/usr/local/bin` né come
root). Servono quando i target si raggiungono solo dal bastion e conviene fare il giro su N host in un colpo solo,
con output etichettato e un riepilogo compatto per Claude.

| Script | Tipo | Cosa fa |
|---|---|---|
| `hop` | base | ssh dal bastion al target (utente, chiave, keychain configurabili in `~/scripts/hop.conf`), traccia in syslog. Opzioni `-n`, `-s` (script da stdin), `-t`, `-v`; exit 254 se la chiave non è sbloccata e non c'è terminale. |
| `hopm` | base | stesso comando o script su N host (`-f file` / `-H "h1 h2"`), parallelo `-P`, timeout `-T`, output `host \| riga`, riepilogo; si ferma subito su 254. |
| `bootcheck` | lettura | `/boot` prima di un aggiornamento: installonly_limit, kernel installati, spazio, cosa toglierebbe `--oldinstallonly`. |
| `bootfix` | **modifica** | installonly_limit=2 e rimozione dei kernel vecchi, un host alla volta, si ferma al primo errore. Senza `-y` simula. |
| `kcheck` | lettura | dopo il patching: kernel in uso vs installato/atteso, host non riavviati. |
| `pkghist` | lettura | pacchetti installati da una data (conteggio + pacchetti chiave, o elenco completo). |
| `cvcheck` | lettura | il kernel atteso è installato / disponibile nei repo / mancante (Satellite/Foreman: content view). |
| `rreboot` | **modifica** | reboot controllato: gruppi in parallelo, host di un gruppo in sequenza, attende il nuovo boot_id. Senza `-y` simula. |
| `dnfupd` | **modifica** | `dnf update -y` in tmux, una finestra per gruppo, log per host. Senza `-y` simula. |
| `fgt` | lettura | client REST FortiOS (solo GET su monitor/cmdb) per quando il FortiGate è raggiungibile solo dal bastion; impronta del certificato fissata, credenziali digitate dall'operatore sul terminale. |
| `fmg` | lettura | client JSON-RPC FortiManager, solo `get`. Richiede `curl` e `jq`. |

Convenzioni comuni (da tenere negli script nuovi): `set -u`; uso stampato dall'intestazione del file; host da `-f`/`-H`;
script **di modifica senza `-y` = simulazione**; output a colonne con un VERDETTO per host; `DOWN` e `!!` per gli
errori; nessun segreto in argv; compatibili con bash 4.2 (RHEL 7).

## Installazione e aggiornamento
Prima volta su un bastion (baseline, scelta del wrapper, chiave verso i target, primo salto): `SETUP.md`.
```
bastion/deploy.sh <bastion> [file ...]       # dalla WSL, via rx: copia in ~/scripts/bin, .prev del vecchio, verifica sha256
```
Il bastion deve essere in `~/.rx/inventory.tsv` come `=<IP>` (esecuzione sul bastion stesso). `~/scripts/bin` di
solito non è nel PATH: nelle skill usa il percorso completo `~/scripts/bin/...`.

Configurazione di `hop` (sul bastion, `~/scripts/hop.conf`):
```
HOP_USER=root
HOP_KEY=~/.ssh/id_ed25519_sysadmin     # vuoto: chiave di default / agent
HOP_HOSTKEY=yes                         # accept-new solo se il cliente lo decide, "no" mai come scorciatoia
```
Se il cliente ha già un wrapper suo (es. uno script di sistema), non toccarlo: o lo usi con `RX_HOP` (se ha la stessa
sintassi) o installi `hop` accanto. I wrapper di sistema condivisi con altri team non si modificano mai.

## Uso da Claude
Il giro su più host passa da un solo `rx` sul bastion stesso, con lo script locale:
```
rx bastion01.demo.example <<'EOF'
~/scripts/bin/kcheck -H "web01.demo.example web02.demo.example" -S "2026-11-12 14:00"
EOF
```
Sempre prima un host campione (`-H "<uno>"`), poi il resto; gli script di modifica prima senza `-y`.
