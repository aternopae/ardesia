# Cliente DEMO: accesso

> Cliente d'esempio del kit. Struttura e tono sono quelli reali: sostituisci i valori col primo cliente vero e
> tieni solo le sezioni che servono. Solo come si entra. Oggetti: `inventory/`. Cliente, perimetro e pendenze: `README.md`.

## Percorsi di rete
Come si arriva alla rete del cliente, a seconda di dove si trova l'operatore. Quale percorso è in uso oggi non sta
qui: lo dice l'operatore. Ogni percorso deve portare all'accesso CLI (`rx`, `rapi`).

| Percorso | Da dove | Prerequisito | Raggiunge | Stato |
|---|---|---|---|---|
| `forti-c2l` | ovunque | VPN client2lan FortiClient/openfortivpn verso il FortiGate del cliente, aperta dall'operatore (password + OTP a mano) | bastion 10.99.0.10, FortiGate 10.99.0.1:443 | da collaudare |
| `lan-ufficio` | ufficio | nessuno | switch core 10.99.0.2 | da collaudare |

Verifica rapida della VPN (solo lettura): `pgrep -a -x openfortivpn; ip -br addr show | grep '^ppp'; ip route | grep ppp`.
VPN giù o timeout verso un bastion: chiedi all'operatore di aprirla / da che percorso lavora, non riprovare.

## Bastion
| Dominio target | Bastion | IP | Master rxm | Wrapper |
|---|---|---|---|---|
| `*.demo.example` | bastion01.demo.example | 10.99.0.10 | bastion01 | `hop` nostro in `~/scripts/bin` (bastion/deploy.sh) |

- Sul bastion si lavora col **proprio utente personale**: niente sudo per leggere o curiosare; sudo solo per il
  patching del bastion stesso, con conferma.
- I target li risolve il bastion: in `~/.rx/inventory.tsv` per FQDN. Riga: `<fqdn>\t10.99.0.10\t<ambiente>\tdemo`.
- Il bastion stesso: riga `bastion01.demo.example\t=10.99.0.10\t-\tdemo` (`rx` esegue sul bastion, senza `hop`).

## Routing diretto
| Nome | IP | Via | Master rxm |
|---|---|---|---|
| SW-CORE | 10.99.0.2 | `rx` (-net) | SW-CORE (profilo `legacy-rsa` se offre solo ssh-rsa) |

## API
| API (`rapi`) | Base URL | Percorsi | Descrittore |
|---|---|---|---|
| `demo-fgt` | https://10.99.0.1 | `forti-c2l` (trusthost dell'utente API = IP della VPN) | `integrations/fgt.md` |

## Sblocchi prima dell'uso (li fa l'operatore, a mano)
1. **Master**: `rxm open bastion01` (o `rxm open demo`); ControlPersist 8h.
2. **Chiave di `hop`** (se ha passphrase): un `hop <target>` a mano sul bastion; keychain la tiene per il TTL.
3. **API**: `rapi open demo-fgt` in un terminale dedicato (resta in primo piano, approva le scritture).

Errori tipici:
- `rx` esce con 4: master chiusa, punto 1 (`rxm status`).
- `hop: chiave non sbloccata` (rc 254): punto 2.
- `Host key verification failed` con master aperta: host key del **target** non nota al bastion. L'operatore fa un
  `hop <target>` a mano verificando l'impronta; niente accept-new.
- `rapi` esce con 4: punto 3. Con 6 e "impronta DIVERSA": certificato cambiato, lo verifica l'operatore.

L'errore al primo `rx` della sessione è normale: fermati, indica cosa sbloccare (nome + IP), riprova solo dopo l'ok.

## Accesso manuale (promemoria)
- GUI del FortiGate: https://10.99.0.1 (solo operatore).
