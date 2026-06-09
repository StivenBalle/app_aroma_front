import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/routes/app_router.dart';
import '../../../core/utils/logout_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/loyalty_provider.dart';
import '../../widgets/common/app_logo.dart';
import '../../widgets/common/custom_text_field.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            _ProfileHeader(
                name: user?.name ?? 'Usuario',
                email: user?.email ?? '',
                phone: user?.phone,
                avatarUrl: user?.avatarUrl),
            const SizedBox(height: 12),
            _MenuSection(),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatefulWidget {
  final String name;
  final String email;
  final String? phone;
  final String? avatarUrl;
  const _ProfileHeader(
      {required this.name, required this.email, this.phone, this.avatarUrl});

  @override
  State<_ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<_ProfileHeader> {
  bool _uploadingAvatar = false;

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 85, maxWidth: 400);
    if (picked == null) return;
    setState(() => _uploadingAvatar = true);
    try {
      final api = context.read<ApiClient>();
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(picked.path, filename: picked.name),
      });
      final resp = await Dio().post(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.uploadAvatar}',
        data: formData,
        options: Options(headers: {
          'Authorization': 'Bearer ${await api.getToken()}',
        }),
      );
      final updatedUser = resp.data['data'] ?? resp.data;
      final avatarUrl = updatedUser['avatarUrl'] as String?;
      if (avatarUrl != null && mounted) {
        context.read<AuthProvider>().updateAvatar(avatarUrl);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Error al subir la foto'),
              backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loyalty = context.watch<LoyaltyProvider>();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0D0B09), AppColors.espresso],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: () => context.pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.espressoMedium,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.gold.withOpacity(0.3), width: 1),
                  ),
                  child: const Icon(Icons.arrow_back_ios_rounded,
                      color: AppColors.goldLight, size: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Stack(
              children: [
                // Avatar: foto del usuario si existe, si no el logo de la app
                GestureDetector(
                  onTap: _pickAvatar,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold, width: 2),
                    ),
                    child: ClipOval(
                      child: _uploadingAvatar
                          ? Container(
                              color: AppColors.espressoMedium,
                              child: const Center(
                                child: CircularProgressIndicator(
                                    color: AppColors.gold, strokeWidth: 2),
                              ),
                            )
                          : widget.avatarUrl != null &&
                                  widget.avatarUrl!.isNotEmpty
                              ? Image.network(
                                  widget.avatarUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      AppLogo(size: 90, borderWidth: 0, padding: 4),
                                )
                              : AppLogo(size: 90, borderWidth: 0, padding: 4),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: _pickAvatar,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            colors: [AppColors.goldLight, AppColors.goldDark]),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt_outlined,
                          size: 14, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ShaderMask(
              shaderCallback: (b) => AppColors.goldGradient.createShader(b),
              child: Text(widget.name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 4),
            Text(widget.email,
                style: TextStyle(
                    color: AppColors.goldLight.withOpacity(0.6),
                    fontSize: 13)),
            if (widget.phone != null) ...[
              const SizedBox(height: 2),
              Text(widget.phone!,
                  style: TextStyle(
                      color: AppColors.goldLight.withOpacity(0.5),
                      fontSize: 12)),
            ],
            const SizedBox(height: 10),

            // ── Código de referido ────────────────────────────────
            if (context.read<AuthProvider>().user?.referralCode != null)
              _ReferralBadge(
                code: context.read<AuthProvider>().user!.referralCode!,
              ),
            const SizedBox(height: 10),

            // ── Resumen de puntos ─────────────────────────────────
            GestureDetector(
              onTap: () => context.push(AppRoutes.loyalty),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.espressoMedium,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.gold.withOpacity(0.3), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                        color: AppColors.gold, size: 18),
                    const SizedBox(width: 8),
                    Text('${loyalty.points} puntos · Nivel ${loyalty.tier}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right_rounded,
                        color: AppColors.goldLight, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfile(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final nameCtrl = TextEditingController(text: auth.user?.name ?? '');
    final phoneCtrl = TextEditingController(text: auth.user?.phone ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(28)),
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
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            const Text('Editar perfil',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 18)),
            const SizedBox(height: 20),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre completo',
                prefixIcon: Icon(Icons.person_outline_rounded,
                    color: AppColors.gold, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Teléfono',
                prefixIcon: Icon(Icons.phone_outlined,
                    color: AppColors.gold, size: 20),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Perfil actualizado'),
                        backgroundColor: AppColors.espresso,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Guardar cambios',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    final items = [
      _MenuItemData(
        icon: Icons.person_outline_rounded,
        title: AppStrings.account,
        subtitle: AppStrings.accountSub,
        onTap: () => _showAccountSheet(context),
      ),
      _MenuItemData(
        icon: Icons.star_outline_rounded,
        title: 'Puntos y recompensas',
        subtitle: 'Gestiona tus puntos y beneficios',
        onTap: () => context.push(AppRoutes.loyalty),
      ),
      _MenuItemData(
        icon: Icons.location_on_outlined,
        title: 'Mis direcciones',
        subtitle: 'Gestiona tus direcciones de entrega',
        onTap: () => context.push(AppRoutes.addresses),
      ),
      _MenuItemData(
        icon: Icons.notifications_outlined,
        title: AppStrings.notifications,
        subtitle: AppStrings.notificationsSub,
        onTap: () => context.push(AppRoutes.notifications),
      ),
      _MenuItemData(
        icon: Icons.storefront_outlined,
        title: AppStrings.branches,
        subtitle: 'Encuentra tu sucursal más cercana',
        onTap: () => context.push(AppRoutes.branches),
      ),
      _MenuItemData(
        icon: Icons.history_edu_outlined,
        title: AppStrings.about,
        subtitle: 'Conoce nuestra historia',
        onTap: () => context.push(AppRoutes.about),
      ),
      _MenuItemData(
        icon: Icons.shield_outlined,
        title: AppStrings.privacyPolicy,
        subtitle: AppStrings.privacyPolicySub,
        onTap: () => context.push(AppRoutes.terms),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: _MenuItem(data: item),
              )),
          const SizedBox(height: 12),
          _logoutTile(context, auth),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showAccountSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(28)),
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
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Text('Gestión de cuenta',
                style: GoogleFonts.bebasNeue(
                    fontSize: 22,
                    color: AppColors.textPrimary,
                    letterSpacing: 1.5)),
            const SizedBox(height: 4),
            const Text('Gestiona y protege tu cuenta',
                style:
                    TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            _AccountOption(
              icon: Icons.edit_outlined,
              title: 'Editar perfil',
              subtitle: 'Actualiza tu nombre y teléfono',
              onTap: () {
                Navigator.of(context).pop();
                _showEditProfileSheet(context);
              },
            ),
            const SizedBox(height: 8),
            _AccountOption(
              icon: Icons.lock_reset_rounded,
              title: 'Cambiar contraseña',
              subtitle: 'Actualiza tu contraseña de acceso',
              onTap: () {
                Navigator.of(context).pop();
                _showChangePasswordSheet(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePasswordSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ChangePasswordSheet(),
    );
  }

  void _showEditProfileSheet(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final api = context.read<ApiClient>();
    final nameCtrl = TextEditingController(text: auth.user?.name ?? '');
    final phoneCtrl = TextEditingController(text: auth.user?.phone ?? '');
    bool saving = false;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(28)),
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
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            const Text('Editar perfil',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 18)),
            const SizedBox(height: 20),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre completo',
                prefixIcon: Icon(Icons.person_outline_rounded,
                    color: AppColors.gold, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              decoration: const InputDecoration(
                labelText: 'Teléfono (10 dígitos)',
                prefixIcon: Icon(Icons.phone_outlined,
                    color: AppColors.gold, size: 20),
                counterText: '',
              ),
            ),
            if (errorMsg != null) ...[
              const SizedBox(height: 8),
              Text(errorMsg!,
                  style: const TextStyle(
                      color: AppColors.error, fontSize: 12)),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          final phone = phoneCtrl.text.trim();
                          if (name.isEmpty) {
                            setModal(() => errorMsg = 'El nombre es requerido');
                            return;
                          }
                          if (phone.isNotEmpty && phone.length != 10) {
                            setModal(() => errorMsg =
                                'El teléfono debe tener exactamente 10 dígitos');
                            return;
                          }
                          setModal(() { saving = true; errorMsg = null; });
                          try {
                            await api.patch('/users/me', data: {
                              'name': name,
                              if (phone.isNotEmpty) 'phone': phone,
                            });
                            // Recargar perfil actualizado desde el API
                            await auth.refreshUser();
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Perfil actualizado'),
                                  backgroundColor: AppColors.success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } on DioException catch (e) {
                            setModal(() {
                              saving = false;
                              errorMsg = e.message ?? 'Error al guardar';
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Guardar cambios',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ),
          ],
        ),
        ), // cierra StatefulBuilder
      ),
    );
  }

  Widget _logoutTile(BuildContext context, AuthProvider auth) {
    return ListTile(
      onTap: () => showLogoutConfirm(context),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      tileColor: AppColors.error.withOpacity(0.05),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.logout_rounded,
            color: AppColors.error, size: 20),
      ),
      title: const Text(AppStrings.logout,
          style: TextStyle(
              color: AppColors.error, fontWeight: FontWeight.w600)),
    );
  }
}

class _MenuItemData {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _MenuItemData(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});
}

class _AccountOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _AccountOption(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding:
          const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      tileColor: AppColors.surfaceVariant,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: AppColors.goldGradient,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
      title: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.textPrimary)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: AppColors.textHint),
    );
  }
}

class _ChangePasswordSheet extends StatefulWidget {
  const _ChangePasswordSheet();

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final current = _currentCtrl.text;
    final newPass = _newCtrl.text;
    final confirm = _confirmCtrl.text;

    if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      setState(() => _error = 'Todos los campos son requeridos');
      return;
    }
    if (newPass.length < 6) {
      setState(() => _error = 'La nueva contraseña debe tener al menos 6 caracteres');
      return;
    }
    if (newPass != confirm) {
      setState(() => _error = 'Las contraseñas no coinciden');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final api = context.read<ApiClient>();
      await api.patch(
        ApiEndpoints.changePassword,
        data: {'currentPassword': current, 'newPassword': newPass},
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contraseña actualizada correctamente'),
          backgroundColor: AppColors.success,
        ),
      );
    } on DioException catch (e) {
      final msg = e.response?.data?['message'] ??
          'Error al cambiar la contraseña';
      setState(() => _error = msg is List ? msg.first : msg.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                ShaderMask(
                  shaderCallback: (b) =>
                      AppColors.goldGradient.createShader(b),
                  child: const Icon(Icons.lock_reset_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 10),
                const Text('Cambiar contraseña',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 18)),
              ],
            ),
            const SizedBox(height: 20),
            AppTextField(
              hint: '••••••••',
              label: 'Contraseña actual',
              controller: _currentCtrl,
              obscure: true,
              prefixIcon:
                  const Icon(Icons.lock_outline, size: 20),
            ),
            const SizedBox(height: 12),
            AppTextField(
              hint: '••••••••',
              label: 'Nueva contraseña',
              controller: _newCtrl,
              obscure: true,
              prefixIcon:
                  const Icon(Icons.lock_open_outlined, size: 20),
            ),
            const SizedBox(height: 12),
            AppTextField(
              hint: '••••••••',
              label: 'Confirmar nueva contraseña',
              controller: _confirmCtrl,
              obscure: true,
              prefixIcon:
                  const Icon(Icons.lock_open_outlined, size: 20),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        color: AppColors.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!,
                          style: const TextStyle(
                              color: AppColors.error, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.goldGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Guardar contraseña',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final _MenuItemData data;
  const _MenuItem({required this.data});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: data.onTap,
      contentPadding:
          const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.espresso, AppColors.espressoMedium]),
          borderRadius: BorderRadius.circular(10),
        ),
        child: ShaderMask(
          shaderCallback: (b) => AppColors.goldGradient.createShader(b),
          child: Icon(data.icon, color: Colors.white, size: 20),
        ),
      ),
      title: Text(data.title,
          style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: AppColors.textPrimary)),
      subtitle: Text(data.subtitle,
          style: const TextStyle(
              fontSize: 12, color: AppColors.textHint)),
      trailing: const Icon(Icons.chevron_right_rounded,
          color: AppColors.textHint),
    );
  }
}

// ── Badge de código de referido ───────────────────────────────────────────────
class _ReferralBadge extends StatelessWidget {
  final String code;
  const _ReferralBadge({required this.code});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: code));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Código copiado al portapapeles'),
              backgroundColor: AppColors.espresso,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.espressoMedium,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.gold.withOpacity(0.25), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.card_giftcard_outlined,
                color: AppColors.goldLight, size: 16),
            const SizedBox(width: 8),
            Text('Mi código: $code',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
            const SizedBox(width: 8),
            const Icon(Icons.copy_rounded,
                color: AppColors.goldLight, size: 14),
          ],
        ),
      ),
    );
  }
}
