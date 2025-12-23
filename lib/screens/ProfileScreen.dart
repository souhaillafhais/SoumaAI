import 'dart:io';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/avatar_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordCtl = TextEditingController();
  final _newPasswordCtl = TextEditingController();
  final _confirmPasswordCtl = TextEditingController();
  
  final _avatarService = AvatarService();
  String? _avatarPath;
  bool _loading = false;
  bool _passwordLoading = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  Future<void> _loadAvatar() async {
    final path = await _avatarService.getAvatarPath();
    if (mounted) {
      setState(() {
        _avatarPath = path;
      });
    }
  }

  @override
  void dispose() {
    _currentPasswordCtl.dispose();
    _newPasswordCtl.dispose();
    _confirmPasswordCtl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choisir depuis la galerie'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Supprimer l\'avatar'),
              onTap: () => Navigator.pop(context, 'delete'),
            ),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('Annuler'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      String? newPath;
      bool hasError = false;
      
      if (result == 'gallery') {
        debugPrint('Sélection depuis la galerie...');
        newPath = await _avatarService.pickImage();
        debugPrint('Résultat pickImage: $newPath');
        if (newPath == null) {
          debugPrint('ATTENTION: pickImage a retourné null');
          hasError = true;
        }
      } else if (result == 'camera') {
        debugPrint('Prise de photo...');
        newPath = await _avatarService.takePhoto();
        debugPrint('Résultat takePhoto: $newPath');
        if (newPath == null) {
          debugPrint('ATTENTION: takePhoto a retourné null');
          hasError = true;
        }
      } else if (result == 'delete') {
        await _avatarService.clearAvatar();
        newPath = null;
        hasError = false;
      }

      if (mounted) {
        setState(() {
          _loading = false;
          
          if (newPath != null) {
            // Succès - image sélectionnée et sauvegardée
            _avatarPath = newPath;
            _success = 'Avatar mis à jour avec succès';
            _error = null;
            // Effacer le message après 3 secondes
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted) {
                setState(() {
                  _success = null;
                });
              }
            });
          } else if (result == 'delete') {
            // Succès - avatar supprimé
            _avatarPath = null;
            _success = 'Avatar supprimé';
            _error = null;
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted) {
                setState(() {
                  _success = null;
                });
              }
            });
          } else if (hasError) {
            // Erreur - l'utilisateur a sélectionné mais ça n'a pas fonctionné
            _error = 'Erreur lors de la sélection de l\'image. Veuillez vérifier les permissions et réessayer.';
            _success = null;
          }
          // Si newPath == null et hasError == false, c'est que l'utilisateur a annulé, on ne fait rien
        });
      }
    } catch (e, stackTrace) {
      debugPrint('Erreur dans _pickImage: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        setState(() {
          _error = 'Erreur lors de la mise à jour de l\'avatar: $e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _passwordLoading = true;
      _error = null;
      _success = null;
    });

    final auth = AuthProvider.of(context);

    try {
      await auth.updatePassword(
        currentPassword: _currentPasswordCtl.text,
        newPassword: _newPasswordCtl.text,
      );

      if (!mounted) return;

      setState(() {
        _passwordLoading = false;
        _success = 'Mot de passe mis à jour avec succès';
        _currentPasswordCtl.clear();
        _newPasswordCtl.clear();
        _confirmPasswordCtl.clear();
      });

      // Afficher un message de succès
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mot de passe mis à jour avec succès'),
          backgroundColor: Colors.green,
        ),
      );
    } on AuthException catch (e) {
      setState(() {
        _error = e.message;
        _passwordLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Erreur inattendue lors de la mise à jour du mot de passe';
        _passwordLoading = false;
      });
    }
  }

  String? _validateCurrentPassword(String? v) {
    if (v == null || v.isEmpty) return 'Mot de passe actuel requis';
    return null;
  }

  String? _validateNewPassword(String? v) {
    if (v == null || v.isEmpty) return 'Nouveau mot de passe requis';
    if (v.length < 6) return 'Minimum 6 caractères';
    return null;
  }

  String? _validateConfirmPassword(String? v) {
    if (v == null || v.isEmpty) return 'Confirmation requise';
    if (v != _newPasswordCtl.text) {
      return 'Les mots de passe ne correspondent pas';
    }
    return null;
  }

  Widget _buildAvatar() {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 60,
            backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            child: _avatarPath != null && File(_avatarPath!).existsSync()
                ? ClipOval(
                    child: Image.file(
                      File(_avatarPath!),
                      key: ValueKey(_avatarPath),
                      width: 120,
                      height: 120,
                      fit: BoxFit.cover,
                      cacheWidth: 240,
                      cacheHeight: 240,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.person,
                          size: 60,
                        );
                      },
                    ),
                  )
                : const Icon(
                    Icons.person,
                    size: 60,
                  ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: _loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      size: 16,
                      color: Colors.white,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthProvider.of(context);
    final userEmail = auth.currentUserEmail ?? 'Non connecté';
    final displayName = userEmail.split('@').first;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon Profil'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Avatar
            Center(
              child: Column(
                children: [
                  _buildAvatar(),
                  const SizedBox(height: 8),
                  Text(
                    displayName,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    userEmail,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.edit),
                    label: const Text('Modifier l\'avatar'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 24),

            // Messages d'erreur/succès
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_success != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, color: Colors.green),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _success!,
                        style: const TextStyle(color: Colors.green),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Section changement de mot de passe
            Text(
              'Changer le mot de passe',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _currentPasswordCtl,
                    obscureText: _obscureCurrent,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe actuel',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureCurrent ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() => _obscureCurrent = !_obscureCurrent);
                        },
                      ),
                    ),
                    validator: _validateCurrentPassword,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _newPasswordCtl,
                    obscureText: _obscureNew,
                    decoration: InputDecoration(
                      labelText: 'Nouveau mot de passe',
                      prefixIcon: const Icon(Icons.lock),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNew ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() => _obscureNew = !_obscureNew);
                        },
                      ),
                    ),
                    validator: _validateNewPassword,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmPasswordCtl,
                    obscureText: _obscureConfirm,
                    decoration: InputDecoration(
                      labelText: 'Confirmer le nouveau mot de passe',
                      prefixIcon: const Icon(Icons.lock_reset),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() => _obscureConfirm = !_obscureConfirm);
                        },
                      ),
                    ),
                    validator: _validateConfirmPassword,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: _passwordLoading ? null : _updatePassword,
                      child: _passwordLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Mettre à jour le mot de passe',
                              style: TextStyle(fontSize: 16),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

