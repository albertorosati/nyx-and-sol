import { WebRTCMessage } from './types';

const ICE_SERVERS: RTCIceServer[] = [
  { urls: 'stun:stun.l.google.com:19302' },
  { urls: 'stun:stun1.l.google.com:19302' },
  { urls: 'stun:stun2.l.google.com:19302' },
];

interface SignalPayload {
  t: 'offer' | 'answer';
  s: string;
}

function bytesToBase64Url(bytes: Uint8Array): string {
  let bin = '';
  for (let i = 0; i < bytes.length; i++) {
    bin += String.fromCharCode(bytes[i]);
  }
  return btoa(bin).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function base64UrlToBytes(str: string): Uint8Array {
  const padded = str.replace(/-/g, '+').replace(/_/g, '/') + '==='.slice((str.length + 3) % 4);
  const bin = atob(padded);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) {
    out[i] = bin.charCodeAt(i);
  }
  return out;
}

async function encodeSignal(payload: SignalPayload): Promise<string> {
  const prefix = payload.t === 'offer' ? 'NYX1-' : 'SOL1-';
  const rawBytes = new TextEncoder().encode(JSON.stringify(payload));
  if (typeof CompressionStream !== 'undefined') {
    try {
      const cs = new CompressionStream('deflate-raw');
      const writer = cs.writable.getWriter();
      writer.write(rawBytes);
      writer.close();
      const buf = await new Response(cs.readable).arrayBuffer();
      return `${prefix}Z.${bytesToBase64Url(new Uint8Array(buf))}`;
    } catch {
      // Fall back to plain base64url
    }
  }
  return `${prefix}P.${bytesToBase64Url(rawBytes)}`;
}

async function decodeSignal(code: string): Promise<SignalPayload> {
  const clean = code.trim().replace(/\s+/g, '');
  const dot = clean.indexOf('.');
  if (dot < 5) {
    throw new Error('Formato codice non valido. Assicurati di aver incollato tutto il codice.');
  }
  const header = clean.slice(0, dot);
  const body = clean.slice(dot + 1);
  const bytes = base64UrlToBytes(body);
  let jsonStr: string;

  if (header.endsWith('Z') && typeof DecompressionStream !== 'undefined') {
    const ds = new DecompressionStream('deflate-raw');
    const writer = ds.writable.getWriter();
    writer.write(bytes as unknown as BufferSource);
    writer.close();
    const buf = await new Response(ds.readable).arrayBuffer();
    jsonStr = new TextDecoder().decode(buf);
  } else {
    jsonStr = new TextDecoder().decode(bytes);
  }

  const parsed = JSON.parse(jsonStr) as SignalPayload;
  if (!parsed || (parsed.t !== 'offer' && parsed.t !== 'answer') || typeof parsed.s !== 'string') {
    throw new Error('Codice incompleto o danneggiato.');
  }
  return parsed;
}

function waitForIceGathering(pc: RTCPeerConnection, timeoutMs = 2600): Promise<void> {
  if (pc.iceGatheringState === 'complete') return Promise.resolve();
  return new Promise((resolve) => {
    let settled = false;
    const finish = () => {
      if (settled) return;
      settled = true;
      pc.removeEventListener('icegatheringstatechange', onState);
      clearTimeout(timer);
      resolve();
    };
    const onState = () => {
      if (pc.iceGatheringState === 'complete') finish();
    };
    const timer = window.setTimeout(finish, timeoutMs);
    pc.addEventListener('icegatheringstatechange', onState);
  });
}

export type ConnectionStatus = 'idle' | 'gathering' | 'waiting_answer' | 'connecting' | 'connected' | 'disconnected' | 'error';

export class ServerlessWebRTCBridge {
  private pc: RTCPeerConnection | null = null;
  private channel: RTCDataChannel | null = null;
  private messageHandlers = new Set<(msg: WebRTCMessage) => void>();
  private statusHandlers = new Set<(status: ConnectionStatus, detail?: string) => void>();
  private status: ConnectionStatus = 'idle';

  onMessage(cb: (msg: WebRTCMessage) => void): () => void {
    this.messageHandlers.add(cb);
    return () => this.messageHandlers.delete(cb);
  }

  onStatus(cb: (status: ConnectionStatus, detail?: string) => void): () => void {
    this.statusHandlers.add(cb);
    return () => this.statusHandlers.delete(cb);
  }

  getStatus(): ConnectionStatus {
    return this.status;
  }

  isConnected(): boolean {
    return this.status === 'connected' && this.channel?.readyState === 'open';
  }

  private emitStatus(status: ConnectionStatus, detail?: string) {
    this.status = status;
    this.statusHandlers.forEach((h) => h(status, detail));
  }

  private bindChannel(dc: RTCDataChannel) {
    this.channel = dc;
    dc.onopen = () => {
      this.emitStatus('connected');
    };
    dc.onclose = () => {
      if (this.status === 'connected') {
        this.emitStatus('disconnected', 'Connessione con il partner interrotta.');
      }
    };
    dc.onerror = () => {
      this.emitStatus('error', 'Errore sul canale peer-to-peer.');
    };
    dc.onmessage = (ev) => {
      try {
        const msg = JSON.parse(String(ev.data)) as WebRTCMessage;
        this.messageHandlers.forEach((h) => h(msg));
      } catch {
        // Ignore malformed packets
      }
    };
  }

  private initPeer(): RTCPeerConnection {
    this.close();
    const pc = new RTCPeerConnection({ iceServers: ICE_SERVERS });
    this.pc = pc;
    pc.onconnectionstatechange = () => {
      if (pc.connectionState === 'failed' || pc.connectionState === 'disconnected') {
        this.emitStatus('disconnected', 'Il collegamento peer-to-peer si è chiuso.');
      }
    };
    return pc;
  }

  /** Host Step 1: Create Offer Invite Code */
  async createInviteCode(): Promise<string> {
    this.emitStatus('gathering');
    const pc = this.initPeer();
    const dc = pc.createDataChannel('nyxsol-coop', { ordered: true });
    this.bindChannel(dc);

    const offer = await pc.createOffer();
    await pc.setLocalDescription(offer);
    await waitForIceGathering(pc);

    if (!pc.localDescription?.sdp) {
      this.emitStatus('error', 'Impossibile generare il codice invito WebRTC.');
      throw new Error('Local SDP non disponibile');
    }

    const code = await encodeSignal({ t: 'offer', s: pc.localDescription.sdp });
    this.emitStatus('waiting_answer');
    return code;
  }

  /** Guest Step 2: Accept Offer Invite Code and produce Answer Code */
  async acceptInviteAndCreateAnswer(inviteCode: string): Promise<string> {
    const payload = await decodeSignal(inviteCode);
    if (payload.t !== 'offer') {
      throw new Error('Questo sembra un Codice Risposta, non un Codice Invito (deve iniziare con NYX1-).');
    }
    this.emitStatus('gathering');
    const pc = this.initPeer();
    pc.ondatachannel = (ev) => {
      this.bindChannel(ev.channel);
    };

    await pc.setRemoteDescription({ type: 'offer', sdp: payload.s });
    const answer = await pc.createAnswer();
    await pc.setLocalDescription(answer);
    await waitForIceGathering(pc);

    if (!pc.localDescription?.sdp) {
      this.emitStatus('error', 'Impossibile generare il codice di risposta.');
      throw new Error('Local Answer SDP non disponibile');
    }

    const code = await encodeSignal({ t: 'answer', s: pc.localDescription.sdp });
    this.emitStatus('connecting');
    return code;
  }

  /** Host Step 3: Paste Guest's Answer Code to finalize P2P link */
  async completeWithAnswer(answerCode: string): Promise<void> {
    if (!this.pc) {
      throw new Error('Crea prima un Codice Invito prima di incollare la risposta.');
    }
    const payload = await decodeSignal(answerCode);
    if (payload.t !== 'answer') {
      throw new Error('Questo non è un Codice Risposta valido (deve iniziare con SOL1-).');
    }
    this.emitStatus('connecting');
    await this.pc.setRemoteDescription({ type: 'answer', sdp: payload.s });
  }

  send(msg: WebRTCMessage) {
    if (this.channel && this.channel.readyState === 'open') {
      try {
        this.channel.send(JSON.stringify(msg));
      } catch {
        // Ignore transient buffer errors
      }
    }
  }

  close() {
    try {
      this.channel?.close();
    } catch {
      // ignore
    }
    try {
      this.pc?.close();
    } catch {
      // ignore
    }
    this.channel = null;
    this.pc = null;
    this.status = 'idle';
  }
}
