# ardesia

**An open-source, human-governed agentic workspace for IT infrastructure operations.**

*Persistent knowledge. Transferable skills. Controlled access. Human authority.*

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Status: Experimental](https://img.shields.io/badge/status-experimental-orange.svg)](#project-status)

Artificial intelligence can reason about infrastructure, but reasoning is not the same as knowing an environment, and knowing an environment is not the same as being authorised to change it.

**ardesia** is an experiment in making those distinctions explicit. It combines a personal AI agent, a persistent technical knowledge base, reusable operational skills and controlled access to real infrastructure. Its purpose is to make the experience accumulated by system administrators available to AI agents without surrendering the authority that comes with administering production systems.

Built from the practical needs of multi-customer IT operations, ardesia is both a working toolkit and a laboratory for developing, testing and sharing operational competence across agents and operators.

It is not a new language model. It is not a chatbot with a collection of system prompts. It is an attempt to engineer the environment in which a general-purpose AI can become a useful, knowledgeable and accountable technical colleague.

> **The agent may reason about anything. It should only be able to act within the capabilities deliberately granted to it.**

## Why ardesia exists

An infrastructure engineer does not start from scratch every morning. They know the customers, the systems, the exceptions, the history of previous incidents and the reasons behind decisions that may no longer be obvious. They know that the same command can be appropriate in one environment and dangerous in another.

A general-purpose language model does not automatically inherit this context. A larger context window is not a substitute for maintained knowledge; a confident answer is not evidence; a successful authentication is not permission to change a system.

ardesia addresses these problems by separating four concerns:

| Concern | Purpose |
| --- | --- |
| **Identity and method** | Give an agent a stable working identity, an understanding of its operator and an explicit operational method. |
| **Knowledge** | Preserve technical facts, decisions, customer context and evidence outside the model. |
| **Skills** | Encode reusable operational procedures, including prerequisites, verification and safety constraints. |
| **Capabilities** | Mediate the agent's interaction with real infrastructure under human authority. |

These concerns should evolve independently. Replacing the inference model should not mean losing the knowledge base. Sharing a skill should not require sharing a customer's credentials. Granting access to a system should not mean granting unrestricted authority over it.

## How it works today

The current distribution uses Claude Code as its primary agent harness. Markdown files provide operational context; skills describe procedures; local tools connect the agent to infrastructure through access paths established by the human operator. Delegation to additional agent backends is supported for selected tasks.

```mermaid
flowchart TD
    H[Human operator] -->|Directs work and approves changes| A[Agent harness]
    K[Markdown knowledge base] --> A
    S[Operational skills and policies] --> A
    H -->|Establishes access| M[RXM / SSH masters]
    H -->|Starts API session| R[RAPI]
    H -->|Authenticates| V[VCI]
    A --> X[RX]
    A --> R
    A --> V
    A --> D[Delegated agents]
    X --> M
    M --> B[SSH bastion or direct SSH]
    B --> T[Customer systems]
    R --> P[HTTP / HTTPS APIs]
    V --> C[vCenter]
    D --> W[Separate Git worktrees and review]
```

This is a logical overview of the current toolkit, not a diagram of a fully isolated security architecture. In the current implementation, the operator and harness can share the same Linux identity; see [Security model and limitations](#security-model-and-limitations).

### Identity is portable

An agent's name, personality, communication style, working method and understanding of its operator are represented in inspectable files rather than being inseparable from a particular inference model.

The repository provides templates and examples, not a mandatory persona. Each operator can instantiate an agent with its own identity and working relationship, while retaining common technical rules and procedures. Personal information and preferences belong outside the shared distribution.

Start with [BOOTSTRAP.md](BOOTSTRAP.md) if you want to create your own agent, or explore the [identity templates](agente-modello/) and [examples](esempi/).

### Knowledge belongs to the workspace

A repository is a more durable place for operational knowledge than a conversation transcript. Facts should be dated, their scope should be explicit, and the history of work should remain distinguishable from the current state of a system.

ardesia keeps access documentation, infrastructure descriptions, operational history, open issues and procedures in separate, purposeful locations. Its method distinguishes product knowledge, customer-system facts, customer policies, operator-specific information and team-wide rules.

One fact should have one authoritative home. A skill should describe how to perform an operation, not silently duplicate the inventory of every customer on which it might be performed.

Markdown and Git keep this knowledge inspectable, reviewable and transferable. The longer-term goal is a normalised, source-aware document corpus equally usable by agents and humans, without making any particular editor, model or proprietary knowledge store a prerequisite.

### Skills turn experience into reusable competence

The real value of an operational skill is not a clever prompt. It is the explicit preservation of a method: when it applies, which prerequisites matter, how to verify the result, when to stop and what requires human judgement.

The supplied skills and examples cover areas such as network equipment, FortiGate API access, disk troubleshooting, agent initialisation and coordinated delegation. A working procedure can be refined during ordinary operations, stripped of customer-specific dependencies, reviewed and shared with colleagues.

The project treats a less capable model as a useful test of interface quality: if a tool or skill requires sophisticated inference merely to understand its own status, there is probably an abstraction problem to solve.

## Infrastructure access toolkit

| Tool | Responsibility |
| --- | --- |
| [`rx`](tools/rx) | Remote command execution and file transfer over managed SSH access paths, including bastion-based workflows. |
| [`rxm`](tools/rxm) | SSH master connection lifecycle, authentication setup and access-path management. |
| [`rapi`](tools/rapi) | HTTP API intermediation with operator-established sessions, request policies and approval handling. |
| [`vci`](tools/vci) | PowerCLI access to VMware vCenter through operator-established sessions. |
| [`agents/delega`](tools/agents/delega) | Delegation of selected tasks to additional agent backends, with reviewable results. |
| [`agents-tmux`](tools/agents-tmux) | Terminal workspace for observing delegated agents. |
| [Bastion utilities](bastion/) | Helpers for access to downstream systems, administrative checks and operational procedures. |

See the [tool reference](tools/README.md) for the actual command syntax, current capabilities, prerequisites and limitations.

The architectural intention is to use existing protocols and mature system primitives rather than recreate them. OpenSSH remains responsible for SSH; the tools organise its use. RAPI is intended to remain a generic HTTP(S) intermediary, not a collection of product-specific business applications. Product semantics belong in skills, declarative policies and specialised integrations.

## The operating model

The human establishes the initial working context and opens the required access channels. The agent can then investigate the system, formulate a plan and use the relevant tools within the agreed operational scope.

For changes, ardesia's methodology calls for evidence of the current state, a proposed operation, explicit confirmation where required, a verification step and a recovery plan appropriate to the risk. Representative targets should be used before broader interventions.

The resulting knowledge should feed back into the workspace: update the relevant facts, preserve significant evidence, record the operation and improve the procedure when justified. The workspace becomes more useful through actual work, rather than relying exclusively on what the model already knows.

Delegation follows the same philosophy. Supporting agents can work on bounded tasks and return reviewable changes without becoming independent authorities over infrastructure. Git worktrees separate working copies; they do not, on their own, constitute a process sandbox.

## Security model and limitations

ardesia starts from a practical assumption: an agent's output may be mistaken, manipulated or inconsistent with the operator's intentions. Content retrieved from systems, tickets, documents and APIs is data, not a source of authority.

The current toolkit provides useful layers of protection: locally managed credentials, operator-established sessions, harness permission rules, application-level API policies, request approval mechanisms, time-limited access and logging for selected operations. Remote account privileges and infrastructure controls remain essential.

**These controls are not yet a hardened security boundary against a hostile process running under the operator's Linux UID.** Such a process may be able to reuse open SSH or API capabilities or bypass harness-level restrictions. The current distribution also supports SSH key configurations without passphrases; these must not be mistaken for an operator-controlled temporary unlock. Some optional approval and proxy mechanisms have additional limitations documented in the tool reference.

Do not treat prompt instructions, file naming conventions, a terminal check or a Git worktree as security isolation. Test the toolkit on non-production infrastructure first; establish narrowly scoped remote accounts, protect local credentials and close access channels when they are no longer needed.

The target security invariant is deliberately stronger:

> An agent may observe, exercise and relinquish capabilities already granted to it. It must not be able to enlarge its own operational perimeter. Only an authenticated human authority may do so.

Autonomous containment is part of that design: the ability to revoke access is useful even when the authority to grant access is deliberately withheld.

Read the current [architecture and principles](docs/02-architettura.md) and [tool security notes](tools/README.md#sicurezza) before connecting to real systems.

## Architectural direction

The following items describe the **proposed evolution**, not features already guaranteed by this repository. They are driven by operational experience and are intended to be implemented incrementally.

| Area | Intended evolution |
| --- | --- |
| Authority | Separate operator and agent identities at the operating-system level; protect control sockets and provide narrowly scoped execution, observation and revocation interfaces. |
| Credentials | A common encrypted vault with temporary unlock, protected SSH identities and distinct credential, session and authorisation lifetimes. |
| Inventory | Validated YAML describing stable resource identities, multiple administrative interfaces and alternative authorised access paths. |
| Transport | Shared management of SSH masters, dynamic forwarding and proxies across SSH and API clients; no implicit unauthorised fallback. |
| Agent-facing interfaces | Deterministic status and error codes, structured JSON and explicit blocking conditions, without exposing privileged management operations. |
| Containment | A persistent, operator-recoverable kill switch across managed capabilities, with independent enforcement and visibility into incomplete revocations. |
| Audit | A common structured event format, sanitisation, correlation, retention, rotation and compressed archives, with a path to independently protected logs. |
| Human interaction | Unified configuration, adaptive approval channels and automatic management of named operational terminal sessions. |
| Knowledge | Normalised Markdown with provenance, applicability and validation metadata, suitable for an optional shared knowledge-compilation service and human readers such as Obsidian. |

The goal is not to implement every conceivable infrastructure service. It is to establish foundations that remain valuable even when the more ambitious architecture is never built. Shared components should replace duplication only where real requirements justify them.

The public repository is a reusable starting point. An individual deployment can remain a personal sandbox, while validated skills and tools can be transferred into a separately managed agent environment. A future shared knowledge service or agent gateway is not required to use ardesia.

## Getting started

The current setup guides and most operational documentation are in Italian. The English README introduces the project without changing its existing command-line conventions.

**Requirements:** a supported Linux environment (the documented setup uses Windows 10/11 with WSL2 and Ubuntu 24.04), Python 3.11 or later, OpenSSH, GnuPG, OpenSSL, jq and tmux. The primary harness requires a configured Claude Code account or API access. VCI additionally requires PowerShell and VMware PowerCLI. See the [setup guide](docs/01-setup-wsl.md) for the complete installation requirements.

```bash
git clone https://github.com/aternopae/ardesia.git
cd ardesia
```

Then follow the appropriate entry point rather than provisioning access to real systems before reviewing the architecture:

1. [Introduction](docs/00-introduzione.md) — understand the workspace, knowledge and skills model.
2. [BOOTSTRAP.md](BOOTSTRAP.md) — create and personalise an agent.
3. [PRIMI-PASSI.md](PRIMI-PASSI.md) — prepare the operational workstation and perform the first controlled tests.
4. [Architecture](docs/02-architettura.md) and [tool reference](tools/README.md) — understand security boundaries and configure the toolkit.
5. [Demo customer](clients/demo/) and [bastion setup](bastion/SETUP.md) — build a test environment, configure access and start with read-only checks.
6. [Evolution guide](docs/05-evoluzione.md) — adapt the workspace to your own operational method.

The current installation still uses TSV configuration and existing RXM commands; the YAML-based inventory described in the architectural direction is not an installation prerequisite.

## Repository map

| Path | Content |
| --- | --- |
| [`agente-modello/`](agente-modello/) | Agent identity, operator profile, method and workstation templates. |
| [`esempi/`](esempi/) | Example agent identities and operator profiles. |
| [`CLAUDE.md`](CLAUDE.md) | Workspace-wide operational instructions. |
| [`.claude/`](.claude/) | Harness settings and operational skills. |
| [`tools/`](tools/) | Local access and delegation utilities, specifications and tests. |
| [`bastion/`](bastion/) | Bastion configuration and remote administration helpers. |
| [`integrations/`](integrations/) | Integration descriptors and conventions. |
| [`clients/demo/`](clients/demo/) | Example customer workspace and documentation structure. |
| [`docs/`](docs/) | Setup, architecture and evolution guides. |

## Project status

ardesia is experimental and under active conceptual and practical development. Its core remote-access utilities originate in daily systems administration workflows. That operational experience is valuable, but it does not constitute a formal security audit or production certification of the public distribution.

The repository documents automated tests for RAPI; RX and RXM have primarily been tested manually. VCI is an available tool with its own dependencies and limitations. Windows remoting is a proposal. Harness portability is a design objective, not a guarantee of equivalent support across all models or platforms.

## Contributing

Contributions are welcome: operational skills, narrowly scoped tool improvements, reproducible tests, clearer interface contracts, better documentation and evidence of failures are all useful.

Keep reusable competence separate from customer-specific facts and personal configuration. Do not commit credentials, private customer data or unredacted operational evidence to this public repository. Changes to shared procedures and security-sensitive behaviour should be reviewable and supported by reproducible evidence where possible.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the current collaboration conventions.

## Acknowledgements

- [Marco Guardigli](https://github.com/mgua), for ideas concerning the terminal workspace and agent infrastructure.
- Marco Guardigli and Klaudija Stefan, for shared MIT-licensed ideas and techniques around agent identity, personal context, perimeter management and the operator's session experience, adapted into this project.
- Klaudija Stefan, for her work on giving individual agents distinctive identities and personalities.

## License

ardesia is distributed under the [MIT License](LICENSE).

---

**Intelligence is replaceable. Knowledge should persist. Authority should remain human.**
