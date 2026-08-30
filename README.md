# FraudSense

On-device, offline scam-detection for UPI-era India. Paste a suspicious
message and get a `safe` / `suspicious` / `scam` verdict with a single
plain-language reason — all running locally on the phone, nothing leaves the
device.

## Architecture

Flutter/Dart UI + a native Android/Kotlin inference module bridged over a
`MethodChannel`. Per the design: MediaPipe LLM Inference API + Gemma 3n int4
on CPU/GPU (NPU offload is a stretch), ML Kit for QR/OCR (v1). The reliability
keystone is the tolerant `Parser`: any raw model output becomes a valid
`VerdictResult`, never crashing the UI.

### Module layout (`lib/`)

| Folder | Responsibility |
|---|---|
| `contract/` | Model Output Contract data model (`Verdict`, `Signal`, `VerdictResult`) |
| `parser/` | Tolerant JSON parser (reliability keystone, Req 7) |
| `classifier/` | Dart-side client + shared `MethodChannel` constants for the native bridge |
| `ui/` | Single primary screen and result card (Req 8) |
| `preprocessing/` | Deterministic non-LLM QR decode, OCR, lookalike check (v1) |
| `language/` | Target_Language state + Supported_Languages + signal descriptions (v1) |

The native bridge lives in
`android/app/src/main/kotlin/com/fraudsense/app/` — `ClassifierPlugin.kt`
registers the `com.fraudsense/classifier` channel exposing
`classify(text, language) -> raw String`.

## Prerequisites

- Flutter SDK (stable, >= 3.19). This scaffold was authored without a local
  Flutter install; run the commands below on a machine with Flutter set up.
- Android SDK + JDK 17 for building the APK.

## Getting started

```bash
cd fraudsense
flutter pub get
flutter analyze
flutter test          # runs widget + property (glados) tests
flutter build apk     # bundles the model asset into the APK
```

Drop the quantized model weights into `assets/models/` before building
(see `assets/models/README.md`).

## Testing

- Unit + widget tests: `flutter_test`.
- Property-based tests: `glados` (min 100 iterations). Each property test is
  tagged `// Feature: fraudsense, Property {n}: {text}`.

## Privacy

No `INTERNET` permission is declared. The app performs zero network I/O — no
backend, no accounts, no telemetry. Camera permission (v1) is requested only
at the moment a camera feature is first used.
