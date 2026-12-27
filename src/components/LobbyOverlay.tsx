import React, { useState } from 'react';
import {
  Check,
  ChevronDown,
  ChevronUp,
  Copy,
  Link2,
  Play,
  Users,
  Volume2,
  VolumeX,
} from 'lucide-react';
import { CatId, RoomId } from '../game/types';
import { ConnectionStatus } from '../game/webrtc';

interface LobbyOverlayProps {
  chosenCat: CatId;
  onChosenCatChange: (c: CatId) => void;
  muted: boolean;
  onToggleMute: () => void;
  onStartLocal: (roomId: RoomId) => void;
  // WebRTC handlers
  rtcStatus: ConnectionStatus;
  rtcError: string | null;
  inviteCode: string;
  answerCode: string;
  onCreateHostInvite: () => Promise<void>;
  onCompleteHostWithAnswer: (answer: string) => Promise<void>;
  onAcceptGuestInvite: (invite: string) => Promise<void>;
  onResetRtc: () => void;
}

type CoopRole = 'host' | 'guest';

export const LobbyOverlay: React.FC<LobbyOverlayProps> = ({
  chosenCat,
  onChosenCatChange,
  muted,
  onToggleMute,
  onStartLocal,
  rtcStatus,
  rtcError,
  inviteCode,
  answerCode,
  onCreateHostInvite,
  onCompleteHostWithAnswer,
  onAcceptGuestInvite,
  onResetRtc,
}) => {
  const [coopOpen, setCoopOpen] = useState(false);
  const [coopRole, setCoopRole] = useState<CoopRole>('host');
  const [hostAnswerInput, setHostAnswerInput] = useState('');
  const [guestInviteInput, setGuestInviteInput] = useState('');
  const [copiedField, setCopiedField] = useState<'invite' | 'answer' | null>(null);
  const [localError, setLocalError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const copyText = async (text: string, field: 'invite' | 'answer') => {
    try {
      await navigator.clipboard.writeText(text);
      setCopiedField(field);
      window.setTimeout(() => setCopiedField(null), 2000);
    } catch {
      setLocalError('Copia manuale: seleziona il testo nel riquadro e premi Ctrl+C.');
    }
  };

  const handleHostCreate = async () => {
    setLocalError(null);
    setBusy(true);
    try {
      await onCreateHostInvite();
    } catch (err) {
      setLocalError(err instanceof Error ? err.message : 'Errore nella creazione dell’invito.');
    } finally {
      setBusy(false);
    }
  };

  const handleHostConnect = async () => {
    if (!hostAnswerInput.trim()) {
      setLocalError('Incolla prima il codice risposta ricevuto dal partner.');
      return;
    }
    setLocalError(null);
    setBusy(true);
    try {
      await onCompleteHostWithAnswer(hostAnswerInput);
    } catch (err) {
      setLocalError(err instanceof Error ? err.message : 'Codice risposta non valido.');
    } finally {
      setBusy(false);
    }
  };

  const handleGuestAccept = async () => {
    if (!guestInviteInput.trim()) {
      setLocalError('Incolla prima il codice invito ricevuto dall’Host.');
      return;
    }
    setLocalError(null);
    setBusy(true);
    try {
      await onAcceptGuestInvite(guestInviteInput);
    } catch (err) {
      setLocalError(err instanceof Error ? err.message : 'Codice invito non valido.');
    } finally {
      setBusy(false);
    }
  };

  const activeError = localError || rtcError;

  return (
    <div className="pointer-events-none fixed inset-0 z-20 flex flex-col justify-between p-6 md:p-10">
      {/* Top quiet utility bar */}
      <header className="pointer-events-auto flex items-center justify-between gap-4">
        <span className="text-xs tracking-[0.22em] uppercase text-[#c7b8a3]/85">
          Casa · 1956 &amp; 2056
        </span>

        <button
          type="button"
          onClick={onToggleMute}
          className="inline-flex h-9 w-9 items-center justify-center rounded-lg border border-[#e6d5bc]/15 bg-[#14100d]/85 text-[#d6c8b6] transition-colors hover:border-[#e6d5bc]/35 hover:text-white"
          aria-label={muted ? 'Attiva audio' : 'Disattiva audio'}
          title={muted ? 'Attiva audio' : 'Disattiva audio'}
        >
          {muted ? <VolumeX className="h-4 w-4" /> : <Volume2 className="h-4 w-4" />}
        </button>
      </header>

      {/* Main editorial start card on left flank, leaving the diorama clear */}
      <div className="pointer-events-auto my-auto flex w-full max-w-[440px] flex-col rounded-2xl border border-[#e6d5bc]/14 bg-[#120e0c]/90 p-7 shadow-2xl max-h-[82vh] overflow-y-auto">
        <div>
          <h1 className="text-4xl font-semibold tracking-tight text-[#f7f1e6]">
            Nyx &amp; Sol
          </h1>
          <p className="mt-2 text-sm leading-relaxed text-[#b9ab9a]">
            Una casa rimasta ferma nel 1958. Solo due gatti riescono ancora a vedersi attraverso un secolo.
          </p>
        </div>

        {/* HUGE Primary Local Test CTA + One-Click Room Selector */}
        <div className="mt-7">
          <button
            type="button"
            onClick={() => onStartLocal('room1')}
            className="flex w-full items-center justify-center gap-3 rounded-xl bg-[#d99443] px-6 py-4.5 text-base font-semibold text-[#17110b] shadow-lg transition-colors hover:bg-[#e5a659] whitespace-nowrap"
          >
            <Play className="h-5 w-5 fill-current" />
            <span>Gioca subito (Test Locale)</span>
          </button>

          <div className="mt-2.5 grid grid-cols-2 gap-2">
            <button
              type="button"
              onClick={() => onStartLocal('room1')}
              className="rounded-lg border border-[#e6d5bc]/16 bg-[#1b1511]/90 px-3 py-2.5 text-xs font-medium text-[#ebd8bc] transition-colors hover:border-[#d99443]/55 hover:bg-[#241c16] hover:text-white"
            >
              Stanza 1: Il Salotto
            </button>
            <button
              type="button"
              onClick={() => onStartLocal('room2')}
              className="rounded-lg border border-[#e6d5bc]/16 bg-[#1b1511]/90 px-3 py-2.5 text-xs font-medium text-[#ebd8bc] transition-colors hover:border-[#d99443]/55 hover:bg-[#241c16] hover:text-white"
            >
              Stanza 2: Lo Studio
            </button>
            <button
              type="button"
              onClick={() => onStartLocal('room3')}
              className="rounded-lg border border-[#e6d5bc]/16 bg-[#1b1511]/90 px-3 py-2.5 text-xs font-medium text-[#ebd8bc] transition-colors hover:border-[#d99443]/55 hover:bg-[#241c16] hover:text-white"
            >
              Stanza 3: La Cucina
            </button>
            <button
              type="button"
              onClick={() => onStartLocal('room4')}
              className="rounded-lg border border-[#e6d5bc]/16 bg-[#1b1511]/90 px-3 py-2.5 text-xs font-medium text-[#ebd8bc] transition-colors hover:border-[#d99443]/55 hover:bg-[#241c16] hover:text-white"
            >
              Stanza 4: La Sala da Musica
            </button>
          </div>

          <p className="mt-3 text-center text-xs leading-relaxed text-[#9e907f]">
            <span className="font-mono text-[#e5c89b]">WASD / Frecce</span> movimento ·{' '}
            <span className="font-mono text-[#e5c89b]">Spazio</span> salto ·{' '}
            <span className="font-mono text-[#e5c89b]">Q</span> miagolio ·{' '}
            <span className="font-mono text-[#e5c89b]">Tab</span> epoca
          </p>
        </div>

        {/* Collapsible Secondary WebRTC P2P Panel (hidden until clicked) */}
        <div className="mt-6 border-t border-[#e6d5bc]/10 pt-5">
          <button
            type="button"
            onClick={() => {
              setCoopOpen((v) => !v);
              setLocalError(null);
            }}
            aria-expanded={coopOpen}
            className="flex w-full items-center justify-between rounded-lg border border-[#e6d5bc]/12 bg-[#1a1512]/80 px-4 py-2.5 text-xs font-medium text-[#d4c6b4] transition-colors hover:border-[#e6d5bc]/25 hover:text-white"
          >
            <span className="inline-flex items-center gap-2 whitespace-nowrap">
              <Users className="h-3.5 w-3.5 text-[#c79a5b]" />
              <span>Co-op online (WebRTC P2P)</span>
            </span>
            {coopOpen ? <ChevronUp className="h-4 w-4" /> : <ChevronDown className="h-4 w-4" />}
          </button>

          {coopOpen && (
            <div className="mt-4 space-y-4">
              <div className="grid grid-cols-2 gap-2">
                <button
                  type="button"
                  onClick={() => {
                    setCoopRole('host');
                    setLocalError(null);
                    onResetRtc();
                  }}
                  className={`rounded-lg border px-3 py-2 text-xs font-medium transition-colors whitespace-nowrap ${
                    coopRole === 'host'
                      ? 'border-[#d99443]/50 bg-[#231b15] text-[#f7f1e6]'
                      : 'border-white/10 bg-[#171310] text-[#9e907f] hover:text-white'
                  }`}
                >
                  Crea Stanza (Host)
                </button>
                <button
                  type="button"
                  onClick={() => {
                    setCoopRole('guest');
                    setLocalError(null);
                    onResetRtc();
                  }}
                  className={`rounded-lg border px-3 py-2 text-xs font-medium transition-colors whitespace-nowrap ${
                    coopRole === 'guest'
                      ? 'border-[#d99443]/50 bg-[#231b15] text-[#f7f1e6]'
                      : 'border-white/10 bg-[#171310] text-[#9e907f] hover:text-white'
                  }`}
                >
                  Unisciti con Codice
                </button>
              </div>

              {coopRole === 'host' ? (
                <div className="space-y-3">
                  <div>
                    <span className="mb-1.5 block text-[11px] text-[#a79886]">
                      La tua linea temporale
                    </span>
                    <div className="grid grid-cols-2 gap-2">
                      <button
                        type="button"
                        onClick={() => onChosenCatChange('sol')}
                        className={`rounded-lg border px-3 py-2 text-left text-xs transition-colors ${
                          chosenCat === 'sol'
                            ? 'border-[#d99443] bg-[#261b12] text-[#f7f1e6]'
                            : 'border-white/10 bg-[#171310] text-[#9e907f] hover:text-white'
                        }`}
                      >
                        <div className="font-semibold">Sol · 1956</div>
                      </button>
                      <button
                        type="button"
                        onClick={() => onChosenCatChange('nyx')}
                        className={`rounded-lg border px-3 py-2 text-left text-xs transition-colors ${
                          chosenCat === 'nyx'
                            ? 'border-[#7faef0] bg-[#121a28] text-[#eef4fc]'
                            : 'border-white/10 bg-[#171310] text-[#9e907f] hover:text-white'
                        }`}
                      >
                        <div className="font-semibold">Nyx · 2056</div>
                      </button>
                    </div>
                  </div>

                  {!inviteCode ? (
                    <button
                      type="button"
                      disabled={busy}
                      onClick={handleHostCreate}
                      className="flex w-full items-center justify-center gap-2 rounded-lg border border-[#d99443]/40 bg-[#231a12] px-4 py-2.5 text-xs font-semibold text-[#f3d4a5] transition-colors hover:bg-[#2d2116] disabled:opacity-60"
                    >
                      <Link2 className="h-3.5 w-3.5" />
                      <span>{busy ? 'Generazione invito P2P...' : 'Genera Codice Invito'}</span>
                    </button>
                  ) : (
                    <>
                      <div>
                        <div className="mb-1 flex items-center justify-between">
                          <span className="text-[11px] text-[#cbbba8]">
                            1. Invia il codice invito
                          </span>
                          <button
                            type="button"
                            onClick={() => copyText(inviteCode, 'invite')}
                            className="inline-flex items-center gap-1 text-[11px] font-medium text-[#e8a85a] hover:underline"
                          >
                            {copiedField === 'invite' ? (
                              <>
                                <Check className="h-3 w-3" />
                                <span>Copiato</span>
                              </>
                            ) : (
                              <>
                                <Copy className="h-3 w-3" />
                                <span>Copia</span>
                              </>
                            )}
                          </button>
                        </div>
                        <textarea
                          readOnly
                          rows={2}
                          value={inviteCode}
                          className="w-full resize-none rounded-lg border border-white/10 bg-[#0d0a09] p-2 font-mono text-[11px] text-[#a79886] focus:outline-none"
                        />
                      </div>

                      <div>
                        <label
                          htmlFor="host-answer"
                          className="mb-1 block text-[11px] text-[#cbbba8]"
                        >
                          2. Incolla il codice risposta del partner
                        </label>
                        <textarea
                          id="host-answer"
                          rows={2}
                          value={hostAnswerInput}
                          onChange={(e) => setHostAnswerInput(e.target.value)}
                          placeholder="SOL1-..."
                          className="w-full resize-none rounded-lg border border-white/10 bg-[#171310] p-2 font-mono text-[11px] text-white placeholder:text-[#6f6458] focus:border-[#d99443] focus:outline-none"
                        />
                      </div>

                      <button
                        type="button"
                        disabled={busy || rtcStatus === 'connecting'}
                        onClick={handleHostConnect}
                        className="flex w-full items-center justify-center rounded-lg bg-[#d99443] px-4 py-2.5 text-xs font-semibold text-[#17110b] transition-colors hover:bg-[#e5a659] disabled:opacity-60"
                      >
                        {rtcStatus === 'connecting' ? 'Connessione in corso...' : 'Collega e Avvia'}
                      </button>
                    </>
                  )}
                </div>
              ) : (
                <div className="space-y-3">
                  <div>
                    <label
                      htmlFor="guest-invite"
                      className="mb-1 block text-[11px] text-[#cbbba8]"
                    >
                      1. Incolla il codice invito dell’Host
                    </label>
                    <textarea
                      id="guest-invite"
                      rows={2}
                      value={guestInviteInput}
                      onChange={(e) => setGuestInviteInput(e.target.value)}
                      placeholder="NYX1-..."
                      className="w-full resize-none rounded-lg border border-white/10 bg-[#171310] p-2 font-mono text-[11px] text-white placeholder:text-[#6f6458] focus:border-[#d99443] focus:outline-none"
                    />
                  </div>

                  {!answerCode ? (
                    <button
                      type="button"
                      disabled={busy}
                      onClick={handleGuestAccept}
                      className="flex w-full items-center justify-center gap-2 rounded-lg bg-[#d99443] px-4 py-2.5 text-xs font-semibold text-[#17110b] transition-colors hover:bg-[#e5a659] disabled:opacity-60"
                    >
                      <Link2 className="h-3.5 w-3.5" />
                      <span>{busy ? 'Generazione risposta...' : 'Genera Codice Risposta'}</span>
                    </button>
                  ) : (
                    <div>
                      <div className="mb-1 flex items-center justify-between">
                        <span className="text-[11px] text-[#cbbba8]">
                          2. Invia la risposta all’Host
                        </span>
                        <button
                          type="button"
                          onClick={() => copyText(answerCode, 'answer')}
                          className="inline-flex items-center gap-1 text-[11px] font-medium text-[#e8a85a] hover:underline"
                        >
                          {copiedField === 'answer' ? (
                            <>
                              <Check className="h-3 w-3" />
                              <span>Copiato</span>
                            </>
                          ) : (
                            <>
                              <Copy className="h-3 w-3" />
                              <span>Copia</span>
                            </>
                          )}
                        </button>
                      </div>
                      <textarea
                        readOnly
                        rows={2}
                        value={answerCode}
                        className="w-full resize-none rounded-lg border border-white/10 bg-[#0d0a09] p-2 font-mono text-[11px] text-[#a79886] focus:outline-none"
                      />
                      <p className="mt-2 text-[11px] text-[#c7b8a3]">
                        In attesa che l’Host confermi il codice risposta...
                      </p>
                    </div>
                  )}
                </div>
              )}

              {activeError && (
                <p className="rounded-lg border border-red-400/25 bg-red-950/50 px-3 py-2 text-xs text-red-200">
                  {activeError}
                </p>
              )}
            </div>
          )}
        </div>
      </div>

      {/* Empty bottom spacer to balance vertical framing cleanly */}
      <div />
    </div>
  );
};
