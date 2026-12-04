import 'dart:developer' as dev;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/auth_scaffold.dart';
import '../../widgets/glass.dart';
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
    if (!context.read<AppState>().serverConfigured) return;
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

  /// Server address is a one-time setup value, so it lives in a quiet footer
  /// link instead of competing with the daily email/password fields.
  Future<void> _editServer() async {
    final state = context.read<AppState>();
    final url = await showGlassSheet<String>(
      context,
      child: _ServerSheet(initial: _base.text),
    );
    if (url == null || !mounted) return;
    _base.text = url;
    await state.saveSettings(baseUrl: url);
    if (mounted) toast(context, url.isEmpty ? '服务器地址已清空' : '服务器地址已更新');
  }

  static String _hostLabel(String url) {
    var s = url.trim();
    for (final p in ['https://', 'http://']) {
      if (s.startsWith(p)) {
        s = s.substring(p.length);
        break;
      }
    }
    if (s.endsWith('/')) s = s.substring(0, s.length - 1);
    return s.length > 26 ? '${s.substring(0, 24)}…' : s;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final configured = state.serverConfigured;
    final t = GlassTokens.of(context);
    return AuthScaffold(
      title: '登录',
      subtitle: '登录以管理你的文件',
      footer: Column(
        children: [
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
          const SizedBox(height: 2),
          InkWell(
            onTap: _editServer,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SfIcon('gear', size: 13, color: configured ? t.dim : t.accentText),
                  const SizedBox(width: 6),
                  Text(
                    configured ? '服务器设置 · ${_hostLabel(state.baseUrl)}' : '未配置服务器，点此设置',
                    style: TextStyle(fontSize: 12, color: configured ? t.dim : t.accentText),
                  ),
                ],
              ),
            ),
          ),
        ],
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
        AuthField(
          controller: _pass,
          label: '密码',
          hint: '请输入密码',
          icon: 'key',
          obscure: true,
        ),
        if (_captchaSvg != null) ...[
          const SizedBox(height: 14),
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
          const SizedBox(height: 10),
          AuthField(
            controller: _code,
            label: '验证码',
            hint: '请输入图中字符',
            icon: 'check',
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          AuthError(_error!),
        ],
        const SizedBox(height: 18),
        withDisabledHint(
          enabled: configured,
          hint: '请先在下方“服务器设置”里配置服务器地址',
          child: FilledButton(
            onPressed: (_busy || !configured) ? null : _login,
            child: Text(_busy ? '登录中…' : '登录'),
          ),
        ),
      ],
    );
  }
}

/// Server-address sheet. Owns its controller so it is disposed only after the
/// sheet route is fully gone (disposing it alongside a still-mounted TextField
/// trips the ChangeNotifier `_dependents.isEmpty` assertion).
class _ServerSheet extends StatefulWidget {
  final String initial;
  const _ServerSheet({required this.initial});

  @override
  State<_ServerSheet> createState() => _ServerSheetState();
}

class _ServerSheetState extends State<_ServerSheet> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    // Empty is allowed — saving it clears the address back to "unconfigured",
    // which disables the request buttons and shows the setup hint.
    Navigator.of(context, rootNavigator: true).pop(_ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('服务器设置', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('填写你自建部署的地址，保存后重新登录', style: TextStyle(fontSize: 13, color: t.muted)),
        const SizedBox(height: 14),
        AuthField(
          controller: _ctrl,
          label: '服务地址',
          hint: 'https://your-app.example.com/',
          icon: 'link',
          keyboardType: TextInputType.url,
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _save, child: const Text('保存')),
      ],
    );
  }
}
