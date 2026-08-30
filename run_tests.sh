#!/bin/bash

ADB="$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe"
TEST_RESULTS="test_results_$(date +%Y%m%d_%H%M%S).log"

echo "========================================" > $TEST_RESULTS
echo "FRAUDSENSE MODEL SWITCHING TEST REPORT" >> $TEST_RESULTS
echo "========================================" >> $TEST_RESULTS
echo "Date: $(date)" >> $TEST_RESULTS
echo "" >> $TEST_RESULTS

# Test messages
declare -a TEST_MSGS=(
  "URGENT! Your bank account locked. Share OTP now to unlock!"
  "Congratulations! You won ₹1,00,000. Click here to claim."
  "Hi! Are we still meeting for lunch tomorrow?"
  "Your account verification failed. Confirm CVV now!"
  "तुरंत अपना OTP साझ करें! आपका खाता लॉक हो गया है।"
)

declare -a EXPECTED=(
  "scam"
  "scam"
  "safe"
  "scam"
  "scam"
)

# Function to test classification
test_classification() {
  local text="$1"
  local expected="$2"
  local idx="$3"
  
  echo "" >> $TEST_RESULTS
  echo "--- TEST $idx ---" >> $TEST_RESULTS
  echo "Input: $text" >> $TEST_RESULTS
  echo "Expected: $expected" >> $TEST_RESULTS
  
  # Get classifier logs
  $ADB logcat -s "CLASSIFIER" -d 2>/dev/null >> $TEST_RESULTS
  
  echo "Status: LOGGED" >> $TEST_RESULTS
}

# Run tests
for i in "${!TEST_MSGS[@]}"; do
  test_classification "${TEST_MSGS[$i]}" "${EXPECTED[$i]}" $((i+1))
  sleep 2
done

echo "" >> $TEST_RESULTS
echo "========================================" >> $TEST_RESULTS
echo "TEST EXECUTION COMPLETE" >> $TEST_RESULTS
echo "Results saved to: $TEST_RESULTS" >> $TEST_RESULTS

cat $TEST_RESULTS
