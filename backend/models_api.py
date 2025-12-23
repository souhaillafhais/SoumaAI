"""
Flask API Server for AI Models
Supports ANN (classification) and LSTM (stock prediction) using TensorFlow Lite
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
ann_interpreter = None  # ANN model for classification
lstm_interpreter = None  # LSTM model for stock prediction

# 36 Fruit/Vegetable Classes
CLASSES = [
    'Apple', 'Banana', 'Beetroot', 'Bell Pepper', 'Cabbage', 'Capsicum',
    'Carrot', 'Cauliflower', 'Chilli Pepper', 'Corn', 'Cucumber', 'Eggplant',
    'Garlic', 'Ginger', 'Grapes', 'Jalepeno', 'Kiwi', 'Lemon', 'Lettuce',
    'Mango', 'Onion', 'Orange', 'Paprika', 'Pepper', 'Pineapple', 'Pomegranate',
    'Potato', 'Radish', 'Soy Beans', 'Spinach', 'Sweetcorn', 'Sweetpotato',
    'Tomato', 'Turnip', 'Watermelon', 'Cucumber'
]

def load_models():
    """Load TensorFlow Lite models"""
    global ann_interpreter, lstm_interpreter
    
    models_loaded = {'ann': False, 'lstm': False}
    
    # Load ANN model
    ann_paths = [
        os.path.join('backend', 'models', 'ann.tflite'),
        os.path.join('models', 'ann.tflite'),
        'ann.tflite',
    ]
    
    for path in ann_paths:
        if os.path.exists(path):
            try:
                print(f"📂 Loading ANN model from: {path}")
                ann_interpreter = tf.lite.Interpreter(model_path=path)
                ann_interpreter.allocate_tensors()
                input_details = ann_interpreter.get_input_details()
                output_details = ann_interpreter.get_output_details()
                print("✅ ANN model loaded successfully!")
                print(f"   Input shape: {input_details[0]['shape']}")
                print(f"   Output shape: {output_details[0]['shape']}")
                models_loaded['ann'] = True
                break
            except Exception as e:
                print(f"❌ Error loading ANN model: {e}")
    
    # Load LSTM model
    lstm_paths = [
        os.path.join('backend', 'models', 'lstm.tflite'),
        os.path.join('models', 'lstm.tflite'),
        'lstm.tflite',
    ]
    
    for path in lstm_paths:
        if os.path.exists(path):
            try:
                print(f"📂 Loading LSTM model from: {path}")
                lstm_interpreter = tf.lite.Interpreter(model_path=path)
                lstm_interpreter.allocate_tensors()
                input_details = lstm_interpreter.get_input_details()
                output_details = lstm_interpreter.get_output_details()
                print("✅ LSTM model loaded successfully!")
                print(f"   Input shape: {input_details[0]['shape']}")
                print(f"   Output shape: {output_details[0]['shape']}")
                models_loaded['lstm'] = True
                break
            except Exception as e:
                print(f"❌ Error loading LSTM model: {e}")
    
    return models_loaded

def preprocess_image(image_bytes):
    """Preprocess image for ANN model input"""
    try:
        image = Image.open(io.BytesIO(image_bytes))
        if image.mode != 'RGB':
            image = image.convert('RGB')
        image = image.resize((224, 224))
        img_array = np.array(image) / 255.0
        img_array = np.expand_dims(img_array, axis=0).astype(np.float32)
        return img_array
    except Exception as e:
        print(f"Error preprocessing image: {e}")
        return None

@app.route('/health', methods=['GET'])
def health_check():
    """Check server status"""
    return jsonify({
        'status': 'healthy',
        'ann_loaded': ann_interpreter is not None,
        'lstm_loaded': lstm_interpreter is not None,
        'message': 'Souma AI API Server is running'
    })

@app.route('/classes', methods=['GET'])
def get_classes():
    """Get available classification classes"""
    return jsonify({
        'classes': CLASSES,
        'count': len(CLASSES)
    })

@app.route('/predict/classification', methods=['POST'])
def predict_classification():
    """Classify uploaded image using ANN model"""
    try:
        if ann_interpreter is None:
            return jsonify({
                'error': 'ANN model not loaded',
                'message': 'Please ensure ann.tflite is in backend/models/'
            }), 500
        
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
        
        image_bytes = file.read()
        processed_image = preprocess_image(image_bytes)
        
        if processed_image is None:
            return jsonify({
                'error': 'Image processing failed',
                'message': 'Could not process the uploaded image'
            }), 400
        
        # Run inference with ANN model
        input_details = ann_interpreter.get_input_details()
        output_details = ann_interpreter.get_output_details()
        
        ann_interpreter.set_tensor(input_details[0]['index'], processed_image)
        ann_interpreter.invoke()
        predictions = ann_interpreter.get_tensor(output_details[0]['index'])
        predictions = predictions[0]  # Remove batch dimension
        
        # Get top prediction
        predicted_index = np.argmax(predictions)
        confidence = float(predictions[predicted_index])
        predicted_class = CLASSES[predicted_index]
        
        # Get top 3 predictions
        top_3_indices = np.argsort(predictions)[-3:][::-1]
        top_3_predictions = [
            {
                'class': CLASSES[idx],
                'confidence': float(predictions[idx])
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

@app.route('/predict/stock', methods=['POST'])
def predict_stock():
    """Predict stock using LSTM model"""
    try:
        if lstm_interpreter is None:
            return jsonify({
                'error': 'LSTM model not loaded',
                'message': 'Please ensure lstm.tflite is in backend/models/'
            }), 500
        
        data = request.get_json()
        if not data or 'sequence' not in data:
            return jsonify({
                'error': 'Invalid input',
                'message': 'Please provide a "sequence" array with historical stock data'
            }), 400
        
        sequence = np.array(data['sequence'], dtype=np.float32)
        
        # Reshape sequence for LSTM input (assuming sequence_length, features)
        # Adjust based on your LSTM model's expected input shape
        input_details = lstm_interpreter.get_input_details()
        expected_shape = input_details[0]['shape']
        
        # Reshape sequence to match expected input
        if len(sequence.shape) == 1:
            sequence = sequence.reshape((1, -1, 1))  # (batch, timesteps, features)
        elif len(sequence.shape) == 2:
            sequence = sequence.reshape((1, sequence.shape[0], sequence.shape[1]))
        
        # Ensure correct shape
        if sequence.shape != tuple(expected_shape):
            # Try to pad or reshape
            if sequence.shape[1] < expected_shape[1]:
                # Pad with last value
                padding = np.tile(sequence[:, -1:, :], (1, expected_shape[1] - sequence.shape[1], 1))
                sequence = np.concatenate([sequence, padding], axis=1)
            elif sequence.shape[1] > expected_shape[1]:
                # Take last N values
                sequence = sequence[:, -expected_shape[1]:, :]
        
        # Run inference
        output_details = lstm_interpreter.get_output_details()
        lstm_interpreter.set_tensor(input_details[0]['index'], sequence.astype(input_details[0]['dtype']))
        lstm_interpreter.invoke()
        prediction = lstm_interpreter.get_tensor(output_details[0]['index'])
        
        return jsonify({
            'success': True,
            'prediction': {
                'value': float(prediction[0][0]) if len(prediction.shape) > 1 else float(prediction[0]),
                'unit': data.get('unit', 'units')
            }
        })
        
    except Exception as e:
        import traceback
        traceback.print_exc()
        return jsonify({
            'error': 'Prediction failed',
            'message': str(e)
        }), 500

if __name__ == '__main__':
    print("🚀 Starting Souma AI API Server...")
    print("=" * 50)
    
    models_loaded = load_models()
    
    if models_loaded['ann'] or models_loaded['lstm']:
        print("\n📡 Server starting on http://0.0.0.0:5000")
        print("📱 Connect from:")
        print("   - Android Emulator: http://10.0.2.2:5000")
        print("   - iOS Simulator: http://localhost:5000")
        print("   - Physical Device: http://[YOUR_IP]:5000")
        print("\n" + "=" * 50)
        print("✅ Ready to accept predictions!")
        print("=" * 50)
        
        app.run(host='0.0.0.0', port=5000, debug=True)
    else:
        print("\n❌ Cannot start server without models")
        print("Please place ann.tflite and/or lstm.tflite in backend/models/ directory")

