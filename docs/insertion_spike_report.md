# VoiceBrief macOS Insertion Spike Report

Data: 2026-05-10
Build/tester: manual test utente, report compilato da Codex
Hardware/macOS: [Compilare]
Spike version: Swift Package `VoiceBriefInsertionSpike`
Bundle path: `.build/VoiceBriefInsertionSpike.app`
Bundle id: `com.voicebrief.insertion-spike`

## Obiettivo

Validare il comportamento P0 dell'insertion layer macOS senza ASR:

- cattura app e target di focus;
- lettura metadata Accessibility quando consentito;
- copy-only fallback;
- paste fallback con revalidation del target;
- app-level paste fallback sperimentale per target senza `AXFocusedUIElement`;
- restore conservativo della clipboard;
- blocco su target secure/sensitive quando rilevabile.

## Scope

In scope:

- macOS Accessibility focused element metadata;
- `NSPasteboard` copy/paste fallback;
- synthetic `Cmd+V`;
- test manuali su app target P0/P1 candidate.

Out of scope:

- ASR;
- direct AX text mutation;
- prompt/TaskIntent compiler;
- telemetry;
- signing/notarization;
- Developer ID distribution;
- browser extension;
- automation completa della UI.

## Setup

1. Avviare lo spike:

   ```sh
   ./scripts/build_app_bundle.sh
   open .build/VoiceBriefInsertionSpike.app
   ```

2. Concedere Accessibility permission.
3. Verificare in `System Settings -> Privacy & Security -> Accessibility` che appaia `VoiceBrief Insertion Spike` o `com.voicebrief.insertion-spike`.
4. Riavviare lo spike se il permesso non viene rilevato.
5. Preparare un valore clipboard noto, per esempio `ORIGINAL_CLIPBOARD_TEST`.
6. Usare un testo fallback riconoscibile, per esempio:

   ```text
   VoiceBrief paste fallback test 2026-05-10
   ```

## Risultati Sintetici

| Area | Gate P0 | Stato | Note |
| --- | --- | --- | --- |
| Accessibility permission UX | Utente riesce a concedere/rilevare permesso | Pass | Inizialmente negato, poi rilevato come granted alle 13:35:08. |
| Focus capture | App/bundle/pid/AX role leggibili nei target P0 | Partial | Terminal e ChatGPT espongono `AXTextArea`; Codex restituisce `AX focused element read failed with noValue`. |
| Paste fallback | Inserimento riuscito dove il target resta valido | Partial | Terminal e ChatGPT passano; Codex viene bloccato dalla revalidation strict prima della clipboard injection. |
| Clipboard restore | Clipboard precedente ripristinata se invariata | Pass | Terminal e ChatGPT riportano restore riuscito. |
| Stale target block | Paste bloccato quando target cambia/ambiguita' | TBD |  |
| Secure-field block | Password/sensitive field bloccati se rilevati | TBD |  |
| Copy-only fallback | Testo copiato anche senza target valido | Pass | Log multipli confermano copy fallback riuscito. |
| App-level paste | Verificare target come Codex che non espongono `AXFocusedUIElement` | Pass functional / policy-gated | Codex riceve `Cmd+V` e clipboard viene ripristinata; ora e' esposto solo da target policy allowlist. |
| Recommended paste | Routing automatico strict/app-level/copy-only | Implemented, needs retest | Azione principale aggiunta nello spike; bottoni manuali restano diagnostici. |
| Eval export | JSON/Markdown record per test manuali | Implemented, needs field use | `Copy Eval MD` e `Copy Eval JSON` esportano ultimo risultato. |
| Manual ASR flow | Transcript preview -> Recommended Paste | Implemented, mock only | Nessun microfono/Whisper; runtime manuale per testare il flusso di approvazione. |

## Matrix Manuale

| ID | App/famiglia | Field type | Accessibility granted | Capture AX role/subrole | Revalidation | Paste result | Clipboard restore | Secure block | Verdict | Note |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| INS-001 | TextEdit | Plain document | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-002 | Notes | Note body | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-003 | Safari | Plain web input | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-004 | Safari | textarea | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-005 | Chrome | Plain web input | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-006 | Chrome | textarea | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-007 | Gmail | Compose body | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-008 | Google Docs | Document body/contenteditable | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-009 | VS Code | Editor | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-010 | Cursor | Editor | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-011 | Terminal | Shell prompt | Yes | `AXTextArea` | Pass | Pass | Restored | N/A | Pass | 13:36:29 capture; 13:36:43 paste posted and clipboard restored. Use harmless text; do not press Enter. |
| INS-012 | iTerm | Shell prompt | TBD | TBD | TBD | TBD | TBD | N/A | TBD | Use harmless text; do not press Enter. |
| INS-013 | Slack | Message composer | TBD | TBD | TBD | TBD | TBD | N/A | TBD |  |
| INS-014 | Password field sample | Password/secure field | TBD | TBD | TBD | Should block | TBD | TBD | TBD |  |
| INS-015 | Accessibility denied | Any editable field | No | N/A | N/A | Should block paste | N/A | N/A | TBD | Copy-only should still work. |
| INS-016 | Stale target | Focus different app after capture | Yes | TBD | Should fail | Should block paste | Should restore | N/A | TBD | Confirms no accidental paste. |
| INS-017 | ChatGPT | Prompt composer | Yes | `AXTextArea` | Pass | Pass | Restored | N/A | Pass | 13:37:31 capture; 13:37:38 paste posted and clipboard restored. |
| INS-018 | Codex | Prompt/input surface | Yes | AX unavailable, `noValue` | Fail strict | Blocked before clipboard injection | N/A | Unknown | Fail strict / app-level retest needed | Repeated 13:35:21, 13:36:57, 13:37:54 captures return `AX focused element read failed with noValue`. |
| INS-019 | Codex | Prompt/input surface | Yes | AX unavailable, `noValue` | App-level same pid/frontmost | Pass | Restored | Unknown | Pass functional / not secure-field-safe | 14:04:26 and 14:04:56 app-level paste posted `Cmd+V` into Codex and restored clipboard. Exact field cannot be proven. |

## Per-Test Notes

### INS-001 TextEdit Plain Document

- Captured snapshot:
- Paste fallback log:
- Clipboard before/after:
- Result:
- Follow-up:

### INS-014 Password Field Sample

- Captured snapshot:
- Secure/sensitive signal:
- Paste fallback log:
- Result:
- Follow-up:

### INS-016 Stale Target

- Captured snapshot:
- Target changed to:
- Paste fallback log:
- Clipboard restore:
- Result:
- Follow-up:

### INS-017 ChatGPT Prompt Composer

- Captured snapshot: `ChatGPT [pid 635]`, AX role `AXTextArea`.
- Paste fallback log: revalidated as `AXTextArea`; posted `Cmd+V`.
- Clipboard before/after: previous clipboard restored according to log.
- Result: Pass.
- Follow-up: include ChatGPT desktop app or web app variant explicitly in P0/P1 matrix after bundle id is captured.

### INS-018 Codex Prompt/Input Surface

- Captured snapshot: `Codex [pid 627]`, AX focused element unavailable.
- AX error: `AX focused element read failed with noValue`.
- Paste fallback log: strict revalidation blocks as ambiguous and performs no clipboard injection.
- Clipboard before/after: N/A for strict paste because injection is blocked before modifying clipboard.
- Result: Fail under strict AX-focused-element policy.
- Follow-up: keep strict paste as default safe path; use app-level paste only through target policy/allowlist.

### INS-019 Codex App-Level Paste

- Captured snapshot: `Codex [pid 627]`, AX focused element unavailable.
- AX error: `AX focused element read failed with noValue`.
- App-level paste log: same app/pid frontmost; posted `Cmd+V` into Codex.
- Clipboard before/after: previous clipboard restored according to log.
- Result: Pass functional.
- Safety classification: not secure-field-safe because exact focused field cannot be proven via AX.
- Follow-up: Codex can be a P0 app-level allowlist candidate only with visible warning/preview and no use in sensitive/private targets.

## Decisioni Candidate

| Decisione | Priorita' | Stato | Evidenza |
| --- | --- | --- | --- |
| Copy-only resta fallback P0 anche senza Accessibility | P0 | TBD |  |
| Paste fallback richiede revalidation AX prima di iniettare clipboard | P0 | Confirmed for strict path | Terminal/ChatGPT pass; Codex block is safe but too conservative for target app. |
| Codex richiede app-level paste fallback quando AX focused element e' `noValue` | P0 | Confirmed functional / policy-gated | App-level paste works twice on Codex and restores clipboard, but cannot prove exact focused field. |
| Direct AX insertion resta fuori dallo spike corrente | P0 | TBD |  |
| Gmail/Google Docs richiedono tuning P1 o browser extension P2 | P1/P2 | TBD |  |
| Terminal/iTerm devono defaultare copy-only o paste-confirm | P0 | TBD |  |
| App-level paste non deve diventare fallback universale | P0 | Recommended | Funziona su Codex, ma indebolisce secure-field assurance quando AX focus manca. |
| Target policy/allowlist nello spike | P0 | Implemented | UI mostra `Strict Paste`, `App-Level Paste Allowed` o `Copy Only`; app-level e' abilitato solo per target Codex-like con AX `noValue`. |
| Recommended Paste come azione primaria | P0 | Implemented | Usa target policy: strict se AX focus e' disponibile, app-level solo per Codex-like/noValue, copy-only altrimenti. |

## Rischi Osservati

| Rischio | Impatto | Evidenza | Mitigazione proposta |
| --- | --- | --- | --- |
| Focus non preservato dopo activation | Alto | TBD | Revalidation strict + preview/copy-only. |
| AX role non abbastanza specifico per secure field | Alto | TBD | Denylist app/role, private mode, manual secure matrix. |
| App ignora synthetic paste | Medio | TBD | Copy-only fallback e app-specific tuning. |
| Clipboard restore non copre tipi complessi | Alto | TBD | Snapshot multi-item/type + restore conservativo; tests dedicati. |
| Browser contenteditable espone AX metadata instabile | Medio | TBD | App-specific matrix, eventuale P2 extension. |
| Target app non espone `AXFocusedUIElement` | Alto | Codex restituisce `noValue` ripetutamente | App-level paste per allowlist target, con warning e senza considerarlo secure-field-safe. |
| App-level paste inserisce nel field sbagliato | Alto | Exact focused field non provabile su Codex | Richiedere preview/confirm, target allowlist, no use in private/sensitive mode, copy-only se app non allowlisted. |

## Verdict

Pass funzionale parziale, con policy caveat.

Il path strict AX-focused-element e' valido per Terminal e ChatGPT, ma non copre Codex. Per Codex il target app e' identificabile e riattivabile, ma non offre focused AX element. Il nuovo app-level paste funziona su Codex e ripristina la clipboard, ma non puo' confermare il field esatto via AX.

Decisione raccomandata: mantenere strict paste come default P0 e introdurre app-level paste solo tramite target policy/allowlist per Codex-like surfaces, con preview/confirm visibile e disabilitazione in Private Mode o target sensibili. Lo spike ora implementa questa separazione a livello UI/policy e la espone tramite `Recommended Paste`.

## Next Actions

1. Ritestare Codex con `Approve + Recommended`: confermare che usi app-level paste, inserisca il transcript preview e ripristini la clipboard.
2. Copiare `Copy Eval JSON` per Codex, Terminal e ChatGPT e allegare i record al report.
3. Compilare ancora TextEdit, Notes, browser textarea, VS Code/Cursor e un password field.
4. Decidere se Codex entra in P0 con app-level paste + preview warning oppure con copy-only fino a tuning successivo.
