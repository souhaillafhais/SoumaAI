"""
Flask API Server for CNN Image Classification
Serves TensorFlow model predictions for fruit/vegetable classification
"""

from flask import Flask, request, jsonify
from flask_cors import CORS
import tensorflow as tf
from PIL import Image
import numpy as np
import io
import os

app = Flask(__name__)
CORS(app)  # Enable CORS for Flutter app

# Global variables
model = None
class_names = []

# 36 Fruit/Vegetable Classes
CLASSES = [
    'Apple', 'Banana', 'Beetroot', 'Bell Pepper', 'Cabbage', 'Capsicum',
    'Carrot', 'Cauliflower', 'Chilli Pepper', 'Corn', 'Cucumber', 'Eggplant',
    'Garlic', 'Ginger', 'Grapes', 'Jalepeno', 'Kiwi', 'Lemon', 'Lettuce',
    'Mango', 'Onion', 'Orange', 'Paprika', 'Pepper', 'Pineapple', 'Pomegranate',
    'Potato', 'Radish', 'Soy Beans', 'Spinach', 'Sweetcorn', 'Sweetpotato',
    'Tomato', 'Turnip', 'Watermelon', 'Cucumber'
]

def load_model():
    """Load the TensorFlow Keras model"""
    global model
    try:
        # Priority order for model location
        possible_paths = [
            os.path.join('backend', 'models', 'CNN-model.keras'),      # Primary location (no space)
            os.path.join('backend', 'models', 'CNN-model .keras'),   # Primary location (with space)
            os.path.join('models', 'CNN-model.keras'),                # Alternative
            os.path.join('models', 'CNN-model .keras'),               # Alternative (with space)
            os.path.join('assets', 'models', 'CNN-model.keras'),      # Fallback
            os.path.join('backend', 'CNN-model.keras'),               # Fallback
            'CNN-model.keras',                                        # Root directory
            'CNN-model .keras',                                       # Root directory (with space)
        ]
        
        model_path = None
        for path in possible_paths:
            if os.path.exists(path):
                model_path = path
                break
        
        if model_path:
            print(f"📂 Loading model from: {model_path}")
            print(f"   Absolute path: {os.path.abspath(model_path)}")
            model = tf.keras.models.load_model(model_path)
            print("✅ Model loaded successfully!")
            print(f"   Model input shape: {model.input_shape}")
            print(f"   Model output shape: {model.output_shape}")
            return True
        else:
            print("❌ Model file not found in any of these locations:")
            for path in possible_paths:
                print(f"   - {path}")
            print("\n💡 Please place CNN-model.keras in backend/models/ directory")
            return False
    except Exception as e:
        print(f"❌ Error loading model: {e}")
        print(f"   Error type: {type(e).__name__}")
        import traceback
        traceback.print_exc()
        return False

def preprocess_image(image_bytes):
    """Preprocess image for model input"""
    try:
        # Open image from bytes
        image = Image.open(io.BytesIO(image_bytes))
        
        # Convert to RGB if needed
        if image.mode != 'RGB':
            image = image.convert('RGB')
        
        # Resize to 224x224 (model input size)
        image = image.resize((224, 224))
        
        # Convert to numpy array and normalize
        img_array = np.array(image) / 255.0
        
        # Add batch dimension
        img_array = np.expand_dims(img_array, axis=0)
        
        return img_array
    except Exception as e:
        print(f"Error preprocessing image: {e}")
        return None

@app.route('/health', methods=['GET'])
def health_check():
    """Check server status"""
    return jsonify({
        'status': 'healthy',
        'model_loaded': model is not None,
        'message': 'CNN API Server is running'
    })

@app.route('/classes', methods=['GET'])
def get_classes():
    """Get available classification classes"""
    return jsonify({
        'classes': CLASSES,
        'count': len(CLASSES)
    })

@app.route('/predict', methods=['POST'])
def predict():
    """Classify uploaded image"""
    try:
        # Check if model is loaded
        if model is None:
            return jsonify({
                'error': 'Model not loaded',
                'message': 'Please ensure CNN-model.keras is in the correct location'
            }), 500
        
        # Check if image is in request
        if 'image' not in request.files:
            return jsonify({
                'error': 'No image provided',
                'message': 'Please send an image file with key "image"'
            }), 400
        
        file = request.files['image']
        
        if file.filename == '':
            return jsonify({
                'error': 'Empty file',
                'message': 'Please select a valid image file'
            }), 400
        
        # Read image bytes
        image_bytes = file.read()
        
        # Preprocess image
        processed_image = preprocess_image(image_bytes)
        
        if processed_image is None:
            return jsonify({
                'error': 'Image processing failed',
                'message': 'Could not process the uploaded image'
            }), 400
        
        # Make prediction
        predictions = model.predict(processed_image, verbose=0)
        
        # Get top prediction
        predicted_index = np.argmax(predictions[0])
        confidence = float(predictions[0][predicted_index])
        predicted_class = CLASSES[predicted_index]
        
        # Get top 3 predictions
        top_3_indices = np.argsort(predictions[0])[-3:][::-1]
        top_3_predictions = [
            {
                'class': CLASSES[idx],
                'confidence': float(predictions[0][idx])
            }
            for idx in top_3_indices
        ]
        
        return jsonify({
            'success': True,
            'prediction': {
                'class': predicted_class,
                'confidence': confidence,
                'index': int(predicted_index)
            },
            'top_3': top_3_predictions
        })
        
    except Exception as e:
        return jsonify({
            'error': 'Prediction failed',
            'message': str(e)
        }), 500

if __name__ == '__main__':
    print("🚀 Starting CNN API Server...")
    print("=" * 50)
    
    # Load model
    if load_model():
        print("\n📡 Server starting on http://0.0.0.0:5000")
        print("📱 Connect from:")
        print("   - Android Emulator: http://10.0.2.2:5000")
        print("   - iOS Simulator: http://localhost:5000")
        print("   - Physical Device: http://[YOUR_IP]:5000")
        print("\n" + "=" * 50)
        
        # Run server
        app.run(host='0.0.0.0', port=5000, debug=True)
    else:
        print("\n❌ Cannot start server without model")
        print("Please place CNN-model.keras in assets/models/ or backend/ directory")

