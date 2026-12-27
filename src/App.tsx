import { useCallback, useEffect, useRef, useState } from 'react';
import { RotateCcw } from 'lucide-react';
import { GameHud } from './components/GameHud';
import { LobbyOverlay } from './components/LobbyOverlay';
import { soundEngine } from './game/audio';
import { NyxSolSceneEngine } from './game/sceneEngine';
import { loadPrefs, savePrefs } from './game/storage';
import {
  CatId,
  GameHudSnapshot,
  RoomId,
  RunMode,
  TimelineYear,
  WebRTCMessage,
} from './game/types';
import { ConnectionStatus, ServerlessWebRTCBridge } from './game/webrtc';

type AppPhase = 'lobby' | 'playing' | 'victory';

export default function App() {
  const initialPrefs = useRef(loadPrefs()).current;

  // Persistent isolated WebGL mount ref
  const canvasMountRef = useRef<HTMLDivElement | null>(null);
  const engineRef = useRef<NyxSolSceneEngine | null>(null);
  const rtcRef = useRef<ServerlessWebRTCBridge | null>(null);

  const [phase, setPhase] = useState<AppPhase>('lobby');
  const [chosenCat, setChosenCat] = useState<CatId>('sol');
  const [muted, setMuted] = useState(initialPrefs.muted);
  const [musicVolume, setMusicVolume] = useState(initialPrefs.musicVolume);
  const [sfxVolume, setSfxVolume] = useState(initialPrefs.sfxVolume);

  const [mode, setMode] = useState<RunMode>('local');
  const [completedRoomId, setCompletedRoomId] = useState<RoomId>('room2');
  const [hud, setHud] = useState<GameHudSnapshot | null>(null);
  const [disconnectedNotice, setDisconnectedNotice] = useState<string | null>(null);
  const [veilState, setVeilState] = useState<{ year: TimelineYear; active: boolean }>({
    year: '1956',
    active: false,
  });
  const [roomFadeOut, setRoomFadeOut] = useState(false);
  const [roomBanner, setRoomBanner] = useState<string | null>(null);
  const [victoryVisible, setVictoryVisible] = useState(false);
  const veilTimerRef = useRef<number | null>(null);
  const transitionTimerRef = useRef<number | null>(null);
  const bannerTimerRef = useRef<number | null>(null);

  // WebRTC pairing UI state
  const [rtcStatus, setRtcStatus] = useState<ConnectionStatus>('idle');
  const [rtcError, setRtcError] = useState<string | null>(null);
  const [inviteCode, setInviteCode] = useState('');
  const [answerCode, setAnswerCode] = useState('');
  const pendingCoopRoleRef = useRef<'host' | 'guest' | null>(null);

  const modeRef = useRef<RunMode>(mode);
  const chosenCatRef = useRef<CatId>(chosenCat);
  const phaseRef = useRef<AppPhase>(phase);

  modeRef.current = mode;
  chosenCatRef.current = chosenCat;
  phaseRef.current = phase;

  useEffect(() => {
    soundEngine.setMuted(muted);
    soundEngine.setMusicVolume(musicVolume);
    soundEngine.setSfxVolume(sfxVolume);
    savePrefs({ muted, musicVolume, sfxVolume });
  }, [muted, musicVolume, sfxVolume]);

  // Initialize Web AudioContext cleanly on the very first user pointer or keyboard interaction
  useEffect(() => {
    const unlockAudio = () => {
      soundEngine.unlock();
    };
    window.addEventListener('pointerdown', unlockAudio, { once: true });
    window.addEventListener('keydown', unlockAudio, { once: true });
    return () => {
      window.removeEventListener('pointerdown', unlockAudio);
      window.removeEventListener('keydown', unlockAudio);
    };
  }, []);

  useEffect(() => {
    if (phase === 'victory') {
      setVictoryVisible(false);
      const id = window.requestAnimationFrame(() => setVictoryVisible(true));
      return () => window.cancelAnimationFrame(id);
    }
    setVictoryVisible(false);
  }, [phase]);

  const showRoomBanner = useCallback((label: string) => {
    if (bannerTimerRef.current !== null) {
      window.clearTimeout(bannerTimerRef.current);
    }
    setRoomBanner(label);
    bannerTimerRef.current = window.setTimeout(() => {
      setRoomBanner(null);
      bannerTimerRef.current = null;
    }, 2200);
  }, []);

  const triggerTimelineVeil = useCallback((year: TimelineYear) => {
    if (veilTimerRef.current !== null) {
      window.clearTimeout(veilTimerRef.current);
    }
    setVeilState({ year, active: true });
    veilTimerRef.current = window.setTimeout(() => {
      setVeilState((prev) => ({ ...prev, active: false }));
      veilTimerRef.current = null;
    }, 150);
  }, []);

  const startLocalRoom = useCallback(
    (roomId: RoomId = 'room1') => {
      if (transitionTimerRef.current !== null) {
        window.clearTimeout(transitionTimerRef.current);
        transitionTimerRef.current = null;
      }
      setRoomFadeOut(false);
      setMode('local');
      setChosenCat('sol');
      setDisconnectedNotice(null);
      setPhase('playing');
      engineRef.current?.setInputLocked(false);
      engineRef.current?.startRoom(roomId, 'local', 'sol');
      if (roomId === 'room2') {
        showRoomBanner('Stanza 2 · Lo Studio');
      } else if (roomId === 'room3') {
        showRoomBanner('Stanza 3 · La Cucina');
      } else if (roomId === 'room4') {
        showRoomBanner('Stanza 4 · La Sala da Musica');
      } else {
        setRoomBanner(null);
      }
    },
    [showRoomBanner],
  );

  const handleRoomCompleted = useCallback(
    (roomId: RoomId) => {
      if (modeRef.current === 'coop-host') {
        rtcRef.current?.send({ type: 'room:completed' });
        setCompletedRoomId(roomId);
        setPhase('victory');
        engineRef.current?.setInputLocked(true);
        return;
      }

      // Local mode: crossing Room 1, Room 2, or Room 3's open exit transitions smoothly into the next room!
      if (roomId === 'room1' || roomId === 'room2' || roomId === 'room3') {
        const nextRoom: RoomId =
          roomId === 'room1' ? 'room2' : roomId === 'room2' ? 'room3' : 'room4';
        const nextBanner =
          nextRoom === 'room2'
            ? 'Stanza 2 · Lo Studio'
            : nextRoom === 'room3'
              ? 'Stanza 3 · La Cucina'
              : 'Stanza 4 · La Sala da Musica';
        engineRef.current?.setInputLocked(true);
        setRoomFadeOut(true);

        if (transitionTimerRef.current !== null) {
          window.clearTimeout(transitionTimerRef.current);
        }
        transitionTimerRef.current = window.setTimeout(() => {
          engineRef.current?.startRoom(nextRoom, 'local', 'sol');
          engineRef.current?.setInputLocked(false);
          setPhase('playing');
          setRoomFadeOut(false);
          showRoomBanner(nextBanner);
          transitionTimerRef.current = null;
        }, 480);
        return;
      }

      setCompletedRoomId(roomId);
      setPhase('victory');
      engineRef.current?.setInputLocked(true);
    },
    [showRoomBanner],
  );

  // Initialize Three.js diorama engine & Serverless WebRTC bridge once on mount
  useEffect(() => {
    const mountEl = canvasMountRef.current;
    if (!mountEl) return;

    const rtc = new ServerlessWebRTCBridge();
    rtcRef.current = rtc;

    const engine = new NyxSolSceneEngine(mountEl, {
      onHudUpdate: (snapshot) => setHud(snapshot),
      onFloatingPromptFrame: () => {},
      onTimelineShift: (year) => triggerTimelineVeil(year),
      onRoomCompleted: (roomId) => handleRoomCompleted(roomId),
      onSendMessage: (msg) => rtc.send(msg),
    });
    engineRef.current = engine;

    const unsubStatus = rtc.onStatus((status, detail) => {
      setRtcStatus(status);
      if (status === 'error' && detail) {
        setRtcError(detail);
      }
      if (status === 'disconnected' && phaseRef.current === 'playing') {
        setDisconnectedNotice(
          detail || 'Collegamento interrotto. Puoi continuare in locale con Tab.',
        );
      }
      if (status === 'connected' && pendingCoopRoleRef.current === 'host') {
        setMode('coop-host');
        setDisconnectedNotice(null);
        setPhase('playing');
        engine.setInputLocked(false);
        engine.startParlor('coop-host', chosenCatRef.current);

        const initialSnap = engine.getRoomStateSnapshot();
        rtc.send({
          type: 'run:init',
          hostCat: chosenCatRef.current,
          roomState: initialSnap,
        });
      }
    });

    const unsubMsg = rtc.onMessage((msg: WebRTCMessage) => {
      if (msg.type === 'run:init') {
        const guestCat: CatId = msg.hostCat === 'nyx' ? 'sol' : 'nyx';
        setChosenCat(guestCat);
        setMode('coop-guest');
        setDisconnectedNotice(null);
        setPhase('playing');
        engine.setInputLocked(false);
        engine.startParlor('coop-guest', guestCat, msg.roomState);
        return;
      }

      if (msg.type === 'room:completed') {
        setCompletedRoomId('room1');
        setPhase('victory');
        engine.setInputLocked(true);
        return;
      }

      engine.handleRemoteMessage(msg);
    });

    return () => {
      if (veilTimerRef.current !== null) {
        window.clearTimeout(veilTimerRef.current);
      }
      if (transitionTimerRef.current !== null) {
        window.clearTimeout(transitionTimerRef.current);
      }
      if (bannerTimerRef.current !== null) {
        window.clearTimeout(bannerTimerRef.current);
      }
      unsubStatus();
      unsubMsg();
      rtc.close();
      engine.dispose();
      engineRef.current = null;
      rtcRef.current = null;
    };
  }, [handleRoomCompleted, triggerTimelineVeil]);

  const handleExitToLobby = () => {
    if (transitionTimerRef.current !== null) {
      window.clearTimeout(transitionTimerRef.current);
      transitionTimerRef.current = null;
    }
    setRoomFadeOut(false);
    setRoomBanner(null);
    rtcRef.current?.close();
    setInviteCode('');
    setAnswerCode('');
    setRtcError(null);
    setRtcStatus('idle');
    setDisconnectedNotice(null);
    pendingCoopRoleRef.current = null;
    setPhase('lobby');
    engineRef.current?.showLobby();
  };

  const handleContinueLocalAfterDisconnect = () => {
    const snap = engineRef.current?.getRoomStateSnapshot();
    rtcRef.current?.close();
    setMode('local');
    setDisconnectedNotice(null);
    if (snap) {
      engineRef.current?.startRoom(snap.roomId ?? 'room1', 'local', chosenCatRef.current, snap);
    }
  };

  return (
    <div className="relative h-full w-full overflow-hidden bg-[#120d0a]">
      {/* Dedicated isolated WebGL canvas mount */}
      <div ref={canvasMountRef} className="fixed inset-0 z-0 h-full w-full" />

      {/* Start Screen Overlay */}
      {phase === 'lobby' && (
        <LobbyOverlay
          chosenCat={chosenCat}
          onChosenCatChange={setChosenCat}
          muted={muted}
          onToggleMute={() => setMuted((m) => !m)}
          onStartLocal={startLocalRoom}
          rtcStatus={rtcStatus}
          rtcError={rtcError}
          inviteCode={inviteCode}
          answerCode={answerCode}
          onCreateHostInvite={async () => {
            pendingCoopRoleRef.current = 'host';
            setRtcError(null);
            const code = await rtcRef.current!.createInviteCode();
            setInviteCode(code);
          }}
          onCompleteHostWithAnswer={async (ans) => {
            setRtcError(null);
            await rtcRef.current!.completeWithAnswer(ans);
          }}
          onAcceptGuestInvite={async (inv) => {
            pendingCoopRoleRef.current = 'guest';
            setRtcError(null);
            const ans = await rtcRef.current!.acceptInviteAndCreateAnswer(inv);
            setAnswerCode(ans);
          }}
          onResetRtc={() => {
            rtcRef.current?.close();
            setInviteCode('');
            setAnswerCode('');
            setRtcError(null);
            setRtcStatus('idle');
            pendingCoopRoleRef.current = null;
          }}
        />
      )}

      {/* Silky ~300ms warm/cool timeline shift veil */}
      <div
        aria-hidden="true"
        className={`pointer-events-none fixed inset-0 z-10 transition-opacity duration-150 ease-out ${
          veilState.active ? 'opacity-100' : 'opacity-0'
        }`}
        style={{
          background:
            veilState.year === '1956'
              ? 'radial-gradient(circle at 50% 50%, rgba(244, 191, 108, 0.14) 0%, rgba(212, 134, 52, 0.28) 100%)'
              : 'radial-gradient(circle at 50% 50%, rgba(120, 178, 245, 0.14) 0%, rgba(36, 72, 136, 0.30) 100%)',
        }}
      />

      {/* Smooth Cross-Room Fade Curtain (Room 1 -> Room 2) */}
      <div
        aria-hidden="true"
        className={`pointer-events-none fixed inset-0 z-30 bg-[#0d0a08] transition-opacity duration-500 ease-in-out ${
          roomFadeOut ? 'opacity-100' : 'opacity-0'
        }`}
      />

      {/* Minimal In-Game HUD */}
      {phase === 'playing' && hud && (
        <GameHud
          hud={hud}
          mode={mode}
          muted={muted}
          musicVolume={musicVolume}
          sfxVolume={sfxVolume}
          roomBanner={roomBanner}
          onToggleMute={() => {
            soundEngine.unlock();
            setMuted((m) => !m);
          }}
          onMusicVolumeChange={(v) => {
            soundEngine.unlock();
            setMusicVolume(v);
          }}
          onSfxVolumeChange={(v) => {
            soundEngine.unlock();
            setSfxVolume(v);
          }}
          disconnectedNotice={disconnectedNotice}
          onSwitchCat={() => engineRef.current?.switchLocalCat()}
          onSelectRoom={startLocalRoom}
          onContinueLocalAfterDisconnect={handleContinueLocalAfterDisconnect}
          onExitToLobby={handleExitToLobby}
        />
      )}

      {/* Smooth Fade-In Minimal Room Completion Overlay */}
      {phase === 'victory' && (
        <div
          className={`fixed inset-0 z-40 flex items-center justify-center bg-black/55 p-5 transition-opacity duration-500 ease-out ${
            victoryVisible ? 'opacity-100' : 'opacity-0'
          }`}
        >
          <div
            className={`w-full max-w-xs rounded-2xl border border-[#e6d5bc]/18 bg-[#130f0c]/96 p-7 text-center shadow-2xl transition-all duration-500 ease-out ${
              victoryVisible ? 'translate-y-0 scale-100' : 'translate-y-3 scale-95'
            }`}
          >
            <p className="text-xs tracking-[0.22em] uppercase text-[#c79a5b]">
              1956 · 2056
            </p>
            <h2 className="mt-2 text-2xl font-semibold text-[#f7f1e6]">
              {completedRoomId === 'room4'
                ? 'Stanza 4 completata'
                : completedRoomId === 'room3'
                  ? 'Stanza 3 completata'
                  : completedRoomId === 'room2'
                    ? 'Stanza 2 completata'
                    : 'Stanza 1 completata'}
            </h2>

            <div className="mt-6 flex gap-2.5">
              {mode === 'local' && (
                <button
                  type="button"
                  onClick={() => startLocalRoom(completedRoomId)}
                  className="flex flex-1 items-center justify-center gap-2 rounded-xl bg-[#d99443] px-4 py-3 text-sm font-semibold text-[#17110b] transition-colors hover:bg-[#e5a659] whitespace-nowrap"
                >
                  <RotateCcw className="h-4 w-4" />
                  <span>Rigioca</span>
                </button>
              )}
              {(completedRoomId === 'room4' || completedRoomId === 'room3') && mode === 'local' ? (
                <button
                  type="button"
                  onClick={handleExitToLobby}
                  className="flex-1 rounded-xl border border-white/12 bg-white/6 px-4 py-3 text-sm font-medium text-white transition-colors hover:bg-white/12 whitespace-nowrap"
                >
                  Torna alle Stanze
                </button>
              ) : completedRoomId === 'room2' && mode === 'local' ? (
                <button
                  type="button"
                  onClick={() => startLocalRoom('room1')}
                  className="flex-1 rounded-xl border border-white/12 bg-white/6 px-4 py-3 text-sm font-medium text-white transition-colors hover:bg-white/12 whitespace-nowrap"
                >
                  Torna al Salotto
                </button>
              ) : (
                <button
                  type="button"
                  onClick={handleExitToLobby}
                  className="flex-1 rounded-xl border border-white/12 bg-white/6 px-4 py-3 text-sm font-medium text-white transition-colors hover:bg-white/12 whitespace-nowrap"
                >
                  Menu
                </button>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
