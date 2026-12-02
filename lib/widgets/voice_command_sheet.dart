import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../core/constants/app_colors.dart';
import '../core/theme/theme_colors.dart';
import '../core/utils/calculation_utils.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/transactions/presentation/add_transaction_screen.dart';
import '../features/transactions/providers/account_provider.dart';
import '../services/voice_expense_service.dart';

/// Sesli (veya yazılı) komutla gider, gelir ve hesap ekleme alt paneli.
class VoiceCommandSheet extends ConsumerStatefulWidget {
  /// true ise (ör. Yeni İşlem ekranından açıldığında) sonuç ekranı mevcut
  /// ekranın yerine açılır; böylece üst üste iki form birikmez.
  final bool replaceCurrentRoute;

  const VoiceCommandSheet({super.key, this.replaceCurrentRoute = false});

  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    bool replaceCurrentRoute = false,
  }) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          VoiceCommandSheet(replaceCurrentRoute: replaceCurrentRoute),
    );
  }

  @override
  ConsumerState<VoiceCommandSheet> createState() => _VoiceCommandSheetState();
}

class _VoiceCommandSheetState extends ConsumerState<VoiceCommandSheet> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final TextEditingController _controller = TextEditingController();
  bool _speechReady = false;
  bool _listening = false;
  bool _busy = false;
  String? _status;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onError: (e) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            _status = 'Ses tanıma hatası. Metin olarak yazabilirsiniz.';
          });
        },
        onStatus: (s) {
          if (!mounted) return;
          if (s == 'done' || s == 'notListening') {
            setState(() => _listening = false);
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _speechReady = ok;
        if (!ok) {
          _status = 'Mikrofon kullanılamıyor. Komutu aşağıya yazabilirsiniz.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _speechReady = false;
        _status = 'Mikrofon kullanılamıyor. Komutu aşağıya yazabilirsiniz.';
      });
    }
  }

  Future<void> _toggleListening() async {
    if (!_speechReady) {
      await _initSpeech();
      if (!_speechReady) return;
    }
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      _listening = true;
      _status = null;
    });
    try {
      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(localeId: 'tr_TR'),
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            _controller.text = result.recognizedWords;
            _controller.selection = TextSelection.collapsed(
              offset: _controller.text.length,
            );
          });
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _listening = false;
          _status = 'Dinleme başlatılamadı. Metin olarak yazabilirsiniz.';
        });
      }
    }
  }

  Future<void> _apply() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final apiKey = ref.read(authProvider).geminiApiKey;
    final accountsNotifier = ref.read(accountsProvider.notifier);

    setState(() => _busy = true);
    if (_listening) await _speech.stop();

    final cmd = await VoiceExpenseService.instance.parseTranscript(
      text,
      geminiApiKey: apiKey.isNotEmpty ? apiKey : null,
    );
    if (!mounted) return;

    if (cmd.intent == VoiceIntent.account) {
      final name = cmd.bankOrAccountName ?? 'Yeni Hesap';
      final type = cmd.accountType ?? 'Banka Hesabı';
      final balance = cmd.amount ?? 0.0;
      try {
        await accountsNotifier.addAccount(
          name: name,
          type: type,
          balance: balance,
        );
        navigator.pop();
        messenger?.showSnackBar(
          SnackBar(
            content: Text(
              '$name hesabı eklendi (${CalculationUtils.formatCurrency(balance)}).',
            ),
            backgroundColor: AppColors.secondary,
          ),
        );
      } catch (_) {
        setState(() {
          _busy = false;
          _status = 'Hesap eklenemedi, lütfen tekrar deneyin.';
        });
      }
      return;
    }

    if (!cmd.hasAmount) {
      setState(() {
        _busy = false;
        _status =
            'Tutar anlaşılamadı. Örn: "Akbank hesabımdan markete 350 TL harcadım".';
      });
      return;
    }

    navigator.pop();
    final route = MaterialPageRoute<void>(
      builder: (_) => AddTransactionScreen(
        initialType:
            cmd.intent == VoiceIntent.income ? TxType.income : TxType.expense,
        initialAmount: cmd.amount,
        initialCategory: cmd.category,
        initialNote: cmd.note,
        initialBankOrAccountName: cmd.bankOrAccountName,
      ),
      fullscreenDialog: true,
    );
    if (widget.replaceCurrentRoute) {
      await navigator.pushReplacement(route);
    } else {
      await navigator.push(route);
    }
  }

  @override
  void dispose() {
    _speech.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Sesli Komut',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Örn: "Akbank hesabımdan markete 350 TL harcadım" veya "Ziraat hesabı ekle bakiye 15000"',
                style: TextStyle(
                  fontSize: 12,
                  color: context.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: GestureDetector(
                  onTap: _toggleListening,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _listening
                          ? AppColors.error
                          : context.primaryButtonBg,
                    ),
                    child: Icon(
                      _listening ? Icons.stop : Icons.mic,
                      color: _listening ? Colors.white : context.primaryButtonFg,
                      size: 32,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _listening ? 'Dinleniyor...' : 'Konuşmak için dokunun',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                minLines: 2,
                maxLines: 4,
                style: TextStyle(color: context.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Veya metin olarak yazın...',
                  hintStyle: TextStyle(color: context.textMuted),
                  filled: true,
                  fillColor: context.surfaceLowColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              if (_status != null) ...[
                const SizedBox(height: 8),
                Text(
                  _status!,
                  style: TextStyle(fontSize: 12, color: context.accentRed),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.primaryButtonBg,
                    foregroundColor: context.primaryButtonFg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _busy ? null : _apply,
                  child: _busy
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: context.primaryButtonFg,
                          ),
                        )
                      : const Text(
                          'Analiz Et & Uygula',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
