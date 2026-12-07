import 'package:flutter/material.dart';

/// The logo and an Amiri title, as on the Prayer Times pages' app bars.
class PrayerAppBarTitle extends StatelessWidget {
  const PrayerAppBarTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/icons/logo.png', width: 28, height: 28),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontFamily: 'Amiri',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
