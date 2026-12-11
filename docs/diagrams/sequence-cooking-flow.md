# Diagrama de Secuencia: Escaneo de Factura, Cocina, Nutrición y Ofertas

Secuencia técnica de interacciones entre la interfaz Flutter, los servicios locales y el *backend proxy* al escanear una factura en `GTQ`, cocinar una receta, consultar consejos de nutrición y cruzar ofertas de supermercados.

![Diagrama de Secuencia: Flujo Integral](images/sequence-cooking-flow.png)

```mermaid
sequenceDiagram
    autonumber
    actor User as Usuario
    participant Receipt as ReceiptScannerScreen
    participant Proxy as Vercel Proxy (/api/*)
    participant Gemini as Gemini 3.8 Flash
    participant Pantry as IngredientStorageService
    participant Prices as IngredientPriceStorageService
    participant Detail as RecipeDetailScreen
    participant History as RecipeHistoryService
    participant Nutrition as NutritionService
    participant Shop as ShoppingListStorageService
    participant Sales as SalesService / Blob

    User->>Receipt: Sube foto de factura de supermercado
    Receipt->>Proxy: POST /api/parse-receipt (Base64)
    Proxy->>Gemini: Extrae alimentos y precios GTQ
    Gemini-->>Proxy: JSON con items y montos Q
    Proxy-->>Receipt: Lista parseada para confirmacion
    User->>Receipt: Confirma productos
    Receipt->>Pantry: addIngredients(confirmados)
    Receipt->>Prices: saveObservedPrices(precios GTQ)

    User->>Detail: Abre receta y compara Q vs. domicilio
    Detail->>Prices: getObservedPrices() + ofertas + catalogo base
    Detail-->>User: Muestra Q/porcion en casa y ahorro estimado

    User->>Detail: Presiona "Lo cocine" y marca agotados
    Detail->>History: recordCooked(recipe)
    History->>Pantry: Incrementa timesUsed y lastUsed
    Detail->>History: applyPantryDepletion(agotados, addToShoppingList)
    History->>Pantry: removeIngredients(agotados)
    History->>Shop: addIngredients(agotados)

    User->>Nutrition: Abre "Consejos de Nutricion"
    Nutrition->>History: getHistory() y getAllKnownRecipes()
    Nutrition-->>User: Consejos deterministas y alimentos sugeridos

    User->>Sales: Consulta ofertas para "Por comprar"
    Sales->>Proxy: GET /api/sales
    Proxy-->>Sales: Ofertas GTQ cacheadas en Vercel Blob
    Sales-->>User: Alertas de ahorro en La Torre / Walmart
```
