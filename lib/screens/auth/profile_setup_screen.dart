import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/common/avatar_uploader.dart';
import '../../widgets/common/hloppl_text_field.dart';
import '../../providers/config_provider.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _bio = TextEditingController();
  String? _gender;
  final Set<String> _interests = {};

  static const _genders = ['male', 'female', 'non-binary', 'prefer_not_to_say'];

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_gender == null) {
      _snack('Please select your gender');
      return;
    }
    final ok = await ref.read(authProvider.notifier).completeProfile(
          fullName: _name.text.trim(),
          age: int.parse(_age.text.trim()),
          gender: _gender!,
          interests: _interests.toList(),
          bio: _bio.text.trim().isEmpty ? null : _bio.text.trim(),
        );
    if (!mounted) return;
    if (!ok) _snack(ref.read(authProvider).error ?? 'Could not save profile');
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(authProvider.select((s) => s.isLoading));

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.tertiary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_outline, color: AppColors.primary, size: 28),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tell us about you',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Help the community get to know the\nperson behind the vibe.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: AppColors.subtleText,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(
                        child: Column(
                          children: [
                            AvatarUploader(radius: 44),
                            SizedBox(height: 8),
                            Text(
                              'Upload Photo',
                              style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      HlopplTextField(
                        label: 'Full Name',
                        hint: 'Alex Rivera',
                        controller: _name,
                        validator: (v) => Validators.required(v, 'Full name'),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: HlopplTextField(
                              label: 'Age',
                              hint: '24',
                              controller: _age,
                              keyboardType: TextInputType.number,
                              validator: Validators.age,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(child: _genderDropdown()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Bio',
                        style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.onSurface),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _bio,
                        maxLines: 4,
                        maxLength: ref.watch(appConfig).maxBioLength,
                        decoration: const InputDecoration(
                          hintText: 'Tell us about your interests, passions, and what brings you to vibe...',
                          hintStyle: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.mutedText),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _interestsCard(),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _submit,
                    child: isLoading
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Finish'),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Interest picker. Optional — the backend takes `interests` as an optional
  /// array, and the screen previously validated a 3-tag minimum while offering
  /// no way to pick any, which made the form impossible to submit.
  Widget _interestsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Gathering Tags',
                style: TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.onSurface),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.tertiary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Optional',
                  style: TextStyle(fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Select interests to discover related events and people.',
            style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: AppColors.subtleText),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // Interests come from GET /api/config (admin-managed), falling back
              // to the compiled list when config has never loaded.
              ...ref.watch(appConfig).interests.map((option) {
                final tag = option.value;
                final selected = _interests.contains(tag);
                return GestureDetector(
                  onTap: () => setState(() =>
                      selected ? _interests.remove(tag) : _interests.add(tag)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : Colors.transparent,
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      option.label,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: selected ? Colors.white : AppColors.onSurface,
                      ),
                    ),
                  ),
                );
              }),
              GestureDetector(
                onTap: _showAddCustomInterest,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    '+ Add Custom',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.onSurface),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddCustomInterest() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Custom Interest'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'e.g. Photography'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final tag = controller.text.trim();
              if (tag.isNotEmpty) {
                setState(() => _interests.add(tag));
              }
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _genderDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gender',
          style: TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.onSurface),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: _gender,
          isExpanded: true,
          hint: const Text('Select', style: TextStyle(fontFamily: 'Inter', fontSize: 14, color: AppColors.mutedText)),
          items: _genders
              .map((g) => DropdownMenuItem(value: g, child: Text(_label(g))))
              .toList(),
          selectedItemBuilder: (context) => _genders
              .map((g) => Text(_label(g), maxLines: 1, overflow: TextOverflow.ellipsis))
              .toList(),
          onChanged: (v) => setState(() => _gender = v),
        ),
      ],
    );
  }

  String _label(String g) => switch (g) {
        'male' => 'Male',
        'female' => 'Female',
        'non-binary' => 'Non-binary',
        _ => 'Prefer not to say',
      };
}
