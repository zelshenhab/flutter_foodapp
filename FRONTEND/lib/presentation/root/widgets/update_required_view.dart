import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/app_config/app_version.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shown instead of the app when the dashboard requires a newer version
/// (Settings → Minimum app version).
class UpdateRequiredView extends StatefulWidget {
  final Future<void> Function() onRetry;

  const UpdateRequiredView({super.key, required this.onRetry});

  @override
  State<UpdateRequiredView> createState() => _UpdateRequiredViewState();
}

class _UpdateRequiredViewState extends State<UpdateRequiredView> {
  bool _checking = false;

  Future<void> _retry() async {
    setState(() => _checking = true);
    await widget.onRetry();
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _openStore() async {
    try {
      await launchUrl(storeUri(), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: FadeSlideIn(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.system_update_rounded,
                      size: 46,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.updateRequiredTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.updateRequiredBody,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openStore,
                      icon: const Icon(Icons.download_rounded),
                      label: Text(l10n.updateNow),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _checking ? null : _retry,
                    icon: _checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded),
                    label: Text(l10n.checkAgain),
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
