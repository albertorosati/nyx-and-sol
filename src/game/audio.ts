import * as Tone from 'tone';
import { AcousticMusicEngine } from './musicEngine';
import { CatId, RoomId, TimelineYear } from './types';

export type PawSurface =
  | 'parquet'
  | 'carpet'
  | 'wood_furniture'
  | 'ivy'
  | 'paper'
  | 'tile'
  | 'damp_moss';

/**
 * Unified Acoustic Audio & Realistic Feline Foley Engine for Nyx & Sol:
 * - Delegates adaptive original chamber soundtracks (Room 1 Waltz, Room 2 Clockwork Nocturne) to Tone.js
 * - Synthesizes realistic surface-aware feline footsteps, jumps, two-stage landings,
 *   natural dual-formant meows with cross-era echo, environmental beds (hearth crackle / rain & breeze),
 *   and physical object foley — ZERO 8-bit/chiptune, ZERO square or harsh sawtooth waves.
 */
class NyxSolAudioEngine {
  private music = new AcousticMusicEngine();

  private ctx: AudioContext | null = null;
  private sfxMasterGain: GainNode | null = null;
  private sfxCompressor: DynamicsCompressorNode | null = null;
  private noiseBuffer: AudioBuffer | null = null;

  private muted = false;
  private musicVolume = 0.72;
  private sfxVolume = 0.85;

  // Dual-timeline environmental beds (1956 cozy hearth & warm parlor vinyl/radio <-> 2056 rain & hollow air draft)
  private ambienceStarted = false;
  private hearthGain: GainNode | null = null;
  private kettleGain: GainNode | null = null;
  private radioVinylGain: GainNode | null = null;
  private rainGain: GainNode | null = null;
  private windGain: GainNode | null = null;
  private crackleTimer: number | null = null;

  private currentYear: TimelineYear = '1956';
  private currentRoom: RoomId = 'room1';
  private inLobby = true;

  private ensureContext(): AudioContext | null {
    if (typeof window === 'undefined') return null;
    if (!this.ctx) {
      let rawCtx: AudioContext | null = null;
      try {
        const toneRaw = Tone.getContext().rawContext;
        if (toneRaw && typeof (toneRaw as AudioContext).createGain === 'function') {
          rawCtx = toneRaw as AudioContext;
        }
      } catch {
        rawCtx = null;
      }

      if (!rawCtx) {
        const AudioCtx =
          window.AudioContext ||
          (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
        if (!AudioCtx) return null;
        rawCtx = new AudioCtx();
      }

      this.ctx = rawCtx;

      // Gentle master dynamics & comfortable output level for foley SFX
      this.sfxCompressor = rawCtx.createDynamicsCompressor();
      this.sfxCompressor.threshold.value = -16;
      this.sfxCompressor.knee.value = 18;
      this.sfxCompressor.ratio.value = 3;
      this.sfxCompressor.attack.value = 0.008;
      this.sfxCompressor.release.value = 0.16;

      this.sfxMasterGain = rawCtx.createGain();
      this.sfxMasterGain.gain.value = this.computeSfxGain();
      this.sfxMasterGain.connect(this.sfxCompressor);
      this.sfxCompressor.connect(rawCtx.destination);

      this.noiseBuffer = this.createPinkNoiseBuffer(rawCtx, 3.5);
    }

    if (this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
    return this.ctx;
  }

  private computeSfxGain(): number {
    if (this.muted) return 0;
    return Math.max(0, Math.min(1, this.sfxVolume)) * 0.92;
  }

  private applySfxGain(tc = 0.08) {
    if (this.sfxMasterGain && this.ctx) {
      this.sfxMasterGain.gain.setTargetAtTime(this.computeSfxGain(), this.ctx.currentTime, tc);
    }
  }

  private createPinkNoiseBuffer(ctx: AudioContext, seconds: number): AudioBuffer {
    const length = Math.floor(ctx.sampleRate * seconds);
    const buffer = ctx.createBuffer(1, length, ctx.sampleRate);
    const data = buffer.getChannelData(0);
    let b0 = 0;
    let b1 = 0;
    let b2 = 0;
    let b3 = 0;
    let b4 = 0;
    let b5 = 0;
    let b6 = 0;
    for (let i = 0; i < length; i++) {
      const white = Math.random() * 2 - 1;
      b0 = 0.99886 * b0 + white * 0.0555179;
      b1 = 0.99332 * b1 + white * 0.0750759;
      b2 = 0.969 * b2 + white * 0.153852;
      b3 = 0.8665 * b3 + white * 0.3104856;
      b4 = 0.55 * b4 + white * 0.5329522;
      b5 = -0.7616 * b5 - white * 0.016898;
      data[i] = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.06;
      b6 = white * 0.115926;
    }
    return buffer;
  }

  /** Unlocks Tone.js + Web Audio cleanly on the first user click or keydown */
  public unlock() {
    void this.music.start();
    const ctx = this.ensureContext();
    if (!ctx) return;
    if (!this.ambienceStarted) {
      this.startAmbienceBeds(ctx);
    }
    this.applyAmbienceTargets(this.currentYear);
  }

  public setMuted(muted: boolean) {
    this.muted = muted;
    this.music.setMuted(muted);
    this.applySfxGain(0.1);
    if (!muted && this.ctx) {
      this.unlock();
    }
  }

  public isMuted() {
    return this.muted;
  }

  public setMusicVolume(volume: number) {
    this.musicVolume = Math.max(0, Math.min(1, volume));
    this.music.setMusicVolume(this.musicVolume);
  }

  public getMusicVolume() {
    return this.musicVolume;
  }

  public setSfxVolume(volume: number) {
    this.sfxVolume = Math.max(0, Math.min(1, volume));
    this.applySfxGain(0.08);
  }

  public getSfxVolume() {
    return this.sfxVolume;
  }

  public setLobbyState(inLobby: boolean) {
    this.inLobby = inLobby;
    this.music.setInLobby(inLobby);
    if (inLobby) {
      this.currentRoom = 'room1';
      this.currentYear = '1956';
      this.applyAmbienceTargets('1956');
    }
  }

  public setRoomContext(roomId: RoomId, year: TimelineYear) {
    this.currentRoom = roomId;
    this.currentYear = year;
    this.inLobby = false;
    this.music.setRoom(roomId, year);
    if (this.ctx && this.ctx.state === 'running') {
      if (!this.ambienceStarted) {
        this.startAmbienceBeds(this.ctx);
      }
      this.applyAmbienceTargets(year);
    }
  }

  public setStudyClockRestored(restored: boolean) {
    this.music.setStudyClockRestored(restored);
  }

  /** Crossfades BOTH the Tone.js adaptive score (~450ms) and environmental beds without restarting */
  public setTimelineAmbience(year: TimelineYear) {
    this.currentYear = year;
    this.music.setEra(year);
    if (this.muted || !this.ctx || this.ctx.state !== 'running') return;
    if (!this.ambienceStarted) {
      this.startAmbienceBeds(this.ctx);
    }
    this.applyAmbienceTargets(year);
  }

  // ============================================================================
  // ENVIRONMENTAL AMBIENCE BEDS (1920 Fireplace Crackle <-> 2022 Rain & Breeze)
  // ============================================================================
  private startAmbienceBeds(ctx: AudioContext) {
    if (this.ambienceStarted || !this.sfxMasterGain || !this.noiseBuffer) return;
    this.ambienceStarted = true;

    // 1. 1920 Warm Hearth Low Rumble
    const hearthSrc = ctx.createBufferSource();
    hearthSrc.buffer = this.noiseBuffer;
    hearthSrc.loop = true;
    const hearthFilter = ctx.createBiquadFilter();
    hearthFilter.type = 'lowpass';
    hearthFilter.frequency.value = 215;
    const hearthGain = ctx.createGain();
    hearthGain.gain.value = 0.0001;
    hearthSrc.connect(hearthFilter);
    hearthFilter.connect(hearthGain);
    hearthGain.connect(this.sfxMasterGain);
    hearthSrc.start();
    this.hearthGain = hearthGain;

    // 1b. 1920 Kitchen Cast-Iron Stove Kettle Soft Simmer Murmur
    const kettleSrc = ctx.createBufferSource();
    kettleSrc.buffer = this.noiseBuffer;
    kettleSrc.loop = true;
    const kettleBp = ctx.createBiquadFilter();
    kettleBp.type = 'bandpass';
    kettleBp.frequency.value = 1120;
    kettleBp.Q.value = 2.4;
    const kettleGain = ctx.createGain();
    kettleGain.gain.value = 0.0001;
    kettleSrc.connect(kettleBp);
    kettleBp.connect(kettleGain);
    kettleGain.connect(this.sfxMasterGain);
    kettleSrc.start();
    this.kettleGain = kettleGain;

    // 1c. 1956 Subtle Warm Vintage Tube-Radio / Vinyl Room Air (Parlor warmth, fades into 2056 damp air on Tab)
    const vinylSrc = ctx.createBufferSource();
    vinylSrc.buffer = this.noiseBuffer;
    vinylSrc.loop = true;
    const vinylBp = ctx.createBiquadFilter();
    vinylBp.type = 'bandpass';
    vinylBp.frequency.value = 1850;
    vinylBp.Q.value = 1.1;
    const vinylLp = ctx.createBiquadFilter();
    vinylLp.type = 'lowpass';
    vinylLp.frequency.value = 3200;
    const radioVinylGain = ctx.createGain();
    radioVinylGain.gain.value = 0.0001;
    vinylSrc.connect(vinylBp);
    vinylBp.connect(vinylLp);
    vinylLp.connect(radioVinylGain);
    radioVinylGain.connect(this.sfxMasterGain);
    vinylSrc.start();
    this.radioVinylGain = radioVinylGain;

    // 2. 2022 Gentle Rain against leaded glass
    const rainSrc = ctx.createBufferSource();
    rainSrc.buffer = this.noiseBuffer;
    rainSrc.loop = true;
    const rainHp = ctx.createBiquadFilter();
    rainHp.type = 'highpass';
    rainHp.frequency.value = 1450;
    const rainLp = ctx.createBiquadFilter();
    rainLp.type = 'lowpass';
    rainLp.frequency.value = 4100;
    const rainGain = ctx.createGain();
    rainGain.gain.value = 0.0001;
    rainSrc.connect(rainHp);
    rainHp.connect(rainLp);
    rainLp.connect(rainGain);
    rainGain.connect(this.sfxMasterGain);
    rainSrc.start();
    this.rainGain = rainGain;

    // 3. 2022 Soft Nocturnal Breeze Sigh
    const windSrc = ctx.createBufferSource();
    windSrc.buffer = this.noiseBuffer;
    windSrc.loop = true;
    const windFilter = ctx.createBiquadFilter();
    windFilter.type = 'bandpass';
    windFilter.frequency.value = 320;
    windFilter.Q.value = 2.4;

    const windLfo = ctx.createOscillator();
    windLfo.type = 'sine';
    windLfo.frequency.value = 0.095;
    const windLfoDepth = ctx.createGain();
    windLfoDepth.gain.value = 85;
    windLfo.connect(windLfoDepth);
    windLfoDepth.connect(windFilter.frequency);
    windLfo.start();

    const windGain = ctx.createGain();
    windGain.gain.value = 0.0001;
    windSrc.connect(windFilter);
    windFilter.connect(windGain);
    windGain.connect(this.sfxMasterGain);
    windSrc.start();
    this.windGain = windGain;

    this.scheduleNextHearthCrackle();
  }

  private scheduleNextHearthCrackle() {
    if (typeof window === 'undefined') return;
    if (this.crackleTimer !== null) {
      window.clearTimeout(this.crackleTimer);
    }
    const delayMs = 280 + Math.random() * 680;
    this.crackleTimer = window.setTimeout(() => {
      this.crackleTimer = null;
      if (!this.muted && this.ctx && this.ctx.state === 'running') {
        if (this.currentYear === '1956' && this.currentRoom === 'room1') {
          this.playHearthCracklePop();
          if (Math.random() < 0.34) this.playSoftVinylDustTick();
        } else if (this.currentYear === '1956' && this.currentRoom === 'room3') {
          if (Math.random() < 0.55) this.playKettleSimmerBubble();
        } else if (this.currentYear === '2056' && this.currentRoom === 'room3') {
          if (Math.random() < 0.42) this.playKitchenRainDropPlink();
        } else if (this.currentYear === '1956' && this.currentRoom === 'room4') {
          if (Math.random() < 0.48) this.playSoftVinylDustTick();
        }
      }
      this.scheduleNextHearthCrackle();
    }, delayMs);
  }

  /** Delicate, barely-there 1956 vinyl dust micro-tick in the warm parlor radio mix */
  private playSoftVinylDustTick() {
    if (!this.ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const ctx = this.ctx;
    const now = ctx.currentTime;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.value = 2400 + Math.random() * 1400;
    bp.Q.value = 5.5;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.0001, now);
    g.gain.linearRampToValueAtTime(0.007 + Math.random() * 0.006, now + 0.002);
    g.gain.exponentialRampToValueAtTime(0.0001, now + 0.011);
    src.connect(bp);
    bp.connect(g);
    g.connect(this.sfxMasterGain);
    src.start(now, Math.random() * 2.2, 0.016);
  }

  private playKettleSimmerBubble() {
    if (!this.ctx || !this.sfxMasterGain) return;
    const ctx = this.ctx;
    const now = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sine';
    const f0 = 320 + Math.random() * 210;
    osc.frequency.setValueAtTime(f0, now);
    osc.frequency.exponentialRampToValueAtTime(f0 * 1.48, now + 0.042);
    g.gain.setValueAtTime(0.0001, now);
    g.gain.linearRampToValueAtTime(0.011 + Math.random() * 0.008, now + 0.01);
    g.gain.exponentialRampToValueAtTime(0.0001, now + 0.048);
    osc.connect(g);
    g.connect(this.sfxMasterGain);
    osc.start(now);
    osc.stop(now + 0.055);
  }

  private playKitchenRainDropPlink() {
    if (!this.ctx || !this.sfxMasterGain) return;
    const ctx = this.ctx;
    const now = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sine';
    const f0 = 920 + Math.random() * 580;
    osc.frequency.setValueAtTime(f0, now);
    osc.frequency.exponentialRampToValueAtTime(f0 * 1.56, now + 0.055);
    g.gain.setValueAtTime(0.0001, now);
    g.gain.linearRampToValueAtTime(0.018 + Math.random() * 0.014, now + 0.005);
    g.gain.exponentialRampToValueAtTime(0.0001, now + 0.075);
    osc.connect(g);
    g.connect(this.sfxMasterGain);
    osc.start(now);
    osc.stop(now + 0.085);
  }

  private playHearthCracklePop() {
    if (!this.ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const ctx = this.ctx;
    const now = ctx.currentTime;

    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer;
    const filter = ctx.createBiquadFilter();
    filter.type = 'bandpass';
    filter.frequency.value = 1650 + Math.random() * 1950;
    filter.Q.value = 3.8;

    const gain = ctx.createGain();
    const peak = 0.014 + Math.random() * 0.02;
    const dur = 0.016 + Math.random() * 0.024;
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(peak, now + 0.003);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + dur);

    src.connect(filter);
    filter.connect(gain);
    gain.connect(this.sfxMasterGain);
    src.start(now, Math.random() * 2.4, dur + 0.01);
  }

  private applyAmbienceTargets(year: TimelineYear) {
    if (!this.ctx || !this.hearthGain || !this.rainGain || !this.windGain) return;
    const now = this.ctx.currentTime;
    const isPast = year === '1956';
    const isParlor = this.currentRoom === 'room1';
    const isKitchen = this.currentRoom === 'room3';
    const isMusicRoom = this.currentRoom === 'room4';
    const lobbyScale = this.inLobby ? 0.65 : 1.0;

    // 450ms smooth crossfade matching Tone.js vertical soundtrack transition
    this.hearthGain.gain.setTargetAtTime(
      isPast ? (isParlor ? 0.052 : isKitchen ? 0.036 : isMusicRoom ? 0.012 : 0.018) * lobbyScale : 0.0001,
      now,
      0.16,
    );
    if (this.kettleGain) {
      this.kettleGain.gain.setTargetAtTime(
        isPast && isKitchen ? 0.028 * lobbyScale : 0.0001,
        now,
        0.18,
      );
    }
    if (this.radioVinylGain) {
      this.radioVinylGain.gain.setTargetAtTime(
        isPast && isMusicRoom
          ? 0.022 * lobbyScale
          : isPast && isParlor
            ? 0.019 * lobbyScale
            : isPast && isKitchen
              ? 0.009 * lobbyScale
              : 0.0001,
        now,
        0.16,
      );
    }
    this.rainGain.gain.setTargetAtTime(
      isPast ? 0.0001 : (isKitchen ? 0.038 : isMusicRoom ? 0.028 : 0.026) * lobbyScale,
      now,
      0.16,
    );
    this.windGain.gain.setTargetAtTime(isPast ? 0.0001 : 0.042 * lobbyScale, now, 0.18);
  }

  // ============================================================================
  // REALISTIC SURFACE-AWARE FELINE FOOTSTEPS, JUMPS & TWO-STAGE LANDINGS
  // ============================================================================

  /** Synthesizes one realistic paw touch on a specific physical surface at exact time `atTime` */
  private scheduleSurfacePawContact(
    ctx: AudioContext,
    dest: AudioNode,
    catId: CatId,
    surface: PawSurface,
    atTime: number,
    intensity: number,
    withClawClick: boolean,
  ) {
    if (!this.noiseBuffer) return;

    const pitchVar = 0.89 + Math.random() * 0.22;
    const volVar = 0.85 + Math.random() * 0.3;
    const catPitchBias = catId === 'nyx' ? 1.09 : 0.96; // Nyx slightly lighter/nimbler than Sol
    const amp = Math.max(0.003, intensity * volVar);

    if (surface === 'carpet') {
      // Muffled velvety paw-pad thump + soft textile brush, ZERO claw click
      const pad = ctx.createOscillator();
      const pGain = ctx.createGain();
      pad.type = 'sine';
      const f0 = 92 * catPitchBias * pitchVar;
      pad.frequency.setValueAtTime(f0, atTime);
      pad.frequency.exponentialRampToValueAtTime(f0 * 0.54, atTime + 0.038);
      pGain.gain.setValueAtTime(0.0001, atTime);
      pGain.gain.linearRampToValueAtTime(amp * 0.55, atTime + 0.006);
      pGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.044);
      pad.connect(pGain);
      pGain.connect(dest);
      pad.start(atTime);
      pad.stop(atTime + 0.05);

      const brush = ctx.createBufferSource();
      brush.buffer = this.noiseBuffer;
      const lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.value = 390 * pitchVar;
      const bGain = ctx.createGain();
      bGain.gain.setValueAtTime(0.0001, atTime);
      bGain.gain.linearRampToValueAtTime(amp * 0.42, atTime + 0.007);
      bGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.046);
      brush.connect(lp);
      lp.connect(bGain);
      bGain.connect(dest);
      brush.start(atTime, Math.random() * 2.6, 0.055);
      return;
    }

    if (surface === 'parquet') {
      // Soft rounded paw-pad wood thump
      const pad = ctx.createOscillator();
      const pGain = ctx.createGain();
      pad.type = 'sine';
      const f0 = 138 * catPitchBias * pitchVar;
      pad.frequency.setValueAtTime(f0, atTime);
      pad.frequency.exponentialRampToValueAtTime(f0 * 0.48, atTime + 0.032);
      pGain.gain.setValueAtTime(0.0001, atTime);
      pGain.gain.linearRampToValueAtTime(amp * 0.78, atTime + 0.004);
      pGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.038);
      pad.connect(pGain);
      pGain.connect(dest);
      pad.start(atTime);
      pad.stop(atTime + 0.042);

      // Subtle warm parquet plank resonance
      const plank = ctx.createBufferSource();
      plank.buffer = this.noiseBuffer;
      const bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.frequency.value = 720 * pitchVar;
      bp.Q.value = 1.6;
      const plGain = ctx.createGain();
      plGain.gain.setValueAtTime(0.0001, atTime);
      plGain.gain.linearRampToValueAtTime(amp * 0.42, atTime + 0.003);
      plGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.026);
      plank.connect(bp);
      bp.connect(plGain);
      plGain.connect(dest);
      plank.start(atTime, Math.random() * 2.6, 0.034);

      // Tiny realistic feline claw micro-tick on live wood (~5ms after pad)
      if (withClawClick) {
        const clawT = atTime + 0.004 + Math.random() * 0.005;
        const claw = ctx.createBufferSource();
        claw.buffer = this.noiseBuffer;
        const cBp = ctx.createBiquadFilter();
        cBp.type = 'bandpass';
        cBp.frequency.value = (2650 + Math.random() * 950) * catPitchBias;
        cBp.Q.value = 3.2;
        const cGain = ctx.createGain();
        cGain.gain.setValueAtTime(0.0001, clawT);
        cGain.gain.linearRampToValueAtTime(amp * 0.36, clawT + 0.0018);
        cGain.gain.exponentialRampToValueAtTime(0.0001, clawT + 0.013);
        claw.connect(cBp);
        cBp.connect(cGain);
        cGain.connect(dest);
        claw.start(clawT, Math.random() * 2.6, 0.018);
      }
      return;
    }

    if (surface === 'wood_furniture') {
      // Hollower, livelier resonant cabinet/table/shelf wood knock
      const body = ctx.createOscillator();
      const bGain = ctx.createGain();
      body.type = 'triangle';
      const f0 = 218 * catPitchBias * pitchVar;
      body.frequency.setValueAtTime(f0, atTime);
      body.frequency.exponentialRampToValueAtTime(f0 * 0.56, atTime + 0.044);
      const lp = ctx.createBiquadFilter();
      lp.type = 'lowpass';
      lp.frequency.value = 980;
      bGain.gain.setValueAtTime(0.0001, atTime);
      bGain.gain.linearRampToValueAtTime(amp * 0.88, atTime + 0.003);
      bGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.052);
      body.connect(lp);
      lp.connect(bGain);
      bGain.connect(dest);
      body.start(atTime);
      body.stop(atTime + 0.058);

      // Crisp hollow wood tap + subtle claw click
      const knock = ctx.createBufferSource();
      knock.buffer = this.noiseBuffer;
      const kBp = ctx.createBiquadFilter();
      kBp.type = 'bandpass';
      kBp.frequency.value = 1120 * pitchVar;
      kBp.Q.value = 2.8;
      const kGain = ctx.createGain();
      kGain.gain.setValueAtTime(0.0001, atTime);
      kGain.gain.linearRampToValueAtTime(amp * 0.54, atTime + 0.0025);
      kGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.028);
      knock.connect(kBp);
      kBp.connect(kGain);
      kGain.connect(dest);
      knock.start(atTime, Math.random() * 2.6, 0.036);

      if (withClawClick) {
        const clawT = atTime + 0.003;
        const claw = ctx.createBufferSource();
        claw.buffer = this.noiseBuffer;
        const cBp = ctx.createBiquadFilter();
        cBp.type = 'bandpass';
        cBp.frequency.value = 2950 * pitchVar;
        cBp.Q.value = 3.4;
        const cGain = ctx.createGain();
        cGain.gain.setValueAtTime(0.0001, clawT);
        cGain.gain.linearRampToValueAtTime(amp * 0.34, clawT + 0.0015);
        cGain.gain.exponentialRampToValueAtTime(0.0001, clawT + 0.012);
        claw.connect(cBp);
        cBp.connect(cGain);
        cGain.connect(dest);
        claw.start(clawT, Math.random() * 2.6, 0.016);
      }
      return;
    }

    if (surface === 'ivy') {
      // Soft mossy branch thump + crisp delicate leafy foliage rustle
      const branch = ctx.createOscillator();
      const brGain = ctx.createGain();
      branch.type = 'sine';
      const f0 = 152 * pitchVar;
      branch.frequency.setValueAtTime(f0, atTime);
      branch.frequency.exponentialRampToValueAtTime(f0 * 0.6, atTime + 0.034);
      brGain.gain.setValueAtTime(0.0001, atTime);
      brGain.gain.linearRampToValueAtTime(amp * 0.52, atTime + 0.004);
      brGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.04);
      branch.connect(brGain);
      brGain.connect(dest);
      branch.start(atTime);
      branch.stop(atTime + 0.045);

      const leaf = ctx.createBufferSource();
      leaf.buffer = this.noiseBuffer;
      const lBp = ctx.createBiquadFilter();
      lBp.type = 'bandpass';
      lBp.frequency.setValueAtTime(1750 * pitchVar, atTime);
      lBp.frequency.exponentialRampToValueAtTime(2650 * pitchVar, atTime + 0.065);
      lBp.Q.value = 1.9;
      const lGain = ctx.createGain();
      lGain.gain.setValueAtTime(0.0001, atTime);
      lGain.gain.linearRampToValueAtTime(amp * 0.85, atTime + 0.012);
      lGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.085);
      leaf.connect(lBp);
      lBp.connect(lGain);
      lGain.connect(dest);
      leaf.start(atTime, Math.random() * 2.5, 0.095);
      return;
    }

    if (surface === 'tile') {
      // Crisper terracotta / cotto tile paw tap + slightly brighter feline claw click
      const pad = ctx.createOscillator();
      const pGain = ctx.createGain();
      pad.type = 'sine';
      const f0 = 188 * catPitchBias * pitchVar;
      pad.frequency.setValueAtTime(f0, atTime);
      pad.frequency.exponentialRampToValueAtTime(f0 * 0.52, atTime + 0.024);
      pGain.gain.setValueAtTime(0.0001, atTime);
      pGain.gain.linearRampToValueAtTime(amp * 0.72, atTime + 0.0025);
      pGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.028);
      pad.connect(pGain);
      pGain.connect(dest);
      pad.start(atTime);
      pad.stop(atTime + 0.032);

      const tap = ctx.createBufferSource();
      tap.buffer = this.noiseBuffer;
      const bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.frequency.value = 1650 * pitchVar;
      bp.Q.value = 2.4;
      const tGain = ctx.createGain();
      tGain.gain.setValueAtTime(0.0001, atTime);
      tGain.gain.linearRampToValueAtTime(amp * 0.52, atTime + 0.002);
      tGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.019);
      tap.connect(bp);
      bp.connect(tGain);
      tGain.connect(dest);
      tap.start(atTime, Math.random() * 2.5, 0.024);

      if (withClawClick) {
        const clawT = atTime + 0.003;
        const claw = ctx.createBufferSource();
        claw.buffer = this.noiseBuffer;
        const cBp = ctx.createBiquadFilter();
        cBp.type = 'bandpass';
        cBp.frequency.value = (3450 + Math.random() * 950) * catPitchBias;
        cBp.Q.value = 3.8;
        const cGain = ctx.createGain();
        cGain.gain.setValueAtTime(0.0001, clawT);
        cGain.gain.linearRampToValueAtTime(amp * 0.48, clawT + 0.0014);
        cGain.gain.exponentialRampToValueAtTime(0.0001, clawT + 0.012);
        claw.connect(cBp);
        cBp.connect(cGain);
        cGain.connect(dest);
        claw.start(clawT, Math.random() * 2.5, 0.016);
      }
      return;
    }

    if (surface === 'damp_moss') {
      // Soft wet moss & damp fallen leaves rustle near the collapsed pantry grate in 2022
      const damp = ctx.createBufferSource();
      damp.buffer = this.noiseBuffer;
      const dBp = ctx.createBiquadFilter();
      dBp.type = 'bandpass';
      dBp.frequency.setValueAtTime(1180 * pitchVar, atTime);
      dBp.frequency.exponentialRampToValueAtTime(2150 * pitchVar, atTime + 0.068);
      dBp.Q.value = 1.3;
      const dGain = ctx.createGain();
      dGain.gain.setValueAtTime(0.0001, atTime);
      dGain.gain.linearRampToValueAtTime(amp * 0.96, atTime + 0.01);
      dGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.088);
      damp.connect(dBp);
      dBp.connect(dGain);
      dGain.connect(dest);
      damp.start(atTime, Math.random() * 2.5, 0.098);

      const wetPad = ctx.createOscillator();
      const wGain = ctx.createGain();
      wetPad.type = 'sine';
      wetPad.frequency.setValueAtTime(125 * pitchVar, atTime);
      wetPad.frequency.exponentialRampToValueAtTime(72 * pitchVar, atTime + 0.036);
      wGain.gain.setValueAtTime(0.0001, atTime);
      wGain.gain.linearRampToValueAtTime(amp * 0.48, atTime + 0.006);
      wGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.044);
      wetPad.connect(wGain);
      wGain.connect(dest);
      wetPad.start(atTime);
      wetPad.stop(atTime + 0.05);
      return;
    }

    // surface === 'paper' (desk papers & open moonlit notebook)
    this.scheduleSurfacePawContact(ctx, dest, catId, 'wood_furniture', atTime, intensity * 0.58, false);
    const paper = ctx.createBufferSource();
    paper.buffer = this.noiseBuffer;
    const pHp = ctx.createBiquadFilter();
    pHp.type = 'bandpass';
    pHp.frequency.setValueAtTime(2450 * pitchVar, atTime);
    pHp.frequency.exponentialRampToValueAtTime(3650 * pitchVar, atTime + 0.07);
    pHp.Q.value = 1.5;
    const pGain = ctx.createGain();
    pGain.gain.setValueAtTime(0.0001, atTime);
    pGain.gain.linearRampToValueAtTime(amp * 0.95, atTime + 0.009);
    pGain.gain.exponentialRampToValueAtTime(0.0001, atTime + 0.082);
    paper.connect(pHp);
    pHp.connect(pGain);
    pGain.connect(dest);
    paper.start(atTime, Math.random() * 2.5, 0.095);
  }

  /** Triggered strictly by the cat's real stride phase while moving on the ground or furniture */
  public playPawStep(
    catId: CatId,
    surface: PawSurface = 'parquet',
    speedNorm = 0.65,
    isSprinting = false,
  ) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;

    const clampedSpeed = Math.max(0.25, Math.min(1.25, speedNorm));
    const baseAmp = (isSprinting ? 0.056 : 0.036) * (0.65 + clampedSpeed * 0.45);
    const hasClaw = surface !== 'carpet' && (isSprinting || Math.random() < 0.72);
    this.scheduleSurfacePawContact(ctx, this.sfxMasterGain, catId, surface, ctx.currentTime, baseAmp, hasClaw);
  }

  /** Soft jump launch: gentle air lift whoosh + hind-paw push-off on the launch surface */
  public playJumpTakeoff(catId: CatId, surface: PawSurface = 'parquet') {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Surface hind-paw spring push-off
    this.scheduleSurfacePawContact(
      ctx,
      this.sfxMasterGain,
      catId,
      surface,
      now,
      surface === 'carpet' ? 0.048 : 0.058,
      surface !== 'carpet',
    );

    // 2. Subtle airy leap lift whoosh
    const air = ctx.createBufferSource();
    air.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.Q.value = 1.4;
    bp.frequency.setValueAtTime(380, now);
    bp.frequency.exponentialRampToValueAtTime(1120, now + 0.095);
    const aGain = ctx.createGain();
    aGain.gain.setValueAtTime(0.0001, now);
    aGain.gain.linearRampToValueAtTime(0.036, now + 0.022);
    aGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.11);
    air.connect(bp);
    bp.connect(aGain);
    aGain.connect(this.sfxMasterGain);
    air.start(now, Math.random() * 2.2, 0.13);
  }

  /**
   * Realistic two-stage feline landing:
   * Front paws touch down immediately, followed 50–65ms later by the hind paws settling,
   * scaled by fall height / impact velocity and adapted to the surface!
   */
  public playLanding(catId: CatId, surface: PawSurface = 'parquet', impactIntensity = 0.65) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    const imp = Math.max(0.28, Math.min(1.0, impactIntensity));
    const frontAmp = 0.042 + imp * 0.052;
    const hindDelay = 0.05 + Math.random() * 0.015; // 50-65ms realistic quadrupedal double-step
    const hindAmp = frontAmp * (0.78 + Math.random() * 0.12);

    // Front paws impact
    this.scheduleSurfacePawContact(ctx, this.sfxMasterGain, catId, surface, now, frontAmp, surface !== 'carpet');
    // Hind paws settle 50-65ms later
    this.scheduleSurfacePawContact(
      ctx,
      this.sfxMasterGain,
      catId,
      surface,
      now + hindDelay,
      hindAmp,
      surface !== 'carpet' && imp > 0.45,
    );
  }

  /** Subtle parchment flutter when brushing over desk papers or the Study notebook */
  public playPaperRustle(intensity = 0.7) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;
    const amp = 0.045 * Math.max(0.3, Math.min(1.2, intensity));

    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(2100 + Math.random() * 550, now);
    bp.frequency.exponentialRampToValueAtTime(3400 + Math.random() * 600, now + 0.11);
    bp.Q.value = 1.6;

    const gain = ctx.createGain();
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(amp, now + 0.016);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.125);

    src.connect(bp);
    bp.connect(gain);
    gain.connect(this.sfxMasterGain);
    src.start(now, Math.random() * 2.4, 0.14);
  }

  // ============================================================================
  // NATURAL DUAL-FORMANT FELINE MEOWS (WITH SUBTLE CROSS-ERA ECHO)
  // ============================================================================

  /** Natural dual-formant feline vocal synthesis: warmer/deeper for Sol, lighter/higher for Nyx */
  public playMeow(catId: CatId) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    this.triggerSingleFormantMeow(ctx, this.sfxMasterGain, catId, now, 1.0, false);
    // Subtle translucent echo resonating gently across the century ~185ms later
    this.triggerSingleFormantMeow(ctx, this.sfxMasterGain, catId, now + 0.185, 0.24, true);
  }

  private triggerSingleFormantMeow(
    ctx: AudioContext,
    dest: AudioNode,
    catId: CatId,
    startTime: number,
    gainScale: number,
    isEcho: boolean,
  ) {
    const isSol = catId === 'sol';
    const randPitch = 0.96 + Math.random() * 0.08;
    const dur = (isSol ? 0.44 : 0.36) * (isEcho ? 1.08 : 1.0);

    // Pitch contour: soft "m-" rise -> expressive "-e-o-" arch -> gentle "-w" drop
    const fStart = (isSol ? 295 : 535) * randPitch;
    const fPeak = (isSol ? 415 : 745) * randPitch;
    const fEnd = (isSol ? 248 : 455) * randPitch;

    // Warm harmonic glottal source (fundamental + soft 2nd & 3rd harmonics — ZERO harsh sawtooth!)
    const sourceSum = ctx.createGain();
    sourceSum.gain.value = 1.0;

    const partials = [
      { mult: 1.0, amp: 1.0, type: 'triangle' as OscillatorType },
      { mult: 2.0, amp: isSol ? 0.42 : 0.32, type: 'sine' as OscillatorType },
      { mult: 3.0, amp: isSol ? 0.18 : 0.12, type: 'sine' as OscillatorType },
    ];

    const vib = ctx.createOscillator();
    vib.type = 'sine';
    vib.frequency.value = isSol ? 5.6 : 7.4;
    const vibGain = ctx.createGain();
    vibGain.gain.value = isSol ? 6.5 : 10.5;
    vib.connect(vibGain);

    partials.forEach((p, idx) => {
      const osc = ctx.createOscillator();
      osc.type = p.type;
      osc.frequency.setValueAtTime(fStart * p.mult, startTime);
      osc.frequency.exponentialRampToValueAtTime(fPeak * p.mult, startTime + dur * 0.34);
      osc.frequency.exponentialRampToValueAtTime(fEnd * p.mult, startTime + dur);
      if (idx === 0) {
        vibGain.connect(osc.frequency);
      }
      const pGain = ctx.createGain();
      pGain.gain.value = p.amp;
      osc.connect(pGain);
      pGain.connect(sourceSum);
      osc.start(startTime);
      osc.stop(startTime + dur + 0.06);
    });
    vib.start(startTime);
    vib.stop(startTime + dur + 0.06);

    // Subtle breathy feline onset whisper
    if (this.noiseBuffer && !isEcho) {
      const breath = ctx.createBufferSource();
      breath.buffer = this.noiseBuffer;
      const bBp = ctx.createBiquadFilter();
      bBp.type = 'bandpass';
      bBp.frequency.value = isSol ? 1450 : 2250;
      bBp.Q.value = 2.0;
      const bGain = ctx.createGain();
      bGain.gain.setValueAtTime(0.0001, startTime);
      bGain.gain.linearRampToValueAtTime(0.018, startTime + 0.045);
      bGain.gain.exponentialRampToValueAtTime(0.0001, startTime + dur * 0.65);
      breath.connect(bBp);
      bBp.connect(bGain);
      bGain.connect(sourceSum);
      breath.start(startTime, Math.random() * 2.0, dur);
    }

    // Dual parallel vocal tract formants (F1 + F2 gliding through "m -> e -> o -> u")
    const f1 = ctx.createBiquadFilter();
    f1.type = 'bandpass';
    f1.Q.value = isSol ? 2.4 : 2.1;
    f1.frequency.setValueAtTime(isSol ? 520 : 880, startTime);
    f1.frequency.exponentialRampToValueAtTime(isSol ? 820 : 1340, startTime + dur * 0.35);
    f1.frequency.exponentialRampToValueAtTime(isSol ? 430 : 760, startTime + dur);

    const f2 = ctx.createBiquadFilter();
    f2.type = 'bandpass';
    f2.Q.value = isSol ? 3.2 : 2.8;
    f2.frequency.setValueAtTime(isSol ? 1320 : 2150, startTime);
    f2.frequency.exponentialRampToValueAtTime(isSol ? 1780 : 2720, startTime + dur * 0.32);
    f2.frequency.exponentialRampToValueAtTime(isSol ? 1040 : 1780, startTime + dur);

    const f2Gain = ctx.createGain();
    f2Gain.gain.value = isEcho ? 0.25 : 0.42;

    const env = ctx.createGain();
    const peakAmp = (isSol ? 0.145 : 0.12) * gainScale;
    env.gain.setValueAtTime(0.0001, startTime);
    env.gain.linearRampToValueAtTime(peakAmp, startTime + 0.055);
    env.gain.setValueAtTime(peakAmp * 0.84, startTime + dur * 0.56);
    env.gain.exponentialRampToValueAtTime(0.0001, startTime + dur + 0.05);

    const outFilter = ctx.createBiquadFilter();
    outFilter.type = 'lowpass';
    outFilter.frequency.value = isEcho ? 1650 : 3400;

    sourceSum.connect(f1);
    sourceSum.connect(f2);
    f1.connect(env);
    f2.connect(f2Gain);
    f2Gain.connect(env);
    env.connect(outFilter);
    outFilter.connect(dest);
  }

  // ============================================================================
  // PHYSICAL INTERACTIONS, TIMELINE SHIFT & PROPS FOLEY
  // ============================================================================

  /** Soft subtle paw-nudge thump when swatting a lightweight prop */
  public playPawNudge(pitch = 280) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(pitch, now);
    osc.frequency.exponentialRampToValueAtTime(pitch * 0.56, now + 0.065);
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(0.048, now + 0.006);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.075);
    osc.connect(gain);
    gain.connect(this.sfxMasterGain);
    osc.start(now);
    osc.stop(now + 0.08);
  }

  /** Silky airy breath whoosh on Tab era shift (blends seamlessly with the 450ms music crossfade) */
  public playTimelineShift(year: TimelineYear) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    if (this.noiseBuffer) {
      const src = ctx.createBufferSource();
      src.buffer = this.noiseBuffer;
      const bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.Q.value = 1.4;
      bp.frequency.setValueAtTime(year === '1956' ? 380 : 1180, now);
      bp.frequency.exponentialRampToValueAtTime(year === '1956' ? 920 : 460, now + 0.34);
      const nGain = ctx.createGain();
      nGain.gain.setValueAtTime(0.0001, now);
      nGain.gain.linearRampToValueAtTime(0.052, now + 0.1);
      nGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.38);
      src.connect(bp);
      bp.connect(nGain);
      nGain.connect(this.sfxMasterGain);
      src.start(now, Math.random() * 1.5, 0.4);
    }

    // Subtle warm/cool harmonic shimmer tuned to the active room's key
    const isRoom2 = this.currentRoom === 'room2';
    const fStart = isRoom2 ? (year === '1956' ? 293.66 : 392.0) : (year === '1956' ? 293.66 : 440.0);
    const fEnd = isRoom2 ? (year === '1956' ? 392.0 : 293.66) : (year === '1956' ? 349.23 : 329.63);
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(fStart, now);
    osc.frequency.exponentialRampToValueAtTime(fEnd, now + 0.3);
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(0.036, now + 0.06);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.34);
    osc.connect(gain);
    gain.connect(this.sfxMasterGain);
    osc.start(now);
    osc.stop(now + 0.36);
  }

  /** Delicate thin porcelain teacup & saucer clink with natural micro-rattle */
  public playPorcelainClink() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    const clinks = [
      { t: 0, f1: 2180 + Math.random() * 190, f2: 3340 + Math.random() * 240, f3: 4720, amp: 0.052 },
      { t: 0.058 + Math.random() * 0.018, f1: 2490 + Math.random() * 180, f2: 3820 + Math.random() * 220, f3: 5150, amp: 0.034 },
      { t: 0.125 + Math.random() * 0.025, f1: 2320 + Math.random() * 150, f2: 3560 + Math.random() * 190, f3: 4880, amp: 0.016 },
    ];
    for (const c of clinks) {
      [c.f1, c.f2, c.f3].forEach((freq, idx) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(freq, now + c.t);
        const partialAmp = idx === 0 ? c.amp : idx === 1 ? c.amp * 0.45 : c.amp * 0.16;
        const decay = idx === 0 ? 0.28 : 0.18;
        gain.gain.setValueAtTime(0.0001, now + c.t);
        gain.gain.linearRampToValueAtTime(partialAmp, now + c.t + 0.003);
        gain.gain.exponentialRampToValueAtTime(0.0001, now + c.t + decay);
        osc.connect(gain);
        gain.connect(this.sfxMasterGain!);
        osc.start(now + c.t);
        osc.stop(now + c.t + decay + 0.02);
      });
    }
  }

  /** Terracotta shatter crack + tumbling pottery shards + gentle water splash + warm harmonic lift */
  public playPotSplash() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    if (this.noiseBuffer) {
      // 1. Crisp clay fracture burst
      const crack = ctx.createBufferSource();
      crack.buffer = this.noiseBuffer;
      const crackBp = ctx.createBiquadFilter();
      crackBp.type = 'bandpass';
      crackBp.frequency.value = 1780;
      crackBp.Q.value = 1.5;
      const crackGain = ctx.createGain();
      crackGain.gain.setValueAtTime(0.0001, now);
      crackGain.gain.linearRampToValueAtTime(0.17, now + 0.007);
      crackGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.14);
      crack.connect(crackBp);
      crackBp.connect(crackGain);
      crackGain.connect(this.sfxMasterGain);
      crack.start(now, 0.2, 0.16);

      // 2. Water splash & trickle seeping into the parquet crack
      const splash = ctx.createBufferSource();
      splash.buffer = this.noiseBuffer;
      const splashBp = ctx.createBiquadFilter();
      splashBp.type = 'bandpass';
      splashBp.frequency.setValueAtTime(1420, now + 0.045);
      splashBp.frequency.exponentialRampToValueAtTime(490, now + 0.48);
      splashBp.Q.value = 1.15;
      const splashGain = ctx.createGain();
      splashGain.gain.setValueAtTime(0.0001, now + 0.045);
      splashGain.gain.linearRampToValueAtTime(0.105, now + 0.095);
      splashGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.54);
      splash.connect(splashBp);
      splashBp.connect(splashGain);
      splashGain.connect(this.sfxMasterGain);
      splash.start(now + 0.045, 0.7, 0.56);
    }

    // 3. Staggered terracotta shard clinks tumbling onto parquet
    [1340, 920, 1580, 740, 1180].forEach((freq, i) => {
      const t = now + i * 0.044 + Math.random() * 0.01;
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(freq, t);
      osc.frequency.exponentialRampToValueAtTime(freq * 0.76, t + 0.095);
      gain.gain.setValueAtTime(0.068 - i * 0.009, t);
      gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.12);
      osc.connect(gain);
      gain.connect(this.sfxMasterGain!);
      osc.start(t);
      osc.stop(t + 0.13);
    });

    // 4. Subtle key-coherent musical bloom
    this.music.playMusicalAccent('ivy_grow', this.currentRoom);
  }

  /** Organic leafy foliage rustle as climbing ivy unfurls up the bookshelf in 2022 */
  public playIvyRustle() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    [0, 0.19, 0.39].forEach((offset, idx) => {
      const src = ctx.createBufferSource();
      src.buffer = this.noiseBuffer!;
      const bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.Q.value = 1.75;
      bp.frequency.setValueAtTime(720 + idx * 250, now + offset);
      bp.frequency.exponentialRampToValueAtTime(1780 + idx * 340, now + offset + 0.4);

      const gain = ctx.createGain();
      gain.gain.setValueAtTime(0.0001, now + offset);
      gain.gain.linearRampToValueAtTime(0.068 - idx * 0.008, now + offset + 0.1);
      gain.gain.exponentialRampToValueAtTime(0.0001, now + offset + 0.46);

      src.connect(bp);
      bp.connect(gain);
      gain.connect(this.sfxMasterGain!);
      src.start(now + offset, (idx * 0.7) % 2.0, 0.5);
    });

    this.music.playMusicalAccent('ivy_grow', 'room1');
  }

  /** Delicate crystalline antique Victorian carillon melody when the music box lands & opens */
  public playMusicBoxChime() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    // Gentle wooden thud as the antique box lands on the parquet
    const thud = ctx.createOscillator();
    const tGain = ctx.createGain();
    thud.type = 'sine';
    thud.frequency.setValueAtTime(165, now);
    thud.frequency.exponentialRampToValueAtTime(64, now + 0.09);
    tGain.gain.setValueAtTime(0.095, now);
    tGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.11);
    thud.connect(tGain);
    tGain.connect(this.sfxMasterGain);
    thud.start(now);
    thud.stop(now + 0.12);

    // Delicate D-minor music-box chime phrase matching Room 1's key!
    const notes = [587.33, 698.46, 880.0, 1046.5, 1318.51, 1174.66];
    notes.forEach((freq, i) => {
      const t = now + 0.08 + i * 0.115 + Math.random() * 0.008;
      [1.0, 2.75].forEach((mult, pIdx) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(freq * mult, t);
        const peak = pIdx === 0 ? 0.068 : 0.016;
        const dur = pIdx === 0 ? 0.95 : 0.35;
        gain.gain.setValueAtTime(0.0001, t);
        gain.gain.linearRampToValueAtTime(peak, t + 0.01);
        gain.gain.exponentialRampToValueAtTime(0.0001, t + dur);
        osc.connect(gain);
        gain.connect(this.sfxMasterGain!);
        osc.start(t);
        osc.stop(t + dur + 0.03);
      });
    });
  }

  /** Crisp antique brass chest latch click + organic creaking oak lid (ZERO sawtooth!) */
  public playLatchUnlock() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    // 1. Mechanical antique brass clasp double-click
    [560, 860].forEach((freq, i) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'triangle';
      const t = now + i * 0.056;
      osc.frequency.setValueAtTime(freq, t);
      osc.frequency.exponentialRampToValueAtTime(freq * 1.18, t + 0.055);
      gain.gain.setValueAtTime(0.082, t);
      gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.085);
      osc.connect(gain);
      gain.connect(this.sfxMasterGain!);
      osc.start(t);
      osc.stop(t + 0.095);
    });

    // 2. Organic wooden oak chest creak (resonant bandpass noise + warm wood friction tone)
    if (this.noiseBuffer) {
      const friction = ctx.createBufferSource();
      friction.buffer = this.noiseBuffer;
      const fBp = ctx.createBiquadFilter();
      fBp.type = 'bandpass';
      fBp.Q.value = 6.5;
      fBp.frequency.setValueAtTime(280, now + 0.11);
      fBp.frequency.exponentialRampToValueAtTime(420, now + 0.32);
      fBp.frequency.exponentialRampToValueAtTime(235, now + 0.56);

      const fGain = ctx.createGain();
      fGain.gain.setValueAtTime(0.0001, now + 0.11);
      fGain.gain.linearRampToValueAtTime(0.068, now + 0.2);
      fGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.6);

      friction.connect(fBp);
      fBp.connect(fGain);
      fGain.connect(this.sfxMasterGain);
      friction.start(now + 0.11, 0.4, 0.54);
    }

    const woodTone = ctx.createOscillator();
    const wGain = ctx.createGain();
    woodTone.type = 'triangle';
    woodTone.frequency.setValueAtTime(168, now + 0.12);
    woodTone.frequency.exponentialRampToValueAtTime(218, now + 0.34);
    woodTone.frequency.exponentialRampToValueAtTime(142, now + 0.54);
    wGain.gain.setValueAtTime(0.0001, now + 0.12);
    wGain.gain.linearRampToValueAtTime(0.032, now + 0.22);
    wGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.56);
    woodTone.connect(wGain);
    wGain.connect(this.sfxMasterGain);
    woodTone.start(now + 0.12);
    woodTone.stop(now + 0.58);

    // 3. Key-coherent musical opening phrase
    this.music.playMusicalAccent('chest_open', 'room1');
  }

  /** Warm acoustic chamber resolution chord when the final double doors unlock */
  public playSuccessChord() {
    if (this.muted) return;
    this.ensureContext();
    this.music.playMusicalAccent('door_unlock', this.currentRoom);
  }

  /** Single rhythmic feline claw scrape across taut hemp rope (pitch & tension rise with progress 0..1) */
  public playRopeScratchStroke(progress = 0) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;
    const p = Math.max(0, Math.min(1, progress));

    // Fibrous hemp tearing scrape
    const fray = ctx.createBufferSource();
    fray.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(1480 + p * 880, now);
    bp.frequency.exponentialRampToValueAtTime(2550 + p * 1180, now + 0.088);
    bp.Q.value = 2.4 + p * 0.9;

    const gain = ctx.createGain();
    const peak = 0.082 + p * 0.068;
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(peak, now + 0.014);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.1);

    fray.connect(bp);
    bp.connect(gain);
    gain.connect(this.sfxMasterGain);
    fray.start(now, Math.random() * 2.2, 0.12);

    // Taut braided-cord tension creak rising as strands snap
    const creak = ctx.createOscillator();
    const cGain = ctx.createGain();
    creak.type = 'triangle';
    creak.frequency.setValueAtTime(195 + p * 155, now);
    creak.frequency.exponentialRampToValueAtTime(248 + p * 195, now + 0.075);
    cGain.gain.setValueAtTime(0.0001, now);
    cGain.gain.linearRampToValueAtTime(0.026 + p * 0.036, now + 0.012);
    cGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.084);
    creak.connect(cGain);
    cGain.connect(this.sfxMasterGain);
    creak.start(now);
    creak.stop(now + 0.09);
  }

  /** Final claw rip + sharp dry hemp snap + cord twang + heavy brass pulley counterweight drop */
  public playRopeScratchSnap() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    if (this.noiseBuffer) {
      [0, 0.075].forEach((offset, idx) => {
        const fray = ctx.createBufferSource();
        fray.buffer = this.noiseBuffer!;
        const bp = ctx.createBiquadFilter();
        bp.type = 'bandpass';
        bp.frequency.setValueAtTime(1850 + idx * 320, now + offset);
        bp.frequency.exponentialRampToValueAtTime(3100 + idx * 240, now + offset + 0.06);
        bp.Q.value = 2.6;
        const gain = ctx.createGain();
        gain.gain.setValueAtTime(0.0001, now + offset);
        gain.gain.linearRampToValueAtTime(0.115, now + offset + 0.012);
        gain.gain.exponentialRampToValueAtTime(0.0001, now + offset + 0.07);
        fray.connect(bp);
        bp.connect(gain);
        gain.connect(this.sfxMasterGain!);
        fray.start(now + offset, (idx * 0.4) % 2.0, 0.085);
      });

      // Sharp dry whip-crack snap at t = 0.14s
      const snap = ctx.createBufferSource();
      snap.buffer = this.noiseBuffer;
      const hp = ctx.createBiquadFilter();
      hp.type = 'highpass';
      hp.frequency.value = 1150;
      const sGain = ctx.createGain();
      sGain.gain.setValueAtTime(0.0001, now + 0.14);
      sGain.gain.linearRampToValueAtTime(0.24, now + 0.145);
      sGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.24);
      snap.connect(hp);
      hp.connect(sGain);
      sGain.connect(this.sfxMasterGain);
      snap.start(now + 0.14, 1.1, 0.12);
    }

    // Taut hemp cord twang release
    const twang = ctx.createOscillator();
    const twGain = ctx.createGain();
    twang.type = 'triangle';
    twang.frequency.setValueAtTime(325, now + 0.135);
    twang.frequency.exponentialRampToValueAtTime(88, now + 0.34);
    twGain.gain.setValueAtTime(0.0001, now + 0.135);
    twGain.gain.linearRampToValueAtTime(0.135, now + 0.145);
    twGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.36);
    twang.connect(twGain);
    twGain.connect(this.sfxMasterGain);
    twang.start(now + 0.135);
    twang.stop(now + 0.38);

    // Heavy brass counterweight landing thud at t = 0.78s
    const thud = ctx.createOscillator();
    const thGain = ctx.createGain();
    thud.type = 'sine';
    thud.frequency.setValueAtTime(122, now + 0.78);
    thud.frequency.exponentialRampToValueAtTime(42, now + 0.96);
    thGain.gain.setValueAtTime(0.0001, now + 0.78);
    thGain.gain.linearRampToValueAtTime(0.165, now + 0.79);
    thGain.gain.exponentialRampToValueAtTime(0.0001, now + 1.0);
    thud.connect(thGain);
    thGain.connect(this.sfxMasterGain);
    thud.start(now + 0.78);
    thud.stop(now + 1.04);

    this.music.playMusicalAccent('rope_snap', 'room2');
  }

  /** Smooth wooden ladder & brass wheels rolling along the brass Study rail */
  public playLadderRoll() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    if (this.noiseBuffer) {
      const roll = ctx.createBufferSource();
      roll.buffer = this.noiseBuffer;
      const bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.Q.value = 2.1;
      bp.frequency.setValueAtTime(320, now);
      bp.frequency.linearRampToValueAtTime(510, now + 0.24);
      bp.frequency.exponentialRampToValueAtTime(260, now + 0.56);

      const gain = ctx.createGain();
      gain.gain.setValueAtTime(0.0001, now);
      gain.gain.linearRampToValueAtTime(0.115, now + 0.06);
      gain.gain.setValueAtTime(0.09, now + 0.38);
      gain.gain.exponentialRampToValueAtTime(0.0001, now + 0.58);

      roll.connect(bp);
      bp.connect(gain);
      gain.connect(this.sfxMasterGain);
      roll.start(now, 0.3, 0.62);
    }

    const settle = ctx.createOscillator();
    const sGain = ctx.createGain();
    settle.type = 'triangle';
    settle.frequency.setValueAtTime(255, now + 0.46);
    settle.frequency.exponentialRampToValueAtTime(140, now + 0.56);
    sGain.gain.setValueAtTime(0.0001, now + 0.46);
    sGain.gain.linearRampToValueAtTime(0.08, now + 0.47);
    sGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.58);
    settle.connect(sGain);
    sGain.connect(this.sfxMasterGain);
    settle.start(now + 0.46);
    settle.stop(now + 0.6);
  }

  /** Parchment page flutter + suspended lunar musical motif (Room 2 Step 1) */
  public playNotebookEcho() {
    if (this.muted) return;
    this.ensureContext();
    this.playPaperRustle(1.1);
    this.music.playMusicalAccent('notebook_echo', 'room2');
  }

  /** Soft heavy leather-bound volume thud + fluttering pages + distant brass catch click */
  public playBookDrop() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    // Warm muffled floor impact thump
    const thud = ctx.createOscillator();
    const tGain = ctx.createGain();
    thud.type = 'sine';
    thud.frequency.setValueAtTime(132, now);
    thud.frequency.exponentialRampToValueAtTime(44, now + 0.145);
    tGain.gain.setValueAtTime(0.0001, now);
    tGain.gain.linearRampToValueAtTime(0.165, now + 0.008);
    tGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.19);
    thud.connect(tGain);
    tGain.connect(this.sfxMasterGain);
    thud.start(now);
    thud.stop(now + 0.21);

    // Subtle open-cover page flutter on landing
    this.playPaperRustle(0.85);

    // Distant brass counterweight catch click + light chain link clink
    [520, 780, 660].forEach((freq, i) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      const t = now + 0.14 + i * 0.055;
      osc.frequency.setValueAtTime(freq, t);
      osc.frequency.exponentialRampToValueAtTime(freq * 0.88, t + 0.095);
      gain.gain.setValueAtTime(0.058 - i * 0.011, t);
      gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.12);
      osc.connect(gain);
      gain.connect(this.sfxMasterGain!);
      osc.start(t);
      osc.stop(t + 0.13);
    });
  }

  /** Metallic brass clink & fine chain rattle when Nyx frees the snagged clock counterweight */
  public playCounterweightSwat() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    // Brass cylinder bump + 3 delicate brass chain links unspooling
    const hits = [
      { t: 0, f: 980, f2: 1840, amp: 0.075, dur: 0.24 },
      { t: 0.055, f: 1420, f2: 2640, amp: 0.044, dur: 0.16 },
      { t: 0.11, f: 1280, f2: 2410, amp: 0.032, dur: 0.14 },
      { t: 0.165, f: 1520, f2: 2820, amp: 0.022, dur: 0.12 },
    ];
    for (const h of hits) {
      [h.f, h.f2].forEach((freq, idx) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(freq, now + h.t);
        gain.gain.setValueAtTime(0.0001, now + h.t);
        gain.gain.linearRampToValueAtTime(idx === 0 ? h.amp : h.amp * 0.42, now + h.t + 0.004);
        gain.gain.exponentialRampToValueAtTime(0.0001, now + h.t + h.dur);
        osc.connect(gain);
        gain.connect(this.sfxMasterGain!);
        osc.start(now + h.t);
        osc.stop(now + h.t + h.dur + 0.02);
      });
    }
  }

  /** Deep resonant antique Victorian pendulum clock bell tolls + stately musical cadence */
  public playClockChime() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;

    this.setStudyClockRestored(true);

    // Two deep stately grandfather-clock brass bell strikes (G3 -> D3 matching Room 2's G minor/major key)
    [0, 0.78].forEach((offset, strikeIdx) => {
      const base = strikeIdx === 0 ? 196.0 : 146.83;
      const partials = [
        { ratio: 1.0, amp: 0.115, dur: 2.5 },
        { ratio: 2.0, amp: 0.056, dur: 1.85 },
        { ratio: 2.756, amp: 0.028, dur: 1.2 },
        { ratio: 4.02, amp: 0.015, dur: 0.75 },
      ];
      partials.forEach((p) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = 'sine';
        const t = now + offset;
        osc.frequency.setValueAtTime(base * p.ratio, t);
        gain.gain.setValueAtTime(0.0001, t);
        gain.gain.linearRampToValueAtTime(p.amp, t + 0.016);
        gain.gain.exponentialRampToValueAtTime(0.0001, t + p.dur);
        osc.connect(gain);
        gain.connect(this.sfxMasterGain!);
        osc.start(t);
        osc.stop(t + p.dur + 0.05);
      });
    });

    this.music.playMusicalAccent('clock_chime', 'room2');
  }

  /** Hollow wooden box shattering on parquet + paper scatter + rolling brass key clink */
  public playWoodenBoxBreak() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Hollow wooden box impact thud
    const thud = ctx.createOscillator();
    const tGain = ctx.createGain();
    thud.type = 'triangle';
    thud.frequency.setValueAtTime(168, now);
    thud.frequency.exponentialRampToValueAtTime(52, now + 0.13);
    tGain.gain.setValueAtTime(0.0001, now);
    tGain.gain.linearRampToValueAtTime(0.18, now + 0.006);
    tGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.17);
    thud.connect(tGain);
    tGain.connect(this.sfxMasterGain);
    thud.start(now);
    thud.stop(now + 0.19);

    // 2. Dry splintering wood crack + lid bounce
    [0, 0.045, 0.12].forEach((offset, i) => {
      const n = ctx.createBufferSource();
      n.buffer = this.noiseBuffer;
      const bp = ctx.createBiquadFilter();
      bp.type = 'bandpass';
      bp.frequency.value = [980, 1460, 740][i];
      bp.Q.value = 2.4;
      const g = ctx.createGain();
      const t = now + offset;
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(0.12 - i * 0.03, t + 0.004);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.09);
      n.connect(bp);
      bp.connect(g);
      g.connect(this.sfxMasterGain!);
      n.start(t, Math.random() * 2.2, 0.12);
    });

    // 3. Scattering yellowed papers rustling across the parquet
    this.playPaperRustle(1.15);

    // 4. Small brass key bouncing & rolling to a stop on walnut floor
    const clinks = [
      { t: 0.16, f: 2480, amp: 0.048, dur: 0.14 },
      { t: 0.26, f: 2740, amp: 0.034, dur: 0.11 },
      { t: 0.35, f: 2560, amp: 0.02, dur: 0.09 },
    ];
    for (const c of clinks) {
      [c.f, c.f * 1.62].forEach((freq, idx) => {
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(freq, now + c.t);
        g.gain.setValueAtTime(0.0001, now + c.t);
        g.gain.linearRampToValueAtTime(idx === 0 ? c.amp : c.amp * 0.4, now + c.t + 0.003);
        g.gain.exponentialRampToValueAtTime(0.0001, now + c.t + c.dur);
        osc.connect(g);
        g.connect(this.sfxMasterGain!);
        osc.start(now + c.t);
        osc.stop(now + c.t + c.dur + 0.02);
      });
    }
  }

  /** Delicate metallic key clink when Nyx picks up the brass or wrought-iron key in her mouth */
  public playKeyPickup(kind: 'brass' | 'iron') {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;
    const base = kind === 'brass' ? 2360 : 1480;

    [
      { t: 0, ratio: 1.0, amp: 0.056, dur: 0.16 },
      { t: 0.042, ratio: 1.48, amp: 0.042, dur: 0.13 },
      { t: 0.088, ratio: 1.18, amp: 0.026, dur: 0.11 },
    ].forEach((p) => {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(base * p.ratio, now + p.t);
      g.gain.setValueAtTime(0.0001, now + p.t);
      g.gain.linearRampToValueAtTime(p.amp, now + p.t + 0.003);
      g.gain.exponentialRampToValueAtTime(0.0001, now + p.t + p.dur);
      osc.connect(g);
      g.connect(this.sfxMasterGain!);
      osc.start(now + p.t);
      osc.stop(now + p.t + p.dur + 0.02);
    });
  }

  /** Brass lock click + strained hemp rope creak + wooden lid thud when rope is still binding chest */
  public playChestBlockedRattle() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Key turns briefly in brass lock
    const click = ctx.createOscillator();
    const cGain = ctx.createGain();
    click.type = 'sine';
    click.frequency.setValueAtTime(1650, now);
    click.frequency.exponentialRampToValueAtTime(980, now + 0.04);
    cGain.gain.setValueAtTime(0.0001, now);
    cGain.gain.linearRampToValueAtTime(0.055, now + 0.003);
    cGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.055);
    click.connect(cGain);
    cGain.connect(this.sfxMasterGain);
    click.start(now);
    click.stop(now + 0.065);

    // 2. Lid strains & thumps back against the taut hemp rope
    [0.08, 0.21].forEach((offset, i) => {
      const thud = ctx.createOscillator();
      const g = ctx.createGain();
      thud.type = 'triangle';
      const t = now + offset;
      thud.frequency.setValueAtTime(145 - i * 16, t);
      thud.frequency.exponentialRampToValueAtTime(58, t + 0.085);
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(0.11 - i * 0.025, t + 0.006);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.11);
      thud.connect(g);
      g.connect(this.sfxMasterGain!);
      thud.start(t);
      thud.stop(t + 0.13);
    });

    // 3. Strained dry hemp fibers creaking taut
    const creak = ctx.createBufferSource();
    creak.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(640, now + 0.06);
    bp.frequency.exponentialRampToValueAtTime(1020, now + 0.24);
    bp.Q.value = 5.5;
    const crGain = ctx.createGain();
    crGain.gain.setValueAtTime(0.0001, now + 0.06);
    crGain.gain.linearRampToValueAtTime(0.065, now + 0.11);
    crGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.28);
    creak.connect(bp);
    bp.connect(crGain);
    crGain.connect(this.sfxMasterGain);
    creak.start(now + 0.06, Math.random() * 2.0, 0.25);
  }

  /** Heavy wrought-iron keyhole turn + brass deadbolt clack + aged oak door creak */
  public playDoorKeyUnlock() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Iron key insertion & two-stage tumbler clack
    [
      { t: 0.0, f: 1120, f2: 1780, amp: 0.068, dur: 0.075 },
      { t: 0.12, f: 780, f2: 1240, amp: 0.088, dur: 0.11 },
    ].forEach((step) => {
      [step.f, step.f2].forEach((freq, idx) => {
        const osc = ctx.createOscillator();
        const g = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(freq, now + step.t);
        osc.frequency.exponentialRampToValueAtTime(freq * 0.72, now + step.t + step.dur);
        g.gain.setValueAtTime(0.0001, now + step.t);
        g.gain.linearRampToValueAtTime(idx === 0 ? step.amp : step.amp * 0.45, now + step.t + 0.004);
        g.gain.exponentialRampToValueAtTime(0.0001, now + step.t + step.dur);
        osc.connect(g);
        g.connect(this.sfxMasterGain!);
        osc.start(now + step.t);
        osc.stop(now + step.t + step.dur + 0.02);
      });
    });

    // 2. Heavy solid deadbolt sliding open
    const bolt = ctx.createOscillator();
    const bGain = ctx.createGain();
    bolt.type = 'sine';
    bolt.frequency.setValueAtTime(210, now + 0.14);
    bolt.frequency.exponentialRampToValueAtTime(92, now + 0.24);
    bGain.gain.setValueAtTime(0.0001, now + 0.14);
    bGain.gain.linearRampToValueAtTime(0.11, now + 0.15);
    bGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.27);
    bolt.connect(bGain);
    bGain.connect(this.sfxMasterGain);
    bolt.start(now + 0.14);
    bolt.stop(now + 0.29);

    // 3. Gentle antique oak door hinge creak
    const creak = ctx.createBufferSource();
    creak.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(420, now + 0.25);
    bp.frequency.exponentialRampToValueAtTime(680, now + 0.72);
    bp.Q.value = 7.2;
    const cGain = ctx.createGain();
    cGain.gain.setValueAtTime(0.0001, now + 0.25);
    cGain.gain.linearRampToValueAtTime(0.048, now + 0.36);
    cGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.78);
    creak.connect(bp);
    bp.connect(cGain);
    cGain.connect(this.sfxMasterGain);
    creak.start(now + 0.25, Math.random() * 1.8, 0.56);

    this.music.playMusicalAccent('door_unlock', this.currentRoom);
  }

  // ============================================================================
  // ROOM 3 · LA CUCINA DEDICATED PHYSICAL FOLEY
  // ============================================================================

  /** Light warm metallic clink & resonant ring when Sol brushes past hanging copper pots */
  public playCopperPotClink(intensity = 0.85) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;
    const base = 680 + Math.random() * 240;
    const amp = 0.046 * Math.max(0.4, Math.min(1.2, intensity));

    [
      { ratio: 1.0, gain: 1.0, dur: 0.42 },
      { ratio: 1.73, gain: 0.52, dur: 0.28 },
      { ratio: 2.76, gain: 0.24, dur: 0.16 },
    ].forEach((p) => {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(base * p.ratio, now);
      g.gain.setValueAtTime(0.0001, now);
      g.gain.linearRampToValueAtTime(amp * p.gain, now + 0.003);
      g.gain.exponentialRampToValueAtTime(0.0001, now + p.dur);
      osc.connect(g);
      g.connect(this.sfxMasterGain!);
      osc.start(now);
      osc.stop(now + p.dur + 0.03);
    });
  }

  /** Dry wooden slide-latch click + gentle casement squeak + airy draft puff (Room 3 Action 1) */
  public playWoodLatchClick() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Crisp dry wooden bolt knock & release tap
    [0, 0.068].forEach((offset, i) => {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'triangle';
      const t = now + offset;
      osc.frequency.setValueAtTime(i === 0 ? 520 : 740, t);
      osc.frequency.exponentialRampToValueAtTime(i === 0 ? 220 : 340, t + 0.045);
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(0.095 - i * 0.018, t + 0.004);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.055);
      osc.connect(g);
      g.connect(this.sfxMasterGain!);
      osc.start(t);
      osc.stop(t + 0.065);
    });

    // 2. Soft draft breeze entering through the cracked-open kitchen window
    const breeze = ctx.createBufferSource();
    breeze.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(480, now + 0.11);
    bp.frequency.exponentialRampToValueAtTime(980, now + 0.42);
    bp.Q.value = 1.6;
    const bGain = ctx.createGain();
    bGain.gain.setValueAtTime(0.0001, now + 0.11);
    bGain.gain.linearRampToValueAtTime(0.055, now + 0.22);
    bGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.56);
    breeze.connect(bp);
    bp.connect(bGain);
    bGain.connect(this.sfxMasterGain);
    breeze.start(now + 0.11, Math.random() * 2.0, 0.5);

    this.music.playMusicalAccent('kitchen_latch', 'room3');
  }

  /** Heavy muffled thud & subtle thick-glass clink as a preserves jar lands inside the wooden dumbwaiter basket */
  public playJarDropThud(jarNum: 1 | 2) {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Heavy muffled wooden basket impact thump
    const thud = ctx.createOscillator();
    const tGain = ctx.createGain();
    thud.type = 'sine';
    thud.frequency.setValueAtTime(jarNum === 1 ? 142 : 126, now);
    thud.frequency.exponentialRampToValueAtTime(46, now + 0.14);
    tGain.gain.setValueAtTime(0.0001, now);
    tGain.gain.linearRampToValueAtTime(0.18, now + 0.007);
    tGain.gain.exponentialRampToValueAtTime(0.0001, now + 0.18);
    thud.connect(tGain);
    tGain.connect(this.sfxMasterGain);
    thud.start(now);
    thud.stop(now + 0.2);

    // 2. Thick glass jar settling rattle
    [1220, 1680].forEach((freq, i) => {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      const t = now + 0.02 + i * 0.052;
      osc.frequency.setValueAtTime(freq * (jarNum === 2 ? 0.94 : 1.0), t);
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(0.042 - i * 0.012, t + 0.004);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.11);
      osc.connect(g);
      g.connect(this.sfxMasterGain!);
      osc.start(t);
      osc.stop(t + 0.12);
    });
  }

  /** Rope friction + wooden pulley creak + solid mid-wall stop thud as dumbwaiter descends */
  public playDumbwaiterPulleyDescent() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Sustained wooden pulley & taut rope friction rolling down shaft
    const friction = ctx.createBufferSource();
    friction.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.Q.value = 4.6;
    bp.frequency.setValueAtTime(340, now);
    bp.frequency.linearRampToValueAtTime(520, now + 0.45);
    bp.frequency.exponentialRampToValueAtTime(280, now + 0.96);
    const fGain = ctx.createGain();
    fGain.gain.setValueAtTime(0.0001, now);
    fGain.gain.linearRampToValueAtTime(0.095, now + 0.12);
    fGain.gain.setValueAtTime(0.082, now + 0.78);
    fGain.gain.exponentialRampToValueAtTime(0.0001, now + 1.05);
    friction.connect(bp);
    bp.connect(fGain);
    fGain.connect(this.sfxMasterGain);
    friction.start(now, 0.3, 1.1);

    // 2. Rhythmic wooden wheel creak pulses during descent
    [0.14, 0.42, 0.70].forEach((offset, idx) => {
      const creak = ctx.createOscillator();
      const cg = ctx.createGain();
      creak.type = 'triangle';
      const t = now + offset;
      creak.frequency.setValueAtTime(215 + idx * 24, t);
      creak.frequency.exponentialRampToValueAtTime(165, t + 0.16);
      cg.gain.setValueAtTime(0.0001, t);
      cg.gain.linearRampToValueAtTime(0.036, t + 0.03);
      cg.gain.exponentialRampToValueAtTime(0.0001, t + 0.18);
      creak.connect(cg);
      cg.connect(this.sfxMasterGain!);
      creak.start(t);
      creak.stop(t + 0.2);
    });

    // 3. Solid wooden carriage stop thud at mid-wall height (~0.98s)
    const stopT = now + 0.96;
    const thud = ctx.createOscillator();
    const tg = ctx.createGain();
    thud.type = 'sine';
    thud.frequency.setValueAtTime(112, stopT);
    thud.frequency.exponentialRampToValueAtTime(42, stopT + 0.15);
    tg.gain.setValueAtTime(0.0001, stopT);
    tg.gain.linearRampToValueAtTime(0.16, stopT + 0.01);
    tg.gain.exponentialRampToValueAtTime(0.0001, stopT + 0.18);
    thud.connect(tg);
    tg.connect(this.sfxMasterGain);
    thud.start(stopT);
    thud.stop(stopT + 0.2);

    this.music.playMusicalAccent('kitchen_dumbwaiter', 'room3');
  }

  /** Brass catch turn + casement window swinging open to moonlit night (Room 3 Finale) */
  public playServiceWindowUnlock() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    [1540, 2120].forEach((freq, i) => {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'triangle';
      const t = now + i * 0.075;
      osc.frequency.setValueAtTime(freq, t);
      osc.frequency.exponentialRampToValueAtTime(freq * 0.78, t + 0.075);
      g.gain.setValueAtTime(0.0001, t);
      g.gain.linearRampToValueAtTime(0.074, t + 0.004);
      g.gain.exponentialRampToValueAtTime(0.0001, t + 0.09);
      osc.connect(g);
      g.connect(this.sfxMasterGain!);
      osc.start(t);
      osc.stop(t + 0.1);
    });

    const nightWind = ctx.createBufferSource();
    nightWind.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(360, now + 0.16);
    bp.frequency.exponentialRampToValueAtTime(840, now + 0.65);
    bp.Q.value = 1.4;
    const wg = ctx.createGain();
    wg.gain.setValueAtTime(0.0001, now + 0.16);
    wg.gain.linearRampToValueAtTime(0.068, now + 0.34);
    wg.gain.exponentialRampToValueAtTime(0.0001, now + 0.82);
    nightWind.connect(bp);
    bp.connect(wg);
    wg.connect(this.sfxMasterGain);
    nightWind.start(now + 0.16, Math.random() * 1.6, 0.75);

    this.music.playMusicalAccent('door_unlock', 'room3');
  }

  /**
   * Warm, muffled off-screen human reaction in 1956 when Sol makes playful mischief or
   * approaches domestic traces: 2-3 soft wooden footsteps behind the wall + a tender,
   * unintelligible warm muffled murmur/sigh (organic formant-filtered breath, never robotic).
   */
  public playHumanDomesticReaction() {
    if (this.muted || this.currentYear !== '1956') return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Two to three muffled footsteps beyond the wall (soft low-passed floor thuds)
    const stepOffsets = [0.16, 0.56, 0.98];
    stepOffsets.forEach((off, idx) => {
      const t = now + off;
      const thud = ctx.createOscillator();
      const thudLp = ctx.createBiquadFilter();
      const thudGain = ctx.createGain();
      thud.type = 'sine';
      thud.frequency.setValueAtTime(118 - idx * 6, t);
      thud.frequency.exponentialRampToValueAtTime(48, t + 0.13);
      thudLp.type = 'lowpass';
      thudLp.frequency.value = 185;
      thudGain.gain.setValueAtTime(0.0001, t);
      thudGain.gain.linearRampToValueAtTime(0.068 * (1 - idx * 0.12), t + 0.018);
      thudGain.gain.exponentialRampToValueAtTime(0.0001, t + 0.16);
      thud.connect(thudLp);
      thudLp.connect(thudGain);
      thudGain.connect(this.sfxMasterGain!);
      thud.start(t);
      thud.stop(t + 0.18);
    });

    // 2. Soft, warm muffled unintelligible sigh / affectionate murmur behind wall (0.35s - 0.92s)
    const mStart = now + 0.34;
    const breath = ctx.createBufferSource();
    breath.buffer = this.noiseBuffer;
    const wallLp = ctx.createBiquadFilter();
    wallLp.type = 'lowpass';
    wallLp.frequency.value = 780;

    // Two gentle warm vocal formants (no harsh buzz — soft muffled warmth like another room)
    const f1 = ctx.createBiquadFilter();
    f1.type = 'bandpass';
    f1.frequency.setValueAtTime(340, mStart);
    f1.frequency.linearRampToValueAtTime(410, mStart + 0.22);
    f1.frequency.linearRampToValueAtTime(310, mStart + 0.52);
    f1.Q.value = 3.2;

    const f2 = ctx.createBiquadFilter();
    f2.type = 'bandpass';
    f2.frequency.setValueAtTime(860, mStart);
    f2.frequency.linearRampToValueAtTime(720, mStart + 0.52);
    f2.Q.value = 3.6;

    const voiceTone = ctx.createOscillator();
    voiceTone.type = 'triangle';
    const basePitch = 158 + Math.random() * 44;
    voiceTone.frequency.setValueAtTime(basePitch, mStart);
    voiceTone.frequency.linearRampToValueAtTime(basePitch * 1.14, mStart + 0.18);
    voiceTone.frequency.exponentialRampToValueAtTime(basePitch * 0.84, mStart + 0.52);

    const toneGain = ctx.createGain();
    toneGain.gain.value = 0.26;
    const breathGain = ctx.createGain();
    breathGain.gain.value = 0.42;

    const murmurEnv = ctx.createGain();
    murmurEnv.gain.setValueAtTime(0.0001, mStart);
    murmurEnv.gain.linearRampToValueAtTime(0.058, mStart + 0.11);
    murmurEnv.gain.linearRampToValueAtTime(0.044, mStart + 0.32);
    murmurEnv.gain.exponentialRampToValueAtTime(0.0001, mStart + 0.58);

    voiceTone.connect(toneGain);
    toneGain.connect(f1);
    toneGain.connect(f2);
    breath.connect(breathGain);
    breathGain.connect(f1);
    breathGain.connect(f2);
    f1.connect(wallLp);
    f2.connect(wallLp);
    wallLp.connect(murmurEnv);
    murmurEnv.connect(this.sfxMasterGain);

    voiceTone.start(mStart);
    voiceTone.stop(mStart + 0.62);
    breath.start(mStart, Math.random() * 1.5, 0.62);
  }

  /**
   * Plays a fleeting ~1.5s distant filtered sensory memory fragment when Nyx passes
   * an abandoned 1956 object in 2056, dissolving softly back into the rain.
   */
  public playMemoryFragment(kind: 'radio' | 'laughter' | 'domestic' | 'piano') {
    if (this.muted || this.currentYear !== '2056') return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Soft vintage radio/vinyl warm veil sweeping in and dissolving back into rain (~1.5s)
    const veil = ctx.createBufferSource();
    veil.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(kind === 'radio' ? 1150 : kind === 'piano' ? 960 : 880, now);
    bp.frequency.exponentialRampToValueAtTime(520, now + 1.48);
    bp.Q.value = 2.6;
    const vg = ctx.createGain();
    vg.gain.setValueAtTime(0.0001, now);
    vg.gain.linearRampToValueAtTime(0.032, now + 0.28);
    vg.gain.exponentialRampToValueAtTime(0.0001, now + 1.52);
    veil.connect(bp);
    bp.connect(vg);
    vg.connect(this.sfxMasterGain);
    veil.start(now, Math.random() * 1.4, 1.56);

    if (kind === 'piano') {
      // Distant warm 1956 solo piano arpeggio fading softly back into the silent hall
      this.music.playPianoMemoryChord();
      return;
    }

    if (kind === 'radio') {
      // Distant band-limited 1956 radio phrase through Tone.js reverb
      this.music.playMemoryRadioFragment(this.currentRoom);
      return;
    }

    if (kind === 'laughter') {
      // Far-away, warm, soft reverberant 3-syllable chuckle contour dissolving in air
      const notes = [245, 292, 232];
      notes.forEach((f, idx) => {
        const t = now + 0.14 + idx * 0.24;
        const osc = ctx.createOscillator();
        osc.type = 'sine';
        osc.frequency.setValueAtTime(f, t);
        osc.frequency.exponentialRampToValueAtTime(f * 0.86, t + 0.22);

        const filt = ctx.createBiquadFilter();
        filt.type = 'bandpass';
        filt.frequency.value = 640 + idx * 70;
        filt.Q.value = 2.2;

        const g = ctx.createGain();
        g.gain.setValueAtTime(0.0001, t);
        g.gain.linearRampToValueAtTime(0.032 * (1 - idx * 0.18), t + 0.055);
        g.gain.exponentialRampToValueAtTime(0.0001, t + 0.28);

        osc.connect(filt);
        filt.connect(g);
        g.connect(this.sfxMasterGain!);
        osc.start(t);
        osc.stop(t + 0.32);
      });
      this.music.playMemoryRadioFragment(this.currentRoom);
      return;
    }

    // 'domestic': tender distant porcelain clink + warm hearth memory bloom
    const clink = ctx.createOscillator();
    clink.type = 'sine';
    clink.frequency.setValueAtTime(1480, now + 0.18);
    clink.frequency.exponentialRampToValueAtTime(1420, now + 0.42);
    const clinkLp = ctx.createBiquadFilter();
    clinkLp.type = 'lowpass';
    clinkLp.frequency.value = 1800;
    const cg = ctx.createGain();
    cg.gain.setValueAtTime(0.0001, now + 0.18);
    cg.gain.linearRampToValueAtTime(0.024, now + 0.21);
    cg.gain.exponentialRampToValueAtTime(0.0001, now + 0.65);
    clink.connect(clinkLp);
    clinkLp.connect(cg);
    cg.connect(this.sfxMasterGain);
    clink.start(now + 0.18);
    clink.stop(now + 0.7);
    this.music.playMemoryRadioFragment(this.currentRoom);
  }

  // ============================================================================
  // ROOM 4 · LA SALA DA MUSICA DEDICATED ACOUSTIC & PHYSICAL FOLEY
  // ============================================================================

  /** Live piano note triggered by cat paws walking/jumping on the Room 4 keyboard + subtle keybed felt tap */
  public playPianoKeyStep(normalizedPos: number, year: TimelineYear) {
    if (this.muted) return;
    this.music.playPianoKeyNote(normalizedPos, year);

    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;
    const tap = ctx.createOscillator();
    const g = ctx.createGain();
    tap.type = 'sine';
    tap.frequency.setValueAtTime(year === '1956' ? 215 : 175, now);
    tap.frequency.exponentialRampToValueAtTime(84, now + 0.032);
    g.gain.setValueAtTime(0.0001, now);
    g.gain.linearRampToValueAtTime(0.034, now + 0.003);
    g.gain.exponentialRampToValueAtTime(0.0001, now + 0.038);
    tap.connect(g);
    g.connect(this.sfxMasterGain);
    tap.start(now);
    tap.stop(now + 0.042);
  }

  /** Realistic 1950s vinyl stylus jump & needle scratch when Sol bumps the spinning turntable */
  public playVinylScratch() {
    if (this.muted) return;
    this.music.duckForVinylScratch();
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Stylus needle drag & rapid pitch-sweep screech across vinyl grooves
    const scratch = ctx.createBufferSource();
    scratch.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.Q.value = 5.2;
    bp.frequency.setValueAtTime(1450, now);
    bp.frequency.exponentialRampToValueAtTime(3400, now + 0.09);
    bp.frequency.exponentialRampToValueAtTime(820, now + 0.24);
    const sg = ctx.createGain();
    sg.gain.setValueAtTime(0.0001, now);
    sg.gain.linearRampToValueAtTime(0.14, now + 0.018);
    sg.gain.exponentialRampToValueAtTime(0.0001, now + 0.26);
    scratch.connect(bp);
    bp.connect(sg);
    sg.connect(this.sfxMasterGain);
    scratch.start(now, Math.random() * 1.4, 0.28);

    // 2. Tonearm bump pop & groove settle thump
    const pop = ctx.createOscillator();
    const pg = ctx.createGain();
    pop.type = 'sine';
    pop.frequency.setValueAtTime(160, now + 0.02);
    pop.frequency.exponentialRampToValueAtTime(52, now + 0.09);
    pg.gain.setValueAtTime(0.0001, now + 0.02);
    pg.gain.linearRampToValueAtTime(0.095, now + 0.026);
    pg.gain.exponentialRampToValueAtTime(0.0001, now + 0.11);
    pop.connect(pg);
    pg.connect(this.sfxMasterGain);
    pop.start(now + 0.02);
    pop.stop(now + 0.12);
  }

  /** Heavy crimson velvet curtain cascading off the piano flank with soft fabric whoosh & thud */
  public playCurtainDrop() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Heavy textile cascade swoosh
    const swoosh = ctx.createBufferSource();
    swoosh.buffer = this.noiseBuffer;
    const lp = ctx.createBiquadFilter();
    lp.type = 'lowpass';
    lp.frequency.setValueAtTime(1350, now);
    lp.frequency.exponentialRampToValueAtTime(380, now + 0.62);
    const sg = ctx.createGain();
    sg.gain.setValueAtTime(0.0001, now);
    sg.gain.linearRampToValueAtTime(0.145, now + 0.11);
    sg.gain.exponentialRampToValueAtTime(0.0001, now + 0.68);
    swoosh.connect(lp);
    lp.connect(sg);
    sg.connect(this.sfxMasterGain);
    swoosh.start(now, 0.4, 0.72);

    // 2. Soft muffled heavy cloth pile landing on parquet
    const thud = ctx.createOscillator();
    const tg = ctx.createGain();
    thud.type = 'sine';
    thud.frequency.setValueAtTime(98, now + 0.24);
    thud.frequency.exponentialRampToValueAtTime(42, now + 0.39);
    tg.gain.setValueAtTime(0.0001, now + 0.24);
    tg.gain.linearRampToValueAtTime(0.11, now + 0.26);
    tg.gain.exponentialRampToValueAtTime(0.0001, now + 0.42);
    thud.connect(tg);
    tg.connect(this.sfxMasterGain);
    thud.start(now + 0.24);
    thud.stop(now + 0.44);

    this.music.playMusicalAccent('music_curtain', 'room4');
  }

  /** Heavy brass & mahogany metronome tumbling off the music stand and wedging onto the grand piano rim */
  public playMetronomeRoll() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain || !this.noiseBuffer) return;
    const now = ctx.currentTime;

    // 1. Two hollow mahogany-on-soundboard tumbling knocks
    [0.0, 0.19, 0.38].forEach((off, idx) => {
      const t = now + off;
      const knock = ctx.createOscillator();
      const kg = ctx.createGain();
      knock.type = 'triangle';
      knock.frequency.setValueAtTime(220 - idx * 32, t);
      knock.frequency.exponentialRampToValueAtTime(72, t + 0.095);
      kg.gain.setValueAtTime(0.0001, t);
      kg.gain.linearRampToValueAtTime(0.13 - idx * 0.022, t + 0.005);
      kg.gain.exponentialRampToValueAtTime(0.0001, t + 0.11);
      knock.connect(kg);
      kg.connect(this.sfxMasterGain!);
      knock.start(t);
      knock.stop(t + 0.12);
    });

    // 2. Subtle metallic brass pendulum ping inside the metronome casing
    const ping = ctx.createOscillator();
    const pg = ctx.createGain();
    ping.type = 'sine';
    ping.frequency.setValueAtTime(1680, now + 0.21);
    pg.gain.setValueAtTime(0.0001, now + 0.21);
    pg.gain.linearRampToValueAtTime(0.036, now + 0.215);
    pg.gain.exponentialRampToValueAtTime(0.0001, now + 0.52);
    ping.connect(pg);
    pg.connect(this.sfxMasterGain);
    ping.start(now + 0.21);
    ping.stop(now + 0.54);

    this.music.playMusicalAccent('music_metronome', 'room4');
  }

  /** Delicate muted metallic piano-wire plink when Nyx weaves through snapped 2056 strings under the lid */
  public playBrokenStringTwang() {
    if (this.muted) return;
    const ctx = this.ensureContext();
    if (!ctx || !this.sfxMasterGain) return;
    const now = ctx.currentTime;
    const base = 310 + Math.random() * 240;

    [
      { mult: 1.0, amp: 0.044, dur: 0.56 },
      { mult: 2.04, amp: 0.022, dur: 0.34 },
      { mult: 3.12, amp: 0.011, dur: 0.22 },
    ].forEach((p) => {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(base * p.mult, now);
      osc.frequency.exponentialRampToValueAtTime(base * p.mult * 0.96, now + p.dur);
      g.gain.setValueAtTime(0.0001, now);
      g.gain.linearRampToValueAtTime(p.amp, now + 0.004);
      g.gain.exponentialRampToValueAtTime(0.0001, now + p.dur);
      osc.connect(g);
      g.connect(this.sfxMasterGain!);
      osc.start(now);
      osc.stop(now + p.dur + 0.02);
    });
  }

  /** Retained for backwards compatibility on light UI/prop interactions */
  public playClick(pitch = 320) {
    this.playPawNudge(pitch);
  }
}

export const soundEngine = new NyxSolAudioEngine();
