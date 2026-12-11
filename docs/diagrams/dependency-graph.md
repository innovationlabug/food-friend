# Grafo de Dependencias entre Módulos (Frontend Dart)

Mapa de dependencias reales entre las 9 áreas funcionales de `lib/features/`, el núcleo compartido (`lib/core/`) y los puntos de salida hacia almacenamiento local y *backend proxy*.

![Grafo de Dependencias entre Módulos](images/dependency-graph.png)

```mermaid
graph TD
    subgraph Core ["Nucleo Compartido (lib/core/*)"]
        Scaffold["AdaptiveAppScaffold y AppNavigationDrawer"]
        SettingsCtrl["SettingsController (Modos y Guia Inicial)"]
        ThemeCtrl["ThemeController y AppTokens"]
        Normalizer["StringNormalizer y ResponsiveLayout"]
    end

    subgraph Entry ["Entrada y Configuracion"]
        Onboarding["onboarding/ModeSelectionScreen"]
        Home["home/HomeScreen"]
        Settings["settings/SettingsScreen"]
    end

    subgraph Pantry ["Ingredientes y Compras"]
        AddIng["ingredients/AddIngredientScreen"]
        FridgeScan["ingredients/FridgeScannerScreen"]
        ReceiptScan["ingredients/ReceiptScannerScreen"]
        ShopScreen["shopping_list/ShoppingListScreen"]
        IngCatalog["IngredientCatalog (195+)"]
        IngStorage["IngredientStorageService"]
        ShopStorage["ShoppingListStorageService"]
        ShopSuggest["ShoppingSuggestionService"]
        VisionSvc["FridgeVisionService y ReceiptParserService"]
    end

    subgraph RecipesPricing ["Recetas, Planificador y Precios GTQ"]
        RecipeSug["recipes/RecipeSuggestionsScreen"]
        Planner["recipes/MultiDayPlannerScreen"]
        RecipeDet["recipes/RecipeDetailScreen"]
        RecipeMgmt["recipes/RecipeManagementScreen"]
        RecipeSearch["RecipeSearchService y LocalRecipeDataset (51)"]
        PlannerSvc["MultiDayPlannerService"]
        HistorySvc["RecipeHistoryService"]
        ReplaceSvc["IngredientReplacementService"]
        ExtRecipes["ExternalRecipeService"]
        CostCalc["RecipeCostCalculator y BaselineGtqPriceCatalog"]
        PriceStorage["IngredientPriceStorageService"]
    end

    subgraph NutritionSales ["Nutricion y Ofertas"]
        NutritionUI["nutrition/NutritionTipsScreen"]
        NutritionSvc["NutritionService y NutritionCatalog"]
        GoalSvc["HealthGoalStorageService y HealthGoalEvaluator"]
        DealsUI["sales/SupermarketDealsScreen"]
        SalesSvc["SalesService y SalesMatcherService"]
    end

    subgraph PersistenceAndAPI ["Almacenamiento Local y Backend Proxy"]
        Prefs[("SharedPreferences")]
        ProxyAPI["Vercel Proxy (/api/*)"]
    end

    Onboarding --> SettingsCtrl
    Home --> IngStorage
    Home --> NutritionSvc
    Home --> GoalSvc
    Home --> SalesSvc
    Home --> SettingsCtrl
    Settings --> SettingsCtrl
    Settings --> ThemeCtrl

    AddIng --> IngCatalog
    AddIng --> IngStorage
    AddIng --> ShopStorage
    FridgeScan --> VisionSvc
    FridgeScan --> IngStorage
    ReceiptScan --> VisionSvc
    ReceiptScan --> IngStorage
    ReceiptScan --> PriceStorage
    ShopScreen --> IngStorage
    ShopScreen --> ShopStorage
    ShopScreen --> ShopSuggest
    ShopScreen --> SalesSvc

    RecipeSug --> RecipeSearch
    RecipeSug --> HistorySvc
    RecipeSug --> CostCalc
    RecipeSug --> GoalSvc
    RecipeSug --> SalesSvc
    Planner --> PlannerSvc
    Planner --> CostCalc
    Planner --> ShopStorage
    RecipeDet --> HistorySvc
    RecipeDet --> ReplaceSvc
    RecipeDet --> CostCalc
    RecipeDet --> GoalSvc
    RecipeDet --> ShopStorage
    RecipeMgmt --> HistorySvc

    NutritionUI --> NutritionSvc
    NutritionUI --> GoalSvc
    NutritionUI --> ShopStorage
    DealsUI --> SalesSvc
    DealsUI --> ShopStorage

    ShopStorage --> IngStorage
    ShopSuggest --> HistorySvc
    ShopSuggest --> GoalSvc
    RecipeSearch --> HistorySvc
    RecipeSearch --> ExtRecipes
    PlannerSvc --> RecipeSearch
    CostCalc --> PriceStorage
    CostCalc --> SalesSvc
    NutritionSvc --> HistorySvc

    Entry --> Scaffold
    Pantry --> Scaffold
    RecipesPricing --> Scaffold
    NutritionSales --> Scaffold
    IngCatalog --> Normalizer

    IngStorage --> Prefs
    HistorySvc --> Prefs
    PriceStorage --> Prefs
    GoalSvc --> Prefs
    SettingsCtrl --> Prefs
    VisionSvc --> ProxyAPI
    ExtRecipes --> ProxyAPI
    SalesSvc --> ProxyAPI

    classDef coreStyle fill:#e8f5e9,stroke:#1b6b46,color:#0f3d28
    classDef uiStyle fill:#f1f8e9,stroke:#33691e,color:#1b3b09
    classDef svcStyle fill:#e3f2fd,stroke:#1565c0,color:#0d3c75
    classDef dataStyle fill:#fff3e0,stroke:#e65100,color:#6d2800

    class Scaffold,SettingsCtrl,ThemeCtrl,Normalizer coreStyle
    class Onboarding,Home,Settings,AddIng,FridgeScan,ReceiptScan,ShopScreen,RecipeSug,Planner,RecipeDet,RecipeMgmt,NutritionUI,DealsUI uiStyle
    class IngCatalog,IngStorage,ShopStorage,ShopSuggest,VisionSvc,RecipeSearch,PlannerSvc,HistorySvc,ReplaceSvc,ExtRecipes,CostCalc,PriceStorage,NutritionSvc,GoalSvc,SalesSvc svcStyle
    class Prefs,ProxyAPI dataStyle
```

## Notas
- No se detectaron dependencias circulares entre capas: la capa de presentación (`*Screen`) consume servicios de dominio/datos, los servicios coordinan repositorios locales y todos los flujos externos salen únicamente por `FridgeVisionService`, `ReceiptParserService`, `ExternalRecipeService` y `SalesService` hacia `/api/*`.
- `AdaptiveAppScaffold`, `SettingsController`, `ThemeController` y `StringNormalizer` actúan como núcleo transversal compartido.
