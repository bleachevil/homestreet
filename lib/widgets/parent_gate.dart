import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../l10n/app_strings.dart';
import '../state/app_state.dart';

Future<bool> showParentGate(BuildContext context, AppState state) async {
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => _ParentGateSheet(state: state),
      ) ??
      false;
}

class _ParentGateSheet extends StatefulWidget {
  const _ParentGateSheet({required this.state});

  final AppState state;

  @override
  State<_ParentGateSheet> createState() => _ParentGateSheetState();
}

class _ParentGateSheetState extends State<_ParentGateSheet> {
  final _pinController = TextEditingController();
  String? error;
  final _auth = LocalAuthentication();

  Future<void> _biometric() async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: S.tr('parent_gate_hint'),
        options: const AuthenticationOptions(biometricOnly: true),
      );
      if (ok && mounted) Navigator.pop(context, true);
    } catch (_) {
      // Fall back to PIN on simulator.
    }
  }

  void _submitPin() {
    if (_pinController.text == widget.state.parentPin) {
      Navigator.pop(context, true);
    } else {
      setState(() => error = S.tr('pin_wrong'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(S.tr('parent_gate_title'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _pinController,
            keyboardType: TextInputType.number,
            obscureText: true,
            decoration: InputDecoration(
              labelText: 'PIN',
              errorText: error,
            ),
            onSubmitted: (_) => _submitPin(),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: _submitPin, child: Text(S.tr('btn_continue'))),
          TextButton(onPressed: _biometric, child: Text(S.tr('parent_gate_hint'))),
        ],
      ),
    );
  }
}