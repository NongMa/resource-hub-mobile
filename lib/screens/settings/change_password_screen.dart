import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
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
  final _titleController = GlassLargeTitleController();
  bool _busy = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    _titleController.dispose();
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
    final pad = MediaQuery.paddingOf(context);
    return GlassScaffold(
      backgroundColor: t.bg0,
      background: const AppBackdrop(),
      appBar: GlassAppBar(
        title: Text(
          '修改密码',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: t.ink),
        ),
        leading: GlassCircleButton('back', size: 44, onTap: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/settings');
          }
        }),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        largeTitleController: _titleController,
      ),
      body: CustomScrollView(
        controller: _titleController.scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: pad.top + 44)),
          GlassLargeTitle(
            text: '修改密码',
            controller: _titleController,
            color: t.ink,
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(18 + pad.left, 0, 18 + pad.right, 40 + pad.bottom),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                GlassGroupedSection(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  margin: EdgeInsets.zero,
                  header: Text(
                    '账号安全'.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.6,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Field(label: '当前密码', controller: _old, hint: '请输入当前密码'),
                          const SizedBox(height: 10),
                          _Field(label: '新密码', controller: _new, hint: '至少 6 位'),
                          const SizedBox(height: 10),
                          _Field(label: '确认新密码', controller: _confirm, hint: '再次输入新密码'),
                          const SizedBox(height: 14),
                          PrimaryButton(
                            _busy ? '修改中…' : '修改密码',
                            onPressed: _busy ? null : _submit,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                  child: Text(
                    '修改成功后，其他设备上的登录状态不受影响。',
                    style: TextStyle(fontSize: 12, color: t.muted),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// iOS 27 text field row — label above an obscured input with a leading glyph.
class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  const _Field({required this.label, required this.controller, required this.hint});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: t.muted)),
        const SizedBox(height: 5),
        GlassTextField(
          controller: controller,
          placeholder: hint,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          prefixIcon: SfIcon('key', size: 16, color: t.muted),
          iconSpacing: 10,
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const LiquidRoundedRectangle(borderRadius: 10),
          textStyle: TextStyle(fontSize: 15, color: t.ink),
          placeholderStyle: TextStyle(fontSize: 14, color: t.dim),
        ),
      ],
    );
  }
}