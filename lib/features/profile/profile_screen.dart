import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/localization_service.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/app_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _pickPhoto(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 80);
      if (x != null) await auth.setPhotoPath(x.path);
    } catch (_) {
      if (context.mounted) showAppSnack(context, 'err_generic');
    }
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.trr('logout')),
        content: Text(ctx.trr('logout_confirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.trr('cancel'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.trr('logout'))),
        ],
      ),
    );
    if (ok == true && context.mounted) await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final u = auth.user;
    final photo = auth.photoPath;
    Widget tile(IconData i, String key, String route) => ListTile(
          leading: Icon(i, color: AppColors.teal),
          title: Text(context.tr(key), style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push(route),
        );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav_profile'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: Stack(children: [
              AvatarCircle(name: u?.name ?? '', size: 96, image: (photo != null && File(photo).existsSync()) ? FileImage(File(photo)) : null),
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: InkWell(
                  onTap: () => _pickPhoto(context),
                  child: const CircleAvatar(radius: 16, backgroundColor: AppColors.teal, child: Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Center(child: Text(u?.name ?? '', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
          Center(child: Text(u?.email ?? '', style: const TextStyle(color: AppColors.textMuted))),
          Center(child: Text(u?.phone ?? '', style: const TextStyle(color: AppColors.textMuted))),
          if (u != null) Center(child: Text('${context.tr('member_since')} ${Fmt.date(u.createdAt)}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12))),
          const SizedBox(height: 20),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              tile(Icons.edit_outlined, 'edit_profile', '/edit-profile'),
              tile(Icons.lock_outline, 'change_password', '/change-password'),
              tile(Icons.pin_outlined, 'change_pin', '/change-pin'),
              tile(Icons.settings_outlined, 'settings', '/settings'),
              tile(Icons.help_outline_rounded, 'help_support', '/help'),
              tile(Icons.info_outline_rounded, 'about', '/about'),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.error),
              title: Text(context.tr('logout'), style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
              onTap: () => _logout(context),
            ),
          ),
        ]),
      ),
    );
  }
}
