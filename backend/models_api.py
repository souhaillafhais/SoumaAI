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
import pandas as pd

app = Flask(__name__)
CORS(app)  # Enable CORS for Flutter app

# Global variables
keras_model = None        # Keras model for classification (CNN-model.keras)
ann_interpreter = None    # ANN model for classification (fallback TFLite)
lstm_interpreter = None   # LSTM model for stock prediction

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
    """Load models: prefer Keras CNN-model.keras for classification, fallback to ann.tflite; load lstm.tflite."""
    global keras_model, ann_interpreter, lstm_interpreter
    
    models_loaded = {'keras': False, 'ann': False, 'lstm': False}
    
    # 1) Load Keras CNN model
    keras_paths = [
        os.path.join('backend', 'models', 'CNN-model.keras'),
        os.path.join('backend', 'models', 'CNN-model .keras'),  # with space
        os.path.join('models', 'CNN-model.keras'),
        'CNN-model.keras',
    ]
    for path in keras_paths:
        if os.path.exists(path):
            try:
                print(f"📂 Loading Keras CNN model from: {path}")
                keras_model = tf.keras.models.load_model(path)
                print("✅ Keras CNN model loaded successfully!")
                print(f"   Model input shape: {keras_model.input_shape}")
                print(f"   Model output shape: {keras_model.output_shape}")
                models_loaded['keras'] = True
                break
            except Exception as e:
                print(f"❌ Error loading Keras model: {e}")
    
    # 2) Load ANN TFLite model (independent from Keras)
    ann_paths = [
        os.path.join('backend', 'models', 'ann.tflite'),
        os.path.join('models', 'ann.tflite'),
        'ann.tflite',
    ]
    for path in ann_paths:
        if os.path.exists(path):
            try:
                print(f"📂 Loading ANN TFLite model from: {path}")
                ann_interpreter = tf.lite.Interpreter(model_path=path)
                ann_interpreter.allocate_tensors()
                input_details = ann_interpreter.get_input_details()
                output_details = ann_interpreter.get_output_details()
                print("✅ ANN TFLite model loaded successfully!")
                print(f"   Input shape: {input_details[0]['shape']}")
                print(f"   Output shape: {output_details[0]['shape']}")
                models_loaded['ann'] = True
                break
            except Exception as e:
                print(f"❌ Error loading ANN TFLite model: {e}")
    
    # 3) Load LSTM model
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

def preprocess_image_for_shape(image_bytes, shape, dtype):
    """Preprocess image based on expected input shape (keras or tflite)."""
    try:
        image = Image.open(io.BytesIO(image_bytes))

        # Expected shape: [batch, height, width, channels]
        if len(shape) == 4:
            _, h, w, c = shape
        elif len(shape) == 3:
            # Some models may omit batch dim
            h, w, c = shape
        else:
            h, w, c = 224, 224, 3  # fallback

        # Convert channels
        if c == 1:
            image = image.convert('L')
        else:
            if image.mode != 'RGB':
                image = image.convert('RGB')

        # Resize to expected size
        image = image.resize((w, h))

        img_array = np.array(image)

        # Normalize if float32
        if dtype == np.float32:
            img_array = img_array / 255.0

        # If single channel expected, ensure shape matches
        if c == 1 and len(img_array.shape) == 2:
            img_array = np.expand_dims(img_array, axis=-1)

        # Add batch dimension and cast
        img_array = np.expand_dims(img_array, axis=0).astype(dtype)
        return img_array
    except Exception as e:
        print(f"Error preprocessing image: {e}")
        return None

@app.route('/health', methods=['GET'])
def health_check():
    """Check server status"""
    return jsonify({
        'status': 'healthy',
        'keras_loaded': keras_model is not None,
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

@app.route('/predict/keras', methods=['POST'])
def predict_keras():
    """Classify uploaded image using Keras CNN model (CNN-model.keras)."""
    try:
        if keras_model is None:
            return jsonify({
                'error': 'Keras CNN model not loaded',
                'message': 'Please place CNN-model.keras in backend/models/'
            }), 500
        
        if 'image' not in request.files:
            return jsonify({
                'error': 'No image provided',
                'message': 'Please send an image file with key \"image\"'
            }), 400
        
        file = request.files['image']
        if file.filename == '':
            return jsonify({
                'error': 'Empty file',
                'message': 'Please select a valid image file'
            }), 400
        
        image_bytes = file.read()
        input_shape = keras_model.input_shape  # (None, h, w, c)
        dtype = np.float32
        processed_image = preprocess_image_for_shape(image_bytes, input_shape, dtype)
        if processed_image is None:
            return jsonify({
                'error': 'Image processing failed',
                'message': 'Could not process the uploaded image'
            }), 400
        
        predictions = keras_model.predict(processed_image, verbose=0)[0]
        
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
            'top_3': top_3_predictions,
            'model_used': 'keras'
        })
        
    except Exception as e:
        return jsonify({
            'error': 'Prediction failed',
            'message': str(e)
        }), 500

@app.route('/predict/ann', methods=['POST'])
def predict_ann():
    """Classify uploaded image using ANN TFLite model (ann.tflite)."""
    try:
        if ann_interpreter is None:
            return jsonify({
                'error': 'ANN TFLite model not loaded',
                'message': 'Please place ann.tflite in backend/models/'
            }), 500
        
        if 'image' not in request.files:
            return jsonify({
                'error': 'No image provided',
                'message': 'Please send an image file with key \"image\"'
            }), 400
        
        file = request.files['image']
        if file.filename == '':
            return jsonify({
                'error': 'Empty file',
                'message': 'Please select a valid image file'
            }), 400
        
        image_bytes = file.read()
        input_details = ann_interpreter.get_input_details()
        output_details = ann_interpreter.get_output_details()
        processed_image = preprocess_image_for_shape(
            image_bytes,
            input_details[0]['shape'],
            input_details[0]['dtype']
        )
        if processed_image is None:
            return jsonify({
                'error': 'Image processing failed',
                'message': 'Could not process the uploaded image'
            }), 400
        
        ann_interpreter.set_tensor(input_details[0]['index'], processed_image)
        ann_interpreter.invoke()
        predictions = ann_interpreter.get_tensor(output_details[0]['index'])[0]
        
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
            'top_3': top_3_predictions,
            'model_used': 'tflite'
        })
        
    except Exception as e:
        return jsonify({
            'error': 'Prediction failed',
            'message': str(e)
        }), 500

@app.route('/predict/classification', methods=['POST'])
def predict_classification():
    """Classify uploaded image using Keras CNN model (preferred) or ANN TFLite fallback (for backward compatibility)."""
    try:
        # Choose model: prefer Keras CNN
        use_keras = keras_model is not None
        if not use_keras and ann_interpreter is None:
            return jsonify({
                'error': 'No classification model loaded',
                'message': 'Place CNN-model.keras (preferred) or ann.tflite in backend/models/'
            }), 500
        
        if 'image' not in request.files:
            return jsonify({
                'error': 'No image provided',
                'message': 'Please send an image file with key \"image\"'
            }), 400
        
        file = request.files['image']
        if file.filename == '':
            return jsonify({
                'error': 'Empty file',
                'message': 'Please select a valid image file'
            }), 400
        
        image_bytes = file.read()

        if use_keras:
            input_shape = keras_model.input_shape  # (None, h, w, c)
            dtype = np.float32
            processed_image = preprocess_image_for_shape(image_bytes, input_shape, dtype)
            if processed_image is None:
                return jsonify({
                    'error': 'Image processing failed',
                    'message': 'Could not process the uploaded image'
                }), 400
            predictions = keras_model.predict(processed_image, verbose=0)[0]
        else:
            input_details = ann_interpreter.get_input_details()
            output_details = ann_interpreter.get_output_details()
            processed_image = preprocess_image_for_shape(
                image_bytes,
                input_details[0]['shape'],
                input_details[0]['dtype']
            )
            if processed_image is None:
                return jsonify({
                    'error': 'Image processing failed',
                    'message': 'Could not process the uploaded image'
                }), 400
            ann_interpreter.set_tensor(input_details[0]['index'], processed_image)
            ann_interpreter.invoke()
            predictions = ann_interpreter.get_tensor(output_details[0]['index'])[0]
        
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
            'top_3': top_3_predictions,
            'model_used': 'keras' if use_keras else 'tflite'
        })
        
    except Exception as e:
        return jsonify({
            'error': 'Prediction failed',
            'message': str(e)
        }), 500

@app.route('/predict/stock', methods=['POST'])
def predict_stock():
    """Predict stock using LSTM model - accepts JSON sequence (backward compatibility)"""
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
            },
            'model_used': 'lstm'
        })
        
    except Exception as e:
        import traceback
        traceback.print_exc()
        return jsonify({
            'error': 'Prediction failed',
            'message': str(e)
        }), 500

@app.route('/predict/stock/file', methods=['POST'])
def predict_stock_from_file():
    """Predict stock prices for next 60 days from Excel/CSV file (last 60 days)"""
    try:
        if lstm_interpreter is None:
            return jsonify({
                'error': 'LSTM model not loaded',
                'message': 'Please ensure lstm.tflite is in backend/models/'
            }), 500
        
        if 'file' not in request.files:
            return jsonify({
                'error': 'No file provided',
                'message': 'Please send an Excel (.xlsx, .xls) or CSV file with key "file"'
            }), 400
        
        file = request.files['file']
        if file.filename == '':
            return jsonify({
                'error': 'Empty file',
                'message': 'Please select a valid file'
            }), 400
        
        # Read file based on extension
        filename = file.filename.lower()
        file_bytes = file.read()
        
        try:
            if filename.endswith('.csv'):
                # Read CSV
                df = pd.read_csv(io.BytesIO(file_bytes))
            elif filename.endswith(('.xlsx', '.xls')):
                # Read Excel
                df = pd.read_excel(io.BytesIO(file_bytes))
            else:
                return jsonify({
                    'error': 'Unsupported file format',
                    'message': 'Please provide a CSV or Excel file (.csv, .xlsx, .xls)'
                }), 400
        except Exception as e:
            return jsonify({
                'error': 'File reading failed',
                'message': f'Could not read file: {str(e)}'
            }), 400
        
        # Assume first numeric column contains prices
        # Or look for common column names
        price_column = None
        for col in df.columns:
            col_lower = str(col).lower()
            if any(keyword in col_lower for keyword in ['price', 'prix', 'close', 'closing', 'value', 'valeur']):
                price_column = col
                break
        
        if price_column is None:
            # Use first numeric column
            numeric_cols = df.select_dtypes(include=[np.number]).columns
            if len(numeric_cols) == 0:
                return jsonify({
                    'error': 'No numeric data found',
                    'message': 'File must contain at least one numeric column with price data'
                }), 400
            price_column = numeric_cols[0]
        
        # Get last 60 days
        prices = df[price_column].dropna().values
        if len(prices) < 60:
            return jsonify({
                'error': 'Insufficient data',
                'message': f'File must contain at least 60 days of data. Found: {len(prices)} days'
            }), 400
        
        # Take last 60 days
        last_60_days = prices[-60:].astype(np.float32)
        
        # Get model input shape
        input_details = lstm_interpreter.get_input_details()
        expected_shape = input_details[0]['shape']
        
        # Prepare input sequence
        sequence = last_60_days.reshape((1, -1, 1))  # (batch, timesteps, features)
        
        # Ensure correct shape
        if sequence.shape != tuple(expected_shape):
            if sequence.shape[1] < expected_shape[1]:
                # Pad with last value
                padding = np.tile(sequence[:, -1:, :], (1, expected_shape[1] - sequence.shape[1], 1))
                sequence = np.concatenate([sequence, padding], axis=1)
            elif sequence.shape[1] > expected_shape[1]:
                # Take last N values
                sequence = sequence[:, -expected_shape[1]:, :]
        
        # Predict next 60 days (iterative prediction)
        predictions = []
        current_sequence = sequence.copy()
        
        for _ in range(60):
            # Run inference
            output_details = lstm_interpreter.get_output_details()
            lstm_interpreter.set_tensor(input_details[0]['index'], current_sequence.astype(input_details[0]['dtype']))
            lstm_interpreter.invoke()
            prediction = lstm_interpreter.get_tensor(output_details[0]['index'])
            
            next_price = float(prediction[0][0]) if len(prediction.shape) > 1 else float(prediction[0])
            predictions.append(next_price)
            
            # Update sequence: remove first, add prediction at end
            current_sequence = np.roll(current_sequence, -1, axis=1)
            current_sequence[0, -1, 0] = next_price
        
        return jsonify({
            'success': True,
            'historical_data': {
                'last_60_days': last_60_days.tolist(),
                'column_name': str(price_column)
            },
            'predictions': {
                'next_60_days': predictions,
                'count': len(predictions)
            },
            'model_used': 'lstm'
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

