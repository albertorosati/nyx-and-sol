# Nyx & Sol — Progetto Godot 4.3+ (GDScript)

Porting completo di **Nyx & Sol: Echi nel Tempo** in **Godot 4.3+** con **GDScript puro** e architettura *code-first*, pensata per evolvere il gioco con facilità tramite *vibe coding* con Gemini.

## Come aprirlo
1. Installa **Godot 4.3** (o superiore, versione Standard — non serve .NET/C#).
2. Apri il Project Manager di Godot → **Importa** → seleziona `godot/project.godot`.
3. Premi **F5** per avviare subito il gioco.

## Comandi
- **WASD / Frecce**: Movimento felino
- **Shift**: Corsa
- **Spazio**: Salto
- **Q**: Miagolio (emette un'onda visiva attraverso le epoche)
- **Tab**: Cambio epoca istantaneo locale (**Sol · 1956** ↔ **Nyx · 2056**)
- **Zero tasto E**: Tutte le interazioni avvengono fisicamente (camminando contro l'oggetto, atterrandoci vicino o restando un attimo accanto a corde/nappe per graffiarle).

## Co-op a 2 Giocatori (LAN / IP)
- **Host (Sol · 1956)**: Dal menu iniziale clicca *Co-op (Host / Unisciti)* → *Ospita partita*.
- **Guest (Nyx · 2056)**: Inserisci l'IP dell'host (o `127.0.0.1` per testare due finestre sullo stesso PC) → *Unisciti*.

## Architettura pensata per il Vibe Coding
- `scripts/autoload/game_state.gd` — Stato globale delle 4 stanze, flag degli enigmi e progressione.
- `scripts/autoload/audio_engine.gd` — Motore audio/musicale procedurale acustico (`AudioStreamGenerator`) + note del pianoforte + foley superfici.
- `scripts/autoload/network_coop.gd` — Sincronizzazione multiplayer nativa `ENetMultiplayerPeer`.
- `scripts/actors/cat_controller.gd` — Fisica felina, modello `cat.glb`, shader fantasma spettrale e interazioni spontanee.
- `scripts/rooms/room1_parlor.gd` … `room4_music.gd` — I 4 diorami completi con geometria, materiali invecchiabili e collider sincronizzati.
