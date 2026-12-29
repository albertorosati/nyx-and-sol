# Stato del Progetto & Checklist Pre-Commit — *Nyx & Sol*

## 1. Snapshot dei Sistemi Consolidati
- **4 stanze complete e giocabili end-to-end**: `room1_parlor.gd` (Il Salotto), `room2_study.gd` (Lo Studio), `room3_kitchen.gd` (La Cucina), `room4_music.gd` (La Sala da Musica), con modelli procedurali + GLB (`cat.glb`, `furniture/`, `polyhaven/`), animazioni fisiche degli enigmi e porte d'uscita animate.
- **Rendering dual-era rifinito (`forward_plus` + `gl_compatibility`)**: `stylized_diorama.gdshader` con pareti verticali sempre leggibili in 1956 (carta da parati + boiserie + flicker fuoco `±8%`) e 2056 (`#162235–#243652` + riflessi finestra/funghi), parquet procedurale a tavole larghe con roughness per tavola (Stanze 1, 2, 4), vegetazione 2056 scultorea Catmull-Rom (Stanze 1 e 3), pioggia diagonale fuori finestra e brezza tende solo nel 2056, ombre ortogonali pulite (`SHADOW_ORTHOGONAL`), god-rays analitici e spegnimento completo delle luci 1956 nel 2056.
- **Game feel & interazioni feline**: coyote time + jump buffer (`0.12s`), squash & stretch elastico, `Zampa` con priorità enigma → prop spingibile → spot felino → miagolio, risonanza Nyx↔Sol, hint diegetico dopo `36s`, 4 ricordi opzionali (`memory_room1..4`).
- **Sound design procedurale & aptica**: sintesi `AudioStreamWAV` pre-calcolata zero-crackle (`AudioSynth` + `AudioEngine`), Time-Shift setoso `< 700 Hz` senza statica, foley fisico in primo piano rispetto a soffio/fusa leggeri, 18 tasti pianoforte suonabili, foley per superficie, toggle `Audio: ON/OFF` persistente, aptica Android calibrata (`8–50ms`).
- **Release-ready UX**: titolo vivo 3D, reset immediato dei sottotitoli al cambio stanza (`clear_ambient_whisper`), salvataggio persistente `user://save_nyx_sol.json` (v2, safe su Web), epilogo in-engine "Incontro dei due secoli", controlli ibridi tastiera/gamepad/touch con stick flottante.
- **CI/CD unificata su `main` (`.github/workflows/build-godot.yml`)**: build Ubuntu/Windows/Web/Android, 8 screenshot nativi + `contact_sheet_4x2.png`, video dailies 18s (Mobile GLES3 + PC Vulkan), Release automatica `vX.Y.Z` e deploy GitHub Pages single-thread (azioni aggiornate a Node 24).

## 2. Fragilità Aperte & Debito Tecnico Reale (Rilevato nel Codice)
- **Nessuna validazione GDScript statica in locale**: `npm run lint` (`scripts/lint-godot.mjs`) valida `res://`, azioni `Input` e chiavi `room_state`, ma senza binary `godot` nel container gli errori di sintassi/tipi GDScript emergono solo in GitHub Actions (durante `--import` / `--capture-*`).
- **Chiavi legacy in `room3` (`game_state.gd` / `puzzle_logic.gd`)**: in `create_initial_room_state()` e `apply_interaction()` esistono ancora chiavi inutilizzate del vecchio enigma cucina (`kitchen_latch_opened`, `kitchen_jar1_dropped`, `kitchen_jar2_dropped`, `has_kitchen_key`, `kitchen_window_unlock`) accanto alla catena attiva a 2 passi (`kitchen_seeds_jar` → `kitchen_pantry_crank`). Sono innocue ma vanno tenute presenti o ripulite solo con migrazione salvataggi sicura.
- **Coop ENet solo backend/LAN (`network_coop.gd`)**: il codice `ENetMultiplayerPeer` (porta `24565`) è presente come autoload ma il flusso UI attuale è focalizzato su single-player `LOCAL`, e l'export Web non supporta socket UDP ENet.
- **Micro-dettagli non bloccanti individuati**:
  - `godot/scripts/autoload/audio_engine.gd:87` legge `gs.get("current_room_id")` (mentre `GameState` espone `get_room_id()`): ricade in modo sicuro su `"room1"` all'avvio finché `room_changed` non imposta la stanza esatta.
  - `godot/scripts/world_controller.gd:156-157` contiene una riga duplicata innocua `rect.mouse_filter = Control.MOUSE_FILTER_IGNORE`.
  - `godot/scripts/core/ambient_interactables.gd` invia il parametro `"progress"` a `meow_ripple.gdshader` che oggi espone solo `ring_color`, `softness`, `alpha` (ignorato senza errori da Godot 4, ma l'animazione del raggio avviene già tramite `mi.scale`).

## 3. Checklist Rapida Pre-Commit
- [ ] **Nessuna regressione Godot 4.3**: zero `has_shader_parameter()`, zero `.cast_shadow` su `Material`, nessun `:=` non tipizzato su `Dictionary.get()`, RGB `<= 1.0`, zero `GPUParticles3D`, zero `hint_screen_texture`.
- [ ] **Overlay & Input**: ogni `ColorRect`/`Control` puramente visivo ha `mouse_filter = Control.MOUSE_FILTER_IGNORE`; nuove azioni `Input` dichiarate in `godot/project.godot`.
- [ ] **Compatibilità CLI CI**: le modifiche non introducono pop-up, salvataggi o blocchi in `--capture-native-screenshots` e `--capture-dailies-video`.
- [ ] **Verifica locale**: eseguito `npm run lint` (`scripts/lint-godot.mjs` → `0 errors`) e, se impattato il Web wrapper, verificato il build locale.
- [ ] **Contesto agentico aggiornato**: se la modifica cambia architettura, shader/rendering, game design, gotchas o stato del progetto, aggiornato **in-place** il solo file interessato in `AGENTS.md` / `docs/context/*.md` rispettando i tetti di righe.
