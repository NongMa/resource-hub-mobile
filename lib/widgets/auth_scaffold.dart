import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import 'app_background.dart';
import 'glass.dart';

/// Shared glass auth card used by login / register / forgot screens.
class AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Scaffold(
      backgroundColor: t.bg0,
      extendBody: true,
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    GlassIconAction('back', onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/login');
                      }
                    }),
                    const Spacer(),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const AppLogo(size: 40),
                    const SizedBox(width: 12),
                    Text('NongMa Drive', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: t.ink)),
                  ],
                ),
                const SizedBox(height: 22),
                Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: t.ink)),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(fontSize: 13, color: t.muted)),
                const SizedBox(height: 20),
                SoftCard(
                  radius: 26,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 60-second countdown email-code field.
class EmailCodeField extends StatefulWidget {
  final TextEditingController controller;
  final Future<String?> Function() send;
  final String label;

  const EmailCodeField({
    super.key,
    required this.controller,
    required this.send,
    this.label = '邮箱验证码',
  });

  @override
  State<EmailCodeField> createState() => _EmailCodeFieldState();
}

class _EmailCodeFieldState extends State<EmailCodeField> {
  int _countdown = 0;
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.label, style: TextStyle(fontSize: 13, color: t.muted)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: widget.controller,
                keyboardType: TextInputType.number,
                maxLength: 6,
                style: TextStyle(fontSize: 15, color: t.ink),
                decoration: const InputDecoration(
                  hintText: '6 位验证码',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: (_countdown > 0 || _sending)
                  ? null
                  : () async {
                      setState(() => _sending = true);
                      final err = await widget.send();
                      if (!mounted) return;
                      setState(() {
                        _sending = false;
                        if (err == null) _countdown = 60;
                      });
                      if (err != null) {
                        toast(this.context, err);
                      } else {
                        toast(this.context, '验证码已发送');
                        _tick();
                      }
                    },
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                minimumSize: const Size(0, 46),
              ),
              child: Text(_countdown > 0 ? '$_countdown s' : '发送', style: const TextStyle(fontSize: 14)),
            ),
          ],
        ),
      ],
    );
  }

  void _tick() async {
    while (_countdown > 0 && mounted) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      setState(() => _countdown--);
    }
  }
}
