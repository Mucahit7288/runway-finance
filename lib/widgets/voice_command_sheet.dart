import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../core/constants/app_colors.dart';
import '../core/theme/theme_colors.dart';
import '../core/utils/app_toast.dart';
import '../core/utils/calculation_utils.dart';
import '../core/utils/sound_service.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/transactions/presentation/add_transaction_screen.dart';
import '../features/transactions/providers/account_provider.dart';
import '../services/voice_expense_service.dart';

/// Sesli komut çalışma modu.
enum VoiceCommandMode { general, addAccount }

/// Sesli (veya yazılı) komutla gider, gelir ve hesap ekleme alt paneli.
class VoiceCommandSheet extends ConsumerStatefulWidget {
  /// true ise (ör. Yeni İşlem ekranından açıldığında) sonuç ekranı mevcut
  /// ekranın yerine açılır; böylece üst üste iki form birikmez.
  final bool replaceCurrentRoute;

  /// `addAccount` modunda sesli komut doğrudan hesap eklemeye odaklanır.
  final VoiceCommandMode mode;

  /// Verildiğinde `addAccount` modunda hesabı formu doldurup geri bildirmek için çağrılır.
  final ValueChanged<ParsedVoiceCommand>? onAccountParsed;

  const VoiceCommandSheet({
    super.key,
    this.replaceCurrentRoute = false,
    this.mode = VoiceCommandMode.general,
    this.onAccountParsed,
  });

  static Future<void> show(
    BuildContext context,
    WidgetRef ref, {
    bool replaceCurrentRoute = false,
    VoiceCommandMode mode = VoiceCommandMode.general,
    ValueChanged<ParsedVoiceCommand>? onAccountParsed,
  }) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => VoiceCommandSheet(
        replaceCurrentRoute: replaceCurrentRoute,
        mode: mode,
        onAccountParsed: onAccountParsed,
      ),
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
  ParsedVoiceCommand? _livePreview;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _controller.addListener(_updateLivePreview);
  }

  void _updateLivePreview() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      if (_livePreview != null && mounted) {
        setState(() => _livePreview = null);
      }
      return;
    }
    final accountNames = ref.read(accountsProvider).map((a) => a.name).toList();
    final preview = VoiceExpenseService.instance.parseTranscriptLocally(
      text,
      knownAccountNames: accountNames,
      forceAccountMode: widget.mode == VoiceCommandMode.addAccount,
    );
    if (mounted) {
      setState(() => _livePreview = preview);
    }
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
    AppSoundService.instance.play(UiSound.voiceStart);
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
    final apiKey = ref.read(authProvider).geminiApiKey;
    final accounts = ref.read(accountsProvider);
    final accountNames = accounts.map((a) => a.name).toList();
    final accountsNotifier = ref.read(accountsProvider.notifier);

    setState(() => _busy = true);
    if (_listening) await _speech.stop();

    final cmd = await VoiceExpenseService.instance.parseTranscript(
      text,
      geminiApiKey: apiKey.isNotEmpty ? apiKey : null,
      knownAccountNames: accountNames,
      forceAccountMode: widget.mode == VoiceCommandMode.addAccount,
    );
    if (!mounted) return;

    if (cmd.intent == VoiceIntent.account) {
      if (widget.onAccountParsed != null) {
        navigator.pop();
        widget.onAccountParsed!(cmd);
        return;
      }

      final name = cmd.bankOrAccountName ?? 'Yeni Hesap';
      final type = cmd.accountType ?? 'Banka Hesabı';
      final balance = cmd.amount ?? 0.0;
      try {
        await accountsNotifier.addAccount(
          name: name,
          type: type,
          balance: balance,
        );
        if (!mounted) return;
        navigator.pop();
        AppToast.showSuccess(
          context,
          '$name hesabı eklendi (${CalculationUtils.formatCurrency(balance)}).',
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
            'Tutar anlaşılamadı. Örn: "Akbank hesabıma 500 TL yükle" veya "Kuveyt hesabımdan 250 TL harcadım".';
      });
      return;
    }

    navigator.pop();
    final txType = switch (cmd.intent) {
      VoiceIntent.income => TxType.income,
      VoiceIntent.transfer => TxType.transfer,
      VoiceIntent.expense || VoiceIntent.account => TxType.expense,
    };
    final route = MaterialPageRoute<void>(
      builder: (_) => AddTransactionScreen(
        initialType: txType,
        initialAmount: cmd.amount,
        initialCategory: cmd.category,
        initialNote: cmd.note,
        initialBankOrAccountName: cmd.bankOrAccountName,
        initialTargetBankOrAccountName: cmd.targetBankOrAccountName,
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
    _controller.removeListener(_updateLivePreview);
    _speech.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAddAccount = widget.mode == VoiceCommandMode.addAccount;
    final title = isAddAccount ? 'Sesle Hesap Ekle' : 'Sesli Komut';
    final hintExamples = isAddAccount
        ? 'Örn: "Kuveyt Türk banka hesabı ekle bakiye 12500" veya "Garanti kredi kartı bakiye 4000"'
        : 'Örn: "Akbank 500 TL arttır" · "Kuveyt 200 TL azalt" · "Akbank\'tan Kuveyt\'e 1000 TL transfer"';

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
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                hintExamples,
                style: TextStyle(
                  fontSize: 12,
                  color: context.textMuted,
                ),
              ),
              if (!isAddAccount) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(
                      alpha: context.isDark ? 0.16 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.tips_and_updates_outlined,
                        size: 16,
                        color: context.isDark
                            ? AppColors.warning
                            : AppColors.onWarningContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'İpucu: Doğru işlem için cümlenizde mutlaka "arttır", "azalt" veya "transfer" kelimesini kullanın.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: context.isDark
                                ? Colors.amber.shade200
                                : AppColors.onWarningContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
              if (_livePreview != null) ...[
                const SizedBox(height: 10),
                _VoicePreviewCard(preview: _livePreview!),
              ],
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
                      : Text(
                          isAddAccount ? 'Hesap Bilgilerini Aktar' : 'Analiz Et & Uygula',
                          style: const TextStyle(fontWeight: FontWeight.w600),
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

class _VoicePreviewCard extends StatelessWidget {
  final ParsedVoiceCommand preview;

  const _VoicePreviewCard({required this.preview});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (preview.intent) {
      VoiceIntent.income => ('Gelir / Arttırma', context.accentGreen),
      VoiceIntent.expense => ('Gider / Azaltma', context.accentRed),
      VoiceIntent.transfer => ('Transfer', const Color(0xFF2563EB)),
      VoiceIntent.account => ('Yeni Hesap', context.accentPrimary),
    };

    final accountDisplay = preview.intent == VoiceIntent.transfer
        ? '${preview.bankOrAccountName ?? 'Kaynak?'} → ${preview.targetBankOrAccountName ?? 'Hedef?'}'
        : preview.bankOrAccountName;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (preview.isIntentAmbiguous ? AppColors.warning : color)
              .withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              if (accountDisplay != null)
                Text(
                  accountDisplay,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              if (preview.hasAmount)
                Text(
                  CalculationUtils.formatCurrency(preview.amount!),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              if (preview.intent != VoiceIntent.account)
                Text(
                  '• ${preview.category}',
                  style: TextStyle(
                    fontSize: 11,
                    color: context.textMuted,
                  ),
                )
              else if (preview.accountType != null)
                Text(
                  '• ${preview.accountType}',
                  style: TextStyle(
                    fontSize: 11,
                    color: context.textMuted,
                  ),
                ),
            ],
          ),
          if (preview.isIntentAmbiguous) ...[
            const SizedBox(height: 6),
            Text(
              '⚠️ İşlem yönü net değil: lütfen "arttır", "azalt" veya "transfer" kelimesini ekleyin.',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.isDark
                    ? Colors.amber.shade200
                    : AppColors.onWarningContainer,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
