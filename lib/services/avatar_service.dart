import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

class AvatarService {
  static const String _avatarPathKey = 'avatar_path';
  final ImagePicker _picker = ImagePicker();

  Future<String?> getAvatarPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_avatarPathKey);
  }

  Future<void> saveAvatarPath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_avatarPathKey, path);
  }

  Future<void> clearAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_avatarPathKey);
  }

  Future<String?> pickImage() async {
    try {
      debugPrint('Début de la sélection d\'image depuis la galerie...');
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image == null) {
        debugPrint('Aucune image sélectionnée par l\'utilisateur');
        return null;
      }

      debugPrint('Image sélectionnée: ${image.path}');

      // Copier l'image vers le répertoire de l'application
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final targetPath = '${appDir.path}/$fileName';
      
      debugPrint('Répertoire de destination: $targetPath');
      
      // Supprimer l'ancien avatar s'il existe
      final oldPath = await getAvatarPath();
      if (oldPath != null && File(oldPath).existsSync()) {
        try {
          await File(oldPath).delete();
          debugPrint('Ancien avatar supprimé: $oldPath');
        } catch (e) {
          debugPrint('Erreur lors de la suppression de l\'ancien avatar: $e');
        }
      }
      
      // Vérifier que le fichier source existe
      if (!File(image.path).existsSync()) {
        debugPrint('ERREUR: Le fichier source n\'existe pas: ${image.path}');
        return null;
      }
      
      final savedImage = await File(image.path).copy(targetPath);
      
      // Vérifier que le fichier a bien été copié
      if (!savedImage.existsSync()) {
        debugPrint('ERREUR: Le fichier n\'a pas été copié correctement');
        return null;
      }
      
      await saveAvatarPath(savedImage.path);
      
      debugPrint('Avatar sauvegardé avec succès: ${savedImage.path}');
      return savedImage.path;
    } catch (e, stackTrace) {
      debugPrint('Erreur lors de la sélection de l\'image: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  Future<String?> takePhoto() async {
    try {
      debugPrint('Début de la prise de photo...');
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );

      if (image == null) {
        debugPrint('Aucune photo prise par l\'utilisateur');
        return null;
      }

      debugPrint('Photo prise: ${image.path}');

      // Copier l'image vers le répertoire de l'application
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final targetPath = '${appDir.path}/$fileName';
      
      debugPrint('Répertoire de destination: $targetPath');
      
      // Supprimer l'ancien avatar s'il existe
      final oldPath = await getAvatarPath();
      if (oldPath != null && File(oldPath).existsSync()) {
        try {
          await File(oldPath).delete();
          debugPrint('Ancien avatar supprimé: $oldPath');
        } catch (e) {
          debugPrint('Erreur lors de la suppression de l\'ancien avatar: $e');
        }
      }
      
      // Vérifier que le fichier source existe
      if (!File(image.path).existsSync()) {
        debugPrint('ERREUR: Le fichier source n\'existe pas: ${image.path}');
        return null;
      }
      
      final savedImage = await File(image.path).copy(targetPath);
      
      // Vérifier que le fichier a bien été copié
      if (!savedImage.existsSync()) {
        debugPrint('ERREUR: Le fichier n\'a pas été copié correctement');
        return null;
      }
      
      await saveAvatarPath(savedImage.path);
      
      debugPrint('Avatar sauvegardé avec succès: ${savedImage.path}');
      return savedImage.path;
    } catch (e, stackTrace) {
      debugPrint('Erreur lors de la prise de photo: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }
}

