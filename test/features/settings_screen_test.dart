import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_friend/core/settings/settings_controller.dart';
import 'package:food_friend/core/theme/theme_controller.dart';
import 'package:food_friend/core/widgets/app_navigation_drawer.dart';
import 'package:food_friend/features/home/presentation/home_screen.dart';
import 'package:food_friend/features/ingredients/data/ingredient_storage_service.dart';
import 'package:food_friend/features/ingredients/presentation/add_ingredient_screen.dart';
import 'package:food_friend/features/settings/presentation/settings_screen.dart';
import 'package:food_friend/features/shopping_list/presentation/shopping_list_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SettingsController.instance.resetToDefaults();
    ThemeController.instance.resetToLight();
  });

  group('SettingsScreen contextual ordering & drawer button', () {
    testWidgets('shows Pantalla principal on top when opened from HomeScreen',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pumpAndSettle();

      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      final settingsTile = find.descendant(
        of: find.byType(AppNavigationDrawer),
        matching: find.text('Configuración'),
      );
      expect(settingsTile, findsOneWidget);

      await tester.tap(settingsTile);
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);

      final modeHeaderPos = tester.getTopLeft(find.text('Modo y funciones'));
      final ingredientsHeaderPos =
          tester.getTopLeft(find.text('Lista y registro de ingredientes'));
      expect(modeHeaderPos.dy, lessThan(ingredientsHeaderPos.dy));
    });

    testWidgets(
        'shows Lista y registro de ingredientes on top when opened from ShoppingListScreen',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ShoppingListScreen(initialTab: 0)),
      );
      await tester.pumpAndSettle();

      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);

      final modeHeaderPos = tester.getTopLeft(find.text('Modo y funciones'));
      final ingredientsHeaderPos =
          tester.getTopLeft(find.text('Lista y registro de ingredientes'));
      expect(ingredientsHeaderPos.dy, lessThan(modeHeaderPos.dy));
    });

    testWidgets(
        'shows Lista y registro de ingredientes on top when opened from AddIngredientScreen (including shopping list mode)',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AddIngredientScreen(isShoppingList: true)),
      );
      await tester.pumpAndSettle();

      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);

      final modeHeaderPos = tester.getTopLeft(find.text('Modo y funciones'));
      final ingredientsHeaderPos =
          tester.getTopLeft(find.text('Lista y registro de ingredientes'));
      expect(ingredientsHeaderPos.dy, lessThan(modeHeaderPos.dy));
    });
  });

  group('Optional feature toggles settings', () {
    testWidgets(
        'toggling Nutrition and Recipe Management off hides them on HomeScreen',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pumpAndSettle();

      // Initially all 6 panels are shown
      expect(find.text('Consejos de Nutrición'), findsOneWidget);
      expect(find.text('Gestión de recetas'), findsOneWidget);

      // Open settings from drawer
      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();

      // Toggle Recipe Management and Nutrition off
      final recipeMgmtTile = find.text('Gestión de recetas, historial y favoritas');
      await tester.ensureVisible(recipeMgmtTile);
      await tester.tap(recipeMgmtTile);
      await tester.pumpAndSettle();

      final nutritionTile = find.text('Consejos de nutrición y metas de salud');
      await tester.ensureVisible(nutritionTile);
      await tester.tap(nutritionTile);
      await tester.pumpAndSettle();

      expect(SettingsController.instance.enableNutritionAndGoals, isFalse);
      expect(SettingsController.instance.enableRecipeManagement, isFalse);
      expect(
        SettingsController.instance.experienceMode,
        ExperienceMode.custom,
      );

      // Return to HomeScreen
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Consejos de Nutrición'), findsNothing);
      expect(find.text('Gestión de recetas'), findsNothing);

      // Remaining panels expand cleanly
      expect(find.text('¿Qué cocino hoy?'), findsOneWidget);
      expect(find.text('Lista de compras'), findsOneWidget);
      final shoppingCard = tester.getSize(
        find.ancestor(
          of: find.text('Lista de compras'),
          matching: find.byType(Card),
        ),
      );
      expect(shoppingCard.width, greaterThan(340));
    });

    testWidgets(
        'aligns category master switches with nested feature switches and shows active count',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
      await tester.pumpAndSettle();

      // Category header clearly communicates batch toggle + active count
      expect(find.text('Activa o desactiva todas (3/3 activas)'), findsOneWidget);

      final masterSwitchTile = find.byKey(
        const ValueKey('category_switch_ai'),
      );
      expect(masterSwitchTile, findsOneWidget);

      final masterSwitch = find.descendant(
        of: masterSwitchTile,
        matching: find.byType(Switch),
      );
      final childTile = find.ancestor(
        of: find.text('Escáner de refrigerador con IA'),
        matching: find.byType(SwitchListTile),
      );
      final childSwitch = find.descendant(
        of: childTile,
        matching: find.byType(Switch),
      );

      // Master switch and nested child switch share the exact same right edge
      final masterRect = tester.getRect(masterSwitch);
      final childSwitchRect = tester.getRect(childSwitch);
      expect(masterRect.right, equals(childSwitchRect.right));

      // Child title is visually indented beneath the category header title
      final masterTitleRect = tester.getRect(find.text('IA'));
      final childTitleRect =
          tester.getRect(find.text('Escáner de refrigerador con IA'));
      expect(childTitleRect.left, greaterThan(masterTitleRect.left));

      // Tapping category switch disables all child features in that category
      await tester.ensureVisible(masterSwitchTile);
      await tester.tap(masterSwitch);
      await tester.pumpAndSettle();

      expect(SettingsController.instance.enableFridgeScanner, isFalse);
      expect(SettingsController.instance.enableReceiptScanner, isFalse);
      expect(SettingsController.instance.isCategoryEnabled(FeatureCategory.ai), isFalse);
      expect(find.text('Activa o desactiva todas (0/3 activas)'), findsOneWidget);
    });
  });

  group('Ingredient list / add ingredient settings', () {
    testWidgets(
        'auto-return setting returns to ShoppingListScreen after adding a single ingredient when enabled',
        (tester) async {
      final storage = IngredientStorageService();

      await tester.pumpWidget(
        MaterialApp(
          home: ShoppingListScreen(
            storageService: storage,
            initialTab: 0,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enable auto-return in Settings via drawer
      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Volver automáticamente a la lista'));
      await tester.pumpAndSettle();
      expect(
        SettingsController.instance.autoReturnAfterAddingIngredient,
        isTrue,
      );

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Open AddIngredientScreen from ShoppingListScreen
      await tester.tap(find.widgetWithText(FilledButton, 'Agregar ingrediente'));
      await tester.pumpAndSettle();
      expect(find.byType(AddIngredientScreen), findsOneWidget);

      // Add a single ingredient via quick-add chip
      await tester.tap(find.text('Tomate'));
      await tester.pumpAndSettle();

      // Should have automatically returned to ShoppingListScreen with Tomate listed
      expect(find.byType(ShoppingListScreen), findsOneWidget);
      expect(find.byType(AddIngredientScreen), findsNothing);
      expect(find.text('Tomate'), findsOneWidget);
    });

    testWidgets(
        'reset tooltips button re-enables the Enter shortcut tip on AddIngredientScreen',
        (tester) async {
      final storage = IngredientStorageService();

      await tester.pumpWidget(
        MaterialApp(
          home: AddIngredientScreen(storageService: storage),
        ),
      );
      await tester.pumpAndSettle();

      final input = find.widgetWithText(TextFormField, 'Nombre del ingrediente');
      await tester.enterText(input, 'p');
      await tester.pumpAndSettle();

      const tipText =
          'Consejo: Al presionar Enter se agregará automáticamente el primer ingrediente de la lista.';
      expect(find.text(tipText), findsOneWidget);

      // Dismiss the tip
      await tester.tap(find.byTooltip('Cerrar consejo'));
      await tester.pumpAndSettle();
      expect(find.text(tipText), findsNothing);

      // Typing again does not show the dismissed tip
      await tester.enterText(input, 'po');
      await tester.pumpAndSettle();
      expect(find.text(tipText), findsNothing);

      // Open Settings from drawer and press Reset tooltips
      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Restablecer consejos'));
      await tester.pumpAndSettle();
      expect(
        find.text('Consejos restablecidos. Se mostrarán nuevamente.'),
        findsOneWidget,
      );

      // Return to AddIngredientScreen and type again
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.enterText(input, 'pol');
      await tester.pumpAndSettle();

      expect(find.text(tipText), findsOneWidget);
    });

    testWidgets(
        'reset starting path highlight button restores Step 1 guide on HomeScreen',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await SettingsController.instance.completeStartingPathHighlight();

      await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('starting_path_banner')), findsNothing);

      tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Configuración'));
      await tester.pumpAndSettle();

      final resetBtn =
          find.byKey(const ValueKey('reset_starting_path_button'));
      await tester.ensureVisible(resetBtn);
      await tester.pumpAndSettle();
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Guía de inicio restablecida. Se mostrará al volver a Inicio.',
        ),
        findsOneWidget,
      );
      expect(
        SettingsController.instance.startingPathStage,
        StartingPathStage.addIngredients,
      );

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('starting_path_banner')), findsOneWidget);
      expect(
        find.text('Paso 1 de 2: Agrega tus ingredientes'),
        findsOneWidget,
      );
    });
  });
}
