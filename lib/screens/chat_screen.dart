import 'package:flutter/material.dart';

import '../design/app_design.dart';
import '../services/chatbot_service.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import 'api_key_dialog.dart';

/// Chat page — a chatbox at the top with a circular enter button beneath it,
/// and the running conversation below. The assistant can read and write the
/// user's data through tools.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _submit() {
    final String text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    AppScope.of(context).sendMessage(text);
    _scrollToEnd();
  }

  Future<void> _openApiKeyDialog(AppState state) async {
    final String? key = await showApiKeyDialog(
      context,
      currentKey: state.apiKey,
    );
    if (key == null || !mounted) return;
    try {
      if (key.isEmpty) {
        await state.clearApiKey();
      } else {
        await state.setApiKey(key);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update the API key. ($error)')),
      );
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final AppState state = AppScope.of(context);
    final TextTheme text = Theme.of(context).textTheme;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: tokens.borderMd,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      textAlign: TextAlign.center,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submit(),
                      style: text.bodyLarge,
                      decoration: const InputDecoration(
                        hintText: 'Ask MedAI anything…',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Gemini API key',
                    icon: const Icon(Icons.key_outlined),
                    color: AppColors.textMuted,
                    onPressed: () => _openApiKeyDialog(state),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _EnterButton(onTap: _submit),
            const SizedBox(height: AppSpacing.xl),
            Expanded(
              child: state.messages.isEmpty
                  ? const _ChatIntro()
                  : ListView.separated(
                      controller: _scroll,
                      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                      itemCount:
                          state.messages.length + (state.sending ? 1 : 0),
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.lg),
                      itemBuilder: (BuildContext context, int index) {
                        if (index >= state.messages.length) {
                          return const _TypingIndicator();
                        }
                        return _Bubble(message: state.messages[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatIntro extends StatelessWidget {
  const _ChatIntro();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Text(
        'Tell me what you ate, how you slept, or how a habit is going.',
        textAlign: TextAlign.center,
        style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool user = message.fromUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: user ? AppColors.primary : AppColors.surfaceMuted,
          borderRadius: const BorderRadius.all(Radius.circular(14)),
        ),
        child: Text(
          message.text,
          style: text.bodyMedium?.copyWith(
            color: user ? AppColors.textOnBrand : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        'MedAI is thinking…',
        style: text.bodySmall?.copyWith(color: AppColors.textMuted),
      ),
    );
  }
}

class _EnterButton extends StatelessWidget {
  const _EnterButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: scheme.primary,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.arrow_downward_rounded,
          color: scheme.onPrimary,
          size: 22,
        ),
      ),
    );
  }
}
