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

Comandi utili:
- Creare branch: `git checkout -b feature/brief-taskintent`
- Eseguire l'app (spike): aprire Xcode o usare `swift run` se il package fornisce un eseguibile.

Documentazione e automazioni:
- CI: [/.github/workflows/ci.yml](.github/workflows/ci.yml#L1) esegue build e test su macOS.
- Docs: [/.github/workflows/docs.yml](.github/workflows/docs.yml#L1) genera API docs (jazzy).

Runbook agenti (sintesi):
- I profili agenti sono in `agents/` e includono prompt e checklist. Usa `agents/ONBOARDING.md` per istruzioni su come collegare un servizio LLM se necessario.
