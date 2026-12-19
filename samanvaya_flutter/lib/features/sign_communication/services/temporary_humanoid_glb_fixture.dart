import 'dart:convert';
import 'dart:typed_data';

/// Builds a self-contained, zero-third-party-copyright binary glTF 2.0 (`.glb`)
/// temporary articulated humanoid fixture with all 37 Mixamo-named signing
/// bones (`mixamorig:*`), `Hips`, `Spine`, `Neck`, `Head`, and shoulders.
///
/// This fixture exists solely to validate live Three.js `GLTFLoader` parsing,
/// `SkinnedMesh` bone binding, and keyframe animation playback until an open
/// CC0 realistic human `.glb` avatar is selected.
abstract final class TemporaryHumanoidGlbFixture {
  static const String assetPath =
      'assets/avatar/temporary_humanoid_fixture.glb';

  static Uint8List? _cachedBytes;

  /// Generates (and caches) the binary glTF 2.0 `.glb` bytes.
  static Uint8List buildBytes() {
    return _cachedBytes ??= _encodeGlb();
  }

  static Uint8List _encodeGlb() {
    final joints = <_JointSpec>[
      // 0: Armature root (non-skin parent, handled separately)
      // Skin joints start at index 0 inside `skinJoints`:
      const _JointSpec('mixamorig:Hips', -1, [0, 0.90, 0]), // 0
      const _JointSpec('mixamorig:Spine', 0, [0, 0.22, 0]), // 1 -> y=1.12
      const _JointSpec('mixamorig:Neck', 1, [0, 0.26, 0]), // 2 -> y=1.38
      const _JointSpec('mixamorig:Head', 2, [0, 0.14, 0]), // 3 -> y=1.52
      // Left arm & hand (T-pose extends along +X)
      const _JointSpec('mixamorig:LeftShoulder', 1, [0.07, 0.22, 0]), // 4
      const _JointSpec('mixamorig:LeftArm', 4, [0.11, 0, 0]), // 5
      const _JointSpec('mixamorig:LeftForeArm', 5, [0.25, 0, 0]), // 6
      const _JointSpec('mixamorig:LeftHand', 6, [0.23, 0, 0]), // 7
      const _JointSpec('mixamorig:LeftHandThumb1', 7, [0.02, -0.02, 0.03]), // 8
      const _JointSpec('mixamorig:LeftHandThumb2', 8, [0.03, 0, 0.01]), // 9
      const _JointSpec('mixamorig:LeftHandThumb3', 9, [0.025, 0, 0]), // 10
      const _JointSpec('mixamorig:LeftHandIndex1', 7, [0.08, 0, 0.025]), // 11
      const _JointSpec('mixamorig:LeftHandIndex2', 11, [0.035, 0, 0]), // 12
      const _JointSpec('mixamorig:LeftHandIndex3', 12, [0.025, 0, 0]), // 13
      const _JointSpec('mixamorig:LeftHandMiddle1', 7, [0.085, 0, 0.008]), // 14
      const _JointSpec('mixamorig:LeftHandMiddle2', 14, [0.04, 0, 0]), // 15
      const _JointSpec('mixamorig:LeftHandMiddle3', 15, [0.025, 0, 0]), // 16
      const _JointSpec('mixamorig:LeftHandRing1', 7, [0.08, 0, -0.009]), // 17
      const _JointSpec('mixamorig:LeftHandRing2', 17, [0.035, 0, 0]), // 18
      const _JointSpec('mixamorig:LeftHandRing3', 18, [0.025, 0, 0]), // 19
      const _JointSpec('mixamorig:LeftHandPinky1', 7, [0.075, 0, -0.025]), // 20
      const _JointSpec('mixamorig:LeftHandPinky2', 20, [0.03, 0, 0]), // 21
      const _JointSpec('mixamorig:LeftHandPinky3', 21, [0.02, 0, 0]), // 22
      // Right arm & hand (T-pose extends along -X)
      const _JointSpec('mixamorig:RightShoulder', 1, [-0.07, 0.22, 0]), // 23
      const _JointSpec('mixamorig:RightArm', 23, [-0.11, 0, 0]), // 24
      const _JointSpec('mixamorig:RightForeArm', 24, [-0.25, 0, 0]), // 25
      const _JointSpec('mixamorig:RightHand', 25, [-0.23, 0, 0]), // 26
      const _JointSpec(
        'mixamorig:RightHandThumb1',
        26,
        [-0.02, -0.02, 0.03],
      ), // 27
      const _JointSpec('mixamorig:RightHandThumb2', 27, [-0.03, 0, 0.01]), // 28
      const _JointSpec('mixamorig:RightHandThumb3', 28, [-0.025, 0, 0]), // 29
      const _JointSpec(
        'mixamorig:RightHandIndex1',
        26,
        [-0.08, 0, 0.025],
      ), // 30
      const _JointSpec('mixamorig:RightHandIndex2', 30, [-0.035, 0, 0]), // 31
      const _JointSpec('mixamorig:RightHandIndex3', 31, [-0.025, 0, 0]), // 32
      const _JointSpec(
        'mixamorig:RightHandMiddle1',
        26,
        [-0.085, 0, 0.008],
      ), // 33
      const _JointSpec('mixamorig:RightHandMiddle2', 33, [-0.04, 0, 0]), // 34
      const _JointSpec('mixamorig:RightHandMiddle3', 34, [-0.025, 0, 0]), // 35
      const _JointSpec(
        'mixamorig:RightHandRing1',
        26,
        [-0.08, 0, -0.009],
      ), // 36
      const _JointSpec('mixamorig:RightHandRing2', 36, [-0.035, 0, 0]), // 37
      const _JointSpec('mixamorig:RightHandRing3', 37, [-0.025, 0, 0]), // 38
      const _JointSpec(
        'mixamorig:RightHandPinky1',
        26,
        [-0.075, 0, -0.025],
      ), // 39
      const _JointSpec('mixamorig:RightHandPinky2', 39, [-0.03, 0, 0]), // 40
      const _JointSpec('mixamorig:RightHandPinky3', 40, [-0.02, 0, 0]), // 41
    ];

    // Compute world bind translations so inverseBindMatrices are exact.
    final worldPos = List<List<double>>.generate(joints.length, (i) {
      final spec = joints[i];
      if (spec.parent < 0) {
        return List<double>.from(spec.translation);
      }
      final parentPos = <double>[0, 0, 0];
      var cur = spec.parent;
      while (cur >= 0) {
        parentPos[0] += joints[cur].translation[0];
        parentPos[1] += joints[cur].translation[1];
        parentPos[2] += joints[cur].translation[2];
        cur = joints[cur].parent;
      }
      return [
        parentPos[0] + spec.translation[0],
        parentPos[1] + spec.translation[1],
        parentPos[2] + spec.translation[2],
      ];
    });

    // Build simple cuboid segments bound to main joints for clear silhouette.
    final positions = <double>[];
    final normals = <double>[];
    final joints0 = <int>[];
    final weights0 = <double>[];
    final indices = <int>[];

    var posMin = [double.infinity, double.infinity, double.infinity];
    var posMax = [
      double.negativeInfinity,
      double.negativeInfinity,
      double.negativeInfinity,
    ];

    void addBox(
      int jointIndex,
      List<double> centerOffset,
      List<double> halfSize,
    ) {
      final baseWorld = worldPos[jointIndex];
      final cx = baseWorld[0] + centerOffset[0];
      final cy = baseWorld[1] + centerOffset[1];
      final cz = baseWorld[2] + centerOffset[2];
      final hx = halfSize[0];
      final hy = halfSize[1];
      final hz = halfSize[2];

      final faces = <({List<double> n, List<List<double>> corners})>[
        (
          n: [0, 0, 1],
          corners: [
            [cx - hx, cy - hy, cz + hz],
            [cx + hx, cy - hy, cz + hz],
            [cx + hx, cy + hy, cz + hz],
            [cx - hx, cy + hy, cz + hz],
          ],
        ),
        (
          n: [0, 0, -1],
          corners: [
            [cx + hx, cy - hy, cz - hz],
            [cx - hx, cy - hy, cz - hz],
            [cx - hx, cy + hy, cz - hz],
            [cx + hx, cy + hy, cz - hz],
          ],
        ),
        (
          n: [1, 0, 0],
          corners: [
            [cx + hx, cy - hy, cz + hz],
            [cx + hx, cy - hy, cz - hz],
            [cx + hx, cy + hy, cz - hz],
            [cx + hx, cy + hy, cz + hz],
          ],
        ),
        (
          n: [-1, 0, 0],
          corners: [
            [cx - hx, cy - hy, cz - hz],
            [cx - hx, cy - hy, cz + hz],
            [cx - hx, cy + hy, cz + hz],
            [cx - hx, cy + hy, cz - hz],
          ],
        ),
        (
          n: [0, 1, 0],
          corners: [
            [cx - hx, cy + hy, cz + hz],
            [cx + hx, cy + hy, cz + hz],
            [cx + hx, cy + hy, cz - hz],
            [cx - hx, cy + hy, cz - hz],
          ],
        ),
        (
          n: [0, -1, 0],
          corners: [
            [cx - hx, cy - hy, cz - hz],
            [cx + hx, cy - hy, cz - hz],
            [cx + hx, cy - hy, cz + hz],
            [cx - hx, cy - hy, cz + hz],
          ],
        ),
      ];

      for (final face in faces) {
        final baseVertex = positions.length ~/ 3;
        for (final c in face.corners) {
          positions.addAll(c);
          normals.addAll(face.n);
          joints0.addAll([jointIndex, 0, 0, 0]);
          weights0.addAll([1.0, 0.0, 0.0, 0.0]);
          for (var k = 0; k < 3; k++) {
            if (c[k] < posMin[k]) posMin[k] = c[k];
            if (c[k] > posMax[k]) posMax[k] = c[k];
          }
        }
        indices.addAll([
          baseVertex,
          baseVertex + 1,
          baseVertex + 2,
          baseVertex,
          baseVertex + 2,
          baseVertex + 3,
        ]);
      }
    }

    // Torso (Spine), Neck, Head
    addBox(1, [0, 0.05, 0], [0.14, 0.22, 0.08]);
    addBox(2, [0, 0.05, 0], [0.04, 0.06, 0.04]);
    addBox(3, [0, 0.07, 0], [0.09, 0.11, 0.09]);

    // Left arm & articulated hand/fingers (+X)
    addBox(5, [0.125, 0, 0], [0.12, 0.038, 0.038]);
    addBox(6, [0.115, 0, 0], [0.11, 0.032, 0.032]);
    addBox(7, [0.04, 0, 0], [0.042, 0.018, 0.035]);
    addBox(8, [0.018, 0, 0], [0.02, 0.01, 0.01]);
    addBox(11, [0.02, 0, 0], [0.025, 0.008, 0.008]);
    addBox(14, [0.022, 0, 0], [0.027, 0.008, 0.008]);
    addBox(17, [0.02, 0, 0], [0.025, 0.008, 0.008]);
    addBox(20, [0.018, 0, 0], [0.022, 0.008, 0.008]);

    // Right arm & articulated hand/fingers (-X)
    addBox(24, [-0.125, 0, 0], [0.12, 0.038, 0.038]);
    addBox(25, [-0.115, 0, 0], [0.11, 0.032, 0.032]);
    addBox(26, [-0.04, 0, 0], [0.042, 0.018, 0.035]);
    addBox(27, [-0.018, 0, 0], [0.02, 0.01, 0.01]);
    addBox(30, [-0.02, 0, 0], [0.025, 0.008, 0.008]);
    addBox(33, [-0.022, 0, 0], [0.027, 0.008, 0.008]);
    addBox(36, [-0.02, 0, 0], [0.025, 0.008, 0.008]);
    addBox(39, [-0.018, 0, 0], [0.022, 0.008, 0.008]);

    final vertexCount = positions.length ~/ 3;

    // Pack binary buffer
    final binBuilder = BytesBuilder(copy: false);

    int appendFloat32(List<double> values) {
      final offset = binBuilder.length;
      final byteData = ByteData(values.length * 4);
      for (var i = 0; i < values.length; i++) {
        byteData.setFloat32(i * 4, values[i], Endian.little);
      }
      binBuilder.add(byteData.buffer.asUint8List());
      return offset;
    }

    int appendUint8(List<int> values) {
      final offset = binBuilder.length;
      binBuilder.add(Uint8List.fromList(values));
      while (binBuilder.length % 4 != 0) {
        binBuilder.addByte(0);
      }
      return offset;
    }

    int appendUint16(List<int> values) {
      final offset = binBuilder.length;
      final byteData = ByteData(values.length * 2);
      for (var i = 0; i < values.length; i++) {
        byteData.setUint16(i * 2, values[i], Endian.little);
      }
      binBuilder.add(byteData.buffer.asUint8List());
      while (binBuilder.length % 4 != 0) {
        binBuilder.addByte(0);
      }
      return offset;
    }

    final posOffset = appendFloat32(positions);
    final posByteLength = positions.length * 4;

    final normOffset = appendFloat32(normals);
    final normByteLength = normals.length * 4;

    final jointsOffset = appendUint8(joints0);
    final jointsByteLength = joints0.length;

    final weightsOffset = appendFloat32(weights0);
    final weightsByteLength = weights0.length * 4;

    final idxOffset = appendUint16(indices);
    final idxByteLength = indices.length * 2;

    final ibmValues = <double>[];
    for (final w in worldPos) {
      // Column-major 4x4 translation inverse matrix
      ibmValues.addAll([
        1, 0, 0, 0, //
        0, 1, 0, 0, //
        0, 0, 1, 0, //
        -w[0], -w[1], -w[2], 1, //
      ]);
    }
    final ibmOffset = appendFloat32(ibmValues);
    final ibmByteLength = ibmValues.length * 4;

    final binBytes = binBuilder.toBytes();

    // Build glTF nodes: node 0..41 are joints, node 42 is Armature, node 43 is SkinnedMesh
    final childrenByJoint = <int, List<int>>{};
    for (var i = 0; i < joints.length; i++) {
      final parent = joints[i].parent;
      if (parent >= 0) {
        (childrenByJoint[parent] ??= []).add(i);
      }
    }

    final nodes = <Map<String, dynamic>>[];
    for (var i = 0; i < joints.length; i++) {
      final spec = joints[i];
      final node = <String, dynamic>{
        'name': spec.name,
        'translation': spec.translation,
      };
      final kids = childrenByJoint[i];
      if (kids != null && kids.isNotEmpty) {
        node['children'] = kids;
      }
      nodes.add(node);
    }

    final armatureNodeIndex = nodes.length; // 42
    nodes.add({
      'name': 'Armature',
      'children': [0],
    });

    final meshNodeIndex = nodes.length; // 43
    nodes.add({
      'name': 'TemporaryHumanoidFixtureMesh',
      'mesh': 0,
      'skin': 0,
    });

    final gltfJson = {
      'asset': {
        'version': '2.0',
        'generator': 'SAMANVAYA TemporaryHumanoidGlbFixture (CC0)',
      },
      'scene': 0,
      'scenes': [
        {
          'name': 'TemporaryAvatarScene',
          'nodes': [armatureNodeIndex, meshNodeIndex],
        },
      ],
      'nodes': nodes,
      'skins': [
        {
          'name': 'TemporaryHumanoidSkin',
          'inverseBindMatrices': 5,
          'skeleton': 0,
          'joints': [for (var i = 0; i < joints.length; i++) i],
        },
      ],
      'materials': [
        {
          'name': 'TemporaryFixtureMaterial',
          'pbrMetallicRoughness': {
            'baseColorFactor': [0.22, 0.45, 0.72, 1.0],
            'metallicFactor': 0.1,
            'roughnessFactor': 0.7,
          },
        },
      ],
      'meshes': [
        {
          'name': 'TemporaryHumanoidFixture',
          'primitives': [
            {
              'attributes': {
                'POSITION': 0,
                'NORMAL': 1,
                'JOINTS_0': 2,
                'WEIGHTS_0': 3,
              },
              'indices': 4,
              'material': 0,
            },
          ],
        },
      ],
      'buffers': [
        {'byteLength': binBytes.length},
      ],
      'bufferViews': [
        {
          'buffer': 0,
          'byteOffset': posOffset,
          'byteLength': posByteLength,
          'target': 34962,
        },
        {
          'buffer': 0,
          'byteOffset': normOffset,
          'byteLength': normByteLength,
          'target': 34962,
        },
        {
          'buffer': 0,
          'byteOffset': jointsOffset,
          'byteLength': jointsByteLength,
          'target': 34962,
        },
        {
          'buffer': 0,
          'byteOffset': weightsOffset,
          'byteLength': weightsByteLength,
          'target': 34962,
        },
        {
          'buffer': 0,
          'byteOffset': idxOffset,
          'byteLength': idxByteLength,
          'target': 34963,
        },
        {
          'buffer': 0,
          'byteOffset': ibmOffset,
          'byteLength': ibmByteLength,
        },
      ],
      'accessors': [
        {
          'bufferView': 0,
          'componentType': 5126,
          'count': vertexCount,
          'type': 'VEC3',
          'min': posMin,
          'max': posMax,
        },
        {
          'bufferView': 1,
          'componentType': 5126,
          'count': vertexCount,
          'type': 'VEC3',
        },
        {
          'bufferView': 2,
          'componentType': 5121,
          'count': vertexCount,
          'type': 'VEC4',
        },
        {
          'bufferView': 3,
          'componentType': 5126,
          'count': vertexCount,
          'type': 'VEC4',
        },
        {
          'bufferView': 4,
          'componentType': 5123,
          'count': indices.length,
          'type': 'SCALAR',
        },
        {
          'bufferView': 5,
          'componentType': 5126,
          'count': joints.length,
          'type': 'MAT4',
        },
      ],
    };

    var jsonBytes = utf8.encode(jsonEncode(gltfJson));
    final jsonPad = (4 - (jsonBytes.length % 4)) % 4;
    if (jsonPad > 0) {
      jsonBytes = Uint8List.fromList([
        ...jsonBytes,
        ...List<int>.filled(jsonPad, 0x20),
      ]);
    }

    final totalLength = 12 + 8 + jsonBytes.length + 8 + binBytes.length;
    final out = BytesBuilder(copy: false);
    final header = ByteData(12)
      ..setUint32(0, 0x46546C67, Endian.little) // 'glTF'
      ..setUint32(4, 2, Endian.little)
      ..setUint32(8, totalLength, Endian.little);
    out.add(header.buffer.asUint8List());

    final jsonHeader = ByteData(8)
      ..setUint32(0, jsonBytes.length, Endian.little)
      ..setUint32(4, 0x4E4F534A, Endian.little); // 'JSON'
    out.add(jsonHeader.buffer.asUint8List());
    out.add(jsonBytes);

    final binHeader = ByteData(8)
      ..setUint32(0, binBytes.length, Endian.little)
      ..setUint32(4, 0x004E4942, Endian.little); // 'BIN\0'
    out.add(binHeader.buffer.asUint8List());
    out.add(binBytes);

    return out.toBytes();
  }
}

class _JointSpec {
  const _JointSpec(this.name, this.parent, this.translation);

  final String name;
  final int parent;
  final List<double> translation;
}
