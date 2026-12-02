import 'dart:developer' as dev;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/sf_icon.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _code = TextEditingController();
  final _base = TextEditingController();
  String? _captchaSvg;
  String? _captchaId;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _base.text = context.read<AppState>().baseUrl;
  }

  Future<void> _login() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      await state.saveSettings(baseUrl: _base.text);
      final guard = await state.api.loginGuard(
        _email.text.trim(),
        _pass.text,
        captchaId: _captchaId ?? '',
        captchaCode: _code.text.trim(),
      );
      dev.log('login guard: ${guard.toString()}');
      if (guard['ok'] != true) {
        final needCaptcha = guard['captchaRequired'] == true;
        if (needCaptcha) {
          await _refreshCaptcha();
        }
        throw Exception(guard['error']?.toString() ?? '登录失败');
      }
      final ticket = guard['loginToken']?.toString() ?? '';
      final ok = await state.api.completeLogin(
        email: _email.text.trim(),
        password: _pass.text,
        ticket: ticket,
      );
      dev.log('completeLogin ok=$ok cookies=${state.api.cookies}');
      if (!ok) throw Exception('会话建立失败');
      state.markLoggedIn();
      await state.persistSession();
      await state.refreshAll();
      if (!mounted) return;
      context.go('/home');
    } catch (e) {
      setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshCaptcha() async {
    final cap = await context.read<AppState>().api.captcha();
    if (!mounted) return;
    setState(() {
      _captchaSvg = cap['svg'];
      _captchaId = cap['id'];
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: '登录',
      subtitle: '登录以管理你的文件',
      children: [
        TextField(
          controller: _base,
          decoration: const InputDecoration(
            labelText: '服务地址',
            hintText: 'https://your-app.example.com/',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: '邮箱',
            hintText: 'name@example.com',
          ),
        ),
        if (_captchaSvg != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: SvgPicture.string(_captchaSvg!, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _refreshCaptcha,
                icon: const SfIcon('refresh'),
                tooltip: '换一张',
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _code,
            decoration: const InputDecoration(hintText: '请输入图中字符'),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _pass,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: '密码',
            hintText: '请输入密码',
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _login,
          child: Text(_busy ? '登录中…' : '登录'),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: () => context.push('/register'),
              child: const Text('注册账号'),
            ),
            Text('·', style: Theme.of(context).textTheme.bodySmall),
            TextButton(
              onPressed: () => context.push('/forgot'),
              child: const Text('忘记密码？'),
            ),
          ],
        ),
      ],
    );
  }
}
