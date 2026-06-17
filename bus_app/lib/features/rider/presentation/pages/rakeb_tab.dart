import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/strings.dart';
import '../../../../common/widgets/system_options_sheet.dart';
import '../../data/location_sharing_manager.dart';
import '../../../../core/data/bus_routes.dart';
import '../../utils/ticket_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

class RakebTab extends StatefulWidget {
  const RakebTab({super.key});

  @override
  State<RakebTab> createState() => _RakebTabState();
}

class _RakebTabState extends State<RakebTab> {
  final LocationSharingManager _sharingManager = LocationSharingManager.instance;
  final TicketParser _ticketParser = TicketParser();
  bool _isSharing = false;
  String _currentLine = "Ligne 22";
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final lines = availableLines;
    _currentLine = lines.contains(_currentLine) ? _currentLine : lines.first;
    _sharingManager.updates.listen((_) {
      if (!mounted) return;
      setState(() {
        _isSharing = _sharingManager.isSharing;
      });
      if (_sharingManager.errorMessage != null) {
        showDialog(
          context: context,
          builder: (ctx) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2), // light red
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444)),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Rak(i) machi 7da tobis',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _sharingManager.errorMessage!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text(
                        'Wakha',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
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
    });
  }
  Future<void> _processImage(ImageSource source) async {
    setState(() => _isLoading = true);
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: source);
      if (pickedFile != null) {
        final line = await _ticketParser.parseBusLine(pickedFile.path);
        if (line != null) {
          if (!mounted) return;
          setState(() {
            _currentLine = 'Ligne $line';
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ligne $line m9bol!')),
          );
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppStrings.tsErrFailed)),
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.tsErrFailed)),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleSharing() async {
    if (_currentLine == "N/A") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('3afak scanni lwr9a 9bel lpartage!')),
      );
      return;
    }

    if (_isSharing) {
      await _sharingManager.stop();
    } else {
      setState(() => _isLoading = true);
      try {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          // Let the manager handle permission errors and notify updates/errors
          await _sharingManager.start(_currentLine);
          return;
        }

        Position current = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        ).timeout(const Duration(seconds: 5));

        final route = amalWayAgadirRoutes[_currentLine];
        if (route != null) {
          final nearestStop = route.getNearestStop(current.latitude, current.longitude);
          final dist = Geolocator.distanceBetween(
            current.latitude, current.longitude,
            nearestStop.lat, nearestStop.lng,
          );
          if (dist > 100) {
            setState(() => _isLoading = false);
            if (!mounted) return;
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                backgroundColor: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.error_outline_rounded,
                                color: Color(0xFFEF4444)),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              AppStrings.shNotNearStop,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "Rak(i) b3id 3la a9rab plaka dyal had el Ligne. Ma9dich tbda partaji localisation dyalk hna (Khsek tkon 9rib b 9el men 100m).",
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text(
                            'Wakha',
                            style: TextStyle(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
            // Hard block — user must be near a stop to start sharing.
            return;
          }
        }
      } catch (e) {
        debugPrint('Proximity check failed: $e');
        // Let it start anyway
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }

      await _sharingManager.start(_currentLine);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          AppStrings.titleAgadirTransit,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: AppColors.textPrimary),
            onPressed: () {
              SystemOptionsSheet.show(context);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              AppStrings.rakebPartajiLoc,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              AppStrings.rakebShareDesc,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            
            // Current Line Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.accent, // dark navy
                borderRadius: BorderRadius.circular(AppRadius.lg),
                boxShadow: AppShadow.pop,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _isSharing ? AppColors.success : AppColors.primary,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: const Icon(Icons.directions_bus_rounded, color: Colors.white),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              AppStrings.rakebCurrentLine,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMutedDark,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Builder(
                              builder: (context) {
                                final lines = availableLines.toSet().toList();
                                if (!lines.contains(_currentLine) && lines.isNotEmpty) {
                                  _currentLine = lines.first;
                                }
                                return DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _currentLine,
                                    dropdownColor: AppColors.accent,
                                    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMutedDark),
                                    isDense: true,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                    items: availableLines.toSet().map((line) {
                                      return DropdownMenuItem(
                                        value: line,
                                        child: Text(line, style: const TextStyle(color: Colors.white)),
                                      );
                                    }).toList(),
                                    onChanged: _isSharing
                                        ? null
                                        : (val) {
                                            if (val != null) {
                                              setState(() {
                                                _currentLine = val;
                                              });
                                            }
                                          },
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      if (_isSharing)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text(
                                AppStrings.linesLive,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    AppStrings.rakebOnBoard,
                    style: TextStyle(
                      color: AppColors.textMutedDark,
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _toggleSharing,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isSharing ? AppColors.error : AppColors.primary, 
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isSharing ? Icons.stop_rounded : Icons.sensors_rounded, 
                            color: Colors.white, 
                            size: 20
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isSharing ? AppStrings.rakebStopSharing : AppStrings.rakebStartSharing,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            const Text(
              AppStrings.rakebValidateTicket,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: _ScanTile(
                    icon: Icons.camera_alt_rounded,
                    title: AppStrings.rakebCamera,
                    subtitle: AppStrings.rakebScanQr,
                    onTap: () => _processImage(ImageSource.camera),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _ScanTile(
                    icon: Icons.photo_library_rounded,
                    title: AppStrings.rakebGallery,
                    subtitle: AppStrings.rakebUpload,
                    onTap: () => _processImage(ImageSource.gallery),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      AppStrings.rakebAnonymousInfo,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            if (_isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20.0),
                  child: CircularProgressIndicator(),
                ),
              ),
              
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _ScanTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ScanTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: AppShadow.soft,
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: AppColors.divider,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.textSecondary, size: 22),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
