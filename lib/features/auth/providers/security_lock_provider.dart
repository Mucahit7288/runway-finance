import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/biometric_service.dart';

/// Uygulama kilit durumu.
class SecurityLockState {
  final bool isInitialized;
  final bool isLocked;
  final bool biometricEnabled;
  final bool pinEnabled;
  final bool hasPin;

  const SecurityLockState({
    this.isInitialized = false,
    this.isLocked = false,
    this.biometricEnabled = false,
    this.pinEnabled = false,
    this.hasPin = false,
  });

  bool get isAnyLockEnabled => biometricEnabled || (pinEnabled && hasPin);

  SecurityLockState copyWith({
    bool? isInitialized,
    bool? isLocked,
    bool? biometricEnabled,
    bool? pinEnabled,
    bool? hasPin,
  }) {
    return SecurityLockState(
      isInitialized: isInitialized ?? this.isInitialized,
      isLocked: isLocked ?? this.isLocked,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      hasPin: hasPin ?? this.hasPin,
    );
  }
}

/// Biyometrik ve PIN kilit durumunu yöneten Riverpod Notifier.
class SecurityLockNotifier extends StateNotifier<SecurityLockState> {
  final BiometricService _service;

  SecurityLockNotifier([BiometricService? service])
      : _service = service ?? BiometricService.instance,
        super(const SecurityLockState()) {
    _init();
  }

  Future<void> _init() async {
    try {
      final bio = await _service.isBiometricEnabled();
      final hasPin = await _service.hasPin();
      final pinOn = hasPin && await _service.isPinEnabled();
      final shouldLock = bio || pinOn;
      if (!mounted) return;
      state = SecurityLockState(
        isInitialized: true,
        isLocked: shouldLock,
        biometricEnabled: bio,
        pinEnabled: pinOn,
        hasPin: hasPin,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isInitialized: true, isLocked: false);
    }
  }

  void unlock() {
    if (!state.isLocked) return;
    state = state.copyWith(isLocked: false);
  }

  void lockIfEnabled() {
    if (!state.isAnyLockEnabled || state.isLocked) return;
    state = state.copyWith(isLocked: true);
  }

  Future<void> toggleBiometric(bool enabled) async {
    await _service.setBiometricEnabled(enabled);
    if (!mounted) return;
    state = state.copyWith(biometricEnabled: enabled);
  }

  Future<void> savePin(String pin) async {
    await _service.setPin(pin);
    if (!mounted) return;
    state = state.copyWith(
      hasPin: true,
      pinEnabled: true,
    );
  }

  Future<void> disablePin() async {
    await _service.clearPin();
    if (!mounted) return;
    state = state.copyWith(
      hasPin: false,
      pinEnabled: false,
    );
  }

  Future<void> resetOnLogout() async {
    state = state.copyWith(isLocked: false);
  }
}

final securityLockProvider =
    StateNotifierProvider<SecurityLockNotifier, SecurityLockState>(
  (ref) => SecurityLockNotifier(),
);
