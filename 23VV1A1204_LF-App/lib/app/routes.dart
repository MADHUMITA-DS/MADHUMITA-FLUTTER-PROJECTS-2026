import 'package:flutter/material.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/lost/lost_items_screen.dart';
import '../screens/found/found_items_screen.dart';
import '../screens/found/post_found_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/post/post_screen.dart';
import '../screens/details/item_details_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/my_posts/my_posts_screen.dart';
import '../screens/saved/saved_items_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/settings/settings_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';
  static const String lostItems = '/lost';
  static const String foundItems = '/found';
  static const String search = '/search';
  static const String post = '/post';
  static const String postLost = '/post-lost';
  static const String postFound = '/post-found';
  static const String itemDetails = '/item-details';
  static const String chat = '/chat';
  static const String myPosts = '/my-posts';
  static const String saved = '/saved';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String settings = '/settings';

  static Map<String, WidgetBuilder> get routes {
    return {
      splash: (context) => const SplashScreen(),
      onboarding: (context) => const OnboardingScreen(),
      login: (context) => const LoginScreen(),
      register: (context) => const RegisterScreen(),
      home: (context) => const HomeScreen(),
      lostItems: (context) => const LostItemsScreen(),
      foundItems: (context) => const FoundItemsScreen(),
      search: (context) => const SearchScreen(),
      post: (context) => const PostScreen(),
      postLost: (context) => const PostLostScreen(),
      postFound: (context) => const PostFoundScreen(),
      myPosts: (context) => const MyPostsScreen(),
      saved: (context) => const SavedItemsScreen(),
      notifications: (context) => const NotificationsScreen(),
      profile: (context) => const ProfileScreen(),
      settings: (context) => const SettingsScreen(),
    };
  }

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case itemDetails:
        final itemId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (context) => ItemDetailsScreen(itemId: itemId),
        );
      case chat:
        final args = settings.arguments as Map<String, String>;
        return MaterialPageRoute(
          builder: (context) => ChatScreen(
            itemId: args['itemId']!,
            itemName: args['itemName']!,
            otherUserName: args['otherUserName']!,
          ),
        );
      default:
        return MaterialPageRoute(
          builder: (context) => const SplashScreen(),
        );
    }
  }
}
