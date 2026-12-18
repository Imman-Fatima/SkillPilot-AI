import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'app_stats.dart';
import 'app_theme.dart';

/// Edit name, phone, gender and photo. Changes show on Home and Profile.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final first = TextEditingController();
  final last = TextEditingController();
  final phone = TextEditingController();
  String gender = '';
  String? photo;
  bool loading = true;
  bool saving = false;

  String get email => FirebaseAuth.instance.currentUser?.email ?? '';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final info = await loadProfileInfo();
    String f = info.first;
    String l = info.last;
    if (f.isEmpty && l.isEmpty) {
      final display = FirebaseAuth.instance.currentUser?.displayName ?? '';
      final parts = display.trim().split(' ');
      if (parts.isNotEmpty && parts.first.isNotEmpty) {
        f = parts.first;
        l = parts.length > 1 ? parts.sublist(1).join(' ') : '';
      }
    }
    if (!mounted) return;
    setState(() {
      first.text = f;
      last.text = l;
      phone.text = info.phone;
      gender = info.gender;
      photo = info.photo;
      loading = false;
    });
  }

  Future<void> changePhoto() async {
    final path = await pickAndSaveProfilePhoto();
    if (path != null && mounted) setState(() => photo = path);
  }

  void viewPhoto() {
    if (photo == null) {
      changePhoto();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfilePhotoViewer(path: photo!, onChange: changePhoto),
      ),
    );
  }

  Future<void> save() async {
    if (first.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your first name.')),
      );
      return;
    }
    setState(() => saving = true);
    await saveProfileInfo(
      first: first.text.trim(),
      last: last.text.trim(),
      phone: phone.text.trim(),
      gender: gender,
    );
    try {
      await FirebaseAuth.instance.currentUser
          ?.updateDisplayName('${first.text.trim()} ${last.text.trim()}'.trim());
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated')),
    );
    Navigator.pop(context, true);
  }

  Widget field(String label, TextEditingController controller,
      {TextInputType? type, bool enabled = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: type,
        style: TextStyle(color: cText),
        decoration: decoration(label),
      ),
    );
  }

  InputDecoration decoration(String label) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: cMuted),
      filled: true,
      fillColor: cCard,
      border: border(cBorder),
      enabledBorder: border(cBorder),
      disabledBorder: border(cBorder),
      focusedBorder: border(kTeal),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          IconButton(
            tooltip: 'Save',
            icon: saving
                ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check_rounded),
            onPressed: saving ? null : save,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Center(
            child: Stack(
              children: [
                GestureDetector(
                  onTap: viewPhoto,
                  child: CircleAvatar(
                    radius: 52,
                    backgroundColor: cSoft,
                    backgroundImage:
                    photo != null ? FileImage(File(photo!)) : null,
                    child: photo == null
                        ? const Icon(Icons.person_rounded,
                        size: 54, color: kTeal)
                        : null,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: changePhoto,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: kGradient,
                        shape: BoxShape.circle,
                        border: Border.all(color: cBg, width: 2),
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (photo != null)
            Center(
              child: TextButton(
                onPressed: () async {
                  await removeProfilePhoto();
                  if (mounted) setState(() => photo = null);
                },
                child: const Text('Remove photo',
                    style: TextStyle(color: Color(0xFFE5484D))),
              ),
            ),
          const SizedBox(height: 18),
          Text('Your Information',
              style: TextStyle(
                  color: cText,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          field('First name', first),
          field('Last name', last),
          field('Phone', phone, type: TextInputType.phone),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TextField(
              controller: TextEditingController(text: email),
              enabled: false,
              style: TextStyle(color: cMuted),
              decoration: decoration('Email'),
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: gender.isEmpty ? null : gender,
            dropdownColor: cCard,
            style: TextStyle(color: cText, fontSize: 16),
            decoration: decoration('Gender'),
            items: const [
              DropdownMenuItem(value: 'Female', child: Text('Female')),
              DropdownMenuItem(value: 'Male', child: Text('Male')),
              DropdownMenuItem(
                  value: 'Prefer not to say',
                  child: Text('Prefer not to say')),
            ],
            onChanged: (v) => setState(() => gender = v ?? ''),
          ),
          const SizedBox(height: 28),
          GradientButton(
            label: 'Save Changes',
            icon: Icons.check_rounded,
            loading: saving,
            onPressed: save,
          ),
        ],
      ),
    );
  }
}


/// Full-screen profile picture viewer (pinch to zoom).
class ProfilePhotoViewer extends StatelessWidget {
  const ProfilePhotoViewer({
    super.key,
    required this.path,
    required this.onChange,
  });

  final String path;
  final Future<void> Function() onChange;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Profile Photo'),
        actions: [
          IconButton(
            tooltip: 'Change photo',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () async {
              Navigator.pop(context);
              await onChange();
            },
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Image.file(File(path), fit: BoxFit.contain),
        ),
      ),
    );
  }
}
