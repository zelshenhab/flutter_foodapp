import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

/// Bottom sheet to change the display name. Returns the new name, or null
/// when the customer closed it without saving.
Future<String?> showEditNameSheet(
  BuildContext context, {
  required String currentName,
  String? email,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: AppColors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => EditNameSheet(currentName: currentName, email: email),
  );
}

class EditNameSheet extends StatefulWidget {
  final String currentName;
  final String? email;

  const EditNameSheet({super.key, required this.currentName, this.email});

  static const maxLength = 40;

  @override
  State<EditNameSheet> createState() => _EditNameSheetState();
}

class _EditNameSheetState extends State<EditNameSheet>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.currentName,
  )..addListener(_onChanged);
  late String _lastText = widget.currentName;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  bool _error = false;

  /// Focus and selection changes also notify the controller; only a real
  /// edit clears the "enter a name" error.
  void _onChanged() {
    if (_ctrl.text == _lastText) return;
    _lastText = _ctrl.text;
    setState(() => _error = false);
  }

  String get _name => _ctrl.text.trim();
  bool get _changed => _name != widget.currentName.trim();

  @override
  void dispose() {
    _ctrl.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.isEmpty) {
      HapticFeedback.mediumImpact();
      setState(() => _error = true);
      _shake.forward(from: 0);
      return;
    }
    if (!_changed) {
      Navigator.pop(context);
      return;
    }
    HapticFeedback.lightImpact();
    Navigator.pop(context, _name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final email = (widget.email ?? '').trim();
    final preview = _name.isNotEmpty ? _name : l10n.enterName;
    final initial = _name.isNotEmpty
        ? _name.characters.first.toUpperCase()
        : '?';
    final focusBorder = _error ? AppColors.error : AppColors.accent;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Header: live preview of the name with its first letter.
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.accent,
                          Color.lerp(
                            AppColors.accent,
                            AppColors.background,
                            0.3,
                          )!,
                        ],
                      ),
                    ),
                    child: SafeSwitcher(
                      duration: Motion.normal,
                      transitionBuilder: (child, a) =>
                          ScaleTransition(scale: a, child: child),
                      child: Text(
                        initial,
                        key: ValueKey(initial),
                        style: const TextStyle(
                          color: AppColors.background,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.editData,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: _name.isNotEmpty
                                ? AppColors.text
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.nameSheetSub,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 18),
              AnimatedBuilder(
                animation: _shake,
                builder: (_, child) {
                  final t = _shake.value;
                  final dx = math.sin(t * math.pi * 6) * 8 * (1 - t);
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  maxLength: EditNameSheet.maxLength,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.name,
                    hintText: l10n.enterName,
                    filled: true,
                    fillColor: AppColors.surface,
                    counterStyle: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                    errorText: _error ? l10n.enterName : null,
                    prefixIcon: Icon(
                      Icons.person_outline_rounded,
                      color: _error ? AppColors.error : AppColors.accent,
                    ),
                    suffixIcon: _ctrl.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).deleteButtonTooltip,
                            icon: const Icon(
                              Icons.cancel_rounded,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                            onPressed: _ctrl.clear,
                          ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: focusBorder, width: 1.6),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.error),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
              ),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.mail_outline_rounded,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.emailLockedHint,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              AnimatedOpacity(
                duration: Motion.normal,
                opacity: _changed && _name.isNotEmpty ? 1 : 0.5,
                child: SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _changed ? _save : null,
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: Text(
                      l10n.save,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      disabledBackgroundColor: AppColors.accent,
                      disabledForegroundColor: AppColors.background,
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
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
}
