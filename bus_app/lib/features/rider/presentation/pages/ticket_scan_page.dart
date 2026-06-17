import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import '../../utils/ticket_parser.dart';
import 'bus_sharing_page.dart';
import '../../../../core/data/bus_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/strings.dart';
import '../../../../common/widgets/app_banner.dart';
import '../../../../core/utils/transitions.dart';

class TicketScanPage extends StatefulWidget {
  const TicketScanPage({super.key});

  @override
  State<TicketScanPage> createState() => _TicketScanPageState();
}

class _TicketScanPageState extends State<TicketScanPage> {
  bool _isScanning = false;
  String? _errorMessage;
  final TicketParser _ticketParser = TicketParser();
  final ImagePicker _picker = ImagePicker();
  String _selectedLine = 'Ligne 3';
  final List<String> _lines = availableLines;

  @override
  void dispose() {
    _ticketParser.close();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _errorMessage = null;
    });

    final XFile? photo = await _picker.pickImage(source: source);
    if (photo == null) return;

    setState(() => _isScanning = true);

    try {
      String? line = await _ticketParser.parseBusLine(photo.path);
      if (line != null && line.startsWith('Line')) {
        line = line.replaceFirst('Line', 'Ligne');
      }

      if (!mounted) return;
      setState(() => _isScanning = false);

      if (line != null) {
        _navigateToSharing(line);
      } else {
        setState(() {
          _errorMessage = AppStrings.tsErrNotFound;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isScanning = false;
        _errorMessage = AppStrings.tsErrFailed;
      });
    }
  }

  void _navigateToSharing(String? line) {
    Navigator.pushReplacement(
      context,
      SmoothPageRoute(
        child: BusSharingPage(initialLine: line ?? _selectedLine),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          AppStrings.tsTitle,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Hero Card ──
            _Hero()
                .animate()
                .fadeIn(duration: 400.ms)
                .slideY(begin: -0.04, end: 0, duration: 400.ms),

            const SizedBox(height: AppSpacing.xl),

            // ── Line Selector ──
            const _SectionLabel(label: AppStrings.tsBusLine),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
                boxShadow: AppShadow.soft,
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedLine,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: AppColors.primary),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                  items: _lines
                      .map((line) =>
                          DropdownMenuItem(value: line, child: Text(line)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedLine = val!),
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // ── Start button ──
            SizedBox(
              height: 54,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  onTap: _isScanning
                      ? null
                      : () => _navigateToSharing(_selectedLine),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Ink(
                    decoration: BoxDecoration(
                      color:
                          _isScanning ? AppColors.divider : AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      boxShadow: _isScanning ? null : AppShadow.pop,
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_rounded,
                              size: 20,
                              color: _isScanning
                                  ? AppColors.textMuted
                                  : Colors.white),
                          const SizedBox(width: 10),
                          Text(
                            AppStrings.tsBtnStart,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _isScanning
                                  ? AppColors.textMuted
                                  : Colors.white,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Divider with "or scan" ──
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.divider)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      AppStrings.tsOrScan,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider(color: AppColors.divider)),
                ],
              ),
            ),

            // ── Scan Tiles ──
            Row(
              children: [
                Expanded(
                  child: _ScanTile(
                    icon: Icons.camera_alt_rounded,
                    label: AppStrings.tsBtnCam,
                    onTap: _isScanning
                        ? null
                        : () => _pickImage(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ScanTile(
                    icon: Icons.photo_library_rounded,
                    label: AppStrings.tsBtnGal,
                    onTap: _isScanning
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                  ),
                ),
              ],
            ),

            // ── Loading ──
            if (_isScanning)
              Padding(
                padding: const EdgeInsets.only(top: 28),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.tsLoading,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

            // ── Error Banner ──
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.lg),
                child: AppBanner(
                  message: _errorMessage!,
                  severity: AppBannerSeverity.warning,
                  onDismiss: () => setState(() => _errorMessage = null),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Hero Card ─────────────────────────────────────────────────────────────
class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors
            .accent, // Solid slate-900 background instead of orange-brown gradient
        borderRadius: BorderRadius.circular(AppRadius.md),
        boxShadow: AppShadow.pop,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: const Text(
              'RAKEB',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            AppStrings.tsHeader,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.tsDesc,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Scan Tile ─────────────────────────────────────────────────────────────
class _ScanTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ScanTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool disabled = onTap == null;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          decoration: BoxDecoration(
            color: disabled ? AppColors.divider : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadow.soft,
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: disabled ? AppColors.divider : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: disabled ? AppColors.textMuted : AppColors.primary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: disabled ? AppColors.textMuted : AppColors.textPrimary,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Section Label ─────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 10,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }
}
