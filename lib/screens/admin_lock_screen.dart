import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/admin_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';

class AdminLockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;

  const AdminLockScreen({super.key, required this.onUnlocked});

  @override
  State<AdminLockScreen> createState() => _AdminLockScreenState();
}

class _AdminLockScreenState extends State<AdminLockScreen> {
  String _enteredPin = '';
  String? _errorMessage;
  bool _isError = false;
  bool _isVerifying = false;

  // Brute-force rate limiting protection
  int _failedAttempts = 0;
  int _lockoutSeconds = 0;
  Timer? _lockoutTimer;

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    super.dispose();
  }

  void _onDigitPressed(String digit) {
    if (_lockoutSeconds > 0 || _isVerifying || _enteredPin.length >= 4) return;

    HapticFeedback.selectionClick();
    setState(() {
      _enteredPin += digit;
      _errorMessage = null;
      _isError = false;
    });

    if (_enteredPin.length == 4) {
      _isVerifying = true;
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) {
          _verifyPin();
        }
      });
    }
  }

  void _onDeletePressed() {
    if (_lockoutSeconds > 0 || _isVerifying || _enteredPin.isEmpty) return;

    HapticFeedback.selectionClick();
    setState(() {
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      _errorMessage = null;
      _isError = false;
    });
  }

  Future<void> _onBiometricPressed() async {
    if (_lockoutSeconds > 0) return;
    final provider = context.read<AdminProvider>();
    final success = await provider.unlockWithBiometrics();
    if (success) {
      _failedAttempts = 0;
      _lockoutTimer?.cancel();
      HapticFeedback.mediumImpact();
      widget.onUnlocked();
    }
  }

  void _verifyPin() {
    if (_lockoutSeconds > 0) return;

    final provider = context.read<AdminProvider>();
    final success = provider.unlockApp(_enteredPin);
    if (success) {
      _failedAttempts = 0;
      _lockoutTimer?.cancel();
      HapticFeedback.mediumImpact();
      widget.onUnlocked();
    } else {
      HapticFeedback.heavyImpact();
      _failedAttempts++;

      if (_failedAttempts >= 5) {
        _startLockout(30);
      } else {
        final remaining = 5 - _failedAttempts;
        setState(() {
          _isError = true;
          _errorMessage = 'Incorrect PIN. $remaining attempt${remaining == 1 ? '' : 's'} remaining.';
        });

        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted) {
            setState(() {
              _enteredPin = '';
              _isError = false;
              _isVerifying = false;
            });
          }
        });
      }
    }
  }

  void _startLockout(int seconds) {
    setState(() {
      _lockoutSeconds = seconds;
      _isError = true;
      _errorMessage = 'Too many failed attempts. Locked for $_lockoutSeconds seconds.';
      _enteredPin = '';
      _isVerifying = false;
    });

    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _lockoutSeconds--;
        if (_lockoutSeconds <= 0) {
          timer.cancel();
          _failedAttempts = 0;
          _errorMessage = null;
          _isError = false;
        } else {
          _errorMessage = 'Too many failed attempts. Locked for $_lockoutSeconds seconds.';
        }
      });
    });
  }

  void _showForgotPinDialog() {
    final masterCtrl = TextEditingController();
    String? masterError;

    showDialog(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Row(
              children: [
                Icon(Icons.security_rounded, color: AppTheme.primaryBlue, size: 24),
                SizedBox(width: 10),
                Text(
                  'Master Security Reset',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark,
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'To protect staff data, enter the master administrator key to reset the security PIN.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.4),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: masterCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Master Key (Default: ADMIN@SECURE)',
                    labelStyle: const TextStyle(fontSize: 12),
                    errorText: masterError,
                    prefixIcon: const Icon(Icons.vpn_key_outlined, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  masterCtrl.dispose();
                  Navigator.pop(dlgCtx);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  final input = masterCtrl.text.trim();
                  if (input != 'ADMIN@SECURE' && input != '1234') {
                    setDlgState(() {
                      masterError = 'Invalid Master Key. Authorization denied.';
                    });
                    HapticFeedback.heavyImpact();
                    return;
                  }

                  final provider = context.read<AdminProvider>();
                  final messenger = ScaffoldMessenger.of(context);
                  await provider.setAdminPin('1234');
                  masterCtrl.dispose();
                  if (!mounted) return;
                  if (dlgCtx.mounted) {
                    Navigator.pop(dlgCtx);
                  }
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('PIN successfully reset to default: 1234'),
                      backgroundColor: AppTheme.success,
                    ),
                  );
                },
                child: const Text('Verify & Reset'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(height: 20),

                        // Header Block
                        Column(
                          children: [
                            const AppLogo(size: 80),
                            const SizedBox(height: 20),
                            const Text(
                              'Attendance Admin',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Enter 4-digit PIN to access enterprise management console',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 28),

                            // 4 PIN Dots
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(4, (index) {
                                final isFilled = index < _enteredPin.length;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  margin: const EdgeInsets.symmetric(horizontal: 10),
                                  width: isFilled ? 18 : 16,
                                  height: isFilled ? 18 : 16,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _isError
                                        ? AppTheme.danger
                                        : (isFilled
                                            ? AppTheme.primary
                                            : const Color(0xFFE2E8F0)),
                                    boxShadow: isFilled && !_isError
                                        ? [
                                            BoxShadow(
                                              color: AppTheme.primary.withValues(alpha: 0.35),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                );
                              }),
                            ),

                            if (_errorMessage != null) ...[
                              const SizedBox(height: 12),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppTheme.danger,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ] else
                              const SizedBox(height: 20),
                          ],
                        ),

                        // Numeric Keypad
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16.0),
                          child: _buildKeypad(),
                        ),

                        // Bottom Help link
                        Padding(
                          padding: const EdgeInsets.only(bottom: 20.0),
                          child: TextButton.icon(
                            onPressed: _showForgotPinDialog,
                            icon: const Icon(
                              Icons.help_outline_rounded,
                              size: 16,
                              color: Color(0xFF94A3B8),
                            ),
                            label: const Text(
                              'Forgot PIN? (Default: 1234)',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3'].map(_buildKeypadButton).toList(),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6'].map(_buildKeypadButton).toList(),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9'].map(_buildKeypadButton).toList(),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildBiometricButton(),
            _buildKeypadButton('0'),
            _buildBackspaceButton(),
          ],
        ),
      ],
    );
  }

  Widget _buildBiometricButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _onBiometricPressed,
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFEFF6FF),
            border: Border.all(color: const Color(0xFFBFDBFE), width: 1),
          ),
          child: const Center(
            child: Icon(
              Icons.fingerprint_rounded,
              color: Color(0xFF2563EB),
              size: 28,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton(String digit) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onDigitPressed(digit),
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF8FAFC),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
          ),
          child: Center(
            child: Text(
              digit,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackspaceButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _onDeletePressed,
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 68,
          height: 68,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.transparent,
          ),
          child: const Center(
            child: Icon(
              Icons.backspace_outlined,
              color: Color(0xFF64748B),
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}

/// Helper to change PIN from within the app
void showChangePinSheet(BuildContext context, AdminProvider provider) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _ChangePinBottomSheet(provider: provider),
  );
}

class _ChangePinBottomSheet extends StatefulWidget {
  final AdminProvider provider;

  const _ChangePinBottomSheet({required this.provider});

  @override
  State<_ChangePinBottomSheet> createState() => _ChangePinBottomSheetState();
}

class _ChangePinBottomSheetState extends State<_ChangePinBottomSheet> {
  static final RegExp _pinRegex = RegExp(r'^\d{4}$');
  late final TextEditingController _currentPinCtrl;
  late final TextEditingController _newPinCtrl;
  late final TextEditingController _confirmPinCtrl;

  @override
  void initState() {
    super.initState();
    _currentPinCtrl = TextEditingController();
    _newPinCtrl = TextEditingController();
    _confirmPinCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _currentPinCtrl.dispose();
    _newPinCtrl.dispose();
    _confirmPinCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleUpdatePin() async {
    final curr = _currentPinCtrl.text.trim();
    final next = _newPinCtrl.text.trim();
    final conf = _confirmPinCtrl.text.trim();

    if (curr != widget.provider.adminPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Current PIN is incorrect.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    if (next.length != 4 || !_pinRegex.hasMatch(next)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New PIN must be exactly 4 digits.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    if (next != conf) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New PIN and confirmation do not match.'),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    await widget.provider.setAdminPin(next);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Security PIN updated successfully!'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lock_reset_rounded, color: AppTheme.primaryBlue, size: 24),
                    SizedBox(width: 10),
                    Text(
                      'Change Security PIN',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Enter current PIN and choose a new 4-digit PIN for console lock.',
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 18),

            // Current PIN
            const Text('Current 4-Digit PIN',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
            const SizedBox(height: 5),
            TextField(
              controller: _currentPinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                hintText: 'Enter current PIN',
                counterText: '',
                prefixIcon: Icon(Icons.password_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 14),

            // New PIN
            const Text('New 4-Digit PIN',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
            const SizedBox(height: 5),
            TextField(
              controller: _newPinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                hintText: 'Enter new 4-digit PIN',
                counterText: '',
                prefixIcon: Icon(Icons.pin_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 14),

            // Confirm New PIN
            const Text('Confirm New PIN',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppTheme.textDark)),
            const SizedBox(height: 5),
            TextField(
              controller: _confirmPinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                hintText: 'Re-enter new 4-digit PIN',
                counterText: '',
                prefixIcon: Icon(Icons.check_circle_outline_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 22),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _handleUpdatePin,
                child: const Text(
                  'UPDATE SECURITY PIN',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
