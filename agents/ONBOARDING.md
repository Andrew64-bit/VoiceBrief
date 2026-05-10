# Onboarding Agents: runbook e uso pratico

Questo runbook spiega come usare i profili agenti presenti nella cartella `agents/`, come abilitare il workflow del Coordinatore e come collegare un servizio LLM esterno.

1) Scopo
- Rendere ripetibile l'onboarding: i profili definiscono prompt e checklist per ogni agente.

2) Segreti richiesti in GitHub Actions
- `GITHUB_TOKEN`: fornito automaticamente da Actions.
- `AGENT_API_URL`: (opzionale) endpoint HTTP che espone un servizio LLM o agent orchestration.
- `AGENT_API_KEY`: (opzionale) chiave per l'API dell'agent.

3) Coordinatore (workflow)
- Il workflow `/.github/workflows/coordinator.yml` si attiva quando viene aperta o etichettata un'issue.
- Richiede i segreti sopra; se `AGENT_API_URL` non è impostato, lo script userà un fallback semplice.

4) Eseguire localmente
- Per provare lo script `scripts/coordinator_invoke.py` localmente:

```bash
export GITHUB_REPOSITORY="<owner/repo>"
export ISSUE_NUMBER=1
export GITHUB_TOKEN="<token>"
# Optional
export AGENT_API_URL="https://your-agent.example/llm"
export AGENT_API_KEY="<key>"
python3 scripts/coordinator_invoke.py
```

5) Collegare un LLM/Agent
- L'`AGENT_API_URL` deve accettare POST JSON {"prompt":"..."} e rispondere con JSON {"owner":"...","priority":"...","artifacts":[],"comment":"..."}.
- Se preferisci usare OpenAI, puoi creare un small proxy service that maps the simple POST to the OpenAI API and returns the expected JSON.

6) Esempi di utilizzo agenti
- Vedi `agents/` per i profili di ogni agente (prompt e checklist). Usa questi testi come input per il tuo servizio LLM.

7) Next steps consigliati
- Aggiungere validazione della risposta agent (schema JSON) nello script.
- Implementare retries e logging centralizzato.
