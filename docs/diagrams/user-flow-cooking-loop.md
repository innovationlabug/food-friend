# Flujo de Usuario: Ciclo Diario de Despensa, Cocina, Ahorro y Nutrición

Flujo completo de uso recurrente: desde capturar ingredientes y consultar ofertas locales hasta cocinar una receta, descontar lo agotado y recibir consejos nutricionales y sugerencias de compra.

![Flujo de Usuario: Ciclo Diario de Cocina y Compras](images/user-flow-cooking-loop.png)

```mermaid
flowchart TD
    Pantry["Mis ingredientes (Despensa)<br/>Seleccionar ingredientes disponibles"] --> DiscoveryChoice{"Como quieres decidir?"}

    DiscoveryChoice -->|Para hoy| Suggestions["RecipeSuggestionsScreen<br/>Filtros: Categoria y Tiempo <=20/40/60 min<br/>Ranking: Coincidencia + Preferencias + Metas"]
    DiscoveryChoice -->|Para 2 a 7 dias| Planner["MultiDayPlannerScreen<br/>Rota variaciones sin repetir dias seguidos<br/>y prioriza ingredientes compartidos"]

    Suggestions --> Detail["RecipeDetailScreen"]
    Planner --> Detail

    Detail --> Compare["Comparacion GTQ vs. Domicilio<br/>Costo en casa (facturas/ofertas/base)<br/>vs. referencia delivery en Guatemala"]
    Detail --> Swaps["Reemplazos Practicos<br/>Sustitutos disponibles en casa o<br/>alternativas segun metas de salud"]
    Detail --> Missing["Faltantes -> 1 toque a Por comprar"]

    Detail --> Cooked["Presiona: Lo cocine<br/>Registro diario idempotente"]
    Cooked --> Depletion["PantryDepletionSheet: Que se te acabo?<br/>Descuenta agotados de la despensa"]
    Depletion -->|Enviar a lista| Shopping["ShoppingListScreen (Por comprar)"]
    Missing --> Shopping

    Cooked --> History["RecipeHistoryService<br/>Actualiza historial y preferencias<br/>(Favorita, Me gusto, No me gusto, Ocultar)"]
    History --> Nutrition["NutritionTipsScreen<br/>Alertas de embutidos, vitaminas,<br/>proteina completa y metas de salud"]
    Nutrition -->|Agregar sugeridos| Shopping

    Shopping --> SmartSuggest["Sugerencias inteligentes<br/>Basadas en favoritas, historial y metas"]
    Shopping --> SalesBanner["SalesAlertBanner y SupermarketDealsScreen<br/>Ofertas en GTQ (La Torre / Walmart)"]
    SmartSuggest --> BuyOneTap["Toca Comprado -> Pasa a Mis ingredientes"]
    SalesBanner --> Shopping
    BuyOneTap --> Pantry
```

## Notas
- Las acciones del usuario (`"Lo cociné"`, `"¿Qué se te acabó?"` y `"Comprado"`) mantienen sincronizados de forma local y privada la despensa, la lista *Por comprar*, el historial y los consejos de nutrición.
- Si el usuario activa el **Modo Simple**, las vistas de planificador, reemplazos, comparativo `GTQ`, nutrición y ofertas permanecen ocultas sin afectar el flujo central despensa → recetas → compras.
