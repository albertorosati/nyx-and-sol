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

## Keystore Android persistente per CI
Per usare sempre la stessa firma nelle APK aggiornabili, crea una volta un keystore:

```bash
keytool -genkeypair -v \
  -keystore nyx-sol-debug.keystore \
  -alias androiddebugkey \
  -keypass android \
  -storepass android \
  -dname "CN=Nyx And Sol" \
  -validity 10000 \
  -deststoretype pkcs12
base64 -w0 nyx-sol-debug.keystore > nyx-sol-debug.keystore.b64
```

Inserisci il contenuto di `nyx-sol-debug.keystore.b64` nel secret GitHub
`ANDROID_DEBUG_KEYSTORE_B64`. Il workflow decodifica il keystore e usa la stessa
firma per ogni APK; senza secret usa un keystore locale temporaneo e logga un avviso.

## Architettura pensata per il Vibe Coding
- `scripts/autoload/game_state.gd` — Stato globale delle 4 stanze, flag degli enigmi e progressione.
- `scripts/autoload/audio_engine.gd` — Motore audio/musicale procedurale acustico (`AudioStreamGenerator`) + note del pianoforte + foley superfici.
- `scripts/autoload/network_coop.gd` — Sincronizzazione multiplayer nativa `ENetMultiplayerPeer`.
- `scripts/actors/cat_controller.gd` — Fisica felina, modello `cat.glb`, shader fantasma spettrale e interazioni spontanee.
- `scripts/rooms/room1_parlor.gd` … `room4_music.gd` — I 4 diorami completi con geometria, materiali invecchiabili e collider sincronizzati.
