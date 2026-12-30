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
| `GameState` | `godot/scripts/autoload/game_state.gd` | Stanza corrente (`room1`–`room4`), `ROOM_SUBTITLES`, `ROOM_ROMANS`, epoca (`active_cat`), `timeline_blend`, `room_state`, `MEMORY_IDS` (8) + `MEMORY_CATALOG` + `LEGACY_MEMORY_MAP`, `mischief_count`, `haptics_enabled`, persistenza JSON |
| `AudioEngine` | `godot/scripts/autoload/audio_engine.gd` | Motore audio procedurale su `AudioStreamWAV` pre-calcolati (`AudioSynth`: incl. `build_music_layer()`, `build_soft_meow()`, `build_echo_mrrp()`, `build_epilogue_phrase()`, `build_shutter_click()`), pool `SFX`/`Piano`, `AudioEffectLimiter` difensivo su `Master`, riverbero `SFX` adattivo per epoca (`1956`: `size 0.22 / damp 0.72 / wet 0.12` ↔ `2056`: `size 0.58 / damp 0.42 / wet 0.28`), micro-pitch jitter `±4%` (`0.96..1.04`) sul foley ripetuto, crossfade `Ambience`, musica dual-era sincronizzata (`MusicPast1956`/`MusicFuture2056`, duetto `trigger_sintonia_duet()`), morfing d'epoca, pre-warm Web, aptica Android + Gamepad |
| `NetworkCoop` | `godot/scripts/autoload/network_coop.gd` | Coop LAN/UDP nativa via `ENetMultiplayerPeer` (porta `24565`, Host = Sol 1956 autorevole su enigmi, Guest = Nyx 2056) |

## 2. Script Core & Stanze
- **Controller di mondo**: `godot/scripts/world_controller.gd` coordina caricamento stanze, staging vivo del titolo (`_apply_title_live_staging`, `title_play_requested`, planata camera `1.1s`), dual rendering (`forward_plus` vs `gl_compatibility`), input attivo (`_unhandled_input` per tap sul gatto e pan/zoom vincolato in Osserva), anti-occlusione felina (`update_occlusion()`), **Sintonia tra i Secoli** (`_update_sintonia_tra_i_secoli()`), segnali `loud_sound_emitted`, badge contestuali ristretti a enigmi attivi e Ricordi vicini, scie d'eco `1956 → 2056`, guida Gatto-Eco (`35s`/`30s`), 8 ricordi, epilogo con `rain_calm` e cattura screenshot/verifica.
- **UI & Shader di Finestra**: `godot/scripts/hud_controller.gd` gestisce titolo diegetico safe-area, `_chapter_overlay`, modalità **Osserva la casa / Cartolina** (`observe_mode_changed`, `P`, cornice `Pura`/`Cartolina`, scatto PNG con flash/otturatore e download Web `JavaScriptBridge.download_buffer` o `user://postcards/`), pausa cozy-noir (incl. toggle `Vibrazione: ON/OFF`), card finale e `show_ambient_whisper()`. `godot/shaders/window_glass.gdshader` espone `rain_calm` per placare la pioggia nell'epilogo.
- **Attori**: `godot/scripts/actors/cat_controller.gd` gestisce `Cat_SOL`/`Cat_NYX`, caricamento `res://assets/models/sol.glb` / `nyx.glb` (wrapper `rotation.y = PI`, fallback `cat.glb`/procedurale) con `AnimationTree` (11 azioni, crossfade `0.12–0.22s`, `Head` look-at additivo post-`advance(dt)`, collare Sol su `BoneAttachment3D`), fisica custom, `resolve_era_unstuck()` (con uscita verso l'interno su mobili a muro), silhouette anti-occlusione Fresnel (`update_occlusion()`), posa Sintonia (`set_sintonia_pose()`), linguaggio del corpo autonomo e forma spettrale sempre dritta (`rotation.x/z = 0`).
- **Stanze & Cat Sandbox**: `godot/scripts/rooms/room_base.gd` (`RoomBase`: luci, `EraProps`, `AmbientInteractables`, `InteractiveProp`, `loud_sound_emitted`, `find_feline_interest_target()`, puzzle signifiers) estesa da `room1_parlor.gd`–`room4_music.gd`. `godot/scripts/interactive_prop.gd` (`InteractiveProp`) gestisce prop a catena (`MassTier`), `prop_loud_sound`, `is_near_surface_edge()` e clamp dentro i muri senza `RigidBody3D`.
- **Logica pura enigmi**: `godot/scripts/core/puzzle_logic.gd` definisce `ROOM_ORDER`, `create_initial_room_state()`, `find_proximity_interactable()`, `find_context_prompt()`, `apply_interaction()` e `get_next_required_step()`.
- **Automazione video, banco di prova & audit**: `godot/scripts/dailies_director.gd` pilota i 18s deterministici in `--capture-dailies-video`; `godot/scripts/tools/workbench_runner.gd` gestisce `--capture-workbench` / `--capture-workbench-props` (vedi `docs/context/models-pipeline.md`); `godot/scripts/tools/playthrough_verifier.gd` (`PlaythroughVerifier`) esegue l'audit automatico end-to-end `--verify-playthrough`.

## 3. Sistema di Salvataggio (`GameState`)
- **Percorso**: `user://save_nyx_sol.json` (`version: 3`), con fallback di lettura legacy da `user://save.json` e migrazione automatica `LEGACY_MEMORY_MAP` (4 ID vecchi → 8 nuovi).
- **Campi salvati**: `version`, `room_index`, `active_cat`, `room_state`, `memories`, `mischief_count`, `audio_muted`, `haptics_enabled`, `hint_shown_rooms`, `reduce_camera_motion`, `game_completed`, `room_prop_traces`, `room_fossil_prints`, `room_box_traces`, `room4_piano_echo_notes`, `saved_at`.
- **Sicurezza**: salvataggio **automatico** su cambio stanza, enigma applicato, ricordo raccolto, fine gioco e preferenze; completamente **disabilitato** in `--capture-native-screenshots`, `--capture-dailies-video`, `--capture-workbench` e `--verify-playthrough`; tollerante a IndexedDB bloccato in navigazione privata Web (`FileAccess.open` null-safe).
- **Flusso**: il titolo mostra `Continua` (Stanza N) solo se esiste un salvataggio con progresso (`room_index > 0` o stato/ricordi non vuoti); `Gioca` / `Stanze` avviano o selezionano direttamente la stanza.

## 4. Sistema di Input Ibrido
- **Azioni in `godot/project.godot`**: `move_left` (`A`/←/Stick/DPad), `move_right` (`D`/→), `move_forward` (`W`/↑), `move_back` (`S`/↓), `jump` (`Space`/Joy A), `sprint` (`Shift`/Joy R1), `meow` (`Zampa`: `E`/`F`/`Enter`/Joy X), `cat_call` (`Miao`: `C`/`V`/Joy Y), `switch_era` (`Epoca`: `Tab`/`Q`/`Ctrl`/Joy B/L1/R1), `pause` (`Esc`/Start). Scorciatoie HUD in `hud_controller.gd`: `P` (Osserva la casa), `M` (Audio ON/OFF), `H` (legenda comandi).
- **Rilevamento dinamico**: `GameState.InputMode` (`KEYBOARD`, `GAMEPAD`, `TOUCH`) cambia automaticamente all'ultimo input reale e aggiorna i prompt/legenda; su mobile/tablet `TouchControls` espone stick semi-flottante con clamp safe-area e pulsanti `Zampa`, `Salta`, `Epoca`, `Miao` con glifi vettoriali `_ActionGlyph`, `scale 0.92`, bagliore, `pulse_era_button(single_beat)` e nascondimento automatico in modalità Osserva.

## 5. Modalità CLI & Automazione
| Flag CLI | Gestito da | Comportamento |
|---|---|---|
| `--capture-native-screenshots` | `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Salta titolo/salvataggi/touch/audio, cattura 8 PNG 1920×1080 (`stanza_{1..4}_{sol_1956,nyx_2056}.png`) in `CAPTURE_OUTPUT_DIR` (`native-screenshots/`) ed esce con `quit(0)` |
| `--capture-dailies-video` | `dailies_director.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd` | Salta titolo/salvataggi/touch, recita uno showcase deterministico di 18s attraverso le 4 stanze con audio reale; pensato per `godot --write-movie ... --fixed-fps` |
| `--capture-workbench` | `workbench_runner.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Salta stanza/titolo/salvataggi/touch/audio, apre studio grigio-caldo con luce a 3 punti, mostra Sol nelle 5 pose chiave (`idle`, `walk`, `jump`, `pounce_charge`, `curl_rest`) + Nyx/Nyx-eco, salva `workbench_preview.png` ed esce con `quit(0)` |
| `--verify-playthrough` | `playthrough_verifier.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Audit automatico headless/GLES3 end-to-end su `room1`–`room4` in entrambe le epoche: mesh/luci, `resolve_era_unstuck()`, 11 step enigmi + piattaforme dinamiche, 8 Ricordi, sblocco porte ed Epilogo finale (`quit(0)` PASS / `quit(1)` FAIL) |

## 6. Export Presets (`godot/export_presets.cfg`) & Tooling Locale
| Preset | Output | Note chiave |
|---|---|---|
| `Web` (`preset.0`) | `../dist/index.html` | `variant/thread_support=false` (single-thread WASM, zero COOP/COEP), shell `res://web/pages_shell.html`, canvas resize policy `2` |
| `Linux/Ubuntu` (`preset.1`) | `../builds/ubuntu/NyxAndSol.x86_64` | `embed_pck=true`, `s3tc_bptc=true` |
| `Windows Desktop` (`preset.2`) | `../builds/windows/NyxAndSol.exe` | `embed_pck=true` |
| `Android` (`preset.3`) | `../builds/android/NyxAndSol.apk` | `arm64-v8a`, `use_gradle_build=false`, package `com.nyxandsol.game`, `immersive_mode=true`, permessi `internet` + `vibrate` |

- **Tooling locale Node**:
  - `npm run lint` → `scripts/lint-godot.mjs` verifica tutti i path `res://`, le azioni `Input` vs `project.godot`, le chiavi `room_state` vs `create_initial_room_state()`, i preset export, il workflow CI e `server.ts`.
  - `npm run build` → `scripts/build-web.mjs` esporta Web single-thread in `dist/`, spezza `index.wasm` e `index.pck` in chunk gzip da 1.0 MB (`dist/wasm-chunks/`, `dist/pck-chunks/`), applica la patch `loadFetch` su `dist/index.js` (`__loadChunkedWasm` / `__loadChunkedPck`), inlinea entrambi i manifest in `dist/index.html` e pre-comprime `index.js` (`.br`/`.gz`) più fallback `.gz` per `.wasm`/`.pck`.
  - `server.ts` → Express su porta `3000` che serve `dist/` (`Accept-Ranges: bytes` per binari/chunk, `no-store` per HTML/manifest, `.br`/`.gz` per `index.js`) e `/health`.

## 7. Pipeline CI/CD Parallela (`.github/workflows/build-godot.yml`)
- **Trigger**: push su `main` e `workflow_dispatch`, tutti i job su `ubuntu-latest` con azioni Node 24 (`checkout@v7`, `cache@v6`, `setup-java@v6`, `configure-pages@v6`, `upload-pages-artifact@v5`, `deploy-pages@v5`, `upload-artifact@v7`, `download-artifact@v8`).
- **Fan-out parallelo su 4 job di build/cattura** (cache separata: full binario+template per gli export, solo binario Godot ~40 MB per video):
  - `export-web`: esporta Web Demo (`builds/web/` + `.nojekyll`), carica Pages artifact e `NyxAndSol-Web-Demo.zip`.
  - `deploy-pages` (`needs: export-web`, `concurrency: pages`): pubblica subito su GitHub Pages senza attendere Desktop, Android o video.
  - `export-desktop`: esporta Ubuntu (`.tar.gz`) e Windows (`.zip`).
  - `export-android`: ripristina/genera debug keystore, imposta `version/code=${GITHUB_RUN_NUMBER}` ed esporta `NyxAndSol-Android.apk`.
  - `record-dailies`: registra solo il video PC (`NyxAndSol-Dailies-PC.mp4`, Vulkan Lavapipe `forward_plus`, 15 fps, 290 frame, `timeout: 480`, opzionale/non bloccante, con log esplicito di `capture_rc` e stato `raw.avi` e codifica `ffmpeg -preset fast`).
- **Job `release`** (`needs: [export-web, export-desktop, export-android, record-dailies]`, `concurrency: release-main` non-cancelling): scarica tutti gli `asset-*`, calcola il tag patch `vX.Y.Z` e pubblica la **GitHub Release**.
