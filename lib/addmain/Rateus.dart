import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'homepage.dart';


class feedbackk extends StatefulWidget {
  const feedbackk({super.key});

  @override
  State<feedbackk> createState() => _feedbackkState();
}

class _feedbackkState extends State<feedbackk> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController feedbackController = TextEditingController();

  double _rating = 0.0;
  String? userName;
  String? userEmail;
  bool isLoading = true;
  bool hasAlreadyRated = false;
  Map<String, dynamic>? existingRating;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Check if user has already rated
  Future<void> _checkExistingRating() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final ratingQuery = await FirebaseFirestore.instance
          .collection('reviews')
          .where('userId', isEqualTo: user.uid)
          .limit(1)
          .get();

      if (ratingQuery.docs.isNotEmpty) {
        setState(() {
          hasAlreadyRated = true;
          existingRating = ratingQuery.docs.first.data();
        });
        print('⚠️ User has already rated: ${existingRating!['rating']} stars');
      } else {
        setState(() {
          hasAlreadyRated = false;
        });
        print('✅ User has not rated yet');
      }
    } catch (e) {
      print('❌ Error checking existing rating: $e');
    }
  }

  Future<void> _loadUserData() async {
    try {
      print('🔄 Loading user data from login...');
      final user = FirebaseAuth.instance.currentUser;
      
      if (user != null) {
        print('👤 User logged in: ${user.uid}');
        print('📧 Auth email: ${user.email}');
        print('👤 Auth display name: ${user.displayName}');
        
        // Get user data from Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        
        if (userDoc.exists) {
          print('📄 Found user data in Firestore');
          print('📄 Firestore name: ${userDoc['name']}');
          print('📄 Firestore email: ${userDoc['email']}');
          
          setState(() {
            userName = userDoc['name'] ?? user.displayName ?? 'Unknown User';
            userEmail = userDoc['email'] ?? user.email ?? 'No Email';
          });
          
          print('✅ Set user name: $userName');
          print('✅ Set user email: $userEmail');
        } else {
          print('⚠️ No Firestore data, using Auth data');
          // Fallback to Firebase Auth data
          setState(() {
            userName = user.displayName ?? 'Unknown User';
            userEmail = user.email ?? 'No Email';
          });
          
          print('✅ Set user name: $userName');
          print('✅ Set user email: $userEmail');
        }
        
        // Check if user has already rated
        await _checkExistingRating();
      } else {
        print('❌ No user logged in');
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate() && _rating > 0) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please login to submit feedback'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }

        // Check if user has already rated
        if (hasAlreadyRated) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You have already submitted a rating. Only one rating per user is allowed.'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 4),
            ),
          );
          return;
        }

        // Save review to Firestore
        print('📝 Saving review to Firebase...');
        print('👤 User: ${userName ?? 'Unknown User'}');
        print('📧 Email: ${userEmail ?? 'No Email'}');
        print('⭐ Rating: $_rating');
        print('💬 Feedback: ${feedbackController.text.trim()}');
        
        final docRef = await FirebaseFirestore.instance.collection('reviews').add({
          'userId': user.uid,
          'userName': userName ?? 'Unknown User',
          'userEmail': userEmail ?? 'No Email',
          'rating': _rating,
          'feedback': feedbackController.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        
        print('✅ Review saved successfully with ID: ${docRef.id}');

        // Update local state to prevent multiple submissions
        setState(() {
          hasAlreadyRated = true;
          existingRating = {
            'rating': _rating,
            'feedback': feedbackController.text.trim(),
            'createdAt': DateTime.now(),
          };
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '✅ Review saved successfully!',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'User: ${userName ?? 'Unknown User'}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                Text(
                  'Rating: $_rating stars',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ],
            ),
            backgroundColor: const Color.fromRGBO(114, 204, 80, 1),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Close',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );

        // Clear fields
        feedbackController.clear();
        setState(() {
          _rating = 0.0;
        });
        
        // Navigate to home page after successful submission
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const homepage()),
          (Route<dynamic> route) => false,
        );
      } catch (e) {
        print('Error submitting feedback: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting feedback: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } else if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a rating'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromRGBO(114, 204, 80, 1),
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text("Rate Us",style: TextStyle(fontWeight: FontWeight.bold),),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(

              height: size.height,
              width: size.width,
              decoration: const BoxDecoration(
                color: Color.fromRGBO(114, 204, 80, 1),
              ),
              // padding: const EdgeInsets.only(top: 70),
              child: Container(
                height: size.height,
                width: size.width,

                decoration: const BoxDecoration(
                  color: Color.fromRGBO(255, 250, 220, 1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(25),
                    topRight: Radius.circular(25),
                  ),
                ),
                child: Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 30),
                        const Text(
                          "Your Feedback Makes Us Smile!",
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 30),

                        // User Info Display
                        if (isLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (hasAlreadyRated && existingRating != null)
                          // Show existing rating
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.star, color: Colors.blue),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Your Previous Rating',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.person, color: Colors.blue),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Name: $userName',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rate, color: Colors.amber),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Rating: ${existingRating!['rating']} stars',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.feedback, color: Colors.blue),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Feedback: ${existingRating!['feedback']}',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.orange.shade200),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.info_outline, color: Colors.orange, size: 16),
                                      SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'You have already submitted a rating. Only one rating per user is allowed.',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.orange,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (userName != null && userEmail != null)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle, color: Colors.green),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Your Login Info (Auto-filled)',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.person, color: Colors.green),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Name: $userName',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.email, color: Colors.green),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Email: $userEmail',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.warning, color: Colors.orange),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Please login to submit feedback',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 20),

                        // Show form only if user hasn't rated yet
                        if (!hasAlreadyRated) ...[
                          // Feedback Field
                          TextFormField(
                            controller: feedbackController,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              labelText: 'Your Feedback',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) => value!.isEmpty
                                ? 'Please enter your feedback'
                                : null,
                          ),
                          const SizedBox(height: 20),

                          // Rating Bar
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: const Text(
                                  '5 stars make our day!',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Center(
                                child: RatingBar.builder(
                                  initialRating: _rating,
                                  minRating: 1,
                                  direction: Axis.horizontal,
                                  allowHalfRating: true,
                                  itemCount: 5,
                                  itemSize: 36,
                                  unratedColor: Colors.grey.shade300,
                                  itemPadding:
                                  const EdgeInsets.symmetric(horizontal: 4.0),
                                  itemBuilder: (context, _) => const Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                  ),
                                  onRatingUpdate: (rating) {
                                    setState(() {
                                      _rating = rating;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 30),

                          // Submit Button
                          ElevatedButton(
                            onPressed: _submitForm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                              const Color.fromRGBO(114, 204, 80, 1),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 40, vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text(
                              'Submit',
                              style: TextStyle(color: Colors.white, fontSize: 16),
                            ),
                          ),
                        ] else ...[
                          // Show thank you message for users who have already rated
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                  size: 48,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Thank You for Your Feedback!',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'We appreciate your rating and feedback. It helps us improve our services.',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 30),
                      ],
                    ),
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