# Strumenti condivisi

| Strumento | Cosa fa |
|---|---|
| `rx` | Esegue comandi su un target: via bastion + `hop`, sul bastion stesso (`=<IP>`), in routing diretto (`-`), su apparati di rete (`-net`). Logga in `~/.rx/rx.log`. Exit 4 = master chiusa. |
| `rxm` | Sessioni master ssh (ControlMaster) verso bastion e apparati diretti: chiave ed25519 per cliente (`auth=key`) o password da un vault GPG locale. |
| `rapi` | API REST dei clienti (es. Jira): token dal vault tenuto in un processo locale con TTL, policy default deny in `clients/<c>/integrations/<api>.policy.toml`, risposte ripulite; auth `bearer`, `basic`, `header:<Nome>`; certificati auto-firmati con `pin=<sha256>`. Specifica: `rapi-spec.md`. Fase 2: scritture con `rapi send`, approvate una per una sulla console del terminale di `rapi open` (opzione `approve=<s>`, 300 s); con l'opzione `popup` anche da un popup Sì/No di Windows (WSL), che indebolisce la garanzia della console (`rapi-spec.md` §6). |
| `vci` | PowerCLI verso un vCenter: `vci login` lo fa l'operatore da terminale (Get-Credential), su disco resta solo l'identificativo di sessione in `~/.rx/vci/<server>.session` (0600); Claude usa `vci status` e `vci run -c '...'` / `vci run file.ps1`. Server in `VCI_SERVER`; vCenter dietro un bastion: `VCI_VIA=<master rxm>` (inoltro sulla master, porta `VCI_PORT`); TLS verificato con `~/.rx/vci/ca-bundle.pem` (CA di sistema + VMCA del vCenter). Richiede `pwsh` e il modulo PowerCLI. La sola lettura la garantisce il ruolo dell'account in vCenter, non lo script. Descrittore d'esempio: `clients/demo/integrations/vcenter.md`. |
| `install.sh` | Link di `rx`/`rxm`/`rapi`/`vci`/`agents-tmux` in `~/bin` e file vuoti in `~/.rx`. |
| `agents-tmux` | Sessione tmux `agents` dalla radice del repo; le deleghe di `agents/delega` vi aprono una finestra ciascuna (regole in `CONTRIBUTING.md`). |
| `windows-remoting.md` | Proposta: canale PowerShell remoto verso domini Windows (codepage, trasferimento file, regole). |

## Installazione (per ogni collega)
WSL nuova: prima `docs/01-setup-wsl.md` (pacchetti, Node, agenti). Poi:
```
tools/install.sh
```
Poi, a mano:
1. `~/.rx/masters.tsv`: una riga per bastion/apparato diretto (`nome  ip  profilo  ttl  cliente`, TAB). Profili:
   `default`, `legacy-rsa` (apparati che offrono solo `ssh-rsa`), `legacy-dh` (solo kex
   `diffie-hellman-group14-sha1`, es. Brocade FastIron; include `legacy-rsa`). Colonne opzionali: `auth` (`key|password`) e
   `via` = nome di un'altra master, per un apparato raggiungibile solo dal bastion (es. un load balancer raggiungibile solo dal bastion):
   `rxm open` apre la master con un salto che **riusa solo** la master di `via` (ControlMaster=no, BatchMode=yes,
   mai un login nuovo sul bastion), che deve essere già aperta; un solo salto; con `via`, `auth` va scritta.
   `auth=key:<file>:<utente>`: chiave propria della master in `~/.rx/keys/<file>` (data da altri, la installa
   l'operatore con permessi 600) e login come `<utente>`, es. un account applicativo su un target dietro `via`;
   l'eventuale passphrase la chiede ssh a terminale in `rxm open`. Host key in `~/.ssh/known_hosts` sotto l'IP.
   In inventario l'apparato va col nome della master e bastion `-net` (o `-`): `rx` usa solo il socket della master.
2. `~/.rx/inventory.tsv`: una riga per host (`fqdn  bastion  ambiente  cliente`, TAB). Bastion = IP del bastion,
   `=<IP>` per il bastion stesso, `-` o `-net` per routing diretto. Valori per cliente: `clients/<c>/ACCESS.md`.
3. `rxm gen-ssh` (genera `~/.ssh/rx_masters.conf`) e in cima a `~/.ssh/config`: `Include ~/.ssh/rx_masters.conf`.
4. `rxm vault init`: `nome<TAB>utente<TAB>password`, una riga per master; passphrase a scelta (mai salvata).
5. API (`rapi`, se servono): riga in `~/.rx/apis.tsv` (`nome  cliente  base_url  auth  ttl  voce_vault  rete  opzioni`,
   TAB; es. `demo-jira  demo  https://<jira>  bearer  8h  api-demo-jira  direct  -`; auth `bearer|basic|header:<Nome>`,
   opzioni `ca=<file>` oppure `pin=<sha256 del certificato>` per gli auto-firmati, vedi `rapi-spec.md` §4) e nel vault
   `api-<cliente>-<api><TAB><utente><TAB><token>` (`rxm vault edit`).
6. Chiavi per cliente (al posto della password, dove il cliente le ammette): riga in `~/.rx/keys.tsv`
   (`cliente  from  opzioni  [utente]`, TAB; es. `demo  10.99.0.0/24  restrict,port-forwarding,pty`; `from=`
   obbligatorio), poi `rxm key gen <cliente>`, con la master aperta `rxm key deploy <master>` (backup di
   `authorized_keys`, niente duplicati, prova di login con la sola chiave) e `auth=key` come sesta colonna in
   `masters.tsv`. Da lì `rxm open` non chiede più il vault per quella master. Commento della chiave:
   `<utente>@<cliente> <proprietario> rxm AAAA-MM`, proprietario = `git config --global user.email` (o `$USER@host`):
   con un utente condiviso sul target (es. un utente di servizio comune) ogni riga di `authorized_keys` dice di chi è.
   `rxm key status` mostra impronta e presenza sul bastion; `rxm key revoke <master>` toglie la riga. La chiave sta in `~/.rx/keys/`, mai in `~/.ssh/config`.
7. Ogni giorno: `rxm open all` (o per cliente), poi gli sblocchi specifici (es. passphrase della chiave di `hop` sui bastion).
8. Proxy (bastion con `hop` e keychain): `rxm proxy up <master>` inoltra l'agent keychain del bastion in
   `~/.rx/agents/<master>.sock` attraverso la master aperta; la chiave sysadmin resta sul bastion, la WSL chiede solo
   firme (base per `ssh -J` diretto ai target). Solo master che in `inventory.tsv` fanno da bastion; rc 3 = keychain
   non sbloccato, rc 4 = master chiusa. `rxm status` colonna PROXY (`on`, `off`, `locked`, `stale`); `rxm proxy down`,
   e `rxm close` lo toglie da sé. Lanciabile anche da Claude (nessuna credenziale, stesso potere di `rx` via `hop`).
9. Host key dei target per l'accesso diretto: `rxm hostkeys <fqdn>...` le legge sul target via `hop` (tutti i tipi:
   il client preferisce ED25519, il known_hosts dei bastion spesso ha solo ECDSA) e le scrive in
   `~/.rx/known_hosts.<master>`, poi controllo stretto (mai "yes" alla cieca). Chiave registrata cambiata o sparita:
   si ferma con rc 5 e mostra le impronte; si sovrascrive solo con `--force` da terminale.
10. `rx` sceglie la strada per gli host dietro `hop` con `RX_VIA`: `auto` (default: proxy se `rxm proxy up` è attivo
    e keychain sbloccato, altrimenti `hop` come prima), `hop`, `proxy` (rc 3 se non possibile). Via proxy: `logger`
    di audit sul bastion come `hop` (`<utente> use root account on <host>` + riga `rx-proxy` con il comando; se
    fallisce il comando non parte, rc 6), host key registrate da sole se mancano (mai sostituite: rc 5), master per
    target 10 minuti (`~/.rx/cm/t.<master>.<host>`, chiuse da `rxm proxy down`/`close`), stdin libero, niente bug
    del `$2` di `hop`. Su rc 255 nessun ripiego automatico (il comando potrebbe essere partito): `RX_VIA=hop`.
    In `rx.log` la colonna bastion dice la strada (`<IP>/proxy`, `<IP>/hop`).
11. File: `rx get <host> <file-remoto> [destinazione]` e `rx put <host> [file-locale] <file-remoto>`, sha256
    verificato, limite 150 MB (`--max`, `RX_MAX_MB`). Senza percorso locale e da terminale: finestra di Windows
    (`RX_WINDIR`, default `C:\temp`). `get`: anche via `hop` (base64); file sensibili bloccati (shadow, chiavi
    private per nome o contenuto, `.key/.p12/.pfx/.jks/.kdbx`, `.env`, `.netrc`, ...) salvo `--sensitive` da
    terminale; scaricamento su `.rxpart`, rinominato solo se lo sha256 torna. `put`: dietro `hop` solo col proxy;
    temporaneo nella stessa directory, sha256, `mv` atomico; file esistente solo con `--force` (backup
    `.rxbak-<data>`, proprietario e permessi del vecchio), nuovo `root:root 0644` salvo `--owner`/`--mode`.
    Exit: 7 sha256 diverso, 8 sensibile, 9 troppo grande, 10 esiste già. In `rx.log` percorsi, dimensione e sha256.

## Sicurezza
- Vault GPG simmetrico senza cache: decifrato solo in RAM durante `rxm open`/`rxm vault edit`.
- Chiavi `rxm key`: ed25519 senza passphrase in `~/.rx/keys/` (600), usate solo da `rxm open` (`IdentitiesOnly`,
  `IdentityAgent=none`, niente password come ripiego). Mitigazione: `from=` (solo dalla VPN/ufficio) e `restrict`
  nella riga di `authorized_keys`; la chiave dà solo l'utente personale sul bastion, root sui target resta dietro lo
  sblocco di keychain/`hop`. Deny per Claude su `~/.rx/keys/` e su `rxm key gen/deploy/revoke`.
- `rxm open/vault/gen-ssh/key gen|deploy|revoke` chiedono un terminale: Claude non può lanciarli. I deny in `.claude/settings.json`
  bloccano `gpg`, quei comandi e la lettura del vault.
- `rapi open <nome>` (solo da terminale, in primo piano) tiene il token in memoria fino al TTL; Claude usa
  `rapi read`/`rapi policy check` e non vede mai il token. Il processo blocca ptrace e `/proc/<pid>/mem`
  (`PR_SET_DUMPABLE=0`), non segue i redirect, non usa cookie, passa solo gli header in lista bianca e oscura il token
  se ricompare in una risposta. Log in `~/.rx/api.log` (mai header né body delle risposte).
  Collaudo: `python3 -m unittest tools/tests/test_rapi.py` (server HTTPS finto, richiede `openssl`).
- Rischio residuo di `rapi`: chi ha lo stesso utente Linux (o root) può usare una sessione aperta, come le master ssh.
- `rx` usa sempre BatchMode: non chiede password e non riprova (i bastion contano i tentativi per i lockout).
