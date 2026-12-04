// Hosts the authenticated app tabs and central bottom navigation.
import 'package:flutter/material.dart';
import 'views/home_screen.dart';
import 'views/calendar_screen.dart';
import 'views/messages_screen.dart';
import 'views/profile_screen.dart';
import 'views/create_event_screen.dart';

/// The MainScreen widget is a StatefulWidget that manages the state of the bottom navigation
/// bar and the displayed page. It uses an IndexedStack to keep the state of each page
/// intact when switching between them. The bottom navigation bar has five items:
/// Home, Calendar, Add, Messages, and Profile.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

/// Tracks the active tab and launches event creation from the center action.
class _MainScreenState extends State<MainScreen> {
  // The selected index of the bottom navigation bar.
  int _selectedIndex = 0;

  // A list of the pages corresponding to each tab in the bottom navigation bar.
  final List<Widget> _pages = [
    HomeScreen(),
    CalendarScreen(),
    MessagesScreen(),
    ProfileScreen(),
  ];

  /// Selects a persistent tab or opens event creation for the center button.
  void _onItemTapped(int index) {
    // The center add action is modal and does not replace the active tab.
    if (index == 2) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const CreateEventScreen()));
      return;
    }

    // Since the Add button is at index 2, we need to adjust the index for the pages list.
    int newIndex = index > 2 ? index - 1 : index;

    setState(() {
      _selectedIndex = newIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep the bottom navigation colors aligned with the active app theme.
    final bottomNavTheme = Theme.of(context).bottomNavigationBarTheme;

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex >= 2 ? _selectedIndex + 1 : _selectedIndex,
        onTap: _onItemTapped,
        backgroundColor: bottomNavTheme.backgroundColor,
        iconSize: 28,
        selectedItemColor: bottomNavTheme.selectedItemColor,
        unselectedItemColor: bottomNavTheme.unselectedItemColor,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        type: bottomNavTheme.type ?? BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle), label: 'Add'),
          BottomNavigationBarItem(icon: Icon(Icons.message), label: 'Messages'),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_circle),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
