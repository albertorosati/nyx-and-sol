import * as THREE from 'three';

function makeCanvas(w: number, h: number): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d')!;
  return [canvas, ctx];
}

function finalizeColorTexture(
  canvas: HTMLCanvasElement,
  repeatX: number,
  repeatY: number,
  maxAnisotropy: number,
): THREE.CanvasTexture {
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(repeatX, repeatY);
  tex.anisotropy = maxAnisotropy;
  tex.needsUpdate = true;
  return tex;
}

export function createPortraitTexture(variant: number, maxAnisotropy: number): THREE.CanvasTexture {
  const [canvas, ctx] = makeCanvas(256, 340);

  if (variant % 2 === 0) {
    // Chiaroscuro oil painting: Moonlit Victorian manor over misty pine valley
    const sky = ctx.createLinearGradient(0, 0, 0, 240);
    sky.addColorStop(0, '#0a0f1c');
    sky.addColorStop(0.45, '#19263c');
    sky.addColorStop(0.78, '#2d3748');
    sky.addColorStop(1, '#12151c');
    ctx.fillStyle = sky;
    ctx.fillRect(0, 0, 256, 340);

    for (let i = 0; i < 42; i++) {
      const cx = (i * 53) % 256;
      const cy = 22 + ((i * 29) % 150);
      const r = 18 + (i % 5) * 9;
      const g = ctx.createRadialGradient(cx, cy, 2, cx, cy, r);
      g.addColorStop(0, i % 3 === 0 ? 'rgba(130, 155, 190, 0.16)' : 'rgba(8, 12, 22, 0.34)');
      g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = g;
      ctx.fillRect(cx - r, cy - r, r * 2, r * 2);
    }

    const halo = ctx.createRadialGradient(168, 86, 8, 168, 86, 68);
    halo.addColorStop(0, 'rgba(244, 238, 220, 0.92)');
    halo.addColorStop(0.28, 'rgba(186, 206, 232, 0.38)');
    halo.addColorStop(1, 'rgba(20, 32, 54, 0)');
    ctx.fillStyle = halo;
    ctx.fillRect(90, 14, 156, 150);

    ctx.fillStyle = '#f5eedc';
    ctx.beginPath();
    ctx.arc(168, 86, 15, 0, Math.PI * 2);
    ctx.fill();

    ctx.fillStyle = '#0e131e';
    ctx.beginPath();
    ctx.moveTo(0, 235);
    ctx.lineTo(42, 188);
    ctx.lineTo(86, 204);
    ctx.lineTo(112, 168);
    ctx.lineTo(136, 192);
    ctx.lineTo(192, 178);
    ctx.lineTo(256, 212);
    ctx.lineTo(256, 340);
    ctx.lineTo(0, 340);
    ctx.closePath();
    ctx.fill();

    // Manor silhouette with single warm candlelit window
    ctx.fillStyle = '#07090e';
    ctx.fillRect(88, 148, 38, 50);
    ctx.beginPath();
    ctx.moveTo(84, 148);
    ctx.lineTo(107, 114);
    ctx.lineTo(130, 148);
    ctx.closePath();
    ctx.fill();
    ctx.fillRect(122, 134, 14, 62);
    ctx.beginPath();
    ctx.moveTo(120, 134);
    ctx.lineTo(129, 102);
    ctx.lineTo(138, 134);
    ctx.closePath();
    ctx.fill();

    ctx.fillStyle = '#f59e0b';
    ctx.fillRect(103, 164, 5, 8);
    ctx.fillStyle = 'rgba(245, 158, 11, 0.32)';
    ctx.beginPath();
    ctx.arc(105, 168, 14, 0, Math.PI * 2);
    ctx.fill();

    const mist = ctx.createLinearGradient(0, 210, 0, 330);
    mist.addColorStop(0, 'rgba(130, 158, 192, 0.16)');
    mist.addColorStop(0.5, 'rgba(12, 15, 22, 0.65)');
    mist.addColorStop(1, '#06070a');
    ctx.fillStyle = mist;
    ctx.fillRect(0, 210, 256, 130);
  } else {
    // Antique Victorian botanical & celestial study in gold-leaf sepia
    const bg = ctx.createRadialGradient(128, 165, 15, 128, 170, 200);
    bg.addColorStop(0, '#2a2018');
    bg.addColorStop(0.65, '#19130e');
    bg.addColorStop(1, '#0c0907');
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, 256, 340);

    ctx.save();
    ctx.translate(128, 168);

    ctx.strokeStyle = 'rgba(208, 162, 92, 0.62)';
    ctx.lineWidth = 1.6;
    [34, 62, 86, 94].forEach((r) => {
      ctx.beginPath();
      ctx.arc(0, 0, r, 0, Math.PI * 2);
      ctx.stroke();
    });

    for (let i = 0; i < 24; i++) {
      const a = (i / 24) * Math.PI * 2;
      ctx.strokeStyle = i % 3 === 0 ? 'rgba(222, 180, 112, 0.55)' : 'rgba(208, 162, 92, 0.25)';
      ctx.beginPath();
      ctx.moveTo(Math.cos(a) * 86, Math.sin(a) * 86);
      ctx.lineTo(Math.cos(a) * 94, Math.sin(a) * 94);
      ctx.stroke();
    }

    ctx.strokeStyle = 'rgba(208, 162, 92, 0.28)';
    ctx.beginPath();
    ctx.moveTo(-104, 0);
    ctx.lineTo(104, 0);
    ctx.moveTo(0, -124);
    ctx.lineTo(0, 124);
    ctx.stroke();

    const corona = ctx.createRadialGradient(0, 0, 20, 0, 0, 48);
    corona.addColorStop(0, 'rgba(245, 188, 92, 0.72)');
    corona.addColorStop(0.6, 'rgba(186, 124, 48, 0.22)');
    corona.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.fillStyle = corona;
    ctx.fillRect(-50, -50, 100, 100);

    ctx.fillStyle = '#0d0a09';
    ctx.beginPath();
    ctx.arc(0, 0, 22, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#e8bd72';
    ctx.lineWidth = 2;
    ctx.stroke();

    [
      [0, -108],
      [0, 108],
      [-76, -76],
      [76, 76],
    ].forEach(([px, py], idx) => {
      ctx.fillStyle = idx % 2 === 0 ? '#d8ae68' : '#a8c0dc';
      ctx.beginPath();
      ctx.arc(px, py, 5, 0, Math.PI * 2);
      ctx.fill();
    });
    ctx.restore();
  }

  // Aged oil-varnish craquelure & museum vignette
  ctx.strokeStyle = 'rgba(0, 0, 0, 0.22)';
  ctx.lineWidth = 0.8;
  for (let i = 0; i < 18; i++) {
    const sx = ((i * 41) % 240) + 8;
    const sy = ((i * 59) % 320) + 8;
    ctx.beginPath();
    ctx.moveTo(sx, sy);
    ctx.lineTo(sx + 18 - (i % 9) * 3, sy + 24);
    ctx.stroke();
  }

  const vig = ctx.createRadialGradient(128, 170, 68, 128, 170, 210);
  vig.addColorStop(0, 'rgba(0,0,0,0)');
  vig.addColorStop(1, 'rgba(5,4,3,0.72)');
  ctx.fillStyle = vig;
  ctx.fillRect(0, 0, 256, 340);

  // Antique recessed gilded frame lip
  ctx.strokeStyle = '#7a592b';
  ctx.lineWidth = 10;
  ctx.strokeRect(5, 5, 246, 330);
  ctx.strokeStyle = '#33220f';
  ctx.lineWidth = 3;
  ctx.strokeRect(12, 12, 232, 316);

  return finalizeColorTexture(canvas, 1, 1, maxAnisotropy);
}

export function createContactShadowTexture(): THREE.CanvasTexture {
  const [canvas, ctx] = makeCanvas(128, 128);
  const grad = ctx.createRadialGradient(64, 64, 6, 64, 64, 60);
  grad.addColorStop(0, 'rgba(0, 0, 0, 0.72)');
  grad.addColorStop(0.55, 'rgba(0, 0, 0, 0.3)');
  grad.addColorStop(1, 'rgba(0, 0, 0, 0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 128, 128);
  const tex = new THREE.CanvasTexture(canvas);
  tex.needsUpdate = true;
  return tex;
}

/** Soft circular radial sprite for atmospheric dust motes and warm candle halos */
export function createSoftGlowTexture(): THREE.CanvasTexture {
  const [canvas, ctx] = makeCanvas(128, 128);
  const grad = ctx.createRadialGradient(64, 64, 2, 64, 64, 62);
  grad.addColorStop(0, 'rgba(255, 255, 255, 1)');
  grad.addColorStop(0.28, 'rgba(255, 240, 210, 0.55)');
  grad.addColorStop(0.65, 'rgba(255, 220, 170, 0.14)');
  grad.addColorStop(1, 'rgba(255, 200, 150, 0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 128, 128);
  const tex = new THREE.CanvasTexture(canvas);
  tex.needsUpdate = true;
  return tex;
}

/** Soft dark ambient-occlusion strip rooting walls into the floor */
export function createFloorAoTexture(): THREE.CanvasTexture {
  const [canvas, ctx] = makeCanvas(64, 128);
  const g = ctx.createLinearGradient(0, 0, 0, 128);
  g.addColorStop(0, 'rgba(0, 0, 0, 0.72)');
  g.addColorStop(0.35, 'rgba(0, 0, 0, 0.28)');
  g.addColorStop(1, 'rgba(0, 0, 0, 0)');
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, 64, 128);
  const tex = new THREE.CanvasTexture(canvas);
  tex.needsUpdate = true;
  return tex;
}

/** Delicate dusty cobweb strands for 2022 upper room corners */
export function createCobwebTexture(): THREE.CanvasTexture {
  const [canvas, ctx] = makeCanvas(256, 256);
  ctx.clearRect(0, 0, 256, 256);
  ctx.strokeStyle = 'rgba(200, 212, 228, 0.24)';
  ctx.lineWidth = 1.2;

  for (let i = 0; i <= 7; i++) {
    const a = (i / 7) * (Math.PI / 2);
    ctx.beginPath();
    ctx.moveTo(0, 0);
    ctx.lineTo(Math.cos(a) * 245, Math.sin(a) * 245);
    ctx.stroke();
  }
  for (let r = 36; r <= 215; r += 34) {
    ctx.beginPath();
    for (let i = 0; i <= 7; i++) {
      const a = (i / 7) * (Math.PI / 2);
      const x = Math.cos(a) * r;
      const y = Math.sin(a) * r;
      if (i === 0) ctx.moveTo(x, y);
      else {
        const prevA = ((i - 0.5) / 7) * (Math.PI / 2);
        ctx.quadraticCurveTo(Math.cos(prevA) * (r * 0.88), Math.sin(prevA) * (r * 0.88), x, y);
      }
    }
    ctx.stroke();
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.needsUpdate = true;
  return tex;
}

/** Faded Victorian burgundy/bordeaux woven carpet with soft muted warm border so black Nyx reads crisply */
export function createFadedBurgundyRugTexture(maxAnisotropy: number): THREE.CanvasTexture {
  const [canvas, ctx] = makeCanvas(512, 448);

  // Warm faded burgundy/bordeaux field (medium value so velvety black Nyx never disappears)
  ctx.fillStyle = '#854047';
  ctx.fillRect(0, 0, 512, 448);

  // Gentle woven wool warp & weft texture + subtle sun-faded patina
  for (let y = 0; y < 448; y += 3) {
    ctx.fillStyle = y % 6 === 0 ? 'rgba(250, 228, 208, 0.055)' : 'rgba(38, 12, 16, 0.075)';
    ctx.fillRect(0, y, 512, 1.5);
  }
  for (let x = 0; x < 512; x += 6) {
    ctx.fillStyle = 'rgba(255, 232, 210, 0.03)';
    ctx.fillRect(x, 0, 1.5, 448);
  }

  // Soft sun-worn warm center lift
  const worn = ctx.createRadialGradient(256, 224, 30, 256, 224, 250);
  worn.addColorStop(0, 'rgba(228, 168, 152, 0.24)');
  worn.addColorStop(0.65, 'rgba(188, 118, 114, 0.09)');
  worn.addColorStop(1, 'rgba(58, 24, 28, 0.18)');
  ctx.fillStyle = worn;
  ctx.fillRect(0, 0, 512, 448);

  // Muted dusty-cream & antique-rose outer border frame
  ctx.strokeStyle = '#c9aa8d';
  ctx.lineWidth = 8;
  ctx.strokeRect(18, 18, 476, 412);

  ctx.strokeStyle = '#683238';
  ctx.lineWidth = 18;
  ctx.strokeRect(38, 38, 436, 372);

  ctx.strokeStyle = '#d8be9f';
  ctx.lineWidth = 3;
  ctx.strokeRect(29, 29, 454, 390);
  ctx.strokeRect(50, 50, 412, 348);

  // Delicate muted diamond chain inside the border
  ctx.fillStyle = 'rgba(226, 198, 168, 0.72)';
  for (let x = 72; x <= 440; x += 34) {
    [38, 410].forEach((cy) => {
      ctx.beginPath();
      ctx.moveTo(x, cy - 5);
      ctx.lineTo(x + 6, cy);
      ctx.lineTo(x, cy + 5);
      ctx.lineTo(x - 6, cy);
      ctx.closePath();
      ctx.fill();
    });
  }
  for (let y = 72; y <= 376; y += 34) {
    [38, 474].forEach((cx) => {
      ctx.beginPath();
      ctx.moveTo(cx, y - 6);
      ctx.lineTo(cx + 5, y);
      ctx.lineTo(cx, y + 6);
      ctx.lineTo(cx - 5, y);
      ctx.closePath();
      ctx.fill();
    });
  }

  // Subtle faded central oval medallion
  ctx.save();
  ctx.translate(256, 224);
  ctx.strokeStyle = 'rgba(224, 196, 168, 0.48)';
  ctx.lineWidth = 3;
  ctx.beginPath();
  ctx.ellipse(0, 0, 96, 74, 0, 0, Math.PI * 2);
  ctx.stroke();

  ctx.fillStyle = 'rgba(166, 94, 96, 0.36)';
  ctx.beginPath();
  ctx.ellipse(0, 0, 62, 48, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();

  return finalizeColorTexture(canvas, 1, 1, maxAnisotropy);
}

/** Soft arched window moonlight pool projected onto the 2022 floor */
export function createMoonlightPoolTexture(): THREE.CanvasTexture {
  const [canvas, ctx] = makeCanvas(256, 256);
  ctx.clearRect(0, 0, 256, 256);

  const grad = ctx.createLinearGradient(0, 0, 0, 256);
  grad.addColorStop(0, 'rgba(176, 214, 255, 0.88)');
  grad.addColorStop(0.55, 'rgba(146, 192, 248, 0.44)');
  grad.addColorStop(1, 'rgba(110, 160, 232, 0)');
  ctx.fillStyle = grad;
  ctx.fillRect(22, 16, 212, 224);

  // Soft window mullion cross shadows
  ctx.globalCompositeOperation = 'destination-out';
  ctx.fillStyle = 'rgba(0, 0, 0, 0.72)';
  ctx.fillRect(122, 0, 12, 256);
  ctx.fillRect(0, 92, 256, 10);
  ctx.fillRect(0, 168, 256, 10);

  // Soft outer edge feathering
  const edge = ctx.createRadialGradient(128, 110, 56, 128, 128, 132);
  edge.addColorStop(0, 'rgba(0, 0, 0, 0)');
  edge.addColorStop(1, 'rgba(0, 0, 0, 1)');
  ctx.fillStyle = edge;
  ctx.fillRect(0, 0, 256, 256);
  ctx.globalCompositeOperation = 'source-over';

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.needsUpdate = true;
  return tex;
}

