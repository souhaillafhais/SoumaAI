# 🔧 Solution au Problème d'Installation NumPy

## Problème
NumPy 1.26.4 essaie de se compiler depuis les sources et nécessite un compilateur C (Visual Studio Build Tools) qui n'est pas installé.

## ✅ Solution 1: Installer NumPy sans version spécifique (Recommandé)

Dans votre terminal PowerShell (dans le dossier backend avec venv activé):

```powershell
# Installer numpy sans version spécifique (utilisera la dernière avec wheels précompilés)
pip install numpy

# Puis installer les autres packages
pip install flask==2.3.3
pip install flask-cors==4.0.0
pip install pillow>=10.0.0
pip install tensorflow>=2.15.0
```

## ✅ Solution 2: Utiliser le script PowerShell

```powershell
cd backend
.\install_dependencies.ps1
```

## ✅ Solution 3: Installer Visual Studio Build Tools (si Solution 1 ne fonctionne pas)

1. Téléchargez Visual Studio Build Tools: https://visualstudio.microsoft.com/downloads/
2. Installez "Desktop development with C++"
3. Relancez l'installation

## ✅ Solution 4: Utiliser une version de NumPy avec wheels précompilés

```powershell
# Installer une version récente de numpy qui a des wheels pour Python 3.13
pip install "numpy>=1.26.0" --only-binary :all:
```

## 🚀 Après l'installation réussie

Une fois toutes les dépendances installées, démarrez le serveur:

```powershell
python cnn.py
```

---

**Note:** Si vous continuez à avoir des problèmes, essayez d'installer les packages dans cet ordre:
1. numpy (sans version spécifique)
2. pillow
3. flask
4. flask-cors
5. tensorflow

