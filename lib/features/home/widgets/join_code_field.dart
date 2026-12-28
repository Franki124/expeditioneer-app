import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/upper_case_text_formatter.dart';
import '../../../core/widgets/motion.dart';
import '../../../routing/route_paths.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../events/cubit/joined_event_cubit.dart';
import '../../events/cubit/joined_event_state.dart';
import '../../events/widgets/choose_event_name_dialog.dart';
import 'active_events_box.dart';

class JoinCodeField extends StatefulWidget {
  const JoinCodeField({super.key, required this.displayName});

  final String displayName;

  @override
  State<JoinCodeField> createState() => _JoinCodeFieldState();
}

class _JoinCodeFieldState extends State<JoinCodeField> {
  final _controller = TextEditingController();
  String _lastAttemptedCode = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// [code] defaults to the text field; the "Happening now" box passes the
  /// live event's code directly. Remembered so the Join button of that row
  /// keeps its spinner through the name step.
  void _submit(BuildContext context, {String? code}) {
    final uid = context.read<AuthCubit>().state.user?.uid;
    if (uid == null) return;
    _lastAttemptedCode = code ?? _controller.text;
    context.read<JoinedEventCubit>().submitJoinCode(
          _lastAttemptedCode,
          uid: uid,
          displayName: widget.displayName,
        );
  }

  String? _messageFor(JoinCodeStatus status) {
    switch (status) {
      case JoinCodeStatus.unknownCode:
        return "We couldn't find an event with that code.";
      case JoinCodeStatus.notActivated:
        return 'This event has not started yet.';
      case JoinCodeStatus.closed:
        return 'This event has ended.';
      case JoinCodeStatus.error:
        return "Couldn't join — check your connection and try again.";
      case JoinCodeStatus.validating:
      case JoinCodeStatus.idle:
      case JoinCodeStatus.success:
      case JoinCodeStatus.choosingName:
      case JoinCodeStatus.nameTaken:
        return null;
    }
  }

  Future<void> _showJoinErrorDialog(BuildContext context, String message) async {
    await showAppDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.navyPanel2,
        title: Text("Can't join this event", style: AppTypography.body(fontWeight: FontWeight.w700)),
        content: Text(message, style: AppTypography.body(color: AppColors.creamDim)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (context.mounted) context.read<JoinedEventCubit>().resetJoinCodeStatus();
  }

  /// The name step: the player picks the name this event's other players
  /// will see. Shown again, with free alternatives, if the name was taken
  /// by someone else between the check and the join.
  Future<void> _chooseName(BuildContext context, JoinedEventState state) async {
    final uid = context.read<AuthCubit>().state.user?.uid;
    final event = state.pendingEvent;
    final cubit = context.read<JoinedEventCubit>();
    if (uid == null || event == null) {
      cubit.resetJoinCodeStatus();
      return;
    }
    final name = await showChooseEventNameDialog(
      context,
      event: event,
      uid: uid,
      initialName: state.proposedName,
      initiallyTaken: state.joinCodeStatus == JoinCodeStatus.nameTaken,
      initialSuggestions: state.nameSuggestions,
    );
    if (name == null) {
      cubit.resetJoinCodeStatus();
      return;
    }
    await cubit.joinWithName(name, uid: uid);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<JoinedEventCubit, JoinedEventState>(
      listenWhen: (previous, current) => current.joinCodeStatus != previous.joinCodeStatus,
      listener: (context, state) {
        if (state.joinCodeStatus == JoinCodeStatus.success) {
          _controller.clear();
          context.push(RoutePaths.eventPack);
          return;
        }
        if (state.joinCodeStatus == JoinCodeStatus.choosingName ||
            state.joinCodeStatus == JoinCodeStatus.nameTaken) {
          _chooseName(context, state);
          return;
        }
        final message = _messageFor(state.joinCodeStatus);
        if (message != null) _showJoinErrorDialog(context, message);
      },
      builder: (context, state) {
        // Busy from the code check until the join lands, name step included,
        // so a second Join can't start underneath the dialog.
        final validating = state.joinCodeStatus == JoinCodeStatus.validating ||
            state.joinCodeStatus == JoinCodeStatus.choosingName ||
            state.joinCodeStatus == JoinCodeStatus.nameTaken;
        final validatingTyped = validating && _lastAttemptedCode == _controller.text;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ActiveEventsBox(
              joiningEventCode: validating && !validatingTyped ? _lastAttemptedCode : null,
              onJoin: (event) => _submit(context, code: event.joinCode),
            ),
            Text('Join a different event', style: AppTypography.body(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSpacing.xs8),
            Row(
              children: [
                // Event codes are six characters, so the field only needs
                // to be wide enough for those, not the whole row.
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _controller,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [UpperCaseTextFormatter()],
                    style: AppTypography.body(),
                    decoration: InputDecoration(
                      hintText: 'Event code',
                      hintStyle: AppTypography.body(color: AppColors.creamDim),
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _submit(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs8),
                IconButton(
                  onPressed: validating ? null : () => _submit(context),
                  icon: validatingTyped
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward, color: AppColors.gold),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
