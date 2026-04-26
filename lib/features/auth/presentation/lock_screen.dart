import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/providers/app_providers.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  bool _isSetup = false;
  bool _isConfirming = false;
  String _pin = '';
  String _firstPin = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkSetup();
  }

  Future<void> _checkSetup() async {
    final auth = ref.read(authServiceProvider);
    final setup = await auth.isSetup;
    if (mounted) setState(() { _isSetup = setup; _loading = false; });
    if (setup) _tryBiometric();
  }

  Future<void> _tryBiometric() async {
    final auth = ref.read(authServiceProvider);
    if (!await auth.isBiometricAvailable) return;
    final ok = await auth.authenticateWithBiometric();
    if (ok && mounted) _unlock();
  }

  void _onDigit(String digit) {
    if (_pin.length >= 6) return;
    setState(() { _pin += digit; _error = null; });
    if (_pin.length == 6) _onPinComplete();
  }

  void _onDelete() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _onPinComplete() async {
    final auth = ref.read(authServiceProvider);

    if (!_isSetup) {
      if (!_isConfirming) {
        setState(() { _firstPin = _pin; _pin = ''; _isConfirming = true; });
      } else {
        if (_pin == _firstPin) {
          await auth.setupPin(_pin);
          if (mounted) _unlock();
        } else {
          setState(() { _pin = ''; _firstPin = ''; _isConfirming = false;
            _error = 'Los PIN no coinciden. Inténtalo de nuevo.'; });
        }
      }
      return;
    }

    final ok = await auth.verifyPin(_pin);
    if (ok && mounted) {
      _unlock();
    } else {
      if (mounted) setState(() { _pin = ''; _error = 'PIN incorrecto'; });
    }
  }

  void _unlock() {
    ref.read(dbProvider.notifier).state = AppDatabase();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final title = !_isSetup
        ? (_isConfirming ? 'Confirma tu PIN' : 'Crea tu PIN')
        : 'Ingresa tu PIN';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const Icon(Icons.lock_outline, size: 48, color: AppColors.accent),
            const SizedBox(height: 12),
            Text('Personal GP',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 32),
            _PinDots(length: _pin.length),
            const SizedBox(height: 12),
            if (_error != null)
              Text(_error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            const Spacer(),
            _Numpad(onDigit: _onDigit, onDelete: _onDelete,
                onBiometric: _isSetup ? _tryBiometric : null),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _PinDots extends StatelessWidget {
  const _PinDots({required this.length});
  final int length;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (i) {
        final filled = i < length;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 16, height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? AppColors.accent : Colors.transparent,
            border: Border.all(
              color: filled ? AppColors.accent : AppColors.textSecondaryLight,
              width: 2,
            ),
          ),
        );
      }),
    );
  }
}

class _Numpad extends StatelessWidget {
  const _Numpad({required this.onDigit, required this.onDelete, this.onBiometric});
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    final keys = ['1','2','3','4','5','6','7','8','9'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: [
          ...List.generate(3, (row) => Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: keys.skip(row * 3).take(3).map((d) =>
              _DigitKey(digit: d, onTap: () => onDigit(d))).toList(),
          )),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              onBiometric != null
                  ? _IconKey(icon: Icons.fingerprint, onTap: onBiometric!)
                  : const SizedBox(width: 72),
              _DigitKey(digit: '0', onTap: () => onDigit('0')),
              _IconKey(icon: Icons.backspace_outlined, onTap: onDelete),
            ],
          ),
        ],
      ),
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({required this.digit, required this.onTap});
  final String digit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72, height: 72,
        margin: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Center(
          child: Text(digit,
              style: Theme.of(context).textTheme.headlineMedium),
        ),
      ),
    );
  }
}

class _IconKey extends StatelessWidget {
  const _IconKey({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 72, height: 72,
        child: Icon(icon, size: 28, color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}
