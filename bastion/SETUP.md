# Bastion: preparazione

Due casi. Scegli il tuo e salta l'altro.

| | Caso 1: bastion **del cliente** | Caso 2: bastion **tuo** (lo prepari tu) |
|---|---|---|
| Cosa hai | un utente personale, magari sudo, spesso un wrapper già installato (tipo `sshr`) | una VM Linux nella rete del cliente, con root |
| Cosa installi | solo nella tua home: `~/scripts/bin` | utente, chiavi, pacchetti, poi come il caso 1 |
| Cosa non tocchi mai | file di sistema, `/usr/local/bin`, wrapper e home degli altri | - |

Il contenuto del bastion che conta (indirizzi, utenti, wrapper, chiavi in uso, cose scoperte) va in
`clients/<c>/ACCESS.md` e in `clients/<c>/inventory/` (una scheda per bastion), datato.

---

## Caso 1: bastion del cliente

### 1.1 Baseline (sola lettura)
Con la master aperta (`PRIMI-PASSI.md` B5) e il bastion in inventario come `=<IP>`:
```
rx bastion01.acme.local <<'EOF'
cat /etc/os-release | head -2; uname -r; bash --version | head -1
id; sudo -n true 2>/dev/null && echo "sudo: NOPASSWD" || echo "sudo: no/con password"
command -v keychain tmux jq curl logger python3 | xargs -n1 basename 2>/dev/null
ls -la ~/.ssh 2>/dev/null; ls ~/.keychain 2>/dev/null
type sshr 2>/dev/null; ls -l /usr/local/bin 2>/dev/null | head
df -h ~ | tail -1
EOF
```
Annota tutto nella scheda del bastion. In particolare: c'è già un wrapper verso i target? come si sblocca? chi lo
mantiene?

### 1.2 Scegli come saltare ai target
- **Il cliente ha un wrapper** (es. `sshr <host> '<cmd>'`, con chiave condivisa e passphrase): usalo così com'è.
  - Se accetta `<host> '<comando>'` come `hop`: `export RX_HOP=<wrapper>` nel tuo `~/.bashrc` della WSL (o per
    cliente, in uno script di avvio) e sei a posto. Gli script `hopm`/`kcheck`/... chiamano `hop` della stessa
    cartella: per farli girare sul wrapper del cliente, configura `hop` come sotto con la stessa chiave, o adatta.
  - Se ha bug o limiti (argomenti non quotati, niente stdin): installa `hop` accanto e configuralo con la **stessa
    chiave** che usa il wrapper (`HOP_KEY`), senza toccare il wrapper.
- **Non c'è un wrapper**: ti serve una chiave verso i target (tua, o quella che ti dà il cliente). Vedi 2.3 per come
  generarla e distribuirla, e configura `hop`.

### 1.3 Installa gli script
Dalla WSL:
```
bastion/deploy.sh bastion01.acme.local                  # tutti gli script di bastion/bin
bastion/deploy.sh bastion01.acme.local hop hopm kcheck  # oppure solo alcuni
```
`deploy.sh` usa `rx`: approvi un comando; scrive `~/scripts/bin/*` (750), salva i vecchi come `.prev`, confronta
gli sha256. `~/scripts/bin` non è nel PATH: nelle skill usa il percorso completo.

### 1.4 Configura `hop`
Sul bastion, `~/scripts/hop.conf` (crealo con un `rx` o a mano):
```
HOP_USER=root                      # utente sui target
HOP_KEY=~/.ssh/id_ed25519_targets  # chiave verso i target (vuoto: default di ssh / agent)
HOP_KEYCHAIN=auto                  # passphrase tenuta da keychain se installato
HOP_KEYCHAIN_TTL=540               # minuti
HOP_HOSTKEY=yes                    # host key sconosciuta = stop; accept-new solo per scelta del cliente
```

### 1.5 Primo salto (a mano, da terminale sul bastion)
Una volta per sessione la passphrase della chiave la sblocchi tu: entri nel bastion dal tuo terminale (non da
Claude) e fai:
```
~/scripts/bin/hop web01.acme.local hostname
```
Se è la prima volta verso quell'host: `Host key verification failed`. Verifica l'impronta (console della VM,
collega, `ssh-keyscan` confrontato con quanto ti dice chi gestisce l'host) e accettala con un ssh a mano. Mai
`accept-new` o `StrictHostKeyChecking=no` per comodità.

### 1.6 Verifica dalla WSL (anche da Claude)
```
rx web01.acme.local 'hostname; uptime'
rx bastion01.acme.local '~/scripts/bin/kcheck -H "web01.acme.local"'
```
Atteso: risposta dell'host; tabella di `kcheck` con un verdetto. Exit 254 = chiave non sbloccata (passo 1.5).
Sul bastion: `journalctl -t hop -t hop-cmd --since -10min` (o `/var/log/messages`) mostra la traccia.

---

## Caso 2: bastion tuo

### 2.1 VM
Linux minimale e supportato (RHEL/Rocky/Alma 9, Debian 12, Ubuntu 24.04), in una rete che raggiunge i target e che
tu raggiungi dalla VPN. Aggiornata, NTP attivo, syslog persistente (`journald` con `Storage=persistent` o rsyslog).

### 2.2 Utente e accesso
```
sudo useradd -m -s /bin/bash <tuo-utente>
sudo passwd <tuo-utente>                     # per il primo rxm open (auth=password); poi chiavi (B6)
echo '<tuo-utente> ALL=(ALL) NOPASSWD: ALL' | sudo tee /etc/sudoers.d/<tuo-utente>   # o un sudo più stretto
sudo dnf install -y keychain tmux jq curl    # Debian/Ubuntu: apt install -y keychain tmux jq curl
```
sshd: `PermitRootLogin no`, `PasswordAuthentication` attiva solo finché non usi le chiavi di `rxm key`, poi
valuta di spegnerla; `AllowUsers` con gli utenti previsti. Il bastion resta un posto da cui si salta, non un posto
dove si lavora da root.

### 2.3 Chiave verso i target
Sul bastion, col tuo utente:
```
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_targets -C "<tuo-utente>@bastion01 -> targets"   # con passphrase
```
Distribuzione della **pubblica** sui target (`/root/.ssh/authorized_keys` o l'utente previsto), con restrizione
della provenienza:
```
from="<IP del bastion>" ssh-ed25519 AAAA... <tuo-utente>@bastion01 -> targets
```
Come distribuirla dipende dal cliente (Ansible/Foreman/Satellite, chi gestisce gli host, a mano dalla console):
è una modifica sui target, quindi stato, comando, verifica e conferma come tutto il resto. Un host campione prima.

### 2.4 Da qui come il caso 1
Passi 1.3 → 1.6. Più host: aggiungili all'inventario di `rx` (`<fqdn>\t<IP bastion>\t<ambiente>\t<cliente>`) e
un file di host per gli script (`~/hosts/<gruppo>.txt`, uno per riga, `#` commenta).

---

## Avanzato (dopo che il resto funziona)
- **Proxy dell'agent** (`rxm proxy up <master>`): se la chiave verso i target sta in keychain sul bastion, la WSL può
  andare diretta ai target con `ssh -J` firmando con l'agent del bastion inoltrato. Serve per `rx put` e per avere
  stdin libero. Le host key dei target vanno registrate con `rxm hostkeys <fqdn>` (lette sul target via `hop`).
  Dettagli: `tools/README.md`.
- **FortiGate/FortiManager raggiungibili solo dal bastion**: `fgt`/`fmg` (in `bastion/bin`). `echo <ip> > ~/.fgt/host`,
  `fgt pin` (verifica l'impronta), `fgt token` o `fgt login` digitati **da te** sul terminale del bastion; poi
  Claude usa solo `rx bastion01... '~/scripts/bin/fgt get /api/v2/monitor/system/status'`.

## Problemi tipici
| Sintomo | Causa | Cosa fare |
|---|---|---|
| `rx` exit 4 | master chiusa | `rxm open <master>` |
| `hop: chiave non sbloccata` (254) | passphrase non in keychain o scaduta | passo 1.5 |
| `Host key verification failed` col bastion che risponde | host key del target sconosciuta | passo 1.5, verifica l'impronta |
| `Permission denied (publickey)` verso il target | chiave non distribuita o `from=` sbagliato | passo 2.3, controlla l'IP sorgente visto dal target |
| comando multiriga troncato o argomenti persi | wrapper del cliente che non quota gli argomenti | usa `hop` (passo 1.2) |
| `su -` da `rx` muore senza output | il profilo lancia una shell di audit che vuole un tty | `rx -u <utente>` (sudo) |
| script di patching non partono | `~/scripts/bin` non nel PATH | percorso completo |
