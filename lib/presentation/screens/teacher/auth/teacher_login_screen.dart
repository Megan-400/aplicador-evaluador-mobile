import 'package:flutter/material.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/entities/teacher/auth_session.dart';
import '../../../../domain/repositories/teacher/auth_repository.dart';
import '../../../widgets/shared/access_background.dart';
import '../../../widgets/shared/access_error_message.dart';
import '../../../widgets/shared/brand_logo.dart';
import '../../../widgets/shared/card_footer.dart';
import '../../../widgets/shared/eyebrow.dart';
import '../../../widgets/shared/site_header.dart';
import '../../../widgets/shared/tagline.dart';

/// Pantalla de inicio de sesión del docente.
class TeacherLoginScreen extends StatefulWidget {
  const TeacherLoginScreen({
    required this.authRepository,
    required this.onLoggedIn,
    super.key,
  });

  final AuthRepository authRepository;
  final ValueChanged<AuthSession> onLoggedIn;

  @override
  State<TeacherLoginScreen> createState() => _TeacherLoginScreenState();
}

class _TeacherLoginScreenState extends State<TeacherLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final session = await widget.authRepository.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;
      widget.onLoggedIn(session);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Ocurrió un error inesperado. Inténtalo nuevamente.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: AccessBackground()),
          SafeArea(
            child: Column(
              children: [
                const SiteHeader(roleLabel: 'Portal del docente'),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.mobileHorizontal,
                      vertical: AppSpacing.lg,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          children: [
                            const Eyebrow(),
                            const SizedBox(height: AppSpacing.md),
                            Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                children: [
                                  Container(height: 4, color: colors.primary),
                                  Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.lg,
                                    ),
                                    child: _buildForm(theme),
                                  ),
                                  const CardFooter(
                                    text:
                                        '◇  Un espacio seguro para enseñar '
                                        'y crear.',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            const Tagline(),
                          ],
                        ),
                      ),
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

  Widget _buildForm(ThemeData theme) {
    final isLoading = _isLoading;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BrandLogo(),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Bienvenido a BigBitByte',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Inicia sesión en tu espacio docente',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            key: const Key('teacher-email-field'),
            controller: _emailController,
            enabled: !isLoading,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Correo electrónico',
              hintText: 'nombre@ejemplo.com',
              prefixIcon: Icon(Icons.mail_outline),
            ),
            validator: (value) {
              final v = value?.trim() ?? '';
              if (v.isEmpty) return 'Escribe tu correo.';
              if (!v.contains('@') || !v.contains('.')) {
                return 'El correo no es válido.';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('teacher-password-field'),
            controller: _passwordController,
            enabled: !isLoading,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Contraseña',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: isLoading
                    ? null
                    : () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                tooltip: _obscurePassword
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Escribe tu contraseña.';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (!isLoading) _submit();
            },
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            AccessErrorMessage(message: _errorMessage!),
          ],
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            key: const Key('teacher-login-submit-button'),
            onPressed: isLoading ? null : _submit,
            child: isLoading
                ? const SizedBox(
                    width: AppDimensions.iconMedium,
                    height: AppDimensions.iconMedium,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Iniciar sesión'),
          ),
        ],
      ),
    );
  }
}
