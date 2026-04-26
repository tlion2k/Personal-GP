import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class AuthService {
  static const _kPinHash = 'pgp_pin_hash';
  static const _kPinSalt = 'pgp_pin_salt';
  static const _kIsSetup = 'pgp_is_setup';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  final _localAuth = LocalAuthentication();

  Future<bool> get isSetup async =>
      (await _storage.read(key: _kIsSetup)) == 'true';

  Future<void> setupPin(String pin) async {
    final rng = Random.secure();
    final saltBytes = List.generate(16, (_) => rng.nextInt(256));
    final salt = saltBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _storage.write(key: _kPinHash, value: _hashPin(pin, salt));
    await _storage.write(key: _kPinSalt, value: salt);
    await _storage.write(key: _kIsSetup, value: 'true');
  }

  Future<bool> verifyPin(String pin) async {
    final salt = await _storage.read(key: _kPinSalt);
    final storedHash = await _storage.read(key: _kPinHash);
    if (salt == null || storedHash == null) return false;
    return _hashPin(pin, salt) == storedHash;
  }

  Future<bool> get isBiometricAvailable async {
    try {
      return await _localAuth.canCheckBiometrics &&
          await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Verificar identidad para abrir Personal GP',
        options: const AuthenticationOptions(biometricOnly: false),
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> changePin(String oldPin, String newPin) async {
    final ok = await verifyPin(oldPin);
    if (!ok) throw const FormatException('PIN incorrecto');
    final rng = Random.secure();
    final saltBytes = List.generate(16, (_) => rng.nextInt(256));
    final salt = saltBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _storage.write(key: _kPinHash, value: _hashPin(newPin, salt));
    await _storage.write(key: _kPinSalt, value: salt);
  }

  String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$pin:$salt:pgp_v1');
    return sha256.convert(bytes).toString();
  }
}
