import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_friend/core/settings/settings_controller.dart';
import 'package:food_friend/core/theme/app_theme.dart';
import 'package:food_friend/core/theme/app_tokens.dart';
import 'package:food_friend/core/theme/theme_controller.dart';
import 'package:food_friend/features/home/presentation/home_screen.dart';
import 'package:food_friend/features/ingredients/data/ingredient_storage_service.dart';
import 'package:food_friend/features/ingredients/domain/ingredient.dart';
import 'package:food_friend/features/ingredients/presentation/add_ingredient_screen.dart';
import 'package:food_friend/features/nutrition/presentation/nutrition_tips_screen.dart';
import 'package:food_friend/features/onboarding/presentation/mode_selection_screen.dart';
import 'package:food_friend/features/recipes/data/local_recipe_dataset.dart';
import 'package:food_friend/features/recipes/presentation/recipe_detail_screen.dart';
import 'package:food_friend/features/recipes/presentation/recipe_management_screen.dart';
import 'package:food_friend/features/recipes/presentation/recipe_suggestions_screen.dart';
import 'package:food_friend/features/sales/presentation/supermarket_deals_screen.dart';
import 'package:food_friend/features/settings/presentation/settings_screen.dart';
import 'package:food_friend/features/shopping_list/presentation/shopping_list_screen.dart';
import 'package:food_friend/features/shopping_list/presentation/widgets/add_ingredient_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      SettingsController.hasCompletedModeSelectionKey: true,
    });
    SettingsController.instance.resetToDefaults();
    ThemeController.instance.resetToLight();
  });

  group('Design tokens & motion preferences', () {
    testWidgets('light and dark themes expose AppDesignTokens and respect disableAnimations',
        (tester) async {
      late AppDesignTokens lightTokens;
      late AppDesignTokens darkTokens;
      late Duration normalDuration;
      late Duration disabledDuration;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) {
              lightTokens = context.tokens;
              normalDuration = AppMotion.duration(context);
              return MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Builder(
                  builder: (innerContext) {
                    disabledDuration = AppMotion.duration(innerContext);
                    return Theme(
                      data: AppTheme.darkTheme,
                      child: Builder(
                        builder: (darkContext) {
                          darkTokens = darkContext.tokens;
                          return const SizedBox.shrink();
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );

      expect(lightTokens.spaceLg, equals(16.0));
      expect(lightTokens.radiusLg, equals(16.0));
      expect(lightTokens.favorite, isNot(equals(darkTokens.favorite)));
      expect(lightTokens.warningContainer, isNot(equals(darkTokens.warningContainer)));
      expect(normalDuration, greaterThan(Duration.zero));
      expect(disabledDuration, equals(Duration.zero));
    });
  });

  group('Adaptive navigation (NavigationBar & NavigationRail)', () {
    testWidgets('uses NavigationBar on mobile and NavigationRail on tablet/desktop',
        (tester) async {
      // Mobile (< 600px) -> NavigationBar
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      // Navigate to Despensa via NavigationBar
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Despensa'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ShoppingListScreen), findsOneWidget);

      // Switch to Compras tab in-place via NavigationBar
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Compras'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lista de compras'), findsOneWidget);

      // Tablet (768x1024) -> NavigationRail
      await tester.binding.setSurfaceSize(const Size(768, 1024));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      // Desktop (1280x800) -> NavigationRail
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Accessibility & responsive stress checks', () {
    testWidgets('key screens pass tap target and labeled tap target guidelines',
        (tester) async {
      final storage = IngredientStorageService();
      await storage.saveIngredients(const [
        Ingredient(name: 'Pollo'),
        Ingredient(name: 'Tomate'),
      ]);

      final screens = <Widget>[
        const HomeScreen(),
        ShoppingListScreen(storageService: storage, initialTab: 0),
        AddIngredientScreen(storageService: storage),
        RecipeDetailScreen(recipe: LocalRecipeDataset.instance.recipes.first),
        const NutritionTipsScreen(),
        const SettingsScreen(),
        const ModeSelectionScreen(),
      ];

      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final screen in screens) {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: screen,
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      }
    });

    testWidgets('screens render without overflow at high text scale across mobile and tablet',
        (tester) async {
      final storage = IngredientStorageService();
      await storage.saveIngredients(const [
        Ingredient(name: 'Pechuga de pollo'),
        Ingredient(name: 'Tomate'),
        Ingredient(name: 'Cebolla blanca'),
      ]);

      final sizes = [const Size(360, 640), const Size(768, 1024)];
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final size in sizes) {
        await tester.binding.setSurfaceSize(size);
        for (final screen in <Widget>[
          const HomeScreen(),
          const RecipeSuggestionsScreen(
            selectedIngredientNames: ['Pechuga de pollo', 'Tomate'],
          ),
          const RecipeManagementScreen(),
          const SupermarketDealsScreen(),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.5),
                ),
                child: child!,
              ),
              home: screen,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }

      // AddIngredientDialog also avoids overflow on narrow mobile with 1.5x text scale
      await tester.binding.setSurfaceSize(const Size(320, 600));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 600),
              textScaler: TextScaler.linear(1.5),
            ),
            child: const Scaffold(
              body: AddIngredientDialog(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
