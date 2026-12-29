# Architettura Tecnica & CI/CD — *Nyx & Sol*

## 1. Albero Scena & Autoload (`godot/project.godot`, `godot/scenes/Main.tscn`)
- **Scena principale**: `res://scenes/Main.tscn` (root `Main` con `godot/scripts/world_controller.gd`).
- **Nodi statici in `Main.tscn`**: `WorldEnvironment`, `SunMoonLight` (`DirectionalLight3D`), `FillLight` (disattivata a runtime), `DioramaCamera` (`Camera3D`, FOV 28°), `RoomsRoot`, `CatsRoot`, `VfxRoot`, `HudLayer` (`CanvasLayer` layer 12 con `godot/scripts/hud_controller.gd`).
- **Layer UI dinamici creati a runtime** (tutti gli overlay VFX con `Control.MOUSE_FILTER_IGNORE`):
  - `grade_layer` (layer 0): `ColorRect` con `res://shaders/cinematic_grade.gdshader`.
  - `era_layer` (layer 8): `ColorRect` con `res://shaders/era_transition.gdshader`.
  - `TouchControls` (layer 20, `godot/scripts/ui/touch_controls.gd`): nascosto su desktop finché non arriva `InputEventScreenTouch`; sempre nascosto in modalità capture/dailies.

### Autoload Singleton (`godot/project.godot`)
| Autoload | Script | Responsabilità |
|---|---|---|
| `GameState` | `godot/scripts/autoload/game_state.gd` | Stanza corrente (`room1`–`room4`), epoca (`active_cat`: `"sol"`/`"nyx"`), `timeline_blend`, stato enigmi (`room_state`), ricordi (`memories_collected`), `InputMode`, `RunMode`, persistenza JSON |
| `AudioEngine` | `godot/scripts/autoload/audio_engine.gd` | Motore audio procedurale su `AudioStreamWAV` pre-calcolati (`AudioSynth`), pool `SFX`/`Piano`, crossfade `Ambience`, morfing acustico d'epoca, sblocco Web, aptica Android |
| `NetworkCoop` | `godot/scripts/autoload/network_coop.gd` | Coop LAN/UDP nativa via `ENetMultiplayerPeer` (porta `24565`, Host = Sol 1956 autorevole su enigmi, Guest = Nyx 2056) |

## 2. Script Core & Stanze
- **Controller di mondo**: `godot/scripts/world_controller.gd` coordina caricamento stanze, dual rendering (`forward_plus` vs `gl_compatibility`), input attivo, collisioni, interazioni, hint diegetico a 36s, ricordi, transizioni epoca, epilogo e cattura screenshot.
- **Attori**: `godot/scripts/actors/cat_controller.gd` gestisce entrambi i gatti (`Cat_SOL`, `Cat_NYX`), caricamento `res://assets/models/cat.glb` (con fallback procedurale), fisica custom su piattaforme/collider della stanza e forma spettrale del compagno.
- **Stanze & Cat Sandbox**: `godot/scripts/rooms/room_base.gd` (classe base `RoomBase`: luci calde/lunari con supporto `user_dim`, ombre di contatto, nebbia/polvere/spore, `EraProps`, `AmbientInteractables`, registro `InteractiveProp`, puzzle signifiers) estesa da `room1_parlor.gd`, `room2_study.gd`, `room3_kitchen.gd`, `room4_music.gd`. `godot/scripts/interactive_prop.gd` (`class_name InteractiveProp`) gestisce in modo leggero e deterministico tutti i prop interattivi delle 4 stanze (6 archetipi fisici/sonori senza `RigidBody3D`).
- **Logica pura enigmi**: `godot/scripts/core/puzzle_logic.gd` definisce `ROOM_ORDER`, `create_initial_room_state()`, `get_nearby_target()`, `apply_interaction()` e `get_hint_target()`.
- **Automazione video**: `godot/scripts/dailies_director.gd` pilota i 18s deterministici in `--capture-dailies-video`.

## 3. Sistema di Salvataggio (`GameState`)
- **Percorso**: `user://save_nyx_sol.json` (`version: 2`), con fallback di lettura legacy da `user://save.json`.
- **Campi salvati**: `version`, `room_index`, `active_cat`, `room_state`, `memories`, `audio_muted`, `hint_shown_rooms`, `reduce_camera_motion`, `game_completed`, `saved_at`.
- **Sicurezza**: salvataggio **automatico** su cambio stanza, enigma applicato, ricordo raccolto, fine gioco e preferenze; completamente **disabilitato** in `--capture-native-screenshots` e `--capture-dailies-video`; tollerante a IndexedDB bloccato in navigazione privata Web (`FileAccess.open` null-safe).
- **Flusso**: il titolo mostra `Continua` (Stanza N) solo se esiste un salvataggio con progresso (`room_index > 0` o stato/ricordi non vuoti); `Nuova Partita` azzera il progresso preservando `audio_muted` e `reduce_camera_motion`.

## 4. Sistema di Input Ibrido
- **Azioni in `godot/project.godot`**: `move_left` (`A`/←/Stick/DPad), `move_right` (`D`/→), `move_forward` (`W`/↑), `move_back` (`S`/↓), `jump` (`Space`/Joy A), `sprint` (`Shift`/Joy R1), `meow` (`Zampa`: `E`/`F`/`Enter`/Joy X), `switch_era` (`Epoca`: `Tab`/`Q`/`Ctrl`/Joy Y/L1/R1), `pause` (`Esc`/Start). Scorciatoie HUD in `hud_controller.gd`: `M` (Audio ON/OFF), `H` (legenda comandi).
- **Rilevamento dinamico**: `GameState.InputMode` (`KEYBOARD`, `GAMEPAD`, `TOUCH`) cambia automaticamente all'ultimo input reale e aggiorna i prompt diegetici; su mobile/tablet `TouchControls` espone stick flottante a sinistra e pulsanti `Zampa`, `Salta`, `Epoca` a destra (con `pulse_era_button()` sugli echi temporali).

## 5. Modalità CLI & Automazione
| Flag CLI | Gestito da | Comportamento |
|---|---|---|
| `--capture-native-screenshots` | `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Salta titolo/salvataggi/touch/audio, cattura 8 PNG 1920×1080 (`stanza_{1..4}_{sol_1956,nyx_2056}.png`) in `CAPTURE_OUTPUT_DIR` (`native-screenshots/`) ed esce con `quit(0)` |
| `--capture-dailies-video` | `dailies_director.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd` | Salta titolo/salvataggi/touch, recita uno showcase deterministico di 18s attraverso le 4 stanze con audio reale; pensato per `godot --write-movie ... --fixed-fps` |

## 6. Export Presets (`godot/export_presets.cfg`) & Tooling Locale
| Preset | Output | Note chiave |
|---|---|---|
| `Web` (`preset.0`) | `../dist/index.html` | `variant/thread_support=false` (single-thread WASM, zero COOP/COEP), shell `res://web/pages_shell.html`, canvas resize policy `2` |
| `Linux/Ubuntu` (`preset.1`) | `../builds/ubuntu/NyxAndSol.x86_64` | `embed_pck=true`, `s3tc_bptc=true` |
| `Windows Desktop` (`preset.2`) | `../builds/windows/NyxAndSol.exe` | `embed_pck=true` |
| `Android` (`preset.3`) | `../builds/android/NyxAndSol.apk` | `arm64-v8a`, `use_gradle_build=false`, package `com.nyxandsol.game`, `immersive_mode=true`, permessi `internet` + `vibrate` |

- **Tooling locale Node**:
  - `npm run lint` → `scripts/lint-godot.mjs` verifica tutti i path `res://`, le azioni `Input` vs `project.godot`, le chiavi `room_state` vs `create_initial_room_state()`, i preset export, il workflow CI e `server.ts`.
  - `npm run build` → `scripts/build-web.mjs` esporta Web single-thread in `dist/`, spezza `index.wasm` in chunk gzip da 1.5 MB (`dist/wasm-chunks/`), applica la patch `loadFetch` su `dist/index.js`, inlinea il manifest in `dist/index.html` e pre-comprime `.br`/`.gz`.
  - `server.ts` → Express su porta `3000` che serve `dist/` con content-negotiation `.br`/`.gz` e `/health`.

## 7. Pipeline CI/CD Parallela (`.github/workflows/build-godot.yml`)
- **Trigger**: push su `main` e `workflow_dispatch`, tutti i job su `ubuntu-latest` con azioni Node 24 (`checkout@v7`, `cache@v6`, `setup-java@v6`, `configure-pages@v6`, `upload-pages-artifact@v5`, `deploy-pages@v5`, `upload-artifact@v7`, `download-artifact@v8`).
- **Fan-out parallelo su 6 job di build/cattura** (cache separata: full binario+template per gli export, solo binario Godot ~40 MB per screenshot/video):
  - `export-web`: esporta Web Demo (`builds/web/` + `.nojekyll`), carica Pages artifact e `NyxAndSol-Web-Demo.zip`.
  - `deploy-pages` (`needs: export-web`, `concurrency: pages`): pubblica subito su GitHub Pages senza attendere Desktop, Android, screenshot o video.
  - `export-desktop`: esporta Ubuntu (`.tar.gz`) e Windows (`.zip`).
  - `export-android`: ripristina/genera debug keystore, imposta `version/code=${GITHUB_RUN_NUMBER}` ed esporta `NyxAndSol-Android.apk`.
  - `capture-screenshots`: cattura 8 screenshot nativi 1920×1080 via `xvfb-run` + Lavapipe (`forward_plus`) e compone `contact_sheet_4x2.png`.
  - `record-dailies` (`matrix`: `mobile` OpenGL3 20 fps bloccante + `pc` Vulkan Lavapipe 15 fps opzionale, in parallelo con `ffmpeg -preset fast`).
- **Job `release`** (`needs: [export-web, export-desktop, export-android, capture-screenshots, record-dailies]`, `concurrency: release-main` non-cancelling): scarica tutti gli `asset-*`, calcola il tag patch `vX.Y.Z` e pubblica la **GitHub Release**.
