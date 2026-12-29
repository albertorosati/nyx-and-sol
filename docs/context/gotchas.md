# Catalogo Gotchas — Godot 4.3 · Android GLES3 · WebGL2 · CI

Ogni voce segue il formato **Sintomo → Causa → Regola** ed è derivata da problemi reali del progetto.

## 1. GDScript & Tipizzazione Stretta (Godot 4.3)
- **Crash runtime `Invalid call. Nonexistent function 'has_shader_parameter'`** → `ShaderMaterial` in Godot 4.3 non espone `has_shader_parameter()`. → **Regola**: verificare il tipo con `if mat is ShaderMaterial:` e chiamare direttamente `set_shader_parameter(...)` (che ignora senza crash gli uniform assenti) oppure controllare l'API dello shader.
- **Errore `Invalid set index 'cast_shadow' on base 'Material'`** → `.cast_shadow` è una proprietà di `GeometryInstance3D` / `MeshInstance3D`, non di `Material`. → **Regola**: impostare sempre `mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF` sul nodo mesh.
- **Errore di type inference con `:=` su `Dictionary` / ternari materiali** → `dict.get(...)` restituisce `Variant` e un ternario tra `StandardMaterial3D` e `ShaderMaterial` fallisce l'inferenza stretta in Godot 4.3. → **Regola**: tipizzare esplicitamente (`var m: Material = ...`, `var x: float = float(d.get("k", 0.0))`).
- **`AudioEngine` / `GameState` non validati dal lint Node** → `scripts/lint-godot.mjs` controlla path `res://`, azioni `Input` e chiavi `room_state`, ma non esegue il parser GDScript completo. → **Regola**: ricontrollare manualmente firme, cast e proprietà chiamate sugli autoload prima del push.

## 2. Rendering Cross-Platform (`forward_plus` vs `gl_compatibility`)
- **Muri neri e pavimento blu piatto nel 2056** → Su `gl_compatibility` senza SSAO/GI, la luce lunare direzionale colpisce forte il pavimento orizzontale ma lascia in ombra quasi nera le pareti verticali. → **Regola**: preservare il bilanciamento in `stylized_diorama.gdshader` (`is_floor`, `floor_night_tint`, `shadow_ground_*`/`shadow_sky_*`, leggibilità pareti) e mantenere i valori RGB di luci/albedo `<= 1.0`.
- **Lampade 1956 ancora accese a bassa intensità nel 2056** → Applicare `clampf(...)` dopo la moltiplicazione per `warm_f`, o sommare flicker fuori dal fattore d'epoca, impedisce alle luci calde di scendere a `0.0`. → **Regola**: in `RoomBase.update_room()`, moltiplicare sempre per `warm_f` **dopo** il flicker e spegnere `wl.visible = e > 0.005`.
- **Texture o `uv1_scale` persi dopo la stilizzazione** → Sostituire `material_override` con uno `ShaderMaterial` senza copiare i parametri originali di `StandardMaterial3D` appiattisce parquet, carta da parati e quadri. → **Regola**: passare sempre da `MeshKit.stylized_from_standard()` e `SceneryKit.apply_stylized_palette()`, e aggiornare le texture dinamiche tramite `MeshKit.set_surface_albedo_tex()`.
- **Crash o schermi neri su Android/WebGL2 da shader/particelle** → `GPUParticles3D` e `hint_screen_texture` su `CanvasItem` falliscono o degradano su molti driver GLES3/WebGL2 e su Mesa Lavapipe. → **Regola**: usare solo `CPUParticles3D` o quad gestiti a CPU; mai usare `hint_screen_texture` negli overlay 2D (`cinematic_grade`, `era_transition`, `vignette`).
- **Ombre tremolanti o tagliate sul diorama** → Le ombre a cascata PSSM producono shimmer su camere fisse/isometriche. → **Regola**: mantenere `SunMoonLight` in `SHADOW_ORTHOGONAL` con `directional_shadow_max_distance = 22.0`.

## 3. UI, Touch & Input
- **Overlay 2D che bloccano click/touch o lo stick mobile** → Un `ColorRect` o `Control` full-screen con `mouse_filter` di default (`STOP`) intercetta gli eventi del gioco e di `TouchControls`. → **Regola**: impostare sempre `mouse_filter = Control.MOUSE_FILTER_IGNORE` su ogni overlay decorativo/grade/transizione/feedback non interattivo.
- **Touch controls visibili su Desktop o negli screenshot CI** → Mostrare i controlli virtuali all'avvio sporca la vista PC e i render CI. → **Regola**: lasciare `TouchControls` nascosto finché non arriva un `InputEventScreenTouch` (o su Android) e disabilitarlo del tutto con `--capture-native-screenshots` e `--capture-dailies-video`.

## 4. Audio, Web & Android
- **Audio gracchiante/crackle su Android o Web** → Generare audio procedurale in tempo reale tramite `AudioStreamGenerator` soffre di buffer underrun su Web single-thread e CPU mobile. → **Regola**: sintetizzare i campioni una volta sola in `AudioStreamWAV` (`FORMAT_16_BITS`, `22050 Hz` mono) dentro `AudioSynth` con cache in `AudioEngine`.
- **Audio muto su Web fino al click** → I browser bloccano l'AudioContext prima di una gesture utente. → **Regola**: preservare `AudioEngine.ensure_audio_started()` sul primo input e il banner/hook in `godot/web/pages_shell.html`.
- **GitHub Pages fallisce con errore `SharedArrayBuffer`** → L'export Web multi-thread di Godot richiede header COOP/COEP non configurabili su GitHub Pages statico. → **Regola**: mantenere `variant/thread_support=false` nel preset `Web` di `godot/export_presets.cfg`.
- **Proxy/Cloud Run tronca `index.wasm` in locale** → File WASM grandi possono superare i limiti di payload in preview. → **Regola**: non alterare la patch `loadFetch` + chunking 1.5 MB (`wasm-chunks/`) in `scripts/build-web.mjs` né il routing `.br`/`.gz` in `server.ts`.
- **Errore firma/upgrade APK Android tra build** → Generare un keystore nuovo a ogni run impedisce l'aggiornamento dell'APK sul telefono. → **Regola**: preservare il ripristino di `ANDROID_DEBUG_KEYSTORE_B64` e `version/code=${GITHUB_RUN_NUMBER}` nel workflow CI.

## 5. CI, Screenshot Nativi & Video Dailies
- **Titolo, tutorial o salvataggi sporcano screenshot/video CI** → L'avvio normale mostra la schermata titolo e legge `user://save_nyx_sol.json`. → **Regola**: controllare sempre `--capture-native-screenshots` e `--capture-dailies-video` per bypassare titolo, salvataggi, touch UI e (negli screenshot) audio/ring di prossimità.
- **Warning/errori azioni GitHub deprecate su Node 20** → Le vecchie major (`checkout@v4`, `setup-java@v4`, `cache@v4`) generano deprecation warning sui runner Node 24. → **Regola**: mantenere le azioni in `.github/workflows/build-godot.yml` sulle major compatibili Node 24 (`checkout@v7`, `cache@v6`, `setup-java@v6`, `configure-pages@v6`, `upload-pages-artifact@v5`, `deploy-pages@v5`).
