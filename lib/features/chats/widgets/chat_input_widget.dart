import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb; // YENİ
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/providers/subscription_provider.dart';
import '../../../core/providers/credit_provider.dart';
import '../../ads/services/ad_service.dart';
import '../../../core/services/feature_flag_service.dart';
import '../../payment/premium_offer_screen.dart';
import '../services/chat_service.dart';
import '../../../core/services/typing_indicator_service.dart';
import '../../../core/services/audio_recorder_service.dart';
import '../../../core/services/cloudinary_service.dart';
import '../models/chat_models.dart';

class ChatInputWidget extends StatefulWidget {
  final String chatId;
  final String otherUserId;
  final ChatMessage? replyingTo;
  final VoidCallback onClearReply;
  final FocusNode? inputFocusNode;

  const ChatInputWidget({
    super.key,
    required this.chatId,
    required this.otherUserId,
    this.replyingTo,
    required this.onClearReply,
    this.inputFocusNode,
  });

  @override
  State<ChatInputWidget> createState() => _ChatInputWidgetState();
}

class _ChatInputWidgetState extends State<ChatInputWidget> {
  final TextEditingController _messageController = TextEditingController();
  final ChatService _chatService = ChatService();
  final TypingIndicatorService _typingService = TypingIndicatorService();
  final AudioRecorderService _audioRecorder = AudioRecorderService();

  bool _isUploading = false;
  bool _isRecording = false;
  int _recordingDuration = 0;
  Timer? _typingDebounceTimer;
  bool _isTypingSent = false;

  @override
  void initState() {
    super.initState();
    _audioRecorder.onDurationUpdate = (duration) {
      if (mounted) setState(() => _recordingDuration = duration);
    };
  }

  @override
  void dispose() {
    _typingDebounceTimer?.cancel();
    _typingService.stopTyping(widget.chatId);
    _messageController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _onTypingChanged(String text) {
    _typingDebounceTimer?.cancel();
    if (text.trim().isNotEmpty) {
      if (!_isTypingSent) {
        _isTypingSent = true;
        _typingService.startTyping(widget.chatId);
      }
      _typingDebounceTimer = Timer(const Duration(seconds: 2), () {
        if (_isTypingSent) {
          _isTypingSent = false;
          _typingService.stopTyping(widget.chatId);
        }
      });
    } else if (_isTypingSent) {
      _isTypingSent = false;
      _typingService.stopTyping(widget.chatId);
    }
  }

  void _showOutOfMessageCreditsModal() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF141416) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF111113);
    final mutedColor = isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B);
    final borderColor = isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7);
    final outerMessenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return Consumer2<CreditProvider, SubscriptionProvider>(
          builder: (ctx, creditProvider, subProvider, _) {
            final canWatchAd = creditProvider.canWatchAdForMessageCredit;
            final adWatchesToday = creditProvider.messageAdWatchesToday;

            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                24 + MediaQuery.of(ctx).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: borderColor, width: 1.0)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E22) : const Color(0xFFF4F4F5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.chat_bubble_outline_rounded, color: textColor, size: 30),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Günlük mesaj hakkın bitti',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bugünkü ücretsiz mesaj hakkını kullandın. Devam etmek için kısa bir reklam izle veya üyeliğe geç.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 13.5,
                      color: mutedColor,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Option 1: Watch Ad (+1 Message Credit)
                  ElevatedButton(
                    onPressed: canWatchAd
                        ? () {
                            Navigator.pop(sheetCtx);
                            final tier = subProvider.currentTier;
                            AdService().showRewardedAdForMessageCredit(
                              tier: tier,
                              onReward: () async {
                                final success = await creditProvider.rewardForMessageCreditAd();
                                outerMessenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      success
                                          ? '+1 mesaj hakkı hesabına eklendi.'
                                          : 'Mesaj hakkı eklenirken bir sorun oluştu.',
                                    ),
                                    backgroundColor: success ? const Color(0xFF18181B) : AppColors.error,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                              onAdUnavailable: () {
                                outerMessenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('Şu anda uygun reklam bulunamadı. Lütfen daha sonra tekrar deneyin.'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : const Color(0xFF111113),
                      foregroundColor: isDark ? const Color(0xFF111113) : Colors.white,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.play_circle_outline_rounded, size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            canWatchAd
                                ? 'Reklam İzle (+1 Mesaj Hakkı)'
                                : 'Günlük reklam limiti doldu ($adWatchesToday/10)',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Option 2: Buy Subscription (Unlimited)
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PremiumOfferScreen()),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: textColor,
                      side: BorderSide(color: borderColor, width: 1.2),
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.workspace_premium_outlined, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Sınırsız Mesajlaş (Üyelik Al)',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final subProvider = context.read<SubscriptionProvider>();
    final creditProvider = context.read<CreditProvider>();
    final tier = subProvider.currentTier;
    final replyTo = widget.replyingTo;

    // Free users check daily message credits before sending
    if (tier == 'free' && creditProvider.messageCreditsRemaining <= 0) {
      _showOutOfMessageCreditsModal();
      return;
    }

    _messageController.clear();
    _typingService.stopTyping(widget.chatId);

    try {
      if (replyTo != null) {
        await _chatService.sendReplyMessage(
          widget.chatId,
          text,
          widget.otherUserId,
          replyTo.id,
          replyTo.content,
        );
      } else {
        await _chatService.sendMessage(
          widget.chatId,
          text,
          widget.otherUserId,
        );
      }

      if (tier == 'free') {
        await creditProvider.useMessageCredit();
      }
      widget.onClearReply();
    } catch (e) {
      // Restore message text on failure and notify user
      if (_messageController.text.isEmpty) {
        _messageController.text = text;
        _messageController.selection = TextSelection.fromPosition(
          TextPosition(offset: _messageController.text.length),
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mesaj gönderilemedi. Lütfen tekrar deneyin.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);

    if (image != null) {
      setState(() => _isUploading = true);
      try {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text('Fotoğraf gönderiliyor...'), duration: Duration(seconds: 1)),
          );
        }
        
        await _chatService.sendImage(widget.chatId, image, widget.otherUserId);
        
        widget.onClearReply();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fotoğraf gönderilemedi.')),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _startRecording() async {
    final userProvider = context.read<UserProvider>();
    final userTier = userProvider.currentUser?.subscriptionTier ?? 'free';
    
    if (!FeatureFlagService().isVoiceMessageEnabled(userTier)) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const PremiumOfferScreen()));
      return;
    }

    final started = await _audioRecorder.startRecording();
    if (started) {
      setState(() {
        _isRecording = true;
        _recordingDuration = 0;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mikrofon erişimi için izin vermeniz gerekiyor'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _stopAndSendRecording() async {
    if (!_isRecording) return;
    
    setState(() => _isUploading = true);
    
    try {
      final filePath = await _audioRecorder.stopRecording();
      final duration = _recordingDuration;
      
      setState(() {
        _isRecording = false;
        _recordingDuration = 0;
      });
      
      if (filePath == null) {
        throw Exception('Ses kaydı alınamadı');
      }
      
      Uint8List bytes;
      if (kIsWeb) {
         final xfile = XFile(filePath);
         bytes = await xfile.readAsBytes();
      } else {
         final file = File(filePath);
         bytes = await file.readAsBytes();
      }
      
      final audioUrl = await CloudinaryService.uploadAudioBytes(bytes);
      
      if (audioUrl != null) {
        await _chatService.sendVoiceMessage(
          widget.chatId, 
          audioUrl, 
          widget.otherUserId,
          durationSeconds: duration,
        );
        
        if (!kIsWeb) {
            final file = File(filePath);
            if (await file.exists()) {
              await file.delete();
            }
        }
        widget.onClearReply();
      } else {
        throw Exception('Ses yüklenemedi');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ses mesajı gönderilemedi'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _cancelRecording() async {
    await _audioRecorder.cancelRecording();
    setState(() {
      _isRecording = false;
      _recordingDuration = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isRecording) return _buildRecordingUI();
    return _buildInputBar();
  }

  Widget _buildInputBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? AppColors.cardDark : Colors.white;
    final borderColor = isDark ? Colors.white10 : const Color(0xFFEEEEEE);
    final iconColor = isDark ? Colors.white : Colors.black;
    final inputTextColor = isDark ? Colors.white : Colors.black;
    final inputFillColor = isDark ? AppColors.surfaceDark : AppColors.scaffold;
    final hintTextColor = isDark ? Colors.white30 : Colors.black.withValues(alpha: 0.3);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: barBg,
          border: Border(
            top: BorderSide(color: borderColor, width: 1.0),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            IconButton(
              icon: _isUploading 
                  ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: iconColor))
                  : Icon(Icons.image, color: iconColor),
              onPressed: _isUploading ? null : _pickAndSendImage,
            ),
            IconButton(
              icon: Icon(Icons.mic, color: iconColor),
              onPressed: _startRecording,
            ),
            Expanded(
              child: TextField(
                controller: _messageController,
                focusNode: widget.inputFocusNode,
                style: GoogleFonts.outfit(color: inputTextColor, fontWeight: FontWeight.w700),
                onChanged: _onTypingChanged,
                decoration: InputDecoration(
                  hintText: 'MESAJ YAZ...',
                  hintStyle: GoogleFonts.outfit(color: hintTextColor, fontWeight: FontWeight.w900, fontSize: 12),
                  filled: true,
                  fillColor: inputFillColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: borderColor, width: 1.0),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: borderColor, width: 1.0),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                maxLines: null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.white : const Color(0xFF111113),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Icon(Icons.send_rounded, color: isDark ? const Color(0xFF111113) : Colors.white, size: 20),
                onPressed: _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingUI() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? AppColors.cardDark : Colors.white;
    final borderColor = isDark ? Colors.white10 : const Color(0xFFEEEEEE);
    final textColor = isDark ? Colors.white : Colors.black;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: barBg,
          border: Border(
            top: BorderSide(color: borderColor, width: 1.0),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.close_rounded, color: AppColors.red),
              onPressed: _cancelRecording,
            ),
            const SizedBox(width: 8),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.red,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor, width: 1.0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'SES KAYDEDİLİYOR...',
                    style: GoogleFonts.outfit(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    AudioRecorderService.formatDuration(_recordingDuration),
                    style: GoogleFonts.outfit(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.white : const Color(0xFF111113),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: _isUploading
                    ? SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: isDark ? const Color(0xFF111113) : Colors.white,
                        ),
                      )
                    : Icon(Icons.send_rounded, color: isDark ? const Color(0xFF111113) : Colors.white, size: 20),
                onPressed: _isUploading ? null : _stopAndSendRecording,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
