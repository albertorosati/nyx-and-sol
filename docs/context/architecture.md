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
| `GameState` | `godot/scripts/autoload/game_state.gd` | Stanza corrente (`room1`–`room4`), `ROOM_SUBTITLES`, `ROOM_ROMANS`, epoca (`active_cat`), `timeline_blend`, `room_state`, `MEMORY_IDS` (8) + `MEMORY_CATALOG` + `LEGACY_MEMORY_MAP`, `mischief_count`, `haptics_enabled`, `film_grain_enabled`, persistenza JSON |
| `AudioEngine` | `godot/scripts/autoload/audio_engine.gd` | Motore audio procedurale su `AudioStreamWAV` pre-calcolati (`AudioSynth`: incl. `build_music_layer()`, `build_soft_meow()`, `build_echo_mrrp()`, `build_epilogue_phrase()`, `build_shutter_click()`), pool `SFX`/`Piano`, `AudioEffectLimiter` su `Master`, volumi `master`/`music`/`ambience`/`sfx` (`apply_settings_volumes()`), `play_ui_preview()` / `play_achievement_chime()`, riverbero `SFX` adattivo per epoca, micro-pitch jitter `±4%`, musica dual-era (`trigger_sintonia_duet()`), aptica Android + Gamepad |
| `NetworkCoop` | `godot/scripts/autoload/network_coop.gd` | Coop LAN/UDP nativa via `ENetMultiplayerPeer` (porta `24565`, Host = Sol 1956 autorevole su enigmi, Guest = Nyx 2056) |
| `SettingsManager` | `godot/scripts/autoload/settings_manager.gd` | Impostazioni separate in `user://settings_nyx_sol.json`: Video Desktop (`window_mode`, `max_fps`, `vsync_enabled`, `graphics_quality`, `film_grain_enabled`), Audio 4 bus, remapping `InputMap` tastiera, Accessibilità (`language` IT/EN, `reduce_camera_motion`, `highlight_key_objects`, `haptics_enabled`, `subtitle_size`), soppressione CLI |
| `AchievementsManager` | `godot/scripts/autoload/achievements_manager.gd` | Diario **"Tracce di Zampa"** con 12 milestone Steam-ready (`achievements_unlocked` / `visited_boxes` opzionali in `save_nyx_sol.json`), hook astratto `_sync_platform_achievement(id)` per futuro GodotSteam, segnali `achievement_unlocked`/`achievements_updated` e soppressione CLI |

## 2. Script Core & Stanze
- **Controller di mondo**: `godot/scripts/world_controller.gd` coordina caricamento stanze, staging vivo del titolo, dual rendering (`forward_plus` vs `gl_compatibility`) con log `[RENDERER]` in capture/dailies e profili `SettingsManager.graphics_quality` (Low–Ultra), onda temporale 3D (`TimeRippleSphere` + `time_ripple.gdshader` + respiro FOV `+1.6°`), **pellicola opaca Filmic Lift 1D LUT** (`_ensure_filmic_lut()` su `Environment.adjustment_color_correction`), camera intima con sollevamento morbido in quota (`_high_cam_blend`, follow/ahead esponenziale, macro DoF), vetrina **Titoli di coda**, `_puzzle_focus_ring` controllato da `highlight_key_objects`, anti-occlusione felina, **Sintonia tra i Secoli**, trigger obiettivi, 8 ricordi, epilogo e modalità capture/verifica/steam-kit.
- **UI, Impostazioni, Obiettivi, Localizzazione & Glifi**: `godot/scripts/hud_controller.gd` gestisce titolo, pausa, **Diario Obiettivi** (`X/12`), **`SettingsPanel`** (`godot/scripts/ui/settings_panel.gd`: 4 schede `Video`/`Audio`/`Comandi`/`Accessibilità`, nasconde controlli solo-Desktop su Web/Android, `LB/RB`, `B/Esc`), **`AchievementsToast`** (`godot/scripts/ui/achievements_toast.gd`: slide-in `3.8s`, `MOUSE_FILTER_IGNORE`), navigazione 100% controller (`FOCUS_ALL` + bordi ottone `CN_FOCUS`), `Loc` (`godot/scripts/core/localization.gd`, IT/EN istantaneo) e `InputPromptGlyphs` (`godot/scripts/core/input_prompt_glyphs.gd`, auto-rilevamento `KEYBOARD_MOUSE`/`GAMEPAD_XBOX`/`GAMEPAD_PLAYSTATION`/`TOUCH` + lettura live `InputMap`), `ChapterOrnament` (`godot/scripts/ui/chapter_ornament.gd`), Titoli di coda, slot `Bocca` (chiavi/vinile/chiavetta/manovella), prompt `[A]`/`[Space]`/`[X]` e **Modalità Cartolina**.
- **Attori & Parkour verticale**: `godot/scripts/actors/cat_controller.gd` gestisce `Cat_SOL`/`Cat_NYX`, caricamento `res://assets/models/sol.glb` / `nyx.glb` (wrapper `rotation.y = PI`, fallback `cat.glb`/procedurale) con `AnimationTree` (11 azioni, crossfade `0.12–0.22s`, `Head` look-at additivo post-`advance(dt)`, collare Sol su `BoneAttachment3D`), fisica custom, `start_climb_surface()` / `start_perch_leap()` / `is_perch_leaping()`, `resolve_era_unstuck()`, rim-light modulato dalla finestra, luce di contorno dinamica 2056-only (`_local_light`, `light_specular = 0.0`), silhouette anti-occlusione Fresnel, posa Sintonia e forma spettrale sempre dritta.
- **Stanze, Verticalità & Cat Sandbox**: `godot/scripts/rooms/room_base.gd` (`RoomBase`: luci, `EraProps`, `AmbientInteractables`, `InteractiveProp`, registro `ClimbableSurface` / `HighPerch`, `find_climb_entry()`, `find_reachable_perch_link()`, `loud_sound_emitted`, `find_feline_interest_target()`, puzzle signifiers) estesa da `room1_parlor.gd`–`room4_music.gd`. `godot/scripts/core/climbable_surface.gd` (`ClimbableSurface`: verticali/rampe inclinate per `cloth`/`bark`/`wood`) e `godot/scripts/core/high_perch.gd` (`HighPerch`: salti parabolici direzionali tra mobili). `godot/scripts/interactive_prop.gd` gestisce prop a catena senza `RigidBody3D`.
- **Logica pura enigmi**: `godot/scripts/core/puzzle_logic.gd` definisce `ROOM_ORDER`, `create_initial_room_state()`, `find_proximity_interactable()`, `find_context_prompt()`, `apply_interaction()` e `get_next_required_step()`.
- **Automazione video, banco di prova & audit**: `godot/scripts/dailies_director.gd` pilota i `46.0s` deterministici in `--capture-dailies-video`; `godot/scripts/tools/workbench_runner.gd` gestisce `--capture-workbench` / `--capture-workbench-props`; `godot/scripts/tools/playthrough_verifier.gd` (`PlaythroughVerifier`) esegue `--verify-playthrough` (incluso `_verify_cat_parkour_and_verticality()`, guardia headless per `frame_post_draw`) e `--audit-materials` (`AntiPlasticPass.audit_room()`).

## 3. Sistema di Salvataggio (`GameState` + `SettingsManager`)
- **Progresso**: `user://save_nyx_sol.json` (`version: 3`), fallback legacy `user://save.json` + migrazione `LEGACY_MEMORY_MAP`. Campi: `version`, `room_index`, `active_cat`, `room_state`, `memories`, `mischief_count`, `audio_muted`, `haptics_enabled`, `film_grain_enabled`, `hint_shown_rooms`, `reduce_camera_motion`, `game_completed`, `room_prop_traces`, `room_fossil_prints`, `room_box_traces`, `room4_piano_echo_notes`, `achievements_unlocked` (opzionale), `visited_boxes` (opzionale), `saved_at`.
- **Preferenze**: `user://settings_nyx_sol.json` (separato dal progresso, resettabile senza perdere la partita) salvato da `SettingsManager`.
- **Sicurezza**: salvataggio **disabilitato** in `--capture-native-screenshots`, `--capture-dailies-video`, `--capture-workbench`, `--verify-playthrough`, `--audit-materials`, `--capture-steam-kit` e `--capture-stanza1`; null-safe su Web privato.

## 4. Sistema di Input Ibrido
- **Azioni in `godot/project.godot`**: `move_left` (`A`/←/Stick/DPad), `move_right` (`D`/→), `move_forward` (`W`/↑), `move_back` (`S`/↓), `jump` (`Space`/Joy A), `sprint` (`Shift`/Joy R1), `meow` (`Zampa`: `E`/`F`/`Enter`/Joy X), `cat_call` (`Miao`: `C`/`V`/Joy Y), `switch_era` (`Epoca`: `Tab`/`Q`/`Ctrl`/Joy B/L1/R1), `pause` (`Esc`/Start). Scorciatoie HUD: `P` (Osserva), `M` (Audio), `H` (Comandi).
- **Rilevamento dinamico & glifi**: `InputPromptGlyphs` rileva `KEYBOARD_MOUSE`, `GAMEPAD_XBOX`, `GAMEPAD_PLAYSTATION` (`DualSense`/`DualShock`/`PS4`/`PS5`/`Sony`) e `TOUCH`, aggiornando live hint onboarding, prompt in-world e scheda comandi con eventuali tasti rimappati da `SettingsManager`. Su mobile/tablet `TouchControls` espone stick semi-flottante e pulsanti touch.

## 5. Modalità CLI & Automazione
| Flag CLI | Gestito da | Comportamento |
|---|---|---|
| `--capture-native-screenshots` | `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Salta titolo/salvataggi/touch/audio, cattura 8 PNG 1920×1080 in `native-screenshots/` ed esce (`quit(0)`) |
| `--capture-dailies-video` | `dailies_director.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Salta titolo/salvataggi/touch, stampa `[RENDERER]`, recita showcase deterministico di `46.0s` con veli, 4 dolly-in ravvicinati (`+27%–32%`) e fade audio/video reale |
| `--capture-workbench` | `workbench_runner.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Studio grigio-caldo 5 pose Sol + Nyx/Nyx-eco, salva `workbench_preview.png` ed esce (`quit(0)`) |
| `--verify-playthrough` | `playthrough_verifier.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Audit automatico end-to-end su `room1`–`room4` incluso controllo `AntiPlasticPass` (`quit(0)` PASS / `quit(1)` FAIL) |
| `--audit-materials` | `playthrough_verifier.gd`, `anti_plastic_pass.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Verifica rapida 1956/2056 su tutte e 4 le stanze, gatti e luci (`light_specular == 0.0` su fill/bounce, disciplina opaca, HSV `<= 0.76`) |
| `--capture-steam-kit` | `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd`, `settings_manager.gd`, `achievements_manager.gd` | Esporta 6 PNG puliti 1920×1080 in `steam_kit/` (in `.gitignore`, override `STEAM_KIT_DIR`): 4 stanze, onda temporale a metà (`0.45`) e `06_capsule_clean.png`, poi `quit(0)` |
| `--capture-stanza1` | `godot/tools/capture_stanza1.gd`, `world_controller.gd`, `hud_controller.gd`, `game_state.gd`, `audio_engine.gd` | Avvia Stanza 1 dalla camera reale di gioco (HUD/audio/salvataggi disattivati) e salva `tmp/renders/stanza1_1956.png` e `tmp/renders/stanza1_2056.png`, poi `quit(0)` |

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
  - `record-dailies`: registra il video debug (`NyxAndSol-Dailies-PC.mp4`, `opengl3` / `gl_compatibility` su `llvmpipe`, `960×540` @ `20 fps`, `--quit-after 960`, `timeout 1200`, opzionale/non bloccante, con log esplicito di `capture_rc` e stato `raw.avi` e codifica `ffmpeg -preset medium -crf 21`).
- **Job `release`** (`needs: [export-web, export-desktop, export-android, record-dailies]`, `concurrency: release-main` non-cancelling): scarica tutti gli `asset-*`, calcola il tag patch `vX.Y.Z` e pubblica la **GitHub Release**.
