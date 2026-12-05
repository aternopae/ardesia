# 4. FortiGate via REST API

Due strade, a seconda di dove il FortiGate risponde sulla 443:

| Il FortiGate è raggiungibile... | Strumento | Dove gira | Credenziale |
|---|---|---|---|
| dalla WSL (VPN/LAN) | `rapi` (`tools/rapi`), policy in `clients/<c>/integrations/fgt.policy.toml` | WSL | token dal vault, tenuto da `rapi open` |
| solo da un bastion | `fgt` (`bastion/bin/fgt`) via `rx <bastion>` | bastion | token o login digitati da te sul bastion (`fgt token`/`fgt login`) |

Preferisci `rapi`: token mai su disco, policy e approvazione delle scritture.

## 4.1 Sul FortiGate (lo fa chi lo gestisce)
Profilo in sola lettura e utente REST API limitato all'IP da cui arrivi:
```
config system accprofile
    edit "api-ro"
        set secfabgrp read
        set ftviewgrp read
        set authgrp read
        set sysgrp read
        set netgrp read
        set loggrp read
        set fwgrp read
        set vpngrp read
        set utmgrp read
        set wifi read
    next
end
config system api-user
    edit "claude-ro"
        set accprofile "api-ro"
        set vdom "root"
        config trusthost
            edit 1
                set ipv4-trusthost <IP-visto-dal-FortiGate> 255.255.255.255
            next
        end
    next
end
execute api-user generate-key claude-ro
```
Verifica i nomi dei permessi sulla tua versione di FortiOS (cambiano tra le release). Il token compare una sola
volta: lo copi direttamente nel vault, non in chat, non in un file.

IP da mettere nel trusthost: con FortiClient su Windows è l'IP VPN di Windows (WSL2 esce in NAT); con `openfortivpn`
nella WSL è l'IP di `ppp0`; dall'ufficio è l'IP della LAN (o del NAT verso il firewall).

## 4.2 Impronta del certificato (`pin=`)
La GUI di un FortiGate ha quasi sempre un certificato autofirmato (`Fortinet_Factory`, CN = numero di serie) o
scaduto: la verifica della catena fallisce. Invece di disattivarla, `rapi` fissa l'impronta SHA-256 e chiude la
connessione **prima** di inviare il token se non coincide.
```
openssl s_client -connect <ip>:443 </dev/null 2>/dev/null | openssl x509 -noout -subject -enddate -fingerprint -sha256
```
Confronta l'impronta con un secondo percorso fidato (dettagli del certificato nella GUI aperta dalla LAN, o la stessa
lettura da un bastion interno). Se il FortiGate ha un certificato firmato da una CA aziendale e un nome valido, usa
`ca=<file>` invece di `pin=`.

## 4.3 Sulla WSL
```
# ~/.rx/apis.tsv (TAB)
demo-fgt	demo	https://10.99.0.1	bearer	8h	api-demo-fgt	direct	pin=AB:CD:...:EF
# vault: rxm vault edit  ->  api-demo-fgt<TAB>api-token<TAB>claude-ro<TAB><token>
```
Policy: `clients/demo/integrations/fgt.policy.toml` (sola lettura di monitor e cmdb; deny su backup, admin,
api-user, certificati, debug, firmware). Prova a secco senza sessione:
```
rapi policy demo-fgt check GET /api/v2/monitor/system/status       # allowed: true
rapi policy demo-fgt check GET /api/v2/monitor/system/config/backup # vietato da [[deny]]
```
Collaudo:
```
rapi open demo-fgt                                     # terminale dedicato: passphrase del vault, resta in primo piano
rapi read demo-fgt GET /api/v2/monitor/system/status   # da un altro terminale, o lo fa Claude
```
Poi aggiorna il descrittore (`status: lettura`, data, versione FortiOS) e la scheda dell'apparato.

## 4.4 Uso con Claude
La skill `net-fortigate` copre la diagnosi "non passa il traffico" (router lookup → policy lookup → rotte connesse
che nascondono le statiche → tunnel → sessioni) e il formato del brief per chi gestisce il firewall.

## 4.5 Se un giorno servono scritture
1. Autorizzazione del cliente, scritta nel descrittore (`authorized_by`, elenco chiuso di operazioni).
2. Profilo sul FortiGate con il minimo di `write` necessario (o un secondo utente API dedicato).
3. Una regola `write` stretta nella policy (path esatto, `body_allowed_keys`, `body_required_keys`, `body_match`
   sugli enum), una per tipo di operazione. Esempio commentato in `fgt.policy.toml`.
4. Prima scrittura reale su un oggetto di prova, approvata sulla console di `rapi open`; voce di storia.
5. FortiGate gestito da FortiManager: le modifiche locali vengono sovrascritte. Le scritture vanno fatte sul FMG
   (JSON-RPC, altro descrittore) o non si fanno.

## 4.6 FortiManager
`bastion/bin/fmg` (JSON-RPC, solo `get`, certificato fissato, login digitato da te). `rapi` per ora non lo
supporta: JSON-RPC usa una sessione da login (`session-login`, fase 4 di `tools/rapi-spec.md`, da implementare).
