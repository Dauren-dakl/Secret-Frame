import '../../core/language.dart';
import 'package:flutter/material.dart';
import '../../core/env.dart';
import 'session.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen(this.s, {super.key});
  final Session s;
  @override
  State<LoginScreen> createState() => _Login();
}

class _Login extends State<LoginScreen> {
  final name = TextEditingController(),
      password = TextEditingController(),
      form = GlobalKey<FormState>();
  bool register = false;
  @override
  void dispose() {
    name.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Scaffold(
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Form(
                      key: form,
                      child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(24),
                          children: [
                            const LanguageMenu(),
                            Text('Secret Frame',
                                style: Theme.of(c).textTheme.headlineLarge),
                            Text(tr(
                                'Бір телефон. Екі кейіпкер. Кімнің карточкасы бөлек?')),
                            const SizedBox(height: 24),
                            if (!Env.fake) ...credentials(),
                            if (widget.s.error != null)
                              Text(widget.s.error ?? ''),
                            FilledButton(
                                onPressed: widget.s.busy
                                    ? null
                                    : () {
                                        if (Env.fake ||
                                            form.currentState?.validate() ==
                                                true)
                                          widget.s.enter(name.text,
                                              password.text, register);
                                      },
                                child: Text(Env.fake
                                    ? tr('Офлайн ойынды ашу')
                                    : register
                                        ? tr('Тіркелу')
                                        : tr('Кіру'))),
                            if (!Env.fake)
                              TextButton(
                                  onPressed: widget.s.busy
                                      ? null
                                      : () =>
                                          setState(() => register = !register),
                                  child: Text(register
                                      ? tr('Аккаунтым бар')
                                      : tr('Аккаунт ашу')))
                          ]))))));

  List<Widget> credentials() => [
        TextFormField(
            controller: name,
            maxLength: 50,
            decoration: InputDecoration(labelText: tr('Атың')),
            validator: (v) =>
                (v ?? '').trim().length < 2 ? tr('Кемінде екі таңба') : null),
        TextFormField(
            controller: password,
            obscureText: true,
            maxLength: 128,
            decoration: InputDecoration(labelText: tr('Құпиясөз')),
            validator: (v) =>
                (v ?? '').length < 8 ? tr('Кемінде 8 таңба') : null)
      ];
}
