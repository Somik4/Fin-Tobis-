import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/data/bus_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/strings.dart';
import '../../../../common/widgets/app_banner.dart';
import '../../data/location_sharing_manager.dart';

class BusSharingPage extends StatefulWidget {
  final String? initialLine;
  const BusSharingPage({super.key, this.initialLine});

  @override
  State<BusSharingPage> createState() => _BusSharingPageState();
}

class _BusSharingPageState extends State<BusSharingPage> {
  final LocationSharingManager _manager = LocationSharingManager.instance;
  StreamSubscription? _subscription;

  String _selectedLine = 'Ligne 3';
  late List<String> _lines;

  @override
  void initState() {
    super.initState();
    _lines = List<String>.from(availableLines);

    if (_manager.isSharing) {
      _selectedLine = _manager.selectedLine;
    }

    _subscription = _manager.updates.listen((_) {
      if (mounted) setState(() {});
    });

    if (widget.initialLine != null) {
      if (!_lines.contains(widget.initialLine)) {
        _lines.add(widget.initialLine!);
      }
      _selectedLine = widget.initialLine!;
      if (!_manager.isSharing) {
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => _startWithProximityCheck(_selectedLine));
      }
    }
  }

  /// Check if user is near any bus stop on the selected line before sharing.
  /// If farther than 500m, show a warning dialog.
  Future<void> _startWithProximityCheck(String line) async {
    final route = amalWayAgadirRoutes[line];
    if (route == null) {
      await _manager.start(line);
      return;
    }

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        // Let the manager handle permission errors
        await _manager.start(line);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 8));

      final distToNearest =
          route.distanceToNearestStop(position.latitude, position.longitude);

      if (distToNearest > 20 && mounted) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            title: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: const Icon(Icons.error_outline_rounded,
                      color: AppColors.error, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    AppStrings.shNotNearStop,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            content: const Text(
              "Rak(i) b3id 3la a9rab plaka dyal had el Ligne. Ma9dich tbda partaji localisation dyalk hna (Khsek tkon 9rib b 9el men 20m).",
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
                child: const Text(
                  "Wakha",
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );

        // Stay on the page — user can try again once they reach a stop.
        return;
      }
    } catch (e) {
      debugPrint('Proximity check failed: $e');
    }

    await _manager.start(line);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool active = _manager.isSharing;
    final String? errorMessage = _manager.errorMessage;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(active),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (errorMessage != null) ...[
                    AppBanner(
                      message: errorMessage,
                      severity: AppBannerSeverity.error,
                      onDismiss: () => _manager.clearError(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // ── Line Selector ─────────────────────────────────
                  const _SectionLabel(label: AppStrings.tsBusLine),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadow.soft,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: active ? _manager.selectedLine : _selectedLine,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded,
                            color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                        items: _lines
                            .map((line) => DropdownMenuItem(
                                value: line, child: Text(line)))
                            .toList(),
                        onChanged: active
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _selectedLine = val);
                                }
                              },
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // ── Share Button (Hero CTA) ───────────────────────
                  _ShareButton(
                    active: active,
                    onPressed: () async {
                      if (active) {
                        await _manager.stop();
                      } else {
                        await _startWithProximityCheck(_selectedLine);
                      }
                    },
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // ── Status Block ──────────────────────────────────
                  if (active)
                    _LiveStatusBlock(manager: _manager)
                        .animate()
                        .fadeIn(duration: 360.ms)
                  else
                    _IdleBlock().animate().fadeIn(duration: 360.ms),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(bool active) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 110,
      backgroundColor: AppColors.accent, // Sleek solid dark-slate background
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 20, bottom: 14),
        title: const Text(
          AppStrings.shTitle,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
        background: Container(
          color: AppColors.accent,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16, top: 4),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active ? AppColors.success : Colors.white70,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    active ? AppStrings.shLive : AppStrings.shOffline,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Share Button ───────────────────────────────────────────────────────────
class _ShareButton extends StatelessWidget {
  final bool active;
  final VoidCallback onPressed;

  const _ShareButton({required this.active, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Ink(
            decoration: BoxDecoration(
              color: active ? AppColors.error : AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.md),
              boxShadow: active ? null : AppShadow.pop,
            ),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    active ? Icons.stop_rounded : Icons.sensors_rounded,
                    size: 22,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    active ? AppStrings.shBtnStop : AppStrings.shBtnStart,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.2,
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

// ── Live Status Block ──────────────────────────────────────────────────────
class _LiveStatusBlock extends StatelessWidget {
  final LocationSharingManager manager;
  const _LiveStatusBlock({required this.manager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat())
                        .scale(
                          begin: const Offset(0.7, 0.7),
                          end: const Offset(1.5, 1.5),
                          duration: 1100.ms,
                        )
                        .fadeOut(duration: 1100.ms),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                AppStrings.shBroadcasting,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.success,
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                ),
                child: Text(
                  manager.selectedLine,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (manager.nearestStopName != null)
            _StatusRow(
              icon: Icons.location_on_rounded,
              label: AppStrings.shNearest,
              value: manager.nearestStopName!,
            ),
          if (manager.nearestStopName != null && manager.direction != null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),
          if (manager.direction != null)
            _StatusRow(
              icon: Icons.arrow_forward_rounded,
              label: AppStrings.shHeading,
              value: manager.direction!,
            ),
        ],
      ),
    );
  }
}

// ── Status Row ─────────────────────────────────────────────────────────────
class _StatusRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatusRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Idle Block ─────────────────────────────────────────────────────────────
class _IdleBlock extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadow.soft,
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
              border:
                  Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
            ),
            child: const Icon(Icons.people_alt_rounded,
                size: 28, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          const Text(
            AppStrings.shIdleTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppStrings.shIdleDesc,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Section Label ──────────────────────────────────────────────────────────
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
