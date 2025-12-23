# 🚀 Démarrer le Serveur Souma AI

## Nouveau Backend avec Support .tflite

Le serveur a été mis à jour pour supporter les modèles TensorFlow Lite (.tflite).

## Fichiers de Modèles

Placez vos fichiers dans `backend/models/`:
- ✅ `ann.tflite` - Pour la classification d'images
- ✅ `lstm.tflite` - Pour la prédiction de stocks

## Démarrer le Serveur

```bash
cd backend
python models_api.py
```

**Ou si vous préférez utiliser l'ancien serveur (CNN uniquement):**
```bash
cd backend
python cnn.py
```

## Endpoints Disponibles

### Health Check
```
GET /health
```

### Classification d'Images (ANN)
```
POST /predict/classification
Body: multipart/form-data avec 'image' (fichier)
```

### Prédiction de Stocks (LSTM)
```
POST /predict/stock
Body: JSON
{
  "sequence": [10.5, 12.3, 11.8, 13.2, ...],
  "unit": "kg"
}
```

### Classes Disponibles
```
GET /classes
```

## Notes

- Le serveur charge automatiquement les deux modèles s'ils sont présents
- Si un modèle n'est pas trouvé, seul l'autre sera disponible
- Les modèles .tflite sont plus légers et plus rapides que .keras

