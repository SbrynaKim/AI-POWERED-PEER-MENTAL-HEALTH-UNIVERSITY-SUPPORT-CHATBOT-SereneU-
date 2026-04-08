import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../services/database_service.dart';
import '../utils/image_helper.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _birthdayController = TextEditingController();
  final _emergencyContactController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();
  final _facultyController = TextEditingController();
  final _courseController = TextEditingController();
  
  final _dbService = DatabaseService();
  final _picker = ImagePicker();
  
  bool _isLoading = false;
  String? _photoUrl;
  File? _localImageFile;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final user = FirebaseAuth.instance.currentUser;
    _nameController.text = user?.displayName ?? '';
    _photoUrl = user?.photoURL;

    final doc = await _dbService.getStudentData().first;
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      setState(() {
        if (data['photoUrl'] != null && data['photoUrl'].toString().isNotEmpty) {
          _photoUrl = data['photoUrl'];
        }
        _phoneController.text = data['phone'] ?? '';
        _birthdayController.text = data['birthday'] ?? '';
        _emergencyContactController.text = data['emergencyContact'] ?? '';
        _emergencyPhoneController.text = data['emergencyPhone'] ?? '';
        _facultyController.text = data['faculty'] ?? '';
        _courseController.text = data['course'] ?? '';
      });
    }
  }

  Future<void> _updateProfile() async {
    setState(() => _isLoading = true);
    try {
      // If we have a local image picked but no upload URL yet, try one last time
      if (_localImageFile != null && _photoUrl == null) {
        try {
          _photoUrl = await _dbService.uploadProfilePhoto(_localImageFile!);
        } catch (e) {
          // If upload fails, we notify the user but we could still save other details.
          // However, for consistency, let's stop and ask them to try again.
          throw "Could not upload photo: $e";
        }
      }

      await _dbService.updateStudentDetailedProfile(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        birthday: _birthdayController.text.trim(),
        emergencyContact: _emergencyContactController.text.trim(),
        emergencyPhone: _emergencyPhoneController.text.trim(),
        faculty: _facultyController.text.trim(),
        course: _courseController.text.trim(),
        photoUrl: _photoUrl,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile updated successfully"), backgroundColor: AppTheme.successColor),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: AppTheme.dangerColor),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 200,
        maxHeight: 200,
        imageQuality: 40,
      );

      if (image != null) {
        setState(() {
          _localImageFile = File(image.path);
          _photoUrl = null; // Reset URL so we know we need to upload the new file
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error picking image: $e"), backgroundColor: AppTheme.dangerColor),
        );
      }
    }
  }

  void _showProfilePhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 40),
                const Text(
                  "Edit profile picture",
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Colors.white10, shape: BoxShape.circle),
                    child: const Icon(Icons.close, size: 20, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  _buildPhotoOption("Take photo", Icons.camera_alt_outlined, () {
                    Navigator.pop(context);
                    _pickProfileImage(ImageSource.camera);
                  }),
                  const Divider(height: 1, color: Colors.white10, indent: 16),
                  _buildPhotoOption("Choose photo", Icons.photo_outlined, () {
                    Navigator.pop(context);
                    _pickProfileImage(ImageSource.gallery);
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoOption(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
      trailing: Icon(icon, color: Colors.white70, size: 22),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                GestureDetector(
                  onTap: _showProfilePhotoOptions,
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 65,
                        backgroundColor: const Color(0xFF0C2B29),
                        backgroundImage: _localImageFile != null 
                            ? FileImage(_localImageFile!) 
                            : (_photoUrl != null ? getImageProvider(_photoUrl!) : null) as ImageProvider?,
                        child: (_localImageFile == null && _photoUrl == null)
                          ? Icon(Icons.person, size: 60, color: Colors.white.withValues(alpha: 0.2))
                          : null,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "Edit",
                        style: TextStyle(color: AppTheme.accentColor, fontSize: 18, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                
                _buildListInput("Name", _nameController),
                _buildListInput("Phone", _phoneController),
                _buildListInput("Birthday", _birthdayController),
                
                const SizedBox(height: 24),
                _buildSectionTitle("Academic Details"),
                const SizedBox(height: 12),
                _buildListInput("Faculty", _facultyController),
                _buildListInput("Course", _courseController),
                
                const SizedBox(height: 24),
                _buildSectionTitle("Emergency Contact"),
                const SizedBox(height: 12),
                _buildListInput("Contact Name", _emergencyContactController),
                _buildListInput("Contact Phone", _emergencyPhoneController),
                
                const SizedBox(height: 48),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Save Changes"),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
      ),
    );
  }

  Widget _buildListInput(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
        ),
        const SizedBox(height: 4),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              border: InputBorder.none,
              suffixIcon: Icon(Icons.chevron_right, color: Colors.white24),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGlassInput(TextEditingController controller, String label, IconData icon, {TextInputType? keyboardType}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            icon: Icon(icon, color: Colors.white54, size: 20),
            labelText: label,
            labelStyle: const TextStyle(color: Colors.white54, fontSize: 13),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }
}
