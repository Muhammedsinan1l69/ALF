import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import '../../widgets/code_input.dart';

/// Admin PIN recovery. Instead of an SMS OTP, the admin enters the master
/// reset PIN (delivered with the installation) and then chooses a new
/// 6-digit admin PIN. The master reset PIN is different from both the
/// one-time app access PIN and the daily admin PIN.
class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  /// Master reset PIN that authorises resetting the admin dashboard PIN.
  static const String masterResetPin = '557565';

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  int _step = 1;
  String _resetPin = '';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reset Admin PIN')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Step $_step of 2',
                      style: TextStyle(
                        color: AppColors.of(context).primaryHover,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: _step / 2,
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE5E7EB),
                        color: AppColors.of(context).primary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_step == 1) _stepResetPin(theme),
                    if (_step == 2) _stepNewPin(theme),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepResetPin(ThemeData theme) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Enter Admin Reset PIN',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Enter the master reset PIN you received with the installation. '
          'It lets you set a new admin dashboard PIN.',
          style: TextStyle(color: colors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 16),
        CodeBoxes(code: _resetPin, length: ForgotPinScreen.masterResetPin.length),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 13),
          ),
        ],
        const SizedBox(height: 16),
        NumberKeypad(
          onDigit: (digit) {
            if (_resetPin.length >= ForgotPinScreen.masterResetPin.length) {
              return;
            }
            setState(() {
              _resetPin += digit;
              _error = null;
            });
          },
          onBackspace: () => setState(() {
            _resetPin = _resetPin.isEmpty
                ? ''
                : _resetPin.substring(0, _resetPin.length - 1);
          }),
          onCheck: _verifyResetPin,
          checkEnabled:
              _resetPin.length == ForgotPinScreen.masterResetPin.length,
        ),
      ],
    );
  }

  Widget _stepNewPin(ThemeData theme) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Set New 6-Digit PIN',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose a new admin dashboard PIN you will remember.',
            style: TextStyle(
              color: AppColors.of(context).textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _pinController,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'New PIN',
              counterText: '',
              prefixIcon: Icon(Icons.pin_outlined),
            ),
            validator: (v) =>
                (v == null || v.length != 6) ? 'Enter 6 digits' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmController,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Confirm New PIN',
              counterText: '',
              prefixIcon: Icon(Icons.pin_outlined),
            ),
            validator: (v) {
              if (v == null || v.length != 6) return 'Enter 6 digits';
              if (v != _pinController.text) return 'PINs do not match';
              return null;
            },
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : _updatePin,
            icon: const Icon(Icons.lock_reset),
            label: const Text('Update PIN'),
          ),
        ],
      ),
    );
  }

  void _verifyResetPin() {
    if (_resetPin.length != ForgotPinScreen.masterResetPin.length) return;
    if (_resetPin != ForgotPinScreen.masterResetPin) {
      setState(() {
        _error = 'Incorrect reset PIN. Please try again.';
        _resetPin = '';
      });
      return;
    }
    setState(() {
      _error = null;
      _resetPin = '';
      _step = 2;
    });
  }

  Future<void> _updatePin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final state = context.read<AppState>();
    await state.resetAdminPin(_pinController.text);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('PIN updated. Sign in with your new PIN.')),
    );
  }
}
