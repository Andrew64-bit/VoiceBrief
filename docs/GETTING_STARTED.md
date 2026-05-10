# Getting Started

Prerequisiti:
- macOS (Apple Silicon preferito)
- Swift 5.7+ (SwiftPM)

Build e test:

```bash
# dalla cartella del progetto
swift build
swift test
```

Prototipo registrazione (FR-001):

Questo repository include un prototipo macOS minimale che sfrutta una status bar app e registra audio locale.

Per eseguire il prototipo (macOS):

```bash
# compila ed esegui l'app di prova (richiede GUI per NSApplication loop)
swift run -c debug VoiceBriefInsertionSpike
```

La hotkey registrata è `Cmd+Shift+Space` e alterna start/stop della registrazione. Il file di output viene scritto in `/tmp/voicebrief_recording.caf`.

Nota: al primo avvio verrà richiesta l'autorizzazione al Microfono; concedila in System Settings -> Privacy & Security -> Microphone.

Fallback e comportamento quando il microfono è negato
- Se il permesso Microphone è negato, l'app usa un fallback "copy-only": invece di registrare, copia un transcript placeholder nella clipboard. Questo permette di testare il flusso senza permessi audio e preservare la sicurezza.

Installare un ASR locale (opzionale)
-- Per usare il trascrittore locale basato su `whisper` (openai/whisper) installa:

```bash
# raccomandato: set up virtualenv
python3 -m venv .venv
source .venv/bin/activate
pip install -U openai-whisper
brew install ffmpeg
```

Il Transcriber cercherà la CLI `whisper` in PATH e la userà se disponibile. Se non trovata, userà il comportamento di fallback simulato.




Comandi utili:
- Creare branch: `git checkout -b feature/brief-taskintent`
- Eseguire l'app (spike): aprire Xcode o usare `swift run` se il package fornisce un eseguibile.

Documentazione e automazioni:
- CI: [/.github/workflows/ci.yml](.github/workflows/ci.yml#L1) esegue build e test su macOS.
- Docs: [/.github/workflows/docs.yml](.github/workflows/docs.yml#L1) genera API docs (jazzy).

Runbook agenti (sintesi):
- I profili agenti sono in `agents/` e includono prompt e checklist. Usa `agents/ONBOARDING.md` per istruzioni su come collegare un servizio LLM se necessario.
