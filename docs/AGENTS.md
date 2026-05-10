# Team di Agenti per VoiceBrief

Questo documento descrive il team di agenti, i loro ruoli, i protocolli di interazione e template rapidi per il lavoro collaborativo nella repository.

## Scopo
Coordinare un gruppo di agenti specializzati per produrre software di alta qualità: documentazione, design, sviluppo e test automatizzati.

## Ruoli e responsabilità

- Coordinatore centrale: assegna task, mantiene lo stato delle issue, risolve conflitti e approva handoff.
- Product / Docs Lead: mantiene PRD e documentazione di alto livello; supervisiona release notes.
- Technical Writer: produce e aggiorna guide, CHANGELOG e README.
- Docs Reviewer: verifica chiarezza e completezza della documentazione prima del merge.
- Design Lead: definisce linee guida UX/UI e approva mockup.
- UX Designer: realizza wireframe, flussi utente e checklist di accessibilità.
- System Architect: definisce l'architettura, diagrammi e limiti non funzionali.
- Dev Lead: definisce standard di codice, architecture decisions e coordina gli sviluppatori.
- Feature Developer: implementa feature, scrive test e prepara PR conformi agli standard.
- Code Reviewer: esegue revisioni di codice (funzionalità, sicurezza, stile).
- Test Lead: definisce strategia di test (unit/integration/e2e) e supervisione QA.
- QA Automation: implementa test automatici e mantiene pipeline CI.
- CI/Runner Agent: esegue lint, build e test in CI; segnala risultati.
- Release Manager: prepara release notes, tag e procedure di rilascio.

## Protocollo di interazione (principi)

- Single source of truth: Issue e PR sono la blackboard condivisa.
- Labels standard: `design-needed`, `ready-for-dev`, `in-progress`, `ready-for-review`, `ready-for-test`, `blocked`, `release`.
- Branch naming: `feature/<issue>-short-desc`, `fix/<issue>-short-desc`.
- Handoff strutturato (metadati nella issue): ogni handoff include almeno issue id, owner, artefatti prodotti.
- Checkpoint obbligatori: design approval → spec tecnica → implementazione+tests → docs aggiornate → QA green → merge.

## Checklists (esempio breve)

- Per ogni Issue:
  - [ ] Spec di alto livello presente
  - [ ] Design (se necessario) approvato
  - [ ] Owner assegnato

- Per ogni PR:
  - [ ] Tests scritti e passanti
  - [ ] CI verde
  - [ ] Docs aggiornate
  - [ ] Reviewer approvato
  - [ ] QA smoke pass

## Prompt template rapidi (esempi)

- Coordinatore: "Assegna priorità a queste issue [lista] secondo impatto e rischi; proponi sequenza di lavoro e owner." 
- Technical Writer: "Genera una sezione 'Getting Started' per la repo con comandi essenziali e dipendenze." 
- UX Designer: "Crea wireframe per il flow 'inserimento voce' e una checklist di accessibilità." 
- Feature Dev: "Implementa la funzione X seguendo questa spec [link]; fornisci test unitari e steps to verify." 

## Note su Multi-Agent patterns

- Usare il repo e l'issue tracker come blackboard condivisa.
- Coordinator leggero per evitare conflitti; workers idempotenti.
- Automatizzare i passaggi ripetitivi con GitHub Actions e template issue/PR.

---
Per modifiche o proposte, apri una issue con label `process-improvement`.
