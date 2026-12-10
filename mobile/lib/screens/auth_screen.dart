import 'package:flutter/material.dart';

import '../data/api_client.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.api,
    required this.onAuthenticated,
    super.key,
  });

  final ApiClient api;
  final Future<void> Function(bool newlyRegistered) onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _companyName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String _role = 'candidate';
  bool _registering = false;
  bool _recovering = false;
  bool _recovered = false;
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _companyName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_registering) {
        await widget.api.register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          role: _role,
          companyName: _companyName.text,
        );
      } else {
        await widget.api.login(_email.text, _password.text);
      }
      await widget.onAuthenticated(_registering);
    } on ApiException catch (error) {
      await widget.api.clearToken();
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      await widget.api.clearToken();
      if (mounted) {
        setState(() {
          _error = 'Não foi possível carregar sua conta. Tente novamente.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recover() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      await widget.api.post('/auth/recover', {'email': _email.text.trim(), 'newPassword': _password.text});
      if (mounted) setState(() => _recovered = true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'NÃ£o foi possÃ­vel redefinir a senha.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/jobkeep-logo.png',
                      width: 220,
                      height: 60,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 36),
                  Text(
                    _recovering ? 'Recuperar senha' : _registering ? 'Crie sua conta' : 'Bem-vindo de volta',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _recovering ? 'RedefiniÃ§Ã£o local da senha. Nenhum e-mail serÃ¡ enviado.' : _registering
                        ? 'Conecte seu próximo passo profissional.'
                        : 'Entre para continuar sua jornada profissional.',
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_recovered) ...[
                              const Text('SolicitaÃ§Ã£o processada. Se o e-mail estiver cadastrado, a nova senha foi aplicada. FaÃ§a login para continuar.'),
                              TextButton(onPressed: () => setState(() { _recovering = false; _recovered = false; }), child: const Text('Voltar ao login')),
                            ] else ...[
                            if (_registering && !_recovering) ...[
                              _textField(
                                controller: _name,
                                label: 'Nome',
                                icon: Icons.person_outline,
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                initialValue: _role,
                                decoration: const InputDecoration(
                                  labelText: 'Tipo de conta',
                                  prefixIcon: Icon(Icons.groups_outlined),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'candidate',
                                    child: Text('Candidato'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'company',
                                    child: Text('Empresa'),
                                  ),
                                ],
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => _role = value);
                                  }
                                },
                              ),
                              if (_role == 'company') ...[
                                const SizedBox(height: 14),
                                _textField(
                                  controller: _companyName,
                                  label: 'Nome da empresa',
                                  icon: Icons.apartment_outlined,
                                ),
                              ],
                              const SizedBox(height: 14),
                            ],
                            _textField(
                              controller: _email,
                              label: 'E-mail',
                              icon: Icons.alternate_email_rounded,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || !value.contains('@')) {
                                  return 'Informe um e-mail válido.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            if (!_recovering) _textField(
                              controller: _password,
                              label: 'Senha',
                              icon: Icons.lock_outline_rounded,
                              obscureText: !_showPassword,
                              suffix: IconButton(
                                tooltip: _showPassword
                                    ? 'Ocultar senha'
                                    : 'Mostrar senha',
                                onPressed: () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                                icon: Icon(
                                  _showPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                              validator: _recovering ? (value) => value == null || value.length < 6 ? 'A senha deve ter pelo menos 6 caracteres.' : null : (value) {
                                if (value == null || value.length < 6) {
                                  return 'A senha deve ter pelo menos 6 caracteres.';
                                }
                                return null;
                              },
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: Color(0xFFBE123C),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            FilledButton.icon(
                              onPressed: _busy ? null : _recovering ? _recover : _submit,
                              icon: _busy
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      _registering
                                          ? Icons.person_add_alt_1
                                          : Icons.login_rounded,
                                    ),
                              label: Text(
                                _busy
                                    ? 'Aguarde...'
                                    : _recovering ? 'Redefinir senha' : _registering
                                    ? 'Criar conta'
                                    : 'Entrar',
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (!_recovering) TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                      _registering = !_registering;
                                      _error = null;
                                    }),
                              child: Text(
                                _registering
                                    ? 'Já tem conta? Entrar'
                                    : 'Ainda não tem conta? Cadastre-se',
                              ),
                            ),
                            if (!_registering && !_recovering) TextButton(onPressed: _busy ? null : () => setState(() { _recovering = true; _error = null; }), child: const Text('Esqueceu sua senha?')),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Suas oportunidades e seus dados ficam sincronizados com o JobKeep.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator:
          validator ??
          (value) => value == null || value.trim().isEmpty
              ? 'Preencha este campo.'
              : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
      ),
    );
  }
}
