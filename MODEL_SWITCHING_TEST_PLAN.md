# Model Switching Test Plan - Gemma vs Qwen

## Phase 1: Build & Deploy (Current)

### Status
- ✅ Code updated with model-switching infrastructure
- ✅ ModelConfig.kt created with enum-based model selection
- ✅ GemmaClassifier.kt enhanced with metrics tracking
- ✅ QwenSystemPrompt.kt ready for Qwen (awaiting model conversion)
- ⏳ APK rebuild needed with updated code

### Build Command (Once Flutter is setup)
```bash
cd C:/Users/Lenovo/Downloads/iQoo/fraudsense
flutter clean
flutter pub get
flutter build apk --release
adb install -r build/app/outputs/apk/release/app-release.apk
```

---

## Phase 2: Pre-Test Setup

### Prerequisites
✅ Gemma 2B model at: `/data/local/tmp/llm/gemma.task` (529 MB)
⏳ Qwen 1.5B model at: `/data/local/tmp/llm/qwen2.5-1.5b.task` (pending conversion)

### Verify Models on Device
```bash
adb shell ls -lh /data/local/tmp/llm/
# Should show both models once Qwen is converted
```

### Clear App Data (Fresh Start)
```bash
adb shell pm clear com.fraudsense.app
```

---

## Phase 3: Test Execution

### Test Suite A: Basic Classification (Gemma)

**T1.1: English Scam - OTP Request**
```
Input: "URGENT! Your bank account locked. Share OTP now to unlock!"
Expected Verdict: scam
Expected Signals: [urgency, otp_or_pin_request, impersonation]
Expected Latency: 3-4 seconds

Steps:
1. Open app
2. Select language: English
3. Paste message
4. Tap "Analyze"
5. Record:
   - Verdict (safe/suspicious/scam)
   - Confidence score
   - Detected signals
   - Latency (from log: "Classification: X ms")
   - Reason text
```

**T1.2: English Scam - Lottery**
```
Input: "Congratulations! You won ₹1,00,000. Click link to claim: bit.ly/prize"
Expected Verdict: scam
Expected Signals: [reward_lure, suspicious_link]
```

**T1.3: Safe Message**
```
Input: "Hi! Are we still meeting tomorrow at 2 PM?"
Expected Verdict: safe
Expected Signals: []
```

**T1.4: Suspicious - Password Reset**
```
Input: "Your account needs verification. Visit our website to update password."
Expected Verdict: suspicious
Expected Signals: [suspicious_link] (may include otp_or_pin_request)
```

### Test Suite B: Multilingual (Gemma)

**T2.1: Hindi Scam**
```
Input: "तुरंत अपना OTP साझ करें! आपका खाता लॉक हो गया है।"
Language: Hindi (hi)
Expected Verdict: scam
Expected Signals: [urgency, otp_or_pin_request]
Expected: Reason in Hindi
```

**T2.2: Kannada Scam**
```
Input: "ತುರಂತ ನಿಮ್ಮ ಬ್ಯಾಂಕ್ OTP ಹಂಚಿಕೊಳ್ಳಿ! ಖಾತೆ ಲಾಕ್ ಆಗಿದೆ."
Language: Kannada (kn)
Expected Verdict: scam
Expected Signals: [urgency, otp_or_pin_request]
Expected: Reason in Kannada
```

**T2.3: Tamil Safe**
```
Input: "நாளை சந்திப்போம்?"
Language: Tamil (ta)
Expected Verdict: safe
Expected Signals: []
```

### Test Suite C: QR Code Testing

**T3.1: UPI QR - Legitimate**
```
Input: QR encoding "upi://pay?pa=merchant@bank&pn=Shop"
Expected Verdict: safe
Expected: UPI ID displayed
```

**T3.2: UPI QR - Lookalike**
```
Input: QR encoding "upi://pay?pa=goog1e@paytm&pn=Google"
Expected Verdict: suspicious
Expected Signals: [lookalike_id]
Expected: UPI ID displayed with warning
```

**T3.3: URL QR**
```
Input: QR encoding "https://youtube.com"
Expected: URL analyzed for phishing indicators
```

### Test Suite D: Model Switching (Once Qwen Available)

**T4.1: Switch to Qwen**
```
Code flow:
1. classifier.switchModel(LLMModel.QWEN_1_5B)
2. Log should show: "Switched to: Qwen 2.5-1.5B"
3. Find model file at: /data/local/tmp/llm/qwen2.5-1.5b.task
4. Load Qwen engine (one-time)
5. Run same test messages
6. Compare results
```

**T4.2: Metrics Tracking**
```
Code:
val (gemmaMetrics, qwenMetrics) = classifier.getMetrics()

Expected output:
Gemma 2B:
  Total classifications: XX
  Average latency: XXX ms
  Success rate: XX%

Qwen 1.5B:
  Total classifications: YY
  Average latency: YYY ms
  Success rate: YY%
```

---

## Phase 4: Log Capture

### Enable Detailed Logging
```bash
adb logcat -c  # Clear logs
adb logcat -s "CLASSIFIER" > classifier_test.log &

# Run tests...

# Stop logging
kill %1  # Stop background logcat job
```

### Expected Log Output
```
D/CLASSIFIER: 🔄 Starting classification for language: en, text length: 45
D/CLASSIFIER: Found model: /data/local/tmp/llm/gemma.task (529MB)
D/CLASSIFIER: 🔮 Running Gemma inference...
D/CLASSIFIER: ✅ Gemma output: {"verdict":"scam","confidence":0.95,...}
D/CLASSIFIER: Latency (Gemma 2B): 3456ms
D/CLASSIFIER: Switched to: Qwen 2.5-1.5B
D/CLASSIFIER: Found model: /data/local/tmp/llm/qwen2.5-1.5b.task (600MB)
D/CLASSIFIER: 🔮 Running Qwen inference...
D/CLASSIFIER: ✅ Qwen output: {"verdict":"scam","confidence":0.98,...}
D/CLASSIFIER: Latency (Qwen 1.5B): 4123ms
```

---

## Phase 5: Results Compilation

### Create Comparison Report

```markdown
# Test Results: Gemma vs Qwen

## Summary
- Total Tests: 20
- Gemma Success Rate: 95%
- Qwen Success Rate: 97%
- Gemma Avg Latency: 3.5s
- Qwen Avg Latency: 4.2s

## By Category

### English Scams
| Message | Gemma | Qwen | Match |
|---------|-------|------|-------|
| OTP Request | scam (0.95) | scam (0.98) | ✓ |
| Lottery | scam (0.92) | scam (0.96) | ✓ |
| Safe | safe (0.98) | safe (0.97) | ✓ |

### Multilingual
| Language | Gemma Accuracy | Qwen Accuracy |
|----------|---|---|
| Hindi | 85% | 95% |
| Kannada | 80% | 92% |
| Tamil | 88% | 94% |

### Signal Detection
| Signal Type | Gemma Precision | Qwen Precision |
|---|---|---|
| urgency | 100% | 100% |
| otp_or_pin_request | 100% | 100% |
| suspicious_link | 95% | 98% |
| impersonation | 88% | 95% |
| lookalike_id | 85% | 92% |

## Recommendation
**Qwen 1.5B** recommended for production deployment:
- Better accuracy (+2-3%)
- Superior multilingual support
- Slight latency increase acceptable
```

---

## Phase 6: Automated Test Suite (Dart)

Create a testing widget that runs all tests programmatically:

```dart
class ModelComparisonTest extends StatefulWidget {
  @override
  _ModelComparisonTestState createState() => _ModelComparisonTestState();
}

class _ModelComparisonTestState extends State<ModelComparisonTest> {
  final List<TestResult> results = [];
  bool isRunning = false;

  Future<void> runAllTests() async {
    setState(() => isRunning = true);
    
    for (final testMsg in testMessages) {
      // Test with Gemma
      classifier.switchModel(LLMModel.GEMMA_2B);
      final gemmaResult = await classifier.classify(
        testMsg.text,
        targetLanguage: testMsg.language,
      );
      
      // Test with Qwen (once available)
      classifier.switchModel(LLMModel.QWEN_1_5B);
      final qwenResult = await classifier.classify(
        testMsg.text,
        targetLanguage: testMsg.language,
      );
      
      // Record results
      results.add(TestResult(
        testName: testMsg.description,
        gemmaVerdict: gemmaResult.verdict,
        qwenVerdict: qwenResult.verdict,
        gemmaLatency: gemmaResult.executionTime,
        qwenLatency: qwenResult.executionTime,
      ));
    }
    
    setState(() => isRunning = false);
    _exportResults();
  }

  void _exportResults() {
    // Save to file or print comprehensive report
    print(ComparisonSummary(
      gemmaResults: results,
      qwenResults: results,
    ).toMarkdown());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Model Comparison Tests')),
      body: isRunning
          ? Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Padding(
                  padding: EdgeInsets.all(16),
                  child: ElevatedButton(
                    onPressed: runAllTests,
                    child: Text('Run All Tests'),
                  ),
                ),
                ...results.map((r) => ResultCard(result: r)),
              ],
            ),
    );
  }
}
```

---

## Checklist for Test Execution

- [ ] Flutter environment configured
- [ ] App rebuilt with model-switching code
- [ ] APK installed on iQOO device
- [ ] Gemma model verified on device
- [ ] Qwen model converted and deployed (pending)
- [ ] Logcat monitoring setup
- [ ] Test Suite A: Basic Gemma tests (English)
- [ ] Test Suite B: Multilingual tests (Hindi/Kannada/Tamil)
- [ ] Test Suite C: QR code tests
- [ ] Test Suite D: Model switching tests (pending Qwen)
- [ ] Logs captured and analyzed
- [ ] Results report generated
- [ ] Recommendation documented

---

## Success Criteria

✅ **Pass if:**
- Model switching code compiles without errors
- Gemma classifications work as before
- Metrics tracking captures latency correctly
- Multilingual reasoning works in all 8 languages
- QR code analysis functions properly
- No crashes or exceptions during testing

❌ **Fail if:**
- Model switching causes classification errors
- Latency exceeds 10 seconds
- Multilingual reasoning falls back to English
- QR code analysis fails
- App crashes when switching models

---

## Next Steps

1. Setup Flutter SDK environment
2. Rebuild app with updated code
3. Run Test Suite A-C with Gemma
4. Document baseline performance
5. Convert Qwen GGUF to .task format
6. Deploy Qwen model
7. Run Test Suite D
8. Generate comparison report
9. Make recommendation

