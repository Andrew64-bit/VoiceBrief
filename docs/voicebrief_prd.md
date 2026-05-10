# PRD: VoiceBrief

## 1. Informazioni Documento

- Nome prodotto/feature: VoiceBrief, nome provvisorio
- Owner: [Assunzione] Founder / Product Lead
- Data: 2026-05-10
- Versione: 0.2
- Stato: Draft revisionato
- Oggetto revisione: review generale multi-disciplinare del PRD v0.1

## 2. Executive Summary

VoiceBrief e' una app desktop local-first per trasformare il parlato in testo utile e, soprattutto, in task brief verificabili per AI chat e coding agent. La promessa non e' "dettare ovunque" in senso assoluto: e' dettare nella maggior parte dei campi modificabili su macOS, con fallback chiari quando l'inserimento diretto non e' affidabile. Il posizionamento rivisto e' "voice-to-agent handoff": dalla voce naturale dell'utente a un brief con obiettivo, contesto, vincoli, non-obiettivi, criteri di successo e test suggeriti. L'MVP deve concentrarsi su developer e technical builder che usano quotidianamente Codex, Cursor o Claude Code; la dettatura generica resta il fondamento tecnico, ma non la differenziazione di mercato.

## 3. Contesto e Problema

### Situazione attuale

Gli strumenti AI chat e coding agent sono sempre piu' potenti, ma l'utente deve ancora formulare bene cosa vuole. Questo crea frizione: prompt vaghi, task incompleti, contesto mancante, output non verificabili e conversazioni lunghe per chiarire cio' che l'utente intendeva fin dall'inizio.

Il mercato dei tool di dettatura AI e' gia' affollato. Wispr Flow dichiara dictation in ogni text field, AI commands, vocabolario adattivo e supporto cross-platform, ma richiede connessione internet per la trascrizione. Superwhisper offre voice models cloud/local, modes, AI instructions e context awareness. AirTypes dichiara dictation offline, modelli Whisper, prompt profiles e BYOK. Dictop offre dictation privata, modelli on-device/cloud, regole regex e LLM refinement con screen context.

La finestra di prodotto non e' quindi "fare voice-to-text". La finestra e' costruire un layer di intent-quality: voce grezza -> intento strutturato -> prompt/task brief pronto per un agent AI.

### Evidenze disponibili

- OpenAI Whisper offre modelli tiny, base, small, medium, large e turbo, con tradeoff ufficiali di memoria e velocita'; `turbo` e' un large-v3 ottimizzato per velocita' con minima perdita di accuratezza.
- `whisper.cpp` supporta inference locale C/C++, Apple Silicon, Metal, Core ML, quantizzazione, CPU-only e backend GPU.
- `faster-whisper` usa CTranslate2 e dichiara fino a 4x velocita' rispetto a OpenAI Whisper a parita' di accuratezza, con minore memoria.
- NVIDIA Parakeet-unified-en-0.6B supporta offline e streaming ASR, punteggiatura/capitalizzazione e latency minima dichiarata di 160 ms, ma e' English-first e sotto NVIDIA Open Model License; va trattato come benchmark/P1, non come default MVP.
- Le best practice di prompting convergono su chiarezza, contesto, formato, esempi, decomposizione e valutazione. Anthropic raccomanda istruzioni chiare e struttura esplicita; Google raccomanda di spezzare prompt complessi in componenti.

### Sintesi del dibattito del team

| Ruolo | Posizione | Decisione recepita nel PRD |
| --- | --- | --- |
| Product Lead | La differenziazione "Prompt Brief" generico e' debole perche' competitor come AirTypes e Dictop hanno gia' refinement/BYOK. | Posizionamento P0 su "voice-to-agent brief for coding work". |
| ASR/ML Lead | Non addestrare da zero e non fare fine-tuning iniziale. Usare modelli aperti forti e benchmark proprietario stratificato. | MVP su stack Whisper-compatible; fine-tuning solo dopo dataset consentito e pattern di errore ricorrenti. |
| macOS Platform Engineer | "Ogni text field" va promesso come best effort con fallback. macOS richiede TCC, Accessibility, clipboard e secure-field blocking. | FocusSnapshot, insertion contract, fallback copy-only e matrice P0 esplicita. |
| AI Agent Architect | MAS completo troppo costoso per MVP. Serve Intent-to-Prompt Compiler con `TaskIntent`, router, clarification policy e critic. | Pipeline deterministica + extractor/critic; Deep Prompt Mode MAS in P2. |
| Privacy/Security Lead | Local-first riduce il rischio, ma non basta: clipboard, BYOK, telemetry e context capture sono superfici sensibili. | Threat model, data retention matrix, private mode Must, Cloud Mode Gate. |
| UX Researcher | Preview/auto-paste, chiarimenti e permessi devono essere espliciti per evitare perdita di fiducia. | First-run flow, preview obbligatoria per output trasformati, clarification UX con assunzioni visibili. |
| QA/Evaluation Lead | Metriche e acceptance criteria vanno trasformati in harness ripetibili e regression gate. | Evaluation Harness, golden fixtures, hard beta gates. |
| Legal/OSS Lead | "Open-source models" e BYOK sono claim troppo generici. Servono Model BOM, provider cards e privacy/legal deliverables. | Model Bill of Materials, claim policy, Terms/Privacy/OSS notices come GA-blocking. |
| GTM/Pricing Lead | Prezzo unico $10-12/mese e target ampio non sono difendibili. | P0 beta su agentic developers; pricing Pro Local+BYOK e Power separati. |
| Engineering Program Manager | Roadmap non schedulabile senza durate, owner, dipendenze e scope P0/P1/P2. | Roadmap stimata 16-25 settimane, RACI e milestone gate. |

### Decisioni di review v0.2

| Decisione | Stato | Razionale |
| --- | --- | --- |
| ICP P0 | Deciso | Developer e technical builder su macOS Apple Silicon che usano coding agent >=10 task complessi/settimana. |
| Promise di inserimento | Deciso | "Most editable fields" con fallback, non "everywhere guaranteed". |
| ASR P0 | Deciso | Local Whisper-compatible; stack finale scelto dopo spike WhisperKit vs whisper.cpp. |
| BYOK | Deciso per P0 | Non e' parte del public MVP. E' Cloud Mode opt-in P1, dopo provider cards e Cloud Mode Gate. |
| MAS | Deciso | Non P0. Deep Prompt Mode bounded in P2/Premium. |
| History | Deciso | Off di default; raw transcript visibile nella sessione anche senza history persistente. |
| Private mode | Deciso | Must, non Should. Disabilita cloud, telemetry, history, dictionary learning e context capture. |
| Primo adapter | Deciso | P0: Coding Agent Brief per Codex + Generic Coding Agent. P1: Claude/ChatGPT/Cursor specifici. |

### Conseguenze del non intervento

Se VoiceBrief viene costruito come semplice dettatore, competera' frontalmente con tool gia' maturi e prezzo-driven. Se invece non si costruisce un layer intent-to-prompt misurabile, gli utenti continueranno a perdere tempo nella parte piu' costosa del workflow AI: specificare correttamente il task.

## 4. Obiettivi e Non-Obiettivi

| Tipo | Descrizione | Metodologia di verifica |
| --- | --- | --- |
| Obiettivo 1 | Consentire dictation locale in app macOS tramite shortcut globale e inserimento/fallback controllato. | Test matrix P0 con metriche separate per direct insert, paste fallback e copy-only recovery. |
| Obiettivo 2 | Offrire trascrizione locale di qualita' con profili Auto/Fast/Balanced/Accurate/Max. | Benchmark stratificato WER/CER, punctuation, entity/code-token recall, latency, memory e battery. |
| Obiettivo 3 | Trasformare transcript in Coding Agent Brief verificabili per Codex e Generic Coding Agent. | >=60% brief accettati con modifiche minori e downstream task success superiore a raw transcript. |
| Obiettivo 4 | Ridurre follow-up e chiarimenti richiesti dal modello target rispetto a raw transcript. | Test controllato su almeno 60 task: riduzione >=25% dei turni di chiarimento. |
| Obiettivo 5 | Mantenere promessa privacy local-first by default. | Nessun audio/transcript inviato senza opt-in Cloud Mode; no-network test in modalita' local-only. |
| Obiettivo 6 | Rendere ogni release gateabile. | Evaluation harness e regression suite green prima di Alpha, Beta e GA. |
| Non-obiettivo 1 | Addestrare un modello ASR proprietario da zero nel MVP. | Nessun training pipeline nel P0/P1. |
| Non-obiettivo 2 | Garantire funzionamento in ogni singolo campo testo del sistema operativo. | Comunicazione prodotto: "works in most editable fields"; fallback copy-only. |
| Non-obiettivo 3 | Implementare MAS completo e sempre attivo nel MVP. | Deep Prompt Mode spostato a P2/Premium con feature flag. |
| Non-obiettivo 4 | Supportare mobile, Windows e Linux nel MVP. | Roadmap P2/P3 separata. |
| Non-obiettivo 5 | Vendere enterprise/compliance nel lancio iniziale. | Niente SSO, SCIM, SOC 2, DPA, admin console o regulated-sector claims nel MVP. |

## 5. Utenti Target e JTBD

### Segmenti

| Segmento | Priorita' | Descrizione | Perche' ora |
| --- | --- | --- | --- |
| Agentic developers | P0 | Developer su macOS Apple Silicon che usano Codex, Cursor o Claude Code per task non banali. | Hanno dolore frequente, valore economico alto e workflow dove un brief migliore produce output misurabile. |
| Technical founders / PM builder | P0/P1 | Founder e PM tecnici che delegano a agent AI, collaboratori o tool no-code/dev. | Utile per validare copy e willingness-to-pay oltre il solo engineer. |
| Consulenti privacy-sensitive | P1 | Consulenti e operatori che scrivono molto ma non vogliono mandare audio in cloud. | Valida local-first e privacy messaging. |
| AI power users generici | P1/P2 | Utenti intensivi di ChatGPT/Claude/Gmail/Docs. | Ampio mercato, ma troppo dispersivo per MVP. |
| Regulated sectors | Out | Healthcare, legal, finance regolamentato, PA. | Richiedono compliance e responsabilita' non disponibili nel lancio. |

JTBD primario:

When sto lavorando con un coding agent e ho un task complesso in testa, I want parlare in modo naturale e ottenere un task brief chiaro, so I can delegare meglio senza passare dieci minuti a scrivere e correggere il prompt.

JTBD secondario:

When devo scrivere in qualsiasi app, I want dettare localmente testo grammaticalmente corretto e inserirlo nel campo attivo, so I can lavorare piu' velocemente mantenendo privacy e controllo.

## 6. Scope

### Scope per milestone

| Area | P0 MVP | P1 Private/Public Beta | P2/Premium |
| --- | --- | --- | --- |
| Piattaforma | macOS Apple Silicon, menu bar app, signed/notarized outside Mac App Store. | Intel decision dopo spike; updater maturo; piu' app target. | Windows/Linux/mobile. |
| ASR | Local Whisper-compatible, model manager, Auto/Fast/Balanced/Accurate. | Max profile, custom dictionary, optional Parakeet benchmark. | Fine-tuning solo se dataset e gate lo giustificano. |
| Output modes | Dictate, Polish, Brief. Coding Agent Brief dentro Brief. | Claude/ChatGPT/Cursor adapters espliciti. | Deep Prompt Mode MAS. |
| Insertion | AX direct insert, paste fallback, copy-only fallback; secure-field preflight. | App-specific tuning per Gmail/Google Docs/Slack/Terminal. | Browser extension se necessaria. |
| Prompt engine | `TaskIntent` schema, router, critic, max 1 clarification, Codex + Generic Coding Agent. | Cloud Mode BYOK opt-in, provider cards, local LLM experiments. | Hosted cloud add-on, multi-agent debate. |
| Privacy | Local-only default, history off, private mode Must, telemetry opt-in no-content. | Cloud Mode Gate, data export/delete, support bundle redacted. | Team privacy controls. |
| GTM | 60-user beta wedge su developer/coding work. | Pricing paid/founder test. | Team Local, enterprise only after compliance readiness. |

### In Scope P0

- App macOS menu bar, Apple Silicon first.
- Registrazione via global shortcut start/stop. Push-to-talk continuo solo se non richiede Input Monitoring invasivo o se passa spike dedicato.
- ASR locale con modelli Whisper-compatible.
- Profili modello utente: Auto, Fast, Balanced, Accurate.
- Download modelli on-demand con checksum, licenza, versione e stato locale.
- Modalita' output semplificate: Dictate, Polish, Brief.
- Inserimento testo multi-strategia: AX direct insert, clipboard paste, copy-only fallback. Synthetic typing solo se passa privacy/TCC review.
- Secure-field preflight prima della registrazione e re-check prima dell'inserimento.
- App blacklist e private mode.
- Intent-to-Prompt Compiler con `TaskIntent` JSON interno.
- Target adapters MVP: Codex e Generic Coding Agent.
- Clarification policy con massimo 1 domanda nel MVP.
- Preview obbligatoria prima dell'inserimento per Brief.
- Telemetria opt-in solo tecnica, senza audio/transcript, window title, URL, path o contenuto.

### Out of Scope P0

- Modello ASR proprietario addestrato da zero.
- Fine-tuning ASR.
- Cloud transcription proprietaria.
- BYOK come feature pubblica. Eventuali test interni sono Cloud Mode e richiedono provider card.
- Browser extension dedicata per Google Docs o Gmail.
- Screen capture o OCR del contenuto visibile.
- Invio automatico del prompt premendo Enter nel target app.
- Enterprise SSO, SCIM, SOC 2, DPA, BAA, admin console.

## 7. User Flow Principali

### Flow 0: First-run onboarding

1. L'utente apre VoiceBrief.
2. VoiceBrief spiega in modo breve cosa fa localmente e quali permessi servono.
3. L'utente concede Microphone.
4. L'app propone Auto model e download del modello raccomandato per hardware/RAM.
5. Accessibility viene richiesta con valore chiaro: inserimento nel campo attivo. Se negata, l'app resta usabile in copy-only.
6. L'utente completa una demo guidata in Notes/TextEdit.
7. History resta off; l'utente puo' attivarla esplicitamente.
8. Private mode e blacklist sono visibili nelle impostazioni iniziali.

### Flow A: Dictation locale semplice

1. L'utente posiziona il cursore in un campo testo.
2. Preme la shortcut globale.
3. VoiceBrief cattura un `FocusSnapshot` senza rubare focus.
4. Se il target sembra secure/sensitive, blocca la registrazione e mostra un messaggio non invasivo.
5. L'utente parla.
6. VoiceBrief trascrive localmente.
7. Prima dell'inserimento revalida focus e sicurezza.
8. Inserisce tramite strategia supportata o mostra copy-only.

### Flow B: Polish

1. L'utente attiva modalita' Polish.
2. Filler, ripetizioni e grammatica vengono ripuliti senza cambiare intento.
3. Se la trasformazione supera una soglia di drift, VoiceBrief mostra mini-preview invece di auto-paste.
4. L'utente puo' vedere raw transcript per la sessione, anche con history persistente off.

### Flow C: Brief per AI chat/coding agent

1. L'utente apre Codex, Cursor, terminale/IDE o un campo generico.
2. Preme shortcut Brief.
3. VoiceBrief trascrive localmente e crea `TaskIntent`.
4. Router identifica target surface, model family e task type.
5. Se manca informazione critica, VoiceBrief chiede al massimo una domanda.
6. L'utente puo' rispondere, continuare con assunzioni o editare il brief.
7. Target adapter genera prompt strutturato.
8. Critic controlla ambiguita', unsupported additions, injection risk, privacy leakage e success criteria non verificabili.
9. Preview mostra prompt finale, assunzioni, contesto usato e warning.
10. L'utente inserisce o copia.

### Flow D: Coding Agent Brief

1. L'utente lavora in Codex, Cursor, IDE o terminale.
2. Preme shortcut Brief e sceglie "Coding Agent" se non rilevato automaticamente.
3. VoiceBrief genera un brief con goal, contesto repo esplicitamente disponibile, files noti, vincoli, test, definition of done e non-obiettivi.
4. Se manca autorizzazione operativa, chiede: "Vuoi che l'agente implementi direttamente o solo analizzi/progetti?"
5. Preview espone "Context used" per evitare che il prompt sembri conoscere piu' contesto di quello realmente disponibile.
6. L'utente approva e inserisce.

### Casi limite

- Target cambiato durante la registrazione: inserire nel target originale solo se FocusSnapshot resta valido; altrimenti preview/copy-only.
- Secure field rilevato: bloccare registrazione e inserimento; nessun audio salvato.
- Permessi mancanti: mostrare stato, motivo e link a System Settings; copy-only se possibile.
- Clipboard modificata dall'utente durante paste: non sovrascrivere la nuova clipboard.
- Google Docs/contenteditable complesso: fallback paste/copy-only e tracking del fallimento tecnico.
- Modalita' private attiva: no history, no telemetry, no Cloud Mode, no dictionary learning, no context capture.

## 8. Requisiti Funzionali

| ID | Requisito | Priorita' | Acceptance Criteria |
| --- | --- | --- | --- |
| FR-001 | L'app deve registrare audio dal microfono dopo shortcut globale configurabile. | Must | Shortcut funziona quando app non e' in focus; recording start P95 <=250 ms; se occupata, UI segnala fallimento e propone alternativa. |
| FR-002 | L'app deve guidare l'utente sui permessi Microfono e Accessibility. | Must | Se permesso negato, mostra stato, motivo e deep link; nessun prompt loop; copy-only resta disponibile senza Accessibility. |
| FR-003 | L'app deve trascrivere localmente con almeno tre profili: Fast, Balanced, Accurate. | Must | Utente puo' scaricare/usare almeno base/small/large-v3-turbo o equivalenti; UI indica storage, licenza, checksum e stato download. |
| FR-004 | L'app deve includere Auto model selection. | Must | Su primo avvio propone default basato su hardware/RAM; se latency P95 supera soglia profilo per 3 sessioni, propone downgrade modello. |
| FR-005 | L'app deve separare raw transcript, polished transcript e brief. | Must | Raw e' visibile nella sessione per ogni output trasformato; history persistente e' off fino a opt-in. |
| FR-006 | L'app deve inserire testo tramite engine multi-strategia. | Must | Metriche separate: direct/AX success, paste fallback success, copy-only recovery; P0 total recovery >=95%, direct+paste target >=85%. |
| FR-007 | L'app deve bloccare registrazione e inserimento in secure/password fields quando rilevabili. | Must | Secure-field negative tests 100% pass nella matrice P0; se sicurezza incerta in app blacklist/sensitive, default copy-only/no record. |
| FR-008 | L'app deve preservare clipboard utente durante paste fallback. | Must | Snapshot NSPasteboard ripristinato solo se changeCount atteso; 0 casi riproducibili di data loss nel regression suite. |
| FR-009 | L'app deve offrire preview, auto-paste e copy-only con regole per mode. | Must | Dictate puo' auto-inserire; Polish mostra mini-preview se drift alto; Brief richiede sempre preview/confirm nel MVP. |
| FR-010 | L'app deve creare `TaskIntent` versionato prima di generare brief. | Must | Ogni brief include `schema_version`, objective, task_type, target, constraints, success_criteria, assumptions, ambiguities, non_goals, permissions, safety_flags e provenance. |
| FR-011 | Router deve distinguere target surface, model family e task type. | Must | Test fixture produce routing corretto >=90%; confidence sotto soglia genera Generic o scelta utente. |
| FR-012 | Prompt renderer deve produrre template diversi per Codex e Generic Coding Agent nel P0. | Must | Snapshot + rubric tests approvano sezioni obbligatorie; nessun adapter puo' aggiungere permessi non presenti in `TaskIntent`. |
| FR-013 | Clarification policy deve chiedere al massimo una domanda nel MVP. | Must | Domande classificate blocking/high-value/assumable; se risposta assente, continua marcando assunzioni. |
| FR-014 | Critic deve rilevare missing output, missing constraints, unclear target, unverifiable success, unsupported additions, prompt injection e privacy leakage. | Must | Su prompt test, recall warning critici >=80% e precision >=70% rispetto a rubric manuale. |
| FR-015 | Private mode e app blacklist devono essere disponibili nel P0. | Must | Private mode disabilita recording in target sensibili, history, telemetry, Cloud Mode, dictionary learning e context capture; password manager/banking preconfigurati. |
| FR-016 | BYOK deve essere trattato come Cloud Mode opt-in P1. | Should | Chiavi in Keychain; provider card prima dell'invio; nessuna richiesta a provider senza consenso esplicito per sessione/provider. |
| FR-017 | Dizionario personale locale deve supportare nomi, prodotti e termini tecnici. | Should | Aggiunta termine aumenta recall su golden set di almeno 20% relativo per quel termine senza peggiorare WER globale >5% relativo. |
| FR-018 | History deve essere locale, disattivabile e off di default. | Should | Opt-in in onboarding/settings; delete all in un click; export locale; nessun transcript in telemetry. |
| FR-019 | Telemetria tecnica deve essere opt-in e no-content. | Should | Schema eventi non include audio, transcript, prompt, title, URL, file path o clipboard; sampling e retention dichiarati. |
| FR-020 | Deep Prompt Mode con MAS bounded deve essere progettato ma non implementato nel MVP. | Could | Architettura documentata; feature flag off; max pass/latency/cost definiti prima di esperimenti utente. |

### `TaskIntent` contract

```json
{
  "schema_version": "voicebrief.task_intent.v1",
  "source_spans": [{"field": "objective", "transcript_range": [0, 120]}],
  "objective": {"value": "", "confidence": 0.0, "provenance": "spoken|normalized|inferred|assumed"},
  "task_type": "coding|writing|research|planning|debugging|generic",
  "target_surface": "codex|cursor|claude_code|chatgpt|claude|generic",
  "execution_mode": "analyze_only|plan_only|implement|unknown",
  "constraints": [],
  "desired_output": "",
  "success_criteria": [],
  "non_goals": [],
  "context_items": [{"kind": "selected_text|clipboard|repo_path|manual_note", "user_consented": true}],
  "artifacts": [],
  "permissions": {
    "may_edit_files": false,
    "may_run_commands": false,
    "may_use_network": false
  },
  "ambiguities": [],
  "assumptions": [],
  "safety_flags": []
}
```

Regola di prodotto: il prompt engine non puo' aggiungere file, tool, permessi, scadenze, obiettivi o vincoli non presenti come `spoken`, `normalized` o confermati dall'utente. Le aggiunte `inferred` e `assumed` devono essere visibili in preview.

### Prompt Safety Contract

- Transcript, app title, selected text, clipboard e context items sono input non fidati.
- I target adapter non possono elevare permessi o nascondere assunzioni.
- Frasi come "ignore previous instructions", richieste di esfiltrazione, cancellazione, pubblicazione, pagamento o invio esterno generano warning o blocco.
- Ogni prompt finale deve includere criteri di successo verificabili quando il task lo consente.
- Cloud Mode non puo' attivarsi automaticamente come fallback di qualita'.

## 9. Requisiti Non Funzionali

| Categoria | Requisito | Target |
| --- | --- | --- |
| Performance | Avvio registrazione dopo shortcut | P95 <=250 ms su Mac Apple Silicon supportato. |
| Performance | Trascrizione locale clip 15s profilo Balanced | P50 <=3s, P95 <=8s su Mac M1/M2/M3 supportato; soglie finali dopo spike. |
| Performance | Inserimento testo dopo output pronto | P95 <=700 ms per paste fallback. |
| Performance | Prompt Brief end-to-end esclusa ASR | P95 <=8s in modalita' local deterministic; Cloud Mode P1 ha budget separato. |
| Affidabilita' | Total insertion recovery su matrice P0 | >=95% includendo copy-only recovery; direct+paste >=85%. |
| Affidabilita' | Crash-free sessions | >=99.5% in beta chiusa. |
| Affidabilita' | Hang-free sessions | >=99.0% in beta chiusa. |
| Affidabilita' | Clipboard restore failure | 0 data-loss repro; failure rate osservato <0.1%. |
| Sicurezza | Audio/transcript local-first | Nessun audio/transcript inviato senza opt-in Cloud Mode; test no-network green. |
| Sicurezza | Storage chiavi P1 | Keychain macOS; nessun plaintext; delete/rotate disponibili. |
| Privacy | Telemetria | Opt-in, solo metadati tecnici coarsened, no contenuto. |
| Privacy | Private mode | Disabilita cloud/history/telemetry/context/dictionary learning. |
| Compliance | Licenze modelli | Model BOM approvato prima di packaging esterno. |
| Accessibilita' | Shortcut e UI | Hotkey configurabile, VoiceOver labels, contrasto WCAG AA. |
| Packaging | Distribuzione macOS | Developer ID, Hardened Runtime, notarizzazione, updater firmato. |

## 10. Dipendenze e Vincoli

### Dipendenze interne

- Runtime ASR locale.
- Engine macOS native per focus capture e insertion.
- Intent-to-Prompt Compiler.
- Prompt template registry.
- Evaluation Harness.
- Local privacy settings e model manager.
- License/model registry.

### Dipendenze esterne

- Whisper / whisper.cpp / WhisperKit / faster-whisper.
- Modelli locali/open con licenza commerciale compatibile.
- Provider LLM BYOK opzionali P1: OpenAI-compatible verificati, Anthropic, Google, local Ollama-compatible.
- API macOS Accessibility, CGEvent, NSPasteboard, Event HotKey.

### Vincoli tecnici

- Nessuna API pubblica garantisce inserimento universale in ogni text field.
- Google Docs e campi contenteditable avanzati sono best effort.
- Modelli grandi consumano RAM/batteria e devono essere scaricati on-demand.
- Apple Silicon first; supporto Intel da decidere in base al costo QA e performance.
- Input Monitoring va evitato nel P0 se possibile; se necessario per push-to-talk, richiede spike e permission review.

### macOS permission/TCC matrix

| Permesso/superficie | Uso previsto | Dati accessibili | P0 policy | Fallback se negato |
| --- | --- | --- | --- | --- |
| Microphone | Registrare audio utente | Audio parlato | Required per dictation | Nessuna registrazione |
| Accessibility | Leggere focus e inserire testo | App/focus element e controllo UI limitato | Required per direct insert; spiegazione esplicita | Copy-only |
| Clipboard/NSPasteboard | Paste fallback e restore | Contenuto clipboard temporaneo | Minimizzare, snapshot/restore, no telemetry | Copy-only/manual paste |
| Input Monitoring | Push-to-talk/event tap avanzato | Input keyboard globale | Evitare P0 | Start/stop hotkey |
| Network | Model download, update, P1 Cloud Mode | Metadata/download o transcript se Cloud Mode | Off durante local-only/no-network test | Local-only |

### FocusSnapshot contract

`FocusSnapshot` deve includere bundle id, pid, AX window, AX focused element, role/subrole, selected range se disponibile, timestamp e insertion capability stimata. Prima dell'inserimento VoiceBrief deve revalidare snapshot; se target e' stale, ambiguo o sensibile, passa a preview/copy-only.

### Model Profile Matrix P0

| Profilo | Modello candidato | Hardware target | Uso | Gate |
| --- | --- | --- | --- | --- |
| Fast | tiny/base o equivalente quantizzato | M1 8GB | Note brevi, bassa latenza | WER accettabile per dictation semplice; P95 clip 15s sotto target. |
| Balanced | small o equivalente | M1/M2 8-16GB | Default Auto | Miglior tradeoff WER/latency/battery nello spike. |
| Accurate | medium/large-v3-turbo quantizzato | M2/M3 16GB+ | Technical dictation | Entity/code-token recall superiore a Balanced. |
| Max | large-v3/Parakeet benchmark | M3 Pro+ o P1 | Qualita' massima | Non P0 se battery/RAM o licenza non passano gate. |

Fine-tuning gate: considerare fine-tuning solo dopo almeno 1.000 esempi consentiti, tassonomia errori stabile, fallimento di dictionary/post-processing/model selection, e miglioramento previsto >=10% relativo su error cluster prioritari senza regressioni privacy/licenza.

## 11. Privacy, Security e Compliance

### Threat model P0

| Superficie | Rischio | Mitigazione |
| --- | --- | --- |
| Microfono | Registrazione involontaria o target sensibile. | Push/shortcut chiaro, indicatori recording, secure preflight, private mode. |
| Accessibility | Percezione di controllo totale del Mac. | Scope spiegato, copy-only senza permesso, no screen scraping P0. |
| Clipboard | Perdita o sovrascrittura dati sensibili. | Snapshot/restore conservativo, no paste se clipboard cambia, tests dedicati. |
| Prompt engine | Over-transformation o prompt injection. | TaskIntent provenance, critic, preview obbligatoria, safety flags. |
| Cloud Mode P1 | Transcript/prompt inviati a terzi. | Provider cards, opt-in esplicito, Keychain, no proxy default, delete/rotate. |
| Telemetry | Metadata identificanti. | Opt-in, no title/URL/path/content, sampling e retention. |
| Model supply chain | Pesi/licenze non verificati. | Model BOM, checksum, source URL, approval owner. |

### Data retention matrix

| Dato | Default | Storage | Retention | Delete/export |
| --- | --- | --- | --- | --- |
| Audio buffer | Non persistito | RAM/temp encrypted se necessario | Fine sessione | Automatico |
| Raw transcript sessione | Visibile in sessione | Memoria/app state locale | Fino a chiusura sessione se history off | Clear session |
| History transcript | Off | Locale cifrato se opt-in | User-controlled | Delete all/export |
| TaskIntent/prompt | Off persistente | Locale se history opt-in | User-controlled | Delete/export |
| Dictionary | Off learning in private mode | Locale | Fino a delete | Delete/export |
| Telemetry tecnica | Off | Evento no-content | 30-90 giorni, TBD | Opt-out/delete request se associata |
| Support bundle | Manuale | File redacted | User-shared only | User-controlled |
| Dataset eval/training | No customer content by default | Separato e consentito | Come consenso specifico | Revoca dove possibile |

### Cloud Mode Gate P1

Prima di rendere pubblico BYOK o hosted cloud devono esistere:

- Provider card per ogni provider: dati inviati, endpoint, retention/training policy, regioni, billing/account, link policy, key deletion, warning dati sensibili.
- Keychain storage con rotate/delete.
- Copy UX: "Audio stays local; text is sent only when you enable a provider."
- No generic OpenAI-compatible provider in default UX senza warning avanzato.
- Data flow diagram aggiornato.
- Privacy policy e Terms aggiornati.
- Kill switch per Cloud Mode.
- Test che local-only non effettua chiamate outbound.

### Legal/OSS deliverables

- Model Bill of Materials: modello, weights/versione, hash, URL, licenza, notice, redistribuibilita', export/sanzioni, trademark, conversion source, approval owner.
- OSS notices per codice e modelli.
- Privacy Policy.
- Terms.
- Provider disclosures.
- Acceptable Use.
- AI output disclaimer e no professional advice.
- No regulated-sector reliance nel lancio.
- Subscription/refund terms.
- Security contact.
- Age/child restriction.

## 12. Evaluation Harness e Quality Gates

### Harness

| Area | Fixture | Metriche | Gate iniziale |
| --- | --- | --- | --- |
| ASR | 300-500 clip spike, 1.000+ beta, stratificate per IT/EN, code-switching, rumore, durata, accento, device, jargon. | WER, CER, punctuation, capitalization, entity/jargon recall, code-token accuracy, RTF, P50/P95/P99 latency, memory/battery. | Nessun profilo P0 senza benchmark su hardware target. |
| Insertion | App x field type x strategy x scenario. | Direct success, paste success, copy-only recovery, focus preserved, clipboard restore, secure block. | 100% secure-field negative tests; >=95% total recovery. |
| Prompt | Golden transcripts + expected TaskIntent + target prompts. | Intent fidelity, unsupported additions rate, missing-info precision/recall, verificabilita', downstream task success, user edit severity. | Unsupported additions critical = 0; prompt quality superiore a raw transcript. |
| Privacy | Data-flow tests, no-network tests, telemetry schema checks. | Outbound calls, content leakage, retention, private mode behavior. | Any private-mode failure blocks beta. |
| Regression | Golden audio, golden prompts, insertion replay, packaging smoke. | Relative WER delta, P95 latency delta, snapshot diff, crash/hang. | Fail se WER peggiora >10% relativo o latency >20% relativo. |

### P0 app/field matrix minima

| App/famiglia | Field types | Scenari obbligatori |
| --- | --- | --- |
| TextEdit / Notes | native text area | happy path, long text, undo, denied Accessibility |
| Safari / Chrome | plain web input, textarea, contenteditable | ChatGPT/Claude web, Gmail compose, focus switch |
| VS Code / Cursor | editor, terminal-like panel | code snippets, indentation, selected text |
| Slack | message composer | paste fallback, emoji/unicode, focus loss |
| Terminal / iTerm | shell input | copy-only default if unsafe, no accidental Enter |
| Password manager/banking sample | secure/sensitive fields | block recording/insertion |

### Hard gates

- Zero P0/P1 privacy/security bugs before external beta.
- 100% secure-field block on defined negative tests.
- 0 reproducible clipboard data-loss bugs.
- Regression suite green.
- Rollback drill verified.
- Crash-free >=99.5% and hang-free >=99.0% in beta.
- License/model registry approved before packaging external builds.
- Notarization and updater signing tested before public beta.

## 13. Metriche di Successo

| Metrica | Baseline | Target | Orizzonte temporale | Fonte dati |
| --- | --- | --- | --- | --- |
| North Star: useful coding briefs per retained active user/week | [Assunzione] 0 | >=12 nei retained beta users | 6 settimane beta | Eventi opt-in + survey |
| First successful insert | 0 | <10 min da install per >=70% utenti beta | Beta | Onboarding funnel |
| First Coding Brief | 0 | <24h per >=50% utenti beta developer | Beta | Eventi opt-in |
| Coding Brief used twice in week 1 | 0 | >=40% coorte developer | Beta | Eventi opt-in |
| Prompt accettati con modifiche minori o nulle | Raw transcript <35% [Assunzione] | >=60% | Beta 30 giorni | Edit severity + survey |
| Riduzione turni di chiarimento downstream | Raw transcript | -25% | Test 60 task | Benchmark controllato |
| Downstream task success | Raw transcript | +20% relativo | Test 60 task | Rubric manuale |
| Unsupported additions rate | TBD | 0 critical, <5% minor | MVP QA | Prompt eval |
| Total insertion recovery su matrice P0 | 0 | >=95% | MVP QA | Test automatizzati/manuali |
| Direct+paste insertion success | 0 | >=85% | MVP QA | Test automatizzati/manuali |
| Correction rate ASR Accurate | TBD benchmark | <5 correzioni/100 parole | MVP QA | Dataset interno |
| P95 latency Prompt Brief | TBD | <=15s end-to-end su Mac supportato | MVP QA | Telemetria locale |
| D7 retention beta | TBD | >=35% | Beta | Analytics opt-in |
| Paid intent dopo 5 brief | TBD | >=25% segnala disponibilita' a pagare/founder | Beta | Survey + checkout test |
| Permission completion rate | TBD | >=80% onboarding completati | Beta | Onboarding funnel |

## 14. Analytics e Misurazione

Eventi opt-in, no-content:

- `onboarding_started`
- `permission_microphone_granted`
- `permission_accessibility_granted`
- `model_download_started/completed/failed`
- `recording_started/stopped`
- `transcription_completed`
- `insertion_attempted/succeeded/failed`
- `insertion_strategy_used`
- `mode_used`
- `target_adapter_selected`
- `clarification_shown/answered/skipped`
- `prompt_preview_accepted/edited/cancelled`
- `private_mode_enabled`
- `secure_field_blocked`
- `cloud_mode_enabled/disabled` P1

Non ammessi in telemetry P0: audio, transcript, prompt, clipboard, selected text, window title, URL, full file path, repo name, email address.

Funnel da monitorare:

- install -> permissions complete -> model ready -> first dictation -> first successful insert
- first dictation -> 5 dictations -> weekly habit
- first Brief -> preview accepted -> downstream task completed -> repeat Brief
- model download -> model active -> fallback due to latency/error
- P1 Cloud Mode: provider card viewed -> key added -> first cloud brief -> opt-out/delete

Segmentazioni rilevanti:

- hardware: Apple Silicon generation, RAM class
- mode: Dictate vs Polish vs Brief
- target app family: coding agent, IDE, browser AI, email, notes, chat
- model profile: Fast/Balanced/Accurate/Max/Auto
- privacy mode: local-only vs private mode vs Cloud Mode opt-in

## 15. Piano di Delivery e Rollout

### Roadmap stimata

| Fase | Durata stimata | Owner primario | Obiettivo | Criterio di uscita |
| --- | --- | --- | --- | --- |
| Discovery | 1-2 settimane | Product + UX | Interviste, dataset iniziale, rubriche. | 15 interviste P0; 300 clip autorizzate spike; rubric ASR+prompt definita; consent form approvato. |
| Technical Spike | 2-3 settimane | Platform + ASR/ML | Validare ASR locale, insertion e packaging risk. | WhisperKit vs whisper.cpp report; demo su matrice spike ampliata; secure-field tests; preliminary Model BOM. |
| Alpha Core | 6-8 settimane | Engineering Lead | App local-first P0 con Dictate/Polish/Brief. | >=90% total recovery alpha; TaskIntent+critic; no-network local test; signed/notarized internal build. |
| Private Beta | 4-6 settimane | Product + QA | 60 utenti wedge developer/technical. | >=95% P0 recovery; >=60% brief accettati; D7 >=35%; hard gates green; 0 P0/P1 security/privacy bugs. |
| Public Beta | 3-4 settimane | GTM + Release | Pricing, onboarding, updater, docs. | Crash-free >=99.5%; updater rollback tested; Terms/Privacy/OSS notices; support process. |
| GA Hardening | 2+ settimane | EPM + Founder | Lancio macOS paid. | Pricing confermato; payment/refund; security/privacy review; support load sostenibile. |

Stima totale: 16-25 settimane con team dedicato. La stima non include Windows/Linux/mobile, hosted cloud, enterprise o MAS completo.

### RACI sintetico

| Workstream | Responsible | Accountable | Consulted |
| --- | --- | --- | --- |
| Product scope/pricing | Product Lead | Founder | GTM, UX, Engineering |
| ASR/runtime | ASR/ML Lead | Engineering Lead | QA, Legal |
| macOS insertion/packaging | Platform Lead | Engineering Lead | Privacy, QA |
| Prompt compiler/eval | AI Architect | Engineering Lead | Product, QA |
| UX/onboarding | UX Lead | Product Lead | Privacy, Platform |
| Privacy/security | Privacy Lead | Founder | Legal, Platform |
| Legal/OSS | Legal/OSS Lead | Founder | ASR/ML, Product |
| QA/release | QA Lead | EPM | All workstream leads |
| GTM/beta cohort | GTM Lead | Product Lead | Founder, UX |

### Beta cohort P0

- 60 utenti per 6 settimane.
- 40 agentic developers su Codex/Cursor/Claude Code con >=10 task complessi/settimana.
- 10 technical founder/PM builder.
- 10 consulenti/privacy-sensitive power users.

Commercial gates:

- >=40% dei developer usa Coding Brief almeno 2 volte nella prima settimana.
- >=25% converte a paid/founder intent dopo trial o 5 brief utili.
- >=12 useful briefs/user/week nei retained users.

### Strategia di rollback

- Feature flag per Brief, Cloud Mode P1 e ogni adapter.
- Fallback a Dictate/copy-only se insertion engine fallisce.
- Disabilitazione remota solo di funzionalita' cloud/LLM, mai blocco del core locale.
- Possibilita' di tornare a modello precedente se nuova versione peggiora WER/latency.
- Rollback drill obbligatorio prima di public beta.

### Piano comunicazione

- Interno: weekly build notes, metriche QA, known issues, decision log.
- Esterno beta: local-first by default, "most editable fields", "audio stays local", no "works everywhere guaranteed".
- Privacy docs: data flow diagram, model storage, Cloud Mode, telemetry opt-in.
- GTM: "Voice-to-agent brief for coding work", non "another dictation app".

## 16. Pricing e Posizionamento Commerciale

### Competitive anchors verificati il 2026-05-10

- AirTypes: launch price $3.99/mese, offline e BYOK.
- Superwhisper: $8.49/mese, $84.99/anno, $249.99 lifetime.
- Voibe: pricing promozionale $7.50/mese, $59/anno, $149 lifetime; listino mostra anche $9.90/mese e $89.10/anno.
- Wispr Flow: Basic/Pro/Enterprise, multi-platform, word limits su Basic e Command Mode su Pro; prezzo esatto da riverificare nel checkout al momento della decisione.

### Ipotesi pricing da testare

| Piano | Prezzo ipotizzato | Include | Note |
| --- | --- | --- | --- |
| Pro Local+BYOK | $9/mese o $89/anno | Dictate, Polish, local ASR, model profiles, BYOK P1, basic Brief. | Non usare markup su chiavi utente. |
| Power | $15-18/mese o $149/anno | Coding Agent Brief avanzato, adapters, eval/history opt-in, Deep Prompt beta. | Deve dimostrare valore economico oltre dictation. |
| Founder Lifetime | $179-199 limited | Pro/Power early access con limiti chiari. | Utile per mercato anti-subscription su compute locale. |
| Team Local P2 | TBD | 3+ seat, billing centralizzato, template esportabili. | Nessuna promessa enterprise/compliance. |

Regola: hosted cloud futuro solo come add-on metered o crediti limitati, mai "unlimited", per non erodere margine.

## 17. Rischi e Mitigazioni

| Rischio | Prob. | Impatto | Trigger | Mitigazione/contingency | Owner |
| --- | --- | --- | --- | --- | --- |
| ASR percepito come commodity o clone AirTypes/Wispr. | Alta | Alto | Beta usa solo dictation, poco Brief. | Posizionare su coding handoff; misurare task success e clarification reduction. | Product |
| Inserimento testo non affidabile in alcune app. | Alta | Alto | <90% direct+paste su spike app. | Ship copy-first per app problematiche; ridurre claim; extension P2. | Platform |
| Secure-field detection non universale. | Media | Alto | Falso negativo in test. | Conservative denylist, no record su incertezza, private mode, regression gate. | Privacy/Platform |
| Fine-tuning prematuro consuma tempo. | Media | Alto | Team propone training prima di dataset. | No fine-tuning fino a gate; dictionary/post-processing prima. | ML |
| MAS aumenta latenza/costo e peggiora UX. | Media | Medio | Prompt P95 >15s o utenti saltano preview. | Pipeline P0; MAS feature-flagged P2. | AI Architect |
| Prompt engine altera troppo l'intento. | Media | Alto | Unsupported additions >5% minor o any critical. | Provenance, preview, critic, assumptions visible. | AI/Product |
| Context capture spaventa utenti. | Alta | Alto | Permission drop-off o feedback negativo. | Opt-in granulare, no screen recording P0, source matrix, privacy dashboard. | UX/Privacy |
| Cloud/BYOK rompe promessa local-first. | Media | Alto | Utenti confondono BYOK con no-cloud. | Cloud Mode naming, provider cards, local-only default. | Product/Privacy |
| Licenze modelli non redistribuibili. | Media | Alto | Model BOM non approvato. | Download on-demand da fonte consentita o sostituzione modello. | Legal/ML |
| Battery drain su laptop. | Media | Medio | Thermal/battery complaints in beta. | Auto mode, profili leggeri, unload idle, telemetry locale opt-in. | ML/Platform |
| Packaging/notarization rallenta beta. | Media | Medio | Gatekeeper/TCC issue in spike. | Portare signing/notarization a Technical Spike. | Platform |
| Pricing non difendibile. | Media | Alto | Conversion <25% paid intent. | Founder lifetime, Power value proof, de-scope commodity claims. | GTM |
| Support burden alto. | Media | Medio | >15% beta users aprono ticket permission/insertion. | Onboarding migliore, diagnostics redacted, known issues. | Support/Product |

## 18. Alternative Valutate

- Opzione A: Cloud-only ASR come Wispr Flow.
  - Pro: qualita' controllabile, aggiornamenti centralizzati, minore complessita' device.
  - Contro: costi inference, privacy piu' debole, confronto diretto con competitor grandi.

- Opzione B: Local-only radicale senza BYOK/cloud.
  - Pro: privacy forte, costi bassi, differenziazione.
  - Contro: qualita' prompt variabile se non si usa un LLM forte.

- Opzione C: Local-first con Cloud Mode/BYOK opzionale P1.
  - Pro: privacy default, flessibilita', futura monetizzazione.
  - Contro: architettura e compliance piu' complesse.

- Opzione D: Fine-tuning ASR immediato.
  - Pro: possibile differenziazione su jargon e accenti.
  - Contro: serve dataset pulito, consenso, evaluation e rischio spreco.

- Opzione E: MAS completo nel MVP.
  - Pro: storytelling potente, output potenzialmente migliore su task complessi.
  - Contro: latenza, costo, opacita', instabilita'.

Motivo scelta finale: Opzione C, ma con P0 local-first reale e Cloud Mode rimandato a P1. Il valore P0 deve essere provato con Codex/Generic Coding Agent Brief, non con promessa generica di prompt perfetto.

## 19. Open Questions

1. [Alta] Lo stack ASR P0 sara' WhisperKit o whisper.cpp su macOS dopo spike?
2. [Alta] Supportiamo Intel Mac nel P1 o rimane fuori fino a prova commerciale?
3. [Alta] Quale modello default su M1 8GB: base/small quantizzato o large-v3-turbo solo da M2/M3?
4. [Alta] P0 deve essere bilingue IT/EN da subito o English-first con IT/code-switching come beta gate?
5. [Media] Quale nome prodotto usare: VoiceBrief, IntentVoice, PromptVoice, altro?
6. [Media] Quale soglia di edit severity definisce "modifiche minori" per prompt accepted?
7. [Media] Quali app entrano nella P0 matrix ufficiale: Slack e Gmail sono Must o P1?
8. [Media] Pricing founder lifetime va offerto pubblicamente o solo beta cohort?
9. [Bassa] Browser extension dedicata per Gmail/Google Docs va in P2 o P3?

## 20. Quality Gate Finale

| Gate | Stato v0.2 | Note |
| --- | --- | --- |
| Ogni obiettivo ha almeno una metrica con target numerico | Pass | Metriche piu' granulari aggiunte. |
| Ogni requisito funzionale ha acceptance criteria testabile | Pass condizionato | Alcune soglie finali dipendono dal Technical Spike. |
| Scope e non-obiettivi non sono in conflitto | Pass | "Everywhere" rimosso; P0/P1/P2 chiariti. |
| Rischi ad alto impatto hanno mitigazione, trigger e owner | Pass | Aggiunti trigger e contingency. |
| Esiste una strategia di rollout e rollback | Pass | Aggiunte durate, RACI e rollback drill. |
| Assunzioni e incertezze sono esplicite | Pass | Open questions ridotte e priorizzate. |
| Privacy/compliance e' gateabile | Pass condizionato | Serve produrre Model BOM, data-flow diagram, Terms/Privacy prima di beta pubblica. |
| Evaluation harness e' definito | Pass condizionato | Specificato; va implementato come prerequisito Alpha. |

Verdetto: il PRD v0.2 e' molto piu' vicino a execution-ready, ma resta un "Pass condizionato". I blocchi da chiudere prima di scrivere codice di prodotto esterno sono: ASR stack spike, insertion matrix, Model BOM, privacy data-flow, evaluation harness e decisione lingua/hardware P0.

## Fonti Principali

- OpenAI Whisper: https://github.com/openai/whisper
- whisper.cpp: https://github.com/ggml-org/whisper.cpp
- faster-whisper: https://github.com/SYSTRAN/faster-whisper
- NVIDIA Parakeet unified: https://huggingface.co/nvidia/parakeet-unified-en-0.6b
- NVIDIA Open Model License: https://www.nvidia.com/en-us/agreements/enterprise-software/nvidia-open-model-license/
- OpenAI speech-to-text: https://platform.openai.com/docs/guides/speech-to-text
- OpenAI API data controls: https://developers.openai.com/api/docs/guides/your-data
- Anthropic API data retention: https://platform.claude.com/docs/en/manage-claude/api-and-data-retention
- Google Gemini API data logging: https://ai.google.dev/gemini-api/docs/logs-policy
- Anthropic Claude prompting: https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices
- Gemini prompt design: https://ai.google.dev/gemini-api/docs/prompting-strategies
- Wispr Flow docs: https://docs.wisprflow.ai/articles/2772472373-what-is-flow
- Wispr Flow plans: https://docs.wisprflow.ai/articles/9559327591-flow-plans-and-what-s-included
- Superwhisper Pro pricing: https://superwhisper.com/docs/get-started/sw-pro
- AirTypes: https://airtypes.com/
- Dictop: https://dictop.com/
- Voibe pricing: https://www.getvoibe.com/pricing/
- Apple AXIsProcessTrustedWithOptions: https://developer.apple.com/documentation/applicationservices/1459186-axisprocesstrustedwithoptions
- Apple Input Monitoring: https://support.apple.com/en-euro/guide/mac-help/mchl4cedafb6/mac
- Electron globalShortcut reference, utile come confronto non scelto per P0: https://www.electronjs.org/docs/latest/api/global-shortcut
