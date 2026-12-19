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
    html, body {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      overflow: hidden;
      pointer-events: none;
      background: #F7F4EA;
      font-family: system-ui, -apple-system, sans-serif;
    }
    #stage {
      width: 100%;
      height: 100%;
      display: block;
    }
  </style>
</head>
<body>
  <div id="stage" role="img" aria-label="Virtual 3D Human Sign Avatar"></div>
  <!--SAMANVAYA_VENDOR_SCRIPTS-->
  <script>
    (function () {
      const HUMANOID_ALIASES = {
        mixamorigNeck: ['neck_01', 'neck', 'Neck', 'J_Bip_C_Neck'],
        mixamorigLeftArm: ['upperarm_l', 'leftUpperArm', 'LeftUpperArm', 'upper_arm.L'],
        mixamorigLeftForeArm: ['lowerarm_l', 'leftLowerArm', 'LeftLowerArm', 'forearm.L'],
        mixamorigLeftHand: ['hand_l', 'leftHand', 'LeftHand', 'hand.L'],
        mixamorigLeftHandThumb1: ['thumb_01_l'],
        mixamorigLeftHandThumb2: ['thumb_02_l'],
        mixamorigLeftHandThumb3: ['thumb_03_l'],
        mixamorigLeftHandIndex1: ['index_01_l'],
        mixamorigLeftHandIndex2: ['index_02_l'],
        mixamorigLeftHandIndex3: ['index_03_l'],
        mixamorigLeftHandMiddle1: ['middle_01_l'],
        mixamorigLeftHandMiddle2: ['middle_02_l'],
        mixamorigLeftHandMiddle3: ['middle_03_l'],
        mixamorigLeftHandRing1: ['ring_01_l'],
        mixamorigLeftHandRing2: ['ring_02_l'],
        mixamorigLeftHandRing3: ['ring_03_l'],
        mixamorigLeftHandPinky1: ['pinky_01_l'],
        mixamorigLeftHandPinky2: ['pinky_02_l'],
        mixamorigLeftHandPinky3: ['pinky_03_l'],
        mixamorigRightArm: ['upperarm_r', 'rightUpperArm', 'RightUpperArm', 'upper_arm.R'],
        mixamorigRightForeArm: ['lowerarm_r', 'rightLowerArm', 'RightLowerArm', 'forearm.R'],
        mixamorigRightHand: ['hand_r', 'rightHand', 'RightHand', 'hand.R'],
        mixamorigRightHandThumb1: ['thumb_01_r'],
        mixamorigRightHandThumb2: ['thumb_02_r'],
        mixamorigRightHandThumb3: ['thumb_03_r'],
        mixamorigRightHandIndex1: ['index_01_r'],
        mixamorigRightHandIndex2: ['index_02_r'],
        mixamorigRightHandIndex3: ['index_03_r'],
        mixamorigRightHandMiddle1: ['middle_01_r'],
        mixamorigRightHandMiddle2: ['middle_02_r'],
        mixamorigRightHandMiddle3: ['middle_03_r'],
        mixamorigRightHandRing1: ['ring_01_r'],
        mixamorigRightHandRing2: ['ring_02_r'],
        mixamorigRightHandRing3: ['ring_03_r'],
        mixamorigRightHandPinky1: ['pinky_01_r'],
        mixamorigRightHandPinky2: ['pinky_02_r'],
        mixamorigRightHandPinky3: ['pinky_03_r'],
      };

      const LIGHT_BG = 0xF7F4EA;
      const HIGH_CONTRAST_BG = 0x0B0B0E;

      const state = {
        scene: null,
        camera: null,
        renderer: null,
        hemiLight: null,
        keyLight: null,
        rimLight: null,
        floorShadow: null,
        avatar: null,
        avatarBounds: null,
        boneCache: new Map(),
        nodeLookup: null,
        mutatedBones: new Set(),
        defaultPose: null,
        activeClipId: null,
        activeStages: [],
        activeStageDurationsMs: [],
        activeStageState: null,
        stageDurationSec: 0.72,
        clipDiagnostics: null,
        uploadChunks: [],
        uploadTotalBytes: 0,
        paused: false,
        reduceMotion: false,
        highContrast: false,
        cameraMode: 'upperBody',
        playbackSpeed: 1.0,
        speed: 6.0,
        lastFrameTs: null,
        rafId: null,
        resizeObserver: null,
        disposed: false,
      };

      function postEvent(type, payload) {
        const message = JSON.stringify({ type, payload: payload || {} });
        if (window.SamanvayaAvatarChannel && window.SamanvayaAvatarChannel.postMessage) {
          window.SamanvayaAvatarChannel.postMessage(message);
        } else if (window.parent && window.parent !== window) {
          window.parent.postMessage(message, '*');
        }
        window.__samanvayaLastEvent = { type, payload: payload || {} };
      }

      function normalizeBoneName(name) {
        return String(name || '').trim().replace(/:/g, '');
      }

      function buildNodeLookup() {
        const lookup = new Map();
        if (state.avatar) {
          state.avatar.traverse((node) => {
            const nodeName = String(node.name || '').trim();
            if (!nodeName) return;
            if (!lookup.has(nodeName)) lookup.set(nodeName, node);
            const norm = normalizeBoneName(nodeName);
            if (!lookup.has(norm)) lookup.set(norm, node);
          });
        }
        state.nodeLookup = lookup;
      }

      function findBone(boneName) {
        if (!state.avatar || !boneName) return null;
        if (state.boneCache.has(boneName)) {
          return state.boneCache.get(boneName);
        }
        if (!state.nodeLookup) {
          buildNodeLookup();
        }
        const raw = String(boneName).trim();
        const normalized = normalizeBoneName(raw);
        let found = state.nodeLookup.get(raw) || state.nodeLookup.get(normalized) || null;
        if (!found) {
          const aliases = HUMANOID_ALIASES[normalized] || [];
          for (let i = 0; i < aliases.length; i++) {
            const candidate = state.nodeLookup.get(aliases[i]);
            if (candidate) {
              found = candidate;
              break;
            }
          }
        }
        if (found) {
          state.boneCache.set(boneName, found);
        }
        return found;
      }

      function resetAllMutatedBones() {
        for (const bone of state.mutatedBones) {
          if (bone && bone.rotation) {
            bone.rotation.set(0, 0, 0);
          }
        }
        state.mutatedBones.clear();
      }

      function applyPoseImmediate(clip) {
        resetAllMutatedBones();
        if (!clip || !Array.isArray(clip.stages)) {
          renderOnce();
          return;
        }
        for (const stage of clip.stages) {
          for (const op of stage) {
            const bone = findBone(op.bone);
            if (bone && bone[op.property]) {
              bone[op.property][op.axis] = op.targetRadians;
              state.mutatedBones.add(bone);
            }
          }
        }
        if (state.avatar) {
          state.avatar.updateMatrixWorld(true);
        }
        renderOnce();
      }

      function renderOnce() {
        if (state.renderer && state.scene && state.camera) {
          state.renderer.render(state.scene, state.camera);
        }
      }

      function stopLoop() {
        if (state.rafId !== null) {
          cancelAnimationFrame(state.rafId);
          state.rafId = null;
        }
        state.activeStages = [];
        state.activeStageDurationsMs = [];
        state.activeStageState = null;
        state.activeClipId = null;
        state.lastFrameTs = null;
      }

      function snapshotBoneTransform(bone) {
        if (!bone || !bone.rotation) return null;
        return {
          x: Number(bone.rotation.x.toFixed(4)),
          y: Number(bone.rotation.y.toFixed(4)),
          z: Number(bone.rotation.z.toFixed(4)),
        };
      }

      function prepareStageTransition(ops, customDurationMs) {
        const grouped = new Map();
        for (let i = 0; i < ops.length; i++) {
          const op = ops[i];
          if (!op || !op.bone) continue;
          const hasQuat = Array.isArray(op.targetQuat) && op.targetQuat.length === 4;
          if (!hasQuat && !op.axis) continue;
          const prop = op.property || 'rotation';
          const bone = findBone(op.bone);
          if (!bone || !bone[prop]) continue;
          if (!grouped.has(op.bone)) {
            grouped.set(op.bone, {
              boneName: op.bone,
              bone,
              property: prop,
              targets: {},
              targetQuat: null,
            });
          }
          if (hasQuat) {
            grouped.get(op.bone).targetQuat = op.targetQuat;
          } else {
            grouped.get(op.bone).targets[op.axis] = Number(op.targetRadians);
          }
        }

        const tracks = [];
        for (const entry of grouped.values()) {
          const startQuat = entry.bone.quaternion.clone();
          let endQuat;
          if (entry.targetQuat) {
            endQuat = new window.THREE.Quaternion(
              Number(entry.targetQuat[0]),
              Number(entry.targetQuat[1]),
              Number(entry.targetQuat[2]),
              Number(entry.targetQuat[3])
            ).normalize();
          } else {
            const startEuler = new window.THREE.Euler().setFromQuaternion(startQuat, 'XYZ');
            const endEuler = new window.THREE.Euler(
              entry.targets.x !== undefined ? entry.targets.x : startEuler.x,
              entry.targets.y !== undefined ? entry.targets.y : startEuler.y,
              entry.targets.z !== undefined ? entry.targets.z : startEuler.z,
              'XYZ'
            );
            endQuat = new window.THREE.Quaternion().setFromEuler(endEuler);
          }
          const angleDelta = startQuat.angleTo(endQuat);
          tracks.push({
            boneName: entry.boneName,
            bone: entry.bone,
            startQuat,
            endQuat,
            angleDelta,
          });
        }
        const durationSec = (typeof customDurationMs === 'number' && customDurationMs > 0)
          ? Math.max(0.12, Math.min(4.0, customDurationMs / 1000))
          : state.stageDurationSec;
        return { tracks, elapsedSec: 0, durationSec };
      }

      function finalizeDiagnostics(diag) {
        if (!diag) return null;
        const finalTransforms = {};
        const animatedBoneNames = Object.keys(diag.animatedSet);
        for (const name of Object.keys(diag.initialTransforms)) {
          finalTransforms[name] = snapshotBoneTransform(findBone(name));
        }
        const summary = {
          clipId: diag.clipId,
          keyframeCount: diag.keyframeCount,
          mappedBones: diag.mappedBones,
          animatedBones: animatedBoneNames.length,
          animatedBoneNames,
          maxAngleDeltaRad: Number(diag.maxAngleDeltaRad.toFixed(4)),
          moved: animatedBoneNames.length > 0 && diag.maxAngleDeltaRad > 1e-4,
          initialTransforms: diag.initialTransforms,
          finalTransforms,
          stageIndex: diag.stageIndex,
          totalStages: diag.totalStages,
        };
        window.__samanvayaClipDiagnostics = summary;
        return summary;
      }

      function stepFrame(clipId, nowTs) {
        if (state.disposed || state.paused) {
          state.rafId = null;
          state.lastFrameTs = null;
          return;
        }
        if (!state.activeStageState && state.activeStages.length === 0) {
          state.rafId = null;
          state.activeClipId = null;
          state.lastFrameTs = null;
          const summary = finalizeDiagnostics(state.clipDiagnostics);
          state.clipDiagnostics = null;
          if (!summary || summary.keyframeCount === 0 || summary.mappedBones === 0 || !summary.moved) {
            postEvent('error', {
              code: 'clip_no_motion',
              message:
                'Animation clip "' + clipId + '" produced zero bone movement ' +
                '(keyframes=' + (summary ? summary.keyframeCount : 0) +
                ', mapped=' + (summary ? summary.mappedBones : 0) +
                ', animated=' + (summary ? summary.animatedBones : 0) + ').',
            });
          } else {
            postEvent('clipCompleted', summary);
          }
          return;
        }

        if (!state.activeStageState) {
          const nextStage = state.activeStages.shift();
          const nextDurMs = state.activeStageDurationsMs.length
            ? state.activeStageDurationsMs.shift()
            : null;
          state.activeStageState = prepareStageTransition(nextStage, nextDurMs);
        }

        const ts = typeof nowTs === 'number' ? nowTs : performance.now();
        const rawDt = state.lastFrameTs === null ? (1 / 60) : (ts - state.lastFrameTs) / 1000;
        state.lastFrameTs = ts;
        const dtSec = Math.min(Math.max(rawDt, 1 / 120), 0.1);
        const speedMultiplier = Math.min(Math.max(Number(state.playbackSpeed) || 1.0, 0.25), 2.0);
        const baseStageSec = (state.activeStageState && state.activeStageState.durationSec)
          ? state.activeStageState.durationSec
          : state.stageDurationSec;
        const effectiveDuration = Math.max(
          0.12,
          (baseStageSec / speedMultiplier) * (state.reduceMotion ? 1.35 : 1.0)
        );
        const stageState = state.activeStageState;
        stageState.elapsedSec += dtSec;
        const linearT = Math.min(1.0, stageState.elapsedSec / effectiveDuration);
        // Smoothstep easing prevents abrupt acceleration/deceleration between stages.
        const easedT = linearT * linearT * (3.0 - 2.0 * linearT);

        for (let i = 0; i < stageState.tracks.length; i++) {
          const track = stageState.tracks[i];
          state.mutatedBones.add(track.bone);
          track.bone.quaternion.slerpQuaternions(track.startQuat, track.endQuat, easedT);
          if (state.clipDiagnostics && track.angleDelta > 1e-4) {
            state.clipDiagnostics.animatedSet[track.boneName] = true;
            if (track.angleDelta > state.clipDiagnostics.maxAngleDeltaRad) {
              state.clipDiagnostics.maxAngleDeltaRad = track.angleDelta;
            }
          }
        }

        if (state.avatar) {
          state.avatar.updateMatrixWorld(true);
        }
        renderOnce();

        if (linearT >= 1.0) {
          state.activeStageState = null;
          if (state.clipDiagnostics) {
            state.clipDiagnostics.stageIndex++;
            window.__samanvayaClipDiagnostics = {
              clipId: state.clipDiagnostics.clipId,
              keyframeCount: state.clipDiagnostics.keyframeCount,
              mappedBones: state.clipDiagnostics.mappedBones,
              animatedBones: Object.keys(state.clipDiagnostics.animatedSet).length,
              maxAngleDeltaRad: Number(state.clipDiagnostics.maxAngleDeltaRad.toFixed(4)),
              moved: state.clipDiagnostics.maxAngleDeltaRad > 1e-4,
              stageIndex: state.clipDiagnostics.stageIndex,
              totalStages: state.clipDiagnostics.totalStages,
            };
          }
        }
        state.rafId = requestAnimationFrame((nextTs) => stepFrame(clipId, nextTs));
      }

      function decodeBase64ToUint8Array(base64) {
        const binary = atob(base64);
        const len = binary.length;
        const bytes = new Uint8Array(len);
        for (let i = 0; i < len; i++) {
          bytes[i] = binary.charCodeAt(i);
        }
        return bytes;
      }

      function assembleUploadedChunks() {
        const chunks = state.uploadChunks;
        state.uploadChunks = [];
        const expected = state.uploadTotalBytes;
        state.uploadTotalBytes = 0;
        if (!chunks.length) {
          throw new Error('No avatar chunks received.');
        }
        if (expected > 0) {
          const out = new Uint8Array(expected);
          let offset = 0;
          for (let i = 0; i < chunks.length; i++) {
            if (!chunks[i]) {
              throw new Error('Missing avatar upload chunk at index ' + i + '.');
            }
            const part = decodeBase64ToUint8Array(chunks[i]);
            chunks[i] = null;
            if (offset + part.byteLength > expected) {
              throw new Error('Avatar upload chunk exceeds declared byte length.');
            }
            out.set(part, offset);
            offset += part.byteLength;
          }
          if (offset !== expected) {
            throw new Error('Incomplete avatar upload: received ' + offset + ' of ' + expected + ' bytes.');
          }
          return out.buffer;
        }
        const decoded = [];
        let total = 0;
        for (let i = 0; i < chunks.length; i++) {
          const part = decodeBase64ToUint8Array(chunks[i]);
          chunks[i] = null;
          decoded.push(part);
          total += part.byteLength;
        }
        const out = new Uint8Array(total);
        let offset = 0;
        for (let i = 0; i < decoded.length; i++) {
          out.set(decoded[i], offset);
          offset += decoded[i].byteLength;
        }
        return out.buffer;
      }

      function applyThemeColors() {
        document.documentElement.style.background = state.highContrast ? '#0B0B0E' : '#F7F4EA';
        document.body.style.background = state.highContrast ? '#0B0B0E' : '#F7F4EA';
        if (!state.scene) return;
        state.scene.background = new window.THREE.Color(
          state.highContrast ? HIGH_CONTRAST_BG : LIGHT_BG
        );
        if (state.hemiLight) {
          state.hemiLight.intensity = state.highContrast ? 1.1 : 0.9;
        }
        if (state.keyLight) {
          state.keyLight.intensity = state.highContrast ? 1.55 : 1.25;
        }
        if (state.rimLight) {
          state.rimLight.intensity = state.highContrast ? 0.75 : 0.42;
        }
        if (state.floorShadow) {
          state.floorShadow.visible = !state.highContrast;
        }
      }

      function computeAvatarBounds() {
        if (!state.avatar || !window.THREE || !window.THREE.Box3) {
          state.avatarBounds = null;
          return;
        }
        state.avatar.updateMatrixWorld(true);
        const box = new window.THREE.Box3().setFromObject(state.avatar);
        if (box.isEmpty()) {
          state.avatarBounds = null;
          return;
        }
        const size = new window.THREE.Vector3();
        const center = new window.THREE.Vector3();
        box.getSize(size);
        box.getCenter(center);
        state.avatarBounds = { size, center, minY: box.min.y };
      }

      function ensureFloorShadow() {
        if (!state.scene || !state.avatarBounds || !window.THREE) return;
        if (state.floorShadow) {
          state.scene.remove(state.floorShadow);
          if (state.floorShadow.geometry) state.floorShadow.geometry.dispose();
          if (state.floorShadow.material) state.floorShadow.material.dispose();
          state.floorShadow = null;
        }
        const discGeo = new window.THREE.CircleGeometry(0.48, 48);
        const discMat = new window.THREE.MeshBasicMaterial({
          color: 0xC7BCA8,
          transparent: true,
          opacity: 0.30,
          depthWrite: false,
        });
        const disc = new window.THREE.Mesh(discGeo, discMat);
        disc.rotation.x = -Math.PI / 2;
        disc.position.set(
          state.avatarBounds.center.x,
          state.avatarBounds.minY + 0.005,
          state.avatarBounds.center.z
        );
        disc.visible = !state.highContrast;
        state.floorShadow = disc;
        state.scene.add(disc);
      }

      function frameCameraForViewport(w, h) {
        const aspect = w / Math.max(h, 1);
        if (state.cameraMode === 'handsCloseup' && findBone('mixamorigRightHand')) {
          const keys = [
            'mixamorigRightHand',
            'mixamorigRightHandIndex2',
            'mixamorigRightHandMiddle2',
            'mixamorigRightHandPinky2',
            'mixamorigRightHandThumb2',
          ];
          const center = new window.THREE.Vector3();
          let count = 0;
          for (let i = 0; i < keys.length; i++) {
            const bone = findBone(keys[i]);
            if (bone) {
              const p = new window.THREE.Vector3();
              bone.getWorldPosition(p);
              center.add(p);
              count++;
            }
          }
          if (count > 0) {
            center.divideScalar(count);
            state.camera.fov = 32;
            state.camera.aspect = aspect;
            state.camera.position.set(center.x - 0.12, center.y + 0.08, center.z + 0.56);
            state.camera.lookAt(center.x, center.y, center.z);
            state.camera.updateProjectionMatrix();
            return;
          }
        }
        if (state.cameraMode === 'upperBody') {
          const z = aspect < 0.7 ? 2.55 : (aspect < 1.0 ? 2.15 : 1.78);
          state.camera.fov = aspect < 0.7 ? 38 : 34;
          state.camera.aspect = aspect;
          state.camera.position.set(0, 1.32, z);
          state.camera.lookAt(0, 1.24, 0);
          state.camera.updateProjectionMatrix();
          return;
        }
        // Default: full-body framing showing head, torso, arms, hands, and legs.
        const fov = aspect < 0.65 ? 42 : 36;
        state.camera.fov = fov;
        state.camera.aspect = aspect;
        if (state.avatarBounds) {
          const size = state.avatarBounds.size;
          const center = state.avatarBounds.center;
          const tanHalf = Math.tan((fov * Math.PI / 180) / 2);
          const signingWidth = Math.max(size.x * 1.22, 1.25);
          const fitHeightDist = (size.y * 0.58) / tanHalf;
          const fitWidthDist = (signingWidth * 0.56) / (tanHalf * Math.max(aspect, 0.42));
          const dist = Math.max(fitHeightDist, fitWidthDist, 2.55);
          state.camera.position.set(center.x, center.y + size.y * 0.02, center.z + dist);
          state.camera.lookAt(center.x, center.y + size.y * 0.01, center.z);
        } else {
          const z = aspect < 0.65 ? 4.35 : (aspect < 1.0 ? 3.8 : 3.35);
          state.camera.position.set(0, 1.02, z);
          state.camera.lookAt(0, 0.94, 0);
        }
        state.camera.updateProjectionMatrix();
      }

      function updateViewportSize() {
        const container = document.getElementById('stage');
        if (!container || !state.renderer || !state.camera) return;
        const w = Math.max(container.clientWidth, 1);
        const h = Math.max(container.clientHeight, 1);
        frameCameraForViewport(w, h);
        state.renderer.setSize(w, h);
        renderOnce();
      }

      function countMappedSigningBones() {
        const allKeys = Object.keys(HUMANOID_ALIASES);
        let mappedBones = 0;
        let missingBones = 0;
        for (let i = 0; i < allKeys.length; i++) {
          if (findBone(allKeys[i])) {
            mappedBones++;
          } else {
            missingBones++;
          }
        }
        return { mappedBones, missingBones, totalSigningBones: allKeys.length };
      }

      function finishAvatarSetup(gltf) {
        state.avatar = gltf.scene;
        state.avatar.traverse((child) => {
          if (child.isSkinnedMesh) {
            child.frustumCulled = false;
          }
        });
        state.scene.add(state.avatar);
        state.boneCache.clear();
        state.nodeLookup = null;
        state.mutatedBones.clear();
        buildNodeLookup();
        if (state.defaultPose) {
          applyPoseImmediate(state.defaultPose);
        }
        computeAvatarBounds();
        ensureFloorShadow();
        applyThemeColors();
        updateViewportSize();
        const stats = countMappedSigningBones();
        postEvent('initialized', stats);
      }

      function loadScriptSequential(src) {
        return new Promise((resolve, reject) => {
          const s = document.createElement('script');
          s.src = src;
          s.async = false;
          s.onload = () => resolve();
          s.onerror = () => reject(new Error('Failed to load ' + src));
          document.head.appendChild(s);
        });
      }

      async function ensureThreeLoaded() {
        if (typeof window.THREE !== 'undefined' && window.THREE.GLTFLoader) {
          return true;
        }
        try {
          if (typeof window.THREE === 'undefined') {
            await loadScriptSequential('./vendor/three.min.js');
          }
          if (!window.THREE || !window.THREE.GLTFLoader) {
            await loadScriptSequential('./vendor/GLTFLoader.js');
          }
        } catch (_) {}
        return typeof window.THREE !== 'undefined' && Boolean(window.THREE.GLTFLoader);
      }

      function disposeSceneResources() {
        if (state.scene) {
          state.scene.traverse((obj) => {
            if (obj.geometry && typeof obj.geometry.dispose === 'function') {
              obj.geometry.dispose();
            }
            if (obj.material) {
              const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
              for (const m of mats) {
                if (!m) continue;
                if (m.map && typeof m.map.dispose === 'function') m.map.dispose();
                if (typeof m.dispose === 'function') m.dispose();
              }
            }
          });
        }
        if (state.renderer) {
          state.renderer.dispose();
        }
      }

      async function handleCommand(rawCmd) {
        if (state.disposed) return;
        let cmd = rawCmd;
        if (typeof rawCmd === 'string') {
          try {
            cmd = JSON.parse(rawCmd);
          } catch (_) {
            return;
          }
        }
        if (!cmd || !cmd.type) return;
        const payload = cmd.payload || {};

        switch (cmd.type) {
          case 'avatarChunkStart': {
            const totalChunks = Number(payload.totalChunks) || 0;
            state.uploadChunks = new Array(totalChunks);
            state.uploadTotalBytes = Number(payload.totalBytes) || 0;
            break;
          }
          case 'avatarChunk': {
            const idx = Number(payload.index);
            if (Number.isInteger(idx) && idx >= 0 && typeof payload.data === 'string') {
              state.uploadChunks[idx] = payload.data;
            }
            break;
          }
          case 'init': {
            const threeOk = await ensureThreeLoaded();
            if (!threeOk) {
              state.uploadChunks = [];
              state.uploadTotalBytes = 0;
              postEvent('error', {
                code: 'renderer_unavailable',
                message: 'Three.js / GLTFLoader bundle is unavailable.',
              });
              return;
            }
            try {
              stopLoop();
              if (state.resizeObserver) {
                state.resizeObserver.disconnect();
                state.resizeObserver = null;
              }
              disposeSceneResources();

              const container = document.getElementById('stage');
              container.innerHTML = '';
              state.scene = new window.THREE.Scene();
              state.highContrast = Boolean(payload.highContrast);
              state.reduceMotion = Boolean(payload.reduceMotion);
              if (payload.playbackSpeed !== undefined) {
                state.playbackSpeed = Math.min(Math.max(Number(payload.playbackSpeed) || 1.0, 0.25), 2.0);
              }
              state.defaultPose = payload.defaultPose || null;

              const w = Math.max(container.clientWidth, 1);
              const h = Math.max(container.clientHeight, 1);
              state.camera = new window.THREE.PerspectiveCamera(38, w / h, 0.05, 50);
              frameCameraForViewport(w, h);

              state.renderer = new window.THREE.WebGLRenderer({ antialias: true });
              state.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
              state.renderer.setSize(w, h);
              if (window.THREE.sRGBEncoding) {
                state.renderer.outputEncoding = window.THREE.sRGBEncoding;
              }
              container.appendChild(state.renderer.domElement);

              state.hemiLight = new window.THREE.HemisphereLight(0xffffff, 0x7a6a58, 0.9);
              state.scene.add(state.hemiLight);
              state.keyLight = new window.THREE.DirectionalLight(0xffffff, 1.25);
              state.keyLight.position.set(1.2, 2.5, 3.0);
              state.scene.add(state.keyLight);
              state.rimLight = new window.THREE.DirectionalLight(0xffeedd, 0.42);
              state.rimLight.position.set(-1.5, 1.8, -2.0);
              state.scene.add(state.rimLight);
              applyThemeColors();

              if (typeof ResizeObserver !== 'undefined') {
                state.resizeObserver = new ResizeObserver(updateViewportSize);
                state.resizeObserver.observe(container);
              }
              window.addEventListener('resize', updateViewportSize);

              const loader = new window.THREE.GLTFLoader();
              const onLoadError = (err) => {
                postEvent('error', {
                  code: 'avatar_load_failed',
                  message: String(err && err.message ? err.message : err),
                });
              };

              if (payload.useUploadedAvatar) {
                const buffer = assembleUploadedChunks();
                loader.parse(buffer, '', (gltf) => finishAvatarSetup(gltf), onLoadError);
              } else if (payload.avatarBase64) {
                const buffer = decodeBase64ToUint8Array(payload.avatarBase64).buffer;
                loader.parse(buffer, '', (gltf) => finishAvatarSetup(gltf), onLoadError);
              } else if (payload.avatarUrl) {
                loader.load(payload.avatarUrl, (gltf) => finishAvatarSetup(gltf), undefined, onLoadError);
              } else {
                postEvent('error', {
                  code: 'avatar_load_failed',
                  message: 'No avatar GLB data or URL provided.',
                });
              }
            } catch (e) {
              state.uploadChunks = [];
              state.uploadTotalBytes = 0;
              postEvent('error', {
                code: 'webgl_init_failed',
                message: String(e && e.message ? e.message : e),
              });
            }
            break;
          }
          case 'playClip': {
            stopLoop();
            state.paused = false;
            state.lastFrameTs = null;
            state.reduceMotion = Boolean(payload.reduceMotion);
            state.activeClipId = (payload.clip && (payload.clip.id || payload.clip.gloss)) || '';
            const rawStages = (payload.clip && payload.clip.stages) || [];
            const clipDurationMs = Number(payload.clip && payload.clip.durationMs) || 1400;
            const stageCount = Math.max(rawStages.length, 1);
            state.stageDurationSec = Math.max(0.32, Math.min(1.1, (clipDurationMs / 1000) / stageCount));

            let keyframeCount = 0;
            const uniqueBones = new Set();
            const initialTransforms = {};
            let mappedBones = 0;
            for (const st of rawStages) {
              if (!Array.isArray(st)) continue;
              for (const op of st) {
                keyframeCount++;
                if (op && op.bone && !uniqueBones.has(op.bone)) {
                  uniqueBones.add(op.bone);
                  const foundBone = findBone(op.bone);
                  if (foundBone) {
                    mappedBones++;
                    initialTransforms[op.bone] = snapshotBoneTransform(foundBone);
                  }
                }
              }
            }
            if (rawStages.length === 0 || keyframeCount === 0 || mappedBones === 0) {
              window.__samanvayaClipDiagnostics = {
                clipId: state.activeClipId,
                keyframeCount,
                mappedBones,
                animatedBones: 0,
                maxAngleDeltaRad: 0,
                moved: false,
                initialTransforms,
                finalTransforms: initialTransforms,
                stageIndex: 0,
                totalStages: rawStages.length,
              };
              postEvent('error', {
                code: 'clip_no_motion',
                message:
                  'Animation clip "' + state.activeClipId + '" cannot move the avatar ' +
                  '(keyframes=' + keyframeCount + ', mapped=' + mappedBones + ').',
              });
              break;
            }
            state.clipDiagnostics = {
              clipId: state.activeClipId,
              keyframeCount,
              mappedBones,
              animatedSet: {},
              maxAngleDeltaRad: 0,
              initialTransforms,
              stageIndex: 0,
              totalStages: rawStages.length,
            };
            window.__samanvayaClipDiagnostics = {
              clipId: state.activeClipId,
              keyframeCount,
              mappedBones,
              animatedBones: 0,
              maxAngleDeltaRad: 0,
              moved: false,
              stageIndex: 0,
              totalStages: rawStages.length,
            };
            state.activeStages = rawStages.map((stage) => stage.map((op) => ({ ...op })));
            const rawDurations = payload.clip && payload.clip.stageDurationsMs;
            state.activeStageDurationsMs = (Array.isArray(rawDurations) && rawDurations.length === rawStages.length)
              ? rawDurations.map((v) => Number(v) || 0)
              : [];
            state.activeStageState = null;
            state.rafId = requestAnimationFrame((ts) => stepFrame(state.activeClipId, ts));
            break;
          }
          case 'resetToNeutral':
            stopLoop();
            applyPoseImmediate(payload.defaultPose || state.defaultPose);
            postEvent('resetCompleted', {});
            break;
          case 'pause':
            state.paused = true;
            state.lastFrameTs = null;
            if (state.rafId !== null) {
              cancelAnimationFrame(state.rafId);
              state.rafId = null;
            }
            break;
          case 'resume':
            if (state.paused) {
              state.paused = false;
              state.lastFrameTs = null;
              if (state.rafId === null && (state.activeStageState !== null || state.activeStages.length > 0) && state.activeClipId !== null) {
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
          case 'setReduceMotion':
            state.reduceMotion = Boolean(payload.enabled);
            break;
          case 'setPlaybackSpeed':
            state.playbackSpeed = Math.min(Math.max(Number(payload.speed) || 1.0, 0.25), 2.0);
            break;
          case 'setCameraView': {
            if (state.camera) {
              const mode = payload.mode || 'fullBody';
              state.cameraMode = mode === 'default' ? 'fullBody' : mode;
              updateViewportSize();
            }
            break;
          }
          case 'dispose':
            state.disposed = true;
            stopLoop();
            state.uploadChunks = [];
            state.uploadTotalBytes = 0;
            if (state.resizeObserver) {
              state.resizeObserver.disconnect();
              state.resizeObserver = null;
            }
            window.removeEventListener('resize', updateViewportSize);
            disposeSceneResources();
            state.boneCache.clear();
            state.nodeLookup = null;
            state.mutatedBones.clear();
            state.avatar = null;
            state.avatarBounds = null;
            state.floorShadow = null;
            state.scene = null;
            state.renderer = null;
            break;
        }
      }

      window.SamanvayaAvatarStage = {
        handleCommand,
        getDiagnostics: () => ({
          lastEvent: window.__samanvayaLastEvent || null,
          clipDiagnostics: window.__samanvayaClipDiagnostics || null,
          bones: {
            rightArm: snapshotBoneTransform(findBone('mixamorigRightArm')),
            rightForeArm: snapshotBoneTransform(findBone('mixamorigRightForeArm')),
            rightHand: snapshotBoneTransform(findBone('mixamorigRightHand')),
            rightIndex1: snapshotBoneTransform(findBone('mixamorigRightHandIndex1')),
            rightMiddle1: snapshotBoneTransform(findBone('mixamorigRightHandMiddle1')),
            rightRing1: snapshotBoneTransform(findBone('mixamorigRightHandRing1')),
            rightPinky1: snapshotBoneTransform(findBone('mixamorigRightHandPinky1')),
            rightThumb1: snapshotBoneTransform(findBone('mixamorigRightHandThumb1')),
            leftArm: snapshotBoneTransform(findBone('mixamorigLeftArm')),
          },
        }),
      };
      window.addEventListener('message', (event) => {
        try {
          const data = typeof event.data === 'string' ? JSON.parse(event.data) : event.data;
          handleCommand(data);
        } catch (_) {}
      });
    })();
  </script>
</body>
</html>
''';
}
