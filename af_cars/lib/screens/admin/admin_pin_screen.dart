import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../state/app_state.dart';
import '../../widgets/code_input.dart';
import 'forgot_pin_screen.dart';

enum _PinStage { setup, confirm, verify }

class AdminPinScreen extends StatefulWidget {
  const AdminPinScreen({super.key});

  @override
  State<AdminPinScreen> createState() => _AdminPinScreenState();
}

class _AdminPinScreenState extends State<AdminPinScreen> {
  String _entered = '';
  String? _firstPin;
  String? _error;
  late _PinStage _stage;

  @override
  void initState() {
    super.initState();
    _stage = context.read<AppState>().settings.hasPin
        ? _PinStage.verify
        : _PinStage.setup;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    // A freshly installed device may receive the shared admin PIN from the
    // cloud after this screen is shown; switch to verification once it lands.
    if (_stage == _PinStage.setup && state.settings.hasPin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _stage == _PinStage.setup && state.settings.hasPin) {
          setState(() {
            _stage = _PinStage.verify;
            _entered = '';
            _firstPin = null;
          });
        }
      });
    }

    final (title, subtitle) = switch (_stage) {
      _PinStage.setup => (
          'Create Admin PIN',
          'Choose a 6-digit PIN. It protects inventory changes and '
              'ownership data.',
        ),
      _PinStage.confirm => (
          'Confirm Admin PIN',
          'Re-enter the same 6-digit PIN to continue.',
        ),
      _PinStage.verify => (
          'Enter 6-Digit Admin PIN',
          'Enter your PIN to open the admin panel.',
        ),
    };

    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/logo.jpg',
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 72,
                          height: 72,
                          color: AppColors.of(context).primary,
                          alignment: Alignment.center,
                          child: const Text(
                            'AF',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'ALF CARS',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.of(context).textSecondary),
                    ),
                    const SizedBox(height: 20),
                    CodeBoxes(code: _entered),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    NumberKeypad(
                      onDigit: _onDigit,
                      onBackspace: () =>
                          setState(() => _entered = _dropLast(_entered)),
                      onCheck: _submit,
                      checkEnabled: _entered.length == 6,
                    ),
                    if (_stage == _PinStage.verify) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ForgotPinScreen(),
                          ),
                        ),
                        child: const Text('Forgot PIN?'),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      _stage == _PinStage.verify && state.pendingSyncCount > 0
                          ? '${state.pendingSyncCount} change(s) pending cloud sync'
                          : 'Protected by encrypted local storage',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.of(context).textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _dropLast(String code) =>
      code.isEmpty ? '' : code.substring(0, code.length - 1);

  void _onDigit(String digit) {
    if (_entered.length >= 6) return;
    setState(() {
      _entered += digit;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_entered.length != 6) return;
    final state = context.read<AppState>();
    switch (_stage) {
      case _PinStage.setup:
        setState(() {
          _firstPin = _entered;
          _entered = '';
          _stage = _PinStage.confirm;
        });
      case _PinStage.confirm:
        if (_entered == _firstPin) {
          await state.setAdminPin(_entered);
          state.verifyPin(_entered);
        } else {
          setState(() {
            _error = 'PINs do not match. Try again.';
            _entered = '';
            _firstPin = null;
            _stage = _PinStage.setup;
          });
        }
      case _PinStage.verify:
        final ok = state.verifyPin(_entered);
        if (!ok) {
          setState(() {
            _error = 'Incorrect PIN. Try again.';
            _entered = '';
          });
        }
    }
  }
}
