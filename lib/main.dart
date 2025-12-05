import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

// =========================================================================
// 1. DATA MODELS & IN-MEMORY STATE MANAGEMENT (StudentData)
// =========================================================================

enum UserRole { student, admin, superAdmin }

// Defines the Geofence area (Mock data)
class GeofenceArea {
  double latitude;
  double longitude;
  double radius; // in meters

  GeofenceArea({required this.latitude, required this.longitude, required this.radius});
}

// Defines the base data structure for a successfully logged-in student
class StudentUser {
  final String userId;
  final String name;
  final String rollNumber;
  final bool isVerified;

  StudentUser({
    required this.userId,
    required this.name,
    required this.rollNumber,
    this.isVerified = false,
  });
}

// Defines the complete student profile data
class StudentProfile extends StudentUser {
  final String mobileNumber;
  final String email;
  final String parentId;
  final String healthNotes;
  final File? profileImage;
  final File? selfieImage;
  final DateTime registrationDate;
  final List<DateTime> attendance;
  final double? lastLatitude; // New: Last recorded location
  final double? lastLongitude; // New: Last recorded location

  StudentProfile({
    required super.userId,
    required super.name,
    required super.rollNumber,
    required this.mobileNumber,
    required this.email,
    required this.parentId,
    required this.healthNotes,
    required this.profileImage,
    required this.selfieImage,
    required this.registrationDate,
    required super.isVerified,
    this.attendance = const [],
    this.lastLatitude,
    this.lastLongitude,
  });

  // Helper function to update the attendance list
  StudentProfile addAttendance(DateTime date) {
    if (attendance.any((d) => d.day == date.day && d.month == date.month && d.year == date.year)) {
      return this;
    }
    return StudentProfile(
      userId: userId,
      name: name,
      rollNumber: rollNumber,
      mobileNumber: mobileNumber,
      email: email,
      parentId: parentId,
      healthNotes: healthNotes,
      profileImage: profileImage,
      selfieImage: selfieImage,
      registrationDate: registrationDate,
      isVerified: isVerified,
      attendance: List.from(attendance)..add(date),
      lastLatitude: lastLatitude,
      lastLongitude: lastLongitude,
    );
  }

  // Helper function to update location
  StudentProfile updateLocation({double? latitude, double? longitude}) {
    return StudentProfile(
      userId: userId,
      name: name,
      rollNumber: rollNumber,
      mobileNumber: mobileNumber,
      email: email,
      parentId: parentId,
      healthNotes: healthNotes,
      profileImage: profileImage,
      selfieImage: selfieImage,
      registrationDate: registrationDate,
      isVerified: isVerified,
      attendance: attendance,
      lastLatitude: latitude ?? lastLatitude,
      lastLongitude: longitude ?? lastLongitude,
    );
  }
}

// Defines a simple structure for Admin user
class AdminUser {
  final String adminId;
  final String name;
  final UserRole role;

  AdminUser({required this.adminId, required this.name, required this.role});
}


// Mock Data Storage (Singleton Pattern)

class StudentData {
  static final StudentData _instance = StudentData._internal();
  factory StudentData() => _instance;
  StudentData._internal();

  final List<StudentProfile> _students = [];
  final List<AdminUser> _admins = [
    // Default Admin users remain for login testing
    AdminUser(adminId: 'sa101', name: 'Super Admin One', role: UserRole.superAdmin),
    AdminUser(adminId: 'ad201', name: 'Admin One', role: UserRole.admin),
  ];

  // New: Geofencing Data
  GeofenceArea _geofence = GeofenceArea(latitude: 28.6139, longitude: 77.2090, radius: 500); // Default: New Delhi, 500m

  List<StudentProfile> get students => List.unmodifiable(_students);
  List<AdminUser> get admins => List.unmodifiable(_admins);
  GeofenceArea get geofence => _geofence;

  // FIX: Renamed to _triggerUIUpdate() to avoid 'notifyListeners' lint warning
  // Global Notifier: Forces listeners (ValueListenableBuilder) to rebuild
  void _triggerUIUpdate() {
    _globalStudentDataNotifier.value = _instance;
  }

  // ---------------------------------------------------------------------
  // A. Admin-First Student Creation Logic
  // ---------------------------------------------------------------------
  /// Creates the initial, unverified student record.
  void createInitialStudent({
    required String userId,
    required String name,
    required String rollNumber,
  }) {
    final studentExists = _students.any((s) => s.userId == userId);

    if (!studentExists) {
      _students.add(StudentProfile(
        userId: userId,
        name: name,
        rollNumber: rollNumber,
        mobileNumber: '',
        email: '',
        parentId: '',
        healthNotes: '',
        profileImage: null,
        selfieImage: null,
        registrationDate: DateTime.now(),
        isVerified: false,
        attendance: const [],
      ));
      _triggerUIUpdate();
    }
  }

  /// Checks if a student record with the given ID and Roll Number exists.
  StudentProfile? checkStudentExistence(String userId, String rollNumber) {
    return _students.firstWhereOrNull(
          (s) => s.userId == userId && s.rollNumber == rollNumber,
    );
  }

  // ---------------------------------------------------------------------
  // B. Admin/SuperAdmin Management
  // ---------------------------------------------------------------------
  /// Adds a new Admin/SuperAdmin to the list.
  void addAdmin(AdminUser admin) {
    final adminExists = _admins.any((a) => a.adminId == admin.adminId);

    if (!adminExists) {
      _admins.add(admin);
      _triggerUIUpdate();
    } else {
      print('Admin with ID ${admin.adminId} already exists.');
    }
  }

  /// Finds an Admin/SuperAdmin by ID and Role.
  AdminUser? findAdmin(String id, UserRole role) {
    return _admins.firstWhereOrNull(
          (a) => a.adminId == id && a.role == role,
    );
  }

  // ---------------------------------------------------------------------
  // C. Profile Update and Location
  // ---------------------------------------------------------------------
  /// Updates the complete profile (used by VerificationScreen).
  void updateStudentProfile(StudentProfile student) {
    if (_students.any((s) => s.userId == student.userId)) {
      final index = _students.indexWhere((s) => s.userId == student.userId);
      _students[index] = student;
    } else {
      _students.add(student);
    }
    _triggerUIUpdate();
  }

  /// Updates the student's current location.
  void updateStudentLocation(String userId, double latitude, double longitude) {
    final index = _students.indexWhere((s) => s.userId == userId);
    if (index != -1) {
      _students[index] = _students[index].updateLocation(latitude: latitude, longitude: longitude);
      _triggerUIUpdate();
    }
  }

  // ---------------------------------------------------------------------
  // D. Geofencing Management (New)
  // ---------------------------------------------------------------------
  /// Sets the new geofence coordinates and radius.
  void setGeofence(double latitude, double longitude, double radius) {
    _geofence = GeofenceArea(latitude: latitude, longitude: longitude, radius: radius);
    _triggerUIUpdate();
  }

  // ---------------------------------------------------------------------
  // E. Attendance
  // ---------------------------------------------------------------------
  /// Logs attendance for a student.
  void logAttendance(String studentId, DateTime date) {
    final index = _students.indexWhere((s) => s.userId == studentId);
    if (index != -1) {
      _students[index] = _students[index].addAttendance(date);
      _triggerUIUpdate();
    }
  }
}

// FIX: Correctly typed ValueNotifier to avoid "The argument type 'StudentData' can't be assigned..." error
final _globalStudentDataNotifier = ValueNotifier<StudentData>(StudentData());


// Extension to allow firstWhereOrNull on Lists (Dart 2.12+)
extension IterableExtension<E> on Iterable<E> {
  E? firstWhereOrNull(bool Function(E) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}

// =========================================================================
// 2. WIDGET: GLASS CARD (Aesthetically Enhanced)
// =========================================================================

class GlassCard extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final EdgeInsets padding;
  final double? maxWidth;

  const GlassCard({
    super.key,
    required this.child,
    this.blur = 18.0,
    this.opacity = 0.15,
    this.padding = const EdgeInsets.all(28.0),
    this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth ?? 650),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25.0),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: Container(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      // FIX: Replaced .withOpacity with .withAlpha
                      colorScheme.surface.withAlpha((255 * opacity * 1.5).toInt()),
                      Colors.white.withAlpha((255 * opacity).toInt()),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(25.0),
                  border: Border.all(
                    // FIX: Replaced .withOpacity with .withAlpha
                    color: Colors.white.withAlpha((255 * 0.5).toInt()),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      // FIX: Replaced .withOpacity with .withAlpha
                      color: colorScheme.primary.withAlpha((255 * 0.1).toInt()),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ]
              ),
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// 3. SCREENS (Aesthetically Enhanced)
// =========================================================================

// --- Login Screen ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  UserRole _selectedRole = UserRole.student;
  final _formKey = GlobalKey<FormState>();

  // Student Fields
  final _nameController = TextEditingController();
  final _rollController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _passwordController = TextEditingController(text: 'password'); // Mock password
  bool _isVerified = true;

  // Admin/SA Fields
  final _adminIdController = TextEditingController(text: 'sa101');
  final _adminPasswordController = TextEditingController(text: 'adminpass');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateTextFieldsForRole();
    });
  }

  void _updateTextFieldsForRole() {
    if (_selectedRole == UserRole.admin) {
      _adminIdController.text = 'ad201';
      _adminPasswordController.text = 'adminpass';
      _studentIdController.clear();
      _rollController.clear();
      _nameController.clear();
    } else if (_selectedRole == UserRole.superAdmin) {
      _adminIdController.text = 'sa101';
      _adminPasswordController.text = 'adminpass';
      _studentIdController.clear();
      _rollController.clear();
      _nameController.clear();
    } else if (_selectedRole == UserRole.student) {
      _studentIdController.clear();
      _rollController.clear();
      _nameController.clear();
      _adminIdController.clear();
      _adminPasswordController.clear();
    }
    setState(() {});
  }


  Widget _buildRoleSelector(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        // FIX: Replaced .withOpacity with .withAlpha
        color: colorScheme.surface.withAlpha((255 * 0.7).toInt()),
        borderRadius: BorderRadius.circular(16.0),
        // FIX: Replaced .withOpacity with .withAlpha
        border: Border.all(color: colorScheme.primary.withAlpha((255 * 0.3).toInt())),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: UserRole.values.map((role) {
          final isSelected = _selectedRole == role;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedRole = role;
                  _updateTextFieldsForRole();
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(vertical: 14.0),
                decoration: BoxDecoration(
                  color: isSelected ? colorScheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(14.0),
                  boxShadow: isSelected
                      ? [
                    BoxShadow(
                      // FIX: Replaced .withOpacity with .withAlpha
                      color: colorScheme.primary.withAlpha((255 * 0.4).toInt()),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    role.toString().split('.').last.replaceAllMapped(
                        RegExp(r'([A-Z])'), (m) => ' ${m.group(0)}'),
                    style: TextStyle(
                      color: isSelected ? Colors.white : colorScheme.onSurface,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _handleLogin() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedRole == UserRole.student) {
      if (!_isVerified) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please verify the details to proceed.'), backgroundColor: Colors.red),
        );
        return;
      }

      final existingStudent = StudentData().checkStudentExistence(
        _studentIdController.text,
        _rollController.text,
      );

      if (existingStudent != null) {
        // Student record found (created by Admin), proceed to Verification/Update screen
        Navigator.pushNamed(
          context,
          '/verification',
          arguments: existingStudent,
        );
      } else {
        // Student record NOT found (Admin must create it first)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Login Failed: Student record not found or data mismatch. Contact Admin.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else {
      // Admin/Super Admin Login Logic
      final adminId = _adminIdController.text;
      final mockAdmin = StudentData().findAdmin(adminId, _selectedRole);

      if (mockAdmin != null && _adminPasswordController.text == 'adminpass') {
        final screenRoute = _selectedRole == UserRole.superAdmin ? '/super_admin_dashboard' : '/admin_dashboard';
        Navigator.pushNamedAndRemoveUntil(
          context,
          screenRoute,
              (route) => route.isFirst,
          arguments: mockAdmin,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invalid ${_selectedRole.toString().split('.').last} ID or Password.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildStudentLoginForm() {
    return Column(
      children: [
        TextFormField(
          controller: _studentIdController,
          decoration: const InputDecoration(labelText: 'Student ID', prefixIcon: Icon(Icons.fingerprint)),
          validator: (value) => value!.isEmpty ? 'Student ID is required' : null,
        ),
        const SizedBox(height: 18),
        TextFormField(
          controller: _rollController,
          decoration: const InputDecoration(labelText: 'Roll Number', prefixIcon: Icon(Icons.numbers)),
          keyboardType: TextInputType.number,
          validator: (value) => value!.isEmpty ? 'Roll Number is required' : null,
        ),
        const SizedBox(height: 18),
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: 'Name (As per record)', prefixIcon: Icon(Icons.person_outline)),
          validator: (value) => value!.isEmpty ? 'Name is required' : null,
        ),
        const SizedBox(height: 18),
        TextFormField(
          controller: _passwordController,
          decoration: const InputDecoration(labelText: 'Password (Mock)', prefixIcon: Icon(Icons.lock_outline)),
          obscureText: true,
          validator: (value) => value!.length < 6 ? 'Password must be at least 6 characters' : null,
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            // FIX: Replaced .withOpacity with .withAlpha
            color: Theme.of(context).colorScheme.surfaceVariant.withAlpha((255 * 0.5).toInt()),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Checkbox(
                value: _isVerified,
                onChanged: (bool? newValue) {
                  setState(() {
                    _isVerified = newValue ?? false;
                  });
                },
                activeColor: Theme.of(context).colorScheme.primary,
              ),
              const Text("I verify the above details (Mock Check)", style: TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAdminLoginForm() {
    final roleName = _selectedRole.toString().split('.').last.replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m.group(0)}').trim();
    return Column(
      children: [
        TextFormField(
          controller: _adminIdController,
          decoration: InputDecoration(labelText: '$roleName ID', prefixIcon: const Icon(Icons.security)),
          validator: (value) => value!.isEmpty ? '$roleName ID is required' : null,
        ),
        const SizedBox(height: 18),
        TextFormField(
          controller: _adminPasswordController,
          decoration: const InputDecoration(labelText: 'Password (Mock)', prefixIcon: Icon(Icons.admin_panel_settings_outlined)),
          obscureText: true,
          validator: (value) => value!.length < 6 ? 'Password must be at least 6 characters' : null,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: Access primaryColor as MaterialColor to safely use .shade700/500/800
    final MaterialColor primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32.0),
            child: GlassCard(
              maxWidth: 550,
              blur: 15,
              opacity: 0.2,
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Text(
                    "Verification Portal Login",
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Divider(height: 40, thickness: 1.5),
                  _buildRoleSelector(context),
                  const SizedBox(height: 32),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 400),
                          child: _selectedRole == UserRole.student
                              ? _buildStudentLoginForm()
                              : _buildAdminLoginForm(),
                        ),
                        const SizedBox(height: 32),
                        ElevatedButton(
                          onPressed: _selectedRole == UserRole.student
                              ? (_isVerified ? _handleLogin : null)
                              : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.secondary,
                            foregroundColor: Colors.black,
                          ),
                          child: Text(
                            _selectedRole == UserRole.student
                                ? 'Proceed to Verification'
                                : 'Login',
                          ),
                        ),
                        if (_selectedRole == UserRole.student && !_isVerified)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              'Please verify the details to proceed.',
                              style: TextStyle(
                                  color: colorScheme.error,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- Verification Screen ---
class VerificationScreen extends StatefulWidget {
  final StudentProfile existingUser;
  const VerificationScreen({super.key, required this.existingUser});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Initialize controllers with existing data
  late final _mobileController = TextEditingController(text: widget.existingUser.mobileNumber);
  late final _emailController = TextEditingController(text: widget.existingUser.email);
  late final _parentController = TextEditingController(text: widget.existingUser.parentId);
  late final _healthNotesController = TextEditingController(text: widget.existingUser.healthNotes);

  File? _profileImage;
  File? _selfieImage;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _profileImage = widget.existingUser.profileImage;
    _selfieImage = widget.existingUser.selfieImage;
  }

  Future<void> _pickImage(ImageSource source, bool isSelfie) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 70,
      );
      if (pickedFile != null) {
        setState(() {
          if (isSelfie) {
            _selfieImage = File(pickedFile.path);
          } else {
            _profileImage = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking image: $e')),
      );
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (_profileImage == null || _selfieImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload both a profile image and a selfie to save.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() { _isLoading = true; });
    await Future.delayed(const Duration(seconds: 1)); // Simulate delay

    final updatedProfile = StudentProfile(
      userId: widget.existingUser.userId,
      name: widget.existingUser.name,
      rollNumber: widget.existingUser.rollNumber,
      mobileNumber: _mobileController.text,
      email: _emailController.text,
      parentId: _parentController.text,
      healthNotes: _healthNotesController.text,
      profileImage: _profileImage,
      selfieImage: _selfieImage,
      registrationDate: widget.existingUser.registrationDate,
      isVerified: true,
      attendance: widget.existingUser.attendance,
      lastLatitude: widget.existingUser.lastLatitude,
      lastLongitude: widget.existingUser.lastLongitude,
    );

    StudentData().updateStudentProfile(updatedProfile);

    setState(() { _isLoading = false; });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile Saved Successfully! Verification Complete.'),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Widget _buildImageUploader({
    required String title,
    required IconData icon,
    required File? imageFile,
    required VoidCallback onUploadPressed,
    required VoidCallback onCapturePressed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colorScheme.primary)),
        ),
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            // FIX: Replaced .withOpacity with .withAlpha
            color: colorScheme.surfaceVariant.withAlpha((255 * 0.5).toInt()),
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(
              // FIX: Replaced .withOpacity with .withAlpha
              color: imageFile != null ? colorScheme.secondary : colorScheme.outline.withAlpha((255 * 0.5).toInt()),
              width: 2,
            ),
          ),
          child: imageFile != null
              ? ClipRRect(
            borderRadius: BorderRadius.circular(18.0),
            child: Image.file(imageFile, fit: BoxFit.cover),
          )
              : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 50, color: colorScheme.outline),
              const SizedBox(height: 12),
              const Text('No image selected', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onUploadPressed,
                icon: const Icon(Icons.photo_library),
                label: const Text('Upload'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onCapturePressed,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capture'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReadOnlyField(String label, String value, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        // FIX: Replaced .withOpacity with .withAlpha
          color: colorScheme.surfaceVariant.withAlpha((255 * 0.5).toInt()),
          borderRadius: BorderRadius.circular(16.0),
          // FIX: Replaced .withOpacity with .withAlpha
          border: Border.all(color: colorScheme.outline.withAlpha((255 * 0.3).toInt())),
          boxShadow: [
            BoxShadow(
              // FIX: Replaced .withOpacity with .withAlpha
              color: Colors.black.withAlpha((255 * 0.05).toInt()),
              blurRadius: 5,
              offset: const Offset(0, 3),
            ),
          ]
      ),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.secondary, size: 28),
          const SizedBox(width: 16),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Accessing shade800 safely
                Text(label, style: Theme.of(context).textTheme.labelSmall!.copyWith(color: primaryMaterialColor.shade800, fontWeight: FontWeight.w700)),
                Text(value, style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Profile Verification'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          // Consistent, enhanced background gradient
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: GlassCard(
            blur: 15.0,
            opacity: 0.2,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Welcome, ${widget.existingUser.name}!',
                    style: Theme.of(context).textTheme.headlineMedium!.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface),
                  ),
                  // Accessing shade800 safely
                  Text(widget.existingUser.isVerified ? 'Profile Verified. Update details below.' : 'Complete your profile verification.',
                    style: Theme.of(context).textTheme.titleSmall!.copyWith(color: primaryMaterialColor.shade800),
                  ),
                  const Divider(height: 40, thickness: 1.5),

                  _buildReadOnlyField('User ID', widget.existingUser.userId, Icons.fingerprint),
                  _buildReadOnlyField('Roll Number', widget.existingUser.rollNumber, Icons.numbers),

                  TextFormField(
                    controller: _mobileController,
                    decoration: const InputDecoration(labelText: 'Mobile Number', prefixIcon: Icon(Icons.phone)),
                    keyboardType: TextInputType.phone,
                    validator: (value) => value!.length != 10 ? 'Enter a valid 10-digit number' : null,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email)),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) => value!.isEmpty || !value.contains('@') ? 'Enter a valid email' : null,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _parentController,
                    decoration: const InputDecoration(labelText: 'Parent ID (Mock)', prefixIcon: Icon(Icons.person_pin_circle_outlined)),
                    validator: (value) => value!.isEmpty ? 'Parent ID is required' : null,
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _healthNotesController,
                    decoration: const InputDecoration(labelText: 'Health Notes (Optional)', prefixIcon: Icon(Icons.medical_services_outlined)),
                    maxLines: 4,
                  ),
                  const SizedBox(height: 36),

                  _buildImageUploader(
                    title: '1. Profile Image (Mandatory)',
                    icon: Icons.person_add_alt_1,
                    imageFile: _profileImage,
                    onUploadPressed: () => _pickImage(ImageSource.gallery, false),
                    onCapturePressed: () => _pickImage(ImageSource.camera, false),
                  ),
                  const SizedBox(height: 36),

                  _buildImageUploader(
                    title: '2. Live Selfie (Mandatory)',
                    icon: Icons.face_retouching_natural,
                    imageFile: _selfieImage,
                    onUploadPressed: () => _pickImage(ImageSource.gallery, true),
                    onCapturePressed: () => _pickImage(ImageSource.camera, true),
                  ),
                  const SizedBox(height: 40),

                  // New: Send Location Button (Styling improved)
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        '/send_location',
                        arguments: widget.existingUser,
                      );
                    },
                    icon: const Icon(Icons.location_on, size: 24),
                    label: const Text('Update Current Location'),
                    style: ElevatedButton.styleFrom(
                      // Accessing shade800 safely
                      backgroundColor: primaryMaterialColor.shade800,
                      foregroundColor: Colors.white,
                      elevation: 6,
                    ),
                  ),
                  const SizedBox(height: 24),


                  ElevatedButton(
                    onPressed: _isLoading ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.secondary,
                      foregroundColor: Colors.black,
                      elevation: 10,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      width: 24, height: 24,
                      child: CircularProgressIndicator(color: Colors.black, strokeWidth: 3),
                    )
                        : Text(widget.existingUser.isVerified ? 'Update Profile' : 'Save & Verify Profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- Send Location Screen (New) ---
class SendLocationScreen extends StatefulWidget {
  final StudentProfile student;
  const SendLocationScreen({super.key, required this.student});

  @override
  State<SendLocationScreen> createState() => _SendLocationScreenState();
}

class _SendLocationScreenState extends State<SendLocationScreen> {
  double _mockLat = 0.0;
  double _mockLng = 0.0;
  String _status = 'Ready to fetch location';
  bool _isLoading = false;

  void _fetchMockLocation() {
    setState(() {
      _isLoading = true;
      _status = 'Fetching location...';
    });

    // Simulate fetching location (random location near default geofence)
    Future.delayed(const Duration(seconds: 2), () {
      final baseLat = StudentData().geofence.latitude;
      final baseLng = StudentData().geofence.longitude;

      // Generate a random location within ~1km of the base for mock check
      final random = (DateTime.now().millisecond % 200) / 10000;

      setState(() {
        _mockLat = baseLat + random;
        _mockLng = baseLng - random;
        _status = 'Location fetched:';
        _isLoading = false;
      });
    });
  }

  void _sendLocation() {
    if (_mockLat == 0.0 && _mockLng == 0.0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fetch location first.'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() { _isLoading = true; });

    // Update the in-memory data
    StudentData().updateStudentLocation(widget.student.userId, _mockLat, _mockLng);

    setState(() { _isLoading = false; });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Location updated successfully!'), backgroundColor: Colors.green),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Update Current Location'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: GlassCard(
            blur: 15,
            opacity: 0.2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Student: ${widget.student.name}', style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface)),
                const Divider(height: 30, thickness: 1.5),

                Text(_status, style: Theme.of(context).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),

                _buildLocationDisplay(colorScheme, 'Current Latitude', _mockLat),
                _buildLocationDisplay(colorScheme, 'Current Longitude', _mockLng),

                const SizedBox(height: 32),

                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _fetchMockLocation,
                  icon: const Icon(Icons.gps_fixed),
                  label: Text(_isLoading ? 'Fetching...' : 'Fetch Current GPS Location (Mock)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _isLoading || (_mockLat == 0.0 && _mockLng == 0.0) ? null : _sendLocation,
                  icon: const Icon(Icons.send),
                  label: const Text('Send Location to Server'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.secondary,
                    foregroundColor: Colors.black,
                  ),
                ),

                const SizedBox(height: 40),
                Text('Last Sent Location:', style: Theme.of(context).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w600)),
                _buildLocationDisplay(colorScheme, 'Last Latitude', widget.student.lastLatitude ?? 0.0),
                _buildLocationDisplay(colorScheme, 'Last Longitude', widget.student.lastLongitude ?? 0.0),

              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLocationDisplay(ColorScheme colorScheme, String label, double value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0),
      child: Card(
        elevation: 0,
        // FIX: Replaced .withOpacity with .withAlpha
        color: colorScheme.surfaceVariant.withAlpha((255 * 0.7).toInt()),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          leading: Icon(Icons.map, color: colorScheme.secondary, size: 30),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          trailing: Text(value.toStringAsFixed(6), style: Theme.of(context).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.bold, color: colorScheme.primary)),
        ),
      ),
    );
  }
}


// --- Admin Dashboard (Enhanced Tile Design) ---
class AdminDashboard extends StatelessWidget {
  final AdminUser user;
  const AdminDashboard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Welcome, ${user.name}!', style: Theme.of(context).textTheme.headlineMedium!.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
              const SizedBox(height: 30),
              GlassCard(
                opacity: 0.3,
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildDashboardTile(
                      context,
                      title: 'Create New Student Record',
                      icon: Icons.person_add,
                      onTap: () => Navigator.pushNamed(context, '/create_student'),
                    ),
                    _buildDashboardTile(
                      context,
                      title: 'Mark Student Attendance',
                      icon: Icons.fact_check,
                      onTap: () => Navigator.pushNamed(context, '/take_attendance', arguments: user.adminId),
                    ),
                    _buildDashboardTile(
                      context,
                      title: 'View All Students',
                      icon: Icons.groups,
                      onTap: () => Navigator.pushNamed(context, '/student_list'),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardTile(BuildContext context, {required String title, required IconData icon, required VoidCallback onTap}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        leading: Icon(icon, color: colorScheme.secondary, size: 36),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 20, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

// --- Super Admin Dashboard (Enhanced Tile Design) ---
class SuperAdminDashboard extends StatelessWidget {
  final AdminUser user;
  const SuperAdminDashboard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Super Admin Dashboard'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Welcome, ${user.name}!', style: Theme.of(context).textTheme.headlineMedium!.copyWith(color: Colors.white, fontWeight: FontWeight.w900)),
              const SizedBox(height: 30),
              GlassCard(
                opacity: 0.3,
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildDashboardTile(
                      context,
                      title: 'Create New Student Record',
                      icon: Icons.person_add,
                      onTap: () => Navigator.pushNamed(context, '/create_student'),
                    ),
                    _buildDashboardTile(
                      context,
                      title: 'Create Admin Account',
                      icon: Icons.person_add_alt_1,
                      onTap: () => Navigator.pushNamed(context, '/create_admin'),
                    ),
                    _buildDashboardTile(
                      context,
                      title: 'Set Geofencing Area',
                      icon: Icons.location_on_outlined,
                      onTap: () => Navigator.pushNamed(context, '/set_geofence'),
                    ),
                    _buildDashboardTile(
                      context,
                      title: 'View All Students & Attendance',
                      icon: Icons.groups,
                      onTap: () => Navigator.pushNamed(context, '/student_list', arguments: true),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                      icon: const Icon(Icons.logout),
                      label: const Text('Logout'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardTile(BuildContext context, {required String title, required IconData icon, required VoidCallback onTap}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        leading: Icon(icon, color: colorScheme.secondary, size: 36),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 20, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}

// --- Set Geofence Screen (New) ---
class SetGeofenceScreen extends StatefulWidget {
  const SetGeofenceScreen({super.key});

  @override
  State<SetGeofenceScreen> createState() => _SetGeofenceScreenState();
}

class _SetGeofenceScreenState extends State<SetGeofenceScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _latController;
  late TextEditingController _lngController;
  late TextEditingController _radiusController;

  @override
  void initState() {
    super.initState();
    final geofence = StudentData().geofence;
    _latController = TextEditingController(text: geofence.latitude.toString());
    _lngController = TextEditingController(text: geofence.longitude.toString());
    _radiusController = TextEditingController(text: geofence.radius.toString());
  }

  void _saveGeofence() {
    if (_formKey.currentState!.validate()) {
      final lat = double.tryParse(_latController.text);
      final lng = double.tryParse(_lngController.text);
      final radius = double.tryParse(_radiusController.text);

      if (lat != null && lng != null && radius != null && radius > 0) {
        StudentData().setGeofence(lat, lng, radius);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Geofence area set successfully!')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid input for coordinates or radius.'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
        appBar: AppBar(
          title: const Text('Set Geofencing Area'),
          backgroundColor: colorScheme.primary,
          foregroundColor: Colors.white,
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
              colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: GlassCard(
              blur: 15,
              opacity: 0.2,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Set Geo-Coordinates', style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface)),
                    const Divider(height: 30, thickness: 1.5),
                    TextFormField(
                      controller: _latController,
                      decoration: const InputDecoration(labelText: 'Center Latitude', prefixIcon: Icon(Icons.location_on)),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) => value!.isEmpty ? 'Latitude is required' : null,
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _lngController,
                      decoration: const InputDecoration(labelText: 'Center Longitude', prefixIcon: Icon(Icons.location_on)),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) => value!.isEmpty ? 'Longitude is required' : null,
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _radiusController,
                      decoration: const InputDecoration(labelText: 'Radius (Meters)', prefixIcon: Icon(Icons.donut_large)),
                      keyboardType: const TextInputType.numberWithOptions(decimal: false),
                      validator: (value) => (double.tryParse(value!) ?? 0) <= 0 ? 'Enter a valid radius > 0' : null,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _saveGeofence,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.secondary,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Save Geofence Settings'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    );
  }
}

// --- Create Student Screen ---
class CreateStudentScreen extends StatefulWidget {
  const CreateStudentScreen({super.key});

  @override
  State<CreateStudentScreen> createState() => _CreateStudentScreenState();
}

class _CreateStudentScreenState extends State<CreateStudentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _rollController = TextEditingController();

  void _createStudent() {
    if (_formKey.currentState!.validate()) {
      StudentData().createInitialStudent(
        userId: _idController.text,
        name: _nameController.text,
        rollNumber: _rollController.text,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Student ${_nameController.text} created successfully!')),
      );

      Future.delayed(const Duration(milliseconds: 500), () {
        Navigator.pop(context);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New Student Record'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: GlassCard(
            blur: 15,
            opacity: 0.2,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Admin Creation Form', style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface)),
                  const Divider(height: 30, thickness: 1.5),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Student Name', prefixIcon: Icon(Icons.person)),
                    validator: (value) => value!.isEmpty ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _idController,
                    decoration: const InputDecoration(labelText: 'Student ID', prefixIcon: Icon(Icons.fingerprint)),
                    validator: (value) => value!.isEmpty ? 'Student ID is required' : null,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _rollController,
                    decoration: const InputDecoration(labelText: 'Roll Number', prefixIcon: Icon(Icons.numbers)),
                    keyboardType: TextInputType.number,
                    validator: (value) => value!.isEmpty ? 'Roll Number is required' : null,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _createStudent,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.secondary,
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('Create Student Record'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// --- Student List Screen (Enhanced appearance) ---
class StudentListScreen extends StatelessWidget {
  final bool showAttendance;
  const StudentListScreen({super.key, this.showAttendance = false});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(showAttendance ? 'All Student Attendance & Location' : 'All Students'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: ValueListenableBuilder<StudentData>(
          valueListenable: _globalStudentDataNotifier,
          // FIX: The StudentData object is never null here, so data.students is safe.
          builder: (context, data, child) {
            final students = data.students;

            if (students.isEmpty) {
              return Center(
                child: GlassCard(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.person_off, size: 60, color: colorScheme.primary),
                      const SizedBox(height: 16),
                      Text('No students have been created by Admin yet.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: students.length,
              itemBuilder: (context, index) {
                final student = students[index];
                final attendanceCount = student.attendance.length;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Card(
                    // ENHANCEMENT: Increased elevation and added border for verified students
                    elevation: student.isVerified ? 8 : 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: student.isVerified
                          ? BorderSide(color: colorScheme.secondary.withAlpha((255 * 0.5).toInt()), width: 1.5)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      leading: CircleAvatar(
                        radius: 28,
                        // FIX: Replaced .withOpacity with .withAlpha
                        backgroundColor: colorScheme.primary.withAlpha((255 * 0.1).toInt()),
                        backgroundImage: student.profileImage != null ? FileImage(student.profileImage!) : null,
                        child: student.profileImage == null ? Icon(Icons.person, color: colorScheme.primary, size: 30) : null,
                      ),
                      title: Text(student.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      subtitle: Text('ID: ${student.userId} | Roll: ${student.rollNumber}\nVerified: ${student.isVerified ? 'Yes' : 'No'}',
                          style: TextStyle(color: student.isVerified ? Colors.green.shade700 : Colors.red.shade700)),
                      isThreeLine: true,
                      trailing: showAttendance
                          ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('$attendanceCount Days', style: TextStyle(fontWeight: FontWeight.w800, color: colorScheme.secondary, fontSize: 15)),
                          // ENHANCEMENT: Use a colorful container for better location status visibility
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: student.lastLatitude != null ? Colors.green.shade100 : Colors.red.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              student.lastLatitude != null ? 'Location Sent' : 'No Location',
                              style: TextStyle(fontSize: 11, color: student.lastLatitude != null ? Colors.green.shade700 : Colors.red.shade700, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      )
                          : const Icon(Icons.arrow_forward_ios, size: 20, color: Colors.grey),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          '/student_detail',
                          arguments: student,
                        );
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// --- Student Detail Screen (Enhanced appearance) ---
class StudentDetailScreen extends StatelessWidget {
  final StudentProfile student;
  const StudentDetailScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: Text('${student.name} Details'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: GlassCard(
            blur: 15.0,
            opacity: 0.2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildImageCard(context, 'Profile Image', student.profileImage),
                    const SizedBox(width: 20),
                    _buildImageCard(context, 'Live Selfie', student.selfieImage),
                  ],
                ),
                const Divider(height: 40, thickness: 1.5),

                _buildDetailTile(context, 'Full Name', student.name, Icons.person),
                _buildDetailTile(context, 'Verification Status', student.isVerified ? 'VERIFIED' : 'PENDING', student.isVerified ? Icons.check_circle : Icons.pending),
                const SizedBox(height: 20),

                _buildDetailTile(context, 'Mobile Number', student.mobileNumber.isEmpty ? 'N/A' : student.mobileNumber, Icons.phone),
                _buildDetailTile(context, 'Email', student.email.isEmpty ? 'N/A' : student.email, Icons.email),
                _buildDetailTile(context, 'Health Notes', student.healthNotes.isEmpty ? 'N/A' : student.healthNotes, Icons.medical_services_outlined),

                const SizedBox(height: 30),
                // ENHANCEMENT: Highlight Location Section
                Text('Last Reported Location (Admin View)',
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w900, color: colorScheme.secondary)),
                const SizedBox(height: 10),
                // ENHANCEMENT: Using the enhanced location tile
                _buildLocationTile(context, 'Latitude Value', student.lastLatitude),
                _buildLocationTile(context, 'Longitude Value', student.lastLongitude),

                const SizedBox(height: 30),
                Text('Attendance History (${student.attendance.length} Days)',
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w800, color: colorScheme.primary)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12.0,
                  runSpacing: 8.0,
                  children: student.attendance.map((date) {
                    return Chip(
                      label: Text('${date.day}/${date.month}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      // FIX: Replaced .withOpacity with .withAlpha
                      backgroundColor: colorScheme.secondary.withAlpha((255 * 0.2).toInt()),
                      side: BorderSide(color: colorScheme.secondary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    );
                  }).toList(),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageCard(BuildContext context, String title, File? imageFile) {
    return Expanded(
      child: Column(
        children: [
          // Accessing primaryColorDark which is set to shade800 safely
          Text(title, style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w700, color: Theme.of(context).primaryColorDark)),
          const SizedBox(height: 12),
          Container(
            height: 180,
            decoration: BoxDecoration(
              // FIX: Replaced .withOpacity with .withAlpha
              color: Theme.of(context).colorScheme.surfaceVariant.withAlpha((255 * 0.5).toInt()),
              borderRadius: BorderRadius.circular(16),
              // FIX: Replaced .withOpacity with .withAlpha
              border: Border.all(color: Theme.of(context).colorScheme.primary.withAlpha((255 * 0.5).toInt()), width: 2),
            ),
            child: imageFile != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(imageFile, fit: BoxFit.cover, width: double.infinity),
            )
                : const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailTile(BuildContext context, String label, String value, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colorScheme.secondary, size: 28),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelLarge!.copyWith(color: colorScheme.primary, fontWeight: FontWeight.w700)),
                Text(value, style: Theme.of(context).textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ENHANCEMENT: New function to prominently display Location in Card
  Widget _buildLocationTile(BuildContext context, String label, double? value) {
    final colorScheme = Theme.of(context).colorScheme;
    final displayValue = value == null ? 'N/A' : value.toStringAsFixed(6);
    final isAvailable = value != null && value != 0.0;

    return Card(
      // Higher elevation if location is available
      elevation: isAvailable ? 5 : 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        leading: Icon(
          label.contains('Latitude') ? Icons.map_sharp : Icons.map_outlined,
          color: isAvailable ? colorScheme.secondary : Colors.grey,
        ),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        trailing: Text(
            displayValue,
            style: Theme.of(context).textTheme.titleMedium!.copyWith(
              fontWeight: FontWeight.w900, // Extra bold for prominence
              color: isAvailable ? colorScheme.primary : Colors.red,
            )
        ),
      ),
    );
  }
}

// --- Take Attendance Screen (Enhanced appearance) ---
class TakeAttendanceScreen extends StatefulWidget {
  final String adminId;
  const TakeAttendanceScreen({super.key, required this.adminId});

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  final _studentIdController = TextEditingController();

  void _searchStudent() {
    _globalStudentDataNotifier.notifyListeners();
  }

  void _markAttendance(StudentProfile student) {
    StudentData().logAttendance(student.userId, DateTime.now());
    _globalStudentDataNotifier.notifyListeners();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Attendance marked for ${student.name}'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mark Attendance'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: GlassCard(
            blur: 15,
            opacity: 0.2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Admin ID: ${widget.adminId}', style: Theme.of(context).textTheme.titleMedium!.copyWith(color: colorScheme.primary, fontWeight: FontWeight.w700)),
                const Divider(height: 30, thickness: 1.5),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _studentIdController,
                        decoration: const InputDecoration(labelText: 'Student ID', prefixIcon: Icon(Icons.search)),
                        keyboardType: TextInputType.text,
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _searchStudent,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Icon(Icons.search, size: 28),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                ValueListenableBuilder<StudentData>(
                  valueListenable: _globalStudentDataNotifier,
                  builder: (context, data, child) {
                    final studentId = _studentIdController.text;
                    final currentStudent = data.students.firstWhereOrNull((s) => s.userId == studentId);

                    if (currentStudent != null) {
                      final currentIsAttended = currentStudent.attendance.any((d) =>
                      d.day == DateTime.now().day && d.month == DateTime.now().month && d.year == DateTime.now().year);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildStudentInfo(colorScheme, 'Name', currentStudent.name, Icons.person),
                          _buildStudentInfo(colorScheme, 'Roll Number', currentStudent.rollNumber, Icons.numbers),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: currentIsAttended ? null : () => _markAttendance(currentStudent),
                            icon: Icon(currentIsAttended ? Icons.check_circle : Icons.edit_calendar),
                            label: Text(currentIsAttended ? 'Attendance Already Marked' : 'Mark Attendance for Today'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: currentIsAttended ? Colors.grey : colorScheme.secondary,
                              foregroundColor: Colors.black,
                            ),
                          ),
                        ],
                      );
                    } else if (studentId.isNotEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text('No student found with ID: $studentId', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                        ),
                      );
                    }
                    return Center(
                        child: Text('Enter Student ID to search.', style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w600))
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStudentInfo(ColorScheme colorScheme, String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Card(
        elevation: 2,
        // FIX: Replaced .withOpacity with .withAlpha
        color: colorScheme.surfaceVariant.withAlpha((255 * 0.7).toInt()),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ListTile(
          leading: Icon(icon, color: colorScheme.primary, size: 30),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          subtitle: Text(value, style: Theme.of(context).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}


// --- Create Admin Screen (Enhanced appearance) ---
class CreateAdminScreen extends StatefulWidget {
  const CreateAdminScreen({super.key});

  @override
  State<CreateAdminScreen> createState() => _CreateAdminScreenState();
}

class _CreateAdminScreenState extends State<CreateAdminScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  UserRole _selectedRole = UserRole.admin;

  void _createAdmin() {
    if (_formKey.currentState!.validate()) {
      final newAdmin = AdminUser(
        adminId: _idController.text,
        name: _nameController.text,
        role: _selectedRole,
      );

      StudentData().addAdmin(newAdmin);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${newAdmin.name} (${newAdmin.role.toString().split('.').last}) created successfully!')),
      );

      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // FIX: primaryColor is a MaterialColor
    final primaryMaterialColor = Theme.of(context).primaryColor as MaterialColor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New Admin/Super Admin'),
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            // FIX: .shade700/.shade500 getters are now safely accessed on the MaterialColor.
            colors: [primaryMaterialColor.shade700, primaryMaterialColor.shade500, colorScheme.background],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: GlassCard(
            blur: 15,
            opacity: 0.2,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('New Admin Account', style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontWeight: FontWeight.w900, color: colorScheme.onSurface)),
                  const Divider(height: 30, thickness: 1.5),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Admin Name', prefixIcon: Icon(Icons.badge)),
                    validator: (value) => value!.isEmpty ? 'Name is required' : null,
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _idController,
                    decoration: const InputDecoration(labelText: 'Admin ID', prefixIcon: Icon(Icons.vpn_key)),
                    validator: (value) => value!.isEmpty ? 'Admin ID is required' : null,
                  ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<UserRole>(
                    decoration: const InputDecoration(labelText: 'Select Role', prefixIcon: Icon(Icons.shield_outlined)),
                    value: _selectedRole,
                    items: UserRole.values
                        .where((role) => role != UserRole.student)
                        .map((role) => DropdownMenuItem(
                      value: role,
                      child: Text(role.toString().split('.').last.replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m.group(0)}').trim()),
                    ))
                        .toList(),
                    onChanged: (UserRole? newValue) {
                      setState(() {
                        _selectedRole = newValue!;
                      });
                    },
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _createAdmin,
                    style: ElevatedButton.styleFrom(backgroundColor: colorScheme.secondary, foregroundColor: Colors.black),
                    child: const Text('Create Account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


// =========================================================================
// 4. MAIN APPLICATION SETUP
// =========================================================================

void main() {
  runApp(const StudentVerificationApp());
}

class StudentVerificationApp extends StatelessWidget {
  const StudentVerificationApp({super.key});

  @override
  Widget build(BuildContext context) {
    // FIX: Define primaryColor as a MaterialColor (like Colors.indigo) to safely use .shade700/500/800
    final MaterialColor primaryColor = Colors.indigo;
    // Secondary color based on Teal A400
    final Color secondaryColor = const Color(0xFF1DE9B6);
    // Background color based on Indigo 50
    final Color backgroundColor = const Color(0xFFE8EAF6);

    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      background: backgroundColor,
      surface: Colors.white,
      onSurface: Colors.grey.shade900,
      surfaceVariant: Colors.indigo.shade50,
    );

    return MaterialApp(
      title: 'Student Verification Portal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        // FIX: Add primaryColor to ThemeData for access to shades via Theme.of(context).primaryColor
        primaryColor: primaryColor,
        // Define primaryColorDark to safely use it in sub-widgets
        primaryColorDark: primaryColor.shade800,
        // Use a consistent, modern font
        textTheme: GoogleFonts.interTextTheme(
          Theme.of(context).textTheme,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          // FIX: Replaced .withOpacity with .withAlpha
          fillColor: colorScheme.surface.withAlpha((255 * 0.8).toInt()),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.0),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.0),
            // FIX: Replaced .withOpacity with .withAlpha
            borderSide: BorderSide(color: colorScheme.primary.withAlpha((255 * 0.5).toInt()), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.0),
            // Accessing shade800 safely
            borderSide: BorderSide(color: primaryColor.shade800, width: 2.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.0),
            borderSide: const BorderSide(color: Colors.red, width: 2.0),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          // Accessing shade800 safely
          labelStyle: TextStyle(fontWeight: FontWeight.w600, color: primaryColor.shade800),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 58),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18.0)),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            elevation: 8,
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              // FIX: Replaced .withOpacity with .withAlpha
              side: BorderSide(color: colorScheme.primary.withAlpha((255 * 0.5).toInt()), width: 1.5),
              textStyle: const TextStyle(fontWeight: FontWeight.w600),
            )
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
      ),

      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        // Student Routes
        '/verification': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as StudentProfile;
          return VerificationScreen(existingUser: args);
        },
        '/send_location': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as StudentProfile;
          return SendLocationScreen(student: args);
        },
        // Admin Routes
        '/admin_dashboard': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as AdminUser;
          return AdminDashboard(user: args);
        },
        '/super_admin_dashboard': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as AdminUser;
          return SuperAdminDashboard(user: args);
        },
        '/set_geofence': (context) => const SetGeofenceScreen(),
        '/create_admin': (context) => const CreateAdminScreen(),
        '/create_student': (context) => const CreateStudentScreen(),
        '/take_attendance': (context) {
          final adminId = ModalRoute.of(context)!.settings.arguments as String;
          return TakeAttendanceScreen(adminId: adminId);
        },
        // Shared Routes
        '/student_list': (context) {
          final bool showAttendance = ModalRoute.of(context)?.settings.arguments as bool? ?? false;
          return StudentListScreen(showAttendance: showAttendance);
        },
        '/student_detail': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as StudentProfile;
          return StudentDetailScreen(student: args);
        },
      },
    );
  }
}