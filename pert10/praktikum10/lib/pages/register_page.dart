import 'package:flutter/material.dart';

import '../services/auth_api.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _ulangiPassword = TextEditingController();

  final _authApi = AuthApi();

  bool _loading = false;
  bool _sembunyikanPassword = true;

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    _ulangiPassword.dispose();
    super.dispose();
  }

  // Latihan Mandiri 3 - Validasi password.
  String? _validasiPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }

    if (value.runes.length < 8) {
      return 'Password minimal 8 karakter';
    }

    if (value.runes.length > 72) {
      return 'Password maksimal 72 karakter';
    }

    if (!RegExp(r'[a-zA-Z]').hasMatch(value)) {
      return 'Password harus mengandung minimal satu huruf';
    }

    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password harus mengandung minimal satu angka';
    }

    return null;
  }

  Future<void> _daftar() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
    });

    try {
      await _authApi.daftar(
        _nama.text.trim(),
        _email.text.trim(),
        _password.text,
      );

      // Setelah registrasi berhasil, langsung login.
      await _authApi.masuk(
        _email.text.trim(),
        _password.text,
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 420,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Buat Akun',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium,
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 24),

                    TextFormField(
                      controller: _nama,
                      decoration: const InputDecoration(
                        labelText: 'Nama',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Nama wajib diisi';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _email,
                      keyboardType:
                          TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
                          return 'Email wajib diisi';
                        }

                        if (!value.contains('@')) {
                          return 'Email tidak valid';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _password,
                      obscureText: _sembunyikanPassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText:
                            'Minimal 8 karakter, huruf dan angka',
                        errorMaxLines: 2,
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _sembunyikanPassword =
                                  !_sembunyikanPassword;
                            });
                          },
                          icon: Icon(
                            _sembunyikanPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                        ),
                      ),
                      validator: _validasiPassword,
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _ulangiPassword,
                      obscureText: _sembunyikanPassword,
                      decoration: const InputDecoration(
                        labelText: 'Ulangi Password',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value != _password.text) {
                          return 'Password tidak sama';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 24),

                    FilledButton(
                      onPressed: _loading ? null : _daftar,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Daftar'),
                    ),

                    const SizedBox(height: 12),

                    TextButton(
                      onPressed: _loading
                          ? null
                          : () {
                              Navigator.pop(context);
                            },
                      child: const Text(
                        'Sudah punya akun? Masuk',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}