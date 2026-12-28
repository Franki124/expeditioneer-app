import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/motion.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../data/participant_repository.dart';
import '../domain/display_name_suggestions.dart';
import '../domain/event.dart';

/// Asks which name the player wants to use in [event], checking as they
/// type whether someone in that event already has it and offering free
/// alternatives when they do. Names are only unique inside one event.
/// Resolves to the chosen name, or null when the player cancels.
Future<String?> showChooseEventNameDialog(
  BuildContext context, {
  required Event event,
  required String uid,
  required String initialName,
  bool initiallyTaken = false,
  List<String> initialSuggestions = const [],
}) {
  return showAppDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ChooseEventNameDialog(
      event: event,
      uid: uid,
      initialName: initialName,
      initiallyTaken: initiallyTaken,
      initialSuggestions: initialSuggestions,
      repository: context.read<ParticipantRepository>(),
    ),
  );
}

enum _NameCheck { idle, checking, available, taken, unknown }

class ChooseEventNameDialog extends StatefulWidget {
  const ChooseEventNameDialog({
    super.key,
    required this.event,
    required this.uid,
    required this.initialName,
    required this.repository,
    this.initiallyTaken = false,
    this.initialSuggestions = const [],
  });

  final Event event;
  final String uid;
  final String initialName;
  final ParticipantRepository repository;
  final bool initiallyTaken;
  final List<String> initialSuggestions;

  @override
  State<ChooseEventNameDialog> createState() => _ChooseEventNameDialogState();
}

class _ChooseEventNameDialogState extends State<ChooseEventNameDialog> {
  late final TextEditingController _controller;
  Timer? _debounce;
  _NameCheck _check = _NameCheck.idle;
  List<String> _suggestions = const [];

  /// Bumped on every edit so a slow answer for an older name is dropped.
  int _checkId = 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialName.trim();
    _controller = TextEditingController(
      text: initial.length > maxDisplayNameLength ? initial.substring(0, maxDisplayNameLength).trimRight() : initial,
    );
    if (widget.initiallyTaken) {
      _check = _NameCheck.taken;
      _suggestions = widget.initialSuggestions;
      if (_suggestions.isEmpty) _runCheck();
    } else {
      _runCheck();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  String get _name => _controller.text.trim();

  void _onChanged(String _) {
    _debounce?.cancel();
    _checkId++;
    setState(() {
      _check = _name.isEmpty ? _NameCheck.idle : _NameCheck.checking;
      _suggestions = const [];
    });
    if (_name.isEmpty) return;
    _debounce = Timer(const Duration(milliseconds: 400), _runCheck);
  }

  Future<void> _runCheck() async {
    final name = _name;
    if (name.isEmpty) return;
    final id = ++_checkId;
    setState(() => _check = _NameCheck.checking);

    final available = await widget.repository.isDisplayNameAvailable(
      eventId: widget.event.id,
      uid: widget.uid,
      displayName: name,
    );
    if (!mounted || id != _checkId) return;
    if (available == null) {
      setState(() => _check = _NameCheck.unknown);
      return;
    }
    if (available) {
      setState(() => _check = _NameCheck.available);
      return;
    }
    setState(() => _check = _NameCheck.taken);
    final suggestions = await widget.repository
        .suggestDisplayNames(eventId: widget.event.id, uid: widget.uid, displayName: name)
        .catchError((Object _) => const <String>[]);
    if (!mounted || id != _checkId) return;
    setState(() => _suggestions = suggestions);
  }

  void _pick(String suggestion) {
    _debounce?.cancel();
    _checkId++;
    _controller.value = TextEditingValue(
      text: suggestion,
      selection: TextSelection.collapsed(offset: suggestion.length),
    );
    // Suggestions were checked a moment ago; the join itself re-checks.
    setState(() {
      _check = _NameCheck.available;
      _suggestions = const [];
    });
  }

  bool get _canJoin => _name.isNotEmpty && _check != _NameCheck.taken && _check != _NameCheck.checking;

  void _submit() {
    if (!_canJoin) return;
    Navigator.of(context).pop(_name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.navyPanel2,
      title: Text('Your name in ${widget.event.name}', style: AppTypography.body(fontWeight: FontWeight.w700)),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'This is the name other players in this event will see.',
              style: AppTypography.body(color: AppColors.creamDim),
            ),
            const SizedBox(height: AppSpacing.sm12),
            TextField(
              controller: _controller,
              autofocus: true,
              style: AppTypography.body(),
              inputFormatters: [LengthLimitingTextInputFormatter(maxDisplayNameLength)],
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Display name', border: OutlineInputBorder()),
              onChanged: _onChanged,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.xs8),
            _NameCheckRow(check: _check, name: _name),
            if (_check == _NameCheck.taken && _suggestions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs8),
              Text('These are free:', style: AppTypography.body(fontSize: 13, color: AppColors.creamDim)),
              const SizedBox(height: AppSpacing.xs8),
              Wrap(
                spacing: AppSpacing.xs8,
                runSpacing: AppSpacing.xs8,
                children: [
                  for (final suggestion in _suggestions)
                    ActionChip(
                      label: Text(suggestion, style: AppTypography.body(fontSize: 14)),
                      backgroundColor: AppColors.navy,
                      side: BorderSide(color: AppColors.gold.withValues(alpha: 0.5)),
                      onPressed: () => _pick(suggestion),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      actions: [
        // Same centered pair as the guest name dialog on the login screen.
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.secondary,
                expand: false,
                dense: true,
                fontSize: 14,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpacing.md20),
            Flexible(
              child: AppButton(
                label: 'Join',
                expand: false,
                dense: true,
                fontSize: 14,
                onPressed: _canJoin ? _submit : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _NameCheckRow extends StatelessWidget {
  const _NameCheckRow({required this.check, required this.name});

  final _NameCheck check;
  final String name;

  @override
  Widget build(BuildContext context) {
    final (IconData? icon, Color color, String text) = switch (check) {
      _NameCheck.idle => (null, AppColors.creamDim, ''),
      _NameCheck.checking => (null, AppColors.creamDim, 'Checking…'),
      _NameCheck.available => (Icons.check_circle, AppColors.gold, 'Available'),
      _NameCheck.taken => (Icons.error_outline, AppColors.error, '"$name" is already used in this event.'),
      _NameCheck.unknown => (null, AppColors.creamDim, "Couldn't check right now — we'll check when you join."),
    };
    if (text.isEmpty) return const SizedBox(height: 18);
    return Row(
      children: [
        if (check == _NameCheck.checking)
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
        else if (icon != null)
          Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: AppTypography.body(fontSize: 13, color: color))),
      ],
    );
  }
}
