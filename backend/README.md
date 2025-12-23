# Backend CNN API Server

Flask API server for CNN image classification using TensorFlow.

## Setup Instructions

### 1. Create Virtual Environment

```bash
# Windows
python -m venv venv
venv\Scripts\activate

# Linux/Mac
python3 -m venv venv
source venv/bin/activate
```

### 2. Install Dependencies

```bash
pip install -r requirements.txt
```

### 3. Place Your Model

**Create the models directory and place your model:**
```bash
mkdir backend/models
# Copy your CNN-model.keras to backend/models/
```

**Expected location (primary):**
- ✅ `backend/models/CNN-model.keras` (recommandé)

**Alternative locations (fallback):**
- `models/CNN-model.keras`
- `assets/models/CNN-model.keras`
- `backend/CNN-model.keras`
- Root directory: `CNN-model.keras`

### 4. Run the Server

```bash
python cnn.py
```

The server will start on `http://0.0.0.0:5000`

## API Endpoints

### GET /health
Check server status and model loading status.

**Response:**
```json
{
  "status": "healthy",
  "model_loaded": true,
  "message": "CNN API Server is running"
}
```

### GET /classes
Get list of available classification classes.

**Response:**
```json
{
  "classes": ["Apple", "Banana", ...],
  "count": 36
}
```

### POST /predict
Classify an uploaded image.

**Request:**
- Method: POST
- Content-Type: multipart/form-data
- Body: `image` (file)

**Response:**
```json
{
  "success": true,
  "prediction": {
    "class": "Apple",
    "confidence": 0.95,
    "index": 0
  },
  "top_3": [
    {"class": "Apple", "confidence": 0.95},
    {"class": "Banana", "confidence": 0.03},
    {"class": "Orange", "confidence": 0.02}
  ]
}
```

## Connection URLs

- **Android Emulator**: `http://10.0.2.2:5000`
- **iOS Simulator**: `http://localhost:5000`
- **Physical Device**: `http://[YOUR_COMPUTER_IP]:5000`

To find your IP address:
- Windows: `ipconfig`
- Linux/Mac: `ifconfig` or `ip addr`

## Troubleshooting

1. **Model not found**: Ensure `CNN-model.keras` is in the correct location
2. **Port already in use**: Change port in `cnn.py` (line with `app.run`)
3. **CORS errors**: Already handled by `flask-cors`
4. **Connection refused**: Check firewall settings for port 5000

