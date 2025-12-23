# Script PowerShell pour installer les dépendances Python
# Ce script installe les packages un par un pour éviter les problèmes de compilation

Write-Host "🚀 Installation des dépendances Python..." -ForegroundColor Green
Write-Host ""

# Activer l'environnement virtuel si présent
if (Test-Path "venv\Scripts\Activate.ps1") {
    Write-Host "Activation de l'environnement virtuel..." -ForegroundColor Yellow
    & "venv\Scripts\Activate.ps1"
}

# Mettre à jour pip
Write-Host "Mise à jour de pip..." -ForegroundColor Yellow
python -m pip install --upgrade pip

# Installer les packages un par un
Write-Host ""
Write-Host "Installation de Flask..." -ForegroundColor Yellow
pip install flask==2.3.3

Write-Host "Installation de Flask-CORS..." -ForegroundColor Yellow
pip install flask-cors==4.0.0

Write-Host "Installation de Pillow..." -ForegroundColor Yellow
pip install pillow>=10.0.0

Write-Host "Installation de NumPy (peut prendre du temps)..." -ForegroundColor Yellow
pip install numpy

Write-Host "Installation de TensorFlow (peut prendre du temps)..." -ForegroundColor Yellow
pip install tensorflow>=2.15.0

Write-Host ""
Write-Host "✅ Installation terminée!" -ForegroundColor Green
Write-Host ""
Write-Host "Pour démarrer le serveur, exécutez:" -ForegroundColor Cyan
Write-Host "  python cnn.py" -ForegroundColor White

