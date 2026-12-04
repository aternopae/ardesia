# Ardesia

Un agente personale con un nome, un carattere e un metodo, e un kit per il lavoro sistemistico multi-cliente con
Claude Code (o un altro harness). Ardesia è anche il carattere di default dell'agente (`esempi/ardesia/`): si
rinomina e si cambia liberamente.

## Il kit sistemistico

Kit per riprodurre una postazione di lavoro sistemistico in cui **Claude Code lavora dentro un repo di
conoscenza** (regole, accessi, schede degli oggetti, storia, procedure) e arriva ai sistemi dei clienti solo da canali
controllati: `rx` (ssh via bastion o diretto, apparati di rete), `rapi` (API REST con token che Claude non vede, es.
FortiGate e Jira). Gli sblocchi (VPN, master ssh, sessioni API) li fai tu.

## Da dove partire
- **Vuoi un agente tuo** (nome, carattere, profilo di te, metodo): `BOOTSTRAP.md`.
- **Amministri server e apparati** e vuoi il metodo con `rx`/`rapi`: `PRIMI-PASSI.md`.

## Contenuto
| Percorso | Cosa |
|---|---|
| `docs/00-introduzione.md` | **prima di tutto**: come Claude Code usa un repo di markdown e skill, cosa aggiunge al modello, portabilità verso Codex e simili |
| `PRIMI-PASSI.md` | **poi da qui**: setup da zero passo per passo, con verifiche |
| `BOOTSTRAP.md` | **il tuo agente**: percorso guidato (skill `avvio-agente`) per profilo, nome, carattere, avatar, stile, metodo |
| `agente-modello/` | modelli dei file dell'agente: `identita.md`, `profilo-operatore.md`, `stile-scrittura.md`, `metodo.md` (classi di conoscenza, punteggio dei comandi, foto per il rollback), `postazione.md` |
| `esempi/ardesia/` | **il carattere di default** del kit: identità e avatar, da rinominare e cambiare liberamente |
| `esempi/profilo-operatore-esempio.md` | un profilo dell'operatore completo (persona immaginaria): SHARED, PRIVATE, fonti, contromosse, osservazioni datate |
| `esempi/klara/` | un codice d'identità completo, usato in lavoro reale: esempio di carattere più ricco |
| `CLAUDE.md` | regole operative per Claude (caricato a ogni sessione): parti da qui e adattalo |
| `CONTRIBUTING.md` | condiviso vs personale, rami, regole su contenuti e skill |
| `.claude/settings.json` | deny/ask/allow: niente ssh diretto, niente gpg, niente lettura di vault e chiavi |
| `.claude/skills/` | `net-fortigate` (REST in sola lettura), `net-comware` (switch HPE/H3C), `disk-triage`, `regia`, `avvio-agente` (bootstrap dell'agente personale) (quando e a chi delegare: sotto-agenti Claude/Codex/Gemini in una copia isolata del repo) |
| `tools/` | `rx`, `rxm`, `rapi` (+ test, specifica), `agents/delega` e `agents-tmux` (sotto-agenti), `install.sh`: vedi `tools/README.md` |
| `bastion/` | `SETUP.md` (preparare un bastion: del cliente o tuo) e script da installare nella propria home: `hop`/`hopm` (salto ai target, N host), check e azioni di patching, `fgt`/`fmg` |
| `integrations/` | quadro per API, ticketing e posta; modello di descrittore |
| `clients/demo/` | cliente d'esempio completo: ACCESS, README con pendenze, inventory (FortiGate), history, integrazione `fgt` con policy |
| `docs/` | 0 introduzione, 1 setup WSL (requisiti e pacchetti raccomandati), 2 architettura, 3 skill, 4 FortiGate REST, 5 **come evolverlo**, 6 **avviare un agente da zero** (identità, profilo, classi di conoscenza, punteggio dei comandi, perimetro), 7 **conoscenza cifrata per perimetro** (idea di fondo, non ancora implementata) |

## Avvio rapido
Se non conosci Claude Code: `docs/00-introduzione.md` (dieci minuti), poi `docs/06-agente-da-zero.md` (come dare all'agente carattere, un profilo di te e regole su cosa può sapere e condividere). **Da zero: `PRIMI-PASSI.md`** (checklist lineare da Windows pulito al primo `rx` e alla prima `rapi read` sul
FortiGate); per il bastion `bastion/SETUP.md`. In sintesi:
1. `docs/01-setup-wsl.md`: WSL, pacchetti, Claude Code, `tools/install.sh`, test di `rapi`.
2. Leggi `docs/02-architettura.md` (cinque minuti: è il perché di tutto il resto).
3. Primo cliente: copia `clients/demo/` in `clients/<sigla>/`, compila `ACCESS.md`, aggiungi l'import e la riga
   dei domini in `CLAUDE.md`, le righe in `~/.rx/masters.tsv` e `~/.rx/inventory.tsv`, `rxm vault init`, `rxm open`.
4. Prima sessione: `cd <repo> && claude`, chiedi una baseline in sola lettura su un host. Osserva le richieste di
   approvazione: sono volute.
5. FortiGate: `docs/04-fortigate-rest.md`.
6. Da lì in poi: `docs/05-evoluzione.md`. Il kit è fatto per crescere col tuo lavoro, non per essere usato così com'è.

## Requisiti
Windows 10/11 con WSL2 (Ubuntu 24.04 consigliata), Python ≥ 3.11, OpenSSH, GnuPG, openssl, jq, tmux; un abbonamento
Claude o una chiave API per Claude Code. Sui bastion: bash ≥ 4.2, `logger`, facoltativi `keychain`, `tmux`, `jq`, `curl`.

## Stato degli strumenti
- `rx`, `rxm`, `rapi` (fasi 1-3), script da bastion: in uso quotidiano su clienti reali. Nel kit `sshr` (wrapper di
  un cliente) è diventato `hop`, configurabile: provalo su un host di test prima di fidarti.
- `rapi pin=`: aggiunto per il kit, coperto dai test (`TPin`), non ancora provato su un FortiGate reale.
- `rx`/`rxm`: niente test automatici, collaudati a mano. Proxy/agent inoltrato e `rx put`: funzionalità avanzate,
  usale dopo aver preso confidenza con il resto.
- Windows remoting: solo proposta.

## Crediti
- **Marco Guardigli** (github.com/mgua): idee per la configurazione di tmux della postazione (`mysetup`).
- **Marco Guardigli e Klaudija Stefan**: idee e soluzioni raccolte dalle istanze di agenti che hanno costruito,
  distribuite con licenza MIT e qui riscritte: icona dell'agente, decorazione della finestra tmux, parte PRIVATE del
  profilo cifrata e caricata all'avvio, eccezioni di perimetro, guida della sessione per la persona.
- **Klaudija Stefan**: l'attenta personalizzazione degli agenti, per conferire a ciascuno personalità e unicità.

## Licenza
MIT (`LICENSE`).
