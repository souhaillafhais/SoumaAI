# 🚀 Guide de Démarrage Rapide

## Étape 1: Démarrer le Backend Flask

### Terminal 1 - Backend

```bash
# Naviguer vers le dossier backend
cd backend

# Activer l'environnement virtuel (si pas déjà fait)
# Windows:
venv\Scripts\activate

# Installer les dépendances (si pas déjà fait)
pip install -r requirements.txt

# Démarrer le serveur
python cnn.py
```

**Vous devriez voir:**
```
🚀 Starting CNN API Server...
==================================================
📂 Loading model from: backend/models/CNN-model.keras
✅ Model loaded successfully!
📡 Server starting on http://0.0.0.0:5000
✅ Ready to accept predictions!
```

**⚠️ IMPORTANT:** Gardez ce terminal ouvert pendant les tests!

---

## Étape 2: Démarrer l'Application Flutter

### Terminal 2 - Flutter

```bash
# Depuis la racine du projet
flutter clean
flutter pub get
flutter run
```

**Ou si vous avez déjà installé les dépendances:**
```bash
flutter run
```

---

## Étape 3: Tester l'Application

1. **Connectez-vous** à l'application
2. **Ouvrez le menu latéral** (icône hamburger)
3. **Cliquez sur "Menu 1"** pour l'étendre
4. **Sélectionnez "CNN model"**
5. **Vérifiez la connexion** (indicateur vert en haut)
6. **Choisissez une image** (galerie ou caméra)
7. **Cliquez sur "Classifier"**
8. **Voyez les résultats!**

---

## 🔧 Configuration de l'URL

Si vous testez sur un **appareil physique**, modifiez l'URL dans:
`lib/services/cnn_api_service.dart`

```dart
// Trouvez votre IP avec: ipconfig (Windows) ou ifconfig (Linux/Mac)
static const String baseUrl = 'http://192.168.1.17:5000';  // Remplacez par votre IP
```

**URLs par environnement:**
- Android Emulator: `http://10.0.2.2:5000`
- iOS Simulator: `http://localhost:5000`
- Appareil physique: `http://[VOTRE_IP]:5000`

---

## ❌ Problèmes Courants

### "Server is not connected"
- Vérifiez que le serveur Flask tourne
- Vérifiez l'URL dans `cnn_api_service.dart`
- Vérifiez le firewall (port 5000)

### "Model not loaded"
- Vérifiez que `CNN-model.keras` est dans `backend/models/`
- Vérifiez les logs du serveur Flask

### Erreur de connexion
- Assurez-vous que le backend et Flutter sont sur le même réseau
- Vérifiez l'IP de votre ordinateur

---

## ✅ Checklist

- [ ] Backend Flask démarré et modèle chargé
- [ ] URL configurée dans `cnn_api_service.dart`
- [ ] Application Flutter lancée
- [ ] Connexion au serveur vérifiée (indicateur vert)
- [ ] Image sélectionnée et classification testée

---

**Bon test! 🎉**

