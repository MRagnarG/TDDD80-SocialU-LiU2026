import 'package:flutter/material.dart';

/// Section heading with an action for finding or adding conversation contacts.
class MessagesHeader extends StatelessWidget {
  final VoidCallback onAddUser;

  const MessagesHeader({super.key, required this.onAddUser});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Messages',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        IconButton(
          onPressed: onAddUser,
          icon: Icon(
            Icons.group_add,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
