import * as Tone from 'tone';
import { RoomId, TimelineYear } from './types';

export type MusicalAccentType =
  | 'ivy_grow'
  | 'rope_snap'
  | 'chest_open'
  | 'notebook_echo'
  | 'clock_chime'
  | 'door_unlock';

interface ScheduledNote {
  time: string;
  note: string | string[];
  duration: string;
  velocity: number;
  accent?: number;
}

/**
 * Original Acoustic Chamber Soundtrack Engine built on Tone.js.
 *
 * Strict acoustic palette (ZERO 8-bit/chiptune, ZERO square/sawtooth oscillators):
 * - Felt Piano (warm low-passed custom partials, soft hammer attack)
 * - Soft Plucked Harp / Gut Strings (rounded attack, wooden harmonic body)
 * - Velvet Cello / Chamber Strings (slow expressive bow, gentle vibrato, dark warmth)
 * - Antique Victorian Carillon / Celesta (sparingly used in 2022 as distant memory)
 * - Integrated Wooden Pendulum Clockwork (Room 2 Lo Studio, synced to Transport)
 *
 * Both 1920 and 2022 run continuously on the SAME Tone.Transport beat clock and
 * crossfade vertically over ~450ms whenever the player presses Tab — never restarting.
 */
export class AcousticMusicEngine {
  private initialized = false;
  private started = false;
  private muted = false;
  private musicVolume = 0.72;
  private inLobby = true;

  private currentRoom: RoomId = 'room1';
  private currentYear: TimelineYear = '1920';
  private studyClockRestored = false;

  // Master & vertical crossfade buses
  private masterGain: Tone.Gain | null = null;
  private masterFilter: Tone.Filter | null = null;
  private masterComp: Tone.Compressor | null = null;
  private masterLimiter: Tone.Limiter | null = null;
  private roomReverb: Tone.Reverb | null = null;
  private dryBus: Tone.Gain | null = null;

  private bus1920: Tone.Gain | null = null;
  private bus2022: Tone.Gain | null = null;
  private busShared: Tone.Gain | null = null;
  private busAccents: Tone.Gain | null = null;

  // Acoustic instruments
  private feltPiano1920: Tone.PolySynth | null = null;
  private feltPiano2022: Tone.PolySynth | null = null;
  private harp1920: Tone.PolySynth | null = null;
  private celloShared: Tone.PolySynth | null = null;
  private celloFilter: Tone.Filter | null = null;
  private celesta2022: Tone.PolySynth | null = null;

  // Accent instruments (shared warm acoustic voices)
  private accentPiano: Tone.PolySynth | null = null;
  private accentHarp: Tone.PolySynth | null = null;

  // Room 2 Pendulum Clockwork (warm wooden tick/tock integrated into the Nocturne pulse)
  private tickWood1920: Tone.MembraneSynth | null = null;
  private tickWood2022: Tone.MembraneSynth | null = null;
  private tickFilter2022: Tone.Filter | null = null;

  // Active Tone.Part / Loop instances for the current room
  private activeParts: Array<{ dispose: () => void; stop: (t?: number) => void }> = [];

  private ensureGraph() {
    if (this.initialized) return;
    this.initialized = true;

    // Gentle master conditioning: warm air roll-off -> gentle glue compressor -> soft safety limiter
    this.masterLimiter = new Tone.Limiter(-2.5).toDestination();
    this.masterComp = new Tone.Compressor({
      threshold: -18,
      ratio: 2.6,
      attack: 0.035,
      release: 0.24,
    }).connect(this.masterLimiter);

    this.masterFilter = new Tone.Filter({
      type: 'lowpass',
      frequency: 4600,
      rolloff: -12,
      Q: 0.55,
    }).connect(this.masterComp);

    this.masterGain = new Tone.Gain(this.computeEffectiveMasterGain()).connect(this.masterFilter);

    // Spacious warm Victorian parlor/study room reverb
    this.roomReverb = new Tone.Reverb({
      decay: 3.6,
      preDelay: 0.032,
      wet: 0.44,
    }).connect(this.masterGain);

    this.dryBus = new Tone.Gain(0.86).connect(this.roomReverb);

    // Vertical remix buses (1920 warm <-> 2022 lunar, crossfaded over 450ms)
    this.bus1920 = new Tone.Gain(this.currentYear === '1920' ? 1 : 0).connect(this.dryBus);
    this.bus2022 = new Tone.Gain(this.currentYear === '2022' ? 1 : 0).connect(this.dryBus);
    this.busShared = new Tone.Gain(0.95).connect(this.dryBus);
    this.busAccents = new Tone.Gain(1.0).connect(this.roomReverb);

    // 1. Felt Piano (1920 — warm, intimate, felt-damped hammers)
    const feltFilter1920 = new Tone.Filter({
      type: 'lowpass',
      frequency: 1950,
      Q: 0.7,
    }).connect(this.bus1920);

    this.feltPiano1920 = new Tone.PolySynth(Tone.Synth, {
      oscillator: {
        type: 'custom',
        partials: [1, 0.44, 0.16, 0.055, 0.018, 0.006],
      },
      envelope: {
        attack: 0.026,
        decay: 1.85,
        sustain: 0.14,
        release: 1.55,
      },
      volume: -11,
    }).connect(feltFilter1920);
    this.feltPiano1920.maxPolyphony = 12;

    // 2. Felt Piano (2022 — distant, veiled, heavily muted felt in an empty room)
    const feltFilter2022 = new Tone.Filter({
      type: 'lowpass',
      frequency: 1080,
      Q: 0.6,
    }).connect(this.bus2022);

    this.feltPiano2022 = new Tone.PolySynth(Tone.Synth, {
      oscillator: {
        type: 'custom',
        partials: [1, 0.28, 0.08, 0.02],
      },
      envelope: {
        attack: 0.065,
        decay: 2.35,
        sustain: 0.18,
        release: 2.1,
      },
      volume: -12.5,
    }).connect(feltFilter2022);
    this.feltPiano2022.maxPolyphony = 10;

    // 3. Soft Plucked Harp / Gut Strings (wooden chamber soundboard resonance)
    const harpBody = new Tone.Filter({
      type: 'lowpass',
      frequency: 2350,
      Q: 0.85,
    }).connect(this.bus1920);

    this.harp1920 = new Tone.PolySynth(Tone.Synth, {
      oscillator: {
        type: 'custom',
        partials: [1, 0.56, 0.24, 0.095, 0.032, 0.01],
      },
      envelope: {
        attack: 0.012,
        decay: 1.55,
        sustain: 0.04,
        release: 1.3,
      },
      volume: -14.5,
    }).connect(harpBody);
    this.harp1920.maxPolyphony = 10;

    // 4. Velvet Cello / Chamber Strings (shared foundation; dark & silky, gently shifts warmth with era)
    this.celloFilter = new Tone.Filter({
      type: 'lowpass',
      frequency: this.currentYear === '1920' ? 920 : 620,
      Q: 0.75,
    }).connect(this.busShared);

    const celloVibrato = new Tone.Vibrato({
      frequency: 4.4,
      depth: 0.055,
      wet: 0.5,
    }).connect(this.celloFilter);

    this.celloShared = new Tone.PolySynth(Tone.Synth, {
      oscillator: {
        type: 'custom',
        partials: [1, 0.58, 0.31, 0.14, 0.055, 0.02],
      },
      envelope: {
        attack: 0.78,
        decay: 0.9,
        sustain: 0.72,
        release: 1.75,
      },
      volume: -16.5,
    }).connect(celloVibrato);
    this.celloShared.maxPolyphony = 8;

    // 5. Antique Victorian Carillon / Celesta (used sparingly in 2022 for distant luminous memory)
    const celestaFilter = new Tone.Filter({
      type: 'lowpass',
      frequency: 3350,
      Q: 0.5,
    }).connect(this.bus2022);

    const celestaEcho = new Tone.FeedbackDelay({
      delayTime: 0.42,
      feedback: 0.24,
      wet: 0.28,
    }).connect(celestaFilter);

    this.celesta2022 = new Tone.PolySynth(Tone.Synth, {
      oscillator: {
        type: 'custom',
        partials: [1, 0.07, 0.24, 0.03, 0.09, 0.02],
      },
      envelope: {
        attack: 0.008,
        decay: 2.35,
        sustain: 0.02,
        release: 2.2,
      },
      volume: -15.5,
    }).connect(celestaEcho);
    this.celesta2022.maxPolyphony = 8;

    // 6. Reactive Musical Accent Instruments (felt piano + harp always audible across eras)
    const accentFilter = new Tone.Filter({
      type: 'lowpass',
      frequency: 2700,
      Q: 0.6,
    }).connect(this.busAccents);

    this.accentPiano = new Tone.PolySynth(Tone.Synth, {
      oscillator: {
        type: 'custom',
        partials: [1, 0.4, 0.15, 0.05, 0.015],
      },
      envelope: {
        attack: 0.018,
        decay: 2.1,
        sustain: 0.12,
        release: 2.0,
      },
      volume: -9.5,
    }).connect(accentFilter);
    this.accentPiano.maxPolyphony = 10;

    this.accentHarp = new Tone.PolySynth(Tone.Synth, {
      oscillator: {
        type: 'custom',
        partials: [1, 0.48, 0.22, 0.08, 0.028],
      },
      envelope: {
        attack: 0.009,
        decay: 1.9,
        sustain: 0.03,
        release: 1.75,
      },
      volume: -11.5,
    }).connect(accentFilter);
    this.accentHarp.maxPolyphony = 10;

    // 7. Room 2 Integrated Pendulum Clockwork (warm wooden tick/tock)
    const tickFilter1920 = new Tone.Filter({
      type: 'bandpass',
      frequency: 1180,
      Q: 2.2,
    }).connect(this.bus1920);

    this.tickWood1920 = new Tone.MembraneSynth({
      pitchDecay: 0.008,
      octaves: 2.2,
      oscillator: { type: 'sine' },
      envelope: { attack: 0.002, decay: 0.048, sustain: 0, release: 0.04 },
      volume: -20.5,
    }).connect(tickFilter1920);

    this.tickFilter2022 = new Tone.Filter({
      type: 'bandpass',
      frequency: 760,
      Q: 1.8,
    }).connect(this.bus2022);

    this.tickWood2022 = new Tone.MembraneSynth({
      pitchDecay: 0.01,
      octaves: 1.8,
      oscillator: { type: 'sine' },
      envelope: { attack: 0.004, decay: 0.055, sustain: 0, release: 0.045 },
      volume: -23.5,
    }).connect(this.tickFilter2022);
  }

  private computeEffectiveMasterGain(): number {
    if (this.muted || this.musicVolume <= 0.001) return 0;
    // Slightly gentler in lobby; elegant subtle background cushion during gameplay
    const lobbyScale = this.inLobby ? 0.68 : 1.0;
    return this.musicVolume * 0.46 * lobbyScale;
  }

  private applyMasterGain(rampSec = 0.25) {
    if (!this.masterGain) return;
    this.masterGain.gain.rampTo(this.computeEffectiveMasterGain(), rampSec);
  }

  /** Must be called from a user gesture (pointerdown / keydown) */
  public async start() {
    if (typeof window === 'undefined') return;
    this.ensureGraph();
    try {
      await Tone.start();
    } catch {
      // Ignore autoplay errors until next user gesture
      return;
    }

    if (!this.started) {
      this.started = true;
      this.buildRoomComposition(this.currentRoom);
      Tone.getTransport().start('+0.06');
    } else if (Tone.getTransport().state !== 'started') {
      Tone.getTransport().start('+0.04');
    }

    this.applyEraMix(this.currentYear, 0.25);
    this.applyMasterGain(0.35);
  }

  public setMuted(muted: boolean) {
    this.muted = muted;
    this.applyMasterGain(0.18);
  }

  public setMusicVolume(volume: number) {
    this.musicVolume = Math.max(0, Math.min(1, volume));
    this.applyMasterGain(0.15);
  }

  public setInLobby(inLobby: boolean) {
    this.inLobby = inLobby;
    this.applyMasterGain(0.45);
  }

  public setStudyClockRestored(restored: boolean) {
    this.studyClockRestored = restored;
    if (this.tickFilter2022) {
      this.tickFilter2022.frequency.rampTo(restored ? 1050 : 760, 0.6);
    }
  }

  /**
   * Seamless vertical crossfade (~450ms) between 1920 and 2022 on the SAME clock.
   * Never restarts playback or drops a beat!
   */
  public setEra(year: TimelineYear) {
    this.currentYear = year;
    this.applyEraMix(year, 0.45);
  }

  private applyEraMix(year: TimelineYear, rampSec: number) {
    if (!this.bus1920 || !this.bus2022 || !this.celloFilter) return;
    const is1920 = year === '1920';
    this.bus1920.gain.rampTo(is1920 ? 1.0 : 0.0, rampSec);
    this.bus2022.gain.rampTo(is1920 ? 0.0 : 1.0, rampSec);
    // Cello warms slightly in 1920, darkens & recedes gently in 2022
    this.celloFilter.frequency.rampTo(is1920 ? 940 : 600, rampSec);
  }

  /** Switches soundtrack seamlessly when moving between Room 1 (Parlor) and Room 2 (Study) */
  public setRoom(roomId: RoomId, year: TimelineYear) {
    this.currentYear = year;
    this.inLobby = false;
    if (roomId === 'room2') {
      this.studyClockRestored = false;
    }

    if (!this.started) {
      this.currentRoom = roomId;
      return;
    }

    if (this.currentRoom !== roomId) {
      this.currentRoom = roomId;
      // Gentle dip, swap musical score, swell smoothly back in
      if (this.masterGain) {
        this.masterGain.gain.rampTo(0.001, 0.28);
      }
      window.setTimeout(() => {
        if (!this.started) return;
        this.buildRoomComposition(this.currentRoom);
        this.applyEraMix(this.currentYear, 0.35);
        this.applyMasterGain(0.65);
      }, 300);
    } else {
      this.applyEraMix(year, 0.45);
      this.applyMasterGain(0.45);
    }
  }

  private clearParts() {
    for (const p of this.activeParts) {
      try {
        p.stop();
        p.dispose();
      } catch {
        // ignore cleanup race
      }
    }
    this.activeParts = [];
  }

  /** Humanizes velocity (±10%) and adds organic micro-timing rubato (+4..19ms) */
  private humanize(time: number, baseVel: number, accent = 1.0, maxDelayMs = 16) {
    const jitterSec = (0.003 + Math.random() * (maxDelayMs / 1000));
    const velJitter = 0.91 + Math.random() * 0.18;
    const velocity = Math.max(0.08, Math.min(0.95, baseVel * accent * velJitter));
    return { t: time + jitterSec, velocity };
  }

  private buildRoomComposition(roomId: RoomId) {
    const transport = Tone.getTransport();
    this.clearParts();
    transport.cancel(0);

    if (roomId === 'room1') {
      this.buildParlorWaltz();
    } else {
      this.buildStudyClockworkNocturne();
    }
  }

  // ============================================================================
  // ROOM 1 · IL SALOTTO — Intimate Chamber Waltz (3/4, 92 BPM, D minor)
  // ============================================================================
  private buildParlorWaltz() {
    const transport = Tone.getTransport();
    transport.timeSignature = [3, 4];
    transport.bpm.value = 92;

    const loopLen = '16m';

    // 1. Shared Velvet Cello Foundation (sustained warm bass + tender inner fifth/third)
    const celloScore: ScheduledNote[] = [
      // Phrase A: Dm9 -> Bbmaj7 -> Gm7 -> A7sus4 / A7
      { time: '0:0:0', note: ['D2', 'A2'], duration: '2n.', velocity: 0.62, accent: 1.06 },
      { time: '1:0:0', note: ['Bb1', 'F2'], duration: '2n.', velocity: 0.56, accent: 1.0 },
      { time: '2:0:0', note: ['G2', 'D3'], duration: '2n.', velocity: 0.58, accent: 1.02 },
      { time: '3:0:0', note: ['A2', 'E3'], duration: '2n', velocity: 0.55, accent: 0.98 },
      { time: '3:2:0', note: ['A2', 'C#3'], duration: '4n', velocity: 0.48 },
      // Phrase B: Dm -> Fmaj7 -> Gm9 -> C7 -> Fmaj7
      { time: '4:0:0', note: ['D2', 'A2'], duration: '2n.', velocity: 0.64, accent: 1.08 },
      { time: '5:0:0', note: ['F2', 'C3'], duration: '2n.', velocity: 0.6, accent: 1.04 },
      { time: '6:0:0', note: ['G2', 'D3'], duration: '2n.', velocity: 0.56 },
      { time: '7:0:0', note: ['C2', 'G2'], duration: '2n.', velocity: 0.58, accent: 1.02 },
      // Phrase C: Bbmaj7 -> Am7 -> Gm7 -> Dm/F
      { time: '8:0:0', note: ['Bb1', 'F2'], duration: '2n.', velocity: 0.62, accent: 1.05 },
      { time: '9:0:0', note: ['A1', 'E2'], duration: '2n.', velocity: 0.55 },
      { time: '10:0:0', note: ['G2', 'D3'], duration: '2n.', velocity: 0.56 },
      { time: '11:0:0', note: ['F2', 'D3'], duration: '2n.', velocity: 0.54 },
      // Phrase D: Edim7 -> A7 -> Dm9 -> A7sus4
      { time: '12:0:0', note: ['E2', 'Bb2'], duration: '2n.', velocity: 0.58 },
      { time: '13:0:0', note: ['A1', 'G2'], duration: '2n.', velocity: 0.54 },
      { time: '14:0:0', note: ['D2', 'A2'], duration: '2n.', velocity: 0.6, accent: 1.04 },
      { time: '15:0:0', note: ['A1', 'E2'], duration: '2n.', velocity: 0.46 },
    ];

    const celloPart = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 18);
      this.celloShared?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, celloScore);
    celloPart.loop = true;
    celloPart.loopEnd = loopLen;
    celloPart.start(0);
    this.activeParts.push(celloPart);

    // 2. 1920 Felt Piano Graceful Waltz Melody (lyrical, expressive phrasing with natural breath)
    const piano1920Score: ScheduledNote[] = [
      // Phrase A
      { time: '0:0:0', note: 'A4', duration: '2n', velocity: 0.64, accent: 1.1 },
      { time: '0:2:0', note: 'F4', duration: '4n', velocity: 0.5 },
      { time: '1:0:0', note: 'D4', duration: '4n.', velocity: 0.58, accent: 1.05 },
      { time: '1:1:2', note: 'F4', duration: '8n', velocity: 0.48 },
      { time: '1:2:0', note: 'A4', duration: '4n', velocity: 0.54 },
      { time: '2:0:0', note: 'G4', duration: '2n', velocity: 0.6, accent: 1.06 },
      { time: '2:2:0', note: 'Bb4', duration: '4n', velocity: 0.52 },
      { time: '3:0:0', note: 'A4', duration: '2n', velocity: 0.58, accent: 1.04 },
      { time: '3:2:0', note: 'E4', duration: '4n', velocity: 0.46 },

      // Phrase B (warm major sunlight opening)
      { time: '4:0:0', note: 'F4', duration: '4n.', velocity: 0.62, accent: 1.08 },
      { time: '4:1:2', note: 'G4', duration: '8n', velocity: 0.52 },
      { time: '4:2:0', note: 'A4', duration: '4n', velocity: 0.58 },
      { time: '5:0:0', note: 'C5', duration: '2n', velocity: 0.68, accent: 1.12 },
      { time: '5:2:0', note: 'A4', duration: '4n', velocity: 0.52 },
      { time: '6:0:0', note: 'Bb4', duration: '4n.', velocity: 0.6, accent: 1.05 },
      { time: '6:1:2', note: 'A4', duration: '8n', velocity: 0.48 },
      { time: '6:2:0', note: 'G4', duration: '4n', velocity: 0.5 },
      { time: '7:0:0', note: 'E4', duration: '2n', velocity: 0.56, accent: 1.02 },
      { time: '7:2:0', note: 'G4', duration: '4n', velocity: 0.48 },

      // Phrase C (intimate parlor reflection)
      { time: '8:0:0', note: 'D5', duration: '2n', velocity: 0.66, accent: 1.1 },
      { time: '8:2:0', note: 'C5', duration: '4n', velocity: 0.52 },
      { time: '9:0:0', note: 'A4', duration: '4n.', velocity: 0.58, accent: 1.04 },
      { time: '9:1:2', note: 'G4', duration: '8n', velocity: 0.48 },
      { time: '9:2:0', note: 'E4', duration: '4n', velocity: 0.5 },
      { time: '10:0:0', note: 'F4', duration: '2n', velocity: 0.58, accent: 1.04 },
      { time: '10:2:0', note: 'G4', duration: '4n', velocity: 0.5 },
      { time: '11:0:0', note: 'A4', duration: '2n.', velocity: 0.56, accent: 1.02 },

      // Phrase D (tender sighing return)
      { time: '12:0:0', note: 'Bb4', duration: '2n', velocity: 0.62, accent: 1.06 },
      { time: '12:2:0', note: 'G4', duration: '4n', velocity: 0.48 },
      { time: '13:0:0', note: 'E4', duration: '4n.', velocity: 0.54, accent: 1.02 },
      { time: '13:1:2', note: 'F4', duration: '8n', velocity: 0.46 },
      { time: '13:2:0', note: 'G4', duration: '4n', velocity: 0.5 },
      { time: '14:0:0', note: 'F4', duration: '2n', velocity: 0.56, accent: 1.04 },
      { time: '14:2:0', note: 'E4', duration: '4n', velocity: 0.45 },
      { time: '15:0:0', note: 'D4', duration: '2n.', velocity: 0.52, accent: 0.96 },
    ];

    const piano1920Part = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 18);
      this.feltPiano1920?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, piano1920Score);
    piano1920Part.loop = true;
    piano1920Part.loopEnd = loopLen;
    piano1920Part.start(0);
    this.activeParts.push(piano1920Part);

    // 3. 1920 Soft Plucked Harp Waltz Accompaniment (gentle lilt on beats 1-2-3)
    const parlorChords: string[][] = [
      ['D3', 'A3', 'F4'], // 0 Dm
      ['Bb2', 'F3', 'D4'], // 1 Bbmaj7
      ['G3', 'Bb3', 'F4'], // 2 Gm7
      ['A2', 'E3', 'C#4'], // 3 A7
      ['D3', 'A3', 'E4'], // 4 Dm9
      ['F3', 'A3', 'E4'], // 5 Fmaj7
      ['G3', 'A3', 'D4'], // 6 Gm9
      ['C3', 'G3', 'Bb3'], // 7 C7
      ['Bb2', 'F3', 'A3'], // 8 Bbmaj7
      ['A2', 'E3', 'C4'], // 9 Am7
      ['G3', 'Bb3', 'D4'], // 10 Gm7
      ['F3', 'A3', 'D4'], // 11 Dm/F
      ['E3', 'G3', 'Bb3'], // 12 Edim7
      ['A2', 'E3', 'G3'], // 13 A7
      ['D3', 'A3', 'E4'], // 14 Dm9
      ['A2', 'D3', 'E3'], // 15 A7sus4
    ];

    const harpEvents: ScheduledNote[] = [];
    parlorChords.forEach((triad, bar) => {
      harpEvents.push({ time: `${bar}:0:0`, note: triad[0], duration: '2n', velocity: 0.44, accent: 1.06 });
      harpEvents.push({ time: `${bar}:1:0`, note: triad[1], duration: '4n', velocity: 0.36, accent: 0.92 });
      harpEvents.push({ time: `${bar}:2:0`, note: triad[2], duration: '4n', velocity: 0.34, accent: 0.88 });
      // Occasional delicate arpeggio ornament on beat 2.5 in bars 3, 7, 11, 15
      if (bar % 4 === 3) {
        harpEvents.push({ time: `${bar}:1:2`, note: triad[2], duration: '8n', velocity: 0.28 });
      }
    });

    const harp1920Part = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 15);
      this.harp1920?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, harpEvents);
    harp1920Part.loop = true;
    harp1920Part.loopEnd = loopLen;
    harp1920Part.start(0);
    this.activeParts.push(harp1920Part);

    // 4. 2022 Stripped & Suspended Felt Piano (same exact progression, sparse nocturnal breath)
    const piano2022Events: ScheduledNote[] = [];
    parlorChords.forEach((triad, bar) => {
      // Soft hazy chord bloom on beat 1 of every bar, plus an occasional quiet floating third on beat 3
      piano2022Events.push({
        time: `${bar}:0:0`,
        note: [triad[0], triad[2]],
        duration: '2n.',
        velocity: 0.42,
        accent: bar % 2 === 0 ? 1.04 : 0.92,
      });
      if (bar % 2 === 1) {
        piano2022Events.push({
          time: `${bar}:2:0`,
          note: triad[1],
          duration: '2n',
          velocity: 0.3,
        });
      }
    });

    const piano2022Part = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 20);
      this.feltPiano2022?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, piano2022Events);
    piano2022Part.loop = true;
    piano2022Part.loopEnd = loopLen;
    piano2022Part.start(0);
    this.activeParts.push(piano2022Part);

    // 5. 2022 Sparse Antique Carillon / Celesta Echoes (delicate memory fragments!)
    const celesta2022Score: ScheduledNote[] = [
      { time: '0:2:0', note: 'A5', duration: '2n', velocity: 0.34 },
      { time: '1:2:0', note: 'F5', duration: '2n', velocity: 0.28 },
      { time: '3:1:0', note: 'E5', duration: '2n', velocity: 0.3 },
      { time: '5:0:0', note: 'C6', duration: '2n.', velocity: 0.32 },
      { time: '5:2:0', note: 'A5', duration: '2n', velocity: 0.26 },
      { time: '7:2:0', note: 'G5', duration: '2n', velocity: 0.28 },
      { time: '8:1:0', note: 'D6', duration: '2n', velocity: 0.32 },
      { time: '9:2:0', note: 'E5', duration: '2n', velocity: 0.26 },
      { time: '11:1:0', note: 'A5', duration: '2n.', velocity: 0.3 },
      { time: '13:2:0', note: 'G5', duration: '2n', velocity: 0.26 },
      { time: '14:2:0', note: 'F5', duration: '2n', velocity: 0.28 },
      { time: '15:1:0', note: 'D5', duration: '2n.', velocity: 0.24 },
    ];

    const celestaPart = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, 1.0, 18);
      this.celesta2022?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, celesta2022Score);
    celestaPart.loop = true;
    celestaPart.loopEnd = loopLen;
    celestaPart.start(0);
    this.activeParts.push(celestaPart);
  }

  // ============================================================================
  // ROOM 2 · LO STUDIO — Clockwork Nocturne (6/8 compound feel, 74 BPM dotted-quarter, G minor)
  // ============================================================================
  private buildStudyClockworkNocturne() {
    const transport = Tone.getTransport();
    // 6/8 at dotted-quarter = 74 BPM => quarter-note equivalent = 111 BPM, 3/4-like 6 eighth-note grid per bar
    transport.timeSignature = [6, 8];
    transport.bpm.value = 111;

    const loopLen = '12m';

    // 1. Braided Pendulum Clockwork Pulse (beats 1 & 4 of every 6/8 bar = steady 74 BPM pendulum!)
    let tickToggle = 0;
    const clockLoop = new Tone.Loop((time) => {
      const isTick = tickToggle % 2 === 0;
      tickToggle++;

      // 1920: crisp warm mahogany pendulum tick-tock locked to the musical meter
      this.tickWood1920?.triggerAttackRelease(
        isTick ? 'B4' : 'F#4',
        '32n',
        time + 0.002,
        isTick ? 0.52 : 0.4,
      );

      // 2022: muffled, slightly hesitant/irregular when the counterweight is jammed; steady once restored!
      if (this.studyClockRestored) {
        this.tickWood2022?.triggerAttackRelease(
          isTick ? 'A4' : 'E4',
          '32n',
          time + 0.004,
          isTick ? 0.46 : 0.36,
        );
      } else {
        // Subtle antique fatigue: occasional skipped soft tock + 18-48ms hesitant drag
        if (Math.random() > 0.16) {
          const dragSec = 0.014 + Math.random() * 0.036;
          this.tickWood2022?.triggerAttackRelease(
            isTick ? 'G#4' : 'D#4',
            '32n',
            time + dragSec,
            isTick ? 0.34 : 0.24,
          );
        }
      }
    }, '4n.'); // dotted quarter = 3 eighth notes = exact pendulum half-swing in 6/8!
    clockLoop.start(0);
    this.activeParts.push(clockLoop);

    // 2. Shared Velvet Cello Long Bowed Lines (mysterious & noble G minor)
    const celloNocturne: ScheduledNote[] = [
      { time: '0:0:0', note: ['G2', 'D3'], duration: '2n.', velocity: 0.62, accent: 1.06 },
      { time: '1:0:0', note: ['Eb2', 'Bb2'], duration: '2n.', velocity: 0.58 },
      { time: '2:0:0', note: ['C2', 'G2'], duration: '2n.', velocity: 0.6, accent: 1.02 },
      { time: '3:0:0', note: ['D2', 'A2'], duration: '2n.', velocity: 0.56 },
      { time: '4:0:0', note: ['G2', 'D3'], duration: '2n.', velocity: 0.62, accent: 1.06 },
      { time: '5:0:0', note: ['F2', 'C3'], duration: '2n.', velocity: 0.58 },
      { time: '6:0:0', note: ['Eb2', 'Bb2'], duration: '2n.', velocity: 0.6 },
      { time: '7:0:0', note: ['D2', 'F#2'], duration: '2n.', velocity: 0.54 },
      { time: '8:0:0', note: ['Eb2', 'Bb2'], duration: '2n.', velocity: 0.62, accent: 1.04 },
      { time: '9:0:0', note: ['D2', 'Bb2'], duration: '2n.', velocity: 0.56 },
      { time: '10:0:0', note: ['C2', 'G2'], duration: '2n.', velocity: 0.58 },
      { time: '11:0:0', note: ['D2', 'A2'], duration: '2n.', velocity: 0.52 },
    ];

    const celloPart = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 18);
      this.celloShared?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, celloNocturne);
    celloPart.loop = true;
    celloPart.loopEnd = loopLen;
    celloPart.start(0);
    this.activeParts.push(celloPart);

    // 3. 1920 Plucked Chamber Bass & Sparse Harp Arpeggios (interlocking with the pendulum!)
    const studyChords: string[][] = [
      ['G2', 'D3', 'A3', 'Bb3'], // 0 Gm9
      ['Eb2', 'Bb2', 'G3', 'D4'], // 1 Ebmaj7
      ['C3', 'G3', 'D4', 'Eb4'], // 2 Cm9
      ['D2', 'A2', 'G3', 'F#3'], // 3 D7sus4 -> D7
      ['G2', 'D3', 'Bb3', 'D4'], // 4 Gm
      ['F2', 'C3', 'A3', 'D4'], // 5 F6
      ['Eb2', 'Bb2', 'G3', 'C4'], // 6 Eb6
      ['D2', 'A2', 'F#3', 'C4'], // 7 D7
      ['Eb2', 'Bb2', 'F3', 'G3'], // 8 Ebmaj9
      ['D2', 'Bb2', 'F3', 'G3'], // 9 Bb6/D
      ['C3', 'G3', 'Bb3', 'D4'], // 10 Cm9
      ['D2', 'A2', 'C4', 'G3'], // 11 D7sus4
    ];

    const harpNocturne: ScheduledNote[] = [];
    studyChords.forEach((ch, bar) => {
      // Plucked low pulse on beat 1 + gentle rising clockwork harp arpeggio
      harpNocturne.push({ time: `${bar}:0:0`, note: ch[0], duration: '4n.', velocity: 0.5, accent: 1.08 });
      harpNocturne.push({ time: `${bar}:0:2`, note: ch[1], duration: '4n', velocity: 0.36 });
      harpNocturne.push({ time: `${bar}:1:0`, note: ch[2], duration: '4n', velocity: 0.34 });
      harpNocturne.push({ time: `${bar}:1:2`, note: ch[3], duration: '4n.', velocity: 0.42, accent: 1.02 });
      if (bar % 2 === 0) {
        harpNocturne.push({ time: `${bar}:2:2`, note: ch[2], duration: '8n', velocity: 0.3 });
      }
    });

    const harpPart = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 14);
      this.harp1920?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, harpNocturne);
    harpPart.loop = true;
    harpPart.loopEnd = loopLen;
    harpPart.start(0);
    this.activeParts.push(harpPart);

    // 4. 1920 Felt Piano Mysterious Nocturne Melody
    const piano1920Nocturne: ScheduledNote[] = [
      { time: '0:0:0', note: 'D5', duration: '4n.', velocity: 0.6, accent: 1.08 },
      { time: '0:1:2', note: 'Bb4', duration: '4n', velocity: 0.5 },
      { time: '0:2:2', note: 'A4', duration: '8n', velocity: 0.44 },
      { time: '1:0:0', note: 'G4', duration: '2n.', velocity: 0.56, accent: 1.04 },
      { time: '2:0:0', note: 'Eb5', duration: '4n.', velocity: 0.62, accent: 1.08 },
      { time: '2:1:2', note: 'D5', duration: '4n', velocity: 0.52 },
      { time: '2:2:2', note: 'C5', duration: '8n', velocity: 0.46 },
      { time: '3:0:0', note: 'A4', duration: '2n.', velocity: 0.54, accent: 1.0 },

      { time: '4:0:0', note: 'Bb4', duration: '4n.', velocity: 0.58, accent: 1.06 },
      { time: '4:1:2', note: 'C5', duration: '4n', velocity: 0.52 },
      { time: '4:2:2', note: 'D5', duration: '8n', velocity: 0.48 },
      { time: '5:0:0', note: 'F5', duration: '4n.', velocity: 0.64, accent: 1.1 },
      { time: '5:1:2', note: 'D5', duration: '4n.', velocity: 0.5 },
      { time: '6:0:0', note: 'C5', duration: '4n.', velocity: 0.56, accent: 1.04 },
      { time: '6:1:2', note: 'Bb4', duration: '4n.', velocity: 0.48 },
      { time: '7:0:0', note: 'A4', duration: '2n.', velocity: 0.52 },

      { time: '8:0:0', note: 'G4', duration: '4n.', velocity: 0.56, accent: 1.04 },
      { time: '8:1:2', note: 'D5', duration: '4n.', velocity: 0.54 },
      { time: '9:0:0', note: 'Bb4', duration: '2n.', velocity: 0.52 },
      { time: '10:0:0', note: 'Eb5', duration: '4n.', velocity: 0.58, accent: 1.06 },
      { time: '10:1:2', note: 'C5', duration: '4n', velocity: 0.48 },
      { time: '10:2:2', note: 'Bb4', duration: '8n', velocity: 0.44 },
      { time: '11:0:0', note: 'A4', duration: '2n.', velocity: 0.5, accent: 0.96 },
    ];

    const piano1920Part = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 17);
      this.feltPiano1920?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, piano1920Nocturne);
    piano1920Part.loop = true;
    piano1920Part.loopEnd = loopLen;
    piano1920Part.start(0);
    this.activeParts.push(piano1920Part);

    // 5. 2022 Suspended Lunar Felt Piano + Rare Celesta Echoes (same harmony & clock)
    const piano2022Nocturne: ScheduledNote[] = [];
    studyChords.forEach((ch, bar) => {
      piano2022Nocturne.push({
        time: `${bar}:0:0`,
        note: [ch[1], ch[3]],
        duration: '2n.',
        velocity: 0.4,
        accent: bar % 2 === 0 ? 1.04 : 0.9,
      });
    });

    const piano2022Part = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, ev.accent ?? 1.0, 20);
      this.feltPiano2022?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, piano2022Nocturne);
    piano2022Part.loop = true;
    piano2022Part.loopEnd = loopLen;
    piano2022Part.start(0);
    this.activeParts.push(piano2022Part);

    const celestaNocturne: ScheduledNote[] = [
      { time: '0:1:2', note: 'D6', duration: '2n', velocity: 0.34 },
      { time: '1:2:0', note: 'Bb5', duration: '2n', velocity: 0.28 },
      { time: '2:1:2', note: 'G5', duration: '2n', velocity: 0.3 },
      { time: '3:1:2', note: 'A5', duration: '2n', velocity: 0.28 },
      { time: '5:0:0', note: 'F6', duration: '2n', velocity: 0.32 },
      { time: '6:1:2', note: 'C6', duration: '2n', velocity: 0.28 },
      { time: '8:1:2', note: 'D6', duration: '2n', velocity: 0.3 },
      { time: '10:1:2', note: 'Eb6', duration: '2n', velocity: 0.32 },
      { time: '11:1:2', note: 'A5', duration: '2n.', velocity: 0.26 },
    ];

    const celestaPart = new Tone.Part((time, ev: ScheduledNote) => {
      const { t, velocity } = this.humanize(time, ev.velocity, 1.0, 18);
      this.celesta2022?.triggerAttackRelease(ev.note, ev.duration, t, velocity);
    }, celestaNocturne);
    celestaPart.loop = true;
    celestaPart.loopEnd = loopLen;
    celestaPart.start(0);
    this.activeParts.push(celestaPart);
  }

  /**
   * Key-coherent musical stingers / phrases triggered on puzzle milestones.
   * Always tuned to the room's tonality (D minor -> D major in Room 1, G minor -> G major in Room 2).
   */
  public playMusicalAccent(type: MusicalAccentType, roomId: RoomId) {
    if (this.muted || this.musicVolume <= 0.01) return;
    this.ensureGraph();
    if (!this.accentPiano || !this.accentHarp) return;

    const now = Tone.now() + 0.015;

    if (type === 'ivy_grow') {
      // Ascending Dorian botanical harp & felt piano bloom in D minor
      const notes = ['D4', 'F4', 'A4', 'C5', 'E5'];
      notes.forEach((n, i) => {
        const t = now + i * 0.115 + Math.random() * 0.012;
        this.accentHarp?.triggerAttackRelease(n, '2n', t, 0.56 - i * 0.04);
        if (i === 0 || i === 4) {
          this.accentPiano?.triggerAttackRelease(n, '2n.', t + 0.02, 0.44);
        }
      });
    } else if (type === 'rope_snap') {
      // Dramatic low chamber pizzicato & dark harp cadence in G minor
      this.accentPiano?.triggerAttackRelease(['G2', 'D3'], '2n.', now + 0.18, 0.62);
      ['G3', 'Bb3', 'D4', 'F4'].forEach((n, i) => {
        this.accentHarp?.triggerAttackRelease(n, '2n', now + 0.22 + i * 0.075, 0.52);
      });
    } else if (type === 'notebook_echo') {
      // Suspended lunar celesta + felt piano motif in G minor
      const notes = ['G5', 'Bb5', 'D6', 'A5'];
      notes.forEach((n, i) => {
        const t = now + 0.06 + i * 0.14 + Math.random() * 0.01;
        this.celesta2022?.triggerAttackRelease(n, '2n', t, 0.52);
        this.accentHarp?.triggerAttackRelease(n.replace('6', '5').replace('5', '4'), '2n', t + 0.015, 0.34);
      });
    } else if (type === 'chest_open') {
      // Tender parlor D minor -> D major 9 cadence as the chest unlocks
      this.accentPiano?.triggerAttackRelease(['D3', 'A3', 'F#4'], '1n', now + 0.08, 0.62);
      ['A4', 'C#5', 'E5', 'F#5'].forEach((n, i) => {
        this.accentHarp?.triggerAttackRelease(n, '2n.', now + 0.14 + i * 0.09, 0.54);
      });
    } else if (type === 'clock_chime') {
      // Stately G major / Dorian chamber chime cadence when the pendulum wakes
      this.accentPiano?.triggerAttackRelease(['G2', 'D3', 'B3'], '1n', now + 0.05, 0.64);
      ['D4', 'G4', 'A4', 'B4'].forEach((n, i) => {
        this.accentHarp?.triggerAttackRelease(n, '2n.', now + 0.18 + i * 0.12, 0.5);
      });
    } else if (type === 'door_unlock') {
      // Warm enveloping chamber resolution chord (Dmaj9 in Room 1, Gmaj9 in Room 2)
      const chord =
        roomId === 'room1'
          ? ['D3', 'A3', 'E4', 'F#4', 'A4', 'C#5', 'E5']
          : ['G2', 'D3', 'A3', 'B3', 'D4', 'F#4', 'A4'];

      this.celloShared?.triggerAttackRelease([chord[0], chord[1]], '1m', now, 0.65);
      chord.forEach((n, i) => {
        const t = now + i * 0.072 + Math.random() * 0.012;
        if (i < 4) {
          this.accentPiano?.triggerAttackRelease(n, '1m', t, 0.58 - i * 0.04);
        }
        this.accentHarp?.triggerAttackRelease(n, '2n.', t + 0.015, 0.48 - i * 0.03);
      });
    }
  }
}
