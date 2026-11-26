import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/colors.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/services/database_backup_service.dart';
import '../../../../core/database/db_balls.dart';

class SettingsPage extends ConsumerWidget {
  /// When set, shows a "Reset Tournament" section for this tournament.
  final int? tournamentId;
  const SettingsPage({this.tournamentId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeModeProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: AppBar(title: const Text('Settings'), backgroundColor: const Color(0xFF2E4172), foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionHeader('THEME'),
          Card(
            color: AppColors.cardBackground,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: SwitchListTile(
              value: isDark,
              onChanged: (v) async {
                ref.read(themeModeProvider.notifier).state = v;
                await setDarkMode(v);
              },
              title: Text('Dark Mode', style: TextStyle(color: AppColors.textPrimary)),
              subtitle: Text(isDark ? 'Dark theme is on' : 'Light theme is on', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              activeThumbColor: const Color(0xFFFBC02D),
            ),
          ),
          const SizedBox(height: 24),

          _sectionHeader('DATABASE'),
          _actionTile(
            context,
            icon: Icons.backup,
            title: 'Backup Database',
            subtitle: 'Save a copy of all your data to a file',
            onTap: () => _backupOrExport(context, 'Backup'),
          ),
          _actionTile(
            context,
            icon: Icons.ios_share,
            title: 'Export Database',
            subtitle: 'Save your data to share or move to another device',
            onTap: () => _backupOrExport(context, 'Export'),
          ),
          _actionTile(
            context,
            icon: Icons.restore,
            title: 'Restore Database',
            subtitle: 'Replace all current data from a backup file',
            onTap: () => _restoreOrImport(context, 'Restore'),
            destructive: true,
          ),
          _actionTile(
            context,
            icon: Icons.file_upload,
            title: 'Import Database',
            subtitle: 'Replace all current data from a database file',
            onTap: () => _restoreOrImport(context, 'Import'),
            destructive: true,
          ),

          if (tournamentId != null) ...[
            const SizedBox(height: 24),
            _sectionHeader('THIS TOURNAMENT'),
            _actionTile(
              context,
              icon: Icons.restart_alt,
              title: 'Reset Tournament',
              subtitle: 'Delete all teams, players, fixtures & matches — keeps tournament settings',
              onTap: () => _resetTournament(context),
              destructive: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(title, style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
      );

  Widget _actionTile(BuildContext context, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap, bool destructive = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: AppColors.cardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: destructive ? Colors.redAccent : const Color(0xFFFBC02D)),
        title: Text(title, style: TextStyle(color: destructive ? Colors.redAccent : AppColors.textPrimary)),
        subtitle: Text(subtitle, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        onTap: onTap,
      ),
    );
  }

  Future<void> _backupOrExport(BuildContext context, String actionLabel) async {
    try {
      final path = await DatabaseBackupService.backupOrExportDatabase();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(path == null ? '$actionLabel cancelled' : 'Saved to $path')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$actionLabel failed: $e')));
    }
  }

  Future<void> _restoreOrImport(BuildContext context, String actionLabel) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Text('$actionLabel Database', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'This will REPLACE all current tournaments, teams, players, fixtures and matches with the contents of the selected file. This cannot be undone.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(actionLabel, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final restored = await DatabaseBackupService.restoreOrImportDatabase();
      if (!context.mounted) return;
      if (!restored) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$actionLabel cancelled')));
        return;
      }
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: Text('Restored', style: TextStyle(color: AppColors.textPrimary)),
          content: Text('Database restored. Please close and reopen the app for the change to take effect.', style: TextStyle(color: AppColors.textSecondary)),
          actions: [
            ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$actionLabel failed: $e')));
    }
  }

  Future<void> _resetTournament(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        title: Text('Reset Tournament', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'This will delete all teams, players, fixtures and matches for this tournament. The tournament and its settings will be kept. This cannot be undone.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true || tournamentId == null) return;

    await DBBalls.instance.resetTournament(tournamentId!);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tournament reset')));
    Navigator.pop(context);
  }
}
