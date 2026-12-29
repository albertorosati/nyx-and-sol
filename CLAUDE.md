# CLAUDE.md — Puntatore di Contesto (*Nyx & Sol*)

Prima di ispezionare o modificare il repository, leggi `AGENTS.md` nella root del progetto.

- `AGENTS.md` contiene la mappa del repository, i guardrail Godot 4.3 / Android / Web / CI e la tabella di caricamento on-demand dei moduli in `docs/context/`.
- Carica da `docs/context/` **solo** i file pertinenti al task corrente (`architecture.md`, `art-and-rendering.md`, `game-design.md`, `gotchas.md`, `project-state.md`).
- Alla chiusura di ogni task che introduce modifiche strutturali, applica il **Protocollo di Auto-Aggiornamento** definito nella Sezione 5 di `AGENTS.md` (aggiornamenti in-place, zero duplicazioni, rispetto dei limiti di righe).
