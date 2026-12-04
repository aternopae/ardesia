---
name: vcenter
client: demo
family: tecnica
status: proposta          # proposta | lettura | attiva | sospesa | dismessa
system: vCenter <versione> (da `vci status` al collaudo), cluster <nome>
base_url: https://vcsa01.demo.example
access: PowerCLI via tools/vci (pwsh 7 e modulo VCF.PowerCLI nella home dell'operatore, WSL)
auth: Get-Credential al login dell'operatore; su disco solo l'identificativo di sessione (~/.rx/vci/<server>.session, 0600)
credentials: utenza dell'operatore; obiettivo un'utenza dedicata con ruolo Read-only
vault: nessuno (password digitata a ogni login)
network: forti-c2l; nome in /etc/hosts se il DNS interno non arriva alla WSL (lo aggiunge l'operatore)
tls: ~/.rx/vci/ca-bundle.pem = CA di sistema + sola VMCA di questo vCenter (da https://<vcenter>/certs/download.zip)
authorized_by: <chi, quando, per quale scopo>
updated: AAAA-MM-GG
---

# vCenter di DEMO (PowerCLI)

## Scopo
Leggere eventi, migrazioni (vMotion, DRS, Storage DRS), stato di VM, host, datastore e LUN. Utile per incrociare un
problema visto su una VM (lentezza, crash, perdita di storage) con quello che è successo sotto.

## Come si usa
- Operatore: `export VCI_SERVER=vcsa01.demo.example`, poi `vci login` da un proprio terminale (utente e password a
  richiesta). La sessione vale finché vCenter non la fa scadere per inattività; `vci logout` a fine lavoro.
- vCenter raggiungibile solo da un bastion: `VCI_VIA=<master rxm> VCI_SERVER=<fqdn> vci login` apre un inoltro sulla
  master (porta locale `VCI_PORT`, default 8443) e il nome va su `127.0.0.1` in `/etc/hosts`; serve il TCP forwarding
  acceso sul bastion. Il tunnel vive quanto la master; `vci logout` lo chiude.
- Claude: `vci status`, `vci run -c '<codice>'`, `vci run <file.ps1>` (script in `./tmp/`). Exit 4 = sessione assente
  o scaduta: chiedere `vci login`, non riprovare.
- Output compatto: `Select-Object` e `Format-Table`/`ConvertTo-Json`, niente dump interi.

## Letture e modifiche
`vci` non filtra i comandi (con PowerCLI non si può fare una lista bianca affidabile) e, finché si usa l'utenza
dell'operatore, può tutto: le azioni compaiono a suo nome nei log di vCenter. Il solo blocco tecnico è la conferma di
ogni `vci run` in Claude Code (`.claude/settings.json`), quindi lo script si legge prima di approvarlo.
- **Letture** libere: `Get-*`, `Get-View`, `Get-VIEvent`, `Get-Stat`, `Get-EsxCli` con metodi `list`/`get`.
- **Modifiche**: `Set-*`, `New-*`, `Remove-*`, `Move-*`, `Start-*`, `Stop-*`, `Invoke-*` su oggetti, metodi
  `*.Invoke()` diversi da `list`/`get`, chiamate di metodo su `Get-View` (es. `ReconfigVM`). Regole:
  1. se ne discute prima (cosa, perché, impatto, fermo);
  2. foto dello stato che si sta per cambiare, letta con `vci` e riportata nella voce di history;
  3. cmdlet mai usato: switch verificati con `Get-Help <cmdlet> -Parameter <nome>` o `Get-Command <cmdlet> -Syntax`,
     poi `-WhatIf` dove il cmdlet lo supporta;
  4. comando, stato attuale e verifica mostrati all'operatore; si esegue dopo il suo ok, un oggetto alla volta;
  5. verifica rileggendo lo stato, esito nella voce di history.
- Accensione, spegnimento, riavvio, migrazione di una VM: solo dopo aver verificato che non stia servendo (metodo,
  sezione E).
