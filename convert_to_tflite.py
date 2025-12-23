"""
Convert Keras model to TFLite for Flutter
Simple version - Just run this after training
"""

import os
import tensorflow as tf
import numpy as np

print("=" * 60)
print("TFLITE CONVERSION SCRIPT")
print("=" * 60)

# ============================================
# CONFIGURATION
# ============================================

MODEL_PATH = 'currency_model.h5'
TFLITE_MODEL_PATH = 'currency_model.tflite'

# Check if model exists
if not os.path.exists(MODEL_PATH):
    print(f"\n❌ ERROR: Model file '{MODEL_PATH}' not found!")
    print("Please run 'python train_model.py' first")
    exit(1)

# ============================================
# 1. LOAD MODEL
# ============================================

print("\n[STEP 1/3] Loading trained model...")
model = tf.keras.models.load_model(MODEL_PATH)
print("✅ Model loaded successfully")

# ============================================
# 2. CONVERT TO TFLITE
# ============================================

print("\n[STEP 2/3] Converting to TFLite...")

# Create converter
converter = tf.lite.TFLiteConverter.from_keras_model(model)

# Enable optimization
converter.optimizations = [tf.lite.Optimize.DEFAULT]

# Convert
tflite_model = converter.convert()

# Save
with open(TFLITE_MODEL_PATH, 'wb') as f:
    f.write(tflite_model)

model_size_mb = len(tflite_model) / 1024 / 1024
print(f"✅ TFLite model saved: {TFLITE_MODEL_PATH}")
print(f"   Size: {model_size_mb:.2f} MB")

# ============================================
# 3. TEST TFLITE MODEL
# ============================================

print("\n[STEP 3/3] Testing TFLite model...")

# Load interpreter
interpreter = tf.lite.Interpreter(model_path=TFLITE_MODEL_PATH)
interpreter.allocate_tensors()

# Get input/output details
input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

print("\n📋 Model Details:")
print(f"   Input shape: {input_details[0]['shape']}")
print(f"   Input type: {input_details[0]['dtype']}")
print(f"   Output shape: {output_details[0]['shape']}")
print(f"   Output type: {output_details[0]['dtype']}")

# Test with random image
print("\n🧪 Running test inference...")
test_image = np.random.rand(1, 224, 224, 3).astype(np.float32)
test_image = (test_image * 255 / 127.5) - 1.0  # MobileNetV2 preprocessing

interpreter.set_tensor(input_details[0]['index'], test_image)
interpreter.invoke()
output = interpreter.get_tensor(output_details[0]['index'])

print(f"✅ Test inference successful!")
print(f"   Output shape: {output.shape}")
print(f"   Output sum: {output.sum():.3f} (should be ~1.0)")

# ============================================
# SUMMARY
# ============================================

print("\n" + "=" * 60)
print("✅ CONVERSION COMPLETE!")
print("=" * 60)

print("\n📦 Generated File:")
print(f"   {TFLITE_MODEL_PATH} ({model_size_mb:.2f} MB)")

print("\n📱 For Flutter Integration:")
print("   1. Copy these files to Flutter project:")
print(f"      - {TFLITE_MODEL_PATH} → assets/models/")
print("      - labels.json → assets/models/")
print("\n   2. Update pubspec.yaml:")
print("      flutter:")
print("        assets:")
print("          - assets/models/currency_model.tflite")
print("          - assets/models/labels.json")
print("\n   3. Install dependencies:")
print("      tflite_flutter: ^0.10.4")
print("      image: ^4.0.17")

print("\n⚠️ CRITICAL: Preprocessing in Flutter MUST be:")
print("   (pixel_value / 127.5) - 1.0")

print("\n🎯 Next: Run 'python test_prediction.py' to test manually")
print("=" * 60)