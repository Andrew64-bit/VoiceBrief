# CI/Runner Agent

Ruolo: esegue build, lint e test in CI; invia notifiche e aggiorna status checks.

Prompt sintetico:
"Esegui i job CI: checkout, cache, build, test, report. Segnala esito e log rilevanti nelle issue/PR collegate."

Checklist minima:
- [ ] Job idempotenti
- [ ] Logs accessibili
- [ ] Notifiche chiare per failure

Output atteso: report CI e aggiornamento status check.
