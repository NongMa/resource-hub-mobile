import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/sf_icon.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  String? _done;
  bool _busy = false;

  Future<String?> _sendCode() async {
    if (!context.read<AppState>().serverConfigured) return '请先返回登录页配置服务器地址';
    if (_email.text.trim().isEmpty) return '请输入邮箱';
    try {
      final r = await context.read<AppState>().api
          .sendEmailCode(_email.text.trim(), 'reset');
      if (r['ok'] != true) return r['error']?.toString() ?? '发送失败';
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> _reset() async {
    if (!context.read<AppState>().serverConfigured) return;
    if (_pass.text.length < 6) {
      setState(() => _error = '密码长度至少为6位');
      return;
    }
    if (_pass.text != _confirm.text) {
      setState(() => _error = '两次输入的密码不一致');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().api.resetPassword(
            _email.text.trim(),
            _pass.text,
            _code.text.trim(),
          );
      setState(() => _done = '密码已重置，请使用新密码登录');
    } catch (e) {
      setState(() =>
          _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done != null) {
      return AuthScaffold(
        title: '重置成功',
        subtitle: _done!,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              child: const Center(child: SfIcon('check', size: 26, color: AppColors.green)),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => context.go('/login'),
            child: const Text('返回登录'),
          ),
        ],
      );
    }
    final configured = context.watch<AppState>().serverConfigured;
    return AuthScaffold(
      title: '忘记密码',
      subtitle: '通过邮箱验证码设置新密码',
      footer: Center(
        child: TextButton(
          onPressed: () => context.go('/login'),
          child: const Text('想起密码了？去登录'),
        ),
      ),
      children: [
        AuthField(
          controller: _email,
          label: '邮箱',
          hint: 'name@example.com',
          icon: 'person',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        EmailCodeField(
          controller: _code,
          send: _sendCode,
          enabled: configured,
          disabledHint: '请先返回登录页配置服务器地址',
        ),
        const SizedBox(height: 14),
        AuthField(
          controller: _pass,
          label: '新密码',
          hint: '至少 6 位',
          icon: 'key',
          obscure: true,
        ),
        const SizedBox(height: 14),
        AuthField(
          controller: _confirm,
          label: '确认新密码',
          hint: '再次输入新密码',
          icon: 'key',
          obscure: true,
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          AuthError(_error!),
        ],
        const SizedBox(height: 18),
        withDisabledHint(
          enabled: configured,
          hint: '请先返回登录页配置服务器地址',
          child: FilledButton(
            onPressed: (_busy || !configured) ? null : _reset,
            child: Text(_busy ? '重置中…' : '重置密码'),
          ),
        ),
      ],
    );
  }
}
