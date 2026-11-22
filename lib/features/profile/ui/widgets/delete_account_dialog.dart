import 'package:edtech/core/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/profile_bloc.dart';

/// Asks for the current password and the word DELETE before an account is
/// removed. Stays open on a failure, so a mistyped password is a one-field fix.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  static const _confirmationWord = 'DELETE';

  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _showPassword = false;
  bool _deleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _password.addListener(_refresh);
    _confirmation.addListener(_refresh);
  }

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  // Only the casing and the word matter; a stray space from the keyboard's
  // autocomplete should not block the learner.
  bool get _canDelete =>
      !_deleting &&
      _password.text.isNotEmpty &&
      _confirmation.text.trim() == _confirmationWord;

  void _submit() {
    if (!_canDelete) return;
    setState(() {
      _deleting = true;
      _error = null;
    });
    context.read<ProfileBloc>().add(DeleteAccount(_password.text));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileBloc, ProfileState>(
      listener: (context, state) {
        if (state is ProfileDeleted) {
          Navigator.of(context).pop();
        } else if (state is ProfileDeleteError) {
          setState(() {
            _deleting = false;
            _error = state.message;
          });
        }
      },
      // Backing out mid-request would hide the outcome of a delete that may
      // still go through.
      child: PopScope(
        canPop: !_deleting,
        child: AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: context.palette.errorText,
              ),
              SizedBox(width: 8),
              Expanded(child: Text('Delete Account?')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This will permanently delete your account, recordings, '
                  'and learning progress. This action cannot be undone.',
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('delete_password'),
                  controller: _password,
                  enabled: !_deleting,
                  autofocus: true,
                  obscureText: !_showPassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Current password',
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Type DELETE to confirm:',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('delete_confirmation'),
                  controller: _confirmation,
                  enabled: !_deleting,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    hintText: _confirmationWord,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _error!,
                    key: const Key('delete_error'),
                    style: TextStyle(
                      color: context.palette.errorText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: _deleting ? null : () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: _canDelete ? _submit : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.error,
                disabledBackgroundColor: AppColors.error.withValues(alpha: 0.3),
              ),
              child: _deleting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Delete Forever'),
            ),
          ],
        ),
      ),
    );
  }
}
