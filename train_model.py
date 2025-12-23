"""
Indian Currency Detection Model Training
Simple version for students - Run this in VS Code
"""

import os
import json
import numpy as np
import tensorflow as tf
from tensorflow import keras
from tensorflow.keras import layers
from tensorflow.keras.preprocessing.image import ImageDataGenerator
from tensorflow.keras.applications import MobileNetV2
from tensorflow.keras.callbacks import EarlyStopping, ReduceLROnPlateau, ModelCheckpoint
import matplotlib.pyplot as plt

print("=" * 60)
print("INDIAN CURRENCY DETECTION - TRAINING SCRIPT")
print("=" * 60)

# ============================================
# STEP 1: CONFIGURATION
# ============================================

print("\n[STEP 1/7] Loading configuration...")

DATASET_PATH = 'dataset'
MODEL_SAVE_PATH = 'currency_model.h5'
LABELS_JSON_PATH = 'labels.json'

IMG_SIZE = 224
BATCH_SIZE = 16
EPOCHS = 50
LEARNING_RATE = 0.0001
VALIDATION_SPLIT = 0.2

# Check if dataset exists
if not os.path.exists(DATASET_PATH):
    print(f"❌ ERROR: Dataset folder '{DATASET_PATH}' not found!")
    print("Please create the dataset folder with subfolders: 10, 20, 50, 100, 200, 500, 2000")
    exit(1)

# Count images per class
print("\n📊 Dataset Statistics:")
class_folders = ['10', '20', '50', '100', '200', '500', '2000']
total_images = 0

for folder in class_folders:
    folder_path = os.path.join(DATASET_PATH, folder)
    if os.path.exists(folder_path):
        count = len([f for f in os.listdir(folder_path) 
                    if f.lower().endswith(('.jpg', '.jpeg', '.png'))])
        print(f"   ₹{folder}: {count} images")
        total_images += count
    else:
        print(f"   ₹{folder}: ⚠️ Folder not found!")

print(f"\n   Total: {total_images} images")

if total_images < 70:  # At least 10 per class
    print("\n⚠️ WARNING: You have very few images!")
    print("   Recommended: At least 50 images per currency denomination")
    print("   Current total: {total_images} images")
    response = input("\nContinue anyway? (yes/no): ")
    if response.lower() != 'yes':
        exit(0)

print("✅ Configuration loaded successfully")

# ============================================
# STEP 2: DATA PREPROCESSING
# ============================================

print("\n[STEP 2/7] Setting up data preprocessing...")

def mobilenet_preprocessing(x):
    """MobileNetV2 preprocessing: [0, 255] → [-1, 1]"""
    return (x / 127.5) - 1.0

# Training data with augmentation
train_datagen = ImageDataGenerator(
    preprocessing_function=mobilenet_preprocessing,
    rotation_range=30,
    width_shift_range=0.2,
    height_shift_range=0.2,
    shear_range=0.2,
    zoom_range=0.3,
    brightness_range=[0.6, 1.4],
    horizontal_flip=True,
    fill_mode='nearest',
    validation_split=VALIDATION_SPLIT
)

# Validation data (no augmentation)
val_datagen = ImageDataGenerator(
    preprocessing_function=mobilenet_preprocessing,
    validation_split=VALIDATION_SPLIT
)

# Load training data
print("\n📂 Loading training data...")
train_generator = train_datagen.flow_from_directory(
    DATASET_PATH,
    target_size=(IMG_SIZE, IMG_SIZE),
    batch_size=BATCH_SIZE,
    class_mode='categorical',
    subset='training',
    shuffle=True,
    seed=42
)

# Load validation data
print("📂 Loading validation data...")
val_generator = val_datagen.flow_from_directory(
    DATASET_PATH,
    target_size=(IMG_SIZE, IMG_SIZE),
    batch_size=BATCH_SIZE,
    class_mode='categorical',
    subset='validation',
    shuffle=False,
    seed=42
)

print(f"\n✅ Data loaded:")
print(f"   Training samples: {train_generator.samples}")
print(f"   Validation samples: {val_generator.samples}")
print(f"   Classes: {list(train_generator.class_indices.keys())}")

# Save labels for Flutter
labels_dict = {str(v): k for k, v in train_generator.class_indices.items()}
with open(LABELS_JSON_PATH, 'w') as f:
    json.dump(labels_dict, f, indent=2)
print(f"✅ Labels saved to '{LABELS_JSON_PATH}'")

# ============================================
# STEP 3: BUILD MODEL
# ============================================

print("\n[STEP 3/7] Building MobileNetV2 model...")

# Load pre-trained MobileNetV2
base_model = MobileNetV2(
    input_shape=(IMG_SIZE, IMG_SIZE, 3),
    include_top=False,
    weights='imagenet'
)

# Freeze early layers
for layer in base_model.layers[:-30]:
    layer.trainable = False

print(f"   Total layers: {len(base_model.layers)}")
print(f"   Trainable layers: {sum([1 for l in base_model.layers if l.trainable])}")

# Build complete model
model = keras.Sequential([
    base_model,
    layers.GlobalAveragePooling2D(),
    layers.Dropout(0.5),
    layers.Dense(128, activation='relu'),
    layers.Dropout(0.3),
    layers.Dense(len(class_folders), activation='softmax')
])

# Compile
model.compile(
    optimizer=keras.optimizers.Adam(learning_rate=LEARNING_RATE),
    loss='categorical_crossentropy',
    metrics=['accuracy']
)

print("✅ Model built successfully")

# ============================================
# STEP 4: SETUP CALLBACKS
# ============================================

print("\n[STEP 4/7] Setting up training callbacks...")

callbacks = [
    EarlyStopping(
        monitor='val_loss',
        patience=10,
        restore_best_weights=True,
        verbose=1
    ),
    ReduceLROnPlateau(
        monitor='val_loss',
        factor=0.5,
        patience=5,
        min_lr=1e-7,
        verbose=1
    ),
    ModelCheckpoint(
        MODEL_SAVE_PATH,
        monitor='val_accuracy',
        save_best_only=True,
        verbose=1
    )
]

print("✅ Callbacks configured")

# ============================================
# STEP 5: TRAIN MODEL
# ============================================

print("\n[STEP 5/7] Starting training...")
print("=" * 60)
print("This will take 10-30 minutes depending on your computer")
print("Watch the 'val_accuracy' - it should increase over time")
print("=" * 60)

history = model.fit(
    train_generator,
    validation_data=val_generator,
    epochs=EPOCHS,
    callbacks=callbacks,
    verbose=1
)

print("\n✅ Training completed!")

# ============================================
# STEP 6: EVALUATE MODEL
# ============================================

print("\n[STEP 6/7] Evaluating model...")

val_loss, val_acc = model.evaluate(val_generator, verbose=0)

print(f"\n📊 Final Results:")
print(f"   Validation Loss: {val_loss:.4f}")
print(f"   Validation Accuracy: {val_acc*100:.2f}%")

if val_acc >= 0.90:
    print("   ✅ EXCELLENT! Model is ready for production")
elif val_acc >= 0.80:
    print("   ✅ GOOD! Model should work well")
elif val_acc >= 0.70:
    print("   ⚠️ ACCEPTABLE! Consider adding more images")
else:
    print("   ❌ POOR! Need more/better images or longer training")

# ============================================
# STEP 7: SAVE VISUALIZATIONS
# ============================================

print("\n[STEP 7/7] Creating training visualizations...")

plt.figure(figsize=(12, 4))

# Accuracy plot
plt.subplot(1, 2, 1)
plt.plot(history.history['accuracy'], label='Training Accuracy', linewidth=2)
plt.plot(history.history['val_accuracy'], label='Validation Accuracy', linewidth=2)
plt.title('Model Accuracy Over Time', fontsize=14, fontweight='bold')
plt.xlabel('Epoch')
plt.ylabel('Accuracy')
plt.legend()
plt.grid(True, alpha=0.3)

# Loss plot
plt.subplot(1, 2, 2)
plt.plot(history.history['loss'], label='Training Loss', linewidth=2)
plt.plot(history.history['val_loss'], label='Validation Loss', linewidth=2)
plt.title('Model Loss Over Time', fontsize=14, fontweight='bold')
plt.xlabel('Epoch')
plt.ylabel('Loss')
plt.legend()
plt.grid(True, alpha=0.3)

plt.tight_layout()
plt.savefig('training_history.png', dpi=300, bbox_inches='tight')
print("✅ Training plot saved as 'training_history.png'")

# ============================================
# SUMMARY
# ============================================

print("\n" + "=" * 60)
print("✅ TRAINING COMPLETE!")
print("=" * 60)

print("\n📦 Generated Files:")
print(f"   1. {MODEL_SAVE_PATH} - Trained model")
print(f"   2. {LABELS_JSON_PATH} - Class labels")
print(f"   3. training_history.png - Training visualization")

print("\n🎯 Next Steps:")
print("   1. Run: python convert_to_tflite.py")
print("   2. Run: python test_prediction.py (to test manually)")
print("   3. Copy .tflite and labels.json to Flutter app")

print("\n" + "=" * 60)