# Blind & Visual Assistance Model Assets (Member 2)

This directory contains the bundled on-device TensorFlow Lite object and person
detection model used by `NativeObjectDetectionService` (`tflite_flutter`).

## Files & Integrity

| File | Upstream Name | Size (bytes) | SHA-256 |
| --- | --- | --- | --- |
| `ssd_mobilenet_v1.tflite` | `detect.tflite` (renamed only; unmodified) | `4,183,312` | `e4b118e5e4531945de2e659742c7c590f7536f8d0ed26d135abcfe83b4779d13` |
| `labelmap.txt` | `labelmap.txt` (unmodified, 91 lines) | `665` | `c7e79c855f73cbba9f33d649d60e1676eb0a974021a41696d1ac0d4b7f7e0211` |
| `LICENSE.txt` | Apache License, Version 2.0 | Canonical text | — |
| `NOTICE.txt` | Attribution & modification notice | — | — |

## Provenance & Licensing

- **Upstream package:** `coco_ssd_mobilenet_v1_1.0_quant_2018_06_29.zip` (TensorFlow Lite starter object detection model, The TensorFlow Authors / Google LLC).
- **Model license:** **Apache License, Version 2.0** — full text bundled in [`LICENSE.txt`](./LICENSE.txt) and attribution/rename notice in [`NOTICE.txt`](./NOTICE.txt). Both license and notice files are declared in `samanvaya_flutter/pubspec.yaml` so they accompany redistributed app bundles.
- **Label/dataset attribution:** Derived from the **COCO (Common Objects in Context)** dataset (Lin et al., ECCV 2014; annotations under CC BY 4.0).

## Tensor & Preprocessing Specifications

- **Format:** Valid `TFL3` FlatBuffer (`TOCO Converted.`), post-NMS quantized SSD MobileNet v1.
- **Input tensor:** `normalized_input_image_tensor`, shape `[1, 300, 300, 3]`, `UINT8` (`0..255` packed RGB).
- **Output tensors (`TFLite_Detection_PostProcess`):** `locations`, `classes`, `scores`, `count`.
- **Label indexing:** Line 0 is `???` (placeholder), line 1 is `person`, line 90 is `toothbrush`. `NativeObjectDetectionService` uses `classIndexOffset = 1`.

## Accessibility & Safety Disclaimer

These detections provide **approximate** object, person, left/center/right position,
and rough proximity hints only. They are **not** certified mobility assistance,
accurate distance measurements, or collision-prevention guarantees.
