import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../widgets/auth_scaffold.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _invite = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<String?> _sendCode() async {
    if (_email.text.trim().isEmpty) return '请输入邮箱';
    try {
      final r = await context.read<AppState>().api
          .sendEmailCode(_email.text.trim(), 'register');
      if (r['ok'] != true) return r['error']?.toString() ?? '发送失败';
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> _register() async {
    if (_invite.text.trim().isEmpty ||
        _email.text.trim().isEmpty ||
        _code.text.trim().isEmpty) {
      setState(() => _error = '请填写授权码、邮箱和验证码');
      return;
    }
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
    final state = context.read<AppState>();
    try {
      final r = await state.api.register(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _pass.text,
        inviteCode: _invite.text.trim(),
        emailCode: _code.text.trim(),
      );
      final ticket = r['loginToken']?.toString();
      if (ticket != null && ticket.isNotEmpty) {
        final ok = await state.api.completeLogin(
          email: _email.text.trim(),
          password: _pass.text,
          ticket: ticket,
        );
        if (!ok) throw Exception('自动登录失败，请返回登录');
        state.markLoggedIn();
        await state.persistSession();
        await state.refreshAll();
        if (!mounted) return;
        context.go('/home');
      } else {
        setState(() =>
            _error = r['message']?.toString() ?? '账号已创建，请前往登录');
      }
    } catch (e) {
      setState(() =>
          _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: '注册账号',
      subtitle: '使用授权码和邮箱验证码创建账号',
      children: [
        TextField(
          controller: _invite,
          decoration: const InputDecoration(labelText: '授权码'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          decoration: const InputDecoration(
            labelText: '昵称（可选）',
            hintText: '你的显示名称',
          ),
        ),
        const SizedBox(height: 12),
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
            labelText: '密码',
            hintText: '至少 6 位',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _confirm,
          obscureText: true,
          decoration: const InputDecoration(labelText: '确认密码'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _register,
          child: Text(_busy ? '注册中…' : '注册'),
        ),
      ],
    );
  }
}
