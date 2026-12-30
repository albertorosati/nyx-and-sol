# Pipeline Modelli 3D (`bpy` → `.glb` → Godot 4.3) — *Nyx & Sol*

Contratto condiviso per gli asset generati via Blender headless (`tools/blender_gen/`) e importati in `godot/assets/models/`. Tutti gli agenti successivi devono rispettarlo rigorosamente per garantire coerenza visiva, scala e prestazioni cross-platform (`forward_plus` + `gl_compatibility` GLES3/WebGL2).

## 1. Sistema Metrico & Orientamento
- **Unità reali**: `1` unità Blender = `1.0` metro Godot (esportazione glTF Y-up attiva).
- **Origine (`pivot`)**: centrata sul piano d'appoggio `X = 0, Z = 0`, base inferiore **esattamente a `Y = 0.0`** in Godot (`Z = 0.0` in Blender). Nessun modello deve galleggiare o affondare nel pavimento.
- **Asse frontale (`forward`)**:
  - In **Godot** (`.glb` esportato): fronte verso **`-Z`**.
  - In **Blender** (prima dell'esportazione glTF): fronte verso **`+Y`**, alto verso **`+Z`**, sinistra del soggetto verso **`+X`**. (Il plugin glTF mappa `(X, Y, Z)` Blender → `(X, Z, -Y)` Godot.)
  - **Nota integrazione personaggio**: `CatController` orienta il nodo radice con `atan2(vel.x, vel.z)` (`+Z` locale = avanti), perciò il wrapper interno dell'istanza GLB ruota il modello di `rotation.y = PI`. I shader mantello (`sol_coat.gdshader`, `nyx_coat.gdshader`) espongono `front_sign` (`-1.0` per `.glb` orientati a `-Z`).
- **Scala personaggi**: i `.glb` dei gatti sono modellati a proporzioni metriche reali (`~0.30m` al garrese, `~0.40m` alle orecchie, `~0.56m` muso–groppa, `~0.90m` coda inclusa). Godot applica `CAT_SCALE_MULT = 1.27` per la leggibilità del diorama.

## 2. Direzione Artistica Scultorea (Cozy-Noir / Stop-Motion)
- **Zero spigoli vivi a 90°**: applicare bevel leggeri (`0.008–0.025m`) o subdivision + smooth shading controllato per catturare i rim-light morbidi delle lampade e delle finestre.
- **Silhouette leggibili dall'alto (camera FOV 28°)**: proporzioni leggermente stilizzate (teste/guance morbide, orecchie ben sagomate, piedini leggibili, braccioli e cornici generosi) che si distinguano al primo sguardo anche in penombra.
- **Mesh organiche continue**: per i personaggi niente sfere o cilindri scollegati; torso, collo, testa, orecchie, zampe e coda devono appartenere a un'unica shell continua con loop puliti sulle articolazioni.
- **Colori PBR sicuri**: albedo/texture ed emissioni con componenti RGB sempre `<= 1.0`. Finiture opache coerenti con una casa borghese europea anni '50 (legni scuri e medi caldi, ottone brunito, tessuti desaturati, ceramiche opache/terracotta).

## 3. Budget Triangoli & Materiali (WebGL2 / Android / Desktop)
| Categoria | Triangoli max | Slot materiale max | Note |
|---|---:|---:|---|
| **Personaggi (Sol / Nyx)** | `<= 2.200` | `2` | Unica mesh skinnata, max `4` pesi osso/vertice, UV puliti `[0, 1]` |
| **Mobili eroici** (pianoforte, divano, librerie, armadio, scrivania, credenze) | `600 – 2.800` | `2 – 3` | Origine alla base, collisione semplificata gestita in Godot |
| **Mobili medi** (sedie, tavolini, poltrone, panca) | `300 – 1.200` | `2` | Silhouette riconoscibile anche di tre quarti |
| **Prop piccoli / set dressing** (lampade, tazze, libri, vasi, giocattoli) | `80 – 650` | `1 – 2` | UV compatti, texture leggere o palette condivisa |

## 4. Convenzioni Nomi Materiali (Rivestimento Automatico Godot)
Usare solo nomi canonici in `snake_case` così gli script di import/styling possano riconoscerli e modulare 1956 ↔ 2056 automaticamente:

| Nome slot | Uso / Finitura base | Roughness | Metallic |
|---|---|---:|---:|
| `mat_cat_coat` | Mantello Sol/Nyx (UV + texture incorporata) | `0.78` | `0.00` |
| `mat_cat_eyes` | Occhi gatto (ambra Sol / azzurro-lunare Nyx) | `0.22` | `0.05` |
| `mat_wood_walnut` | Noce scuro caldo (credenze, scrivanie, cornici) | `0.82` | `0.00` |
| `mat_wood_oak` | Rovere medio vissuto (tavoli, sedie, scaffali) | `0.86` | `0.00` |
| `mat_wood_ebony` | Ebano satinato (pianoforte, panca) | `0.32` | `0.00` |
| `mat_fabric_burgundy` / `sage` / `ochre` | Velluti, tende, cuscini, tappeti | `0.90` | `0.00` |
| `mat_leather_brown` | Cuoio opaco (poltrone, valigie, collare) | `0.74` | `0.05` |
| `mat_brass` | Ottone/bronzo brunito (maniglie, lampade, cerniere) | `0.28` | `0.86` |
| `mat_iron_dark` | Ferro battuto / ghisa (stufa, catene) | `0.62` | `0.72` |
| `mat_ceramic` / `mat_terracotta` | Ceramiche opache, tazzine, vasi | `0.80` | `0.00` |
| `mat_paper` / `mat_glass` | Libri, spartiti, vetri opachi/sporchi | `0.90` / `0.20` | `0.00` |

## 5. Scheletro & Azioni Canoniche dei Gatti (`tools/blender_gen/gen_cats.py`)
- **Asset prodotti**: `godot/assets/models/sol.glb` e `godot/assets/models/nyx.glb` (generati da `blender --background --python tools/blender_gen/gen_cats.py`, committati nel repo così la CI non richiede Blender).
- **Gerarchia `Armature`**:
  - `Root` → `Pelvis`
  - Colonna/Testa: `Pelvis` → `Spine1` → `Spine2` → `Neck` → `Head` → `Ear_L`, `Ear_R`
  - Zampe anteriori (figlie di `Spine2`): `Shoulder_L/R` → `Forearm_L/R` → `Paw_FL` / `Paw_FR`
  - Zampe posteriori (figlie di `Pelvis`): `Thigh_L/R` → `Shin_L/R` → `Paw_BL` / `Paw_BR`
  - Coda (figlia di `Pelvis`): `Tail1` → `Tail2` → `Tail3` → `Tail4` → `Tail5`
- **Azioni esportate (via NLA tracks)**:
  - Cicliche: `idle`, `walk`, `run`, `fall`, `curl_rest` (ciambella bassa orizzontale a filo `Y = 0`), `pounce_charge` (accucciato + butt-wiggle), `scratch`.
  - One-shot: `jump_up`, `land`, `pounce`, `meow`.
- **Verifica visiva rapida**:
  - Usare `--capture-workbench` in Godot (`xvfb-run` + `--rendering-driver opengl3` su CI/VM senza GPU) per generare `workbench_preview.png` con luce neutra a 3 punti e Sol affiancato nelle 5 pose chiave (`idle`, `walk`, `jump`, `pounce_charge`, `curl_rest`) più Nyx e Nyx-eco.

## 6. Regole di Esportazione Blender 4.0+ (`bpy`)
- Non usare API rimosse in Blender 4.0 (`use_auto_smooth`, `bone_groups`, `armature.layers`). Usare `polygon.use_smooth = True` e `bpy.ops.export_scene.gltf`.
- Per modelli **riggati**: applicare tutti i modificatori non-armature (`Subdivision`) *prima* del parent/skinning, normalizzare i pesi e limitare a `4` influenze per vertice, caricare ogni `Action` in una traccia NLA dedicata (`use_nla=True` / `export_animation_mode='NLA_TRACKS'`), esportare in `.glb` con `export_yup=True` e `export_apply=False`.
- Controllare sempre dopo l'export: triangoli `<=` budget, `min.y` a `0.0`, assenza di texture oversize (`<= 512px` per gatti, `<= 512–1024px` per mobili eroici) e zero errori con `npm run lint`.
