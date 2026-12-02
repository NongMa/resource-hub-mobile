import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../widgets/auth_scaffold.dart';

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
          FilledButton(
            onPressed: () => context.go('/login'),
            child: const Text('返回登录'),
          ),
        ],
      );
    }
    return AuthScaffold(
      title: '忘记密码',
      subtitle: '通过邮箱验证码设置新密码',
      children: [
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: '邮箱'),
        ),
        const SizedBox(height: 12),
        EmailCodeField(controller: _code, send: _sendCode),
        const SizedBox(height: 12),
        TextField(
          controller: _pass,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: '新密码',
            hintText: '至少 6 位',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _confirm,
          obscureText: true,
          decoration: const InputDecoration(labelText: '确认新密码'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _reset,
          child: Text(_busy ? '重置中…' : '重置密码'),
        ),
      ],
    );
  }
}
