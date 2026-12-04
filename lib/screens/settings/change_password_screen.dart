import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_background.dart';
import '../../widgets/glass.dart';
import '../../widgets/sf_icon.dart';

/// 修改密码 — second-level page reached from 设置 › 账号 › 修改密码.
///
/// iOS 27 style: large title with a 44pt back button, then a single frosted
/// card with three labelled password fields and a submit button.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_old.text.isEmpty) return toast(context, '请输入当前密码');
    if (_new.text.length < 6) return toast(context, '新密码长度至少为 6 位');
    if (_new.text != _confirm.text) return toast(context, '两次输入的新密码不一致');
    setState(() => _busy = true);
    try {
      await context.read<AppState>().api.changePassword(_old.text, _new.text);
      _old.clear();
      _new.clear();
      _confirm.clear();
      if (mounted) toast(context, '密码已修改');
    } catch (e) {
      if (mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Scaffold(
      backgroundColor: t.bg0,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 14, 6),
                child: Row(
                  children: [
                    GlassCircleButton('back', size: 44, onTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/settings');
                      }
                    }),
                    const SizedBox(width: 10),
                    Text(
                      '修改密码',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: t.ink,
                        height: 1.1,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                      child: Text(
                        '账号安全'.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    SoftCard(
                      radius: 18,
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Field(label: '当前密码', controller: _old, hint: '请输入当前密码'),
                          _Field(label: '新密码', controller: _new, hint: '至少 6 位'),
                          _Field(label: '确认新密码', controller: _confirm, hint: '再次输入新密码'),
                          const SizedBox(height: 6),
                          FilledButton(
                            onPressed: _busy ? null : _submit,
                            child: Text(_busy ? '修改中…' : '修改密码'),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                      child: Text(
                        '修改成功后，其他设备上的登录状态不受影响。',
                        style: TextStyle(fontSize: 12, color: t.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// iOS 27 text field row — label above a 44pt input with a leading glyph.
class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  const _Field({required this.label, required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: t.muted)),
          const SizedBox(height: 5),
          Container(
            height: 44,
            // 3pt bottom inset nudges the centred content up ~1.5pt — CJK
            // glyphs otherwise read a touch low inside the pill.
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 3),
            decoration: BoxDecoration(
              color: t.glass2.withValues(alpha: .5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                SfIcon('key', size: 16, color: t.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: controller,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textAlignVertical: TextAlignVertical.center,
                    style: TextStyle(fontSize: 15, color: t.ink),
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: TextStyle(fontSize: 14, color: t.dim),
                      filled: false,
                      // Collapse the decorator so its intrinsic height equals
                      // the text height — the Row then centres text and glyph.
                      isCollapsed: true,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}