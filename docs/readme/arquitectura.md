# Arquitectura del Sistema - Food Friend

Este documento describe la arquitectura técnica, las capas de diseño, los flujos de usuario y los componentes principales de **Food Friend**, un asistente integral de cocina, compras, ahorro en Quetzales (`GTQ`) y nutrición diseñado para operar en **Web** y **Android**.

> Todos los diagramas fuente en **Mermaid** y sus imágenes renderizadas se encuentran indexados en [`docs/diagrams/README.md`](../diagrams/README.md).

---

## 1. Perfil del Sistema

- **Tipo de Arquitectura:** Cliente híbrido multiplataforma (*Flutter Web & Android*) con operación *Offline-First*, conectado a un *gateway* de seguridad *serverless* (*Vercel Serverless Functions* en *Node.js / TypeScript*) y servicios externos (*Google Gemini 3.8 Flash*, *TheMealDB*, *Vercel Blob* y *VTEX IO* de supermercados guatemaltecos).
- **Patrón de Diseño:** Arquitectura por capas (*Layered Architecture*) dividida en 9 áreas funcionales (`onboarding`, `home`, `ingredients`, `shopping_list`, `recipes`, `pricing`, `sales`, `nutrition`, `settings`) sobre un núcleo transversal (`core`):
  - **Capa de Presentación (*UI & Controllers*):** *Widgets* reactivos de *Flutter Material 3*, navegación adaptativa (`AdaptiveAppScaffold`, `AppNavigationDrawer`), diseño responsivo (`ResponsiveContainer`, `AppDesignTokens`) y controladores globales (`ThemeController`, `SettingsController` con modos `Simple` / `Completa` / `Personalizada` y guía inicial de 2 pasos).
  - **Capa de Dominio (*Domain Models & Business Rules*):** Entidades inmutables para ingredientes, taxonomía de supermercado, recetas, variaciones culinarias, planes multi-día (`MultiDayMealPlan`), historial de cocción, preferencias, metas de salud, comparativo económico en `GTQ` (`RecipeComparison`) y ofertas (`SupermarketDeal`).
  - **Capa de Datos y Servicios (*Data Access & Repositories*):** Persistencia local *Offline-First* vía `shared_preferences` para despensa (`IngredientStorageService`), lista *Por comprar* (`ShoppingListStorageService`), precios observados (`IngredientPriceStorageService`), historial (`RecipeHistoryService`), metas (`HealthGoalStorageService`), motor de nutrición (`NutritionService`), planificador (`MultiDayPlannerService`), reemplazos (`IngredientReplacementService`), comparador `GTQ` (`RecipeCostCalculator`), ofertas (`SalesService`, `SalesMatcherService`) y clientes HTTP hacia el *proxy*.
  - **Capa de *Backend Proxy* (*API Gateway*):** 6 funciones *serverless* en `api/*` (`/api/recipes`, `/api/detect-fridge`, `/api/parse-receipt`, `/api/sales`, `/api/refresh-sales`, `/api/health`) más *cron* diario en Vercel (`0 6 * * *`) con caché en *Vercel Blob*.
- **Almacenamiento Local:** Persistencia privada en el dispositivo mediante clave-valor serializado en JSON (`shared_preferences`), sin requerir cuenta ni base de datos externa.

---

## 2. Diagrama de Contexto del Sistema (*C4 Context*)

El siguiente diagrama muestra los límites del sistema, el usuario final y los servicios externos con los que interactúa:

![Diagrama C4 Context](../diagrams/images/c4-context.png)

```mermaid
C4Context
    title Diagrama de Contexto del Sistema — Food Friend

    Person(user, "Usuario del Hogar", "Gestiona despensa, escanea fotos/facturas GTQ y cocina.")

    System(foodFriend, "Food Friend", "App Flutter Offline-First + Proxy Serverless Vercel.")

    System_Ext(gemini, "Google Gemini 3.8 Flash", "Vision multimodal y recetas IA.")
    System_Ext(mealdb, "TheMealDB API", "Respaldo tradicional de recetas.")
    System_Ext(vtex, "La Torre y Walmart GT", "Ofertas vigentes GTQ (VTEX IO).")
    System_Ext(blob, "Vercel Blob", "Cache diario de ofertas GTQ.")

    Rel(user, foodFriend, "Usa app Web/Android")
    Rel(foodFriend, gemini, "Prompts e imagenes")
    Rel(foodFriend, mealdb, "Fallback recetas")
    Rel(foodFriend, vtex, "Scraping cron diario")
    Rel(foodFriend, blob, "Lee/escribe ofertas")

    UpdateLayoutConfig($c4ShapeInRow="4", $c4BoundaryInRow="1")
```

---

## 3. Diagrama de Contenedores (*C4 Container*)

Detalle de los contenedores que conforman la solución, sus protocolos de comunicación y sus responsabilidades específicas:

![Diagrama C4 Container](../diagrams/images/c4-container.png)

```mermaid
C4Container
    title Diagrama de Contenedores — Food Friend

    Person(user, "Usuario del Hogar", "Web o Android")

    System_Boundary(clientBoundary, "Dispositivo del Usuario (Offline-First)") {
        Container(flutterApp, "App Cliente Flutter", "Dart / Material 3", "UI responsiva, modos, 195+ items, 51 recetas, planificador, GTQ y nutricion.")
        ContainerDb(localPrefs, "Persistencia Local", "SharedPreferences JSON", "Despensa, Por comprar, historial, precios GTQ, metas y cache.")
    }

    System_Boundary(backendBoundary, "Backend Proxy (Vercel Serverless)") {
        Container(apiRecipes, "API Recetas", "/api/recipes", "Recetas Gemini y fallback TheMealDB.")
        Container(apiVision, "API Vision", "/api/detect-fridge, /api/parse-receipt", "Fotos de refrigerador y facturas GTQ.")
        Container(apiSales, "API Ofertas", "/api/sales", "Sirve ofertas GTQ desde Blob.")
        Container(apiRefresh, "Cron Diario", "/api/refresh-sales (06:00 UTC)", "Actualiza snapshot de ofertas.")
        Container(apiHealth, "API Salud", "/api/health", "Estado del proxy.")
    }

    System_Boundary(extBoundary, "Servicios Externos y Almacenamiento") {
        System_Ext(gemini, "Google Gemini 3.8 Flash", "@google/genai")
        System_Ext(mealdb, "TheMealDB API", "REST JSON")
        System_Ext(vtex, "La Torre / Walmart GT", "VTEX IO JSON")
        ContainerDb(vercelBlob, "Vercel Blob", "Object Storage JSON", "Snapshot diario GTQ")
    }

    Rel(user, flutterApp, "Interactua")
    Rel(flutterApp, localPrefs, "Lee/escribe JSON")
    Rel(flutterApp, apiRecipes, "POST JSON")
    Rel(flutterApp, apiVision, "POST Base64")
    Rel(flutterApp, apiSales, "GET ofertas")

    Rel(apiRecipes, gemini, "HTTPS")
    Rel(apiRecipes, mealdb, "HTTPS GET")
    Rel(apiVision, gemini, "HTTPS")
    Rel(apiSales, vercelBlob, "Lee JSON")
    Rel(apiRefresh, vtex, "GET ofertas")
    Rel(apiRefresh, vercelBlob, "Guarda JSON")

    UpdateLayoutConfig($c4ShapeInRow="2", $c4BoundaryInRow="3")
```

---

## 4. Grafo de Dependencias entre Módulos

Estructura modular del código en Dart (*Frontend*), evidenciando la separación de responsabilidades entre las 9 áreas funcionales de `lib/features/`, el núcleo compartido (`lib/core/`) y las salidas hacia persistencia local y *backend proxy*:

![Grafo de Dependencias entre Módulos](../diagrams/images/dependency-graph.png)

> Ver definición completa en [`docs/diagrams/dependency-graph.md`](../diagrams/dependency-graph.md).

---

## 5. Flujos de Usuario

### 5.1. *Onboarding*, Selección de Modos y Primeros 2 Minutos

Recorrido inicial desde la pantalla de selección de modo (`Simple`, `Completa`, `Personalizada`) y la guía visual en 2 pasos en `HomeScreen` hasta la primera receta recomendada:

![Flujo de Usuario: Onboarding y Primeros 2 Minutos](../diagrams/images/user-flow-onboarding.png)

> Ver definición en Mermaid en [`docs/diagrams/user-flow-onboarding.md`](../diagrams/user-flow-onboarding.md).

### 5.2. Ciclo Diario de Despensa, Cocina, Ahorro `GTQ` y Nutrición

Flujo completo de uso recurrente entre despensa, recetas, planificador multi-día, comparación de ahorro en `GTQ`, cierre `"Lo cociné"` (`"¿Qué se te acabó?"`), consejos nutricionales y ofertas de supermercado:

![Flujo de Usuario: Ciclo Diario de Cocina y Compras](../diagrams/images/user-flow-cooking-loop.png)

> Ver definición en Mermaid en [`docs/diagrams/user-flow-cooking-loop.md`](../diagrams/user-flow-cooking-loop.md).

---

## 6. Diagrama de Secuencia Integral

Interacción paso a paso entre *UI*, servicios locales, `/api/parse-receipt`, `/api/sales`, `RecipeHistoryService` y `NutritionService`:

![Diagrama de Secuencia: Flujo Integral](../diagrams/images/sequence-cooking-flow.png)

> Ver definición en Mermaid en [`docs/diagrams/sequence-cooking-flow.md`](../diagrams/sequence-cooking-flow.md).

---

## 7. Principios de Seguridad, Privacidad y Resiliencia

1. **Aislamiento de Secretos:** La aplicación cliente jamás almacena ni expone credenciales de *Google AI Studio* o *Vercel Blob*. Todas las peticiones externas se enrutan a través del *backend proxy* en `/api/*`, que inyecta `process.env.GEMINI_API_KEY` y `process.env.BLOB_READ_WRITE_TOKEN` en el servidor.
2. **Privacidad *Local-First*:** El inventario de despensa, la lista de compras, el historial de recetas cocinadas, las marcas de preferencia, los precios observados de recibos y la evaluación nutricional viven íntegramente en el almacenamiento local del dispositivo del usuario.
3. **Resiliencia *Offline-First*:** Si el dispositivo pierde conectividad o el servicio de IA no está disponible, el usuario conserva acceso total al catálogo de 195+ ingredientes, las 51 recetas locales con sus variaciones, el planificador multi-día, los reemplazos de ingredientes, la estimación de costos en `GTQ`, el respaldo local de ofertas (`FallbackSalesData`), el historial culinario, la lista de compras y el motor de consejos nutricionales.
4. **Personalización Progresiva (`Simple` / `Completa` / `Personalizada`):** Desde [`ModeSelectionScreen`](../../lib/features/onboarding/presentation/mode_selection_screen.dart) y [`SettingsScreen`](../../lib/features/settings/presentation/settings_screen.dart), [`SettingsController`](../../lib/core/settings/settings_controller.dart) mantiene siempre activas las funciones esenciales (*Modo Simple*) y permite habilitar o deshabilitar por categoría o individualmente las 10 funciones opcionales (*IA*, *Planificación y asistencia*, *Salud y nutrición*, *Precios y ofertas*).
