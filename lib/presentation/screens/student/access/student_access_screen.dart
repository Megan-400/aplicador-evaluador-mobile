import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../state/enrollment/student_enrollment_controller.dart';
import '../../../state/student_dashboard_controller.dart';
import '../enrollment/student_enrollment_screen.dart';
import 'qr/student_group_qr_scanner_screen.dart';
import 'student_access_code.dart';

/// Pantalla de identificación del alumno.
/// A partir del contrato web, el acceso se simplifica a un solo paso:
/// - Ingreso con PIN personal (acceso a todos los grupos y resultados).
/// - Creación de perfil si es la primera vez (folio + nombre → PIN).
class StudentAccessScreen extends StatefulWidget {
  const StudentAccessScreen({
    required this.controller,
    required this.enrollmentController,
    super.key,
  });

  final StudentDashboardController controller;
  final StudentEnrollmentController enrollmentController;

  @override
  State<StudentAccessScreen> createState() => _StudentAccessScreenState();
}

class _StudentAccessScreenState extends State<StudentAccessScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _accessCodeController = TextEditingController();

  bool _isAccessCodeValid = false;
  bool _obscureAccessCode = true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChange);
    _accessCodeController.dispose();
    super.dispose();
  }

  void _handleControllerChange() {
    if (mounted) setState(() {});
  }

  void _normalizeAccessCode(String value) {
    final normalized = StudentAccessCode.normalize(value);

    if (normalized != value) {
      _accessCodeController.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }

    final isValid = StudentAccessCode.validateAccessCode(normalized) == null;

    if (_isAccessCodeValid != isValid) {
      setState(() => _isAccessCodeValid = isValid);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final formIsValid = _formKey.currentState?.validate() ?? false;

    if (widget.controller.isLoading || !_isAccessCodeValid || !formIsValid) {
      return;
    }

    final success = await widget.controller.signIn(
      accessCode: StudentAccessCode.normalize(_accessCodeController.text),
    );

    _accessCodeController.clear();

    if (mounted) {
      setState(() => _isAccessCodeValid = false);
    }

    // Si el login falla, el error aparece en la UI vía
    // controller.errorMessage. Si tiene éxito, el AnimatedBuilder
    // del main reemplaza esta pantalla por el shell.
    if (!success) return;
  }

  Future<void> _startNewEnrollment() async {
    FocusScope.of(context).unfocus();

    final groupFolio = await showDialog<String>(
      context: context,
      builder: (_) => const _NewUserFolioDialog(),
    );

    if (!mounted || groupFolio == null || groupFolio.isEmpty) return;

    widget.enrollmentController.reset();

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (enrollmentContext) {
          return StudentEnrollmentScreen(
            groupFolio: groupFolio,
            controller: widget.enrollmentController,
            onContinue:
                ({
                  required String groupFolio,
                  required String accessCode,
                }) async {
                  // El alta nueva devuelve el PIN recién generado;
                  // ahora autenticamos con PIN-only.
                  final signedIn = await widget.controller.signIn(
                    accessCode: accessCode,
                  );

                  if (!signedIn || !enrollmentContext.mounted) return;

                  Navigator.of(enrollmentContext).pop();
                },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _AccessBackground()),
          SafeArea(
            child: Column(
              children: [
                const _AccessSiteHeader(),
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
                            const _AccessEyebrow(),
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
                                    child: _buildAccessForm(theme),
                                  ),
                                  const _AccessCardFooter(),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            const _AccessTagline(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const _AccessSiteFooter(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessForm(ThemeData theme) {
    final isLoading = widget.controller.isLoading;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _AccessBrandLogo(),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Bienvenido a BigBitByte',
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Un solo PIN para todos tus grupos y resultados.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            key: const Key('student-access-code-field'),
            controller: _accessCodeController,
            enabled: !isLoading,
            obscureText: _obscureAccessCode,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            maxLength: 6,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
            ],
            decoration: InputDecoration(
              labelText: 'PIN personal',
              hintText: 'Ejemplo: ABCD27',
              prefixIcon: const Icon(Icons.lock_outline),
              counterText: '',
              helperText: 'Escribe las cuatro letras y dos números de tu PIN.',
              suffixIcon: IconButton(
                onPressed: isLoading
                    ? null
                    : () {
                        setState(() {
                          _obscureAccessCode = !_obscureAccessCode;
                        });
                      },
                tooltip: _obscureAccessCode ? 'Mostrar PIN' : 'Ocultar PIN',
                icon: Icon(
                  _obscureAccessCode
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            validator: StudentAccessCode.validateAccessCode,
            onChanged: _normalizeAccessCode,
            onFieldSubmitted: (_) {
              if (_isAccessCodeValid && !isLoading) _submit();
            },
          ),
          if (widget.controller.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            _AccessErrorMessage(message: widget.controller.errorMessage!),
          ],
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            key: const Key('student-access-button'),
            onPressed: isLoading || !_isAccessCodeValid ? null : _submit,
            child: isLoading
                ? const SizedBox(
                    width: AppDimensions.iconMedium,
                    height: AppDimensions.iconMedium,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Entrar a mis grupos'),
                      SizedBox(width: AppSpacing.xs),
                      Icon(Icons.arrow_forward),
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Tu PIN es personal y no se almacena en el dispositivo.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          const _AccessSeparator(label: '¿Primera vez?'),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('student-access-new-user-button'),
            onPressed: isLoading ? null : _startNewEnrollment,
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('Crear mi perfil'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Si es tu primera vez, crearás tu perfil con el folio del '
            'grupo y recibirás tu PIN personal.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _NewUserFolioDialog extends StatefulWidget {
  const _NewUserFolioDialog();

  @override
  State<_NewUserFolioDialog> createState() => _NewUserFolioDialogState();
}

class _NewUserFolioDialogState extends State<_NewUserFolioDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _folioController = TextEditingController();

  bool _isFolioValid = false;

  @override
  void dispose() {
    _folioController.dispose();
    super.dispose();
  }

  void _normalizeFolio(String value) {
    final normalized = StudentAccessCode.normalize(value);

    if (normalized != value) {
      _folioController.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }

    final isValid = StudentAccessCode.validateFolio(normalized) == null;

    if (_isFolioValid != isValid) {
      setState(() => _isFolioValid = isValid);
    }
  }

  Future<void> _openQrScanner() async {
    final scannedFolio = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => const StudentGroupQrScannerScreen(),
      ),
    );

    if (!mounted || scannedFolio == null || scannedFolio.isEmpty) return;

    _folioController.value = TextEditingValue(
      text: scannedFolio,
      selection: TextSelection.collapsed(offset: scannedFolio.length),
    );

    final validationError = StudentAccessCode.validateFolio(scannedFolio);

    setState(() {
      _isFolioValid = validationError == null;
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_isFolioValid) return;

    Navigator.of(context)
        .pop(StudentAccessCode.normalize(_folioController.text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Folio del grupo'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Tu docente te compartirá el folio o el código QR del '
              'grupo al que te quieres unir.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('new-user-folio-field'),
              controller: _folioController,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              maxLength: 20,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Folio',
                hintText: 'Ejemplo: BBB2026',
                prefixIcon: Icon(Icons.tag),
                counterText: '',
              ),
              validator: StudentAccessCode.validateFolio,
              onChanged: _normalizeFolio,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('new-user-qr-button'),
              onPressed: _openQrScanner,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Escanear QR'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          key: const Key('new-user-continue-button'),
          onPressed: _isFolioValid ? _submit : null,
          child: const Text('Continuar'),
        ),
      ],
    );
  }
}

class _AccessBackground extends StatelessWidget {
  const _AccessBackground();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.48, 1],
          colors: [
            isDark ? const Color(0xFF0C1523) : colors.primaryContainer,
            theme.scaffoldBackgroundColor,
            isDark ? const Color(0xFF101C2C) : colors.surface,
          ],
        ),
      ),
    );
  }
}

class _AccessSiteHeader extends StatelessWidget {
  const _AccessSiteHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.mobileHorizontal,
        vertical: AppSpacing.md,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showPortalLabel = constraints.maxWidth >= 340;

          return Row(
            children: [
              SizedBox(
                width: AppDimensions.minimumTouchTarget,
                height: AppDimensions.minimumTouchTarget,
                child: Image.asset(
                  'assets/images/branding/logo.png',
                  fit: BoxFit.contain,
                  semanticLabel: 'Logotipo de BigBitByte',
                  errorBuilder: (context, error, stackTrace) {
                    return Icon(
                      Icons.school_outlined,
                      color: colors.primary,
                      size: AppDimensions.iconLarge,
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'BigBit'),
                      TextSpan(
                        text: 'Byte.',
                        style: TextStyle(color: colors.primary),
                      ),
                    ],
                  ),
                  style: theme.textTheme.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showPortalLabel) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadii.circular),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.circle, size: 8, color: colors.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Portal del estudiante',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AccessEyebrow extends StatelessWidget {
  const _AccessEyebrow();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: 24, height: 2, color: colors.primary),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            'TU SIGUIENTE GRAN IDEA EMPIEZA AQUÍ',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.primary,
              letterSpacing: 1,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _AccessBrandLogo extends StatelessWidget {
  const _AccessBrandLogo();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Container(
        width: AppDimensions.accessLogoSize,
        height: AppDimensions.accessLogoSize,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(AppRadii.dialog),
          border: Border.all(color: colors.primary.withValues(alpha: 0.20)),
        ),
        child: Image.asset(
          'assets/images/branding/logo.png',
          fit: BoxFit.contain,
          semanticLabel: 'Logotipo de BigBitByte',
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.school_outlined,
              color: colors.primary,
              size: AppDimensions.iconLarge,
            );
          },
        ),
      ),
    );
  }
}

class _AccessSeparator extends StatelessWidget {
  const _AccessSeparator({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(child: Divider(color: colors.outlineVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        Expanded(child: Divider(color: colors.outlineVariant)),
      ],
    );
  }
}

class _AccessCardFooter extends StatelessWidget {
  const _AccessCardFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Text(
        '◇  Un espacio seguro para aprender y crear.',
        style: Theme.of(context).textTheme.bodySmall,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _AccessTagline extends StatelessWidget {
  const _AccessTagline();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(text: 'Pequeños pasos. '),
          TextSpan(
            text: 'Grandes posibilidades.',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
      style: Theme.of(context).textTheme.bodyMedium,
      textAlign: TextAlign.center,
    );
  }
}

class _AccessSiteFooter extends StatelessWidget {
  const _AccessSiteFooter();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Text(
        '© 2026 BigBitByte · Aprender. Crear. Crecer.',
        style: Theme.of(context).textTheme.bodySmall,
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _AccessErrorMessage extends StatelessWidget {
  const _AccessErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: colors.error.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: colors.error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
