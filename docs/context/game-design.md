# Game Design, Stanze, Enigmi & Audio — *Nyx & Sol*

## 1. Core Loop (30 Secondi)
1. **Esplora** la stanza nei panni del gatto attivo (*Sol* nel 1956 o *Nyx* nel 2056), osservando il compagno come eco spettrale nell'altra epoca.
2. **Altera il passato (1956)** con `Zampa` su un oggetto fisico (es. far cadere un vaso, recidere una corda, incastrare il metronomo): un impulso visivo/sonoro (`_spawn_time_echo_ripple` + `pulse_era_button()`) segnala che il 2056 è cambiato.
3. **Cambia epoca (`Epoca`)** per controllare *Nyx* nel 2056 e sfruttare la conseguenza maturata in un secolo (rampicanti cresciuti, coperchio rimasto aperto, scala spostata) fino a sbloccare e attraversare la porta verso la stanza successiva.

## 2. Movement Feel & Controlli Felini (`cat_controller.gd`)
- **Scala diorama**: gatto ~`0.72u` lunghezza × `0.45u` altezza (`CAT_RADIUS = 0.28`), `WALK_SPEED = 3.25`, `SPRINT_SPEED = 4.65`, `JUMP_VY = 5.45`, `GRAVITY = 15.8`.
- **Assistenza salto**: coyote time `0.12s` (`_coyote_timer`) e jump buffer `0.12s` (`_jump_buffer_timer`).
- **Squash & stretch elastico**: molla smorzata (`k = 64.0`, damping `10.5`, scala Y clampata `0.76..1.24`) su decollo (`-0.22`), atterraggio (`+0.28`), miagolio e zampata.
- **Azioni principali**:
  - `Zampa` (`meow`): se vicino a un bersaglio enigma valido lo attiva (con micro-hitstop `0.036s` sugli eventi pesanti e feedback di causa-effetto); se l'oggetto è bloccato produce `rattle_puzzle_object()` + `play_blocked_knock()`; altrimenti prova un'interazione ambientale felina o emette un miagolio con onda a terra (`meow_ripple.gdshader`) a cui il gatto compagno reagisce girando la testa.
  - `Epoca` (`switch_era`): scambia tra Sol (1956) e Nyx (2056); se i due gatti distano `< 2.4u`, genera un arco di scintille oro-indaco (`_spawn_bond_spark_arc`) e `play_bond_resonance()`.
- **Hint diegetico**: dopo `36.0s` di inattività di stato nella stanza (`_hint_idle_timer`), il bersaglio del passo successivo (`PuzzleLogic.get_hint_target()`) pulsa più intensamente e riceve una scia luminosa senza pop-up invasivi.

## 3. Le 4 Stanze & Catene Enigmi (`puzzle_logic.gd`, `room1`–`room4`)

| Stanza | Script | Catena Enigmi Reale (1956 Sol → 2056 Nyx) |
|---|---|---|
| **Stanza 1 — Il Salotto** (`room1`) | `room1_parlor.gd` | **Sol (1956)**: salta sul tavolino e spinge il vaso di terracotta sulla crepa (`water_pitcher` → `water_spilled`); recide la corda del baule centrale (`chest_rope` → `chest_rope_cut`). **Nyx (2056)**: sale sui rampicanti cresciuti verso la libreria sinistra, spinge la scatola di legno (`wooden_box` → `wooden_box_dropped`), raccoglie la chiave d'ottone (`brass_key_pickup` → `has_chest_key`), apre il baule (`chest_unlock` → `chest_unlocked`), prende la chiave di ferro (`door_key_pickup` → `has_door_key`), sblocca la doppia porta Nord (`parlor_door_unlock` → `door_unlocked`). |
| **Stanza 2 — Lo Studio** (`room2`) | `room2_study.gd` | **Sol (1956)**: recide la corda di trattenuta (`study_rope` → `rope_cut`, la scala scorrevole si sposta da centro a destra); sale sulla scala destra e fa cadere il libro rosso (`study_red_book` → `red_book_dropped`). **Nyx (2056)**: (opzionale) sale su pouf/sgabello/mensola sinistra per leggere il quaderno (`study_notebook`); sale sulla scala destra, attraversa il ponte superiore verso la campata centrale e libera il contrappeso in ottone (`study_counterweight` → `counterweight_freed` + `door_unlocked`, porta Est). |
| **Stanza 3 — La Cucina** (`room3`) | `room3_kitchen.gd` | **Sol (1956)**: sale sullo sgabello e sul tavolo centrale, spinge il barattolo di semi verso la futura pozza di pioggia (`kitchen_seeds_jar` → `kitchen_seeds_dropped`, animazione fisica di caduta/rottura). **Nyx (2056)**: sale sui 3 gradini organici di liane/funghi a mensola cresciuti fino al tetto della dispensa destra e aziona la manovella in ottone (`kitchen_pantry_crank` → `kitchen_crank_pulled` + `door_unlocked`). |
| **Stanza 4 — La Sala da Musica** (`room4`) | `room4_music.gd` | **Sol (1956)**: graffia il fiocco della tenda di velluto Ovest (`music_tassel` → `music_curtain_dropped`, crea la rampa per il 2056 poiché lo sgabello marcirà); sale sulla panca e sulla tastiera suonabile a 18 tasti del pianoforte a coda e spinge il metronomo (`music_metronome` → `music_metronome_wedged`, blocca il coperchio aperto nel 2056). **Nyx (2056)**: risale la tenda crollata sul pianoforte, raccoglie la chiave d'ottone nell'arpa (`music_key_pickup` → `has_music_key`) e apre la porta Est (`music_door_unlock` → `door_unlocked` → avvia epilogo). |

## 4. Micro-Interazioni Feline & Ricordi Opzionali
- **Interazioni ambientali (`ambient_interactables.gd`)**:
  - **Prop spingibili** (mai bloccanti, con highlight di prossimità): `yarn_ball`, `tin_can`, `cup`, `book`, `brick_shard`, `pot_shard`.
  - **Reazioni al passaggio**: felci/foglie secche/fogli sparsi oscillano con `Tween` elastico (`add_sway_cluster`) + audio fruscio; pozzanghere nel 2056 generano anelli concentrici + goccioline sotto zampe e pioggia.
  - **Spot `Zampa` dedicati** (`add_paw_spot`, solo se nessun enigma ha priorità): `mushrooms` (nuvola spore + rimbalzo elastico), `scratch_rug`/`scratch_chair` (fili + graffio), `cozy_bed`/`cozy_hearth` (stretching + particelle calde + fusa in prossimità del calore), `clock_case` (oscillazione pendola + tocco legno), `piano_keys` (18 note suonabili con scintille d'epoca), `turntable` (scratch vinile).
- **4 Ricordi Opzionali (`GameState.MEMORY_IDS`)**: `memory_room1` (Nyx), `memory_room2` (Nyx), `memory_room3` (Sol), `memory_room4` (Nyx). Raccoglierli emette `play_memory_chime()`, aptica `10ms`, salva in modo persistente e mostra una frase poetica italiana.

## 5. Titolo Vivo, HUD & Epilogo In-Engine
- **Titolo Vivo & Sottotitoli (`hud_controller.gd`, `world_controller.gd`)**: mostra la Stanza 1 viva in 3D dietro un overlay trasparente (pulsanti `Continua` se presente salvataggio, `Nuova Partita`, toggle `Audio`, toggle movimento camera ridotto). Saltato in modalità CLI capture/dailies. `clear_ambient_whisper()` azzera subito `_whisper_tween` e `_whisper_label` su ogni `GameState.room_changed` (gameplay e dailies).
- **Epilogo ("Incontro dei due secoli")**: attivato all'uscita di `room4`; entrambi i gatti diventano solidi, `target_blend` converge a `0.42` (1956 e 2056 convivono), Sol e Nyx si avvicinano sul tappeto davanti al pianoforte, si siedono (`set_forced_sit(true)`) accompagnati da una cadenza di 4 note di pianoforte + particelle oro/teal, poi compare la schermata finale con conteggio ricordi (`X / 4`) e opzioni per continuare a esplorare o tornare al titolo.

## 6. Audio Procedurale & Aptica (`audio_engine.gd`, `audio_synth.gd`)
- **Architettura zero-crackle**: tutti i suoni sono sintetizzati **una sola volta** in `AudioStreamWAV` (`FORMAT_16_BITS`, `22050 Hz` mono) e cachati in memoria (`_get_or_build`). Pool dedicati: 8 canali `SFX`, 4 canali `Piano`, 2 player A/B `Ambience` con crossfade, 1 `PurrLoop`.
- **Bus (`godot/default_bus_layout.tres` + configurazione runtime)**: `Master` (Compressor), `Music`, `SFX` (Reverb), `Piano` (Reverb + LowPass), `Ambience` (LowPass + Reverb).
- **Morfing acustico d'epoca & Time-Shift**: 1956 caldo/intimo (`16000 Hz`, reverb wet `0.075`) ↔ 2056 vuoto/risonante (`5400 Hz`, reverb wet `0.29`), con dip transitorio a `520 Hz` durante lo switch `Epoca`. `build_era_whoosh()` usa un soffio setoso filtrato fisso `< 700 Hz` con fade-in `90ms` a `-10 dB` sotto l'accordo armonico (zero fruscio statico).
- **Foley reattivo**: passi per superficie (`parquet`, `rug`, `wood_furniture`, `puddle`, `stone_tile`), decollo/fusa-soffio organico ultra-morbido (`-17.5 / -22.0 dB`, in secondo piano rispetto al foley fisico), 18 note piano distinte 1956/2056, suoni specifici di rottura vaso/vetro/cassa/libro/metallo/tenda/scala/serratura/crescita liane/pendola/vinile/spore/fusa.
- **Toggle & Web/Focus**: `M` o pulsante HUD `Audio: ON/OFF` (persistito nel salvataggio); sblocco automatico al primo gesto utente su Web; fade morbido su perdita focus finestra.
- **Aptica Android (`AudioEngine.trigger_haptic`)**: attiva solo su `OS.has_feature("android")` con cooldown `35ms`, clampata `8–50ms` (`10ms` micro-prop/ricordi, `15ms` graffio/piano, `25ms` enigma, `35ms` sblocco porta).
