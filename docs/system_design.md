# Software System Design: VoiceBrief

## 1. Documento e Contesto

- Titolo: VoiceBrief Software System Design Specification
- Owner: [Assunzione] Engineering Lead, con Product Lead accountable per scope e priorita'
- Data: 2026-05-10
- Versione: 0.1
- Fonte PRD: `docs/voicebrief_prd.md`
- Stato: Draft architetturale

VoiceBrief e' una app desktop macOS local-first che trasforma parlato in testo utile e in brief verificabili per AI chat e coding agent. La scelta architetturale centrale e' non trattare ASR, inserimento testo e prompt generation come feature isolate: il prodotto deve coordinare cattura audio, focus macOS, trasformazione intent-safe, preview, privacy policy e regression gate in un unico flusso controllabile.

La promessa tecnica P0 e' "works in most editable fields" con fallback espliciti, non inserimento universale. La promessa di prodotto P0 e' "voice-to-agent handoff" per developer e technical builder su macOS Apple Silicon, non un dictation tool generico.

## 2. Input PRD e Scope Tecnico

### Sintesi del problema prodotto

Gli utenti che lavorano con Codex, Cursor, Claude Code e AI chat hanno spesso il task chiaro in testa ma non nel prompt. VoiceBrief deve catturare voce naturale, trascriverla localmente, estrarre un `TaskIntent` versionato e produrre un brief con obiettivo, contesto, vincoli, non-obiettivi, criteri di successo e test suggeriti.

### Scope funzionale P0

- App macOS menu bar, Apple Silicon first, firmata e notarizzata fuori dal Mac App Store.
- Shortcut globale start/stop, senza Input Monitoring nel P0 se lo spike conferma che Event HotKey basta.
- ASR locale Whisper-compatible con Model Manager e profili Auto, Fast, Balanced, Accurate.
- Modalita' Dictate, Polish, Brief.
- Insertion Engine multi-strategia: AX direct insert, paste fallback, copy-only fallback.
- Secure-field preflight prima della registrazione e re-check prima dell'inserimento.
- `TaskIntent` interno versionato, router, clarification policy max 1 domanda, critic e renderer Codex + Generic Coding Agent.
- Preview obbligatoria per Brief.
- Privacy local-first: history off, telemetry opt-in no-content, Private Mode Must.
- Evaluation Harness come release blocker, non come tool post-lancio.

### Out of scope da rispettare

- Nessun modello ASR proprietario addestrato da zero in P0/P1.
- Nessun fine-tuning ASR fino al gate esplicito su dataset, error taxonomy e beneficio atteso.
- Nessuna cloud transcription proprietaria in P0.
- BYOK non pubblico in P0; P1 solo come Cloud Mode opt-in.
- Nessuna browser extension P0.
- Nessun screen capture/OCR del contenuto visibile P0.
- Nessun invio automatico del prompt con Enter nel target.
- Nessuna promessa enterprise/compliance nel lancio iniziale.

### Vincoli tecnologici e compliance

- macOS non offre una API pubblica affidabile per inserire testo ovunque.
- Accessibility, Microphone, Clipboard, Network e potenzialmente Input Monitoring sono superfici TCC sensibili.
- I modelli locali hanno vincoli di RAM, batteria, licenza e redistribuzione.
- Audio, transcript, clipboard, selected text, window title, URL e path sono contenuti sensibili e non devono entrare in telemetry P0.
- Cloud Mode P1 richiede provider cards, Keychain, kill switch, privacy policy aggiornata e no-network tests.

## 3. Architecture Drivers

### 3.1 Driver Funzionali

| ID requisito | Driver tecnico | Impatto architetturale |
| --- | --- | --- |
| FR-001 | Shortcut globale e recording start P95 <=250 ms | Hotkey manager residente nel menu bar process, audio session preriscaldabile, UI state machine non bloccante. |
| FR-002 | Permessi Microfono e Accessibility spiegabili e degradabili | Permission Orchestrator centralizzato, stati espliciti, copy-only mode senza AX. |
| FR-003 | ASR locale con profili multipli | ASR Runtime astratto da Model Manager; profili hardware-aware e benchmarkabili. |
| FR-004 | Auto model selection | Hardware Profiler + policy di downgrade se latency ricorrente supera soglia. |
| FR-005 | Separazione raw, polished, brief | Session Store volatile con lineage tra audio buffer, transcript, `TaskIntent` e output finale. |
| FR-006 | Inserimento multi-strategia | Insertion Engine con strategy chain, capability detection, metrics per strategia e fallback copy-only. |
| FR-007 | Blocco secure/password fields | FocusSnapshot + Secure Target Classifier + conservative deny policy prima e dopo recording. |
| FR-008 | Preservazione clipboard | Clipboard Guard con snapshot, changeCount, restore condizionato e no telemetry sul contenuto. |
| FR-009 | Preview/auto-paste/copy-only per mode | Output Policy Engine che decide auto-insert vs preview in base a modalita', drift e sicurezza. |
| FR-010 | `TaskIntent` versionato | Intent Compiler con schema registry, provenance obbligatoria e adapter compatibility. |
| FR-011 | Router target/task/model family | Target Detector + Router con confidence, fallback Generic e user override. |
| FR-012 | Template Codex e Generic Coding Agent | Adapter Registry con renderer puri e snapshot tests su sezioni obbligatorie. |
| FR-013 | Massimo 1 clarification | Clarification Policy deterministica, con categorie blocking/high-value/assumable. |
| FR-014 | Critic per qualita' e sicurezza prompt | Critic pipeline prima della preview, con warning bloccanti/non bloccanti e rubric eval. |
| FR-015 | Private Mode e blacklist P0 | Privacy Policy Engine che disabilita cloud, telemetry, history, dictionary learning e context capture. |
| FR-016 | BYOK come Cloud Mode P1 | Provider Adapter Layer disegnato ma spento P0; Keychain e provider cards richiesti prima di beta pubblica. |
| FR-017 | Dizionario personale locale P1 | Local Dictionary Store separato da history, disabilitato in Private Mode. |
| FR-018 | History locale off di default | Persistent Store opzionale, cifrato, user-controlled, con delete/export. |
| FR-019 | Telemetry opt-in no-content | Telemetry Schema Registry con allowlist e validator privacy. |
| FR-020 | Deep Prompt Mode P2 | Estensione futura dietro feature flag e budget latency/cost, non dipendenza P0. |

### 3.2 Driver Non Funzionali

| ID NFR | Attributo di qualita' | Target misurabile |
| --- | --- | --- |
| NFR-001 | Recording responsiveness | Start P95 <=250 ms su Mac Apple Silicon supportato. |
| NFR-002 | ASR latency | Clip 15s Balanced P50 <=3s, P95 <=8s dopo soglie finali da spike. |
| NFR-003 | Insertion latency | Paste fallback P95 <=700 ms dopo output pronto. |
| NFR-004 | Brief latency | Prompt Brief esclusa ASR P95 <=8s local deterministic; end-to-end target prodotto <=15s. |
| NFR-005 | Insertion recovery | Total recovery >=95%; direct+paste >=85% sulla matrice P0. |
| NFR-006 | Beta reliability | Crash-free >=99.5%, hang-free >=99.0%. |
| NFR-007 | Clipboard safety | 0 data-loss repro; failure rate osservato <0.1%. |
| NFR-008 | Local-first security | Nessun audio/transcript inviato senza opt-in Cloud Mode; no-network green. |
| NFR-009 | Privacy telemetry | Opt-in, no-content, niente title/URL/path/clipboard/transcript/audio. |
| NFR-010 | Packaging | Developer ID, Hardened Runtime, notarizzazione, updater firmato. |

### 3.3 Decisioni P0/P1/P2

| Priorita' | Decisione | Razionale | Gate |
| --- | --- | --- | --- |
| P0 | Architettura macOS native local-first, non Electron-first. | TCC, AX, NSPasteboard, audio, notarizzazione e performance ASR richiedono controllo nativo. | Spike hotkey/audio/AX + signed internal build. |
| P0 | Modular monolith locale con boundary di processo per ASR se lo spike conferma benefici su crash/memoria. | Riduce complessita' server e mantiene privacy; l'ASR e' il componente piu' pesante e isolabile. | Crash/hang tests e memory pressure benchmark. |
| P0 | ASR Whisper-compatible, stack finale scelto tra WhisperKit e whisper.cpp prima di Alpha. | Evita lock-in prematuro ma impedisce di mantenere due runtime in parallelo nel prodotto P0. | Report spike con WER/latency/RAM/battery/licenza. |
| P0 | Insertion best effort con copy-only come fallback valido. | L'inserimento universale non e' garantibile su macOS. | Matrice P0 >=95% recovery e 100% secure-field block. |
| P0 | `TaskIntent` e' la fonte di verita' per brief e adapter. | Blocca aggiunte non supportate e rende eval/preview verificabili. | Unsupported additions critical = 0. |
| P0 | Brief sempre preview/confirm. | Output trasformato puo' alterare intento o contenere assunzioni. | UX test + prompt eval. |
| P0 | Private Mode Must e history off di default. | La fiducia e' un vincolo architetturale per local-first. | Private-mode failure blocca beta. |
| P1 | BYOK Cloud Mode opt-in con provider cards. | Aggiunge qualita' prompt senza rompere P0 local-only. | Cloud Mode Gate completo. |
| P1 | App-specific insertion tuning. | Gmail, Google Docs, Slack e terminal-like fields richiedono euristiche mirate. | Miglioramento misurato per app target. |
| P1 | Custom dictionary locale. | Migliora entity/jargon recall senza fine-tuning. | +20% recall relativo sul golden set dei termini. |
| P2 | Deep Prompt Mode MAS bounded. | Utile solo se supera P0/P1 su qualita' senza latenza/costo eccessivi. | Feature flag, max pass/cost/latency e rubric user-visible. |
| P2 | Browser extension o piattaforme non-macOS. | Da considerare solo se matrix dimostra limiti non risolvibili nativamente. | Demand + technical feasibility + privacy review. |

## 4. Architettura Proposta

### Stile architetturale selezionato

VoiceBrief deve partire come modular monolith locale per macOS con confini interni forti e adapter espliciti. Il sistema non richiede un backend P0. Le uniche operazioni di rete P0 sono model download e updater, entrambe gestite da allowlist e disabilitabili nei test local-only.

Il componente ASR puo' essere in-process o in un local worker process. La decisione finale dipende dallo spike; la specifica architetturale richiede comunque un `ASR Runtime Boundary` stabile, in modo che WhisperKit e whisper.cpp siano valutabili senza contaminare UI, insertion o prompt compiler.

### Motivazione

- macOS Accessibility e Clipboard sono sensibili al focus corrente e devono essere orchestrati nel processo app con stato utente visibile.
- ASR locale consuma memoria e puo' avere comportamenti di latenza/crash diversi per modello; un boundary dedicato permette unload, watchdog e metriche.
- `TaskIntent` consente test deterministici e limita il rischio di over-transformation.
- Un backend remoto P0 aumenterebbe privacy risk, costi e complessita' senza servire la promessa local-first.

### Tradeoff principali

| Tradeoff | Scelta | Costo accettato |
| --- | --- | --- |
| Local-first vs cloud quality | Local-first P0, Cloud Mode P1 | Qualita' prompt P0 piu' vincolata; richiede compiler e critic robusti. |
| Native macOS vs cross-platform | Native macOS P0 | Riutilizzo limitato per Windows/Linux; migliore integrazione TCC/AX. |
| One runtime vs runtime abstraction | Scegliere un runtime finale P0 ma mantenere adapter boundary | Piccolo overhead di design; evita doppia manutenzione runtime. |
| Direct insert vs fallback esplicito | Strategy chain + copy-only | UX meno "magica"; affidabilita' e privacy piu' difendibili. |
| Deterministic compiler vs MAS | Deterministic P0 | Output meno creativo; piu' testabile, veloce e controllabile. |

### Alternative scartate

- Cloud-only ASR: scartata P0 per privacy, costi e competizione frontale con tool maturi.
- Electron-first: scartata P0 per complessita' TCC/AX, performance ASR locale e packaging.
- Browser extension P0: scartata per scope e privacy; P2 solo se matrix mostra bisogno chiaro.
- MAS completo P0: scartato per latenza, costo, opacita' e difficolta' di gate.
- Fine-tuning ASR immediato: scartato fino a dataset consentito e tassonomia errori stabile.

### Diagramma container locale

```mermaid
flowchart LR
  U["Utente macOS"] --> MB["Menu Bar App + Preview UI"]
  MB --> PO["Permission Orchestrator"]
  MB --> AC["Audio Capture"]
  MB --> FC["Focus + Secure Classifier"]
  AC --> AR["ASR Runtime Boundary"]
  AR --> MM["Model Manager + Model BOM"]
  AR --> SS["Session Store volatile"]
  FC --> SS
  SS --> IC["TaskIntent Compiler"]
  IC --> CR["Critic + Policy Engine"]
  CR --> PR["Preview + Assumptions UI"]
  PR --> IE["Insertion Engine"]
  IE --> AX["macOS Accessibility"]
  IE --> PB["NSPasteboard Guard"]
  CR --> PS["Privacy Policy Engine"]
  PS --> LS["Optional Local Stores"]
  PS -. "P1 opt-in only" .-> CP["Cloud Provider Adapter"]
  EH["Evaluation Harness"] --> AR
  EH --> IE
  EH --> IC
  EH --> PS
```

## 5. Decomposizione Componenti

| Componente | Responsabilita' | Input/Output | Owner | Dipendenze |
| --- | --- | --- | --- | --- |
| Menu Bar App + Preview UI | Stato recording, mode switch, preview, assumptions, warnings, settings | Input utente; output UI e comandi orchestrati | Platform/UX | SwiftUI/AppKit, hotkey manager |
| Permission Orchestrator | Stato TCC, onboarding, degrade mode, deep link impostazioni | Permessi richiesti; stato capability | Platform/Privacy | Microphone, Accessibility, Network policy |
| Hotkey Manager | Shortcut globale start/stop e mode-specific | Key events consentiti; recording commands | Platform | Event HotKey o equivalente senza Input Monitoring P0 |
| Audio Capture | Acquisizione microfono, buffering sessione, indicatori recording | Audio PCM volatile; session segment | Platform/ASR | AVAudioEngine o API nativa equivalente |
| Hardware Profiler | RAM, chip, thermal/battery class, performance history | Device profile; model recommendation | ASR/Platform | macOS system info, local metrics |
| Model Manager | Download, checksum, licenza, storage, versioni, unload | Model profile; model path; Model BOM | ASR/Legal | Network allowlist P0, local filesystem |
| ASR Runtime Boundary | Trascrizione locale, metriche latency/memory, cancellation | Audio segment; raw transcript + confidence/timestamps se disponibili | ASR/ML | WhisperKit o whisper.cpp scelto dallo spike |
| Session Store Volatile | Lineage temporaneo per raw/polished/brief senza history persistente | Session artifacts; cleared on session close | Platform/Privacy | Memory/app state |
| FocusSnapshot Service | Cattura focus senza rubarlo, capability estimate e revalidation | AX focused element snapshot | Platform | Accessibility |
| Secure Target Classifier | Rileva secure/sensitive target e denylist | FocusSnapshot; safety decision | Privacy/Platform | AX roles/subroles, app blacklist |
| Insertion Engine | Strategy chain direct/paste/copy-only, stale focus handling | Output text + target snapshot; insertion result | Platform | Accessibility, NSPasteboard, CGEvent |
| Clipboard Guard | Snapshot/restore condizionato e data-loss prevention | Clipboard changeCount; restore result | Platform/Privacy | NSPasteboard |
| Output Policy Engine | Auto-insert vs preview vs copy-only in base a mode e risk | Mode, drift, safety flags | Product/Privacy | Critic, Secure Classifier |
| TaskIntent Compiler | Normalizzazione transcript, extraction, routing, assumptions, schema versioning | Transcript; `TaskIntent` | AI Architect | Adapter Registry, schema registry |
| Clarification Policy | Max 1 domanda, classificazione missing info | TaskIntent draft; question/assumption | AI/Product | UI preview |
| Adapter Registry | Renderer Codex e Generic Coding Agent P0 | TaskIntent; prompt finale | AI Architect | Prompt templates versionati |
| Critic | Warning su ambiguity, unsupported additions, privacy leakage, injection, missing success criteria | TaskIntent + prompt; warning/block | AI/QA/Privacy | Rubric e golden fixtures |
| Privacy Policy Engine | Enforce local-only, private mode, telemetry allowlist, cloud gating | Context + mode; allow/deny decisions | Privacy | Settings store, telemetry validator |
| Optional Local Stores | History, dictionary, eval consent artifacts se opt-in | User-controlled records | Platform/Privacy | Local encryption, Keychain for keys |
| Telemetry Client | Eventi opt-in no-content | Event name + coarse metadata | Product/Privacy | Schema allowlist, network policy |
| Cloud Provider Adapter P1 | BYOK provider calls dopo provider card e consenso | Prompt/text only, no audio by default | AI/Privacy | Keychain, provider cards, kill switch |
| Evaluation Harness | Benchmark ASR, insertion, prompt, privacy, regression, packaging | Fixtures + reports + gates | QA | Golden datasets, macOS app matrix |

## 6. Data Architecture

### Entita' principali

| Entita' | Chiavi principali | Vincoli | Note evolutive |
| --- | --- | --- | --- |
| RecordingSession | session_id, started_at, mode | Audio non persistito P0; session_id non deve contenere contenuto | Puo' collegare metriche locali no-content. |
| AudioBuffer | session_id, segment_id | RAM/temp encrypted solo se necessario; clear a fine sessione | No telemetry, no support bundle automatico. |
| RawTranscript | session_id, transcript_id | Visibile nella sessione; non persistito se history off | Puo' avere timestamps/confidence se runtime li espone. |
| PolishedTranscript | transcript_id, transform_version | Deve mantenere lineage verso raw | Drift alto forza preview. |
| TaskIntent | schema_version, intent_id | Provenance obbligatoria per campi critici | Contratto stabile per adapter/eval. |
| PromptOutput | prompt_id, adapter_id, template_version | Non persistito se history off | Deve esporre assumptions e context used. |
| FocusSnapshot | snapshot_id, bundle_id, pid, role, timestamp | Non persistente; dati target minimizzati | Window title e URL non entrano in telemetry. |
| InsertionAttempt | attempt_id, strategy, outcome | No contenuto; metriche per matrix | Utile per eval e debugging redatto. |
| ModelArtifact | model_id, version, hash, license, storage_path | Hash e licenza obbligatori prima di packaging | Parte del Model BOM. |
| UserSettings | setting_key, value | Private Mode override hard; history off default | Export/delete per dati utente. |
| LocalHistoryEntry | entry_id, created_at | Solo opt-in; cifratura locale | Delete all/export in P1 se history pubblica. |
| DictionaryEntry | term_id, term, hints | Disabilitato in Private Mode | Valutare separazione da history. |
| TelemetryEvent | event_name, timestamp, coarse metadata | Allowlist no-content | Retention 30-90 giorni TBD. |
| ProviderCredential P1 | provider_id, key_ref | Solo Keychain, mai plaintext | Rotate/delete obbligatori. |
| EvalFixture | fixture_id, consent_scope, dataset_version | Niente customer content senza consenso esplicito | Separato da history/prodotto. |

### Relazioni e consistenza

- `RecordingSession` aggrega audio volatile, transcript, intent e output prodotti durante una sessione.
- `TaskIntent` referenzia `source_spans` verso raw transcript ma non deve richiedere audio persistente.
- `PromptOutput` deve derivare esclusivamente da `TaskIntent`, template versionato, adapter target e risposte di clarification.
- `InsertionAttempt` referenzia `FocusSnapshot` e output, ma registra solo outcome no-content.
- `ModelArtifact` e' indipendente da sessioni utente; aggiornamenti modello richiedono regression gate.
- Stores persistenti P0 devono essere ridotti a settings, model metadata, model files e, se opt-in, telemetry tecnica.

### Retention e lifecycle

| Dato | Default | Retention | Delete/export |
| --- | --- | --- | --- |
| Audio buffer | Non persistito | Fine sessione | Automatico |
| Raw transcript sessione | Memoria locale | Fino a chiusura sessione/history off | Clear session |
| TaskIntent/prompt | Non persistito | Sessione corrente/history off | Clear session |
| History | Off | User-controlled se opt-in | Delete all/export |
| Dictionary | Locale, no learning in Private Mode | User-controlled | Delete/export |
| Telemetry | Off | 30-90 giorni TBD | Opt-out/delete request se associabile |
| Provider keys P1 | Off | Finche' utente mantiene provider | Delete/rotate in Keychain |
| Eval dataset | Separato e consentito | Secondo consenso specifico | Revoca dove possibile |

## 7. API e Integrazioni

VoiceBrief P0 non espone API pubbliche remote. Le interfacce sono contratti interni locali e integrazioni macOS. Ogni contratto deve essere versionato o testabile per evitare regressioni silenziose.

| Interfaccia | Metodo/Evento | Contratto | Versioning | Error model |
| --- | --- | --- | --- | --- |
| Audio Capture -> ASR Runtime | Transcribe session segment | Audio buffer + profile + locale hints | Runtime adapter version | timeout, cancel, out-of-memory, model missing |
| ASR Runtime -> Session Store | Raw transcript result | transcript text, confidence/timestamps se disponibili, metrics | Result schema version | partial unavailable, low confidence, runtime failure |
| FocusSnapshot Service -> Insertion Engine | Snapshot/revalidate | bundle id, pid, AX element ref, role/subrole, timestamp, capability estimate | FocusSnapshot v1 | stale target, denied AX, sensitive target |
| Insertion Engine -> macOS AX | Direct insert attempt | output text + selected range/capability | Strategy version | unsupported attribute, focus changed, secure block |
| Insertion Engine -> NSPasteboard | Paste fallback | temporary clipboard write, expected changeCount, restore guard | Clipboard Guard v1 | clipboard changed, restore refused, paste timeout |
| TaskIntent Compiler -> Adapter Registry | Render prompt | `voicebrief.task_intent.v1` + adapter id | Schema + template version | unsupported target, missing required field |
| Critic -> Preview UI | Warnings/blockers | warning code, severity, field, explanation | Critic rubric version | hard block, soft warning |
| Privacy Policy Engine -> All components | Allow/deny decision | mode, data class, target, operation | Policy version | denied by private mode, denied by cloud gate |
| Telemetry Client -> endpoint P0 optional | No-content event | allowlisted event + coarse metadata | Telemetry schema version | offline queue disabled in Private Mode |
| Cloud Provider Adapter P1 | Provider request | text/prompt only after consent, provider card and key | Provider card version | provider error, rate limit, policy deny, kill switch |

### Idempotenza, retry e timeout

- ASR transcribe requests must be cancellable; retries must not duplicate user-visible output.
- Insertion attempts are not blindly retried after focus changes. A stale target forces preview/copy-only.
- Clipboard paste fallback has one primary attempt; retry requires revalidation and unchanged target.
- Model download supports resume only if checksum validation remains authoritative.
- Cloud Mode P1 uses explicit provider timeout/backoff and never falls back to cloud automatically from local failure.

## 8. Flussi Critici

### Flow A: Dictation locale con inserimento

Pre-condizioni: Microphone granted; target non classificato secure; Accessibility granted per direct/paste, altrimenti copy-only.

Post-condizioni: testo inserito, copiato o lasciato in preview/copy-only; clipboard utente preservata; nessun audio persistito.

Failure mode principali: focus stale, secure field, AX denied, paste unsupported, clipboard changed, ASR timeout.

```mermaid
sequenceDiagram
  participant U as Utente
  participant UI as Menu Bar App
  participant F as FocusSnapshot
  participant A as Audio Capture
  participant R as ASR Runtime
  participant I as Insertion Engine
  participant C as Clipboard Guard

  U->>UI: Shortcut Dictate
  UI->>F: Capture + secure preflight
  F-->>UI: Snapshot valid
  UI->>A: Start recording
  U->>UI: Stop shortcut
  A->>R: Transcribe locally
  R-->>UI: Raw transcript
  UI->>F: Revalidate target
  F-->>I: Valid snapshot or fallback reason
  I->>I: Try AX direct insert
  alt AX unsupported
    I->>C: Paste fallback with guarded clipboard
    C-->>I: Paste result + restore status
  end
  I-->>UI: insertion/copy-only outcome
  UI-->>U: Result state
```

### Flow B: Coding Agent Brief

Pre-condizioni: ASR local profile ready; Brief mode selected; preview enabled.

Post-condizioni: prompt finale visibile con assumptions, context used e warnings; utente decide insert/copy/cancel.

Failure mode principali: missing blocking information, unsupported additions, prompt injection phrase, privacy leakage, target confidence low.

```mermaid
sequenceDiagram
  participant U as Utente
  participant ASR as ASR Runtime
  participant IC as TaskIntent Compiler
  participant Q as Clarification Policy
  participant AD as Adapter Registry
  participant CR as Critic
  participant PR as Preview UI
  participant IE as Insertion Engine

  U->>ASR: Speak task
  ASR-->>IC: Raw transcript
  IC->>IC: Build TaskIntent v1 with provenance
  IC->>Q: Check missing info
  alt one blocking question
    Q-->>PR: Ask max 1 clarification
    U-->>Q: Answer or skip
    Q-->>IC: Confirmed field or assumption
  end
  IC->>AD: Render Codex or Generic prompt
  AD-->>CR: Prompt candidate
  CR->>CR: Check ambiguity, leakage, injection, unsupported additions
  CR-->>PR: Prompt + warnings + assumptions
  U->>PR: Approve insert/copy
  PR->>IE: Insert or copy-only
```

### Flow C: Private Mode

Pre-condizioni: Private Mode enabled manually or by target policy.

Post-condizioni: no cloud, no telemetry, no history, no dictionary learning, no context capture; secure/sensitive targets block or copy-only.

Failure mode principali: component attempts prohibited operation; policy must hard-deny and emit local-only warning.

## 9. Sicurezza e Compliance

| Area | Decisione | Controlli |
| --- | --- | --- |
| AuthN/AuthZ | Nessun account P0 richiesto. Local settings controllano feature e privacy. | No backend identity P0; purchase/licensing futuro separato dal contenuto. |
| Permission governance | Permission Orchestrator e Privacy Policy Engine sono autoritativi. | Microphone/AX onboarding esplicito, no prompt loops, copy-only fallback. |
| Secret management | P0 non richiede segreti utente; P1 provider keys solo Keychain. | Delete/rotate, no plaintext, no logs, no support bundle. |
| Encryption at rest | History/dictionary se opt-in devono essere cifrati localmente. | Chiavi in Keychain o meccanismo macOS equivalente; delete all verificato. |
| Encryption in transit | P0 rete solo download/update/telemetry opt-in. | HTTPS, checksum modelli, endpoint allowlist, no transcript/audio. |
| Clipboard safety | Paste fallback usa snapshot/restore conservativo. | changeCount guard; no overwrite se clipboard utente cambia; tests data-loss. |
| Prompt safety | Transcript, selected text, clipboard e app title sono input non fidati. | Provenance, critic, injection warnings, no permission escalation. |
| Audit/debugging | Diagnostica redatta e user-initiated. | Support bundle manuale, redaction, niente contenuto per default. |
| Compliance | No regulated-sector claims nel lancio. | Terms/Privacy/OSS notices, Model BOM, provider disclosures P1. |

### Privacy model

La privacy non e' uno strato UI: e' un policy enforcement model attraversato da ogni operazione.

| Zona dati | Esempi | Policy P0 |
| --- | --- | --- |
| Volatile local session | Audio buffer, raw transcript, TaskIntent, prompt preview | RAM/app state; clear session; no network; no telemetry. |
| Local user-controlled | Settings, model metadata, optional history, optional dictionary | User delete/export; private mode disables history/dictionary learning. |
| Local technical metadata | Latency, strategy outcome, model profile, crash/hang counters | Opt-in telemetry solo no-content; local logs redatti. |
| External P0 | Model download, updater | Allowlist, checksum, Model BOM, no user content. |
| External P1 | BYOK provider text/prompt | Explicit Cloud Mode, provider card, Keychain, per-provider consent, kill switch. |

### Private Mode hard rules

- Disabilita Cloud Mode anche se configurato.
- Disabilita telemetry e queue offline.
- Disabilita history persistente.
- Disabilita dictionary learning.
- Disabilita context capture opzionale.
- Applica denylist sensibile e default copy-only/no record su incertezza.
- Non consente fallback cloud per qualita' ASR o prompt.

### Cloud Mode Gate P1

Cloud Mode non puo' diventare pubblico finche' non esistono:

- Provider card per ogni provider.
- Storage chiavi in Keychain con rotate/delete.
- Data flow diagram aggiornato.
- Copy UX chiara: audio locale, testo inviato solo se provider abilitato.
- Kill switch.
- Privacy Policy, Terms e provider disclosures aggiornati.
- Test local-only che provano zero outbound call in assenza di opt-in.

## 10. Scalabilita', Affidabilita', Performance

| Aspetto | Target | Strategia |
| --- | --- | --- |
| Recording start | P95 <=250 ms | Hotkey path leggero, audio engine ready state, UI non bloccante. |
| ASR Balanced clip 15s | P50 <=3s, P95 <=8s | Model profiles, hardware-aware Auto, quantizzazione se approvata, worker watchdog. |
| Brief generation excluding ASR | P95 <=8s | Deterministic compiler P0, bounded critic, no MAS P0. |
| End-to-end prompt brief | <=15s target prodotto | Streaming/progress UI, profiling per stage, degrade to lower model. |
| Insertion paste fallback | P95 <=700 ms | Revalidation rapida, single guarded paste, no retry loop. |
| Insertion recovery | >=95% total, >=85% direct+paste | Strategy chain + app matrix + copy-only as successful recovery. |
| Reliability beta | Crash-free >=99.5%, hang-free >=99.0% | ASR boundary, watchdog, crash diagnostics redatti, rollback. |
| Clipboard safety | 0 data-loss repro | changeCount tests, restore refusal on conflict. |
| RTO/RPO | Local app: no server P0; user data recoverable from local export where enabled | Updater rollback, local settings backup/export P1. |

### Capacity planning iniziale

- Target hardware P0: Apple Silicon, M1 8GB minimo da validare; M2/M3 16GB per Accurate.
- Model storage: download on-demand, UI mostra dimensione e licenza prima del download.
- Memory: un solo modello ASR attivo per volta P0, unload idle configurabile.
- Battery/thermal: Auto downgrade suggestion se latency o thermal/battery symptoms ricorrono.

### Degrado controllato

- ASR slow: proporre profilo piu' leggero dopo 3 sessioni sopra soglia.
- AX denied: copy-only mode.
- Focus stale: preview/copy-only invece di inserire nel target sbagliato.
- Clipboard changed: non restore, non paste retry cieco, mostra copy-only.
- Secure uncertainty: no record o copy-only secondo policy.
- Cloud unavailable P1: nessun fallback implicito; resta local deterministic.

## 11. Deployment e Operativita'

### Topologia ambienti

| Ambiente | Scopo | Vincoli |
| --- | --- | --- |
| Dev local | Sviluppo e test su macOS | Feature flags, modelli piccoli, fixture locali. |
| Internal alpha | Build firmata/notarizzata interna | Model BOM preliminare, no-network tests, crash diagnostics redatti. |
| Private beta | 60 utenti wedge | Hard gates privacy/security, updater rollback, eval suite green. |
| Public beta | Pricing/onboarding/support | Terms/Privacy/OSS notices, signed updater, known issues. |
| GA | macOS paid launch | Payment/refund/support readiness, security/privacy review. |

### Strategia rilascio

- Developer ID + Hardened Runtime + notarizzazione prima di beta esterna.
- Updater firmato con rollback drill prima di public beta.
- Feature flag per Brief, adapters, Cloud Mode P1, dictionary e Deep Prompt Mode P2.
- Model registry versionato; rollout modello separato dal rollout app se possibile.
- Remote disable ammesso solo per funzionalita' cloud/LLM o provider P1, non per bloccare core locale.

### Configurazione

- Settings locali per mode, hotkey, model profile, privacy, blacklist.
- Endpoint download/update allowlisted.
- Cloud Provider configs P1 esplicite e non presenti in UX P0 pubblica.
- Nessun segreto embedded oltre ai meccanismi necessari per update/download pubblici.

## 12. Osservabilita'

| Segnale | Cosa monitorare | Alert threshold |
| --- | --- | --- |
| Local logs redatti | Permission state, component failures, strategy outcome senza contenuto | Error spike su recording/insertion/model load. |
| Metrics locali | ASR latency, memory, battery/thermal proxy, insertion strategy success | P95 regressione >20% o memory pressure frequente. |
| Crash/hang reports | Stack tecnico redatto, app version, model profile | Crash-free <99.5% o hang-free <99.0% beta. |
| Telemetry opt-in | Funnel no-content, mode usage, adapter selected, secure blocked | Permission completion <80%, direct+paste <85%. |
| Eval reports | WER/CER, prompt quality, privacy, matrix insertion | Gate failure blocca release. |
| Business KPI | Useful briefs/user/week, accepted prompts, clarification reduction | Beta target non raggiunti aprono scope review. |

### Dashboard minime

- Beta funnel: install -> permissions -> model ready -> first dictation -> first insert -> first Brief.
- Reliability: crash-free, hang-free, ASR timeout, model load failure.
- Insertion: strategy distribution, direct+paste success, copy-only recovery, secure blocks.
- Prompt quality: adapter usage, clarification rate, preview accepted/edited/cancelled, unsupported additions eval.
- Privacy: private mode enabled, telemetry opt-in rate, no-network test status.

### Runbook di primo intervento

- Model download failure: verificare endpoint, checksum, storage permission, rollback registry.
- AX insertion regression: disabilitare app-specific direct strategy via config/feature flag e forzare paste/copy-only.
- Clipboard data-loss report: bloccare paste fallback nella build successiva, raccogliere redacted diagnostics, riprodurre su matrix.
- ASR latency regression: rollback model/runtime version, forzare Auto downgrade suggestion.
- Privacy failure: blocco release immediato, revoca feature flag coinvolta, incident review.

## 13. Strategia di Test

| Livello | Copertura obiettivo | Tool/approccio |
| --- | --- | --- |
| Unit | Policy, routing, compiler, critic, adapter rendering, clipboard guard state machine | Test deterministici con fixtures no-content. |
| Integration | Audio -> ASR -> transcript; FocusSnapshot -> insertion; TaskIntent -> prompt -> preview | App harness locale su macOS. |
| Contract | `TaskIntent` schema, adapter sections, telemetry allowlist, provider cards P1 | Snapshot/rubric tests e schema validation. |
| E2E | Dictate/Polish/Brief su app matrix P0 | Manuale + automazione macOS dove affidabile. |
| Performance | ASR latency, RTF, memory, battery/thermal proxy, insertion latency | Hardware lab M1/M2/M3; benchmark stratificato. |
| Security/privacy | no-network, secure fields, private mode, clipboard restore, telemetry schema | Negative tests release-blocking. |
| Packaging | Signing, notarization, updater, rollback | Smoke tests su clean macOS install. |
| Regression | Golden audio, golden prompt, insertion replay, model update diff | Fail su WER >10% relativo o latency >20% relativo. |

### Evaluation Harness architecture

L'harness e' un sistema di verifica parallelo al prodotto, con fixtures, runners e report versionati. Deve produrre risultati leggibili per release gate, non solo log grezzi.

| Area harness | Fixtures | Metriche | Gate |
| --- | --- | --- | --- |
| ASR | 300-500 clip spike, 1.000+ beta con consenso, IT/EN/code-switching/jargon/rumore | WER, CER, punctuation, capitalization, entity/jargon recall, code-token accuracy, RTF, P50/P95/P99, memory/battery | Nessun profilo P0 senza benchmark hardware target. |
| Insertion | App x field type x strategy x scenario | Direct success, paste success, copy-only recovery, focus preserved, clipboard restore, secure block | 100% secure negative tests; >=95% total recovery. |
| Prompt | Golden transcripts + expected TaskIntent + target prompt snapshots | Intent fidelity, unsupported additions, missing info precision/recall, verificabilita', downstream task success | Critical unsupported additions = 0; prompt quality > raw transcript. |
| Privacy | Data-flow tests, no-network, telemetry schema, private mode | Outbound calls, content leakage, retention, disabled features | Any private-mode failure blocks beta. |
| Regression | Golden audio/prompt/insertion/packaging smoke | Relative WER/latency delta, snapshot diff, crash/hang | Fail se WER peggiora >10% relativo o latency >20% relativo. |

## 14. Tracciabilita' Requisiti

| Requisito PRD | Decisione architetturale | Verifica/Test |
| --- | --- | --- |
| FR-001 | Hotkey Manager + Audio Capture ready state | Recording start P95 <=250 ms. |
| FR-002 | Permission Orchestrator con degrade copy-only | Permission denial E2E senza loop. |
| FR-003 | ASR Runtime Boundary + Model Manager | ASR harness su profili Fast/Balanced/Accurate. |
| FR-004 | Hardware Profiler + Auto policy | Downgrade suggestion test dopo 3 sessioni slow. |
| FR-005 | Session Store con artifact separation | UI/session tests raw vs polished vs brief. |
| FR-006 | Insertion Engine strategy chain | Matrix P0 >=95% recovery. |
| FR-007 | Secure Target Classifier | 100% secure-field negative tests. |
| FR-008 | Clipboard Guard | 0 data-loss repro; changeCount tests. |
| FR-009 | Output Policy Engine | Mode-specific preview/auto-paste tests. |
| FR-010 | `TaskIntent` schema registry | Schema validation + golden TaskIntent fixtures. |
| FR-011 | Router con confidence e fallback Generic | Routing fixtures >=90% corrette. |
| FR-012 | Adapter Registry Codex/Generic | Snapshot + rubric tests sezioni obbligatorie. |
| FR-013 | Clarification Policy max 1 | Test su missing info blocking/high-value/assumable. |
| FR-014 | Critic | Recall warning critici >=80%, precision >=70%. |
| FR-015 | Privacy Policy Engine + Private Mode | Private-mode suite release-blocking. |
| FR-016 | Cloud Provider Adapter P1 gated | Cloud Mode Gate prima di exposure pubblica. |
| FR-017 | Dictionary Store P1 | Recall termini +20% relativo senza WER globale >5% relativo. |
| FR-018 | Optional encrypted local history | History off default + delete/export tests. |
| FR-019 | Telemetry Schema Registry | Allowlist no-content validation. |
| FR-020 | Deep Prompt Mode P2 feature flag | Design doc + max latency/cost/pass prima di esperimenti. |
| NFR-001 | Hotkey/audio path ottimizzato | P95 recording start <=250 ms. |
| NFR-002 | ASR profiles e benchmark | Balanced clip 15s P50/P95 targets. |
| NFR-003 | Insertion strategy latency budget | Paste fallback P95 <=700 ms. |
| NFR-004 | Deterministic compiler P0 | Prompt Brief P95 <=8s esclusa ASR. |
| NFR-005 | App matrix + copy-only recovery | >=95% total recovery. |
| NFR-006 | Watchdog/crash diagnostics | Crash-free/hang-free beta targets. |
| NFR-007 | Clipboard Guard | 0 data-loss repro. |
| NFR-008 | No-network local-only | No outbound audio/transcript. |
| NFR-009 | Telemetry allowlist | No content in events. |
| NFR-010 | Signed/notarized pipeline | Packaging smoke before beta. |

## 15. ADR Principali

| ADR ID | Priorita' | Decisione | Alternative | Razionale | Impatto |
| --- | --- | --- | --- | --- | --- |
| ADR-001 | P0 | Native macOS local-first app | Electron, web app, cloud desktop shell | Migliore integrazione con TCC/AX/audio/packaging | Maggiore specializzazione macOS; ritarda cross-platform. |
| ADR-002 | P0 | Modular monolith senza backend P0 | Backend cloud, microservices | Riduce privacy/costi/latency e complessita' operativa | Richiede local observability e update robusti. |
| ADR-003 | P0 | ASR Whisper-compatible con runtime scelto dopo spike | Lock immediato WhisperKit o whisper.cpp; due runtime permanenti | Decisione basata su dati, ma prodotto P0 non deve sostenere doppia manutenzione | Spike e Model BOM diventano blocker Alpha. |
| ADR-004 | P0 | Insertion strategy chain con copy-only recovery | Promessa direct insert universale | macOS non garantisce inserimento universale | UX deve comunicare fallback in modo chiaro. |
| ADR-005 | P0 | `TaskIntent` come contratto interno centrale | Prompt diretto da transcript | Abilita provenance, critic, eval e adapter | Richiede schema/versioning da subito. |
| ADR-006 | P0 | Preview obbligatoria per Brief | Auto-paste anche per prompt trasformati | Riduce rischio drift e permission escalation | Aggiunge un passaggio UX. |
| ADR-007 | P0 | Private Mode hard-enforced | Solo setting UI best effort | Privacy local-first deve essere verificabile | Policy Engine deve attraversare ogni componente. |
| ADR-008 | P1 | Cloud Mode BYOK opt-in, non fallback automatico | Cloud quality fallback invisibile | Preserva promessa local-first | UX/provider/legal piu' complessi. |
| ADR-009 | P2 | MAS bounded dietro feature flag | MAS P0 sempre attivo | Evita latenza/costo/opacita' nel MVP | Deep Prompt Mode resta sperimentale. |

## 16. Rischi Tecnici e Mitigazioni

| Rischio | Probabilita' | Impatto | Priorita' | Mitigazione | Owner |
| --- | --- | --- | --- | --- | --- |
| WhisperKit vs whisper.cpp non chiude entro spike o risultati contrastanti | Media | Alto | P0 | Definire scoring pesato WER/latency/RAM/battery/licenza/integration effort; scegliere un default e mantenere boundary. | ASR/ML |
| ASR locale lento su M1 8GB | Media | Alto | P0 | Auto profile conservativo, modelli quantizzati se approvati, downgrade suggestion, Max non P0. | ASR/Platform |
| Licenza o redistribuzione modelli blocca packaging | Media | Alto | P0 | Model BOM preliminare nello spike; download on-demand da fonte consentita; replacement model plan. | Legal/ML |
| Secure-field detection falso negativo | Media | Alto | P0 | Conservative denylist, no record su incertezza, private mode, negative tests 100%. | Privacy/Platform |
| Clipboard restore causa data loss | Bassa/Media | Alto | P0 | changeCount guard, no restore su conflitto, paste fallback kill switch, regression suite. | Platform |
| AX insertion instabile in app target | Alta | Alto | P0 | Strategy chain, app matrix, copy-only recovery, claim "most editable fields". | Platform/QA |
| Prompt engine aggiunge permessi o obiettivi non detti | Media | Alto | P0 | Provenance obbligatoria, adapter pure, critic, preview assumptions, unsupported critical = 0. | AI Architect |
| Privacy perception peggiora onboarding AX | Alta | Alto | P0 | Copy UX chiara, copy-only senza AX, no screen scraping, visible privacy dashboard. | UX/Privacy |
| Evaluation harness incompleto crea falsa fiducia | Media | Alto | P0 | Harness owner QA, release gates bloccanti, fixture versionate, manual review su rubriche. | QA |
| Private Mode bypassato da telemetry/history/context | Bassa/Media | Alto | P0 | Policy Engine centralizzato, tests release-blocking, no offline telemetry queue. | Privacy |
| Packaging/notarization/TCC issues ritardano beta | Media | Medio | P0 | Portare signed/notarized internal build nel Technical Spike. | Platform |
| Battery drain riduce retention | Media | Medio | P0/P1 | Model unload idle, Auto profile, battery/thermal metrics, user-visible performance mode. | ASR/Platform |
| BYOK confonde promessa local-first | Media | Alto | P1 | Cloud Mode naming, provider cards, explicit per-provider consent, no auto fallback. | Product/Privacy |
| Deep Prompt Mode aumenta latenza senza valore | Media | Medio | P2 | Feature flag, max latency/cost, A/B su downstream task success. | AI/Product |

## 17. Piano di Implementazione

| Milestone | Priorita' | Obiettivo | Deliverable | Exit criteria |
| --- | --- | --- | --- | --- |
| M0 Architecture Lock | P0 | Chiudere decisioni architetturali prima del codice prodotto esterno | System design, ADR shortlist, spike plan, eval plan | Sign-off Product/Engineering/Privacy/QA. |
| M1 Technical Spike | P0 | Validare ASR runtime, insertion e packaging risk | WhisperKit vs whisper.cpp report, insertion spike matrix, signed internal build, Model BOM preliminare | Runtime scelto; secure-field tests preliminari; notarization path provato. |
| M2 Harness Foundation | P0 | Rendere gateabile il prodotto | ASR, insertion, prompt, privacy regression fixtures e report | Harness produce pass/fail per Alpha Core. |
| M3 Alpha Core | P0 | App local-first con Dictate/Polish/Brief | Hotkey, ASR profiles, TaskIntent, critic, preview, insertion fallback | no-network green; >=90% alpha recovery; critical unsupported additions = 0. |
| M4 Private Beta Hardening | P0 | Preparare 60 utenti wedge | P0 matrix completa, crash/hang diagnostics redatti, onboarding privacy, updater rollback | >=95% recovery; 0 P0/P1 security/privacy bugs; crash-free >=99.5%. |
| M5 P1 Cloud/Dictionary Decision | P1 | Decidere se BYOK/dictionary entrano in public beta | Provider cards, Keychain design, dictionary eval, Cloud Mode Gate | Cloud Mode passa gate o resta off. |
| M6 Public Beta/GA | P0/P1 | Lancio macOS paid | Terms/Privacy/OSS, Model BOM approvato, support runbook, pricing gates | Commercial gates e quality gates soddisfatti. |
| M7 Advanced Prompting Exploration | P2 | Valutare Deep Prompt Mode e extension | MAS bounded prototype/eval plan, extension feasibility | Solo se P0/P1 retention e prompt quality lo giustificano. |

## 18. Quality Gate Finale

| Gate | Stato design | Note |
| --- | --- | --- |
| FR/NFR mappati a decisioni tecniche | Pass | Sezione tracciabilita' copre FR-001..FR-020 e NFR principali. |
| Criteri di verifica per decisioni critiche | Pass | Ogni decisione P0 ha gate o harness associato. |
| Tradeoff espliciti | Pass | Local-first, native macOS, ASR boundary, insertion fallback, deterministic compiler. |
| Sicurezza/privacy incluse | Pass | Privacy Policy Engine, Private Mode hard rules, Cloud Mode Gate. |
| Operativita' inclusa | Pass | Deployment, updater, rollback, observability, runbook. |
| Eval harness incluso | Pass | Harness definito come componente e milestone P0. |
| Codice applicativo generato | Pass | Nessun codice applicativo generato; solo specifica Markdown. |

## 19. Open Technical Questions

1. [Alta, P0] Lo stack ASR finale deve essere WhisperKit o whisper.cpp per Alpha Core?
2. [Alta, P0] L'ASR Runtime deve vivere in-process o in un helper/XPC process per crash isolation e memory unload?
3. [Alta, P0] Quale profilo default per M1 8GB passa contemporaneamente WER, latency, RAM e battery gate?
4. [Alta, P0] Quale subset esatto di app entra nella matrix P0 release-blocking: Gmail e Slack sono Must o P1 hardening?
5. [Alta, P0] Quale euristica secure-field e denylist e' abbastanza conservativa senza bloccare troppi target legittimi?
6. [Media, P0] Il P0 e' realmente bilingue IT/EN o English-first con code-switching misurato in beta?
7. [Media, P0] Quale soglia numerica definisce drift alto in Polish e forza mini-preview?
8. [Media, P0] Quali campi `TaskIntent` sono hard-required per Codex adapter vs Generic adapter?
9. [Media, P1] History cifrata e dictionary devono condividere store/chiave o restare separati per lifecycle privacy?
10. [Media, P1] Cloud Mode supporta solo provider nominati o anche OpenAI-compatible custom endpoint con warning avanzato?
11. [Bassa, P2] Browser extension risolve davvero i limiti contenteditable o aumenta piu' rischi privacy/supporto che valore?

## 20. Next Decisions

1. Approvare scoring dello spike ASR: WER/CER, code-token recall, P50/P95/P99 latency, RAM, battery, packaging, licenza.
2. Definire la P0 insertion matrix ufficiale con app, field type, secure negative tests e criteri copy-only.
3. Congelare `voicebrief.task_intent.v1` prima di implementare adapter e prompt eval.
4. Definire il Privacy Policy Engine come componente P0 owner-owned da Privacy/Platform, non come collection di controlli sparsi.
5. Produrre Model BOM preliminare insieme allo spike, prima di qualsiasi build esterna.
6. Rendere l'Evaluation Harness milestone M2 obbligatoria prima di Alpha Core.
7. Decidere se ASR helper process e signed updater entrano nello stesso Technical Spike o in due spike separati.
