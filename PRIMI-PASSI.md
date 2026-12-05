# Primi passi: da Windows pulito al primo comando

Prima, se Claude Code è nuovo per te: `docs/00-introduzione.md`.

Checklist lineare. Ogni passo: cosa fare, cosa scrivere, come verificare. Gli esempi usano il cliente `demo`
(bastion `10.99.0.10`, FortiGate `10.99.0.1`, dominio `demo.example`): sostituiscili con i valori veri.
Approfondimenti: `docs/01-setup-wsl.md`, `tools/README.md`, `bastion/SETUP.md`, `docs/04-fortigate-rest.md`.

Tempo: circa un'ora, senza contare il bastion e l'utente API del FortiGate (dipendono da altri).

---

## Parte A: la postazione

### A1. WSL
PowerShell da amministratore:
```
wsl --install -d Ubuntu-24.04
```
Riavvia, apri "Ubuntu", crea l'utente Linux.
**Verifica**: `wsl -l -v` (PowerShell) mostra Ubuntu-24.04 con VERSION 2.

### A2. Pacchetti
```
sudo apt update && sudo apt install -y git openssh-client gnupg pinentry-curses python3 openssl jq tmux curl nano
```
**Verifica**: `python3 --version` ≥ 3.11, `ssh -V` ≥ 8.

### A3. Claude Code
```
curl -fsSL https://claude.ai/install.sh | bash
claude --version
```
Al primo `claude` fai il login (abbonamento Claude o chiave API). Esci con `/exit`.

### A4. Il repo
```
git clone <url-di-questo-repository> ~/ops        # oppure: mkdir ~/ops && tar xzf ardesia.tgz -C ~/ops --strip-components=1
cd ~/ops && git remote rename origin kit 2>/dev/null; git checkout -b main
```
Il tuo lavoro (clienti, storia, inventari) va in un remoto **privato** tuo (`git remote add origin ...`), mai nel
repository pubblico del kit: così il repo è anche il backup, e dal kit puoi continuare a prendere gli aggiornamenti.
**Verifica**: `ls` mostra `CLAUDE.md tools bastion clients docs ...`.

### A5. Strumenti
```
cd ~/ops && tools/install.sh
grep -q 'HOME/bin' ~/.bashrc || echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
python3 -m unittest tools/tests/test_rapi.py
```
**Verifica**: `which rx rxm rapi` → `~/bin/...`; i test finiscono con `OK` (un `BrokenPipeError` stampato in mezzo
è normale: è il test del certificato sbagliato).

### A6. Livello personale
`~/.claude/CLAUDE.md` (fuori dal repo), per esempio:
```
- Rispondi in italiano, conciso.
- Non fare commit né push se non te lo chiedo.
```

---

## Parte B: il primo cliente

### B1. Struttura
```
cd ~/ops
cp -r clients/demo clients/acme          # "acme" = sigla breve del cliente, minuscola
```
Poi in `CLAUDE.md`:
- tabella dei domini: `| *.acme.local | ACME |`
- sezione Clienti: `- **ACME** (<nome>): @clients/acme/ACCESS.md`

Compila `clients/acme/ACCESS.md`: percorsi di rete, bastion (nome, IP, dominio servito), apparati diretti,
sblocchi. Tieni `clients/demo/` come riferimento o cancellalo (anche dalla sezione Clienti di `CLAUDE.md`).

### B2. Master ssh
`~/.rx/masters.tsv` (separatore **TAB**: in nano attenzione che resti un TAB vero):
```
# nome	ip	profilo	ttl	cliente	auth
bastion01	10.99.0.10	default	8h	acme	password
SW-CORE	10.99.0.2	legacy-rsa	8h	acme	password
```
- `profilo legacy-rsa` solo per apparati che offrono solo `ssh-rsa` (switch vecchi).
- `auth=key` più avanti (passo B6), quando la password funziona.

```
rxm gen-ssh                              # mostra il file e chiede conferma
```
Poi in **cima** a `~/.ssh/config` (crealo se non c'è, `chmod 600`):
```
Include ~/.ssh/rx_masters.conf
```
**Verifica**: `ssh -G bastion01 | grep -i controlpath` mostra `~/.rx/cm/bastion01`.

### B3. Vault
```
rxm vault init
```
Scegli la passphrase del vault (almeno 12 caratteri, chiesta due volte; non è salvata da nessuna parte: se la perdi
rifai il vault). Si apre nano con una riga d'esempio commentata per ogni master con password: per ciascuna scrivi
`<master>` Tab `ssh-password` Tab `<utente>` Tab `<password>`, con il tasto Tab (Alt+P mostra i TAB come `»`); salva
ed esci. Una riga sbagliata riapre l'editor. Formato e tipi: `tools/rxvault.md`.
**Verifica**: `rxm vault check` (voci senza segreti, "tutto allineato"); `ls -l ~/.rx/vault.gpg` (600).

### B4. Inventario
`~/.rx/inventory.tsv` (TAB):
```
# host	bastion	ambiente	cliente
bastion01.acme.local	=10.99.0.10	-	acme
web01.acme.local	10.99.0.10	prod	acme
SW-CORE	-net	prod	acme
```
- `=<IP>`: comando sul bastion stesso. `<IP>`: target dietro il bastion (via `hop`). `-`: Linux in routing
  diretto (il nome deve essere quello della master). `-net`: apparato di rete (CLI).

### B5. Primo collegamento (VPN già aperta)
```
rxm open acme              # chiede la passphrase del vault, apre le master del cliente
rxm status
rx bastion01.acme.local 'hostname; id -un; uptime'
```
**Verifica**: `rxm status` mostra `open`; `rx` stampa nome, il tuo utente e l'uptime; `~/.rx/rx.log` ha la riga.
Errori: exit 4 = master chiusa; timeout = VPN/percorso (vedi `ACCESS.md`); `Permission denied` = utente/password
nel vault. Niente tentativi a raffica: i bastion contano i fallimenti.

### B6. (Facoltativo) Chiave al posto della password
`~/.rx/keys.tsv` (TAB): `acme	<rete da cui arrivi, es. pool VPN>/24	restrict,port-forwarding,pty`
```
rxm key gen acme
rxm key deploy bastion01        # con la master aperta
```
Poi in `masters.tsv` la sesta colonna di `bastion01` diventa `key`; `rxm close bastion01; rxm open bastion01`.
**Verifica**: `rxm key status` mostra la chiave presente; `rxm open` non chiede più la passphrase del vault.

### B7. Bastion e target
Segui `bastion/SETUP.md` (installazione di `hop` e degli script, chiave verso i target, primo `hop`).
**Verifica finale**: `rx web01.acme.local 'hostname; uptime'` dalla WSL.

---

## Parte C: FortiGate via REST (se serve)
Dettagli e comandi FortiOS: `docs/04-fortigate-rest.md`.

1. Chi gestisce il FortiGate crea l'utente REST API in sola lettura, con trusthost = IP con cui arrivi, e genera
   il token.
2. Impronta del certificato:
   `openssl s_client -connect 10.99.0.1:443 </dev/null 2>/dev/null | openssl x509 -noout -fingerprint -sha256`
   e confrontala con un secondo percorso (GUI dalla LAN, bastion).
3. Policy: `cp clients/demo/integrations/fgt.* clients/acme/integrations/` e in `fgt.policy.toml` cambia
   `api = "acme-fgt"`. Nel descrittore `fgt.md` aggiorna client, base_url, vault, network.
4. `~/.rx/apis.tsv` (TAB):
   `acme-fgt	acme	https://10.99.0.1	bearer	8h	api-acme-fgt	direct	pin=<impronta>`
5. Token nel vault: `rxm vault edit` → riga `api-acme-fgt	api-token	claude-ro	<token>`.
6. Prova a secco: `rapi policy acme-fgt check GET /api/v2/monitor/system/status` → `allowed: true`.
7. In un terminale dedicato: `rapi open acme-fgt` (resta in primo piano).
8. Da un altro terminale: `rapi read acme-fgt GET /api/v2/monitor/system/status`.
**Verifica**: busta JSON con `"status": 200` e la versione di FortiOS; riga in `~/.rx/api.log`.
Exit 6 con "impronta DIVERSA": controlla il `pin=`; exit 1 con 401: token o trusthost.

---

## Parte D: la prima sessione di lavoro
```
cd ~/ops && claude
```
1. Chiedi: "Leggi CLAUDE.md e clients/acme/ACCESS.md e dimmi cosa hai capito dell'accesso ad ACME." Correggi
   subito quello che non torna, nel file giusto.
2. Chiedi: "Baseline in sola lettura su web01.acme.local: OS, uptime, spazio, ultimi aggiornamenti." Approvi i
   singoli `rx` quando li propone.
3. Chiedi: "Scrivi la scheda di web01 in inventory e una voce di history per oggi." Rileggi, poi commit.
4. Da qui: `docs/05-evoluzione.md`.

## Fine giornata
```
rapi close acme-fgt; rxm close all
```
VPN giù a mano.
