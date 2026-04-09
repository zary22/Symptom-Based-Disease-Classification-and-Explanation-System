import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _auth = AuthService();
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _currentPassCtrl = TextEditingController();

  String _selectedGender = 'Male';
  String _selectedBloodGroup = 'A+';
  bool _loading = true;
  bool _saving = false;
  bool _editMode = false;
  String _profilePicUrl = '';
  bool _obscureNewPass = true;
  bool _obscureCurrentPass = true;

  final List<String> _genders = ['Male', 'Female', 'Other'];
  final List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _descCtrl.dispose();
    _newPassCtrl.dispose();
    _currentPassCtrl.dispose();
    super.dispose();
  }

  // ── Load profile from Firestore ───────────────────────────

  Future<void> _loadProfile() async {
    final uid = _firebaseAuth.currentUser?.uid;
    // If no uid (not logged in), stop loading immediately
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (!mounted) return;
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _nameCtrl.text = data['name'] ?? '';
        _phoneCtrl.text = data['phone'] ?? '';
        _ageCtrl.text = data['age'] ?? '';
        _weightCtrl.text = data['weight'] ?? '';
        _heightCtrl.text = data['height'] ?? '';
        _descCtrl.text = data['description'] ?? '';
        _selectedGender = data['gender'] ?? 'Male';
        _selectedBloodGroup = data['bloodGroup'] ?? 'A+';
        _profilePicUrl = data['profilePic'] ?? '';
      }
      // If doc doesn't exist yet (e.g. phone/Google user), show empty form
    } catch (_) {
      // Network or permission error — show empty form, don't hang
    } finally {
      // Always dismiss the spinner no matter what happened above
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Save profile ──────────────────────────────────────────

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) return;
    try {
      // set+merge so it works even if the doc never existed (phone/Google users)
      await _db.collection('users').doc(uid).set({
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'age': _ageCtrl.text.trim(),
        'weight': _weightCtrl.text.trim(),
        'height': _heightCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'gender': _selectedGender,
        'bloodGroup': _selectedBloodGroup,
      }, SetOptions(merge: true));
      if (mounted) {
        setState(() {
          _editMode = false;
          _saving = false;
        });
        _showSnack('Profile updated!', isError: false);
      }
    } catch (e) {
      _showSnack('Failed to save: ${e.toString()}');
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Profile photo ─────────────────────────────────────────

  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked == null) return;
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) return;
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_pics')
          .child('$uid.jpg');
      await ref.putFile(File(picked.path));
      final url = await ref.getDownloadURL();
      await _db.collection('users').doc(uid).set({
        'profilePic': url,
      }, SetOptions(merge: true));
      if (mounted) setState(() => _profilePicUrl = url);
      _showSnack('Profile picture updated!', isError: false);
    } catch (_) {
      _showSnack('Failed to upload photo.');
    }
  }

  // ── Change password ───────────────────────────────────────

  Future<void> _changePassword() async {
    if (_currentPassCtrl.text.isEmpty || _newPassCtrl.text.isEmpty) {
      _showSnack('Please fill both password fields.');
      return;
    }
    if (_newPassCtrl.text.length < 6) {
      _showSnack('New password must be at least 6 characters.');
      return;
    }
    try {
      final user = _firebaseAuth.currentUser!;
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: _currentPassCtrl.text,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(_newPassCtrl.text);
      _currentPassCtrl.clear();
      _newPassCtrl.clear();
      if (mounted) Navigator.pop(context);
      _showSnack('Password changed!', isError: false);
    } catch (_) {
      _showSnack('Current password is incorrect.');
    }
  }

  // ── Helpers ───────────────────────────────────────────────

  void _showSnack(String msg, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor: isError
            ? const Color(0xFFD32F2F)
            : const Color(0xFF00C853),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _confirmSignOut() {
    // Store navigator BEFORE any async gap
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF0D2B4E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Sign Out',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out?',
          style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.6),
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            // Use dialogCtx — NOT the outer widget context
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogCtx); // close dialog with its own ctx

              await _auth.signOut();

              // Use pre-stored navigator — safe after async gap
              navigator.pushNamedAndRemoveUntil('/', (route) => false);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Sign Out',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D2B4E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Change Password',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              _sheetField(
                _currentPassCtrl,
                'Current Password',
                Icons.lock_outline_rounded,
                _obscureCurrentPass,
                () {
                  setSheetState(
                    () => _obscureCurrentPass = !_obscureCurrentPass,
                  );
                },
              ),
              const SizedBox(height: 14),
              _sheetField(
                _newPassCtrl,
                'New Password',
                Icons.lock_reset_rounded,
                _obscureNewPass,
                () {
                  setSheetState(() => _obscureNewPass = !_obscureNewPass);
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _changePassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0066FF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Update Password',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final user = _firebaseAuth.currentUser;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF060E1E), Color(0xFF0A1628), Color(0xFF0D3060)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF0066FF)),
                )
              : Column(
                  children: [
                    // ── Header ────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.07),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.09),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            'My Profile',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          // Edit toggle
                          GestureDetector(
                            onTap: () => setState(() => _editMode = !_editMode),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: _editMode
                                    ? const Color(0xFF0066FF).withOpacity(0.25)
                                    : Colors.white.withOpacity(0.07),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _editMode
                                      ? const Color(0xFF0066FF).withOpacity(0.5)
                                      : Colors.white.withOpacity(0.1),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _editMode
                                        ? Icons.close_rounded
                                        : Icons.edit_outlined,
                                    color: _editMode
                                        ? const Color(0xFF4DA6FF)
                                        : Colors.white.withOpacity(0.6),
                                    size: 15,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _editMode ? 'Cancel' : 'Edit',
                                    style: GoogleFonts.poppins(
                                      color: _editMode
                                          ? const Color(0xFF4DA6FF)
                                          : Colors.white.withOpacity(0.6),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Scrollable content ────────────────────
                    Expanded(
                      child: Form(
                        key: _formKey,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                          child: Column(
                            children: [
                              // ── Avatar ────────────────────────
                              Stack(
                                alignment: Alignment.bottomRight,
                                children: [
                                  Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF0066FF),
                                          Color(0xFF00B4D8),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      image: _profilePicUrl.isNotEmpty
                                          ? DecorationImage(
                                              image: NetworkImage(
                                                _profilePicUrl,
                                              ),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                      border: Border.all(
                                        color: const Color(
                                          0xFF0066FF,
                                        ).withOpacity(0.4),
                                        width: 2.5,
                                      ),
                                    ),
                                    child: _profilePicUrl.isEmpty
                                        ? Center(
                                            child: Text(
                                              _nameCtrl.text.isNotEmpty
                                                  ? _nameCtrl.text[0]
                                                        .toUpperCase()
                                                  : '?',
                                              style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: 32,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  GestureDetector(
                                    onTap: _pickAndUploadPhoto,
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0066FF),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFF0A1628),
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              Text(
                                _nameCtrl.text.isNotEmpty
                                    ? _nameCtrl.text
                                    : 'Your Name',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? user?.phoneNumber ?? '',
                                style: GoogleFonts.poppins(
                                  color: Colors.white.withOpacity(0.38),
                                  fontSize: 13,
                                ),
                              ),

                              const SizedBox(height: 28),

                              // ── Personal info card ────────────
                              _sectionCard('Personal Info', [
                                _infoRow(
                                  'Full Name',
                                  _nameCtrl,
                                  Icons.person_outline_rounded,
                                  enabled: _editMode,
                                ),
                                _infoRow(
                                  'Phone',
                                  _phoneCtrl,
                                  Icons.phone_outlined,
                                  keyboardType: TextInputType.phone,
                                  enabled: _editMode,
                                ),
                                _infoRow(
                                  'Age',
                                  _ageCtrl,
                                  Icons.cake_outlined,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  enabled: _editMode,
                                ),
                              ]),

                              const SizedBox(height: 16),

                              // ── Health stats card ─────────────
                              _sectionCard('Health Stats', [
                                _editMode
                                    ? _dropdownRow(
                                        'Gender',
                                        _selectedGender,
                                        _genders,
                                        Icons.wc_rounded,
                                        (v) => setState(
                                          () => _selectedGender = v!,
                                        ),
                                      )
                                    : _staticRow(
                                        'Gender',
                                        _selectedGender,
                                        Icons.wc_rounded,
                                      ),
                                _infoRow(
                                  'Weight (kg)',
                                  _weightCtrl,
                                  Icons.monitor_weight_outlined,
                                  keyboardType: TextInputType.number,
                                  enabled: _editMode,
                                ),
                                _infoRow(
                                  'Height (cm)',
                                  _heightCtrl,
                                  Icons.height_rounded,
                                  keyboardType: TextInputType.number,
                                  enabled: _editMode,
                                ),
                                _editMode
                                    ? _dropdownRow(
                                        'Blood Group',
                                        _selectedBloodGroup,
                                        _bloodGroups,
                                        Icons.bloodtype_outlined,
                                        (v) => setState(
                                          () => _selectedBloodGroup = v!,
                                        ),
                                      )
                                    : _staticRow(
                                        'Blood Group',
                                        _selectedBloodGroup,
                                        Icons.bloodtype_outlined,
                                      ),
                              ]),

                              const SizedBox(height: 16),

                              // ── About me card ─────────────────
                              _sectionCard('About Me', [
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: _editMode
                                      ? TextField(
                                          controller: _descCtrl,
                                          maxLines: 3,
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 14,
                                          ),
                                          decoration: InputDecoration(
                                            hintText:
                                                'Medical history, allergies, notes...',
                                            hintStyle: GoogleFonts.poppins(
                                              color: Colors.white38,
                                              fontSize: 13,
                                            ),
                                            border: InputBorder.none,
                                          ),
                                        )
                                      : Text(
                                          _descCtrl.text.isNotEmpty
                                              ? _descCtrl.text
                                              : 'No description added.',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white.withOpacity(
                                              0.55,
                                            ),
                                            fontSize: 14,
                                            height: 1.5,
                                          ),
                                        ),
                                ),
                              ]),

                              const SizedBox(height: 16),

                              // ── Account settings ──────────────
                              _sectionCard('Account Settings', [
                                _settingsTile(
                                  Icons.lock_reset_rounded,
                                  'Change Password',
                                  'Update your password',
                                  onTap: _showChangePasswordSheet,
                                ),
                                _settingsTile(
                                  Icons.logout_rounded,
                                  'Sign Out',
                                  'Log out of your account',
                                  isDestructive: true,
                                  onTap: _confirmSignOut,
                                ),
                              ]),

                              const SizedBox(height: 24),

                              // ── Save button ───────────────────
                              if (_editMode)
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: ElevatedButton(
                                    onPressed: _saving ? null : _saveProfile,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0066FF),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: _saving
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : Text(
                                            'Save Changes',
                                            style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ── Reusable section card ─────────────────────────────────

  Widget _sectionCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              title,
              style: GoogleFonts.poppins(
                color: const Color(0xFF4DA6FF),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
          ...children,
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _infoRow(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    bool enabled = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Container(
        decoration: BoxDecoration(
          color: enabled ? Colors.white.withOpacity(0.05) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: enabled
              ? Border.all(color: Colors.white.withOpacity(0.08))
              : null,
        ),
        child: TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.38),
              fontSize: 12,
            ),
            prefixIcon: Icon(
              icon,
              color: enabled
                  ? const Color(0xFF00B4D8)
                  : Colors.white.withOpacity(0.25),
              size: 18,
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _staticRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.25), size: 18),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.38),
                  fontSize: 11,
                ),
              ),
              Text(
                value,
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdownRow(
    String label,
    String value,
    List<String> items,
    IconData icon,
    void Function(String?) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            dropdownColor: const Color(0xFF0D2B4E),
            isExpanded: true,
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white38,
            ),
            hint: Text(
              label,
              style: GoogleFonts.poppins(color: Colors.white38, fontSize: 12),
            ),
            items: items
                .map(
                  (e) => DropdownMenuItem(
                    value: e,
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          color: Colors.white.withOpacity(0.3),
                          size: 17,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          e,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  Widget _settingsTile(
    IconData icon,
    String title,
    String subtitle, {
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDestructive
                    ? const Color(0xFFD32F2F).withOpacity(0.12)
                    : const Color(0xFF0066FF).withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isDestructive
                    ? const Color(0xFFD32F2F)
                    : const Color(0xFF00B4D8),
                size: 18,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: isDestructive
                          ? const Color(0xFFEF5350)
                          : Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.35),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.2),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetField(
    TextEditingController ctrl,
    String hint,
    IconData icon,
    bool obscure,
    VoidCallback toggleObscure,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.25),
            fontSize: 13,
          ),
          prefixIcon: Icon(
            icon,
            color: Colors.white.withOpacity(0.3),
            size: 20,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: Colors.white30,
              size: 18,
            ),
            onPressed: toggleObscure,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
        ),
      ),
    );
  }
}
