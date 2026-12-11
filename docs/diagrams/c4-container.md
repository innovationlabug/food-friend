# Diagrama de Contenedores (C4 Container)

Detalle de los contenedores que conforman **Food Friend**, incluyendo la aplicación Flutter, la persistencia local en el dispositivo, el *backend proxy* en Vercel, el *cron* diario y los servicios externos.

![Diagrama C4 Container](images/c4-container.png)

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

## Notas
- Si `/api/sales` no está disponible o el dispositivo está sin red, `SalesService` utiliza la caché local en `SharedPreferences` o `FallbackSalesData`.
- Si `/api/recipes` falla o no hay red, `RecipeSearchService` recurre automáticamente al recetario local de 51 platillos y coincidencias parciales.
