# Running & debugging FraudSense on the iQOO 15

This guide takes you from a machine with **no Android SDK** to FraudSense
running on the iQOO 15, and how to debug problems when they happen.

The Dart logic is covered by 212 passing tests, but the app has **never been
compiled for Android** yet — the steps below are where the native inference
bridge, the plugins (camera / OCR / QR / TTS / share), and the bundled model
get exercised for real.

---

## 0. One-time: what you're installing and why

| Piece | Why it's needed |
|---|---|
| **Android SDK** (via Android Studio) | Compiles the Kotlin/native module + Flutter into an APK. `flutter build` cannot run without it. |
| **Platform tools (`adb`)** | Installs the APK to the phone and streams logs for debugging. |
| **A cmdline JDK 17** | Flutter 3.47 / AGP 8.1 build against Java 17 (Android Studio bundles one). |
| **Gemma 3n `.task` model** (optional to start) | The real on-device classifier. Without it, DEBUG builds fall back to a keyword heuristic so you can still demo the flow; see §5. |

---

## 1. Install the Android SDK (interactive — you do this)

The easiest path is **Android Studio**, which bundles the SDK, platform-tools,
and JDK 17.

1. Download Android Studio: https://developer.android.com/studio
2. Run the installer. On first launch, the **Setup Wizard** installs the
   Android SDK, an SDK platform, and platform-tools. Accept the licenses.
3. In Android Studio: **Settings → Languages & Frameworks → Android SDK**
   - **SDK Platforms** tab: check **Android 14 (API 34)** (matches
     `compileSdk = 34`). API 35 is fine too.
   - **SDK Tools** tab: ensure **Android SDK Build-Tools**, **Android SDK
     Command-line Tools (latest)**, and **Android SDK Platform-Tools** are
     checked. Apply.
4. Note the SDK path shown at the top of that screen — usually:
   `C:\Users\Lenovo\AppData\Local\Android\Sdk`

> Prefer no Android Studio? Install "Command line tools only" from the same
> page, unzip to `C:\Android\cmdline-tools\latest`, then run
> `sdkmanager "platform-tools" "platforms;android-34" "build-tools;34.0.0"`
> and `sdkmanager --licenses`. You'll also need a JDK 17 on PATH.

---

## 2. Point Flutter at the SDK and accept licenses

Flutter here is installed via **Puro** and is not on PATH. Run everything with
the wrapper (from `c:\Users\Lenovo\Downloads\iQoo\fraudsense`):

```powershell
# Tell Flutter where the SDK is (adjust if your path differs)
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter config --android-sdk "$env:LOCALAPPDATA\Android\Sdk"

# Accept all Android SDK licenses (answer 'y' to each)
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter doctor --android-licenses

# Confirm the Android toolchain is now green
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter doctor -v
```

You want the `[√] Android toolchain` line. If it still says "Unable to locate
Android SDK", the `--android-sdk` path is wrong — re-check §1 step 4.

---

## 3. Put the iQOO 15 into developer mode & connect it

On the phone (OriginOS):

1. **Settings → About phone** → tap **Software version / build number** 7 times
   until "You are now a developer" appears.
2. **Settings → System → Developer options** (search "Developer" if hidden):
   - Enable **USB debugging**.
   - Enable **Install via USB** (OriginOS/Funtouch often require this to
     `adb install`).
   - If present, enable **USB debugging (Security settings)**.
3. Plug the phone into the PC with a **data** USB cable. On the phone, tap
   **Allow** on the "Allow USB debugging?" prompt (tick "always allow").
4. Verify the PC sees it:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
```

You should see the device serial and `device` (not `unauthorized` / `offline`).
If `unauthorized`, re-accept the prompt on the phone. If nothing appears, try a
different cable/port and install the vivo/iQOO USB driver.

```powershell
# Flutter's own device list should now include the iQOO
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter devices
```

---

## 4. First build & run (debug, with the dev fallback)

From `c:\Users\Lenovo\Downloads\iQoo\fraudsense`:

```powershell
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter clean
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter pub get

# Build + install + launch on the connected phone, with a live log/hot-reload session
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter run --debug
```

The **first** Gradle build downloads AGP, the Android Gradle plugin, MediaPipe,
ML Kit, and plugin artifacts — expect several minutes and a few hundred MB. It
also generates the Gradle wrapper. Subsequent builds are fast.

While `flutter run` is attached:
- press **r** = hot reload, **R** = hot restart, **q** = quit.
- Dart `print`/errors and native logs stream to the console.

If you'd rather just produce an installable file:

```powershell
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter build apk --debug
# APK lands at build\app\outputs\flutter-apk\app-debug.apk
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r build\app\outputs\flutter-apk\app-debug.apk
```

**What you should see on first run (no model yet):** the single screen, paste a
message, tap **Check**, and you get a verdict card. Because no model is bundled,
a **DEBUG build uses the keyword heuristic** (§5) — reasons are prefixed
`[DEV]`. This proves the whole UI/flow works end to end before you deal with the
multi-GB model.

---

## 5. The model: provision it on the device (adb push) — the REAL path

Google's MediaPipe LLM Inference guide states the model is **too large to bundle
in an APK**, so FraudSense loads the Gemma `.task` from **device storage**. This
is still 100% offline — the file is read from the local filesystem; the app
never downloads it or hits the network at runtime (it has no INTERNET
permission).

`GemmaClassifier` searches these device paths, in order, and uses the first:

1. `<app filesDir>/models/gemma.task`
2. `<app externalFilesDir>/models/gemma.task`
3. `/data/local/tmp/llm/gemma.task`  ← simplest for `adb push`

Behaviour when **no** model is present:
- **DEBUG build** → `DevHeuristicClassifier` returns a deterministic keyword
  verdict (valid contract JSON, reasons prefixed `[DEV]`) so the whole app flow
  is demoable. A scaffold only — verdicts are not meaningful.
- **RELEASE build** → fails with `ClassifierUnavailableException`; the UI shows
  "check could not be completed" (Req 4.5). The heuristic never ships in release.

### 5a. Download a MediaPipe-format Gemma `.task`

Recommended: **Gemma-3 1B, 4-bit** — small enough to be fast on a phone and the
model Google's own guide uses. It's on the Hugging Face **litert-community**
repo `Gemma3-1B-IT`. You must accept the Gemma license on Hugging Face first
(free, instant), then download the int4 `.task` file, e.g.:

- Repo: `https://huggingface.co/litert-community/Gemma3-1B-IT`
- A commonly-used file is the int4 `.task` bundle (e.g. `gemma3-1b-it-int4.task`).

For the multilingual/Indic quality the spec wants (Hindi + 7 Indic languages),
**Gemma-3n E2B/E4B** (`google/gemma-3n-E2B-it-litert-lm` /
`google/gemma-3n-E4B-it-litert-lm`) are stronger but larger. Start with 1B to
prove the pipeline, then swap up if latency/size allow on the iQOO 15.

> A `.task` bundle packages the LiteRT model + tokenizer + metadata together —
> that single file is all MediaPipe needs. If you only find `safetensors`, use
> Google's "Convert Hugging Face Safetensors to MediaPipe Task" guide.
> Confirm the exact current file name on the repo page before downloading, as
> repo contents change. Content rephrased from Google/HF docs for compliance.

### 5b. Push it to the phone (once)

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb shell mkdir -p /data/local/tmp/llm
# Rename to gemma.task on push so the app finds it with no code change:
& $adb push "path\to\downloaded-model.task" /data/local/tmp/llm/gemma.task

# Verify it landed (size should be hundreds of MB):
& $adb shell ls -l /data/local/tmp/llm/
```

Then launch/relaunch the app — the first check loads and warms the model
(slower), subsequent checks are fast. To swap models later, push a new file to
the same path and restart the app.

> `/data/local/tmp/llm/` is world-readable and survives app reinstalls, which is
> why it's the easiest dev location. For a hand-off build where you can't run
> adb on the target phone, push instead to the app's external files dir
> (`/sdcard/Android/data/com.fraudsense.app/files/models/gemma.task`) after
> installing the app once.

---

## 6. Debugging on the device

### Live logs (most useful)
```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

# Everything from our app + the native tags, cleared first:
& $adb logcat -c
& $adb logcat | Select-String "fraudsense|Classifier|MediaPipe|flutter|AndroidRuntime|mlkit|tts"
```

Key tags to watch:
- `AndroidRuntime` — a fatal native/Kotlin crash (full stack trace).
- `MediaPipe` / `tasks-genai` — model load / inference errors.
- `flutter` — Dart exceptions and `print`s.
- `mlkit` — QR/OCR issues.

### Common failure → cause map

| Symptom on device | Likely cause | Fix |
|---|---|---|
| Every check → "check could not be completed" | No model bundled AND release build, or model failed to load | Use a debug build to confirm the flow (heuristic), then bundle a valid `.task`; check logcat `MediaPipe` for load errors. |
| Reasons all start with `[DEV]` | Running the heuristic fallback (no model) | Expected until you bundle the real model (§5). |
| Gradle sync fails on `minSdk` / MediaPipe | AGP/MediaPipe version drift | We set `minSdk = 28`; if MediaPipe demands higher, bump it (iQOO 15 is far above any floor). Read the exact error in the `flutter run` output. |
| `INSTALL_FAILED_*` on `adb install` | "Install via USB" disabled, or signature mismatch | Enable Install via USB (§3); uninstall old copy: `adb uninstall com.fraudsense.app`. |
| Camera button does nothing / no permission dialog | Permission gating (correct) until a camera feature is initiated | Tap the camera control to trigger the scoped request (Req 10.1). |
| App not in another app's share sheet | Share intent-filter | Now added to the manifest; rebuild and reinstall. |
| OCR/QR crash | ML Kit model download-on-first-use | ML Kit text/barcode models download once on first use; first OCR/QR may need the Play Services ML stack. Watch `mlkit` in logcat. |
| Verdict is slow | Cold model load / large model | The first check loads + warms the session; subsequent checks are fast. Bundle an int4 variant. |

### Inspect the running app
```powershell
# Is it installed / what version?
& $adb shell pm list packages | Select-String fraudsense

# Pull a crash's tombstone-level log right after a crash:
& $adb logcat -b crash -d
```

DevTools (UI inspector, performance, network-off verification) opens
automatically from a `flutter run` session — follow the printed
`http://127.0.0.1:...` DevTools URL.

---

## 7. Verify the non-negotiables on the real device

- **Offline / private:** put the phone in **airplane mode**, then run a check —
  it must still produce a verdict (the app declares **no INTERNET permission**,
  so it physically cannot reach the network). This is the headline demo.
- **Accessibility:** verdict chip has colour **and** a text label; touch targets
  ≥48dp; reason readable without expanding.
- **Robustness:** paste an empty message (prompt, no check), a >4000-char
  message (truncation notice), garbage/emoji (still a valid verdict, no crash).

---

## 8. Release build (for the actual demo handoff)

```powershell
& "$env:USERPROFILE\.puro\bin\puro.bat" flutter build apk --release
# build\app\outputs\flutter-apk\app-release.apk  (debug-signed per build.gradle)
```

Remember: a **release** build with **no model** will show "check could not be
completed" for every message by design. Bundle the `.task` model before making
a release APK for the demo.

---

## Quick reference

```powershell
$puro = "$env:USERPROFILE\.puro\bin\puro.bat"
$adb  = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

& $puro flutter config --android-sdk "$env:LOCALAPPDATA\Android\Sdk"
& $puro flutter doctor --android-licenses
& $puro flutter devices
& $puro flutter run --debug            # build + install + live debug
& $adb logcat -c; & $adb logcat | Select-String "fraudsense|MediaPipe|flutter|AndroidRuntime"
```
