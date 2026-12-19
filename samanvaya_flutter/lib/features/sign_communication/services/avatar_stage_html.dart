/// Embedded HTML fallback matching `assets/avatar/avatar_stage.html` so the
/// WebView/Web Three.js host can still mount cleanly before `assets/avatar/`
/// is declared in `samanvaya_flutter/pubspec.yaml`.
abstract final class AvatarStageHtmlFallback {
  static const String html = r'''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>SAMANVAYA ISL 3D Avatar Stage</title>
  <style>
    html, body { margin: 0; padding: 0; width: 100%; height: 100%; overflow: hidden; background: #eceff4; font-family: system-ui, -apple-system, sans-serif; }
    #stage { width: 100%; height: 100%; display: block; }
  </style>
</head>
<body>
  <div id="stage" role="img" aria-label="Virtual 3D Human Sign Avatar"></div>
  <!--SAMANVAYA_VENDOR_SCRIPTS-->
  <script>
    (function () {
      const HUMANOID_ALIASES = {
        mixamorigNeck: ['neck', 'Neck', 'J_Bip_C_Neck'],
        mixamorigLeftArm: ['leftUpperArm', 'LeftUpperArm', 'upper_arm.L'],
        mixamorigLeftForeArm: ['leftLowerArm', 'LeftLowerArm', 'forearm.L'],
        mixamorigLeftHand: ['leftHand', 'LeftHand', 'hand.L'],
        mixamorigRightArm: ['rightUpperArm', 'RightUpperArm', 'upper_arm.R'],
        mixamorigRightForeArm: ['rightLowerArm', 'RightLowerArm', 'forearm.R'],
        mixamorigRightHand: ['rightHand', 'RightHand', 'hand.R'],
      };
      const state = {
        scene: null, camera: null, renderer: null, ambientLight: null, keyLight: null,
        avatar: null, boneCache: new Map(), mutatedBones: new Set(), defaultPose: null,
        activeClipId: null, activeStages: [], paused: false, reduceMotion: false, highContrast: false,
        speed: 6.0, lastFrameTs: null, rafId: null, resizeObserver: null, disposed: false,
      };
      function postEvent(type, payload) {
        const message = JSON.stringify({ type, payload: payload || {} });
        if (window.SamanvayaAvatarChannel && window.SamanvayaAvatarChannel.postMessage) {
          window.SamanvayaAvatarChannel.postMessage(message);
        } else if (window.parent && window.parent !== window) {
          window.parent.postMessage(message, '*');
        }
      }
      function normalizeBoneName(name) { return String(name || '').trim().replace(/:/g, ''); }
      function findBone(boneName) {
        if (!state.avatar || !boneName) return null;
        if (state.boneCache.has(boneName)) return state.boneCache.get(boneName);
        const normalized = normalizeBoneName(boneName);
        const aliases = HUMANOID_ALIASES[normalized] || [];
        let found = null;
        state.avatar.traverse((node) => {
          if (found) return;
          const nodeName = String(node.name || '');
          if (nodeName === boneName || normalizeBoneName(nodeName) === normalized || aliases.includes(nodeName)) found = node;
        });
        if (found) state.boneCache.set(boneName, found);
        return found;
      }
      function resetAllMutatedBones() {
        for (const bone of state.mutatedBones) { if (bone && bone.rotation) bone.rotation.set(0, 0, 0); }
        state.mutatedBones.clear();
      }
      function applyPoseImmediate(clip) {
        resetAllMutatedBones();
        if (!clip || !Array.isArray(clip.stages)) { renderOnce(); return; }
        for (const stage of clip.stages) {
          for (const op of stage) {
            const bone = findBone(op.bone);
            if (bone && bone[op.property]) { bone[op.property][op.axis] = op.targetRadians; state.mutatedBones.add(bone); }
          }
        }
        if (state.avatar) state.avatar.updateMatrixWorld(true);
        renderOnce();
      }
      function renderOnce() { if (state.renderer && state.scene && state.camera) state.renderer.render(state.scene, state.camera); }
      function stopLoop() { if (state.rafId !== null) { cancelAnimationFrame(state.rafId); state.rafId = null; } state.activeStages = []; state.activeClipId = null; state.lastFrameTs = null; }
      function stepFrame(clipId, nowTs) {
        if (state.disposed || state.paused) { state.rafId = null; state.lastFrameTs = null; return; }
        if (state.activeStages.length === 0) { state.rafId = null; state.activeClipId = null; state.lastFrameTs = null; postEvent('clipCompleted', { clipId }); return; }
        const ts = typeof nowTs === 'number' ? nowTs : performance.now();
        const rawDt = state.lastFrameTs === null ? (1 / 60) : (ts - state.lastFrameTs) / 1000;
        state.lastFrameTs = ts;
        const dtSec = Math.min(Math.max(rawDt, 1 / 120), 0.1);
        const currentStage = state.activeStages[0];
        const stepSpeed = (state.reduceMotion ? state.speed * 0.6 : state.speed) * dtSec;
        let remaining = 0;
        for (let i = 0; i < currentStage.length; i++) {
          const op = currentStage[i];
          if (op.done) continue;
          const bone = findBone(op.bone);
          if (!bone || !bone[op.property]) { op.done = true; continue; }
          state.mutatedBones.add(bone);
          const currentVal = bone[op.property][op.axis];
          if (op.direction === '+' && currentVal < op.targetRadians) {
            bone[op.property][op.axis] = Math.min(currentVal + stepSpeed, op.targetRadians);
            remaining++;
          } else if (op.direction === '-' && currentVal > op.targetRadians) {
            bone[op.property][op.axis] = Math.max(currentVal - stepSpeed, op.targetRadians);
            remaining++;
          } else { op.done = true; }
        }
        if (remaining === 0) state.activeStages.shift();
        if (state.avatar) state.avatar.updateMatrixWorld(true);
        renderOnce();
        state.rafId = requestAnimationFrame((nextTs) => stepFrame(clipId, nextTs));
      }
      function decodeBase64ToArrayBuffer(base64) {
        const binary = atob(base64);
        const bytes = new Uint8Array(binary.length);
        for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
        return bytes.buffer;
      }
      function applyThemeColors() {
        if (!state.scene) return;
        state.scene.background = new window.THREE.Color(state.highContrast ? 0x0b0b0e : 0xeceff4);
        if (state.ambientLight) state.ambientLight.intensity = state.highContrast ? 1.15 : 0.85;
        if (state.keyLight) state.keyLight.intensity = state.highContrast ? 1.85 : 1.5;
      }
      function updateViewportSize() {
        const container = document.getElementById('stage');
        if (!container || !state.renderer || !state.camera) return;
        const w = Math.max(container.clientWidth, 1);
        const h = Math.max(container.clientHeight, 1);
        state.camera.aspect = w / h;
        state.camera.updateProjectionMatrix();
        state.renderer.setSize(w, h);
        renderOnce();
      }
      function finishAvatarSetup(gltf) {
        state.avatar = gltf.scene;
        state.avatar.traverse((child) => { if (child.isSkinnedMesh) child.frustumCulled = false; });
        state.scene.add(state.avatar);
        state.boneCache.clear();
        state.mutatedBones.clear();
        if (state.defaultPose) applyPoseImmediate(state.defaultPose);
        postEvent('initialized', { mappedBones: state.mutatedBones.size, missingBones: 0 });
      }
      async function handleCommand(rawCmd) {
        if (state.disposed) return;
        let cmd = rawCmd;
        if (typeof rawCmd === 'string') { try { cmd = JSON.parse(rawCmd); } catch (_) { return; } }
        if (!cmd || !cmd.type) return;
        const payload = cmd.payload || {};
        switch (cmd.type) {
          case 'init':
            if (typeof window.THREE === 'undefined' || !window.THREE.GLTFLoader) {
              postEvent('error', { code: 'renderer_unavailable', message: 'Three.js / GLTFLoader bundle is unavailable.' });
              return;
            }
            try {
              const container = document.getElementById('stage');
              container.innerHTML = '';
              state.scene = new window.THREE.Scene();
              state.highContrast = Boolean(payload.highContrast);
              state.reduceMotion = Boolean(payload.reduceMotion);
              state.defaultPose = payload.defaultPose || null;
              const w = Math.max(container.clientWidth, 1);
              const h = Math.max(container.clientHeight, 1);
              state.camera = new window.THREE.PerspectiveCamera(32, w / h, 0.1, 1000);
              state.camera.position.set(0, 1.32, 1.75);
              state.camera.lookAt(0, 1.22, 0);
              state.renderer = new window.THREE.WebGLRenderer({ antialias: true });
              state.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
              state.renderer.setSize(w, h);
              container.appendChild(state.renderer.domElement);
              state.keyLight = new window.THREE.DirectionalLight(0xffffff, 1.5);
              state.keyLight.position.set(0.6, 3.5, 4.0);
              state.scene.add(state.keyLight);
              state.ambientLight = new window.THREE.AmbientLight(0xffffff, 0.85);
              state.scene.add(state.ambientLight);
              applyThemeColors();
              if (typeof ResizeObserver !== 'undefined') {
                state.resizeObserver = new ResizeObserver(updateViewportSize);
                state.resizeObserver.observe(container);
              }
              window.addEventListener('resize', updateViewportSize);
              const loader = new window.THREE.GLTFLoader();
              if (payload.avatarBase64) {
                loader.parse(decodeBase64ToArrayBuffer(payload.avatarBase64), '', finishAvatarSetup, (err) => {
                  postEvent('error', { code: 'avatar_load_failed', message: String(err && err.message ? err.message : err) });
                });
              } else if (payload.avatarUrl) {
                loader.load(payload.avatarUrl, finishAvatarSetup, undefined, (err) => {
                  postEvent('error', { code: 'avatar_load_failed', message: String(err && err.message ? err.message : err) });
                });
              } else {
                postEvent('error', { code: 'avatar_load_failed', message: 'No avatar GLB data or URL provided.' });
              }
            } catch (e) {
              postEvent('error', { code: 'webgl_init_failed', message: String(e && e.message ? e.message : e) });
            }
            break;
          case 'playClip':
            stopLoop();
            state.paused = false;
            state.lastFrameTs = null;
            state.reduceMotion = Boolean(payload.reduceMotion);
            state.activeClipId = (payload.clip && (payload.clip.id || payload.clip.gloss)) || '';
            state.activeStages = ((payload.clip && payload.clip.stages) || []).map((stage) =>
              stage.map((op) => ({ ...op, done: false }))
            );
            state.rafId = requestAnimationFrame((ts) => stepFrame(state.activeClipId, ts));
            break;
          case 'resetToNeutral':
            stopLoop();
            applyPoseImmediate(payload.defaultPose || state.defaultPose);
            postEvent('resetCompleted', {});
            break;
          case 'pause':
            state.paused = true;
            state.lastFrameTs = null;
            if (state.rafId !== null) { cancelAnimationFrame(state.rafId); state.rafId = null; }
            break;
          case 'resume':
            if (state.paused) {
              state.paused = false;
              state.lastFrameTs = null;
              if (state.rafId === null && state.activeStages.length > 0 && state.activeClipId !== null) {
                state.rafId = requestAnimationFrame((ts) => stepFrame(state.activeClipId, ts));
              }
            }
            break;
          case 'stop':
            stopLoop();
            state.paused = false;
            if (state.defaultPose) applyPoseImmediate(state.defaultPose);
            break;
          case 'setHighContrast':
            state.highContrast = Boolean(payload.enabled);
            applyThemeColors();
            renderOnce();
            break;
          case 'setReduceMotion': state.reduceMotion = Boolean(payload.enabled); break;
          case 'dispose':
            state.disposed = true;
            stopLoop();
            if (state.resizeObserver) { state.resizeObserver.disconnect(); state.resizeObserver = null; }
            window.removeEventListener('resize', updateViewportSize);
            if (state.scene) {
              state.scene.traverse((obj) => {
                if (obj.geometry && typeof obj.geometry.dispose === 'function') obj.geometry.dispose();
                if (obj.material) {
                  const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
                  for (const m of mats) { if (m && typeof m.dispose === 'function') m.dispose(); }
                }
              });
            }
            if (state.renderer) state.renderer.dispose();
            state.boneCache.clear();
            state.mutatedBones.clear();
            state.avatar = null;
            state.scene = null;
            state.renderer = null;
            break;
        }
      }
      window.SamanvayaAvatarStage = { handleCommand };
      window.addEventListener('message', (event) => {
        try {
          const data = typeof event.data === 'string' ? JSON.parse(event.data) : event.data;
          handleCommand(data);
        } catch (_) {}
      });
    })();
  </script>
</body>
</html>''';
}
