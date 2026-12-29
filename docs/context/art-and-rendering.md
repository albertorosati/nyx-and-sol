# Direzione Artistica, Shader & Rendering — *Nyx & Sol*

## 1. Estetica Dual-Era (Cozy-Noir 1956 vs Bioluminescenza Lunare 2056)
- **Diorama tagliato**: tutte le 4 stanze sono scatole architettoniche aperte verso la camera con bordi sezionati scuri unshaded `#0b0c10` (`Color(0.043, 0.047, 0.063)`) e cornice superiore discreta (`ForegroundFraming` in `world_controller.gd`).
- **1956 (*Sol*)**: interno caldo, accogliente, lampade/camino ambrati, polvere dorata nei fasci di luce pomeridiani, parquet/carta da parati/velluto intatti, ombre calde borgogna-ambra (`shadow_ground_past`, `shadow_sky_past`).
- **2056 (*Nyx*)**: rovine silenziose al chiaro di luna blu-argento, tutte le lampade 1956 **spente a 0.0**, vegetazione rampicante, funghi bioluminescenti teal, pozzanghere riflettenti, 3 veli rasoterra di nebbia (`GroundMist2056`), spore/cenere sospese (`CPUParticles3D`).

## 2. Pipeline Duale (`forward_plus` PC vs `gl_compatibility` Android/Web)
- **Rilevamento runtime** (`world_controller.gd`):
  `_is_desktop_forward = RenderingServer.get_rendering_device() != null and not OS.has_feature("android") and not OS.has_feature("web")`.
- **Desktop (`forward_plus`)**: abilita `ssao_enabled = true`, HDR `glow_enabled = true` (softlight calibrato) e `volumetric_fog_enabled` leggero.
- **Android / Web (`gl_compatibility` GLES3/WebGL2)**: disabilita SSAO, Glow e VolumetricFog per garantire 60 fps puliti; la parità visiva è affidata all'AO analitico di stanza in `stylized_diorama.gdshader`, alle ombre di contatto morbide (`MeshKit.contact_shadow`) e ai fasci di luce analitici (`light_shaft.gdshader`).
- **Tone mapping**: calibrato per mantenere tutti i colori RGB `<= 1.0` senza bruciature sul pavimento o sui muri.

## 3. Luci, Ombre & Camera
- **`SunMoonLight`** (`DirectionalLight3D` in `Main.tscn`): modalità `SHADOW_ORTHOGONAL` con `directional_shadow_max_distance = 22.0` per ombre nette e stabili su tutto il diorama senza artefatti di cascata.
- **`FillLight`**: disattivata a runtime; il riempimento d'ombra vive negli shader e nelle luci locali d'epoca (`RoomBase._add_warm_light`, `_add_warm_spot`, `_add_moon_light`, `_add_moon_spot`).
- **Spegnimento luci 1956 nel 2056, chiaroscuro Cucina & flicker fuoco** (`room_base.gd`, `room3_kitchen.gd`): il fattore `warm_f = clampf(1.0 - timeline_blend * 1.45, 0.0, 1.0)` moltiplica sempre l'energia **dopo** il clamp del flicker così le lampade si spengono rigorosamente a `0.0` (`visible = e > 0.005`). Le luci fuoco (`is_fire = true`, camino Stanza 1 e stufa Stanza 3) usano un tremolio lento organico `±8%`; in Stanza 3 (1956) le luci fill diffuse sono calibrate ~`-26%` per lasciare gli angoli in morbida penombra calda mentre risaltano brace ambrata della stufa e fascio finestra. Nel 2056 luci locali radenti a finestre (blu lunare) e funghi (smeraldo) evitano pareti spente.
- **Camera (`DioramaCamera`) & scala protagonisti**: `BASE_CAMERA_FOV = 28.0`, `KEEP_HEIGHT`; in gameplay (e in `--capture-dailies-video`) l'inquadratura è più intima del `~24%` (`cam_offset = Vector3(3.30, 5.85, 10.25)`) con **look-ahead morbido smorzato** lungo la direzione di moto (`0.60 / 0.56`, clampato ai margini `[-2.55, 2.55]` / `[-1.85, 1.95]`); titolo diorama (`Vector3(4.25, 7.55, 13.45)`) e `--capture-native-screenshots` (`Vector3(4.55, 8.45, 14.35)`) mantengono la veduta panoramica ampia, mentre l'epilogo stringe a `Vector3(2.85, 5.10, 9.15)`. I gatti sono scalati `+27%` (`CAT_SCALE_MULT = 1.27`, incluso il fallback procedurale `fb_root`) con anello di atterraggio luminoso in volo (`meow_ripple.gdshader`, `cast_shadow = OFF`). Sono ammessi solo micro-shake riassorbiti (`camera_shake_requested`), breve micro-focus cinematografico non bloccante `0.90s` (`-5.2%` FOV + `23%` blend look-target, disattivato con `reduce_camera_motion` o in `--capture-native-screenshots`) e impulso FOV `±1.2°` al cambio epoca.

## 4. Contratto Completo dei 19 Shader (`godot/shaders/`)

### Superficie Principale Diorama & Botanica
- **`stylized_diorama.gdshader`** (`spatial`, `diffuse_lambert`, `specular_schlick_ggx`): shader unico per muri, pavimenti, mobili e prop stilizzati.
  - **Uniforms (19)**: `albedo_texture`, `albedo_color`, `uv_scale`, `texture_strength`, `roughness_value` (`0.72–0.98`), `painterly_strength`, `timeline` (`0..1`), `is_floor`, `room_half_extents`, `rim_strength`, `rim_color_past`, `rim_color_future`, `floor_night_tint`, `shadow_ground_past`, `shadow_sky_past`, `shadow_ground_future`, `shadow_sky_future`, `shadow_floor_energy`, `hover_highlight`.
  - Calcola AO analitico dai bordi/angoli della stanza tramite `room_half_extents`, isola le pareti verticali (`abs(world_normal.y) < 0.45`) proteggendo i tagli diorama `#0b0c10` (`wall_surface_mask`) con pavimento cromatico pulito (carta da parati dipinta per stanza nel 1956: terracotta `#593a32`, salvia `#3e4a3d`, crema-ocra `#635542`, prugna-tabacco `#4f3d38`; blu-ardesia notturno `#1a283f–#354966` nel 2056), modula `ROUGHNESS` per singola tavola sul parquet a tavole larghe, e usa `void light()` con wrap morbido sui muri e `SPECULAR_AMOUNT`.
- **`botany_foliage.gdshader`** (`spatial`, `cull_disabled`, `depth_draw_opaque`): shader fogliame/felci/muschio GLES3-safe con `ALPHA_SCISSOR_THRESHOLD = 0.42`, brezza vertex ancorata alla base dello stelo (`1.0 - UV.y`), translucenza Fresnel controluce sui margini e pavimento ambientale moderato (`<= 0.08`). Uniforms: `albedo_texture`, `tint_color`, `translucency_tint`, `sway_strength`, `ambient_floor`, `roughness_val`.

### Personaggi & Forma Spettrale
- **`sol_coat.gdshader`**: `albedo_tex`, `has_albedo_tex`, `coat_tint`, `rim_color`, `eye_glow_color`, `rim_strength`, `rim_power`. Manto caldo fulvo con rim-light dorato e occhi ambrati leggibili.
- **`nyx_coat.gdshader`**: `albedo_tex`, `has_albedo_tex`, `spirit_deep`, `spirit_mid`, `rim_color`, `eye_glow_color`, `rim_strength`, `rim_power`, `spirit_alpha`. Manto blu-notte vellutato con rim-light lunare e occhi nitidi su pavimenti scuri 2056.
- **`echo_cat.gdshader`**: `echo_color`, `rim_color`, `center_alpha`, `rim_alpha`, `pulse_speed`, `pulse_amount`, `visibility_scale`. Shader etereo Fresnel dedicato al gatto-eco dell'altra epoca (`depth_draw_never` per eliminare auto-occlusione traslucida/sagoma schiacciata, centro ~`0.17` → bordi ~`0.65`, ambra calda per Sol-eco / perla-indaco per Nyx-eco, zero disco/ombra piatta a terra, abbinato a `5` particelle `CPUParticles3D` che salgono dalla silhouette).
- **`spectral_ghost.gdshader`**: `ghost_color`, `rim_power`, `base_alpha`, `pulse_speed`. Shader traslucido legacy di supporto per effetti spettrali ausiliari.

### Finestre, Atmosfera & Effetti 3D
| Shader | Uniform principali | Ruolo |
|---|---|---|
| `light_shaft.gdshader` | `shaft_color`, `peak_alpha`, `ray_density` | Fasci god-rays finestra (`unshaded`, `depth_draw_never`, `cull_disabled`) |
| `volumetric_beam.gdshader` | `beam_color`, `intensity`, `edge_softness`, `length_falloff`, `muntin_strength`, `noise_strength`, `flow_speed`, `is_shell` | Coni volumetrici con ombra dei montanti finestra (`blend_add`) |
| `window_glass.gdshader` | `timeline`, `brightness`, `show_moon`, `lightning_flash` | Vetro finestra vivo: rami sfocati mossi dal vento + coppia rara di uccelli ogni `18s` (1956); nuvole notturne alla deriva davanti alla luna, pioggia diagonale e doppio lampo blu-argento remoto `<= 0.96` (2056) |
| `window_glass_overlay.gdshader` | `timeline` | Riflesso/sporcizia sovrapposta al vetro |
| `window_world.gdshader` | `timeline`, `elapsed` | Sfondo esterno oltre il vetro (pomeriggio 1956 ↔ cielo notturno 2056) |
| `window_gobo.gdshader` | `timeline`, `elapsed`, `strength` | Proiezione morbida della griglia finestra sul pavimento |
| `lamp_halo.gdshader` | `halo_color`, `intensity`, `softness` | Alone caldo additivo attorno alle lampade 1956 |
| `ground_mist.gdshader` | `mist_color`, `peak_alpha`, `flow_dir`, `phase_offset` | 3 veli di nebbia rasoterra animati nel 2056 |
| `rain_puddle.gdshader` | `water_deep`, `water_reflect`, `reflect_dir`, `peak_alpha` | Pozzanghere riflettenti nel 2056 |
| `meow_ripple.gdshader` | `ring_color`, `softness`, `alpha` | Anelli suolo (miagolio, focus enigma, prossimità prop, gocce d'acqua) |

### Overlay 2D Schermo (zero `hint_screen_texture`, `MOUSE_FILTER_IGNORE`)
- **`cinematic_grade.gdshader`**: `timeline`, `grain_strength`, `paper_strength`, `vignette_strength` (grana analogica + vignetta su `grade_layer` layer 0).
- **`era_transition.gdshader`**: `tint_from`, `tint_to`, `alpha`, `wave` (onda radiale bidirezionale ambra↔indaco lunare `0.38s`, picco `~0.35`, zero flash accecanti, disattivata in `--capture-native-screenshots`, layer 8).
- **`vignette.gdshader`**: `strength`, `softness`, `tint`, `timeline`.

## 5. Trasferimento Texture/UV & Kit di Modellazione
- **Conversione materiali**: `SceneryKit.apply_stylized_palette()` (invocato in `world_controller.gd` subito dopo `build_room()`) attraversa la stanza e converte gli `StandardMaterial3D` eleggibili tramite `MeshKit.stylized_from_standard()`, copiando `albedo_texture`, `albedo_color`, `uv1_scale`, `roughness` e collegando gli `ageable_materials` via `MeshKit.link_ageable_shader()`.
- **Aggiornamento per-epoca**: `RoomBase.update_room()` aggiorna `MeshKit.apply_ageable()` e `SceneryKit.apply_stylized_timeline()` ogni frame; `SceneryKit.set_subtree_hover_highlight()` pilota `hover_highlight` sugli oggetti interattivi senza allocazioni.
- **Kit 3D & Asset**:
  - `godot/scripts/core/mesh_kit.gd`: primitive (`box`, `cyl`, `sphere`, `plane`), `contact_shadow`, `build_key`, `build_exit_door`/`update_exit_door`, helper materiali/ageable.
  - `godot/scripts/core/scenery_kit.gd`: finestre incassate (`build_recessed_window`) con `update_window()` (`±7%` modulazione solare asimmetrica 1956, `±12%` nuvole lunari + boost lampo `0.35` 2056), tende montate su pivot superiori oscillanti con brezza asimmetrica a raffiche solo nel 2056, macchie d'umidità sotto il davanzale e 2–3 lembi arricciati di carta da parati scollata (`ivy_2056`), quadri con inclinazione 2056 (`add_framed_painting`), polvere `CPUParticles3D` (`build_dust_particles`), aloni lampade, palette stilizzata.
  - `godot/scripts/core/model_kit.gd`: posizionamento scalato su AABB di asset GLB da `godot/assets/models/furniture/` e `godot/assets/models/polyhaven/` con patina d'epoca.
  - `godot/scripts/botany_kit.gd`: libreria botanica procedurale nativa (`BotanyKit`, cache statica unica) con 5 texture dipinte in `Image` (`leaf_cluster_tex` 256×256, `fern_frond_tex` 128×256, `bark_tex` 128×128 tileable, `moss_patch_tex` 128×128, `mushroom_cap_tex` 128×128) e builder `SurfaceTool` organici (zero sfere/coni/dischi): `create_tapered_branch` Catmull-Rom con `root_flare`, `create_arched_leaf_card` 3×2 piegata a V, `populate_foliage_cluster`, `create_mushroom_cluster` (gambi curvi + cappelli a campana ondulata + lamelle ciano-smeraldo `<= 0.40` + `OmniLight3D` morbida `0.40`), `create_bracket_fungus_platform` (polipori lobati allineati ai collider di salto in Stanza 1 e Stanza 3), `create_potted_plant` (1956 rigogliose ↔ 2056 muschiate con foglie cadute), `create_fern_cluster`, `create_ivy_tendril`, `create_moss_patch`, `create_fallen_leaves`.
  - `godot/scripts/core/post_apoc_kit.gd`: macerie, crepe capillari pittoriche (`add_wall_crack_patch` via `wall_crack_decal`, blu-ardesia `#121b28` alpha `<= 0.44` senza blocchi neri), macchie d'umidità (`add_damp_stain_2056`), lembi di parati scollati (`add_peeling_wallpaper_strip_2056`), pozzanghere, spore/cenere, fogli sparsi, props 1956/2056; delega la botanica a `BotanyKit`.
  - `godot/scripts/core/proc_textures.gd`: cache `ImageTexture` procedurali (`parquet` 512×512 a tavole larghe, `wood_grain`, `kitchen_tile`, `kitchen_dado_tile`, `brick_wall`, `wallpaper_1956` con venatura capillare 2056 discreta, `wall_crack_decal`, `damp_stain_decal`, `wet_pawprint`, `fabric_weave`, `salon_rug`, `sheet_music`, `calendar_tex`, `painting_tex`, ecc.) e `polyhaven_pbr_mat()`.
