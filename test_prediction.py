"""
Test currency detection model with your own images
Enhanced version with better error handling and output
"""

import os
import json
import numpy as np
import tensorflow as tf
from PIL import Image
import sys
import glob

print("=" * 60)
print("CURRENCY DETECTION - MANUAL TEST")
print("=" * 60)

# ============================================
# CONFIGURATION
# ============================================

TFLITE_MODEL_PATH = 'currency_model.tflite'
LABELS_JSON_PATH = 'labels.json'
IMG_SIZE = 224

# ============================================
# FILE CHECKS
# ============================================

print("\n[STEP 1/4] Checking files...")

if not os.path.exists(TFLITE_MODEL_PATH):
    print(f"❌ ERROR: {TFLITE_MODEL_PATH} not found!")
    print("   Run 'python convert_to_tflite.py' first")
    sys.exit(1)

if not os.path.exists(LABELS_JSON_PATH):
    print(f"❌ ERROR: {LABELS_JSON_PATH} not found!")
    print("   Run 'python train_model.py' first")
    sys.exit(1)

print("✅ All required files found")

# ============================================
# LOAD MODEL & LABELS
# ============================================

print("\n[STEP 2/4] Loading model and labels...")

try:
    interpreter = tf.lite.Interpreter(model_path=TFLITE_MODEL_PATH)
    interpreter.allocate_tensors()
    
    input_details = interpreter.get_input_details()
    output_details = interpreter.get_output_details()
    
    with open(LABELS_JSON_PATH, 'r') as f:
        labels_dict = json.load(f)
        labels = [labels_dict[str(i)] for i in range(len(labels_dict))]
    
    print("✅ Model loaded successfully")
    print(f"✅ Classes: {labels}")
    print(f"   Input shape: {input_details[0]['shape']}")
    print(f"   Output shape: {output_details[0]['shape']}")
    
except Exception as e:
    print(f"❌ Error loading model: {e}")
    sys.exit(1)

# ============================================
# PREPROCESSING
# ============================================

def preprocess_image(image_path):
    """
    Preprocess image for MobileNetV2
    CRITICAL: Must match training preprocessing
    """
    # Load and convert to RGB
    img = Image.open(image_path).convert('RGB')
    
    # Resize to 224x224
    img = img.resize((IMG_SIZE, IMG_SIZE), Image.BILINEAR)
    
    # Convert to numpy array
    img_array = np.array(img, dtype=np.float32)
    
    # MobileNetV2 preprocessing: [0, 255] → [-1, 1]
    img_array = (img_array / 127.5) - 1.0
    
    # Add batch dimension
    img_array = np.expand_dims(img_array, axis=0)
    
    return img_array

# ============================================
# PREDICTION
# ============================================

def predict_currency(image_path):
    """Run prediction on image"""
    
    # Preprocess
    input_data = preprocess_image(image_path)
    
    # Run inference
    interpreter.set_tensor(input_details[0]['index'], input_data)
    interpreter.invoke()
    output_data = interpreter.get_tensor(output_details[0]['index'])[0]
    
    # Get results
    predicted_idx = np.argmax(output_data)
    predicted_label = labels[predicted_idx]
    confidence = output_data[predicted_idx]
    
    return predicted_label, confidence, output_data

def display_results(image_path, label, confidence, all_probs):
    """Display formatted prediction results"""
    
    print("\n" + "=" * 60)
    print("📊 PREDICTION RESULTS")
    print("=" * 60)
    print(f"\n📷 Image: {os.path.basename(image_path)}")
    print(f"🎯 Predicted Currency: ₹{label}")
    print(f"📈 Confidence: {confidence*100:.2f}%")
    
    # Status indicator
    if confidence >= 0.90:
        print("✅ Status: VERY CONFIDENT")
    elif confidence >= 0.70:
        print("✅ Status: CONFIDENT")
    elif confidence >= 0.50:
        print("⚠️  Status: UNCERTAIN (consider retaking)")
    else:
        print("❌ Status: LOW CONFIDENCE (retake required)")
    
    # Show all predictions
    print("\n📋 All Predictions:")
    sorted_indices = np.argsort(all_probs)[::-1]
    
    for idx in sorted_indices:
        curr_label = labels[idx]
        prob = all_probs[idx]
        
        # Visual bar
        bar_length = int(prob * 40)
        bar = "█" * bar_length
        
        # Highlight if predicted
        marker = "👉 " if idx == sorted_indices[0] else "   "
        
        print(f"{marker}₹{curr_label:4s}: {prob*100:6.2f}% {bar}")
    
    print("=" * 60)

# ============================================
# COMMAND LINE ARGUMENT MODE
# ============================================

if len(sys.argv) > 1:
    print("\n[STEP 3/4] Command-line mode activated")
    
    image_path = sys.argv[1].strip('"').strip("'")
    
    if not os.path.exists(image_path):
        print(f"❌ File not found: {image_path}")
        print("   Check the path and try again")
        sys.exit(1)
    
    if not image_path.lower().endswith(('.jpg', '.jpeg', '.png', '.bmp')):
        print("❌ Not an image file!")
        print("   Supported formats: .jpg, .jpeg, .png, .bmp")
        sys.exit(1)
    
    try:
        print(f"\n🔄 Processing: {os.path.basename(image_path)}")
        label, conf, probs = predict_currency(image_path)
        display_results(image_path, label, conf, probs)
        
    except Exception as e:
        print(f"\n❌ Error processing image: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
    
    sys.exit(0)

# ============================================
# INTERACTIVE MODE
# ============================================

print("\n[STEP 3/4] Interactive testing mode")
print("\n" + "=" * 60)
print("HOW TO USE:")
print("1. Type image path (or drag & drop)")
print("2. Press Enter to predict")
print("3. Type 'batch' to test multiple images")
print("4. Type 'quit' to exit")
print("=" * 60)

while True:
    print("\n" + "-" * 60)
    user_input = input("\n📷 Enter command or image path: ").strip()
    
    # Exit command
    if user_input.lower() in ['quit', 'q', 'exit']:
        print("\n👋 Goodbye!")
        break
    
    # Batch test command
    if user_input.lower() == 'batch':
        folder_path = input("\n📁 Enter folder path: ").strip().strip('"').strip("'")
        
        if not os.path.exists(folder_path):
            print("❌ Folder not found!")
            continue
        
        # Find all images
        image_files = []
        for ext in ['*.jpg', '*.jpeg', '*.png', '*.bmp']:
            image_files.extend(glob.glob(os.path.join(folder_path, ext)))
            image_files.extend(glob.glob(os.path.join(folder_path, ext.upper())))
        
        if not image_files:
            print("❌ No images found in folder!")
            continue
        
        print(f"\n🔄 Found {len(image_files)} images. Processing...\n")
        
        results = []
        for img_path in image_files:
            try:
                label, conf, _ = predict_currency(img_path)
                results.append((os.path.basename(img_path), label, conf))
                
                status = "✅" if conf >= 0.70 else "⚠️"
                print(f"{status} {os.path.basename(img_path):30s} → ₹{label:4s} ({conf*100:.1f}%)")
                
            except Exception as e:
                print(f"❌ {os.path.basename(img_path):30s} → ERROR: {e}")
        
        # Summary
        if results:
            print("\n" + "=" * 60)
            print("BATCH TEST SUMMARY")
            print("=" * 60)
            print(f"Total images: {len(image_files)}")
            confident = sum(1 for _, _, c in results if c >= 0.70)
            print(f"Confident predictions (≥70%): {confident}/{len(results)}")
            print(f"Success rate: {confident/len(results)*100:.1f}%")
            print("=" * 60)
        
        continue
    
    # Single image test
    image_path = user_input.strip('"').strip("'")
    
    if not os.path.exists(image_path):
        print("❌ File not found!")
        print("   Tip: You can drag & drop the file into this window")
        continue
    
    if not image_path.lower().endswith(('.jpg', '.jpeg', '.png', '.bmp')):
        print("❌ Not an image file!")
        print("   Supported: .jpg, .jpeg, .png, .bmp")
        continue
    
    try:
        print("\n🔄 Processing image...")
        label, conf, probs = predict_currency(image_path)
        display_results(image_path, label, conf, probs)
        
    except Exception as e:
        print(f"\n❌ Error: {e}")
        print("   Make sure the image is not corrupted")

# ============================================
# FINAL TIPS
# ============================================

print("\n[STEP 4/4] Session complete")
print("\n" + "=" * 60)
print("💡 TIPS FOR BETTER PREDICTIONS:")
print("=" * 60)
print("✓ Use good lighting (not too bright/dark)")
print("✓ Keep note flat and visible")
print("✓ Avoid shadows and reflections")
print("✓ Capture entire note if possible")
print("✓ Keep camera steady")
print("\n🚀 If predictions look good, integrate with Flutter!")
print("=" * 60)