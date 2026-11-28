---
name: <fqdn>                 # o nome della famiglia, es. web*.demo.example
type: linux                  # linux | windows | switch | appliance | service | famiglia
role: <a cosa serve>
drive: rx (hop)             # rx (hop) | rx (bastion) | rx -net | rx -ps (proposta) | api (<integrazione>) | manuale (RDP) | web
env: prod
apps: no                     # no | cli | manuale  → le skill di patching fermano/riavviano le app se ≠ no
skills: []
updated: AAAA-MM-GG
---

# <fqdn>

## Cos'è
Ruolo, OS, dimensioni, servizi principali. Ogni fatto con la data in cui è stato verificato.

## Peculiarità
Cose che sorprendono chi ci arriva la prima volta (path non standard, bug noti, script nostri, esclusioni).

## Applicazioni a nostro carico (solo se `apps` ≠ no)
Le istruzioni le fornisce chi gestisce l'app: non inventare passi. `apps: cli` → passi via `rx <fqdn>` (root
via hop), ognuno con conferma. `apps: manuale` → promemoria per l'operatore, si attende "fatto".

### Stato atteso prima del fermo (sola lettura)
```
systemctl is-active httpd
```
### Fermo
1. `systemctl stop httpd`
### Verifica fermo
```
systemctl is-active httpd   # atteso: inactive
```
### Ripristino (dopo patching/reboot)
1. `systemctl start httpd`  (o: parte da sola al boot? specificare)
### Verifica ripristino
```
systemctl is-active httpd; curl -sk -o /dev/null -w '%{http_code}\n' https://localhost/
```
### Note
Dipendenze, ordine rispetto ad altri host, chi avvisare.

## Storia
- [AAAA-MM-GG titolo](../history/AAAA-MM-GG-slug.md)
