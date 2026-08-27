import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/app_state.dart';
import '../../widgets/code_input.dart';

class ForgotPinScreen extends StatefulWidget {
  const ForgotPinScreen({super.key});

  @override
  State<ForgotPinScreen> createState() => _ForgotPinScreenState();
}

class _ForgotPinScreenState extends State<ForgotPinScreen> {
  static const int _resendSeconds = 45;

  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  int _step = 1;
  String _otp = '';
  String? _demoOtp;
  int _secondsLeft = _resendSeconds;
  Timer? _timer;
  bool _busy = false;
  bool _resendReady = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _phoneController.text = context.read<AppState>().settings.adminPhone ?? '';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() {
      _secondsLeft = _resendSeconds;
      _resendReady = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsLeft--;
        if (_secondsLeft <= 0) {
          _resendReady = true;
          timer.cancel();
        }
      });
    });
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
                      'Step $_step of 3',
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
                        value: _step / 3,
                        minHeight: 5,
                        backgroundColor: const Color(0xFFE5E7EB),
                        color: AppColors.of(context).primary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (_step == 1) _stepPhone(),
                    if (_step == 2) _stepOtp(theme),
                    if (_step == 3) _stepNewPin(theme),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepPhone() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Enter Admin Phone Number',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
                      'We will send a 6-digit OTP to your registered phone number.',
          style: TextStyle(color: AppColors.of(context).textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone Number',
            prefixText: '+91 ',
            prefixIcon: Icon(Icons.phone),
          ),
          validator: (v) => isPhoneValid(v ?? '') ? null : 'Enter a valid number.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _sendOtp,
          icon: const Icon(Icons.sms_outlined),
          label: const Text('Send OTP'),
        ),
      ],
    );
  }

  Widget _stepOtp(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Enter OTP',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Enter the 6-digit OTP sent to +91 ${_phoneController.text}',
          style: TextStyle(color: AppColors.of(context).textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 18),
        CodeBoxes(code: _otp),
        const SizedBox(height: 14),
        if (_demoOtp != null)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.of(context).primaryLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.of(context).primary.withValues(alpha: 0.35)),
            ),
            child: Text(
              'Demo mode: OTP is $_demoOtp. '
              'SMS delivery arrives in Phase 3.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.of(context).primaryHover,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (_error != null)
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 13),
          ),
        const SizedBox(height: 8),
        Center(
          child: _resendReady
              ? TextButton(
                  onPressed: _sendOtp,
                  child: const Text('Resend OTP'),
                )
              : Text(
                  'Resend OTP in 00:${_secondsLeft.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: AppColors.of(context).textSecondary,
                    fontSize: 13,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        NumberKeypad(
          onDigit: (d) {
            if (_otp.length >= 6) return;
            setState(() {
              _otp += d;
              _error = null;
            });
          },
          onBackspace: () => setState(() {
            _otp = _otp.isEmpty ? '' : _otp.substring(0, _otp.length - 1);
          }),
          onCheck: _verifyOtp,
          checkEnabled: _otp.length == 6,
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
            style:
                theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose a new PIN you will remember.',
            style: TextStyle(color: AppColors.of(context).textSecondary, fontSize: 13),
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

  Future<void> _sendOtp() async {
    if (_step == 1 && !isPhoneValid(_phoneController.text)) {
      setState(() => _error = 'Enter a valid phone number first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    await state.settings.setAdminPhone(_phoneController.text.trim());
    await state.syncService.pushPending();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final random = Random.secure();
    final otp = List.generate(6, (_) => random.nextInt(10)).join();
    if (!mounted) return;
    setState(() {
      _demoOtp = otp;
      _otp = '';
      _step = 2;
      _busy = false;
    });
    _startCountdown();
  }

  void _verifyOtp() {
    if (_otp.length != 6) return;
    if (_otp != _demoOtp) {
      setState(() {
        _error = 'Incorrect OTP. Please try again.';
        _otp = '';
      });
      return;
    }
    _timer?.cancel();
    setState(() => _step = 3);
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
