# AGENTS.md — Contesto Agentico Principale · *Nyx & Sol: Echi nel Tempo*

## 1. Identità del Progetto
- **Titolo**: *Nyx & Sol: Echi nel Tempo* — puzzle-platformer 3D diorama dual-era (1956 *Sol* ↔ 2056 *Nyx*) in **Godot 4.3**.
- **Target**: Desktop PC (`forward_plus` Vulkan), Android APK (`gl_compatibility` / GLES3, `arm64-v8a`), Web Demo GitHub Pages (`gl_compatibility` / WebGL2, single-thread WASM).
- **Root Godot**: `godot/` (scena principale `res://scenes/Main.tscn`, branch principale `main`).
- **Lingua**: UI di gioco, commenti e documentazione in **italiano** (azioni in-game: `Zampa`, `Salta`, `Epoca`, `Stanza 1–4`).

## 2. Mappa del Repository
| Percorso | Ruolo reale |
|---|---|
| `godot/project.godot` | Config progetto, autoload (`GameState`, `AudioEngine`, `NetworkCoop`), azioni input, rendering |
| `godot/export_presets.cfg` | 4 preset ufficiali: `Web` (`../dist/index.html`), `Linux/Ubuntu`, `Windows Desktop`, `Android` |
| `godot/scenes/Main.tscn` | Scena radice (`world_controller.gd`, camera FOV 28°, luce ortogonale, `HudLayer`) |
| `godot/scripts/autoload/` | `game_state.gd`, `audio_engine.gd`, `network_coop.gd` |
| `godot/scripts/` | `world_controller.gd`, `hud_controller.gd`, `dailies_director.gd`, `botany_kit.gd` (botanica procedurale 3D) |
| `godot/scripts/actors/` | `cat_controller.gd` (Sol/Nyx, fisica, animazioni, manti e forma spettrale) |
| `godot/scripts/ui/` | `touch_controls.gd` (stick flottante + pulsanti mobile/tablet) |
| `godot/scripts/core/` | `puzzle_logic.gd`, `climbable_surface.gd`, `high_perch.gd`, `ambient_interactables.gd`, `audio_synth.gd`, `mesh_kit.gd`, `model_kit.gd`, `scenery_kit.gd`, `post_apoc_kit.gd`, `proc_textures.gd` |
| `godot/scripts/rooms/` | `room_base.gd`, `era_props.gd`, `room1_parlor.gd`, `room2_study.gd`, `room3_kitchen.gd`, `room4_music.gd` |
| `godot/shaders/` | 18 shader `.gdshader` (superfici diorama, `botany_foliage`, manti, finestre, god-rays, overlay 2D) |
| `godot/assets/` | `models/cat.glb`, `models/furniture/`, `models/polyhaven/`, `textures/polyhaven/` |
| `godot/web/` | `pages_shell.html` (shell HTML Web/Pages + banner errore/audio), `shell.html` |
| `.github/workflows/build-godot.yml` | CI unificata: export 4 piattaforme, screenshot nativi, video dailies, GitHub Release, deploy Pages |
| `scripts/` & `server.ts` | `lint-godot.mjs` (`npm run lint`), `build-web.mjs` (`npm run build`), `server.ts` (Express preview porta 3000) |

## 3. Documentazione Modulare (Carica Solo Ciò Che Serve)
Non leggere tutti i file a tappeto: carica **solo** il modulo pertinente al task corrente.

| Se il task riguarda... | Leggi prima |
|---|---|
| **Direzione artistica, shader congelati, palette 1956/2056, `ruin_kit/`, `RuinTransforms` (OBBLIGATORIO)** | `docs/ART_BIBLE.md` |
| Autoload, salvataggi, input, CLI capture/dailies, CI/CD, export, Web/Android | `docs/context/architecture.md` |
| Direzione artistica 1956/2056, shader, uniform, materiali, luci, camera, modelli/texture | `docs/context/art-and-rendering.md` |
| Core loop, movement feel, 4 stanze, catene enigmi, ricordi, titolo/epilogo, audio/aptica | `docs/context/game-design.md` |
| Bug ricorrenti Godot 4.3, GLES3/WebGL2, Lavapipe CI, audio/Web/Android | `docs/context/gotchas.md` |
| Stato attuale, sistemi consolidati, fragilità aperte, checklist pre-commit | `docs/context/project-state.md` |

## 4. Guardrail Tecnici Rigidi (NON VIOLARE)
1. **GDScript Godot 4.3**:
   - Mai usare `has_shader_parameter()` (non esiste in Godot 4.3).
   - Mai impostare `.cast_shadow` su un `Material` (esiste solo su `GeometryInstance3D` / `MeshInstance3D`).
   - Tipizzare sempre `: Material` per variabili che ricevono `StandardMaterial3D` o `ShaderMaterial`.
   - Mai usare `:=` su valori da `Dictionary.get(...)` o proprietà `Variant` senza cast/tipo esplicito (causa errore di type inference in Godot 4.3).
2. **Rendering Cross-Platform (`forward_plus` + `gl_compatibility` GLES3/WebGL2)**:
   - Valori colore RGB di luci, materiali e uniform shader `<= 1.0` (evita clipping/bloom bruciato su GLES3/WebGL2).
   - Preferire sempre `CPUParticles3D` o quad/mesh animati a CPU; **niente `GPUParticles3D`** (compatibilità Android/WebGL2/Lavapipe).
   - Overlay 2D (`cinematic_grade.gdshader`, `era_transition.gdshader`, `vignette.gdshader`): sempre `mouse_filter = Control.MOUSE_FILTER_IGNORE` e **mai `hint_screen_texture`** (incompatibile/costoso su GLES3 mobile/web).
   - Trasferimento texture/UV: quando si converte uno `StandardMaterial3D` in `stylized_diorama.gdshader`, passare da `MeshKit.stylized_from_standard()` / `SceneryKit.apply_stylized_palette()` preservando `albedo_texture` e `uv1_scale`.
3. **Audio & Web/Android**:
   - Sintesi audio procedurale **pre-calcolata in memoria** dentro `AudioStreamWAV` (`FORMAT_16_BITS`, `22050 Hz` mono) con cache in `AudioEngine`: zero sintesi real-time per-frame su Android/Web.
   - Export Web single-thread (`variant/thread_support=false`) senza `SharedArrayBuffer` / COOP-COEP così GitHub Pages funziona out-of-the-box.
   - Non rompere `server.ts`, `scripts/build-web.mjs` (patch `loadFetch` chunked WASM) o `godot/web/pages_shell.html` salvo richiesta esplicita.
4. **CI & Automazione**:
   - Preservare i flag CLI `--capture-native-screenshots` e `--capture-dailies-video` (saltano titolo, salvataggi, tutorial, touch overlay e guardano la determinismo di cattura).
   - Non modificare `.github/workflows/build-godot.yml` se il task non riguarda CI/export.
   - Ogni modifica ai file in `godot/` va verificata con `npm run lint` (`scripts/lint-godot.mjs`).

## 5. Protocollo Obbligatorio di Auto-Aggiornamento del Contesto
Alla fine di **ogni task che modifica il progetto**, prima di consegnare, verifica se hai introdotto cambiamenti strutturali e aggiorna **in-place** il solo file interessato:

| Modifica effettuata | File da aggiornare |
|---|---|
| Nuovi script, autoload, salvataggi, input, CLI, export preset, CI/CD | `docs/context/architecture.md` |
| Nuovi shader/uniform, modifiche a luci, camera, palette, pipeline o kit 3D | `docs/context/art-and-rendering.md` |
| Modifiche a enigmi, stanze, controlli, movimento, audio/aptica, UI/ricordi/epilogo | `docs/context/game-design.md` |
| Bug nuovo scoperto/risolto (Godot 4.3, GLES3, Web, Android, CI) | `docs/context/gotchas.md` |
| Feature completata, regressione chiusa o nuova fragilità individuata | `docs/context/project-state.md` |
| Nuovo percorso chiave o guardrail globale | `AGENTS.md` |

### Regole Anti-Bloat (Tassative)
- **Aggiorna in-place, non accodare mai**: sostituisci lo stato precedente invece di aggiungere sezioni storiche o changelog cronologici.
- **Tetto di dimensione**: `AGENTS.md` <= 180 righe; ogni file in `docs/context/` <= 220 righe; pointer (`CLAUDE.md`, `.github/copilot-instructions.md`) <= 15 righe.
- **Zero duplicazioni**: ogni regola vive in un solo file; gli altri file vi fanno riferimento per percorso.
- **Zero invenzioni**: ogni percorso, nodo, uniform, flag o stato documentato deve esistere realmente nel codice corrente.
