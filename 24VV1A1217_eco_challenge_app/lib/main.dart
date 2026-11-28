import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/challenges_screen.dart';
import 'screens/leaderboard_screen.dart';
import 'screens/profile_screen.dart';

void main() {
  runApp(const EcoChallengeApp());
}

class EcoChallengeApp extends StatelessWidget {
  const EcoChallengeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Eco Challenge App',

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
        ),
        useMaterial3: true,
      ),

      home: const LoginScreen(),

      onGenerateRoute: (settings) {
        if (settings.name == '/home') {
          final user =
              settings.arguments as Map<String, dynamic>?;

          if (user == null) {
            return MaterialPageRoute(
              builder: (_) => const LoginScreen(),
            );
          }

          return MaterialPageRoute(
            builder: (_) => MainScreen(user: user),
          );
        }

        return null;
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const MainScreen({
    super.key,
    required this.user,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;

  late int userId;
  late String userName;
  late String email;

  late int ecoPoints;
  late int completedChallenges;

  @override
  void initState() {
    super.initState();

    userId = (widget.user['id'] as num).toInt();

    userName =
        widget.user['name']?.toString() ?? 'Eco Warrior';

    email =
        widget.user['email']?.toString() ?? '';

    ecoPoints =
        (widget.user['ecoPoints'] as num?)?.toInt() ?? 0;

    completedChallenges =
        (widget.user['completedChallenges'] as num?)
                ?.toInt() ??
            0;
  }

  // COMPLETE CHALLENGE

  Future<void> completeChallenge(
    String challengeId,
    String challengeName,
    int points,
  ) async {
    try {
      final success =
          await DatabaseHelper.instance.completeChallenge(
        userId: userId,
        challengeId: challengeId,
        challengeName: challengeName,
        points: points,
      );

      if (!mounted) return;

      if (success) {
        setState(() {
          ecoPoints += points;
          completedChallenges++;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Challenge completed! Points saved 🌱',
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You already completed this challenge!',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      debugPrint('Challenge completion error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save challenge progress.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // LOGOUT

  void logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,

        children: [
          // HOME

          HomeScreen(
            userName: userName,
            ecoPoints: ecoPoints,
            completedChallenges: completedChallenges,
          ),

          // CHALLENGES

          ChallengesScreen(
            onChallengeCompleted: completeChallenge,
          ),

          // LEADERBOARD

          const LeaderboardScreen(),

          // PROFILE

          ProfileScreen(
            userName: userName,
            email: email,
            ecoPoints: ecoPoints,
            completedChallenges: completedChallenges,
            onLogout: logout,
          ),
        ],
      ),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,

        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },

        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.flag),
            label: 'Challenges',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.leaderboard),
            label: 'Leaderboard',
          ),

          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}