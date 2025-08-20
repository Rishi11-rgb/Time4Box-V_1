import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'loginpage.dart';
import 'homepage.dart';
// import 'boxownerhomepage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:async';

class mysignup extends StatefulWidget {
  const mysignup({super.key});
  @override
  State<mysignup> createState() => _mysignupState();
}
class _mysignupState extends State<mysignup> {
  final _formKey = GlobalKey<FormState>();
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();
  TextEditingController name = TextEditingController();
  bool _obscureText = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  TextEditingController confirmPassword = TextEditingController();

  void _safeShowSnack(String message, {Color? backgroundColor}) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(content: Text(message), backgroundColor: backgroundColor),
        );
      });
      return;
    }
    debugPrint('[Snackbar suppressed] $message');
  }

  Future<bool> registerNow() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      setState(() {
        _isLoading = true;
      });
      try {
        debugPrint('[Signup] Starting createUserWithEmailAndPassword');
        final userCredential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text.trim(),
        ).timeout(const Duration(seconds: 25));

        final String uid = userCredential.user!.uid;

        debugPrint('[Signup] Auth created. UID: ' + uid);

        // Update display name (non-blocking)
        try {
          await userCredential.user!.updateDisplayName(name.text.trim());
        } catch (_) {}

        final String role = 'User';
        final Map<String, dynamic> userData = {
          'uid': uid,
          'name': name.text.trim(),
          'email': email.text.trim(),
          'role': role,
          'createdAt': FieldValue.serverTimestamp(),
        };

        // Always create a document in `users` collection
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .set(userData)
            .timeout(const Duration(seconds: 20));

        _safeShowSnack('Registration Successful!');
        return true;
      } on TimeoutException catch (_) {
        debugPrint('[Signup] Operation timed out');
        _safeShowSnack('Network is slow. Please try again.');
        return false;
      } on FirebaseAuthException catch (e) {
        String message;
        if (e.code == 'email-already-in-use') {
          message = 'User already exists! Redirecting to login page...';
          _safeShowSnack(message, backgroundColor: Colors.orange);
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const MyLogin()),
            );
          }
          return false;
        } else if (e.code == 'weak-password') {
          message = 'Password is too weak.';
        } else if (e.code == 'invalid-email') {
          message = 'Invalid email address.';
        } else {
          message = e.message ?? 'Something went wrong';
        }
        _safeShowSnack(message);
        return false;
      } on FirebaseException catch (e) {
        // Catches Firestore permission/network errors, etc.
        debugPrint('Firestore error during signup: ${e.code} - ${e.message}');
        _safeShowSnack(e.message ?? 'Database error');
        return false;
      } catch (e) {
        debugPrint('Unexpected error during signup: $e');
        _safeShowSnack('Unexpected error occurred');
        return false;
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
          height: size.height,
          width: size.width,
          decoration: const BoxDecoration(
            color: Color.fromRGBO(255, 250, 220, 1),
          ),
          child: Stack(
            children: [
              Image.asset(
                "assert/img/Group7.png",
                width: size.width,
                height: 215,

              ),
              Positioned(
                top: 170,
                child: Container(
                  width: size.width,
                  height: size.height - 160,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                  decoration: const BoxDecoration(
                    color: Color.fromRGBO(114, 204, 80, 1),
                    borderRadius: BorderRadius.all(Radius.circular(50)),
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.of(context).viewInsets.bottom + 150,
                    ),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Sign Up Now",
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Where Friends Become Rivals !",
                            style: TextStyle(fontSize: 16, color: Colors.black87),
                          ),
                          const SizedBox(height: 24),

                          // Removed role selection; default role is User

                          TextFormField(
                            controller: name,
                            decoration: InputDecoration(
                              hintText: "Enter name",
                              prefixIcon: const Icon(Icons.person),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Enter name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Email
                          TextFormField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              hintText: "Enter email",
                              prefixIcon: const Icon(Icons.email),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Enter email';
                              }
                              if (!RegExp(r'\S+@\S+\.\S+').hasMatch(value)) {
                                return 'Invalid email';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          TextFormField(
                            controller: password,
                            obscureText: _obscureText,
                            decoration: InputDecoration(
                              hintText: "Password",
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                    _obscureText ? Icons.visibility_off : Icons.visibility
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureText = !_obscureText;
                                  });
                                },
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Enter password';
                              }
                              String pattern = r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[\W_]).{6,}$';
                              RegExp regExp = RegExp(pattern);

                              if (!regExp.hasMatch(value)) {
                                return 'Password must have:\n• 1 uppercase letter\n• 1 lowercase letter\n• 1 number\n• 1 special character';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Confirm Password
                          TextFormField(
                            controller: confirmPassword,
                            obscureText: _obscureConfirm,
                            decoration: InputDecoration(
                              hintText: "Confirm Password",
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureConfirm = !_obscureConfirm;
                                  });
                                },
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Confirm your password';
                              }
                              if (value != password.text) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),

                          // Already have account
                          Row(
                            children: [
                              const Text(
                                "Already have an account?",
                                style: TextStyle(color: Colors.black),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(builder: (_) => const MyLogin()),
                                  );
                                },
                                child: const Text(
                                  "Sign in",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          Center(
                            child: ElevatedButton.icon(
                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                      bool registered = await registerNow();
                                      if (registered && mounted) {
                                        Navigator.pushAndRemoveUntil(
                                          context,
                                          MaterialPageRoute(builder: (_) => const homepage()),
                                          (route) => false,
                                        );
                                      }
                                    },
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                                      ),
                                    )
                                  : const Icon(Icons.person_add),
                              label: Text(_isLoading ? "Creating..." : "Sign up"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 32, vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            ],
          ),
        ),
      );
  }
}