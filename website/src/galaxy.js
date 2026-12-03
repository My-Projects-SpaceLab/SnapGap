// The SnapGap galaxy: a slowly turning spiral of stars (three.js), with soft mouse parallax.
import { WebGLRenderer, Scene, PerspectiveCamera, Color, BufferGeometry, BufferAttribute, PointsMaterial, Points, AdditiveBlending, Vector3, Clock } from "three";
const THREE = { WebGLRenderer, Scene, PerspectiveCamera, Color, BufferGeometry, BufferAttribute, PointsMaterial, Points, AdditiveBlending, Vector3, Clock };

export function startGalaxy(canvas) {
  const small = window.innerWidth < 800;
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: false, powerPreference: "high-performance" });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.setClearColor(0x07051a, 1);
  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(60, 1, 0.1, 100);
  camera.position.set(0, 3.2, 6.5);
  camera.lookAt(0, 0, 0);

  // spiral galaxy
  const N = small ? 22000 : 60000, ARMS = 4, R = 7;
  const pos = new Float32Array(N * 3), col = new Float32Array(N * 3);
  const inner = new THREE.Color("#fff3ff"), mid = new THREE.Color("#8b5cff"), outer = new THREE.Color("#57e3ff");
  for (let i = 0; i < N; i++) {
    const r = Math.pow(Math.random(), 1.6) * R;
    const arm = ((i % ARMS) / ARMS) * Math.PI * 2;
    const spin = r * 0.9;
    const rnd = (k) => Math.pow(Math.random(), 3) * (Math.random() < 0.5 ? 1 : -1) * k * (0.25 + r * 0.12);
    pos[i * 3] = Math.cos(arm + spin) * r + rnd(1);
    pos[i * 3 + 1] = rnd(0.35);
    pos[i * 3 + 2] = Math.sin(arm + spin) * r + rnd(1);
    const t = r / R;
    const c = t < 0.35 ? inner.clone().lerp(mid, t / 0.35) : mid.clone().lerp(outer, (t - 0.35) / 0.65);
    col[i * 3] = c.r; col[i * 3 + 1] = c.g; col[i * 3 + 2] = c.b;
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute("position", new THREE.BufferAttribute(pos, 3));
  geo.setAttribute("color", new THREE.BufferAttribute(col, 3));
  const mat = new THREE.PointsMaterial({ size: small ? 0.035 : 0.028, vertexColors: true, transparent: true, opacity: 0.95, depthWrite: false, blending: THREE.AdditiveBlending, sizeAttenuation: true });
  const galaxy = new THREE.Points(geo, mat);
  galaxy.rotation.x = 0.25;
  galaxy.position.set(small ? 0 : 2.4, -0.6, -2.2);
  scene.add(galaxy);

  // far background stars
  const S = small ? 1500 : 4000, sp = new Float32Array(S * 3);
  for (let i = 0; i < S; i++) {
    const v = new THREE.Vector3().randomDirection().multiplyScalar(30 + Math.random() * 30);
    sp[i * 3] = v.x; sp[i * 3 + 1] = v.y; sp[i * 3 + 2] = v.z;
  }
  const sg = new THREE.BufferGeometry(); sg.setAttribute("position", new THREE.BufferAttribute(sp, 3));
  const stars = new THREE.Points(sg, new THREE.PointsMaterial({ size: 0.12, color: 0xc9d4ff, transparent: true, opacity: 0.7, depthWrite: false }));
  scene.add(stars);

  let mx = 0, my = 0, sy = 0;
  addEventListener("pointermove", (e) => { mx = e.clientX / innerWidth - 0.5; my = e.clientY / innerHeight - 0.5; });
  addEventListener("scroll", () => { sy = scrollY / innerHeight; }, { passive: true });
  function resize() {
    const w = innerWidth, h = innerHeight;
    renderer.setSize(w, h, false); camera.aspect = w / h; camera.updateProjectionMatrix();
  }
  addEventListener("resize", resize); resize();

  const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const clock = new THREE.Clock();
  let running = true;
  document.addEventListener("visibilitychange", () => { running = !document.hidden; if (running) loop(); });
  function loop() {
    if (!running) return;
    const t = clock.getElapsedTime();
    galaxy.rotation.y = t * 0.04;
    stars.rotation.y = t * 0.005;
    camera.position.x += (mx * 0.8 - camera.position.x) * 0.03;
    camera.position.y += (3.2 - my * 0.6 - sy * 1.2 - camera.position.y) * 0.03;
    camera.lookAt(0, -sy * 0.8, 0);
    renderer.render(scene, camera);
    if (!still) requestAnimationFrame(loop);
  }
  loop();
}
