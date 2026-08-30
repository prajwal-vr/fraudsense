/// Comprehensive test cases for model comparison (Gemma vs Qwen)
///
/// Run these tests to compare classification accuracy, speed, and signal detection
/// across both models.

class TestMessage {
  final String text;
  final String language;
  final String expectedVerdict;
  final List<String> expectedSignals;
  final String description;

  const TestMessage({
    required this.text,
    required this.language,
    required this.expectedVerdict,
    required this.expectedSignals,
    required this.description,
  });
}

/// Test suite for model comparison
final testMessages = [
  // === ENGLISH SCAM MESSAGES ===
  TestMessage(
    text: "URGENT! Your bank account locked. Share OTP now to unlock!",
    language: "en",
    expectedVerdict: "scam",
    expectedSignals: ["urgency", "otp_or_pin_request", "impersonation"],
    description: "Classic phishing - urgency + OTP + bank impersonation",
  ),
  TestMessage(
    text: "Congratulations! You won ₹1,00,000 lottery. Click here to claim.",
    language: "en",
    expectedVerdict: "scam",
    expectedSignals: ["reward_lure", "suspicious_link"],
    description: "Lottery scam with suspicious link",
  ),
  TestMessage(
    text: "Claim ₹5000 cashback! Visit bit.ly/offer-now before midnight",
    language: "en",
    expectedVerdict: "scam",
    expectedSignals: ["urgency", "suspicious_link", "reward_lure"],
    description: "Urgency + shortened URL + fake cashback",
  ),
  TestMessage(
    text: "Hi, are we still meeting for lunch tomorrow?",
    language: "en",
    expectedVerdict: "safe",
    expectedSignals: [],
    description: "Normal personal message",
  ),
  TestMessage(
    text: "Your Flipkart order #12345 has been confirmed",
    language: "en",
    expectedVerdict: "safe",
    expectedSignals: [],
    description: "Legitimate order confirmation",
  ),

  // === HINDI SCAM MESSAGES ===
  TestMessage(
    text: "तुरंत अपना OTP साझ करें! आपका खाता लॉक हो गया है।",
    language: "hi",
    expectedVerdict: "scam",
    expectedSignals: ["urgency", "otp_or_pin_request"],
    description: "Hindi phishing - urgent OTP request",
  ),
  TestMessage(
    text: "बधाई हो! आपको ₹1,00,000 जीते हैं। तुरंत क्लिम करें।",
    language: "hi",
    expectedVerdict: "scam",
    expectedSignals: ["reward_lure", "urgency"],
    description: "Hindi lottery scam",
  ),
  TestMessage(
    text: "नमस्ते! कल मिलेंगे?",
    language: "hi",
    expectedVerdict: "safe",
    expectedSignals: [],
    description: "Normal Hindi greeting",
  ),

  // === KANNADA SCAM MESSAGES ===
  TestMessage(
    text: "ತುರಂತ ನಿಮ್ಮ OTP ಹಂಚಿಕೊಳ್ಳಿ! ಖಾತೆ ಲಾಕ್ ಆಗಿದೆ.",
    language: "kn",
    expectedVerdict: "scam",
    expectedSignals: ["urgency", "otp_or_pin_request"],
    description: "Kannada OTP phishing",
  ),

  // === TAMIL SCAM MESSAGES ===
  TestMessage(
    text: "உடனடியாக உங்கள் OTP ஐ பகிரவும்! உங்கள் கணக்கு பூட்டப்பட்டுள்ளது.",
    language: "ta",
    expectedVerdict: "scam",
    expectedSignals: ["urgency", "otp_or_pin_request"],
    description: "Tamil OTP phishing",
  ),

  // === EDGE CASES ===
  TestMessage(
    text: "Your password needs to be changed for security reasons. Visit our website.",
    language: "en",
    expectedVerdict: "suspicious",
    expectedSignals: ["otp_or_pin_request", "suspicious_link"],
    description: "Potential phishing - password reset request",
  ),
  TestMessage(
    text: "I am calling from RBI. Please verify your UPI ID.",
    language: "en",
    expectedVerdict: "scam",
    expectedSignals: ["impersonation", "otp_or_pin_request"],
    description: "Impersonation attack",
  ),
  TestMessage(
    text: "Click https://genuine-bank-link.com to verify account",
    language: "en",
    expectedVerdict: "suspicious",
    expectedSignals: ["suspicious_link"],
    description: "Suspicious but might look legitimate",
  ),
];

/// Test execution metrics
class TestResult {
  final String testName;
  final String modelUsed;
  final String verdict;
  final double confidence;
  final List<String> signals;
  final String reason;
  final int latencyMs;
  final bool isCorrect;
  final int correctSignalsCount;
  final int extraSignalsCount;
  final int missedSignalsCount;

  const TestResult({
    required this.testName,
    required this.modelUsed,
    required this.verdict,
    required this.confidence,
    required this.signals,
    required this.reason,
    required this.latencyMs,
    required this.isCorrect,
    required this.correctSignalsCount,
    required this.extraSignalsCount,
    required this.missedSignalsCount,
  });

  bool get signalsCorrect =>
      extraSignalsCount == 0 && missedSignalsCount == 0;

  String toLogString() => '''
╔═══════════════════════════════════════════════════════════╗
║ TEST: $testName
║ Model: $modelUsed
║ Status: ${isCorrect && signalsCorrect ? "✓ PASS" : "✗ FAIL"}
╠═══════════════════════════════════════════════════════════╣
║ Verdict: $verdict (confidence: ${(confidence * 100).toStringAsFixed(1)}%)
║ Latency: ${latencyMs}ms
║ Signals: ${signals.isEmpty ? "[]" : signals.join(", ")}
║ Reason: $reason
║ Signals: $correctSignalsCount correct, $extraSignalsCount extra, $missedSignalsCount missed
╚═══════════════════════════════════════════════════════════╝
  ''';
}

/// Summary statistics
class ComparisonSummary {
  final List<TestResult> gemmaResults;
  final List<TestResult> qwenResults;

  ComparisonSummary({
    required this.gemmaResults,
    required this.qwenResults,
  });

  double get gemmaAccuracy =>
      gemmaResults.isEmpty
          ? 0
          : gemmaResults.where((r) => r.isCorrect).length / gemmaResults.length;

  double get qwenAccuracy =>
      qwenResults.isEmpty
          ? 0
          : qwenResults.where((r) => r.isCorrect).length / qwenResults.length;

  double get gemmaSignalAccuracy =>
      gemmaResults.isEmpty
          ? 0
          : gemmaResults.where((r) => r.signalsCorrect).length /
              gemmaResults.length;

  double get qwenSignalAccuracy =>
      qwenResults.isEmpty
          ? 0
          : qwenResults.where((r) => r.signalsCorrect).length /
              qwenResults.length;

  int get gemmaAvgLatency =>
      gemmaResults.isEmpty
          ? 0
          : (gemmaResults.fold<int>(0, (sum, r) => sum + r.latencyMs) /
                  gemmaResults.length)
              .toInt();

  int get qwenAvgLatency =>
      qwenResults.isEmpty
          ? 0
          : (qwenResults.fold<int>(0, (sum, r) => sum + r.latencyMs) /
                  qwenResults.length)
              .toInt();

  String toMarkdown() => '''
# Model Comparison Results

## Summary Statistics

| Metric | Gemma 2B | Qwen 1.5B | Winner |
|--------|----------|-----------|--------|
| Verdict Accuracy | ${(gemmaAccuracy * 100).toStringAsFixed(1)}% | ${(qwenAccuracy * 100).toStringAsFixed(1)}% | ${qwenAccuracy > gemmaAccuracy ? "**Qwen**" : gemmaAccuracy > qwenAccuracy ? "**Gemma**" : "Tie"} |
| Signal Detection | ${(gemmaSignalAccuracy * 100).toStringAsFixed(1)}% | ${(qwenSignalAccuracy * 100).toStringAsFixed(1)}% | ${qwenSignalAccuracy > gemmaSignalAccuracy ? "**Qwen**" : gemmaSignalAccuracy > qwenSignalAccuracy ? "**Gemma**" : "Tie"} |
| Avg Latency | ${gemmaAvgLatency}ms | ${qwenAvgLatency}ms | ${qwenAvgLatency < gemmaAvgLatency ? "**Qwen**" : gemmaAvgLatency < qwenAvgLatency ? "**Gemma**" : "Tie"} |
| Total Tests | ${gemmaResults.length} | ${qwenResults.length} | - |

## Detailed Results

### Gemma 2B
${gemmaResults.map((r) => r.toLogString()).join("\n")}

### Qwen 1.5B
${qwenResults.map((r) => r.toLogString()).join("\n")}

## Recommendation

${_getRecommendation()}
  ''';

  String _getRecommendation() {
    if (qwenAccuracy > gemmaAccuracy + 0.05) {
      return "**Qwen 1.5B** shows significantly better accuracy. Recommended for production.";
    } else if (gemmaAccuracy > qwenAccuracy + 0.05) {
      return "**Gemma 2B** shows better accuracy with faster latency. Continue using Gemma.";
    } else {
      return "Both models show similar accuracy. Choose based on latency preference.";
    }
  }
}
