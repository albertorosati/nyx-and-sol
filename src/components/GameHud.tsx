import React, { useState } from 'react';
import { ArrowLeft, Volume2, VolumeX } from 'lucide-react';
import { GameHudSnapshot, RoomId, RunMode } from '../game/types';

interface GameHudProps {
  hud: GameHudSnapshot;
  mode: RunMode;
  muted: boolean;
  musicVolume: number;
  sfxVolume: number;
  roomBanner: string | null;
  onToggleMute: () => void;
  onMusicVolumeChange: (v: number) => void;
  onSfxVolumeChange: (v: number) => void;
  disconnectedNotice: string | null;
  onSwitchCat: () => void;
  onSelectRoom: (roomId: RoomId) => void;
  onContinueLocalAfterDisconnect: () => void;
  onExitToLobby: () => void;
}

export const GameHud: React.FC<GameHudProps> = ({
  hud,
  mode,
  muted,
  musicVolume,
  sfxVolume,
  roomBanner,
  onToggleMute,
  onMusicVolumeChange,
  onSfxVolumeChange,
  disconnectedNotice,
  onSwitchCat,
  onSelectRoom,
  onContinueLocalAfterDisconnect,
  onExitToLobby,
}) => {
  const isPastEra = hud.year === '1956';
  const [menuOpen, setMenuOpen] = useState(false);

  return (
    <div className="pointer-events-none fixed inset-0 z-20">
      {/* Top-Left: Discreet room + year badge (e.g. Stanza 1 · 1956 / Stanza 2 · 2056) */}
      <div className="fixed left-5 top-5 flex items-center">
        <button
          type="button"
          onClick={mode === 'local' ? onSwitchCat : undefined}
          title={mode === 'local' ? 'Tab · Cambia linea temporale' : undefined}
          className={`pointer-events-auto inline-flex items-center gap-2 rounded-lg border px-3.5 py-1.5 font-serif text-sm font-medium tracking-[0.12em] tabular-nums transition-colors duration-300 ${
            isPastEra
              ? 'border-[#e0a458]/35 bg-[#1b130d]/85 text-[#f4cf99]'
              : 'border-[#8cb8ec]/35 bg-[#0c1322]/85 text-[#cde2fa]'
          } ${mode === 'local' ? 'cursor-pointer hover:border-white/40' : 'cursor-default'}`}
        >
          <span>{hud.roomLabel}</span>
          <span className="opacity-50">·</span>
          <span>{hud.year}</span>
        </button>
      </div>

      {/* Discreet 2s Room Title Banner (e.g. "Stanza 2 · Lo Studio") */}
      {roomBanner && (
        <div className="pointer-events-none fixed left-1/2 top-6 -translate-x-1/2 rounded-xl border border-[#e6d5bc]/20 bg-[#120e0b]/88 px-5 py-2 font-serif text-sm tracking-[0.16em] text-[#f3e4cc] shadow-lg">
          {roomBanner}
        </div>
      )}

      {/* Top-Right: Discreet audio toggle + compact menu/back switcher */}
      <div className="fixed right-5 top-5 flex flex-col items-end gap-2">
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={onToggleMute}
            aria-label={muted ? 'Attiva audio' : 'Disattiva audio'}
            title={muted ? 'Attiva audio' : 'Disattiva audio'}
            className="pointer-events-auto inline-flex h-9 w-9 items-center justify-center rounded-lg border border-white/10 bg-[#101014]/75 text-[#c8c0b4] transition-colors hover:border-white/25 hover:text-white"
          >
            {muted ? <VolumeX className="h-4 w-4" /> : <Volume2 className="h-4 w-4" />}
          </button>

          <button
            type="button"
            onClick={() => {
              if (mode === 'local') {
                setMenuOpen((v) => !v);
              } else {
                onExitToLobby();
              }
            }}
            aria-label="Menu stanze"
            title="Menu stanze"
            className="pointer-events-auto inline-flex h-9 w-9 items-center justify-center rounded-lg border border-white/10 bg-[#101014]/75 text-[#c8c0b4] transition-colors hover:border-white/25 hover:text-white"
          >
            <ArrowLeft className="h-4 w-4" />
          </button>
        </div>

        {/* Compact quiet quick-switch room menu (only when clicked in local mode) */}
        {mode === 'local' && menuOpen && (
          <div className="pointer-events-auto flex w-48 flex-col gap-1 rounded-xl border border-[#e6d5bc]/15 bg-[#120e0c]/95 p-1.5 text-xs shadow-xl">
            <button
              type="button"
              onClick={() => {
                setMenuOpen(false);
                onSelectRoom('room1');
              }}
              className={`rounded-lg px-3 py-2 text-left transition-colors ${
                hud.roomId === 'room1'
                  ? 'bg-[#d99443]/20 font-semibold text-[#f4cf99]'
                  : 'text-[#d4c6b4] hover:bg-white/8 hover:text-white'
              }`}
            >
              Stanza 1: Il Salotto
            </button>
            <button
              type="button"
              onClick={() => {
                setMenuOpen(false);
                onSelectRoom('room2');
              }}
              className={`rounded-lg px-3 py-2 text-left transition-colors ${
                hud.roomId === 'room2'
                  ? 'bg-[#d99443]/20 font-semibold text-[#f4cf99]'
                  : 'text-[#d4c6b4] hover:bg-white/8 hover:text-white'
              }`}
            >
              Stanza 2: Lo Studio
            </button>
            <button
              type="button"
              onClick={() => {
                setMenuOpen(false);
                onSelectRoom('room3');
              }}
              className={`rounded-lg px-3 py-2 text-left transition-colors ${
                hud.roomId === 'room3'
                  ? 'bg-[#d99443]/20 font-semibold text-[#f4cf99]'
                  : 'text-[#d4c6b4] hover:bg-white/8 hover:text-white'
              }`}
            >
              Stanza 3: La Cucina
            </button>
            <button
              type="button"
              onClick={() => {
                setMenuOpen(false);
                onSelectRoom('room4');
              }}
              className={`rounded-lg px-3 py-2 text-left transition-colors ${
                hud.roomId === 'room4'
                  ? 'bg-[#d99443]/20 font-semibold text-[#f4cf99]'
                  : 'text-[#d4c6b4] hover:bg-white/8 hover:text-white'
              }`}
            >
              Stanza 4: La Sala da Musica
            </button>
            <div className="my-0.5 border-t border-white/10" />
            <div className="space-y-2 px-2.5 py-1.5 text-[11px] text-[#b9ab9a]">
              <label className="flex items-center justify-between gap-2">
                <span>Musica</span>
                <input
                  type="range"
                  min={0}
                  max={100}
                  value={Math.round(musicVolume * 100)}
                  onChange={(e) => onMusicVolumeChange(Number(e.target.value) / 100)}
                  className="h-1 w-22 cursor-pointer accent-[#d99443]"
                  aria-label="Volume musica"
                />
              </label>
              <label className="flex items-center justify-between gap-2">
                <span>Effetti</span>
                <input
                  type="range"
                  min={0}
                  max={100}
                  value={Math.round(sfxVolume * 100)}
                  onChange={(e) => onSfxVolumeChange(Number(e.target.value) / 100)}
                  className="h-1 w-22 cursor-pointer accent-[#d99443]"
                  aria-label="Volume effetti"
                />
              </label>
            </div>
            <div className="my-0.5 border-t border-white/10" />
            <button
              type="button"
              onClick={() => {
                setMenuOpen(false);
                onExitToLobby();
              }}
              className="rounded-lg px-3 py-2 text-left text-[#a79886] transition-colors hover:bg-white/8 hover:text-white"
            >
              Torna al Menu
            </button>
          </div>
        )}
      </div>

      {/* Disconnection notice only if P2P partner drops */}
      {disconnectedNotice && (
        <div className="pointer-events-auto fixed left-1/2 top-5 flex -translate-x-1/2 items-center gap-3 rounded-xl border border-amber-400/30 bg-[#18130e]/95 px-4 py-2.5 text-xs text-amber-100 shadow-lg">
          <span>{disconnectedNotice}</span>
          <button
            type="button"
            onClick={onContinueLocalAfterDisconnect}
            className="rounded-lg bg-[#d99443] px-3 py-1 font-semibold text-[#17110b] hover:bg-[#e5a659] whitespace-nowrap"
          >
            Continua in Locale
          </button>
        </div>
      )}
    </div>
  );
};

