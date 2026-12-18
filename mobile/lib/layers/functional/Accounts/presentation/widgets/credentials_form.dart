import 'package:flutter/material.dart';
import 'package:kairos/layers/technical/Widgets/status_banners.dart';

class CredentialsForm extends StatefulWidget {
  const CredentialsForm({
    super.key,
    required this.submitLabel,
    required this.onSubmit,
    required this.isSubmitting,
    this.isEnabled = true,
    this.errorMessage,
  });

  final String submitLabel;
  final void Function(String email, String password) onSubmit;
  final bool isSubmitting;
  final bool isEnabled;
  final String? errorMessage;

  @override
  State<CredentialsForm> createState() => _CredentialsFormState();
}

class _CredentialsFormState extends State<CredentialsForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      widget.onSubmit(_emailController.text, _passwordController.text);
    }
  }

  String? _requireText(String? typedText) => (typedText ?? '').isEmpty ? 'Champ requis' : null;

  @override
  Widget build(BuildContext context) => Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: _requireText,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Mot de passe'),
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                validator: _requireText,
              ),
              if (widget.errorMessage != null) ...[const SizedBox(height: 16), StatusBanner.error(widget.errorMessage!)],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: widget.isEnabled ? _submit : null,
                child: widget.isSubmitting
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(widget.submitLabel),
              ),
            ],
          ),
        ),
      );
}
