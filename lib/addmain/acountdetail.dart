import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rishiproject/addmain/user_bottom_bar.dart';
import 'Rateus.dart';
import 'bookinghistory.dart';
import 'boxownrbooknow.dart';
import 'edit_box_page.dart';
import 'AboutUsPage.dart';
import 'loginpage.dart';
import 'owner_bookings_page.dart';
import 'offline_booking_page.dart';
import 'boxowner_bottom_bar.dart';
import 'boxownerhomepage.dart';
import 'homepage.dart';
import 'shimmer_utils.dart';

class accountdetail extends StatelessWidget {
  const accountdetail({super.key});

  Future<bool> isBoxOwner(String uid) async {
    try {
      DocumentSnapshot doc =
          await FirebaseFirestore.instance.collection('boxowner').doc(uid).get();
      return doc.exists;
    } catch (e) {
      print('Error in isBoxOwner: ' + e.toString());
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    Size size = MediaQuery.of(context).size;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("No user logged in")),
      );
    }

    return FutureBuilder<bool>(
      future: isBoxOwner(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: Color.fromRGBO(114, 204, 80, 1),
            appBar: AppBar(
              backgroundColor: Color.fromRGBO(114, 204, 80, 1),
              title: Text("Account Details"),
            ),
            body: Center(
              child: ShimmerUtils.profileShimmer(),
            ),
          );
        } else if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text("Error checking user role")),
          );
        } else {
          final isOwner = snapshot.data ?? false;
          return Scaffold(
            backgroundColor: Color.fromRGBO(114, 204, 80, 1),
            appBar: AppBar(
              backgroundColor: Color.fromRGBO(114, 204, 80, 1),
              leading: IconButton(onPressed: () {
                // For regular users, navigate back to history page
                // For box owners, use normal pop navigation
                if (!isOwner) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => homepage()),
                  );
                } else {
                  Navigator.pop(context);
                }
              }, icon: Icon(Icons.arrow_back)),
              title: Text("Account Details")  ,
            ),
            body: Stack(
              children: [

                _buildAccountUI(context, user, isOwner),
              ],
            ),
            bottomNavigationBar: isOwner
                ? BoxOwnerBottomBar(
                    currentIndex: 1,
                    onTap: (a) {
                      if (a == 0) {
                        final user = FirebaseAuth.instance.currentUser;
                        if (user != null && user.email != null) {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => boxownerhomepage(email: user.email!),
                            ),
                          );
                        }
                      }
                    },
                  )
                : UserBottomBar(
                    currentIndex: 2,
                    onTap: (a) {
                      if (a == 0) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => homepage()),
                        );
                      } else if (a == 1) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => BookingHistoryPage()),
                        );
                      }
                    },
                  ),
          );
        }
      },
    );
  }

  Widget _buildAccountUI(BuildContext context, User user, bool isOwner) {
    Size size = MediaQuery.of(context).size;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection(isOwner ? 'boxowner' : 'users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: ShimmerUtils.profileShimmer());
        }

        final data = snapshot.data?.data() as Map<String, dynamic>?;
        final displayName = (data?['name'] as String?)?.trim().isNotEmpty == true
            ? data!['name']
            : (user.email?.split('@')[0] ?? 'GUEST');
        final displayEmail = (data?['email'] as String?)?.trim().isNotEmpty == true
            ? data!['email']
            : (user.email ?? '');

        return SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                height: size.height,
                decoration: const BoxDecoration(
                  color: Color.fromRGBO(255, 250, 220, 1),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(50),
                    topRight: Radius.circular(50),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Card(
                        elevation: 3,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const CircleAvatar(
                                backgroundImage: NetworkImage(
                                  "https://cdn-icons-png.flaticon.com/128/145/145867.png",
                                ),
                                radius: 45,
                                backgroundColor: Colors.green,
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            displayName.toString().toUpperCase(),
                                            style: const TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            _showEditProfileDialog(context, user, isOwner);
                                          },
                                          icon: const Icon(Icons.edit, color: Colors.green),
                                          tooltip: 'Edit Profile',
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      displayEmail,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    if (isOwner) ...[
                      _buildTile(Icons.dashboard_customize_outlined, "Manage My Boxes", () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => _OwnerBoxListPage(ownerId: user.uid)));
                      }),
                      _buildTile(Icons.book_online, "View Bookings", () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => OwnerBookingsPage(ownerId: user.uid)));
                      }),
                      _buildTile(Icons.add_circle_outline, "Add Offline Booking", () {
                        _showBoxSelectionDialog(context, user.uid);
                      }),
                      _buildTile(Icons.group, "About Us", () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutUsPage()));
                      }),
                    ] else ...[
                      _buildTile(Icons.rate_review_outlined, "Rate Us", () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const feedbackk()));
                      }),
                      _buildTile(Icons.sports_cricket, "Register for your Box", () {
                        _showBoxRequestDialog(context, user.email ?? "");
                      }),
                      _buildTile(Icons.group, "About Us", () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutUsPage()));
                      }),
                    ],
                    const SizedBox(height: 40),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 45,right: 45),
                        child: ElevatedButton(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const MyLogin()),
                                  (route) => false,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromRGBO(225, 255, 187, 1),
                            foregroundColor: Colors.black87,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(50),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 50),
                          ),
                          child: Center(
                            child: Row(
                              children: [
                                Icon(Icons.logout,size: 25,),
                                SizedBox(width: 17.5,),
                                Text('Logout', style: TextStyle(fontSize: 24)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTile(IconData icon, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.black, width: 1)),
        ),
        height: 85,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            Icon(icon, size: 30, color: Color.fromRGBO(114, 204, 80, 1)),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 20, color: Colors.black87),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _OwnerBoxListPage extends StatelessWidget {
  final String ownerId;
  const _OwnerBoxListPage({Key? key, required this.ownerId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final double radius = 50.0;

    return Scaffold(
      backgroundColor: const Color.fromRGBO(114, 204, 80, 1),
      appBar: AppBar(
        title: const Text('Manage My Boxes'),
        backgroundColor: const Color.fromRGBO(114, 204, 80, 1),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          color: const Color.fromRGBO(255, 250, 220, 1),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(radius),
            topRight: Radius.circular(radius),
          ),
        ),
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('box_detail')
              .where('boxOwnerId', isEqualTo: ownerId)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(
                child: Text(
                  'No boxes found',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 18,
                  ),
                ),
              );
            }
            final boxes = snapshot.data!.docs;
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
              itemCount: boxes.length,
              itemBuilder: (context, index) {
                final box = boxes[index];
                final boxName = box['boxName'] ?? '';
                final boxId = box.id;
                final address = box['boxAddress'] ?? '';
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  child: ListTile(
                    leading: const Icon(Icons.store, color: Colors.green, size: 28),
                    title: Text(
                      boxName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      address,
                      style: const TextStyle(color: Colors.black54, fontSize: 15),
                    ),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromRGBO(114, 204, 80, 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditBoxPage(boxId: boxId),
                          ),
                        );
                      },
                      child: const Text('Edit'),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}


void _showBoxRequestDialog(BuildContext context, String userEmail) {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final messageController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Request to Add Your Box'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Your Name'),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Phone Number'),
                keyboardType: TextInputType.phone,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your phone number';
                  }
                  if (!RegExp(r'^[0-9]{10}$').hasMatch(val.trim())) {
                    return 'Enter a valid 10-digit phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: messageController,
                decoration: const InputDecoration(labelText: 'Message'),
                maxLines: 2,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your message';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) {
              // If validation fails, the red errors will show under each field automatically
              return;
            }

            final phone = phoneController.text.trim();
            final smsNumber = "+919662443468"; // Your destination number
            final smsMessage = Uri.encodeComponent(
                'New Box Request\n'
                    'Name: ${nameController.text.trim()}\n'
                    'Email: $userEmail\n'
                    'Phone: $phone\n'
                    'Message: ${messageController.text.trim()}'
            );

            final smsUri = Uri.parse("sms:$smsNumber?body=$smsMessage");

            // Save to Firestore as backup
            await FirebaseFirestore.instance.collection('box_requests').add({
              'name': nameController.text.trim(),
              'email': userEmail.trim(),
              'phone': phone,
              'message': messageController.text.trim(),
              'createdAt': FieldValue.serverTimestamp(),
            });

            if (await canLaunchUrl(smsUri)) {
              await launchUrl(smsUri);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Request send Sucessfully')),
              );
            }

            Navigator.pop(context);
          },
          child: const Text('Send SMS'),
        ),
      ],
    ),
  );
}



void _showBoxSelectionDialog(BuildContext context, String ownerId) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Select Box for Offline Booking'),
      content: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('box_detail')
            .where('boxOwnerId', isEqualTo: ownerId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No boxes found'));
          }

          final boxes = snapshot.data!.docs;
          return Container(
            width: double.maxFinite,
            height: 300,
            child: ListView.builder(
              itemCount: boxes.length,
              itemBuilder: (context, index) {
                final box = boxes[index];
                final boxName = box['boxName'] ?? '';
                final boxId = box['boxId'] ?? 0;
                final address = box['boxAddress'] ?? '';
                final openingTime = box['openingTimeSlot'] ?? '10:0';
                final closingTime = box['closingTimeSlot'] ?? '22:0';

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    title: Text(boxName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(address),
                    trailing: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DateHeaderPage(
                              boxId: boxId,
                              boxName: boxName,
                              ownerId: ownerId,
                              openingTimeSlot: openingTime,
                              closingTimeSlot: closingTime,
                            ),
                          ),
                        );
                      },
                      child: const Text('Select'),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

void _showEditProfileDialog(BuildContext context, User user, bool isOwner) {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  bool isLoading = false;

  // Pre-fill the controllers with current data
  if (isOwner) {
    // For box owners, fetch data from Firestore
    FirebaseFirestore.instance.collection('boxowner').doc(user.uid).get().then((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        nameController.text = data['name'] ?? '';
        emailController.text = data['email'] ?? user.email ?? '';
        phoneController.text = data['phone'] ?? '';
      } else {
        nameController.text = user.email?.split('@')[0] ?? '';
        emailController.text = user.email ?? '';
        phoneController.text = '';
      }
    });
  } else {
    // For regular users, fetch data from Firestore
    FirebaseFirestore.instance.collection('users').doc(user.uid).get().then((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        nameController.text = data['name'] ?? '';
        emailController.text = data['email'] ?? user.email ?? '';
        phoneController.text = data['phone'] ?? '';
      } else {
        nameController.text = user.email?.split('@')[0] ?? '';
        emailController.text = user.email ?? '';
        phoneController.text = '';
      }
    });
  }

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text('Edit ${isOwner ? 'Box Owner' : 'User'} Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              if (isOwner)
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                ),
              if (isLoading) ...[
                const SizedBox(height: 16),
                const CircularProgressIndicator(),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: isLoading ? null : () async {
              setState(() {
                isLoading = true;
              });

              try {
                final collection = isOwner ? 'boxowner' : 'users';
                final String newName = nameController.text.trim();
                final String newEmail = emailController.text.trim();
                final String? currentEmail = user.email;

                
                final Map<String, dynamic> baseUpdate = {
                  'name': newName,
                  'updatedAt': FieldValue.serverTimestamp(),
                };
                if (isOwner) {
                  baseUpdate['phone'] = phoneController.text.trim();
                }
                await FirebaseFirestore.instance
                    .collection(collection)
                    .doc(user.uid)
                    .set(baseUpdate, SetOptions(merge: true));
                
                if (newEmail != (currentEmail ?? '')) {
                  try {
                    await user.updateEmail(newEmail);
                    await user.reload();
                    // On success, mirror to Firestore
                    await FirebaseFirestore.instance
                        .collection(collection)
                        .doc(user.uid)
                        .set({'email': newEmail, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
                  } on FirebaseAuthException catch (e) {
                    final isPasswordUser = user.providerData.any((p) => p.providerId == 'password');
                    if (e.code == 'requires-recent-login') {
                      if (isPasswordUser) {
                        final reauthed = await _reauthenticateAndUpdateEmail(context, user, newEmail);
                        if (reauthed) {
                          await FirebaseFirestore.instance
                              .collection(collection)
                              .doc(user.uid)
                              .set({'email': newEmail, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
                        } else {
                          throw Exception('Reauthentication required to update email. Please sign in again.');
                        }
                      } else {
                        await _showReauthSignOutDialog(context);
                        throw Exception('Please sign in again, then try updating your email.');
                      }
                    } else if (e.code == 'email-already-in-use') {
                      throw Exception('That email is already in use. Try a different email.');
                    } else if (e.code == 'invalid-email') {
                      throw Exception('That email address is not valid.');
                    } else {
                      throw Exception(e.message ?? 'Failed to update email');
                    }
                  }
                }
                Navigator.pop(context);
                
                await user.reload();
                FirebaseAuth.instance.currentUser?.reload();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Profile updated successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                setState(() {
                  isLoading = false;
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error updating profile: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

Future<bool> _reauthenticateAndUpdateEmail(BuildContext context, User user, String newEmail) async {
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool success = false;

  await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Reauthenticate to Update Email'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: passwordController,
          decoration: const InputDecoration(
            labelText: 'Current Password',
            border: OutlineInputBorder(),
          ),
          obscureText: true,
          validator: (val) => (val == null || val.isEmpty) ? 'Enter your password' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              final credential = EmailAuthProvider.credential(
                email: user.email ?? '',
                password: passwordController.text.trim(),
              );
              await user.reauthenticateWithCredential(credential);
              await user.updateEmail(newEmail);
              success = true;
              // ignore: use_build_context_synchronously
              Navigator.pop(context);
            } on FirebaseAuthException catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(e.message ?? 'Reauthentication failed')),
              );
            }
          },
          child: const Text('Confirm'),
        ),
      ],
    ),
  );

  return success;
}

Future<void> _showReauthSignOutDialog(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Sign in again required'),
      content: const Text(
        'Your account was signed in using a provider (e.g., Google). To change your email, please sign out and sign back in, then try again.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            // ignore: use_build_context_synchronously
            Navigator.pop(context);
            // ignore: use_build_context_synchronously
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const MyLogin()),
                  (route) => false,
            );
          },
          child: const Text('Sign out now'),
        ),
      ],
    ),
  );
}