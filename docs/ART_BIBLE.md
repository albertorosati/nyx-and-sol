# ART_BIBLE.md — Grammatica Visiva Congelata · *Nyx & Sol: Echi nel Tempo*

Questo documento **congela** la direzione artistica approvata su **Stanza 1 (Il Salotto)** affinché Stanze 2, 3 e 4 appartengano inequivocabilmente allo stesso gioco, senza derive né riscritture degli shader.

> **REGOLA DI CONGELAMENTO (TASSATIVA)**
> Durante la lavorazione delle stanze successive (Stanza 2, 3, 4), gli shader globali **non vanno più modificati**:
> - `godot/shaders/nyx_sol_surface.gdshader`
> - `godot/shaders/nyx_sol_outline.gdshader`
> - `godot/shaders/sol_coat.gdshader`
> - `godot/shaders/nyx_coat.gdshader`
> - `godot/shaders/stylized_flame.gdshader`
>
> Ogni adattamento per stanza avviene **esclusivamente** tramite:
> 1. Conversione automatica con `NyxSolStyleApplier.apply_to_room()`.
> 2. Profilo luce in `LightingDirector.room_profile(room_id)` e direzione `sun_moon_light` in `world_controller.gd`.
> 3. Palette/albedo dei materiali della stanza (senza mai tagliare o rimodellare mesh del 1956).
> 4. Tabella reversibile `RuinTransforms` + kit modulare in `godot/scenes/ruin_kit/`.

---

## 1. Renderer & Ambiente Base
- **Rendering method**: `gl_compatibility` (GLES3 / WebGL2, cross-platform Android/Web/CI).
- **Zero reflection interne**: `ambient_light_sky_contribution = 0.0`, `reflected_light_source = REFLECTION_SOURCE_DISABLED`, `hemi_sky.sky_energy_multiplier = 0.0`, `ReflectionProbe` disabilitato nelle stanze stilizzate.
- **Tonemap**: `TONE_MAPPER_FILMIC` (`gl_compatibility`), `TONE_MAPPER_ACES` (`forward_plus`).
- **Esposizione**: clamp `[0.95, 1.05]` (`exp_past = 1.00`, `exp_fut = 1.00` su Stanza 1).
- **Nebbia ambiente**: `fog_density = 0.012`, `fog_aerial_perspective = 0.06`.
- **Uniform globale**: `global uniform float era_decay` (`0.0` = 1956 Giorno, `1.0` = 2056 Notte).
- **Guardrail RGB**: tutti i colori di luci, materiali e uniform `<= 1.0`; solo `CPUParticles3D`; mai `Decal` node né `hint_screen_texture`.

---

## 2. Palette Esadecimali Bloccate

### 1956 · Giorno (`era_decay = 0.0`) — Tardo pomeriggio caldo, gouache opaca
| Ruolo | Colore Godot `(r, g, b)` | Hex sRGB | Note |
|---|---|---|---|
| **Sole / Key finestra** | `(1.00, 0.87, 0.62)` | `#FFDE9E` | `sun_past`, taglio diagonale netto |
| **Raggio / Shaft finestra** | `(1.00, 0.86, 0.56)` | `#FFDB8F` | `shaft_past` |
| **Ambiente di riempimento** | `(0.66, 0.53, 0.34)` | `#A88757` | `amb_past`, ocra/seppia morbido (zero angoli neri) |
| **Tinta ombre shader** | `(0.57, 0.47, 0.39)` | `#917863` | `shadow_tint_1956` (spazio lineare) |
| **China contorni** | `(0.102, 0.082, 0.078)` | `#1A1514` | `ink_color` / `outline_color_1956` (mai `#000000`) |
| **Puntini Ben-Day (ombra)** | `(0.22, 0.15, 0.12)` | `#38261F` | Solo nella banda d'ombra più scura |
| **Rim-light Sol (ambra morbida)** | `(0.96, 0.80, 0.50)` | `#F5CC80` | `rim_strength = 0.24`, morbida e reattiva alla luce ambiente |
| **Ombra Sol (ocra-Siena)** | `(0.64, 0.48, 0.38)` | `#A37A61` | `sol_coat.gdshader` banda 0 (zero auto-emissione piatta) |
| **Cielo finestra (alto→basso)** | `(0.38,0.48,0.72)` → `(0.98,0.70,0.43)` | `#617AB8` → `#FAB36E` | Tramonto caldo `past_sky_*` |

### 2056 · Notte (`era_decay = 1.0`) — Blu di Prussia & ardesia leggibile
| Ruolo | Colore Godot `(r, g, b)` | Hex sRGB | Note |
|---|---|---|---|
| **Luna / Key finestra** | `(0.78, 0.88, 0.98)` | `#C7E0FA` | `sun_fut`, luce lunare fredda |
| **Raggio / Shaft finestra** | `(0.68, 0.86, 1.00)` | `#ADDBFF` | `shaft_fut` |
| **Ambiente di riempimento** | `(0.21, 0.31, 0.45)` | `#354F73` | `amb_fut`, blu-ardesia (zero nero morto) |
| **Tinta ombre shader** | `(0.29, 0.39, 0.53)` | `#4A6387` | `shadow_tint_2056` |
| **Pavimento minimo ombra 2056** | `(0.098, 0.148, 0.220)` | `#192638` | `shadow_floor_2056` (`#152030`–`#1B2A3E`, solo `era_decay > 0`) |
| **China contorni** | `(0.068, 0.078, 0.106)` | `#11141B` | `outline_color_2056` (mai `#000000`) |
| **Puntini Ben-Day (ombra)** | `(0.10, 0.14, 0.22)` | `#1A2438` | Solo nella banda d'ombra più scura |
| **Floor anti-nero (albedo)** | `(0.095, 0.125, 0.168)` | `#18202B` | Tappeto: `(0.105, 0.088, 0.128)` / `#1B1621` |
| **Polvere / Muschio (top)** | `(0.28,0.33,0.38)` / `(0.16,0.24,0.17)` | `#475461` / `#293D2B` | Solo superfici con `NORMAL.y > 0.60` |
| **Manto Nyx (profondo→medio)** | `(0.106,0.133,0.188)` → `(0.173,0.220,0.306)` | `#1B2230` → `#2C384E` | Antracite bluastro molto scuro (mai nero puro) |
| **Rim-light Nyx (lunare morbida)** | `(0.54, 0.72, 0.92)` | `#8AB8EB` | `rim_strength = 0.24`; occhi `#BDE6F5` `(0.74, 0.90, 0.96)` |
| **Accento funghi ciano** | `(0.36, 0.96, 0.94)` | `#5CF5F0` | Cappelli emissivi opachi; alone `#3DE0DB` |
| **Lama porta socchiusa** | `(0.68, 0.88, 1.00)` | `#ADE0FF` | Fessura verticale + nebbia `#8FCCF5` |
| **Cielo finestra (alto→basso)** | `(0.03,0.08,0.18)` → `(0.24,0.42,0.64)` | `#08142E` → `#3D6BA3` | Notte blu di Prussia leggibile |

---

## 3. Parametri Congelati degli Shader

### `nyx_sol_surface.gdshader` (Uber-Shader opaco)
- `render_mode diffuse_lambert, specular_disabled` (`ROUGHNESS = 1.0`, `METALLIC = 0.0`, `SPECULAR = 0.0`).
- **Lift pittorico**: `gamma_exp = mix(0.62, 0.56, decay)`, `lift_mix = mix(0.80, 0.84, decay)`.
- **Grade 1956**: saturazione `0.92`, moltiplicatore caldo `vec3(1.06, 1.02, 0.87)`.
- **Decay 2056**: `desat_k = mix(0.38, 0.22, is_rug)`, `slate_shift = vec3(0.68, 0.78, 0.88)` (tappeto `vec3(0.76, 0.74, 0.84)`).
- **Retini Ben-Day**: `halftone_strength = 0.34`, `halftone_spacing = 5.5`, ruotati a `45°`, applicati **solo** a `deep_shadow_only = 1.0 - b_mid`.
- **Cel-shading 3 bande (luce direzionale)**:
  - `wrap_ndl = mix(ndl * 0.56 + 0.44, ndl * 0.42 + 0.58, decay)`
  - `atten_floor = mix(0.15, 0.22, decay)`
  - `b_mid = smoothstep(mix(0.28, 0.20, decay), mix(0.34, 0.26, decay), lit)`
  - `b_hi = smoothstep(mix(0.65, 0.62, decay), mix(0.71, 0.69, decay), lit)`
  - `mid_col = mix((0.95,0.87,0.74), (0.80,0.88,0.98), decay)`
  - `hi_col = mix((1.34,1.20,0.92), (1.16,1.28,1.44), decay)`
  - **Pavimento minimo d'ombra 2056 (`shadow_floor_2056`)**: `#192638` (`(0.098, 0.148, 0.220)`) applicato esclusivamente a `decay > 0.001` (`dir_contrib = max(dir_contrib, shadow_floor_2056 * (1.28 * decay))`), così i contorni a china restano sempre leggibili nel 2056 lasciando il 1956 (`era_decay = 0.0`) intatto al 100%.
- **Luci locali**: 2 bande (`p_mid * 0.42 + p_hi * 0.58`), gain `mix(1.02, 0.92, decay)`.
- **Parametri gestiti da `NyxSolStyleApplier`**:
  - `arch_edge_strength = 0.80` su pavimento/muri (`0.0` sui mobili), `dado_height = 1.24`.
  - `dust_moss_strength = 0.0` (muri / `skip_dust_2056`), `0.28` (boiserie/trim), `0.72` (mobili/props).
  - Normal map disattivate nel 1956 (`decay > 0.02` solo nel 2056, depth `0.04–0.10`).

### `nyx_sol_outline.gdshader` (Inverted-hull `next_pass`)
- **Oggetti/mobili/`MultiMeshInstance3D` macerie**: `outline_width_px = 1.45`, `min_world_extrude = 0.004`, `max_world_extrude = 0.016`.
- **Protagonisti (Sol & Nyx)**: `outline_width_px = 1.65`, `min_world_extrude = 0.0035`, `max_world_extrude = 0.013`.
- **Esclusi automaticamente**: pavimento, pareti, tappeti (`meta is_rug`), ombre di contatto, decal AO, mesh piatte/sottili (`min_dim < 0.012m`), `meta no_outline`.

### `sol_coat.gdshader` & `nyx_coat.gdshader`
- **Sol**: `coat_tint = (0.93, 0.88, 0.80)` (zero auto-emissione piatta, reazione naturale alle luci della stanza), `rim_strength = 0.24` (`smoothstep(0.28, 0.74, fresnel)`), `rim_power = 2.6`, `rim_color = #F5CC80`, occhi `emission_energy = 0.22`, 3 bande calde.
- **Nyx**: `spirit_deep = #1B2230` (`(0.106, 0.133, 0.188)`), `spirit_mid = #2C384E` (`(0.173, 0.220, 0.306)`), pavimento antracite `vec3(0.012, 0.016, 0.025)`, `rim_strength = 0.24` (`smoothstep(0.18, 0.78, fresnel)`), `rim_power = 2.4`, `rim_color = #8AB8EB`, occhi `#BDE6F5` (`emission_energy = 0.42`), 3 bande antracite-blu.

---

## 4. Setup Luci Base (Riferimento Stanza 1 & Parità R1–R4)
| Parametro | 1956 (Giorno) | 2056 (Notte) |
|---|---|---|
| `amb_energy` | `0.25` (R1) / `0.24` (R2) / `0.36` (R3–R4) | `0.25` (R1) / `0.23` (R2) / `0.34` (R3–R4) |
| `sun_energy` | `0.96` (R1) / `0.94` (R2) / `1.18–1.20` (R3–R4) | `0.86` (R1) / `0.84` (R2) / `1.08–1.12` (R3–R4) |
| `shadow_blur` | `1.35` | `1.55` |
| `exposure` | `1.00` | `1.00` |
| `WindowBounce` / `PracticalBounce` | `0.0` / `0.0` (R1–R2); `0.42` / `0.18` (R3–R4) | `0.28` (R1) / `0.22` (R2) / `0.38` (R3–R4) |
| `sun_moon_light` dir (Stanza 1) | `(0.58, -0.54, 0.61)` | `(0.56, -0.52, 0.64)` |

*Nota per nuove stanze*: orientare `sun_moon_light` in base alla finestra principale della stanza (R1 Nord-Ovest, R2 Ovest, R3 Nord, R4 Ovest), mantenendo `shadow_blur` a `1.35 / 1.55`, pomeriggio soleggiato coerente nel 1956 e luce lunare blu-ardesia + accenti fungini ciano leggibili nel 2056.

---

## 5. Catalogo `godot/scenes/ruin_kit/` & Convenzioni `RuinTransforms`

### Scene riutilizzabili in `godot/scenes/ruin_kit/`
- **`room1_ruin_kit.tscn` / `room1_ruin_kit.gd` (`Room1RuinKit`)**: riferimento per Stanza 1.
- **`room2_ruin_kit.tscn` / `room2_ruin_kit.gd` (`Room2RuinKit`)**: adattamento per Stanza 2.

Elementi standard di ogni `*RuinKit` (montato dentro `future_ruin_root`, vestito automaticamente da `NyxSolStyleApplier`):
1. **Travi di legno inclinate** (`_build_leaning_beams`): 2 box/prismi opachi con venatura legno appoggiati in diagonale in un angolo libero.
2. **Macerie & mattoni sfaccettati** (`MultiMeshInstance3D`): 4 varianti geometriche (blocco, mattone smussato, lastra, scheggia) in ardesia `#666B70`, terracotta `#6B4A42`, pietra `#595E66`, scheggia `#4F545C`.
3. **Edera, muschio e radici low-poly**: steli `#293824`, foglie `#2B4526`, muschio `#263D24` / `#334F2B`, radici `#3D3024` sopra il bordo tappeto (`y = 0.022–0.036`, mai tagliare il tappeto).
4. **Funghi bioluminescenti ciano**: cappelli `#5CF5F0`, gambi `#C2F5F0`, aloni radiali a terra `#3DE0DB` + micro-`OmniLight3D` locali (`light_specular = 0.0`, pulso lento in `update_kit()`).
5. **Pozzanghere piatte & vetro rotto**: quad opachi/semi-trasparenti `#80B3DB` sotto finestra + triangoli vetro `#94C7F0`.
6. **Foglie secche (`MultiMeshInstance3D`) & spore (`CPUParticles3D`)**: solo nel 2056 (`emitting = is_future`).
7. **Decalcomanie opache `gl_compatibility`-safe**: quad offset (`cast_shadow = OFF`) per colature umidità pareti `#243847` e sporco tappeto `#3D474D` (mai `Decal` node).
8. **Porta socchiusa 2056**: fessura verticale `#ADE0FF`, nebbia morbida `#8FCCF5`, lama luce a pavimento e `OmniLight3D` fredda (`visible = is_future and not door_unlocked`).

### Convenzioni `RuinTransforms` (`godot/scripts/core/ruin_transforms.gd`)
- **Divieto assoluto**: nessuna mesh del 1956 va tagliata, bucata o rimodellata.
- Registrare nodi esistenti non-enigma con `register_node()` / `register_offset()`, applicare `apply(not is_past)` in `update_room()`.
- Usare una `guard: Callable` per gli elementi dinamici (es. anta porta socchiusa solo quando `not _door_is_unlocked_cache`).
- Esporre sempre `verify_ruin_transforms_restored() -> Dictionary` sulla stanza per verificare il round-trip `1956 -> 2056 -> 1956` a residuo `0`.
- Per il cattura ripetibile di qualunque stanza:
  ```bash
  godot --rendering-method gl_compatibility --audio-driver Dummy --windowed --resolution 1280x720 --path godot -- --capture-room=room2
  ```
  (Output: `tmp/renders/stanza2_1956.png` e `tmp/renders/stanza2_2056.png`; `--capture-stanza1` resta alias per `room1`.)
