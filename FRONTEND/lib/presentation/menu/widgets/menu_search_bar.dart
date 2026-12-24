import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menu search with a clear button and, while the field is focused and
/// empty, the last searches as chips (kept on the device).
class MenuSearchBar extends StatefulWidget {
  final ValueChanged<String>? onChanged;
  const MenuSearchBar({super.key, this.onChanged});

  static const prefsKey = 'menu_recent_searches';
  static const maxRecent = 6;

  @override
  State<MenuSearchBar> createState() => _MenuSearchBarState();
}

class _MenuSearchBarState extends State<MenuSearchBar> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  List<String> _recent = const [];

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    _load();
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _focus.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(MenuSearchBar.prefsKey) ?? const [];
      if (mounted) setState(() => _recent = list);
    } catch (_) {}
  }

  Future<void> _save(List<String> list) async {
    setState(() => _recent = list);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(MenuSearchBar.prefsKey, list);
    } catch (_) {}
  }

  /// Leaving the field (or pressing search) keeps what was searched.
  void _onFocus() {
    if (!_focus.hasFocus) _remember(_ctrl.text);
    setState(() {});
  }

  void _remember(String q) {
    final t = q.trim();
    if (t.length < 2) return;
    final list = [
      t,
      ..._recent.where((r) => r.toLowerCase() != t.toLowerCase()),
    ].take(MenuSearchBar.maxRecent).toList();
    _save(list);
  }

  void _set(String q) {
    _ctrl.value = TextEditingValue(
      text: q,
      selection: TextSelection.collapsed(offset: q.length),
    );
    setState(() {});
    widget.onChanged?.call(q);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showRecent =
        _focus.hasFocus && _ctrl.text.isEmpty && _recent.isNotEmpty;

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _ctrl,
            focusNode: _focus,
            textInputAction: TextInputAction.search,
            // No unfocus on tap outside: it would hide the recent chips
            // before a tap on one lands. Scrolling the menu closes the keyboard.
            onSubmitted: _remember,
            onChanged: (v) {
              setState(() {});
              widget.onChanged?.call(v);
            },
            style: const TextStyle(color: AppColors.text),
            decoration: InputDecoration(
              hintText: l10n.searchHint,
              hintStyle: const TextStyle(color: AppColors.textMuted),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: _focus.hasFocus ? AppColors.accent : AppColors.textMuted,
              ),
              suffixIcon: _ctrl.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).deleteButtonTooltip,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        _set('');
                      },
                    ),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: border(AppColors.border),
              enabledBorder: border(AppColors.border),
              focusedBorder: border(AppColors.accent, 1.4),
            ),
          ),
          AnimatedSize(
            duration: Motion.normal,
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: showRecent
                ? _RecentSearches(
                    items: _recent,
                    onPick: (q) {
                      HapticFeedback.selectionClick();
                      _set(q);
                      _focus.unfocus();
                    },
                    onClear: () => _save(const []),
                    title: l10n.recentSearches,
                    clearLabel: l10n.clearHistory,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _RecentSearches extends StatelessWidget {
  final List<String> items;
  final ValueChanged<String> onPick;
  final VoidCallback onClear;
  final String title;
  final String clearLabel;

  const _RecentSearches({
    required this.items,
    required this.onPick,
    required this.onClear,
    required this.title,
    required this.clearLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.history_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton(
                onPressed: onClear,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.accent,
                ),
                child: Text(clearLabel),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < items.length; i++)
                FadeSlideIn(
                  index: i,
                  offsetY: 8,
                  child: PressableScale(
                    pressedScale: 0.94,
                    onTap: () => onPick(items[i]),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 220),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        items[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
