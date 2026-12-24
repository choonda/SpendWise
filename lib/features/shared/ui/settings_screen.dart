import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers/profile_provider.dart';
import '../../../core/providers/security_provider.dart';
import '../../ledger/providers/transactions_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  void _showEditProfileDialog(BuildContext context, String currentUsername) {
    final controller = TextEditingController(text: currentUsername);
    final primaryColor = const Color(0xFF1968C3);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Edit Profile',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Username',
              style: GoogleFonts.outfit(fontSize: 12, color: const Color(0xFF6B7280), fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: controller,
              style: GoogleFonts.outfit(fontSize: 14, color: const Color(0xFF1F2937)),
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Enter username',
                hintStyle: GoogleFonts.outfit(color: const Color(0xFF9CA3AF)),
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: primaryColor, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(color: const Color(0xFF6B7280), fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                ref.read(usernameProvider.notifier).updateUsername(newName);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Username updated to $newName'),
                    backgroundColor: primaryColor,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              elevation: 0,
            ),
            child: Text(
              'Save',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _exportTransactions(WidgetRef ref) async {
    final transactions = ref.read(transactionsProvider).value ?? [];
    final primaryColor = const Color(0xFF1968C3);

    if (transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No transactions to export.')),
      );
      return;
    }

    // Build CSV Content
    final csvBuffer = StringBuffer();
    // Headers
    csvBuffer.writeln('Date,Time,Type,Category,Amount,Currency,Note');

    for (var tx in transactions) {
      final dateStr = '${tx.createdAt.year}-${tx.createdAt.month.toString().padLeft(2, '0')}-${tx.createdAt.day.toString().padLeft(2, '0')}';
      final timeStr = '${tx.createdAt.hour.toString().padLeft(2, '0')}:${tx.createdAt.minute.toString().padLeft(2, '0')}';
      final typeStr = tx.type.name.toUpperCase();
      final categoryStr = tx.category.replaceAll('"', '""'); // Escape quotes
      final amountStr = tx.amount.toString();
      final noteStr = (tx.note ?? '').replaceAll('"', '""');

      csvBuffer.writeln('$dateStr,$timeStr,$typeStr,"$categoryStr",$amountStr,${tx.currency},"$noteStr"');
    }

    try {
      final csvContent = csvBuffer.toString();
      if (kIsWeb) {
        final Uri url = Uri.parse('data:text/csv;charset=utf-8,${Uri.encodeComponent(csvContent)}');
        await launchUrl(url);
      } else {
        final dir = await getTemporaryDirectory();
        final now = DateTime.now();
        final stamp =
            '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
        final file = File('${dir.path}${Platform.pathSeparator}spendwise_transactions_$stamp.csv');
        await file.writeAsString(csvContent);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path)],
            text: 'SpendWise Transactions Export',
          ),
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Transactions exported successfully!'),
          backgroundColor: primaryColor,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final username = ref.watch(usernameProvider);
    final isBiometricLockEnabled = ref.watch(biometricLockProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F4F6),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF1F2937), size: 24),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Settings',
          style: GoogleFonts.outfit(
            color: const Color(0xFF1F2937),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          children: [
            // General Category
            _buildCategoryHeader('General'),
            const SizedBox(height: 8),
            _buildSettingsCard([
              _buildSettingsRow(
                context,
                icon: Icons.person_outline_rounded,
                title: 'Edit Profile',
                subtitle: 'Update username',
                onTap: () => _showEditProfileDialog(context, username),
              ),
            ]),
            const SizedBox(height: 24),

            // Security Category
            _buildCategoryHeader('Security'),
            const SizedBox(height: 8),
            _buildSettingsCard([
              _buildSettingsToggleRow(
                icon: Icons.fingerprint_rounded,
                title: 'Biometric Lock',
                subtitle: 'Require fingerprint, Face ID, or PIN to unlock',
                value: isBiometricLockEnabled,
                onChanged: (val) => ref.read(biometricLockProvider.notifier).setEnabled(val),
              ),
            ]),
            const SizedBox(height: 24),

            // Data Category
            _buildCategoryHeader('Data'),
            const SizedBox(height: 8),
            _buildSettingsCard([
              _buildSettingsRow(
                context,
                icon: Icons.file_download_outlined,
                title: 'Export to Excel',
                subtitle: 'Download your transactions',
                onTap: () => _exportTransactions(ref),
              ),
            ]),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF9CA3AF),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSettingsToggleRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final primaryColor = const Color(0xFF1968C3);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: const Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool isPremium = false,
    bool isPeachBg = false,
  }) {
    final primaryColor = const Color(0xFF1968C3);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            // Icon Container
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: isPeachBg
                    ? const Color(0xFFFFEDD5) // Light peach/amber
                    : const Color(0xFFF3F4F6), // Light grey
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isPeachBg ? const Color(0xFFF59E0B) : primaryColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            // Title and Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                      if (isPremium) ...[
                        const SizedBox(width: 6),
                        // Premium diamond icon badge
                        const Icon(
                          Icons.workspace_premium_rounded,
                          color: Color(0xFFF59E0B),
                          size: 16,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      color: const Color(0xFF9CA3AF),
                    ),
                  ),
                ],
              ),
            ),
            // Chevron Right
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF9CA3AF),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
