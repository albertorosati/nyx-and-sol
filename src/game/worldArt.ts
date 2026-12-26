import * as THREE from 'three';

/**
 * Draped deep-burgundy velvet curtains framing the arched Victorian windows.
 */
export function buildVelvetCurtains(): THREE.Group {
  const g = new THREE.Group();
  const velvetMat = new THREE.MeshPhysicalMaterial({
    color: 0x3b121b,
    roughness: 0.92,
    sheen: 0.72,
    sheenRoughness: 0.62,
    sheenColor: new THREE.Color(0x7c293a),
  });
  const rodMat = new THREE.MeshStandardMaterial({
    color: 0x9c7438,
    metalness: 0.82,
    roughness: 0.34,
  });

  const rod = new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.028, 2.75, 10), rodMat);
  rod.rotation.z = Math.PI / 2;
  rod.position.set(0, 3.88, 0.16);
  g.add(rod);

  [-1, 1].forEach((side) => {
    for (let f = 0; f < 3; f++) {
      const fold = new THREE.Mesh(
        new THREE.CylinderGeometry(0.088, 0.125, 3.55, 10),
        velvetMat,
      );
      fold.position.set(side * (0.94 + f * 0.13), 2.08, 0.16 + (f % 2) * 0.03);
      fold.scale.set(0.85, 1, 0.65);
      g.add(fold);
    }
  });

  return g;
}

/**
 * Open arched Victorian window bay with slender iron mullions and subtle rain-kissed glass.
 */
export function buildVictorianWindowBay(
  width: number,
  height: number,
  sillY: number,
): THREE.Group {
  const g = new THREE.Group();
  const frameMat = new THREE.MeshStandardMaterial({
    color: 0x1d1a1c,
    roughness: 0.68,
    metalness: 0.28,
  });

  const barT = 0.13;
  const sill = new THREE.Mesh(new THREE.BoxGeometry(width + 0.32, 0.16, 0.42), frameMat);
  sill.position.set(0, sillY, 0.05);
  const lintel = new THREE.Mesh(new THREE.BoxGeometry(width + 0.32, 0.2, 0.38), frameMat);
  lintel.position.set(0, sillY + height, 0.04);

  [-1, 1].forEach((side) => {
    const jamb = new THREE.Mesh(new THREE.BoxGeometry(barT, height + 0.1, 0.36), frameMat);
    jamb.position.set(side * (width / 2), sillY + height / 2, 0.03);
    g.add(jamb);
  });
  g.add(sill, lintel);

  const glass = new THREE.Mesh(
    new THREE.PlaneGeometry(width - 0.08, height - 0.08),
    new THREE.MeshPhysicalMaterial({
      color: 0xaecae6,
      roughness: 0.08,
      metalness: 0.05,
      transparent: true,
      opacity: 0.14,
      depthWrite: false,
    }),
  );
  glass.position.set(0, sillY + height / 2, -0.02);
  g.add(glass);

  const centerBar = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, height, 8), frameMat);
  centerBar.position.set(0, sillY + height / 2, 0);
  g.add(centerBar);

  [0.35, 0.68].forEach((frac) => {
    const cross = new THREE.Mesh(new THREE.BoxGeometry(width, 0.05, 0.075), frameMat);
    cross.position.set(0, sillY + height * frac, 0);
    g.add(cross);
  });

  const rose = new THREE.Mesh(new THREE.TorusGeometry(width * 0.25, 0.032, 8, 22), frameMat);
  rose.position.set(0, sillY + height * 0.78, 0.02);
  g.add(rose);

  return g;
}

/**
 * Subtle warm/cool atmospheric color grading shader pass for the Victorian diorama.
 * Zero neon chromatic aberration — pure painterly cinema contrast and soft lens vignette.
 */
export const VictorianGradeShader = {
  uniforms: {
    tDiffuse: { value: null },
    uTime: { value: 0 },
    uTimelineBlend: { value: 0 }, // 0 = 1920 warm amber, 1 = 2022 cool midnight blue
    uShiftVeil: { value: 0 }, // 0..1 smooth ~300ms transition veil pulse on Tab
    uShiftColor: { value: new THREE.Color(0xf6be6c) },
  },
  vertexShader: /* glsl */ `
    varying vec2 vUv;
    void main() {
      vUv = uv;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    }
  `,
  fragmentShader: /* glsl */ `
    uniform sampler2D tDiffuse;
    uniform float uTime;
    uniform float uTimelineBlend;
    uniform float uShiftVeil;
    uniform vec3 uShiftColor;
    varying vec2 vUv;

    float rand(vec2 co) {
      return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
    }

    void main() {
      vec2 centered = vUv - 0.5;
      float dist = length(centered);
      vec3 col = texture2D(tDiffuse, vUv).rgb;

      // Gentle filmic S-curve contrast
      col = mix(col, col * col * (3.0 - 2.0 * col), 0.18);

      // Subtle timeline mood grade: 1920 warm amber parlor vs 2022 cool moonlit midnight blue
      vec3 tint1920 = vec3(1.06, 0.99, 0.89);
      vec3 tint2022 = vec3(0.79, 0.91, 1.18);
      col *= mix(tint1920, tint2022, uTimelineBlend);

      // Century-aged desaturated nostalgic stillness in 2022
      float luma = dot(col, vec3(0.299, 0.587, 0.114));
      col = mix(col, vec3(luma), uTimelineBlend * 0.24);

      // Soft warm/cool translucent veil during ~300ms timeline crossfade
      if (uShiftVeil > 0.001) {
        float radial = 0.65 + 0.35 * smoothstep(0.0, 0.85, dist);
        col = mix(col, uShiftColor, clamp(uShiftVeil * 0.34 * radial, 0.0, 0.42));
      }

      // Soft photographic lens vignette
      float vig = 1.0 - smoothstep(0.46, 1.04, dist);
      col *= mix(0.74, 1.0, vig);

      // Very delicate film grain
      float grain = (rand(vUv * 420.0 + fract(uTime * 11.7)) - 0.5) * 0.022;
      col += grain;

      gl_FragColor = vec4(max(col, 0.0), 1.0);
    }
  `,
};
