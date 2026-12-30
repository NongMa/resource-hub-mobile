import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/glass.dart';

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
    if (!context.read<AppState>().serverConfigured) return '请先返回登录页配置服务器地址';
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
    if (!context.read<AppState>().serverConfigured) return;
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
    final configured = context.watch<AppState>().serverConfigured;
    return AuthScaffold(
      title: '注册账号',
      subtitle: '使用授权码和邮箱验证码创建账号',
      footer: Center(
        child: AuthFooterLink(
          label: '已有账号？去登录',
          onTap: () => context.go('/login'),
        ),
      ),
      children: [
        AuthField(
          controller: _invite,
          label: '授权码',
          hint: '请输入授权码',
          icon: 'key',
        ),
        const SizedBox(height: 14),
        AuthField(
          controller: _name,
          label: '昵称（可选）',
          hint: '你的显示名称',
          icon: 'person',
        ),
        const SizedBox(height: 14),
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
          label: '密码',
          hint: '至少 6 位',
          icon: 'key',
          obscure: true,
        ),
        const SizedBox(height: 14),
        AuthField(
          controller: _confirm,
          label: '确认密码',
          hint: '再次输入密码',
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
          child: PrimaryButton(
            _busy ? '注册中…' : '注册',
            onPressed: (_busy || !configured) ? null : _register,
          ),
        ),
      ],
    );
  }
}
