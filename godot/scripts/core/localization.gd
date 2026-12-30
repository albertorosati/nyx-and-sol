class_name Loc
extends RefCounted

## Tabella di localizzazione leggera IT / EN per Nyx & Sol.
## Copre Impostazioni (4 schede), Glifi/Comandi, Accessibilita, Obiettivi (12)
## e le etichette principali di Titolo, Pausa, Diario ed Epilogo.

static var current_lang: String = "it"

const STRINGS: Dictionary = {
	# Generale / Titolo / Pausa
	"btn_continue": {"it": "Continua", "en": "Continue"},
	"btn_play": {"it": "Gioca", "en": "Play"},
	"btn_new_game": {"it": "Nuova Partita", "en": "New Game"},
	"btn_rooms": {"it": "Stanze", "en": "Rooms"},
	"btn_settings": {"it": "Impostazioni", "en": "Settings"},
	"btn_credits": {"it": "Riconoscimenti", "en": "Credits"},
	"btn_resume": {"it": "Riprendi", "en": "Resume"},
	"btn_observe": {"it": "Osserva la casa", "en": "Observe Home"},
	"btn_controls": {"it": "Comandi", "en": "Controls"},
	"btn_restart_room": {"it": "Ricomincia stanza", "en": "Restart Room"},
	"btn_back_title": {"it": "Torna al titolo", "en": "Back to Title"},
	"btn_close": {"it": "Chiudi", "en": "Close"},
	"btn_back": {"it": "Indietro", "en": "Back"},
	"btn_reset_defaults": {"it": "Ripristina predefiniti", "en": "Reset Defaults"},
	"btn_delete_save": {"it": "Cancella salvataggio", "en": "Delete Save"},
	"btn_delete_confirm": {"it": "Conferma cancellazione", "en": "Confirm Delete"},
	"btn_explore": {"it": "Esplora la casa", "en": "Explore Home"},
	"btn_end_credits": {"it": "Titoli di coda", "en": "Credits"},
	"pause_title": {"it": "Pausa", "en": "Pause"},
	"audio_on": {"it": "Audio: ON", "en": "Audio: ON"},
	"audio_off": {"it": "Audio: OFF", "en": "Audio: OFF"},
	"on": {"it": "ON", "en": "ON"},
	"off": {"it": "OFF", "en": "OFF"},
	"memories_header": {"it": "Ricordi: %d / %d", "en": "Memories: %d / %d"},
	"achievements_header": {"it": "Obiettivi: %d / %d", "en": "Achievements: %d / %d"},
	"btn_memories": {"it": "Album Ricordi (%d/%d)", "en": "Memory Album (%d/%d)"},
	"btn_achievements": {"it": "Diario Obiettivi (%d/%d)", "en": "Pawprints Diary (%d/%d)"},
	"mischief_line": {"it": "Marachelle feline: %d", "en": "Feline mischief: %d"},
	"credits_skip_hint": {"it": "Tieni premuto Esc / B / Click per saltare", "en": "Hold Esc / B / Click to skip"},

	# Schede Impostazioni
	"settings_title": {"it": "Impostazioni", "en": "Settings"},
	"tab_video": {"it": "Video", "en": "Video"},
	"tab_audio": {"it": "Audio", "en": "Audio"},
	"tab_controls": {"it": "Comandi", "en": "Controls"},
	"tab_access": {"it": "Accessibilità", "en": "Accessibility"},
	"settings_tabs_hint": {"it": "LB / RB per cambiare scheda · B / Esc per chiudere", "en": "LB / RB switch tab · B / Esc close"},

	# Video
	"vid_window_mode": {"it": "Modalità schermo", "en": "Display Mode"},
	"vid_mode_full": {"it": "Schermo intero", "en": "Fullscreen"},
	"vid_mode_borderless": {"it": "Finestra senza bordi", "en": "Borderless"},
	"vid_mode_windowed": {"it": "Finestra", "en": "Windowed"},
	"vid_fps_limit": {"it": "Limite FPS", "en": "FPS Limit"},
	"vid_fps_unlimited": {"it": "Illimitati", "en": "Unlimited"},
	"vid_vsync": {"it": "V-Sync", "en": "V-Sync"},
	"vid_quality": {"it": "Qualità grafica", "en": "Graphics Quality"},
	"vid_q_low": {"it": "Bassa", "en": "Low"},
	"vid_q_med": {"it": "Media", "en": "Medium"},
	"vid_q_high": {"it": "Alta", "en": "High"},
	"vid_q_ultra": {"it": "Ultra", "en": "Ultra"},
	"vid_film_grain": {"it": "Grana pellicola & carta", "en": "Film & Paper Grain"},
	"vid_web_note": {"it": "Su Web/Mobile sono mostrati i soli controlli compatibili.", "en": "Only compatible display controls are shown on Web/Mobile."},

	# Audio
	"aud_master": {"it": "Volume principale (Master)", "en": "Master Volume"},
	"aud_music": {"it": "Musica", "en": "Music"},
	"aud_ambience": {"it": "Ambienti", "en": "Ambience"},
	"aud_sfx": {"it": "Effetti", "en": "Sound Effects"},

	# Comandi / Remap
	"ctrl_remap_hint": {"it": "Seleziona un'azione per rimappare il tasto tastiera.", "en": "Select an action to remap its keyboard key."},
	"ctrl_press_key": {"it": "Premi un tasto… (Esc annulla)", "en": "Press any key… (Esc cancels)"},
	"ctrl_device_label": {"it": "Dispositivo rilevato: %s", "en": "Detected device: %s"},
	"act_move_left": {"it": "Muovi sinistra", "en": "Move Left"},
	"act_move_right": {"it": "Muovi destra", "en": "Move Right"},
	"act_move_forward": {"it": "Muovi avanti", "en": "Move Forward"},
	"act_move_back": {"it": "Muovi indietro", "en": "Move Back"},
	"act_jump": {"it": "Salta", "en": "Jump"},
	"act_meow": {"it": "Zampa / Interagisci", "en": "Paw / Interact"},
	"act_switch_era": {"it": "Epoca (1956 ↔ 2056)", "en": "Era Shift (1956 ↔ 2056)"},
	"act_cat_call": {"it": "Miao", "en": "Meow"},
	"act_rest": {"it": "Riposa / Accoccolati", "en": "Rest / Curl Up"},
	"act_scratch": {"it": "Graffia", "en": "Scratch"},
	"act_observe": {"it": "Osserva / Cartolina", "en": "Observe / Postcard"},
	"act_pause": {"it": "Pausa", "en": "Pause"},

	# Accessibilita
	"acc_language": {"it": "Lingua", "en": "Language"},
	"acc_lang_it": {"it": "Italiano", "en": "Italiano"},
	"acc_lang_en": {"it": "English", "en": "English"},
	"acc_reduce_motion": {"it": "Riduci movimento camera", "en": "Reduce Camera Motion"},
	"acc_highlight_keys": {"it": "Evidenzia oggetti chiave", "en": "Highlight Key Objects"},
	"acc_haptics": {"it": "Vibrazione / Haptics", "en": "Vibration / Haptics"},
	"acc_sub_size": {"it": "Dimensione sottotitoli", "en": "Subtitle Text Size"},
	"acc_sub_normal": {"it": "Normale", "en": "Normal"},
	"acc_sub_large": {"it": "Grande", "en": "Large"},

	# Toast & Diario Obiettivi
	"ach_toast_tag": {"it": "OBIETTIVO SBLOCCATO", "en": "ACHIEVEMENT UNLOCKED"},
	"ach_locked": {"it": "Da scoprire", "en": "Undiscovered"},
	"ach_diary_title": {"it": "Tracce di Zampa", "en": "Pawprints Diary"},
	"ach_first_shift_t": {"it": "Un secolo in un battito", "en": "A Century in a Blink"},
	"ach_first_shift_d": {"it": "Compie il primo salto tra il 1956 e il 2056.", "en": "Shift between 1956 and 2056 for the first time."},
	"ach_if_i_fits_t": {"it": "Se ci sto, mi siedo", "en": "If I Fits, I Sits"},
	"ach_if_i_fits_d": {"it": "Acciambellarsi dentro una scatola, cesta o custodia.", "en": "Curl up inside a box, basket, or instrument case."},
	"ach_all_boxes_t": {"it": "Ispettore di scatole", "en": "Box Inspector"},
	"ach_all_boxes_d": {"it": "Ispezionare tutti e 4 i contenitori felini della casa.", "en": "Visit all 4 cozy cat containers in the house."},
	"ach_ink_time_t": {"it": "Firme nel tempo", "en": "Signatures in Time"},
	"ach_ink_time_d": {"it": "Lasciare impronte d'inchiostro nel 1956 e ritrovarle nel 2056.", "en": "Leave ink pawprints in 1956 and find them in 2056."},
	"ach_domino_chaos_t": {"it": "Effetto gatto", "en": "Cat Effect"},
	"ach_domino_chaos_d": {"it": "Innescare una reazione a catena di almeno 3 oggetti.", "en": "Trigger a chain reaction of at least 3 objects in one push."},
	"ach_echo_duet_t": {"it": "Eco attraverso il secolo", "en": "Echo Across the Century"},
	"ach_echo_duet_d": {"it": "Ricevere una risposta dal Gatto-Eco o passargli un gioco.", "en": "Get a reply from the Echo-Cat or roll them a toy."},
	"ach_piano_composer_t": {"it": "Piccolo compositore", "en": "Little Composer"},
	"ach_piano_composer_d": {"it": "Attivare il segreto delle 4 note al pianoforte in Sala Musica.", "en": "Discover the 4-note free piano secret in the Music Room."},
	"ach_cozy_nap_t": {"it": "Pisolino al caldo", "en": "Warm Afternoon Nap"},
	"ach_cozy_nap_d": {"it": "Accoccolarsi su un punto comfort finché partono le fusa.", "en": "Curl up on a cozy spot until gentle purring begins."},
	"ach_postcard_maker_t": {"it": "Ricordo su carta", "en": "Paper Keepsake"},
	"ach_postcard_maker_d": {"it": "Scattare una Cartolina in Modalità Osserva.", "en": "Take a Postcard photo in Observe Mode."},
	"ach_curious_paws_t": {"it": "Zampa curiosa", "en": "Curious Paws"},
	"ach_curious_paws_d": {"it": "Raggiungere 20 marachelle feline tra le stanze.", "en": "Reach 20 playful feline mischiefs around the house."},
	"ach_all_memories_t": {"it": "Custode della casa", "en": "Keeper of the House"},
	"ach_all_memories_d": {"it": "Raccogliere tutti gli 8 Ricordi nell'Album.", "en": "Collect all 8 Memories in the Album."},
	"ach_century_reunited_t": {"it": "Oltre il secolo", "en": "Beyond the Century"},
	"ach_century_reunited_d": {"it": "Completare l'Epilogo nella Sala da Musica.", "en": "Complete the Epilogue in the Music Room."},
}


static func set_language(lang: String) -> void:
	current_lang = "en" if lang == "en" else "it"


static func t(key: String, fallback: String = "") -> String:
	var entry_v: Variant = STRINGS.get(key, null)
	if entry_v is Dictionary:
		var entry := entry_v as Dictionary
		if entry.has(current_lang):
			return String(entry[current_lang])
		if entry.has("it"):
			return String(entry["it"])
	return fallback if not fallback.is_empty() else key
