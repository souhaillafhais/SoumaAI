# 🚀 Guide d'Intégration CNN - Classification d'Images

## 📋 Vue d'ensemble

Ce guide vous explique comment configurer et utiliser le système de classification d'images CNN (Convolutional Neural Network) intégré dans votre application Flutter.

## 🏗️ Structure du Projet

```
Flutter_app/
├── backend/
│   ├── cnn.py              # Serveur Flask avec TensorFlow
│   ├── requirements.txt    # Dépendances Python
│   └── README.md           # Documentation backend
├── lib/
│   ├── services/
│   │   └── cnn_api_service.dart  # Client API Flutter
│   └── screens/
│       └── CNNScannerPage.dart    # Interface utilisateur
└── assets/
    └── models/
        └── CNN-model.keras        # Modèle TensorFlow (à placer ici)
```

---

## 📦 Phase 1: Configuration du Backend (Python/Flask)

### 1.1 Créer l'environnement virtuel

```bash
# Windows
python -m venv venv
venv\Scripts\activate

# Linux/Mac
python3 -m venv venv
source venv/bin/activate
```

### 1.2 Installer les dépendances

```bash
cd backend
pip install -r requirements.txt
```

**Dépendances installées:**
- `flask==2.3.3` - Framework web
- `flask-cors==4.0.0` - Support CORS pour Flutter
- `tensorflow==2.20.0` - Framework de deep learning
- `pillow==12.0.0` - Traitement d'images
- `numpy==1.26.4` - Calculs numériques

### 1.3 Placer le modèle CNN

**Créez le dossier models et placez votre modèle:**
```bash
mkdir backend\models
# Copiez votre CNN-model.keras dans backend/models/
```

**Emplacement attendu (prioritaire):**
- ✅ `backend/models/CNN-model.keras` (recommandé)

**Emplacements alternatifs (fallback):**
- `models/CNN-model.keras`
- `assets/models/CNN-model.keras`
- `backend/CNN-model.keras`
- `CNN-model.keras` (racine du projet)

### 1.4 Démarrer le serveur

```bash
cd backend
python cnn.py
```

**Le serveur démarre sur:** `http://0.0.0.0:5000`

Vous devriez voir:
```
🚀 Starting CNN API Server...
==================================================
Loading model from: assets/models/CNN-model.keras
✅ Model loaded successfully!

📡 Server starting on http://0.0.0.0:0:5000
📱 Connect from:
   - Android Emulator: http://10.0.2.2:5000
   - iOS Simulator: http://localhost:5000
   - Physical Device: http://[YOUR_IP]:5000
```

---

## 📱 Phase 2: Configuration Flutter

### 2.1 Dépendances installées

Les dépendances suivantes ont été ajoutées à `pubspec.yaml`:
- ✅ `http: ^1.1.0` - Client HTTP pour les requêtes API
- ✅ `image_picker: ^1.0.7` - Sélection d'images (déjà présent)

### 2.2 Configuration de l'URL du serveur

Éditez `lib/services/cnn_api_service.dart` et modifiez l'URL selon votre environnement:

```dart
// Pour Android Emulator
static const String baseUrl = 'http://10.0.2.2:5000';

// Pour iOS Simulator
static const String baseUrl = 'http://localhost:5000';

// Pour appareil physique (remplacez par votre IP)
static const String baseUrl = 'http://192.168.1.17:5000';
```

**Trouver votre IP:**
- Windows: `ipconfig` → Cherchez "IPv4 Address"
- Linux/Mac: `ifconfig` ou `ip addr`

### 2.3 Lancer l'application Flutter

```bash
flutter clean
flutter pub get
flutter run
```

---

## 🎯 Phase 3: Utilisation

### 3.1 Accéder au scanner CNN

1. Connectez-vous à l'application
2. Ouvrez le menu latéral (drawer)
3. Cliquez sur "Menu 1" pour l'étendre
4. Sélectionnez "CNN model"

### 3.2 Classifier une image

1. **Vérifier la connexion**: L'indicateur en haut doit être vert
2. **Sélectionner une image**: Cliquez sur "Choisir une image"
   - Depuis la galerie
   - Depuis la caméra
3. **Classifier**: Cliquez sur "Classifier"
4. **Voir les résultats**: Les prédictions s'affichent avec:
   - Classe principale prédite
   - Niveau de confiance (%)
   - Top 3 prédictions

---

## 🔗 URLs de connexion par environnement

| Environnement | URL |
|--------------|-----|
| **Android Emulator** | `http://10.0.2.2:5000` |
| **iOS Simulator** | `http://localhost:5000` |
| **Appareil physique** | `http://[VOTRE_IP]:5000` |
| **Production** | URL de votre serveur déployé |

---

## 📊 Détails du Modèle

- **Input**: Images RGB 224x224 pixels
- **Output**: 36 classes de fruits/légumes
- **Format**: Fichier `.keras` (TensorFlow/Keras)
- **Classes**: Apple, Banana, Beetroot, Bell Pepper, Cabbage, etc.

---

## 🔧 Dépannage

### ❌ "Server is not connected"

**Solutions:**
1. Vérifiez que le serveur Flask est démarré
2. Vérifiez l'URL dans `cnn_api_service.dart`
3. Vérifiez que le firewall autorise le port 5000
4. Testez avec `curl http://localhost:5000/health`

### ❌ "Model not loaded"

**Solutions:**
1. Vérifiez que `CNN-model.keras` existe
2. Vérifiez l'emplacement du fichier
3. Vérifiez les logs du serveur Flask

### ❌ "Connection refused"

**Solutions:**
1. Vérifiez que le serveur Flask tourne
2. Vérifiez l'IP de votre ordinateur
3. Vérifiez les permissions du firewall
4. Sur appareil physique, assurez-vous d'être sur le même réseau WiFi

### ❌ Erreurs de permissions (Android)

Les permissions sont déjà configurées dans `AndroidManifest.xml`:
- ✅ `READ_EXTERNAL_STORAGE`
- ✅ `READ_MEDIA_IMAGES`
- ✅ `CAMERA`

---

## 🚀 Commandes Rapides

### Terminal 1: Backend Flask
```bash
cd backend
venv\Scripts\activate  # Windows
python cnn.py
```

### Terminal 2: Application Flutter
```bash
flutter run
```

---

## ✅ Checklist de Démarrage

- [ ] Environnement virtuel Python créé et activé
- [ ] Dépendances Python installées (`pip install -r requirements.txt`)
- [ ] Dossier `backend/models/` créé
- [ ] Modèle `CNN-model.keras` placé dans `backend/models/`
- [ ] Serveur Flask démarré et fonctionnel
- [ ] URL du serveur configurée dans `cnn_api_service.dart`
- [ ] Dépendances Flutter installées (`flutter pub get`)
- [ ] Application Flutter lancée
- [ ] Connexion au serveur vérifiée (indicateur vert)

---

## 💡 Conseils

1. **Gardez le serveur Flask actif** pendant les tests
2. **Utilisez un appareil physique** pour de meilleurs tests caméra
3. **Testez avec diverses images** de fruits/légumes
4. **Surveillez les logs** de la console pour les erreurs
5. **Vérifiez la connexion** régulièrement avec le bouton refresh

---

## 📝 Prochaines Étapes

- [ ] Tester l'intégration avec des images réelles
- [ ] Affiner l'UI/UX basé sur les tests
- [ ] Ajouter plus de classes si nécessaire
- [ ] Déployer le backend sur le cloud (optionnel)
- [ ] Optimiser les performances

---

## 🎉 Statut Actuel

✅ **COMPLÉTÉ:**
- Backend Flask API créé
- Service API Flutter créé
- Page UI construite
- Intégration dans le menu
- Documentation complète

⏳ **PRÊT POUR TEST:**
- Démarrer Flask: `python backend/cnn.py`
- Lancer Flutter: `flutter run`
- Tester la classification d'images

---

**Bon développement ! 🚀**

