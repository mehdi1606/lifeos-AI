import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/theme/colors.dart';
import '../../providers/auth_provider.dart';
import '../../core/utils/validators.dart';
import '../../core/utils/helpers.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _professionController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _professionController = TextEditingController(text: user?.profession ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _professionController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.updateProfile(
      name: _nameController.text.trim(),
      profession: _professionController.text.trim(),
    );

    setState(() {
      _isLoading = false;
    });

    if (!mounted) return;

    if (success) {
      Helpers.showSnackBar(context, 'Profile updated successfully');
      Navigator.pop(context);
    } else {
      Helpers.showSnackBar(
        context,
        authProvider.errorMessage ?? 'Failed to update profile',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Profile picture
              Consumer<AuthProvider>(
                builder: (context, authProvider, child) {
                  final user = authProvider.user;
                  return GestureDetector(
                    onTap: () {
                      // Pick image
                    },
                    child: Stack(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            shape: BoxShape.circle,
                          ),
                          child: user?.photoUrl != null
                              ? ClipOval(
                                  child: Image.network(
                                    user!.photoUrl!,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    Helpers.getInitials(user?.name ?? 'User'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 32,
                                    ),
                                  ),
                                ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark
                                    ? AppColors.backgroundDark
                                    : AppColors.backgroundLight,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 32),

              // Name field
              CustomTextField(
                label: 'Full Name',
                hint: 'Enter your full name',
                controller: _nameController,
                prefixIcon: Icons.person_outline,
                validator: Validators.validateName,
                textCapitalization: TextCapitalization.words,
              ),

              const SizedBox(height: 20),

              // Email field (read-only)
              Consumer<AuthProvider>(
                builder: (context, authProvider, child) {
                  return CustomTextField(
                    label: 'Email',
                    hint: '',
                    controller: TextEditingController(
                      text: authProvider.user?.email ?? '',
                    ),
                    prefixIcon: Icons.email_outlined,
                    enabled: false,
                  );
                },
              ),

              const SizedBox(height: 20),

              // Profession field
              CustomTextField(
                label: 'Profession',
                hint: 'e.g., Software Developer, Student',
                controller: _professionController,
                prefixIcon: Icons.work_outline,
              ),

              const SizedBox(height: 32),

              // Save button
              CustomButton(
                text: 'Save Changes',
                onPressed: _saveProfile,
                isLoading: _isLoading,
                icon: Icons.save,
              ),

              const SizedBox(height: 16),

              // Delete account
              TextButton(
                onPressed: () async {
                  final confirmed = await Helpers.showConfirmDialog(
                    context,
                    title: 'Delete Account',
                    message:
                        'Are you sure you want to delete your account? This action cannot be undone and all your data will be permanently deleted.',
                    confirmText: 'Delete Account',
                    isDestructive: true,
                  );

                  if (!confirmed || !mounted) return;

                  final authProvider = context.read<AuthProvider>();
                  final success = await authProvider.deleteAccount();

                  if (!mounted) return;

                  if (success) {
                    // Navigate to login
                  } else {
                    Helpers.showSnackBar(
                      context,
                      authProvider.errorMessage ?? 'Failed to delete account',
                      isError: true,
                    );
                  }
                },
                child: const Text(
                  'Delete Account',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
