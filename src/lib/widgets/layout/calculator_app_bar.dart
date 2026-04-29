import 'package:flutter/material.dart';

/// Actions available from the calculator app bar menu.
enum AppMenuAction {
  /// Starts the in-app tutorial.
  tutorial,

  /// Opens the standard about dialog.
  about,

  /// Shows the keymap/keybindings popup.
  keymap,
}

/// Material 3 app bar used by the calculator screen.
class CalculatorAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates the calculator app bar.
  const CalculatorAppBar({
    super.key,
    required this.menuButtonKey,
    required this.title,
    required this.titleAssetPath,
    required this.logoAssetPath,
    required this.onTutorialSelected,
    required this.onAboutSelected,
    required this.onKeymapSelected,
  });

  /// Key attached to app bar menu button for tutorial spotlight.
  final GlobalKey menuButtonKey;

  /// Title shown in the app bar.
  final String title;

  /// Asset path for the brand wordmark used in the app bar title.
  final String titleAssetPath;

  /// Asset path for the brand logo used in the app bar leading slot.
  final String logoAssetPath;

  /// Callback invoked when the user selects the about menu action.
  final VoidCallback onAboutSelected;

  /// Callback invoked when the user selects the tutorial menu action.
  final VoidCallback onTutorialSelected;

  /// Callback invoked when the user selects the keymap menu action.
  final VoidCallback onKeymapSelected;

  static const double _toolbarHeight = kToolbarHeight + 12.0;
  static const double _contentInset = 8.0;
  static const double _reservedHeight = kToolbarHeight;

  @override
  Widget build(BuildContext context) {
    return AppBar(
      clipBehavior: Clip.none,
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: _toolbarHeight,
      titleSpacing: 0,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8.0),
        child: Transform.translate(
          offset: const Offset(0, 12.0), // Adjust vertical offset here
          child: Image.asset(logoAssetPath, height: 60, fit: BoxFit.contain),
        ),
      ),
      leadingWidth: 100,
      title: SizedBox(
        height:
            60, // Bound the vertical height to prevent Infinity constraints in AppBar title
        child: Transform.translate(
          offset: const Offset(
            -20.0,
            10.0,
          ), // Match the logo's vertical offset and pull it closer horizontally
          child: Padding(
            padding: const EdgeInsets.only(right: _contentInset),
            child: Image.asset(
              titleAssetPath,
              height: 60,
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
              errorBuilder: (_, _, _) => Text(title),
            ),
          ),
        ),
      ),
      actions: [
        Transform.translate(
          offset: const Offset(
            0,
            12.0,
          ), // Mirror the vertical offset of the logo
          child: Padding(
            padding: const EdgeInsets.only(
              right: 12.0,
            ), // Adjust right padding if needed
            child: PopupMenuButton<AppMenuAction>(
              tooltip: 'Menu',
              icon: const Icon(Icons.menu, size: 36), // Increase icon size
              onSelected: (AppMenuAction action) {
                switch (action) {
                  case AppMenuAction.tutorial:
                    onTutorialSelected();
                    break;
                  case AppMenuAction.about:
                    onAboutSelected();
                    break;
                  case AppMenuAction.keymap:
                    onKeymapSelected();
                    break;
                }
              },
              key: menuButtonKey,
              itemBuilder: (context) => const [
                PopupMenuItem<AppMenuAction>(
                  value: AppMenuAction.tutorial,
                  child: ListTile(
                    leading: Icon(Icons.school_outlined),
                    title: Text('Tutorial'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem<AppMenuAction>(
                  value: AppMenuAction.keymap,
                  child: ListTile(
                    leading: Icon(Icons.keyboard_outlined),
                    title: Text('Keymap'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem<AppMenuAction>(
                  value: AppMenuAction.about,
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('About'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(_reservedHeight);
}
