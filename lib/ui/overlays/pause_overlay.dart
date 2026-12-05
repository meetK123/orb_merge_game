import 'package:flutter/material.dart';

import '../../services/audio_service.dart';
import '../../services/storage_service.dart';

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({
    super.key,
    required this.storage,
    required this.audio,
    required this.onResume,
    required this.onRestart,
    required this.onOpenSettings,
    required this.onOpenShop,
    required this.onHome,
  });

  final StorageService storage;
  final AudioService audio;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenShop;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        color: Colors.black.withValues(alpha: 0.68),
        alignment: Alignment.center,
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF171B33),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ListenableBuilder(
            listenable: storage,
            builder: (context, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'PAUSED',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        audio.playClick();
                        onResume();
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Resume'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4361EE),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        audio.playClick();
                        onOpenSettings();
                      },
                      icon: const Icon(Icons.settings_rounded),
                      label: const Text('Settings'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  if (!storage.adsRemoved) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          audio.playClick();
                          onOpenShop();
                        },
                        icon: const Icon(
                          Icons.block_rounded,
                          color: Color(0xFFFFB703),
                        ),
                        label: const Text(
                          'Remove Ads & Shop',
                          style: TextStyle(color: Color(0xFFFFB703)),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFFFFB703)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () {
                        audio.playClick();
                        onRestart();
                      },
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white70,
                      ),
                      label: const Text(
                        'Restart Run',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: () {
                        audio.playClick();
                        onHome();
                      },
                      icon: const Icon(
                        Icons.home_rounded,
                        color: Colors.white54,
                      ),
                      label: const Text(
                        'Main Menu',
                        style: TextStyle(color: Colors.white54),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
