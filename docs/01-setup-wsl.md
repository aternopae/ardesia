# 1. Setup della postazione (Windows + WSL + Claude Code)

> Versione a checklist, con gli esempi dei file: `../PRIMI-PASSI.md`. Qui le spiegazioni.

Obiettivo: una WSL in cui Claude Code lavora dentro questo repo e arriva ai clienti **solo** attraverso `rx`
(ssh via bastion o diretto) e `rapi` (API REST), con le credenziali sbloccate a mano da te.

## 1.1 Requisiti
Obbligatori: **Windows con WSL2** (o un Linux nativo) e **almeno un harness di agente** autenticato (Claude Code, oppure
Codex o un altro). Tutto il resto è raccomandato per gruppo: installa ciò che ti serve.

Da PowerShell come amministratore:
```
wsl --install -d Ubuntu-24.04      # verificato anche su Ubuntu 26.04
```
Riavvia, crea l'utente Linux. Memoria: WSL usa metà della RAM di Windows; per modelli locali (Ollama) ne servono
almeno 8 GB (`C:\Users\<utente>\.wslconfig`, sezione `[wsl2]`, `memory=8GB`).

## 1.2 Pacchetti raccomandati
Sistema (sudo):
```
sudo apt update
sudo apt install -y git curl unzip jq ripgrep tmux openssh-client gnupg openssl chrony \
  python3 python3-pip python3-venv \
  poppler-utils tesseract-ocr tesseract-ocr-ita tesseract-ocr-eng libemail-outlook-message-perl \
  libnss3 libnspr4 libasound2t64 libsecret-tools
```
| Gruppo | Pacchetti | A cosa serve |
|---|---|---|
| Base | git, curl, unzip, jq, ripgrep, tmux | repo, API, ricerche veloci; tmux per le sessioni degli agenti (`agents-tmux`) |
| Accessi | openssh-client, gnupg, openssl | `rx`/`rxm` (master ssh, vault GPG), certificati, collaudo di `rapi` |
| Tempo | chrony | orologio sincronizzato (metodo, sezione G); `tools/ora-check` usa solo Python |
| Python (≥ 3.11) | python3, pip, venv | `rapi` (usa `tomllib`), `ora-check`, script e report in venv |
| Documenti | poppler-utils, tesseract-ocr (+ita, +eng), libemail-outlook-message-perl | far leggere all'agente PDF (`pdftotext`), immagini e scansioni (OCR), mail `.msg` |
| PDF da HTML | libnss3, libnspr4, libasound2t64 + Playwright con Chromium in un venv (sotto) | report impaginati (tabelle, grafici) esportati in PDF |
| Portachiavi | libsecret-tools | CLI che salvano credenziali nel portachiavi |
| Facoltativi | neovim, openfortivpn, keychain | editor; VPN Fortinet dalla WSL (1.6); agent ssh persistente |

Report in PDF (esempio: tabelle con pandas, impaginazione HTML, stampa con Chromium), in un venv per progetto:
```
python3 -m venv .venv && .venv/bin/pip install pandas numpy playwright && .venv/bin/python -m playwright install chromium
```

Node.js (senza sudo; serve alle CLI degli agenti installate con npm), Node 24 LTS in `~/.local`:
```
mkdir -p ~/.local/opt ~/.local/bin && cd ~/.local/opt
V=v24.22.3; curl -fsSLO https://nodejs.org/dist/$V/node-$V-linux-x64.tar.xz
curl -fsSL https://nodejs.org/dist/$V/SHASUMS256.txt | grep "node-$V-linux-x64.tar.xz$" | sha256sum -c -
tar xf node-$V-linux-x64.tar.xz && ln -sfn node-$V-linux-x64 node
for b in node npm npx; do ln -sfn ~/.local/opt/node/bin/$b ~/.local/bin/$b; done
npm config set prefix ~/.local
echo 'export PATH="$HOME/bin:$HOME/.local/bin:$PATH"' >> ~/.bashrc
```

Harness e CLI degli agenti (almeno uno; il login lo fa ognuno, con il proprio account):
| Agente | Installazione | Login |
|---|---|---|
| Claude Code | `curl -fsSL https://claude.ai/install.sh \| bash` | `claude` → account claude.ai |
| Codex | `npm i -g @openai/codex` | `codex` → account ChatGPT |
| Gemini CLI | `npm i -g @google/gemini-cli` | `gemini` → account Google o API key |
| OpenCode | `npm i -g opencode-ai` | modelli gratuiti senza login; altri provider con `opencode auth login` |
| Ollama (modelli locali) | archivio ufficiale in `~/.local` (verifica lo sha256 della release) | locale: nessuno |

Facoltativo, per Windows e VMware da Linux: PowerShell 7 (pacchetto Microsoft o archivio in `~/.local`) con i moduli
che servono (es. VMware PowerCLI, PSWSMan per WinRM): vedi `tools/windows-remoting.md`.

Controllo finale, senza consumare token:
```
git --version; python3 --version; node --version; tmux -V; jq --version; claude --version
timedatectl show -p NTPSynchronized; tools/ora-check
```

Note WSL2:
- Rete in NAT di default: una VPN aperta su Windows (FortiClient) è usata anche dalla WSL; il firewall remoto vede
  l'IP VPN di Windows. Con `openfortivpn` nella WSL vede l'IP di `ppp0`. Conta per i trusthost delle API.
- I DNS interni dei clienti di solito non si risolvono dalla WSL: bastion e apparati per IP, target per FQDN
  risolti dal bastion.
- `rx get` senza destinazione apre la finestra "Salva con nome" di Windows via `powershell.exe` (interop attivo).
- L'orologio della WSL viene da Windows: dopo una sospensione controllalo (`tools/ora-check`).

## 1.3 Il repo
```
mkdir -p ~/ops && cd ~/ops && tar xzf /percorso/ardesia.tgz --strip-components=1   # oppure git clone del tuo remoto
git init -b main  # se non è già un repo
tools/install.sh                                    # link in ~/bin, ~/.rx con file vuoti
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc   # se install.sh lo segnala
python3 -m unittest tools/tests/test_rapi.py        # deve finire con OK
```
Poi segui `tools/README.md` (masters, inventario, vault, API). Metti il repo su un tuo remoto privato (GitLab/GitHub
privato): diventa la memoria di lungo periodo del lavoro.

## 1.4 Livello personale (fuori dal repo)
`~/.claude/CLAUDE.md` e `~/.claude/agente/`: identità dell'agente, tuo profilo, stile, metodo, postazione. Si
costruiscono con il bootstrap (`BOOTSTRAP.md`, skill `avvio-agente`), non a mano.
`.claude/settings.local.json` (gitignored): permessi tuoi in più (es. allow di comandi locali in sola lettura che
usi spesso). Le deny del file condiviso non si tolgono.

## 1.5 Giornata tipo
1. VPN del cliente (a mano: password + OTP), verifica `ip route`.
2. `rxm open <cliente>`, `rxm status`; sblocchi specifici (chiave di `hop` sul bastion).
3. `rapi open <api>` in un terminale o pannello tmux dedicato (resta in primo piano: lì approvi le scritture).
4. `cd ~/ops && claude`. Prima frase utile: il contesto (cliente, ticket, host) e cosa vuoi ottenere.
5. A fine lavoro: "chiudi il lavoro" → voce in `history/`, schede `inventory/`, pendenze, commit (su tua richiesta).

## 1.6 VPN Fortinet dalla WSL (facoltativo)
`openfortivpn` richiede sudo e crea `ppp0`; tienilo in una sessione tmux dedicata. Password e OTP digitati a ogni
connessione: niente password nel file di config, niente vault per la VPN. Claude verifica solo in lettura:
`pgrep -a -x openfortivpn; ip -br addr show | grep '^ppp'; ip route | grep ppp`.
