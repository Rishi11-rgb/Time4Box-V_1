import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'signuppage.dart';
import 'boxownerhomepage.dart';
import 'homepage.dart';

class MyLogin extends StatefulWidget {
  const MyLogin({super.key});

  @override
  State<MyLogin> createState() => _MyLoginState();
}

class _MyLoginState extends State<MyLogin> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String _selectedRole = 'User';
  bool _obscureText = true;
  bool _isLoading = false;

  void _handleRadioValueChange(String? value) {
    setState(() => _selectedRole = value!);
  }

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      // Sign in
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      String uid = userCredential.user!.uid;
      bool exists = false;

      if (_selectedRole == 'User') {
        exists = (await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get())
            .exists;
      } else {
        exists = (await FirebaseFirestore.instance
            .collection('boxowner')
            .doc(uid)
            .get())
            .exists;
      }

      if (!exists) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "No ${_selectedRole.toLowerCase()} account found with these credentials."),
          backgroundColor: Colors.red,
        ));
        await FirebaseAuth.instance.signOut();
        return;
      }

      if (_selectedRole == 'User') {
        Navigator.pushReplacement(
            context, MaterialPageRoute(builder: (_) => const homepage()));
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  boxownerhomepage(email: emailController.text.trim())),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No user found with this email.';
          break;
        case 'wrong-password':
          message = 'Incorrect password.';
          break;
        case 'invalid-email':
          message = 'Invalid email address.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;
        default:
          message = e.message ?? 'Login failed. Please try again.';
      }
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('An unexpected error occurred')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        height: size.height,
        width: size.width,
        color: const Color.fromRGBO(255, 250, 220, 1), // same as signup bg
        child: Stack(
          children: [
            // Top header image
            Image.asset(
              "assert/img/Group7.png",
              width: size.width,
              height: 215,

            ),

            // Main green rounded container
            Positioned(
              top: 170,
              child: Container(
                width: size.width,
                height: size.height - 100,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                decoration: const BoxDecoration(
                  color: Color.fromRGBO(114, 204, 80, 1),
                  borderRadius: BorderRadius.all(Radius.circular(50)),
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(
                      bottom:
                      MediaQuery.of(context).viewInsets.bottom + 150),
                  child: Form(
                    key: _formKey,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Sign In Now",
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Where Friends Become Rivals!",
                            style: TextStyle(
                                fontSize: 16, color: Colors.black87),
                          ),
                          const SizedBox(height: 24),

                          // Role selection
                          Row(
                            children: [
                              Radio<String>(
                                value: 'User',
                                groupValue: _selectedRole,
                                onChanged: _handleRadioValueChange,
                                activeColor: Colors.white,
                              ),
                              const Text('User',
                                  style: TextStyle(color: Colors.black)),
                              const SizedBox(width: 10),
                              Radio<String>(
                                value: 'Box Owner',
                                groupValue: _selectedRole,
                                onChanged: _handleRadioValueChange,
                                activeColor: Colors.white,
                              ),
                              const Text('Box Owner',
                                  style: TextStyle(color: Colors.black)),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Email field
                          TextFormField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              if (value == null || value.isEmpty)
                                return 'Enter email';
                              if (!RegExp(r'\S+@\S+\.\S+')
                                  .hasMatch(value)) {
                                return 'Invalid email';
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText: "Enter email",
                              prefixIcon: const Icon(Icons.email),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 16),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Password field
                          TextFormField(
                            controller: passwordController,
                            obscureText: _obscureText,
                            validator: (value) {
                              if (value == null || value.isEmpty)
                                return 'Enter password';
                              if (value.length < 6)
                                return 'Minimum 6 characters';
                              return null;
                            },
                            decoration: InputDecoration(
                              hintText: "Password",
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(_obscureText
                                    ? Icons.visibility_off
                                    : Icons.visibility),
                                onPressed: () => setState(() =>
                                _obscureText = !_obscureText),
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 16),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Link to signup
                          Row(
                            children: [
                              const Text("Not a Member yet?",
                                  style: TextStyle(color: Colors.black)),
                              TextButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const mysignup()),
                                  );
                                },
                                child: const Text(
                                  "Sign up",
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black),
                                ),
                              ),
                            ],
                          ),

                          // Sign in button
                          Center(
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : login,
                              icon: _isLoading
                                  ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor:
                                  AlwaysStoppedAnimation<Color>(
                                      Colors.black),
                                ),
                              )
                                  : const Icon(Icons.login),
                              label: Text(
                                  _isLoading ? "Signing in..." : "Sign in"),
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
                        ]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
