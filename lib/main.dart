import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// CRITICAL: Import the generated options file
import 'firebase_options.dart';

// ====================================================================
// CONSTANTS & UTILITIES
// ====================================================================
const Color BLOOD_RED = Color(0xFFC62828);
const Color ACCENT_ORANGE = Color(0xFFFB8C00);

// Firestore Collection Names
const String USERS_COLLECTION = 'users';
const String REQUESTS_COLLECTION = 'requests';

// Role Constants
const String ROLE_DONOR = 'donor';
const String ROLE_RECIPIENT = 'recipient';

// Request Status Constants
const String STATUS_PENDING = 'pending';
const String STATUS_ACCEPTED = 'accepted';
const String STATUS_DECLINED = 'declined';
const String STATUS_COMPLETED =
    'completed'; // Used for the "thanks" notification

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // CRITICAL FIX: Initialize Firebase using the platform-specific options.
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print("Firebase initialized successfully.");
  } catch (e) {
    print("Firebase Initialization Error: $e");
    // Often this means the google-services.json or GoogleService-Info.plist is missing/incorrect.
  }

  runApp(const MyApp());
}

// ====================================================================
// APP STRUCTURE & THEME
// ====================================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blood Connect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Using ColorScheme.fromSeed for better Material 3 integration
        colorScheme: ColorScheme.fromSeed(
          seedColor: BLOOD_RED, // Deep Red
          primary: BLOOD_RED,
        ),
        primaryColor: BLOOD_RED, // Deep Red
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: BLOOD_RED, width: 2),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: BLOOD_RED, // Deep Red
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        useMaterial3: true, // Ensuring Material 3 is used
      ),
      home: const AuthChecker(),
    );
  }
}

// ====================================================================
// AUTHENTICATION CHECKER
// ====================================================================

/// Checks the authentication state and redirects to the appropriate screen.
class AuthChecker extends StatelessWidget {
  const AuthChecker({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          // User is signed in
          return const AppDashboard();
        }
        // User is signed out
        return const LoginScreen();
      },
    );
  }
}

// ====================================================================
// LOGIN SCREEN
// ====================================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      // AuthChecker will handle navigation to AppDashboard
    } on FirebaseAuthException catch (e) {
      String message;
      if (e.code == 'user-not-found') {
        message = 'No user found for that email.';
      } else if (e.code == 'wrong-password') {
        message = 'Wrong password provided for that user.';
      } else if (e.code == 'invalid-email') {
        message = 'The email address is not valid.';
      } else {
        message = 'Login failed: ${e.message}';
      }
      _showSnackBar(message);
    } catch (e) {
      _showSnackBar('An unknown error occurred: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sign In to Blood Connect'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.favorite, color: BLOOD_RED, size: 80),
                const SizedBox(height: 40),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || !value.contains('@')) {
                      return 'Please enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    prefixIcon: Icon(Icons.lock),
                  ),
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.length < 6) {
                      return 'Password must be at least 6 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 40),
                _isLoading
                    ? const CircularProgressIndicator(color: BLOOD_RED)
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _signIn,
                          child: const Text('Login'),
                        ),
                      ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const RegistrationScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    "Don't have an account? Register here.",
                    style: TextStyle(color: BLOOD_RED),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ====================================================================
// REGISTRATION SCREEN (Creates User & Stores Data in Firestore)
// ====================================================================

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _selectedBloodGroup;
  String? _selectedRole = ROLE_DONOR; // Default to Donor

  final List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];
  final List<String> _roles = [ROLE_DONOR, ROLE_RECIPIENT];

  Future<void> _register() async {
    if (!_formKey.currentState!.validate() || _selectedBloodGroup == null) {
      _showSnackBar("Please complete all fields.");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Create User in Firebase Authentication
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text.trim(),
          );

      final user = userCredential.user;

      if (user != null) {
        // 2. Store additional user data in Firestore
        await FirebaseFirestore.instance
            .collection(USERS_COLLECTION)
            .doc(user.uid)
            .set({
              'uid': user.uid,
              'email': user.email,
              'name': _nameController.text.trim(),
              'location': _locationController.text.trim(),
              'bloodGroup': _selectedBloodGroup,
              'role': _selectedRole, // Store the selected role
              'registeredAt': FieldValue.serverTimestamp(),
            });

        _showSnackBar('Registration successful! Redirecting...');
        // AuthChecker will handle navigation to AppDashboard
      }
    } on FirebaseAuthException catch (e) {
      String message;
      if (e.code == 'weak-password') {
        message = 'The password provided is too weak.';
      } else if (e.code == 'email-already-in-use') {
        message = 'The account already exists for that email.';
      } else {
        message = 'Registration failed: ${e.message}';
      }
      _showSnackBar(message);
    } catch (e) {
      _showSnackBar('An unknown error occurred: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New User Registration'),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Name Field
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                // Location Field
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'City/Location',
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your location.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                // Email Field
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || !value.contains('@')) {
                      return 'Please enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                // Password Field
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    labelText: 'Password (min 6 chars)',
                    prefixIcon: Icon(Icons.lock),
                  ),
                  obscureText: true,
                  validator: (value) {
                    if (value == null || value.length < 6) {
                      return 'Password must be at least 6 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                // Blood Group Dropdown
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Blood Group',
                    prefixIcon: Icon(Icons.bloodtype),
                  ),
                  value: _selectedBloodGroup,
                  hint: const Text('Select your Blood Group'),
                  items: _bloodGroups.map((group) {
                    return DropdownMenuItem(value: group, child: Text(group));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedBloodGroup = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Selecting a blood group is required.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                // Role Selection Dropdown
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Your Role',
                    prefixIcon: Icon(Icons.people),
                  ),
                  value: _selectedRole,
                  hint: const Text('Select your Role'),
                  items: _roles.map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(
                        role == ROLE_DONOR
                            ? 'Donor (Willing to Donate)'
                            : 'Recipient (Needs Blood)',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedRole = value;
                    });
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Selecting a role is required.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 40),
                _isLoading
                    ? const CircularProgressIndicator(color: BLOOD_RED)
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _register,
                          child: const Text('Register Account'),
                        ),
                      ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () {
                    // Use pop to return to the LoginScreen
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    "Already have an account? Go to Login.",
                    style: TextStyle(color: BLOOD_RED),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ====================================================================
// MAIN DASHBOARD (Handles Navigation and Role-based Views)
// ====================================================================

class AppDashboard extends StatefulWidget {
  const AppDashboard({super.key});

  @override
  State<AppDashboard> createState() => _AppDashboardState();
}

class _AppDashboardState extends State<AppDashboard> {
  int _selectedIndex = 0;
  String? _userRole;
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  // Fetch the user document to determine the role
  Future<void> _fetchUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection(USERS_COLLECTION)
          .doc(user.uid)
          .get();
      if (doc.exists) {
        setState(() {
          _userRole = doc.data()?['role'];
          _userData = doc.data();
        });
      }
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    if (_userRole == null) {
      // Show loading screen while role is being determined
      return Scaffold(
        appBar: AppBar(title: Text('Loading Profile')),
        body: Center(child: CircularProgressIndicator(color: BLOOD_RED)),
      );
    }

    final List<Widget> recipientScreens = [
      ProfileScreen(userData: _userData!),
      const DonorListScreen(),
      RecipientNotificationScreen(recipientId: _userData!['uid']),
    ];

    // *** FIX APPLIED HERE: Use DonorThanksScreen for the Completed tab ***
    final List<Widget> donorScreens = [
      ProfileScreen(userData: _userData!),
      DonorRequestScreen(
        donorId: _userData!['uid'],
        showPendingOnly: true,
      ), // Shows Pending Requests
      DonorThanksScreen(
        donorId: _userData!['uid'],
      ), // Shows Completed/Thanked Donations
    ];

    final screens = _userRole == ROLE_RECIPIENT
        ? recipientScreens
        : donorScreens;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Blood Connect (${_userRole!.toUpperCase()})',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: BLOOD_RED,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        items: <BottomNavigationBarItem>[
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _userRole == ROLE_RECIPIENT
                  ? Icons.search
                  : Icons.notifications_active,
            ),
            label: _userRole == ROLE_RECIPIENT ? 'Find Donors' : 'Requests',
          ),
          BottomNavigationBarItem(
            icon: Icon(
              _userRole == ROLE_RECIPIENT
                  ? Icons.notifications
                  : Icons.check_circle,
            ),
            label: _userRole == ROLE_RECIPIENT ? 'Status' : 'Completed',
          ),
        ],
      ),
    );
  }
}

// ====================================================================
// PROFILE SCREEN (Common to both Donor and Recipient)
// ====================================================================

class ProfileScreen extends StatelessWidget {
  final Map<String, dynamic> userData;
  const ProfileScreen({required this.userData, super.key});

  @override
  Widget build(BuildContext context) {
    final name = userData['name'] ?? 'N/A';
    final bloodGroup = userData['bloodGroup'] ?? 'Unknown';
    final role = userData['role'] ?? 'N/A';
    final location = userData['location'] ?? 'N/A';
    final email = userData['email'] ?? 'N/A';

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(
              context,
              title: 'Welcome, $name!',
              icon: Icons.person_pin_circle,
              color: ACCENT_ORANGE,
              children: [
                _buildDetailRow(Icons.email, 'Email:', email, Colors.white70),
                _buildDetailRow(
                  Icons.location_on,
                  'Location:',
                  location,
                  Colors.white70,
                ),
                _buildDetailRow(
                  Icons.category,
                  'Role:',
                  role.toUpperCase(),
                  Colors.white70,
                ),
              ],
            ),
            const Divider(height: 30),
            _buildInfoCard(
              context,
              title: 'Blood Information',
              icon: Icons.bloodtype,
              color: BLOOD_RED,
              children: [
                _buildDetailRow(
                  Icons.favorite,
                  'Blood Group:',
                  bloodGroup,
                  Colors.white,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                _buildDetailRow(
                  Icons.update,
                  'Status:',
                  role == ROLE_DONOR
                      ? 'Available for Donation'
                      : 'Seeking Donor',
                  role == ROLE_DONOR
                      ? Colors.green.shade100
                      : Colors.yellow.shade100,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
    Color? color,
  }) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      color: color ?? Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.white, size: 30),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const Divider(height: 20, color: Colors.white70),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value,
    Color iconAndLabelColor, {
    TextStyle? style,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: iconAndLabelColor),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: iconAndLabelColor,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: style ?? TextStyle(fontSize: 16, color: iconAndLabelColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ====================================================================
// DONOR LIST SCREEN (Recipient's view to find donors)
// ====================================================================

class DonorListScreen extends StatefulWidget {
  const DonorListScreen({super.key});

  @override
  State<DonorListScreen> createState() => _DonorListScreenState();
}

class _DonorListScreenState extends State<DonorListScreen> {
  String? _selectedBloodGroupFilter = 'All';
  final List<String> _bloodGroups = [
    'All',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  Widget build(BuildContext context) {
    // Build the Firestore Query dynamically based on the filter
    Query donorsQuery = FirebaseFirestore.instance
        .collection(USERS_COLLECTION)
        .where('role', isEqualTo: ROLE_DONOR);

    if (_selectedBloodGroupFilter != 'All' &&
        _selectedBloodGroupFilter != null) {
      donorsQuery = donorsQuery.where(
        'bloodGroup',
        isEqualTo: _selectedBloodGroupFilter,
      );
    }

    return Column(
      children: [
        // Filter Dropdown
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: DropdownButtonFormField<String>(
            decoration: const InputDecoration(
              labelText: 'Filter by Blood Group',
              prefixIcon: Icon(Icons.filter_list),
            ),
            value: _selectedBloodGroupFilter,
            items: _bloodGroups.map((group) {
              return DropdownMenuItem(value: group, child: Text(group));
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedBloodGroupFilter = value;
              });
            },
          ),
        ),
        // Donor List Stream
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: donorsQuery.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: BLOOD_RED),
                );
              }
              if (snapshot.hasError) {
                return Center(
                  child: Text('Error loading donors: ${snapshot.error}'),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Text(
                      _selectedBloodGroupFilter == 'All'
                          ? 'No donors found.'
                          : 'No donors found with blood group ${_selectedBloodGroupFilter!}.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                );
              }

              // In-memory sorting by name
              final donorDocs = snapshot.data!.docs;
              final donorList = donorDocs
                  .map((doc) => doc.data() as Map<String, dynamic>)
                  .toList();
              donorList.sort(
                (a, b) => (a['name'] ?? '').compareTo(b['name'] ?? ''),
              );

              // Filter out the currently logged-in user if they are also a donor
              final currentUserId = FirebaseAuth.instance.currentUser!.uid;
              final filteredList = donorList
                  .where((d) => d['uid'] != currentUserId)
                  .toList();

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                itemCount: filteredList.length,
                itemBuilder: (context, index) {
                  final donor = filteredList[index];
                  return DonorCard(donor: donor);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// Widget for displaying a single donor's information and sending a request
class DonorCard extends StatelessWidget {
  final Map<String, dynamic> donor;
  const DonorCard({required this.donor, super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: BLOOD_RED.withOpacity(0.8),
          child: Text(
            donor['bloodGroup'] ?? '?',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          donor['name'] ?? 'Anonymous Donor',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Location: ${donor['location']}',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        trailing: ElevatedButton(
          onPressed: () {
            _showSendRequestModal(context, donor);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: ACCENT_ORANGE,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
            textStyle: const TextStyle(fontSize: 14),
          ),
          child: const Text('Request'),
        ),
      ),
    );
  }

  void _showSendRequestModal(BuildContext context, Map<String, dynamic> donor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SendRequestModal(donor: donor),
    );
  }
}

// ====================================================================
// SEND REQUEST MODAL (Recipient action to send request)
// ====================================================================

class SendRequestModal extends StatefulWidget {
  final Map<String, dynamic> donor;
  const SendRequestModal({required this.donor, super.key});

  @override
  State<SendRequestModal> createState() => _SendRequestModalState();
}

class _SendRequestModalState extends State<SendRequestModal> {
  final _locationController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 10, minute: 0);
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill recipient name and location if available from current user data
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      FirebaseFirestore.instance
          .collection(USERS_COLLECTION)
          .doc(user.uid)
          .get()
          .then((doc) {
            if (doc.exists && mounted) {
              _recipientNameController.text = doc.data()?['name'] ?? '';
              _locationController.text = doc.data()?['location'] ?? '';
            }
          });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _sendRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception("User not logged in.");
      }

      final date = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      await FirebaseFirestore.instance.collection(REQUESTS_COLLECTION).add({
        'donorId': widget.donor['uid'],
        'donorName': widget.donor['name'],
        'recipientId': user.uid,
        'recipientName': _recipientNameController.text.trim(),
        'recipientBloodGroup':
            (await FirebaseFirestore.instance
                    .collection(USERS_COLLECTION)
                    .doc(user.uid)
                    .get())
                .data()?['bloodGroup'],
        'location': _locationController.text.trim(),
        'dateTime': date,
        'status': STATUS_PENDING,
        'requestedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request sent to ${widget.donor['name']}!')),
      );
      Navigator.pop(context); // Close the modal
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to send request: $e')));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Request Donation from ${widget.donor['name']}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: BLOOD_RED,
                ),
              ),
              const Divider(height: 20),
              // Recipient Name
              TextFormField(
                controller: _recipientNameController,
                decoration: const InputDecoration(
                  labelText: 'Your Name (Recipient)',
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) =>
                    value!.isEmpty ? 'Recipient name is required' : null,
              ),
              const SizedBox(height: 15),
              // Location
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location for Donation',
                  prefixIcon: Icon(Icons.location_on),
                ),
                validator: (value) =>
                    value!.isEmpty ? 'Location is required' : null,
              ),
              const SizedBox(height: 15),
              // Date Picker
              ListTile(
                leading: const Icon(Icons.calendar_today, color: BLOOD_RED),
                title: Text(
                  'Date: ${_selectedDate.toLocal().toString().split(' ')[0]}',
                ),
                trailing: const Icon(Icons.edit),
                onTap: () => _selectDate(context),
              ),
              // Time Picker
              ListTile(
                leading: const Icon(Icons.access_time, color: BLOOD_RED),
                title: Text('Time: ${_selectedTime.format(context)}'),
                trailing: const Icon(Icons.edit),
                onTap: () => _selectTime(context),
              ),
              const SizedBox(height: 30),
              // Send Button
              SizedBox(
                width: double.infinity,
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: BLOOD_RED),
                      )
                    : ElevatedButton(
                        onPressed: _sendRequest,
                        child: const Text('Send Urgent Request'),
                      ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ====================================================================
// DONOR REQUEST SCREEN (Donor's view to accept/decline requests)
// ====================================================================

class DonorRequestScreen extends StatelessWidget {
  final String donorId;
  final bool showPendingOnly;

  const DonorRequestScreen({
    required this.donorId,
    this.showPendingOnly = true, // Default is true for the 'Requests' tab
    super.key,
  });

  // Action to update the request status
  Future<void> _updateRequestStatus(
    String requestId,
    String status,
    String recipientName,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection(REQUESTS_COLLECTION)
          .doc(requestId)
          .update({
            'status': status,
            'respondedAt': FieldValue.serverTimestamp(),
          });

      if (status == STATUS_ACCEPTED) {
        // Send automatic 'thanks' notification to the donor
        await FirebaseFirestore.instance
            .collection(REQUESTS_COLLECTION)
            .doc(requestId)
            .update({'donorNotification': STATUS_COMPLETED});
        print(
          'Donor accepted request from $recipientName. "Thanks" sent to donor.',
        );
      }
    } catch (e) {
      print('Error updating request status: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(REQUESTS_COLLECTION)
          .where('donorId', isEqualTo: donorId)
          .where(
            'status',
            isEqualTo: STATUS_PENDING,
          ) // Only show pending requests
          .orderBy('requestedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: BLOOD_RED),
          );
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                'You have no pending blood donation requests at this time. Thank you for being a registered donor!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final request = snapshot.data!.docs[index];
            final data = request.data() as Map<String, dynamic>;
            final dateTime = (data['dateTime'] as Timestamp).toDate().toLocal();

            return Card(
              elevation: 4,
              margin: const EdgeInsets.only(bottom: 15),
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'URGENT Request from ${data['recipientName']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: BLOOD_RED,
                      ),
                    ),
                    const Divider(height: 10),
                    Text('Location: ${data['location']}'),
                    Text(
                      'Needed By: ${dateTime.day}/${dateTime.month} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}',
                    ),
                    Text(
                      'Blood Group: ${data['recipientBloodGroup']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            _updateRequestStatus(
                              request.id,
                              STATUS_DECLINED,
                              data['recipientName'],
                            );
                          },
                          child: const Text(
                            'Decline',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: () {
                            _updateRequestStatus(
                              request.id,
                              STATUS_ACCEPTED,
                              data['recipientName'],
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text(
                            'Accept',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ====================================================================
// RECIPIENT NOTIFICATION SCREEN (Recipient's view of request status)
// ====================================================================

class RecipientNotificationScreen extends StatelessWidget {
  final String recipientId;
  const RecipientNotificationScreen({required this.recipientId, super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(REQUESTS_COLLECTION)
          .where('recipientId', isEqualTo: recipientId)
          .where(
            'status',
            isEqualTo: STATUS_ACCEPTED,
          ) // Only show accepted requests
          .orderBy('respondedAt', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: BLOOD_RED),
          );
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                'No accepted donation requests yet. Please check "Find Donors" to send a new request.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final request = snapshot.data!.docs[index];
            final data = request.data() as Map<String, dynamic>;
            final dateTime = (data['dateTime'] as Timestamp).toDate().toLocal();

            return Card(
              elevation: 4,
              color: Colors.green.shade50,
              margin: const EdgeInsets.only(bottom: 15),
              child: ListTile(
                leading: const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 30,
                ),
                title: Text(
                  'Request ACCEPTED by ${data['donorName']}!',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Meet at ${data['location']} on ${dateTime.day}/${dateTime.month} at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}',
                ),
                trailing: Icon(Icons.arrow_forward_ios, color: Colors.green),
              ),
            );
          },
        );
      },
    );
  }
}

// ====================================================================
// DONOR NOTIFICATION SCREEN (Donor's view of 'Thanks for life saving')
// ====================================================================

class DonorThanksScreen extends StatelessWidget {
  final String donorId;
  const DonorThanksScreen({required this.donorId, super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(REQUESTS_COLLECTION)
          .where('donorId', isEqualTo: donorId)
          .where('donorNotification', isEqualTo: STATUS_COMPLETED)
          .orderBy('respondedAt', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: BLOOD_RED),
          );
        }
        if (snapshot.hasError) {
          // This is the error related to the second missing composite index.
          // It needs: Collection: requests, Fields: donorId (ASC), donorNotification (ASC), respondedAt (DESC)
          return Center(
            child: Text(
              'Error: ${snapshot.error}\n\nThis likely requires a Firestore index on requests collection for donorId, donorNotification, and respondedAt.',
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                "You haven't accepted any requests yet. Check the 'Requests' tab!",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final request = snapshot.data!.docs[index];
            final data = request.data() as Map<String, dynamic>;

            return Card(
              elevation: 4,
              color: Colors.red.shade50,
              margin: const EdgeInsets.only(bottom: 15),
              child: ListTile(
                leading: const Icon(
                  Icons.redeem,
                  color: ACCENT_ORANGE,
                  size: 30,
                ),
                title: Text(
                  'Thanks for a Life Saved!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: ACCENT_ORANGE,
                  ),
                ),
                subtitle: Text(
                  'Donation for ${data['recipientName']} at ${data['location']} was successfully recorded.',
                ),
              ),
            );
          },
        );
      },
    );
  }
}
